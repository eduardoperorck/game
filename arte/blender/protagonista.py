"""Gera o modelo, o rig, os clipes e a prévia do A2.

Blender 4.3+: blender -b --factory-startup -t 8 --python arte/blender/protagonista.py
No Blender, +X é frente e +Z é cima. No GLB, +X é frente e +Y é cima.
"""

from math import atan2, cos, copysign, pi, radians, sin, sqrt, tau
from pathlib import Path

import bpy
import numpy as np
from mathutils import Quaternion, Vector
from mathutils.bvhtree import BVHTree


SAIDA = Path(__file__).resolve().parents[1] / "entrada" / "a2"
LADOS = {"e": 1, "d": -1}
QUADRIL = 0.93
TORNOZELO = 0.13


def linear(srgb):
    s = int(srgb, 16) / 255
    return s / 12.92 if s <= 0.04045 else ((s + 0.055) / 1.055) ** 2.4


def material(nome, hex_rgb):
    cor = tuple(linear(hex_rgb[i:i + 2]) for i in (0, 2, 4)) + (1.0,)
    mat = bpy.data.materials.new(nome)
    mat.diffuse_color = cor
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = cor
    bsdf.inputs["Metallic"].default_value = 0
    bsdf.inputs["Roughness"].default_value = 1
    bsdf.inputs["Specular IOR Level"].default_value = 0
    return mat


def rig():
    armadura = bpy.data.armatures.new("esqueleto")
    obj = bpy.data.objects.new("esqueleto", armadura)
    bpy.context.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")

    def osso(nome, inicio, fim, pai=None):
        edit = armadura.edit_bones.new(nome)
        edit.head, edit.tail = inicio, fim
        if pai:
            edit.parent = armadura.edit_bones[pai]

    osso("quadril", (0, 0, QUADRIL), (0, 0, 1.04))
    osso("tronco", (0, 0, 1.04), (0.018, 0, 1.40), "quadril")
    osso("cabeca", (0.023, 0, 1.43), (0.045, 0, 1.72), "tronco")
    osso("cachecol", (-0.09, 0.023, 1.418), (-0.24, 0.034, 1.29), "tronco")
    osso("ponta_cachecol", (-0.24, 0.034, 1.29), (-0.530, 0.054, 1.11), "cachecol")
    for lado, s in LADOS.items():
        ombro = (-0.015, 0.167 * s, 1.366)
        cotovelo = (-0.028, 0.185 * s, 1.124)
        pulso = (-0.003, 0.181 * s, 0.917)
        osso(f"braco_{lado}", ombro, cotovelo, "tronco")
        osso(f"antebraco_{lado}", cotovelo, pulso, f"braco_{lado}")
        osso(f"mao_{lado}", pulso, (0.02, 0.181 * s, 0.824), f"antebraco_{lado}")

        ponto_quadril = (0, 0.082 * s, QUADRIL)
        joelho = (0.03, 0.085 * s, 0.515)
        tornozelo = (-0.008, 0.086 * s, TORNOZELO)
        osso(f"coxa_{lado}", ponto_quadril, joelho, "quadril")
        osso(f"canela_{lado}", joelho, tornozelo, f"coxa_{lado}")
        osso(f"pe_{lado}", tornozelo, (0.143, 0.086 * s, 0.07), f"canela_{lado}")

    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def elipse(x, y, z, rx, ry, n, expoente=1):
    return [
        (x + rx * copysign(abs(cos(a)) ** expoente, cos(a)),
         y + ry * copysign(abs(sin(a)) ** expoente, sin(a)), z)
        for a in (tau * i / n for i in range(n))
    ]


class Modelo:
    def __init__(self, esqueleto):
        self.esqueleto = esqueleto
        self.vertices = []
        self.faces = []
        self.superficies = []
        self.pesos = []
        self.materiais = {
            "casaco": material("casaco", "364550"),
            "cachecol": material("cachecol", "613F46"),
            "calca": material("calca", "32303C"),
            "pele": material("pele", "4D4142"),
            "cabelo": material("cabelo", "14151B"),
            "sapato": material("sapato", "262731"),
            "sola": material("sola", "14151B"),
        }

    def volume(self, aneis, pesos, superficie, faixas_duras=()):
        """Liga anéis orientados, da base ao topo, e fecha as duas pontas."""
        primeiro = len(self.vertices)
        lados = len(aneis[0])
        for anel, peso in zip(aneis, pesos, strict=True):
            self.vertices.extend(anel)
            self.pesos.extend([peso] * lados)
        self.faces.append(tuple(range(primeiro + lados - 1, primeiro - 1, -1)))
        self.superficies.append((superficie, False))
        for k in range(len(aneis) - 1):
            base = primeiro + k * lados
            for i in range(lados):
                j = (i + 1) % lados
                self.faces.append((base + i, base + j, base + j + lados, base + i + lados))
                self.superficies.append((superficie, k not in faixas_duras))
        ultimo = primeiro + (len(aneis) - 1) * lados
        self.faces.append(tuple(range(ultimo, ultimo + lados)))
        self.superficies.append((superficie, False))

    def roupa(self, secoes, peso, superficie, lados=12, expoente=1, faixas_duras=()):
        aneis = [elipse(*secao, lados, expoente) for secao in secoes]
        pesos = [{peso: 1}] * len(aneis) if isinstance(peso, str) else peso
        self.volume(aneis, pesos, superficie, faixas_duras)

    def fechar(self):
        malha = bpy.data.meshes.new("corpo")
        malha.from_pydata(self.vertices, [], self.faces)
        malha.update()
        obj = bpy.data.objects.new("corpo", malha)
        bpy.context.collection.objects.link(obj)
        for mat in self.materiais.values():
            malha.materials.append(mat)
        indices = {nome: i for i, nome in enumerate(self.materiais)}
        for poligono, (nome, suave) in zip(malha.polygons, self.superficies, strict=True):
            poligono.material_index = indices[nome]
            poligono.use_smooth = suave

        grupos = {osso.name: obj.vertex_groups.new(name=osso.name) for osso in self.esqueleto.data.bones}
        for i, pesos in enumerate(self.pesos):
            for nome, peso in pesos.items():
                grupos[nome].add([i], peso, "REPLACE")
        obj.parent = self.esqueleto
        obj.modifiers.new("esqueleto", "ARMATURE").object = self.esqueleto
        malha.calc_loop_triangles()
        assert len(malha.loop_triangles) <= 5000
        print(f"triangulos: {len(malha.loop_triangles)}")
        return obj


def cabeca(m):
    # O nariz define o perfil. O rosto fica sem olhos ou boca desenhados.
    secoes = [
        (0.048, 1.443, .062, .079, .000),
        (0.070, 1.465, .080, .092, .000),
        (0.063, 1.506, .101, .105, .000),
        (0.044, 1.545, .117, .123, .024),
        (0.024, 1.563, .134, .128, .042),
        (0.017, 1.580, .134, .129, .038),
        (0.016, 1.597, .133, .130, .015),
        (0.014, 1.616, .133, .131, .002),
        (0.013, 1.662, .136, .131, .000),
        (0.005, 1.711, .119, .115, .000),
        (-.005, 1.749, .084, .086, .000),
        (-.006, 1.769, .026, .029, .000),
    ]
    angulos = [tau * i / 24 for i in range(24)]
    aneis = [[(x + rx * cos(a) + nariz * max(0, cos(a)) ** 16, ry * sin(a), z)
              for a in angulos] for x, z, rx, ry, nariz in secoes]
    m.volume(aneis, [{"cabeca": 1}] * len(aneis), "pele")
    for s in LADOS.values():
        m.roupa([
            (-.046, .114*s, 1.538, .014, .009),
            (-.055, .124*s, 1.549, .025, .014),
            (-.060, .127*s, 1.574, .027, .017),
            (-.062, .120*s, 1.602, .020, .013),
            (-.062, .111*s, 1.608, .009, .005),
        ], "cabeca", "pele", 10)

    # O primeiro anel segue a linha irregular do cabelo na testa e na nuca.
    aneis = []
    for nivel, (x, z, rx, ry) in enumerate([
        (.005, 1.565, .143, .121),
        (.015, 1.688, .144, .139),
        (.010, 1.735, .129, .124),
        (.006, 1.774, .094, .091),
        (.029, 1.791, .052, .049),
        (.064, 1.800, .010, .012),
    ]):
        anel = []
        for a in angulos:
            frente = max(cos(a), 0)
            ondulacao = sin(5 * a + .3) + .45 * sin(9 * a)
            if nivel == 0:
                nuca = max(-cos(a), 0) ** 5
                altura = z + .106 * frente ** 2 - .018 * nuca + .008 * ondulacao
                raio = 1 + .05 * nuca + .025 * ondulacao
            else:
                altura = z + (.004 * ondulacao if nivel < 5 else 0)
                raio = 1 + .035 * ondulacao
            anel.append((x + rx * raio * cos(a), ry * raio * sin(a), altura))
        aneis.append(anel)
    m.volume(aneis, [{"cabeca": 1}] * len(aneis), "cabelo")
    # Mechas curvas com a raiz dentro da touca e as pontas livres no perfil.
    for x, y, z, comprimento, queda, largura in (
        (.058, -.046, 1.744, .121, -.056, .041),
        (.038, .030, 1.751, .120, -.027, .036),
        (.000, -.085, 1.724, .112, .046, .033),
        (-.015, -.034, 1.750, -.125, -.054, .045),
        (-.059, -.050, 1.707, -.112, -.061, .040),
        (-.082, .020, 1.663, -.084, -.086, .036),
        (-.078, -.056, 1.640, -.086, -.094, .030),
        (-.060, .020, 1.722, .081, .052, .034),
    ):
        mecha = []
        sentido = 1 if comprimento > 0 else -1
        for t, raio in ((0, 1), (.48, .79), (.83, .36), (1, .035)):
            centro = z + t * queda + .025 * sin(pi * t)
            mecha.append([
                (x + comprimento * t, y + largura * raio * cos(a),
                 centro + sentido * largura * raio * sin(a))
                for a in (tau * i / 8 for i in range(8))
            ])
        m.volume(mecha, [{"cabeca": 1}] * len(mecha), "cabelo")


def cachecol(m):
    m.roupa([
        (.013, 0, 1.388, .102, .116),
        (.017, 0, 1.397, .117, .128),
        (.026, 0, 1.435, .105, .118),
        (.029, 0, 1.460, .088, .102),
        (.025, 0, 1.468, .081, .095),
    ], "tronco", "cachecol", 16, .95)

    secoes = [
        (-.539, .068, 1.103, .005, .003, .72, {"ponta_cachecol": 1}),
        (-.465, .052, 1.171, .061, .007, .90, {"ponta_cachecol": 1}),
        (-.345, .042, 1.244, .074, .009, .93, {"ponta_cachecol": 1}),
        (-.245, .034, 1.290, .044, .009, .85, {"cachecol": .5, "ponta_cachecol": .5}),
        (-.179, .030, 1.351, .035, .008, .68, {"cachecol": 1}),
        (-.109, .023, 1.411, .033, .010, .42, {"cachecol": .6, "tronco": .4}),
        (-.076, .020, 1.425, .029, .008, .30, {"tronco": 1}),
    ]
    aneis = [
        [(x, y + w * cos(a) * cos(giro) - h * sin(a) * sin(giro),
          z + w * cos(a) * sin(giro) + h * sin(a) * cos(giro))
         for a in (tau * i / 10 for i in range(10))]
        for x, y, z, w, h, giro, _ in secoes
    ]
    m.volume(aneis, [secao[-1] for secao in secoes], "cachecol")


def fios(m):
    """Fitas de grafite presas ao rig. A influência do cachecol cresce até a ponta."""
    gerador = np.random.default_rng(48)
    for osso, x, z, alcance, queda, quantidade in (
        ("cabeca", -.062, 1.677, .39, -.06, 4),
        ("tronco", -.038, 1.314, .66, -.18, 5),
        ("cachecol", -.105, 1.407, .84, -.32, 6),
        ("quadril", -.046, .968, .46, -.16, 3),
    ):
        for i in range(quantidade):
            inicio = len(m.vertices)
            faixa = i / (quantidade - 1) - .5
            comprimento = alcance * gerador.uniform(.63, 1.14)
            onda = gerador.uniform(.035, .094)
            for j in range(11):
                t = j / 10
                centro = (z + faixa * (.077 + .19 * t) + queda * t
                          - onda * sin(tau * t + faixa) * t)
                espessura = .0003 + (.003 + .005 * sin(pi * t)) * (1 - t)
                peso = .05 + .65 * t
                for lado in (-1, 1):
                    m.vertices.append((x - comprimento * t, .11 * faixa + .026 * sin(pi * t),
                                       centro + lado * espessura))
                    m.pesos.append({osso: 1 - peso, "ponta_cachecol": peso})
                if j:
                    k = inicio + 2 * j
                    m.faces.append((k - 2, k - 1, k + 1, k))
                    m.superficies.append(("cabelo", False))


def corpo(esqueleto):
    m = Modelo(esqueleto)
    m.roupa([
        (.004, 0, .898, .068, .124),
        (-.006, 0, .936, .093, .143),
        (-.006, 0, .995, .098, .145),
        (.003, 0, 1.043, .085, .137),
    ], "quadril", "calca", 16, .83)
    m.roupa([
        (-.014, 0, .991, .103, .149),
        (-.013, 0, 1.015, .116, .154),
        (-.015, 0, 1.074, .111, .154),
        (-.015, 0, 1.155, .104, .143),
        (-.008, 0, 1.266, .112, .163),
        (.005, 0, 1.343, .113, .183),
        (.006, 0, 1.381, .100, .173),
        (.012, 0, 1.416, .080, .092),
    ], [
        {"tronco": .45, "quadril": .55},
        {"tronco": .70, "quadril": .30},
        *[{"tronco": 1}] * 6,
    ], "casaco", 16, .84)
    m.roupa([
        (.022, 0, 1.385, .065, .076),
        (.023, 0, 1.430, .064, .074),
        (.035, 0, 1.504, .072, .080),
    ], [{"tronco": 1}, {"tronco": .5, "cabeca": .5}, {"cabeca": 1}], "pele")
    # Acabamento da barra e uma segunda volta do cachecol.
    m.roupa([
        (-.014, 0, .987, .104, .151),
        (-.013, 0, 1.011, .118, .157),
        (-.013, 0, 1.019, .115, .155),
    ], [{"quadril": .55, "tronco": .45}] * 3, "casaco", 16, .84, (0,))
    m.roupa([
        (.014, 0, 1.405, .119, .130),
        (.024, 0, 1.429, .116, .126),
        (.025, 0, 1.442, .103, .121),
    ], "tronco", "cachecol", 16)
    cabeca(m)
    cachecol(m)

    for lado, s in LADOS.items():
        braco, antebraco = f"braco_{lado}", f"antebraco_{lado}"
        mao = f"mao_{lado}"
        m.roupa([
            (-.003, .181*s, .917, .037, .041),
            (-.008, .184*s, .948, .044, .045),
            (-.024, .187*s, 1.055, .054, .052),
            (-.030, .186*s, 1.113, .057, .054),
            (-.033, .183*s, 1.146, .057, .056),
            (-.036, .183*s, 1.166, .064, .061),
            (-.027, .172*s, 1.260, .066, .065),
            (-.020, .166*s, 1.333, .079, .069),
            (-.018, .155*s, 1.380, .068, .053),
            (-.017, .148*s, 1.397, .035, .035),
        ], [
            {antebraco: 1}, {antebraco: 1}, {antebraco: 1},
            {antebraco: .70, braco: .30}, {antebraco: .30, braco: .70},
            {braco: 1}, {braco: 1}, {braco: 1}, {braco: .75, "tronco": .25}, {"tronco": 1},
        ], "casaco")
        m.roupa([
            (.014, .183*s, .844, .032, .023),
            (.011, .184*s, .856, .036, .028),
            (.003, .182*s, .894, .033, .028),
            (-.003, .181*s, .931, .028, .026),
        ], mao, "pele", 10, .84)
        m.roupa([
            (.037, .172*s, .858, .008, .011),
            (.040, .170*s, .882, .016, .016),
            (.024, .169*s, .907, .016, .015),
        ], mao, "pele", 8)

        for i, comprimento in enumerate((.032, .043, .046, .039)):
            x = -.012 + .016 * i
            m.roupa([
                (x + .006, .172*s, .854 - comprimento, .006, .008),
                (x + .003, .182*s, .835, .008, .012),
                (x, .185*s, .858, .009, .016),
            ], mao, "pele", 6)
        m.roupa([
            (-.004, .181*s, .911, .038, .042),
            (-.007, .183*s, .948, .048, .049),
            (-.008, .184*s, .954, .044, .046),
        ], antebraco, "casaco", 10, .85, (0,))
        coxa, canela = f"coxa_{lado}", f"canela_{lado}"
        m.roupa([
            (-.007, .086*s, .122, .046, .057),
            (-.006, .086*s, .159, .054, .060),
            (-.017, .086*s, .291, .060, .064),
            (.004, .085*s, .423, .063, .067),
            (.025, .085*s, .496, .065, .068),
            (.032, .085*s, .534, .068, .070),
            (.021, .084*s, .584, .074, .076),
            (.003, .084*s, .757, .082, .078),
            (-.014, .083*s, .875, .086, .074),
            (-.013, .082*s, .953, .076, .066),
        ], [
            {canela: 1}, {canela: 1}, {canela: 1}, {canela: 1},
            {canela: .72, coxa: .28}, {canela: .28, coxa: .72},
            {coxa: 1}, {coxa: 1}, {coxa: .75, "quadril": .25}, {"quadril": 1},
        ], "calca", 14, .90)
        m.roupa([
            (-.006, .086*s, .119, .051, .059),
            (-.006, .086*s, .146, .058, .064),
            (-.008, .086*s, .153, .054, .061),
        ], canela, "calca", 10, .86, (0,))
        pe = f"pe_{lado}"
        m.roupa([
            (.054, .086*s, .000, .112, .064),
            (.055, .086*s, .008, .119, .068),
            (.055, .086*s, .027, .119, .068),
        ], pe, "sola", 14, .70, (1,))
        m.roupa([
            (.055, .086*s, .025, .115, .066),
            (.054, .086*s, .054, .115, .065),
            (.035, .086*s, .079, .101, .062),
            (.008, .086*s, .103, .072, .057),
            (-.010, .086*s, .143, .045, .048),
        ], pe, "sapato", 14, .75)
    fios(m)
    return m.fechar()


def pose(tronco=0, cabeca=0, cachecol=0, ponta=0, bracos=(0, 0), cotovelos=(0, 0),
         giro=0, pulsos=(0, 0), alongamento=1):
    return {
        "giro": giro,
        "alongamento": alongamento,
        "mao_e": pulsos[0],
        "mao_d": pulsos[1],
        "tronco": tronco,
        "cabeca": cabeca,
        "cachecol": cachecol,
        "ponta_cachecol": ponta,
        "braco_e": bracos[0],
        "braco_d": bracos[1],
        "antebraco_e": cotovelos[0],
        "antebraco_d": cotovelos[1],
    }


def angulo(vetor):
    """Ângulo em torno de +Y do Blender, a partir da direção vertical para baixo."""
    return atan2(-vetor.x, -vetor.y) * 180 / pi


def perna(esqueleto, lado, x, z, altura, inclinacao):
    """Resolve quadril–joelho–tornozelo no plano lateral, com o joelho para +X."""
    coxa = esqueleto.data.bones[f"coxa_{lado}"]
    canela = esqueleto.data.bones[f"canela_{lado}"]
    superior = Vector((coxa.tail_local.x - coxa.head_local.x, coxa.tail_local.z - coxa.head_local.z))
    inferior = Vector((canela.tail_local.x - canela.head_local.x, canela.tail_local.z - canela.head_local.z))
    alvo = Vector((x, z - QUADRIL - altura))
    direcao = alvo.normalized()
    a, b = superior.length, inferior.length
    distancia = min(alvo.length, a + b - .0001)
    avanco = (a*a - b*b + distancia*distancia) / (2 * distancia)
    lateral = sqrt(max(0, a*a - avanco*avanco))
    joelho = avanco * direcao + lateral * Vector((-direcao.y, direcao.x))
    rot_coxa = angulo(joelho) - angulo(superior)
    rot_canela = angulo(direcao * distancia - joelho) - angulo(inferior)
    return {
        f"coxa_{lado}": rot_coxa,
        f"canela_{lado}": rot_canela - rot_coxa,
        f"pe_{lado}": inclinacao - rot_canela,
    }


def chaves(esqueleto, quadro, altura, pes, angulos):
    angulos = dict(angulos)
    for lado, (x, z, pitch) in zip(LADOS, pes, strict=True):
        angulos.update(perna(esqueleto, lado, x, z, altura, pitch))
    # O peito conduz a ação em profundidade. A cabeça compensa para manter o perfil.
    giro = angulos.pop("giro")
    # A coluna cede primeiro. A compensação na cabeça mantém o perfil reconhecível.
    comprimento = angulos.pop("alongamento")
    largura = 1 / sqrt(comprimento)
    for nome, fator in (("tronco", 1), ("cabeca", -1)):
        parte = esqueleto.pose.bones[nome]
        parte.scale = (largura ** fator, comprimento ** fator, largura ** fator)
        parte.keyframe_insert("scale", frame=quadro, group=nome)
    eixo = Vector((0, 1, 0))
    for osso in esqueleto.pose.bones:
        base = osso.bone.matrix_local.to_3x3().inverted()
        osso.rotation_mode = "QUATERNION"
        osso.rotation_quaternion = Quaternion(base @ eixo, radians(angulos.get(osso.name, 0)))
        if osso.name in ("tronco", "cabeca"):
            torcao = giro if osso.name == "tronco" else -.8 * giro
            osso.rotation_quaternion @= Quaternion(base @ Vector((0, 0, 1)), radians(torcao))
        osso.keyframe_insert("rotation_quaternion", frame=quadro, group=osso.name)
    quadril = esqueleto.pose.bones["quadril"]
    quadril.location = quadril.bone.matrix_local.inverted().to_3x3() @ Vector((0, 0, altura))
    quadril.keyframe_insert("location", frame=quadro, group=quadril.name)


def pe(x, elevacao=0, giro=0):
    return (x, TORNOZELO + elevacao, giro)


def clipes():
    base = (pe(.056), pe(-.067))
    parado = []
    for i in range(12):
        fase = tau * i / 12
        folego = (1 - cos(fase)) / 2
        parado.append((-.012 + .009 * folego, base,
                       pose(5 - 3 * folego, 6 + 2 * sin(fase - .8),
                            -10 + 4 * sin(fase - .6), 6 * sin(fase - 1.5),
                            (-6, 7), (-6, -10), 3 * sin(fase), (3, -5))))

    # O apoio avança para trás 20 cm por quadro. A perna livre descreve um arco.
    passos = [
        pe(.305, .009, -14), pe(.105), pe(-.095), pe(-.295, .054, 19),
        pe(-.40, .167, 36), pe(-.24, .30, 47), pe(.075, .265, 18), pe(.305, .122, -6),
    ]
    andar = []
    for i in range(8):
        fase = tau * i / 8
        onda = sin(2 * fase - .45)
        # Um braço procura o caminho. O outro demora a soltar o gesto anterior.
        andar.append(((-.068, -.091, -.032, -.009)[i % 4],
                      (passos[i], passos[(i + 4) % 8]),
                      pose(16 + 6 * onda + 3 * cos(fase), -9 - 5 * sin(2 * fase - 1.4),
                           10 - 8 * sin(2 * fase - 1.2), 16 * sin(2 * fase - 2.3),
                           (9 + 25 * cos(fase - .2), -8 - 32 * cos(fase - .34)),
                           (-25 + 13 * cos(fase - .8), -32 - 16 * cos(fase - .9)),
                           12 * cos(fase), (17 * sin(fase - .6), -18 * sin(fase - .8)),
                           1 - .065 * onda)))

    return {
        "parado": (parado, True),
        "andar": (andar, True),
        "pulo_subindo": ([
            (-.025, (pe(-.29, .087, 32), pe(.25, .22, 6)),
             pose(21, -18, 2, 14, (-41, 28), (-45, -18), -9, (5, -9), 1.09)),
            (.014, (pe(-.38, .17, 48), pe(.30, .37, 18)),
             pose(13, -20, -18, 2, (-82, 42), (-41, -14), -15, (16, 2), 1.17)),
            (.023, (pe(-.33, .245, 49), pe(.24, .43, 28)),
             pose(4, -13, -26, -14, (-105, 50), (-32, -13), -18, (22, 10), 1.12)),
        ], False),
        "pulo_topo": ([
            (.015, (pe(-.25, .32, 49), pe(.18, .42, 29)),
             pose(-3, -2, -15, -21, (-112, 56), (-24, -11), -13, (12, 17), 1.03)),
            (0, (pe(-.13, .365, 41), pe(.15, .37, 22)),
             pose(-4, 10, 7, -9, (-98, 59), (-22, -10), -6, (2, 18), .95)),
        ], False),
        "pulo_caindo": ([
            (0, (pe(-.08, .32, 32), pe(.21, .28, 10)),
             pose(3, 14, 29, 11, (-77, 58), (-24, -13), 1, (-12, 15), .94)),
            (0, (pe(-.14, .205, 26), pe(.31, .157, -2)),
             pose(12, 10, 42, 25, (-54, 46), (-26, -19), 9, (-20, 6), 1.03)),
            (-.024, (pe(-.24, .12, 26), pe(.32, .051, -12)),
             pose(17, 2, 43, 31, (-32, 31), (-27, -22), 14, (-11, -7), 1.09)),
        ], False),
        "pousar": ([
            (-.109, (pe(-.32, .14, 29), pe(.305, .009, -14)),
             pose(25, -3, 36, 26, (-21, 23), (-31, -15), -5, (-6, -14), .96)),
            (-.178, (pe(-.245, .23, 39), pe(.105)),
             pose(36, -13, 12, 23, (-16, 15), (-33, -17), -11, (4, -11), .83)),
            (-.092, (pe(.05, .25, 17), pe(-.095)),
             pose(26, -14, -1, 11, (-4, 4), (-25, -21), -7, (13, -5), .95)),
        ], False),
        "deslizar": ([
            (-.115, (pe(-.31, .118, 28), pe(.33, .009, -14)),
             pose(24, -10, 5, 14, (7, 18), (-32, -29), -7, (6, -11), .95)),
            (-.26, (pe(-.28, .06, 22), pe(.452, .012, -19)),
             pose(18, -7, 19, 15, (28, -6), (-23, -37), 1, (11, -5), .86)),
            (-.44, (pe(-.19), pe(.619, .014, -25)),
             pose(-1, 1, 39, 6, (48, -28), (-18, -38), 10, (22, 7), .84)),
            (-.565, (pe(-.063), pe(.743, .014, -27)),
             pose(-24, 13, 61, -6, (66, -44), (-12, -32), 13, (19, 11), .91)),
            (-.603, (pe(.026), pe(.768, .014, -29)),
             pose(-36, 22, 74, -16, (77, -52), (-9, -25), 9, (8, 15), 1.02)),
            (-.57, (pe(.04), pe(.743, .014, -27)),
             pose(-25, 19, 66, -2, (72, -61), (-14, -17), 4, (-9, 10), .97)),
            (-.456, (pe(-.064), pe(.607, .011, -18)),
             pose(-2, 7, 44, 16, (55, -55), (-22, -20), -4, (-14, 0), .88)),
            (-.306, (pe(-.16), pe(.406, .008, -12)),
             pose(22, -7, 18, 19, (31, -36), (-30, -32), -9, (-8, -13), .90)),
            (-.133, (pe(-.29, .115, 28), pe(.205)),
             pose(27, -14, 3, 10, (8, -5), (-32, -30), -11, (0, -18), 1.01)),
        ], False),
        "dash": ([
            (-.15, (pe(.24, .24, 13), pe(-.46, .15, 39)), pose(61, -43, -14, -12, (22, -81), (-10, -62), 16, (12, -9))),
            (-.11, (pe(.36, .14, -5), pe(-.43, .14, 28)), pose(47, -37, -5, 6, (37, -76), (-16, -47), 10, (9, -12))),
        ], False),
        "atacar": ([
            (-.106, (pe(.28), pe(-.23)), pose(-12, 12, -3, -14, (-31, 23), (-72, -115), -23, (-10, 6))),
            (-.125, (pe(.28), pe(-.23)), pose(36, -30, -11, 4, (-54, -126), (-54, -4), 21, (10, -6))),
            (-.095, (pe(.28), pe(-.23)), pose(30, -20, 9, -12, (-44, -112), (-76, -13), 16, (8, -14))),
            (-.066, (pe(.19), pe(-.15)), pose(10, -6, 2, 17, (-22, -46), (-38, -53), 5)),
        ], False),
        "dano": ([
            (-.035, (pe(.23, .12, -18), pe(-.15, .11, 14)), pose(-34, -12, -3, 23, (-56, 17), (-17, -31), -16, (17, 8))),
            (-.067, (pe(.14, .11, -13), pe(-.23)), pose(-23, 14, 22, 16, (-72, 9), (-28, -37), -11, (8, 15))),
            (-.105, (pe(.15), pe(-.22)), pose(17, 12, 8, -14, (-19, -5), (-61, -72), 6)),
        ], False),
    }


def animar(esqueleto):
    dados = esqueleto.animation_data_create()
    for nome, (amostras, laco) in clipes().items():
        acao = bpy.data.actions.new(nome)
        acao.use_fake_user = True
        acao.use_cyclic = laco
        dados.action = acao
        for i, amostra in enumerate(amostras):
            chaves(esqueleto, i, *amostra)
        # O último tempo encerra o intervalo de 1/12 s da última pose.
        chaves(esqueleto, len(amostras), *(amostras[0] if laco else amostras[-1]))
        for curva in acao.fcurves:
            for chave in curva.keyframe_points:
                chave.interpolation = "CONSTANT"
    dados.action = None
    for osso in esqueleto.pose.bones:
        osso.matrix_basis = Quaternion().to_matrix().to_4x4()
    bpy.context.view_layer.update()


def exportar(esqueleto, malha):
    bpy.ops.object.select_all(action="DESELECT")
    esqueleto.select_set(True)
    malha.select_set(True)
    bpy.context.view_layer.objects.active = esqueleto
    bpy.ops.export_scene.gltf(
        filepath=str(SAIDA / "protagonista.glb"),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_force_sampling=False,
        export_optimize_animation_size=False,
    )


def projetar_perfil(malha, largura, altura, x, y):
    """Traça raios ortográficos contra a pose, a partir do lado da câmera do jogo."""
    deps = bpy.context.evaluated_depsgraph_get()
    arvore = BVHTree.FromObject(malha, deps)
    material_por_face = [face.material_index for face in malha.data.polygons]
    luz = Vector((-.38, -.79, .47)).normalized()
    camera = Vector((-.28, -5, 1.28))
    direcao = Vector((0, 1, -.075)).normalized()
    cima = Vector((0, .075, 1)).normalized()
    escala = 2.30 / altura
    distancia = np.zeros((altura, largura), dtype=np.float32)
    incidencia = np.zeros_like(distancia)
    superficies = np.full((altura, largura), -1, dtype=np.int8)
    inicio, fim = 0, largura
    for linha in range(altura):
        origem = camera + cima * ((y[linha, 0] - altura / 2) * escala)
        for coluna in range(inicio, fim):
            origem.x = camera.x + (x[0, coluna] - largura / 2) * escala
            _, normal, face, prof = arvore.ray_cast(origem, direcao, 8)
            if face is not None:
                distancia[linha, coluna] = prof
                incidencia[linha, coluna] = normal.dot(luz)
                superficies[linha, coluna] = material_por_face[face]
    return distancia, incidencia, superficies


def vizinho(imagem, dx, dy):
    return np.roll(imagem, (dy, dx), axis=(0, 1))


def riscos(x, y, inclinacao, espacamento, largura, semente):
    # Desvio e espessura variam ao longo de cada risco. As lacunas deixam o papel aparecer.
    desvio = (2.4 * np.sin(y * .029 + x * .043 + semente)
              + 1.1 * np.sin(y * .091) + .55 * np.sin(x * .22 + semente))
    fase = (y + inclinacao * x + desvio) / espacamento
    fracao = np.abs((fase + .5) % 1 - .5) * espacamento
    trecho = np.sin(.073 * x + .037 * y + np.floor(fase) * 2.31 + semente)
    largura_local = largura * (.78 + .27 * np.cos(y * .11 - x * .027 + semente))
    return np.clip(largura_local - fracao + .46, 0, 1) * np.clip(1.30 + trecho, 0, 1)


def dispersar(corpo, fase, impulso):
    """Arrasta pigmento das duas margens em curvas finas, com inércia nas pontas."""
    altura, largura = corpo.shape
    grafite = np.zeros(corpo.shape, dtype=np.float32)
    giz = np.zeros_like(grafite)
    rng = np.random.default_rng(119)
    linhas = np.flatnonzero(corpo.any(axis=1))
    # A raiz fica no volume principal, mesmo quando há fios isolados à esquerda.
    for sentido, quantidade in ((-1, 1250), (1, 310)):
        origens = rng.choice(linhas, quantidade)
        xs = np.array([np.percentile(np.flatnonzero(corpo[y]), 18 if sentido < 0 else 84)
                       for y in origens])
        nivel = origens / altura
        vento = np.sin(13 * nivel + .45 * np.sin(fase))
        alcance = (.055 + .52 * nivel) * impulso if sentido < 0 else .105
        comprimento = altura * alcance * rng.beta(1.1, 2.6, quantidade)
        curva = rng.normal(0, .037, quantidade) + .07 * vento
        for i, (x0, y0, tamanho) in enumerate(zip(xs, origens, comprimento)):
            t = np.linspace(0, 1, int(tamanho * 1.7) + 5)
            x = x0 + sentido * tamanho * t
            onda = np.sin(5.2 * t + 10 * nivel[i] - .6 * np.sin(fase - 2 * t))
            y = y0 + t * (curva[i] * altura + .19 * tamanho * onda)
            y += .65 * np.sin(17 * t + i) + .35 * np.cos(33 * t - fase)
            valido = (x >= 0) & (x < largura - 1) & (y >= 0) & (y < altura - 1)
            trilha = giz if i % 7 == 0 else grafite
            pressao = (1 - t) ** .8 * rng.uniform(.13, .52)
            # Distribui o risco entre pixels vizinhos para suavizar as diagonais.
            for delta in (0, 1):
                intensidade = pressao * (1 - np.abs(y - np.floor(y) - delta))
                np.add.at(trilha, (y[valido].astype(int) + delta, x[valido].astype(int)),
                          intensidade[valido])
    return grafite, giz


def previa(esqueleto, malha, acao="parado", quadro=0, destino=None):
    # A mesma pose e a mesma silhueta do GLB, desenhadas sobre o vazio do estado a lápis.
    esqueleto.animation_data.action = bpy.data.actions[acao]
    bpy.context.scene.frame_set(quadro)
    largura, altura = (1400, 1050) if destino is None else (720, 540)
    x, y = np.meshgrid(np.arange(largura, dtype=np.float32), np.arange(altura, dtype=np.float32))
    profundidade, luz, superficies = projetar_perfil(malha, largura, altura, x, y)
    corpo = superficies >= 0
    contorno = np.zeros_like(corpo)
    emendas = np.zeros_like(corpo)
    for dx, dy in ((1, 0), (0, 1), (-1, 0), (0, -1)):
        dentro = vizinho(corpo, dx, dy)
        contorno |= corpo & ~dentro
        vinco = np.abs(profundidade - vizinho(profundidade, dx, dy)) > .034
        troca_material = superficies != vizinho(superficies, dx, dy)
        emendas |= corpo & dentro & (vinco | troca_material)

    # Deixa as bordas abertas. A leitura vem do volume de hachura e das dobras.
    # A onda continua pelo ápice e só se dissipa no contato.
    salto = {"pulo_subindo": 0, "pulo_topo": 3, "pulo_caindo": 5, "pousar": 8}
    fase = tau * quadro / bpy.data.actions[acao].frame_range[1]
    if acao in salto:
        fase = tau * (salto[acao] + quadro) / 11
    impulso = {"dash": 1.75, "atacar": 1.4, "andar": 1.2}.get(acao, 1)
    rastros, giz = dispersar(corpo, fase, impulso)
    rastros, giz = dispersar(corpo, fase, impulso)
    # A esteira acompanha a direção vertical do salto. Na derrapagem, nasce no contato.
    if acao in salto or acao == "deslizar":
        rng = np.random.default_rng(154)
        linhas, colunas = np.nonzero(corpo)
        no_piso = acao in ("deslizar", "pousar")
        for i in range(145):
            if no_piso:
                x0 = largura * .59 + rng.uniform(-.08, .12) * altura
                y0 = altura * .104 + rng.uniform(-.006, .010) * altura
                arco = rng.normal(.012, .014)
                alcance = .47 if acao == "deslizar" else .18
            else:
                indice = rng.integers(len(linhas))
                x0, y0 = colunas[indice], linhas[indice]
                arco = -rng.uniform(.09, .32) * cos(fase * .72)
                alcance = .21
            t = np.linspace(0, 1, int(altura * .6))
            dx = rng.uniform(.15, 1) * alcance
            if acao == "pousar" and i % 2:
                dx *= -1
            px = x0 - altura * dx * t
            py = y0 + altura * (arco * t + .005 * np.sin(t * 8 + i + fase))
            dentro = (px >= 0) & (px < largura) & (py >= 0) & (py < altura)
            tinta = giz if i % 5 == 0 else rastros
            np.add.at(tinta, (py[dentro].astype(int), px[dentro].astype(int)), .26 * (1 - t[dentro]))
    corte = np.clip(.35 + np.sin(x * .057 + y * .105 + .4 * sin(fase)), 0, 1)
    estrutura = corte * (.09 * contorno + .53 * emendas)
    ruido = np.random.default_rng(17).random(luz.shape, dtype=np.float32)
    perda = np.clip(
        .65 + .27 * np.sin(x * .030 + y * .015)
        + .22 * np.sin(y * .052 - x * .020)
        + .15 * np.cos(x * .066 + y * .042),
        .15, 1,
    )
    falha = np.clip((perda + .10 * ruido - .24) * 2.8, 0, 1)
    pigmentos = np.array((1.12, 1.24, 1.05, 1.10, 1.50, 1.18, 1.27), dtype=np.float32)
    sombra = np.clip((.79 - .55 * luz) * pigmentos[np.maximum(0, superficies)], .24, 1.12)
    grafite = corpo * falha * (
        .140 * sombra
        + .55 * riscos(x, y, -.72, 6.3, 1.15, 1.5) * sombra
        + .40 * riscos(x, y, .81, 8.8, .90, 3.5) * sombra ** 2
        + .31 * riscos(x, y, -.25, 12.5, .75, 7) * sombra ** 3
    )
    # Repassar a linha com pequenas diferenças de pressão e direção em cada pose.
    gerador = np.random.default_rng(53)
    solto = np.zeros_like(luz)
    for _ in range(10):
        dx, dy = gerador.integers(-6, 7, size=2)
        mascara = vizinho(corpo, dx, dy)
        solto += mascara * riscos(x, y, gerador.uniform(-1.8, -.4), gerador.uniform(7, 15),
                                  gerador.uniform(.35, .90), gerador.uniform(0, 8))
    grafite += .21 * solto * (.27 + .73 * falha) * (.5 + sombra)
    # Duas distâncias de amostragem conservam os detalhes das mãos e desfazem o perímetro.
    cobertura = np.zeros_like(luz)
    for deslocamento in range(-10, 11):
        cobertura += vizinho(corpo, deslocamento, deslocamento // 3) / 21
    miolo = cobertura * (.76 + .24 * falha)
    densidade = ((grafite + .6 * estrutura) * cobertura + .49 * miolo * sombra
                 + .52 * rastros)
    densidade = np.clip(densidade * (.69 + .45 * ruido), 0, .97)
    prata = np.clip(giz * .81 + .26 * emendas * corte, 0, .68)
    margem = np.minimum(np.minimum(x, largura - 1 - x), np.minimum(y, altura - 1 - y))
    fade = np.clip(margem / (altura * .055), 0, 1)
    alfa = (densidade + prata * (1 - densidade)) * fade
    vinheta = ((x - largura * .52) / largura) ** 2 + ((y - altura * .56) / altura) ** 2
    papel = .40 - .25 * vinheta + .027 * (ruido - .50)
    tinta = (.068 * densidade * (1 - prata) + .82 * prata) * fade
    transparente = destino is not None
    if transparente:
        tom = tinta / np.maximum(alfa, .0001)
    else:
        tom = tinta + papel * (1 - alfa)
        alfa = np.ones_like(tom)
    tons = np.stack((tom * .96, tom * .97, tom * 1.05, alfa), axis=-1)
    imagem = bpy.data.images.new("previa_rabisco", width=largura, height=altura, alpha=transparente)
    imagem.pixels.foreach_set(tons.astype(np.float32).ravel())
    imagem.file_format = "PNG"
    imagem.filepath_raw = str(destino or SAIDA / "a2_previa.png")
    imagem.save()
    bpy.data.images.remove(imagem)


def rastro_dash():
    """Dois quadros de travessia e dois de dissipação. Pivô no pé em (576, 214)."""
    largura, altura = 720, 240
    folha = np.zeros((altura * 4, largura, 4), dtype=np.float32)
    for quadro in range(4):
        rng = np.random.default_rng(410 + quadro)
        ponta = (600, 608, 563, 526)[quadro]
        alcance = (220, 392, 437, 450)[quadro]
        fibra = np.zeros((altura, largura), dtype=float)
        prata = np.zeros_like(fibra)
        for i in range(370):
            inicio = ponta - rng.exponential(14)
            comprimento = alcance * rng.uniform(.27, 1)
            t = np.linspace(0, 1, int(comprimento * 2))
            desvio = rng.normal(0, 1)
            arco = rng.uniform(4, 22) * np.sin(t * 8 + desvio + quadro * .55)
            centro = 89 + 15 * np.cos(5 * t + quadro) + desvio * (11 + 14 * t)
            # O novelo se aperta na frente e solta fios em arcos ao longo do percurso.
            px = inicio - comprimento * t + 18 * np.sin(19 * t + i) * (1 - t) ** 6
            py = centro + arco + 11 * np.cos(19 * t + i) * (1 - t) ** 4
            valido = (px >= 0) & (px < largura) & (py > 3) & (py < altura - 3)
            tinta = prata if i % 6 == 0 else fibra
            peso = (1 - t) * rng.uniform(.10, .45)
            np.add.at(tinta, (py[valido].astype(int), px[valido].astype(int)), peso[valido])
        forca = (1, 1, .43, .16)[quadro]
        escuro = np.minimum(fibra, 1) * forca
        claro = np.minimum(prata, .93) * forca
        alfa = claro + escuro * (1 - claro)
        pigmento = (.06 * escuro * (1 - claro) + .86 * claro) / np.maximum(alfa, .0001)
        linha = (3 - quadro) * altura
        folha[linha:linha + altura] = np.stack(
            (pigmento, pigmento, 1.05 * pigmento, alfa), axis=-1)
    imagem = bpy.data.images.new("dash_grafite", width=largura, height=altura * 4, alpha=True)
    imagem.pixels.foreach_set(folha.ravel())
    imagem.file_format = "PNG"
    imagem.filepath_raw = str(SAIDA / "a2_dash.png")
    imagem.save()
    bpy.data.images.remove(imagem)


def main():
    SAIDA.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    cena = bpy.context.scene
    cena.unit_settings.system = "METRIC"
    cena.frame_start = 0
    cena.render.fps = 12
    esqueleto = rig()
    malha = corpo(esqueleto)
    animar(esqueleto)
    exportar(esqueleto, malha)
    previa(esqueleto, malha)
    rastro_dash()


if __name__ == "__main__":
    main()

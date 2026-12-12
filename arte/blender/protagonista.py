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
    osso("ponta_cachecol", (-0.24, 0.034, 1.29), (-0.397, 0.054, 1.19), "cachecol")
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
    for mecha in (
        ((.075, -.045, 1.740, .058, .045), (.098, -.047, 1.772, .049, .037),
         (.129, -.061, 1.785, .027, .024), (.148, -.071, 1.787, .008, .009)),
        ((-.047, -.056, 1.732, .070, .041), (-.039, -.060, 1.762, .060, .037),
         (-.065, -.050, 1.781, .031, .019), (-.091, -.039, 1.784, .010, .010)),
        ((.036, .037, 1.741, .070, .044), (.055, .039, 1.769, .061, .041),
         (.081, .049, 1.790, .036, .019), (.111, .056, 1.792, .009, .008)),
    ):
        m.roupa(mecha, "cabeca", "cabelo", 10)


def cachecol(m):
    m.roupa([
        (.013, 0, 1.388, .102, .116),
        (.017, 0, 1.397, .117, .128),
        (.026, 0, 1.435, .105, .118),
        (.029, 0, 1.460, .088, .102),
        (.025, 0, 1.468, .081, .095),
    ], "tronco", "cachecol", 16, .95)

    secoes = [
        (-.430, .068, 1.154, .005, .003, .72, {"ponta_cachecol": 1}),
        (-.387, .052, 1.215, .047, .007, .90, {"ponta_cachecol": 1}),
        (-.322, .042, 1.252, .057, .009, .93, {"ponta_cachecol": 1}),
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
            (-.027, .172*s, 1.260, .066, .065),
            (-.020, .166*s, 1.333, .079, .069),
            (-.018, .155*s, 1.380, .068, .053),
            (-.017, .148*s, 1.397, .035, .035),
        ], [
            {antebraco: 1}, {antebraco: 1}, {antebraco: 1},
            {antebraco: .70, braco: .30}, {antebraco: .30, braco: .70},
            {braco: 1}, {braco: 1}, {braco: .75, "tronco": .25}, {"tronco": 1},
        ], "casaco")
        m.roupa([
            (.018, .180*s, .816, .018, .020),
            (.016, .183*s, .827, .028, .025),
            (.011, .184*s, .856, .036, .028),
            (.003, .182*s, .894, .033, .028),
            (-.003, .181*s, .931, .028, .026),
        ], mao, "pele", 10, .84)
        m.roupa([
            (.037, .172*s, .858, .008, .011),
            (.040, .170*s, .882, .016, .016),
            (.024, .169*s, .907, .016, .015),
        ], mao, "pele", 8)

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
    return m.fechar()


def pose(tronco=0, cabeca=0, cachecol=0, ponta=0, bracos=(0, 0), cotovelos=(0, 0)):
    return {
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
    eixo = Vector((0, 1, 0))
    for osso in esqueleto.pose.bones:
        base = osso.bone.matrix_local.to_3x3().inverted()
        osso.rotation_mode = "QUATERNION"
        osso.rotation_quaternion = Quaternion(base @ eixo, radians(angulos.get(osso.name, 0)))
        osso.keyframe_insert("rotation_quaternion", frame=quadro, group=osso.name)
    quadril = esqueleto.pose.bones["quadril"]
    quadril.location = quadril.bone.matrix_local.inverted().to_3x3() @ Vector((0, 0, altura))
    quadril.keyframe_insert("location", frame=quadro, group=quadril.name)


def pe(x, elevacao=0, giro=0):
    return (x, TORNOZELO + elevacao, giro)


def clipes():
    base = (pe(.022), pe(-.032))
    parado = []
    for i in range(10):
        folego = (1 - cos(tau * i / 10)) / 2
        pano = sin(tau * (i - 1) / 10)
        parado.append((.001 + .004 * folego, base,
                       pose(3.5 - 2.5 * folego, 4.0 + 1.6 * folego, 2.3 * pano, -3.2 * pano,
                            bracos=(-4, 4), cotovelos=(-5, -8))))

    # Contato, absorção, passagem e elevação. Cada pé repete a fase do outro quatro quadros depois.
    passos = [
        pe(.242, .0065, -9), pe(.101), pe(-.041), pe(-.191, .037, 13),
        pe(-.240, .075, 25), pe(-.126, .148, 17), pe(.038, .153, -1), pe(.184, .086, -12),
    ]
    balanco = (24, 18, 5, -16, -24, -18, -5, 16)
    alturas = (-.040, -.052, -.025, -.030)
    andar = []
    for i in range(8):
        outro = (i + 4) % 8
        pano = sin(tau * (i - 1) / 8)
        andar.append((alturas[i % 4], (passos[i], passos[outro]),
                      pose(5 + 1.6 * pano, -3, -4 + 6 * pano, 9 * pano,
                           (balanco[i], balanco[outro]), (-14, -14))))

    return {
        "parado": (parado, True),
        "andar": (andar, True),
        "pulo_subindo": ([
            (0, (pe(.28, .21, 8), pe(-.19, .07, 18)), pose(12, -8, 20, 12, (-51, 24), (-38, -23))),
            (0, (pe(.32, .27, 6), pe(-.24, .12, 24)), pose(10, -7, 25, 24, (-57, 30), (-44, -24))),
            (0, (pe(.28, .24, 4), pe(-.21, .15, 19)), pose(7, -4, 18, 19, (-47, 22), (-41, -26))),
        ], False),
        "pulo_caindo": ([
            (0, (pe(.13, .19, 14), pe(-.15, .22, 27)), pose(-6, 10, -27, -15, (-36, 40), (-24, -21))),
            (0, (pe(.12, .09, 10), pe(-.11, .14, 20)), pose(-2, 9, -35, -26, (-46, 34), (-23, -16))),
            (-.012, (pe(.10, .026, 5), pe(-.055, .055, 10)), pose(7, 2, -23, -26, (-50, 20), (-24, -17))),
        ], False),
        "pousar": ([
            (-.098, (pe(.135), pe(-.076)), pose(22, -3, -19, -17, (-34, -15), (-34, -18))),
            (-.155, (pe(.135), pe(-.076)), pose(30, -10, -32, -19, (-45, -24), (-26, -15))),
            (-.035, (pe(.135), pe(-.076)), pose(8, -3, -1, -12, (-12, 8), (-10, -11))),
        ], False),
        "dash": ([
            (-.064, (pe(.20, .075, 7), pe(-.29, .075, 22)), pose(35, -20, -8, -11, (28, -50), (-25, -40))),
            (-.074, (pe(.18, .10, 9), pe(-.34, .095, 20)), pose(45, -25, -6, -8, (35, -46), (-29, -58))),
            (-.069, (pe(.28, .11, 1), pe(-.29, .105, 16)), pose(43, -25, 2, -7, (36, -51), (-23, -54))),
            (-.043, (pe(.30, .064, 1), pe(-.24, .12, 18)), pose(29, -18, 3, 8, (25, -42), (-23, -41))),
        ], False),
        "atacar": ([
            (-.048, (pe(.18), pe(-.17)), pose(-12, 7, -6, -7, (-13, -31), (-94, -65))),
            (-.071, (pe(.18), pe(-.17)), pose(-5, 5, 2, -6, (15, -35), (-108, -66))),
            (-.067, (pe(.24), pe(-.17)), pose(23, -20, -2, -4, (-101, -57), (2, -35))),
            (-.066, (pe(.24), pe(-.17)), pose(21, -17, -4, -9, (-96, -51), (-8, -46))),
            (-.048, (pe(.21), pe(-.11)), pose(9, -5, -5, 4, (-61, -35), (-47, -54))),
            (-.033, (pe(.14), pe(-.07)), pose(4, -3, 1, 2, (-18, -18), (-28, -30))),
        ], False),
        "dano": ([
            (-.039, (pe(.17, .058, -12), pe(-.19, .04, 10)), pose(-26, 4, 13, 22, (-38, 20), (-31, -45))),
            (-.077, (pe(.09, .075, -8), pe(-.24)), pose(-18, 8, 20, 10, (-50, 11), (-45, -38))),
            (-.054, (pe(.10), pe(-.21)), pose(4, 10, 1, -8, (-14, -9), (-33, -30))),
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
        osso.matrix_basis.identity()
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
    camera = Vector((-.077, -5, 1.28))
    direcao = Vector((0, 1, -.075)).normalized()
    cima = Vector((0, .075, 1)).normalized()
    escala = 2.12 / altura
    distancia = np.zeros((altura, largura), dtype=np.float32)
    incidencia = np.zeros_like(distancia)
    superficies = np.full((altura, largura), -1, dtype=np.int8)
    # A projeção ocupa a faixa central. Fora dela já é espaço vazio.
    inicio, fim = int(largura * .23), int(largura * .77)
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


def previa(esqueleto, malha):
    # A mesma pose e a mesma silhueta do GLB, desenhadas sobre o vazio do estado a lápis.
    esqueleto.animation_data.action = bpy.data.actions["parado"]
    bpy.context.scene.frame_set(0)
    largura, altura = 860, 1040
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

    # O desenho tem dois passes de contorno, deslocados de modo irregular e incompletos.
    linha = (.94 * contorno + .55 * vizinho(contorno, 1, 0) +
             .38 * vizinho(contorno, 0, 1) + .28 * vizinho(contorno, -1, 0))
    repeticao = (
        (np.sin(.060 * y) > -.20) * vizinho(contorno, -3, 2) +
        (np.cos(.049 * y + .060 * x) > .15) * vizinho(contorno, 5, -2)
    )
    corte = np.clip(1.12 + 1.04 * np.sin(x * .057 + y * .105), 0, 1)
    estrutura = corte * (linha + .52 * repeticao + .65 * emendas)
    ruido = np.random.default_rng(17).random(luz.shape, dtype=np.float32)
    perda = np.clip(
        .65 + .27 * np.sin(x * .030 + y * .015)
        + .22 * np.sin(y * .052 - x * .020)
        + .15 * np.cos(x * .066 + y * .042),
        .15, 1,
    )
    falha = np.clip((perda + .10 * ruido - .24) * 2.8, 0, 1)
    pigmentos = np.array((.94, 1.10, .83, .75, 1.33, 1.10, 1.19), dtype=np.float32)
    sombra = np.clip((.79 - .55 * luz) * pigmentos[np.maximum(0, superficies)], .24, 1.12)
    grafite = corpo * falha * (
        .140 * sombra
        + .55 * riscos(x, y, -.72, 6.3, 1.15, 1.5) * sombra
        + .40 * riscos(x, y, .81, 8.8, .90, 3.5) * sombra ** 2
        + .31 * riscos(x, y, -.25, 12.5, .75, 7) * sombra ** 3
    )
    densidade = np.clip((grafite + .56 * estrutura) * (.72 + .38 * ruido), 0, .86)

    # O interior do corpo e o fundo compartilham o mesmo papel. Só os riscos tiram luz.
    vinheta = ((x - largura * .52) / largura) ** 2 + ((y - altura * .56) / altura) ** 2
    papel = .386 - .123 * vinheta + .029 * (ruido - .50)
    tom = papel * (1 - densidade)
    tons = np.stack((tom * .96, tom * .97, tom * 1.05, np.ones_like(tom)), axis=-1)
    imagem = bpy.data.images.new("previa_rabisco", width=largura, height=altura, alpha=False)
    imagem.pixels.foreach_set(tons.astype(np.float32).ravel())
    imagem.file_format = "PNG"
    imagem.filepath_raw = str(SAIDA / "a2_previa.png")
    imagem.save()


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


if __name__ == "__main__":
    main()

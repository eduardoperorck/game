"""A8 · Ninguém. Blender 4.3 --factory-startup --python arte/blender/heroi_3d.py.

Malha detalhada, mapas de memória e animações. O esqueleto e o pivô da mão
permanecem compatíveis com a versão integrada. Não requer pacotes externos.
"""

from pathlib import Path
from math import cos, sin, radians, tau, pi, sqrt
import sys
import struct
import zlib

import bpy
import numpy as np
from mathutils import Vector, Quaternion
from mathutils.bvhtree import BVHTree

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import protagonista as base
from a8_cabeca import cabeca
from a8_extremidades import extremidades
from a8_tecido import vestir

PASTA = Path(__file__).resolve().parents[1] / "entrada" / "a8"
X, Y, Z = [Vector(v) for v in [(1, 0, 0), (0, 1, 0), (0, 0, 1)]]
# A luz do cenário é pintada no eixo U. A trama do tecido corre em V.
# Mesmas ilhas nos três estados, para a interpolação em heroi_memoria.
PIGMENTOS = {
    "casaco": ("303136", "393948", "435061"),
    "punho": ("202126", "292837", "323849"),
    "pesponto": ("46454a", "534f58", "62677a"),
    "calca": ("222429", "2c2b35", "393543"),
    "cachecol": ("303034", "482f39", "783c45"),
    "fio": ("3e3d42", "67404b", "914d52"),
    "pele": ("27282c", "40343a", "845448"),
    "rosto": ("090a0d", "0d0d12", "121017"),
    "cabelo": ("191a1f", "211f29", "28232d"),
    "reflexo": ("323338", "36323e", "4a404a"),
    "tinta": ("0b0b0e", "101016", "131318"),
    "po": ("67676a", "807980", "92808d"),
    "risco": ("a6a6a4", "bcafb2", "cbbba9"),
    "sapato": ("212228", "29262f", "423539"),
    "couro": ("2e2f34", "3b333a", "544044"),
    "metal": ("676669", "746b68", "9f8261"),
}
ALIAS = {"sola": "tinta", "costura": "po", "unha": "couro", "cadarco": "pesponto"}


def png(caminho, cores):
    """Grava as amostras sRGB sem aplicar a transformação de cor do visor."""

    def bloco(tipo, dados):
        return (
            struct.pack(">I", len(dados)) + tipo + dados + struct.pack(">I", zlib.crc32(tipo + dados))
        )

    h, w, _ = cores.shape
    linhas = b"".join(b"\0" + l.tobytes() for l in cores)
    caminho.write_bytes(
        b"\x89PNG\r\n\x1a\n"
        + bloco(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
        + bloco(b"IDAT", zlib.compress(linhas, 7))
        + bloco(b"IEND", b"")
    )


def pigmentos():
    pasta = PASTA / "cores"
    pasta.mkdir(parents=True, exist_ok=True)
    y, x = np.mgrid[0:64, 0:1024]
    luz = x / 1023
    for i, estado in enumerate(["vazio", "vestigio", "lembranca"]):
        rng = np.random.default_rng(421)
        linhas = []
        for nome, tons in PIGMENTOS.items():
            cor = np.array(tuple(bytes.fromhex(tons[i])))
            valor = 0.134 + 1.54 * luz**1.5
            rastro = np.zeros_like(valor)
            for _ in range(96):
                u = rng.uniform(0, 1024)
                v = rng.uniform(-8, 72)
                q = (x - u) / rng.uniform(9, 108)
                s = (y - v + q * rng.uniform(-16, 20)) / rng.uniform(0.7, 7)
                rastro += (q * q + s * s < 1) * rng.uniform(-0.037, 0.051)
            trama = 0.028 * np.sin(x * 1.41 + y * 2.07) + 0.025 * np.sin(y * 1.22 - x * 0.71)
            valor *= 1 + rastro + trama + rng.normal(0, 0.034, x.shape)
            recorte = np.maximum(0, (luz - 0.69) / 0.31) ** 2
            tinta = cor * valor[:, :, None] + recorte[:, :, None] * [61, 60, 62]
            if nome in ("rosto", "tinta"):
                tinta = cor * valor[:, :, None] + recorte[:, :, None] * 6
            linhas.append(np.clip(tinta, 3, 249).astype("uint8"))
        png(pasta / ("heroi_" + estado + ".png"), np.vstack(linhas))


class Figura:
    def __init__(self):
        self.vertices = []
        self.pesos = []
        self.faces = []
        self.superficies = []

    def pintar(self, mesh):
        # Oclusão ambiente de pequeno alcance, no espaço da malha em repouso.
        # Exclui-se o próprio fio de grafite nas amostras junto à superfície.
        normais = np.empty(len(mesh.vertices) * 3, dtype="f")
        mesh.vertices.foreach_get("normal", normais)
        normais = normais.reshape(-1, 3)
        pts = np.array(self.vertices)
        luz = normais @ np.array([-0.47, -0.48, 0.74])
        refletida = normais @ np.array([0.79, 0.39, 0.45])
        recorte = normais @ np.array([0.26, -0.84, 0.47])
        energia = (
            0.365 + 0.425 * luz + 0.24 * np.maximum(0, refletida) + 0.157 * np.maximum(0, recorte) ** 5
        )
        arvore = BVHTree.FromPolygons(self.vertices, self.faces)
        ocorrencias = np.zeros(len(pts))
        direcoes = [
            Vector((cos(2.4 * i), sin(2.4 * i), 0.13 + (i % 4) * 0.36)).normalized() for i in range(10)
        ]
        for j, v in enumerate(mesh.vertices):
            n = v.normal
            org = v.co + 0.0015 * n
            u = n.orthogonal().normalized()
            b = n.cross(u)
            for dx, dy, dz in direcoes:
                dist = arvore.ray_cast(org, u * dx + b * dy + n * dz, 0.045)[3]
                if dist is not None:
                    ocorrencias[j] += 1 - dist / 0.045
        x, y, z = pts.T
        tecido = (
            0.53 * np.sin(48 * x - 33 * y + 11 * z)
            + 0.24 * np.sin(78 * y + 89 * z)
            + 0.19 * np.sin(145 * x + 45 * z)
        )
        energia -= 0.023 * ocorrencias
        # Quebra de cor direcional e pequenas falhas do grafite.
        quina = 0.021 * np.sign(np.sin(121 * x - 65 * y - 77 * z + 0.49 * np.sin(129 * z)))
        fibra = 0.024 * np.sin(347 * y + 499 * z + 199 * x)
        energia += 0.054 * tecido + quina + fibra + 0.022 * np.sin(66 * x + 81 * y + 39 * z)
        energia += 0.076 * np.maximum(0, luz) ** 7
        indices = {nome: i for i, nome in enumerate(PIGMENTOS)}
        a = np.empty(len(mesh.loops), dtype=np.int32)
        mesh.loops.foreach_get("vertex_index", a)
        n = np.empty(len(self.faces), dtype=np.int32)
        mesh.polygons.foreach_get("loop_total", n)
        slots = np.repeat([indices[ALIAS.get(nome, nome)] for nome, _ in self.superficies], n)
        u = energia[a]
        for nome, base_cor, contraste in [
            ("tinta", 0.32, 0.44),
            ("rosto", 0.36, 0.56),
            ("metal", 0.61, 0.85),
            ("risco", 0.76, 0.43),
            ("po", 0.64, 0.47),
            ("fio", 0.49, 0.72),
            ("reflexo", 0.49, 0.76),
            ("cabelo", 0.447, 1.13),
        ]:
            idx = slots == indices[nome]
            u[idx] = base_cor + (u[idx] - 0.4) * contraste
        uv = mesh.uv_layers.new(name="pigmento")
        coords = np.stack(
            [np.clip(u, 0.018, 0.991), 1 - (slots + 0.50 + 0.37 * tecido[a]) / 16], axis=1
        )
        uv.data.foreach_set("uv", np.ascontiguousarray(coords, dtype="f").ravel())

    def montar(self, rig):
        cabeca(self)
        vestir(self)
        extremidades(self)
        assert len(self.pesos) == len(self.vertices)
        assert len(self.faces) == len(self.superficies)
        mesh = bpy.data.meshes.new("corpo")
        mesh.from_pydata(self.vertices, [], self.faces)
        mesh.polygons.foreach_set("use_smooth", np.array([s for _, s in self.superficies], dtype=bool))
        mesh.update()
        self.pintar(mesh)
        obj = bpy.data.objects.new("corpo", mesh)
        bpy.context.collection.objects.link(obj)
        grupos = {b.name: obj.vertex_groups.new(name=b.name) for b in rig.data.bones}
        for i, pesos in enumerate(self.pesos):
            for nome, peso in pesos.items():
                if peso > 0:
                    grupos[nome].add([i], peso, "REPLACE")
        obj.parent = rig
        obj.modifiers.new("esqueleto", "ARMATURE").object = rig
        mat = base.material("grafite_vazio", "ffffff")
        mat.use_backface_culling = False
        tree = mat.node_tree
        tex = tree.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(str(PASTA / "cores/heroi_vazio.png"))
        tree.links.new(tex.outputs[0], tree.nodes["Principled BSDF"].inputs["Base Color"])
        mesh.materials.append(mat)
        mesh.calc_loop_triangles()
        print("Triângulos", len(mesh.loop_triangles))
        return obj


def rot(eixo, graus):
    return Quaternion(eixo, radians(graus))


def pe(x, y, z=0, giro=0):
    return x, y, z, giro


def pose(
    h=0.895,
    frente=8,
    giro=-8,
    lado=0,
    e=(-12, 24, 16),
    d=(5, 17, 20),
    esq=pe(0.12, 0.145),
    dir=pe(-0.14, -0.14),
    pano=14,
    vento=-28,
    ponta=5,
    desloc=0,
    olhar=0,
    bacia=0,
    cauda=0,
):
    # Ombro, flexão do cotovelo e abertura. Os pés usam alvos no chão.
    return np.array(
        [h, frente, giro, lado, *e, *d, *esq, *dir, pano, vento, ponta, desloc, olhar, bacia, cauda],
        dtype=float,
    )


def colocar(rig, quadro, p):
    h, frente, giro, lado = p[:4]
    pano, vento, ponta, desloc, olhar, bacia, cauda = p[18:]
    ossos = rig.data.bones
    orient = {}

    def osso(nome, q):
        # Todas as direções são definidas em coordenadas do palco.
        b = ossos[nome]
        if b.parent:
            local = orient[b.parent.name].inverted() @ q
        else:
            local = q
        orient[nome] = q
        base_local = b.matrix_local.to_quaternion()
        canal = rig.pose.bones[nome]
        canal.rotation_mode = "QUATERNION"
        ang = base_local.inverted() @ local @ base_local
        if quadro and ang.dot(canal.rotation_quaternion) < 0:
            ang.negate()
        canal.rotation_quaternion = ang
        canal.keyframe_insert("rotation_quaternion", frame=quadro, group=nome)

    pelvis = rot(Z, bacia) @ rot(X, lado * 0.19)
    osso("quadril", pelvis)
    raiz = rig.pose.bones["quadril"]
    raiz.location = ossos["quadril"].matrix_local.to_3x3().inverted() @ Vector((0, desloc, h - 0.93))
    raiz.keyframe_insert("location", frame=quadro, group="quadril")
    peito = rot(Z, giro) @ rot(X, lado) @ rot(Y, frente)
    osso("tronco", peito)
    osso("cabeca", rot(Z, giro * 0.22) @ rot(X, lado * 0.43) @ rot(Y, olhar + frente * 0.28 + 4))
    osso("cachecol", rot(Z, vento) @ rot(Y, pano) @ rot(X, cauda))
    osso("ponta_cachecol", rot(Z, vento + cauda * 0.63) @ rot(Y, pano + ponta) @ rot(X, cauda - 14))
    for j, (l, s) in enumerate(base.LADOS.items()):
        ombro, cotovelo, abertura = p[4 + 3 * j : 7 + 3 * j]
        braco = rot(Z, giro * 0.74) @ rot(X, s * abertura) @ rot(Y, -ombro)
        ante = braco @ rot(Y, -cotovelo)
        osso("braco_" + l, braco)
        osso("antebraco_" + l, ante)
        osso("mao_" + l, ante @ rot(Y, 8 + cauda * 0.16) @ rot(X, 7 * s))
        # IK espacial de duas juntas. O polo vira para fora no passo lateral.
        x, y, z, ang = p[10 + 4 * j : 14 + 4 * j]
        coxa, canela = ossos["coxa_" + l], ossos["canela_" + l]
        z = max(z, 0.13 * (cos(radians(ang)) - 1) + (0.194 if ang > 0 else -0.069) * sin(radians(ang)))
        topo = Vector((0, desloc, h)) + pelvis @ Vector((0, 0.082 * s, 0))
        tornozelo = Vector((x, y, 0.13 + z)) - topo
        direcao = tornozelo.normalized()
        polo = Vector((1, s * (0.09 + abs(y) * 0.76), 0))
        if abs(lado) > 42:
            polo = Vector((0.35, s, 0.12))
        tangente = (polo - direcao * polo.dot(direcao)).normalized()
        a, b = coxa.length, canela.length
        r = max(0.065, min(a + b - 0.0001, tornozelo.length))
        l1 = (r * r + a * a - b * b) / (2 * r)
        joelho = l1 * direcao + sqrt(max(0, a * a - l1 * l1)) * tangente
        osso("coxa_" + l, (coxa.tail_local - coxa.head_local).rotation_difference(joelho))
        osso(
            "canela_" + l,
            (canela.tail_local - canela.head_local).rotation_difference(r * direcao - joelho),
        )
        osso("pe_" + l, rot(Z, 9 * s + bacia * 0.38) @ rot(Y, ang))


def ciclo(t, modo):
    a = tau * t
    f = sin(a)
    if modo == "parado":
        return pose(
            0.895 + 0.007 * f,
            6 + 2.3 * cos(a),
            -8 + 3 * f,
            2 * sin(a + 0.6),
            (-10 + 4 * f, 19 + 2 * cos(a), 9),
            (-6 - 3 * f, 14, 11 + 2 * f),
            pano=14 + 7 * sin(a - 0.7),
            vento=-37 + 11 * cos(a),
            ponta=11 * sin(a - 1.4),
            desloc=0.016 * sin(a),
            olhar=8 + 2 * cos(a - 0.7),
            bacia=4,
            cauda=11 * sin(a - 2),
        )
    lateral = modo.startswith("andar_lado")
    corrida = modo == "correr"
    sinal = -1 if modo in ("andar_tras", "andar_lado_d") else 1

    def passada(phase, s):
        k = phase % 1
        dur = 0.39 if corrida else 0.57
        dist = 0.34 if corrida else 0.231
        if k < dur:
            x = dist * (1 - 2 * k / dur)
            z = inclinacao = 0
        else:
            v = (k - dur) / (1 - dur)
            x = -dist * cos(pi * v)
            z = (0.34 if corrida else 0.119) * sin(pi * v) ** 1.4
            inclinacao = (47 if corrida else 23) * sin(tau * v) * sin(pi * v)
        if lateral:
            return pe(0.08 * s, 0.205 * s + x * 0.61 * sinal, z * 0.74, inclinacao * 0.32)
        return pe(x * sinal, (0.10 + 0.036 * sin(tau * k)) * s, z, inclinacao * sinal)

    swing = -cos(a - 0.21) * sinal
    b = cos(2 * a + 0.24)
    return pose(
        (0.867 if corrida else 0.882) + (0.052 if corrida else 0.024) * b,
        (27 if corrida else 11) + 4 * sin(2 * a),
        (-26 if corrida else -16) * swing,
        -f * 6 + (sinal * 10 if lateral else 0),
        (-22 + swing * (58 if corrida else 34), 43 + 12 * f, 26 + 8 * f),
        (-18 - swing * (57 if corrida else 29), 31 - 13 * f, 23 - 7 * f),
        passada(t, 1),
        passada(t + 0.5, -1),
        pano=(40 if corrida else 22) + 7 * sin(2 * a - 0.7),
        vento=-26 + 13 * sin(a - 0.4),
        ponta=16 * sin(2 * a - 2),
        desloc=-0.025 * f,
        olhar=-5,
        bacia=10 * swing,
        cauda=19 * cos(a - 0.7),
    )


def transicao(chaves, n):
    # Hermite cúbico com espaçamentos autorais para antecipação e recuperação.
    for f in range(n + 1):
        t = f / n
        j = next(k for k in range(1, len(chaves)) if chaves[k][0] >= t)
        t0, a = chaves[j - 1]
        t1, b = chaves[j]
        u = (t - t0) / (t1 - t0)
        antes, v = chaves[max(0, j - 2)]
        depois, w = chaves[min(len(chaves) - 1, j + 1)]
        da = (b - v) * (t1 - t0) / (t1 - antes) if j > 1 and not np.array_equal(a, b) else 0
        db = (
            (w - a) * (t1 - t0) / (depois - t0)
            if j + 1 < len(chaves) and not np.array_equal(w, b)
            else 0
        )
        yield a + (b - a) * u * u * (3 - 2 * u) + u * (1 - u) * ((1 - u) * da - u * db)


def clipes():
    for nome, n in [
        ("parado", 60),
        ("andar", 30),
        ("correr", 20),
        ("andar_lado_e", 30),
        ("andar_lado_d", 30),
        ("andar_tras", 30),
    ]:
        yield nome, True, [ciclo((i % n) / n, nome) for i in range(n + 1)]
    idle = ciclo(0, "parado")
    baixo = pose(
        0.644,
        43,
        -24,
        -10,
        (-58, 21, 36),
        (45, 19, 27),
        pe(0.25, 0.17),
        pe(-0.31, -0.18, 0.06, 23),
        54,
        -36,
        21,
    )
    impulso = pose(
        0.93,
        17,
        18,
        7,
        (74, 35, 32),
        (-51, 16, 22),
        pe(-0.24, 0.1, 0.064, 31),
        pe(0.28, -0.15, 0.36, 32),
        -9,
        -36,
        12,
        olhar=-21,
    )
    ar = pose(
        0.85,
        12,
        24,
        11,
        (105, 21, 45),
        (-39, 24, 63),
        pe(-0.38, 0.14, 0.237, 54),
        pe(0.27, -0.18, 0.41, 29),
        -11,
        -38,
        -16,
        olhar=-16,
    )
    topo = pose(
        0.82,
        19,
        -7,
        -7,
        (55, 21, 68),
        (16, 32, 77),
        pe(-0.24, 0.24, 0.307, 60),
        pe(0.31, -0.14, 0.29, 15),
        28,
        -51,
        -25,
        olhar=0,
        cauda=22,
    )
    queda = pose(
        0.852,
        11,
        -22,
        -12,
        (-6, 33, 83),
        (31, 18, 61),
        pe(0.16, 0.2, 0.038, -9),
        pe(-0.327, -0.15, 0.23, 47),
        67,
        -42,
        6,
        cauda=18,
    )
    contato = pose(
        0.855,
        23,
        -8,
        -4,
        (-24, 16, 60),
        (20, 28, 55),
        pe(0.18, 0.158),
        pe(-0.24, -0.12, 0.05, 20),
        81,
        -32,
        23,
    )
    corre = ciclo(0.2, "correr")
    rasgo = pose(
        0.61,
        75,
        9,
        5,
        (-61, 5, 31),
        (-76, 8, 22),
        pe(-0.61, 0.16, 0.10, 38),
        pe(0.09, -0.23, 0.27, 44),
        38,
        -17,
        13,
        olhar=-35,
    )
    deslize = pose(
        0.224,
        51,
        -44,
        54,
        (-13, 32, 63),
        (43, 49, 52),
        pe(0.77, 0.21, 0.009, -8),
        pe(0.249, -0.33, 0.016, 6),
        28,
        -16,
        6,
        olhar=-26,
    )
    meio = pose(
        0.205,
        60,
        -25,
        61,
        (-23, 36, 70),
        (61, 34, 63),
        pe(0.76, 0.194, 0.015, -13),
        pe(0.221, -0.343, 0.022, 8),
        20,
        -49,
        23,
        olhar=-25,
        cauda=17,
    )
    fim = pose(
        0.297,
        44,
        -35,
        46,
        (4, 36, 55),
        (57, 38, 61),
        pe(0.701, 0.18, 0.012, -11),
        pe(0.16, -0.31, 0.03, 11),
        45,
        -31,
        -24,
        olhar=-21,
    )
    recuo = pose(0.766, -23, 29, -13, (38, 51, 9), (-53, 24, 42), pano=31, vento=-48, olhar=-25)
    chao = pose(
        0.177,
        -95,
        3,
        -7,
        (-23, 21, 68),
        (-58, 13, 57),
        pe(0.716, 0.26, 0, -56),
        pe(0.562, -0.26, 0, -46),
        38,
        -40,
        1,
        olhar=-54,
    )
    subir = pose(
        0.93,
        -12,
        35,
        6,
        (48, 31, 40),
        (123, 18, 30),
        pe(-0.24, 0.17, 0.112, 48),
        pe(0.18, -0.18, 0.12, 48),
        -7,
        -24,
        -19,
    )
    giro = pose(
        0.799,
        32,
        -52,
        -13,
        (38, 26, 57),
        (54, 32, 45),
        pe(0.24, 0.14, 0.178),
        pe(-0.32, -0.18, 0.22, 39),
        52,
        -18,
        11,
    )
    queda_reta = pose(
        0.86,
        39,
        4,
        -6,
        (46, 26, 53),
        (-17, 7, 12),
        pe(-0.18, 0.13, 0.152, 48),
        pe(0.19, -0.12, 0.12, 37),
        74,
        -17,
        8,
    )
    impacto = pose(
        0.508,
        57,
        13,
        4,
        (-58, 22, 68),
        (-7, 18, 12),
        pe(-0.38, 0.18, 0.08, 41),
        pe(0.23, -0.15),
        83,
        -23,
        31,
    )
    for nome, n, chaves in [
        ("pulo_subindo", 8, [(0, corre), (0.39, impulso), (1, ar)]),
        ("pulo_topo", 8, [(0, ar), (0.54, topo), (1, queda)]),
        ("pulo_caindo", 8, [(0, queda), (1, contato)]),
        ("pousar", 8, [(0, contato), (0.29, baixo), (0.79, corre), (1, idle)]),
        ("dash", 6, [(0, baixo), (0.34, rasgo), (0.72, rasgo + 0.22 * (corre - rasgo)), (1, corre)]),
        ("deslizar", 16, [(0, deslize), (0.36, meio), (1, fim)]),
        ("dano", 10, [(0, idle), (0.25, recuo), (0.69, baixo), (1, idle)]),
        (
            "cair",
            30,
            [
                (0, idle),
                (0.19, recuo),
                (0.57, pose(0.395, -38, 8, -20, pano=38)),
                (0.82, chao),
                (1, chao),
            ],
        ),
        ("golpe_cima", 12, [(0, idle), (0.34, baixo), (0.69, subir), (1, ar)]),
        ("golpe_ar", 10, [(0, ar), (0.36, topo), (0.69, giro), (1, queda)]),
        (
            "mergulho",
            16,
            [
                (0, queda),
                (0.21, queda_reta),
                (0.375, queda_reta),
                (0.56, impacto),
                (0.78, baixo),
                (1, idle),
            ],
        ),
    ]:
        yield nome, False, list(transicao(chaves, n))
    for familia, ritmo, abertura, duas in [
        ("espada", 1, 1, False),
        ("adagas", 0.82, 1.13, False),
        ("machado", 1.15, 0.8, True),
        ("lanca", 0.92, 0.53, True),
        ("arco", 0.86, 0.65, False),
        ("corrente", 1.1, 1.38, False),
    ]:

        def gesto(fase, h, torcao, alto, amplitude, balanco):
            g = torcao * ritmo
            s = amplitude * abertura
            esquerdo = (-alto * 0.38, 33, 33 + s * 0.42)
            direito = (alto, 26 - 9 * fase, s)
            if familia == "adagas":
                esquerdo = (98 - alto, 23, 87 - s * 0.6)
            if duas:
                esquerdo = (alto + 14, 34, -19)
                direito = (alto, 18, -10 + s * 0.37)
            if familia == "arco":
                esquerdo = (52, 115 - 50 * fase, 39)
                direito = (78 + fase * 12, 8, s * 0.28)
            return pose(
                h,
                balanco,
                g,
                12 * sin(radians(g)),
                esquerdo,
                direito,
                pe(0.26, 0.19),
                pe(-0.245, -0.17),
                23 + 17 * fase,
                -39 + g * 0.51,
                27 * fase,
                desloc=0.067 * fase,
                bacia=g * 0.24,
                cauda=-g * 0.54,
            )

        a = gesto(-1, 0.77, -52, 27, 72, 26)
        b = gesto(0, 0.816, 4, 81, 39, 24)
        c = gesto(1, 0.77, 61, 47, 17, 31)
        d = gesto(1, 0.758, 58, 89, 9, 14)
        e = gesto(-1, 0.817, -54, 85, 60, 11)
        f = gesto(-1, 0.796, -41, 137, 45, -11)
        g = gesto(0.3, 0.64, 14, 42, 24, 49)
        combos = [
            [(0, idle), (0.32, a), (0.61, b), (1, c)],
            [(0, c), (0.23, d), (0.53, b), (1, e)],
            [(0, e), (0.41, f), (0.67, g), (0.79, c), (1, idle)],
        ]
        for j, seq in enumerate(combos):
            nome = "golpe_" + str(j + 1)
            frames = list(transicao(seq, [12, 11, 14][j]))
            if familia == "espada":
                yield nome, False, frames
                if not j:
                    yield "atacar", False, frames
            else:
                yield nome + "_" + familia, False, frames
        if familia == "arco":
            yield "tiro", False, list(
                transicao([(0, idle), (0.45, a), (0.63, b), (0.72, c), (1, idle)], 12)
            )


def animar(rig):
    dados = rig.animation_data_create()
    for nome, laco, amostras in clipes():
        acao = bpy.data.actions.new(nome)
        acao.use_fake_user = True
        acao.use_cyclic = laco
        dados.action = acao
        for i, p in enumerate(amostras):
            colocar(rig, i, p)
        for curva in acao.fcurves:
            for chave in curva.keyframe_points:
                chave.interpolation = "LINEAR"
    dados.action = None
    for b in rig.pose.bones:
        b.matrix_basis = Quaternion().to_matrix().to_4x4()
    bpy.context.view_layer.update()


def main():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    cena = bpy.context.scene
    cena.render.fps = 30
    cena.frame_start = 0
    rig = base.rig()
    pigmentos()
    corpo = Figura().montar(rig)
    animar(rig)
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    corpo.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.export_scene.gltf(
        filepath=str(PASTA / "heroi_3d.glb"),
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_force_sampling=False,
        export_optimize_animation_size=False,
    )


if __name__ == "__main__":
    main()

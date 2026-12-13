"""A8. Executar no Blender 4.3 com --factory-startup --python arte/blender/heroi_3d.py.

O A2 fornece as proporções, as mãos e o esqueleto. O atlas de grafite tem
oito linhas de pigmentos e quatro colunas de luz pintada por pigmento.
"""

from pathlib import Path
from math import cos, sin, radians, tau, pi, sqrt
import sys

import bpy
import numpy as np
from mathutils import Vector, Quaternion

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import protagonista as base

PASTA = Path(__file__).resolve().parents[1] / "entrada" / "a8"
RNG = np.random.default_rng(31)
EIXOS = [Vector(v) for v in [(1, 0, 0), (0, 1, 0), (0, 0, 1)]]
X, Y, Z = EIXOS
TRONCO = {"tronco": 1}
ORIGINAL = base.Modelo


def faixa(m, pontos, larguras, cor, pesos, eixo=Z):
    """Traço cônico com o seu próprio plano no espaço."""
    for j, (p, w) in enumerate(zip(pontos, larguras)):
        i = len(m.vertices)
        v = (Vector(pontos[min(j + 1, len(pontos) - 1)]) - Vector(pontos[max(0, j - 1)])).normalized()
        n = (eixo - v * eixo.dot(v)).normalized()
        for s in (-1, 1):
            m.vertices.append(tuple(Vector(p) + n * s * w))
            m.pesos.append(pesos if isinstance(pesos, dict) else pesos[j])
        if j:
            m.faces.append((i - 2, i - 1, i + 1, i))
            m.superficies.append((cor, False))


def orbita(a, r=1, x=-0.13):
    return (x, r * (0.069 * cos(a) - 0.071 * sin(a)), 1.235 + r * (0.027 * cos(a) + 0.103 * sin(a)))


def casaco(m):
    # Frente e costas unidas também na borda interna. A abertura é vazada.
    n = 24
    inicio = len(m.vertices)
    for lado in (-1, 1):
        for nivel in range(4):
            for i in range(n):
                a = tau * i / n
                _, y, z = orbita(a, 0.86 + 0.097 * sin(7 * a))
                dy = y
                dz = z - 1.235
                r = (abs(dy / 0.184) ** 4 + abs(dz / (0.174 if dz > 0 else 0.266)) ** 4) ** (-0.25)
                t = [0, 0.18, 0.73, 1][nivel]
                y *= 1 + (r - 1) * t
                z += dz * (r - 1) * t
                if z < 1.12:
                    z -= (0.013 + 0.065 * (i % 2) + 0.018 * sin(2 * a)) * t
                    y *= 0.89
                if nivel == 3:
                    x = -0.009
                else:
                    x = -0.009 + lado * (
                        [0.081, 0.129, 0.109][nivel]
                        + 0.012 * sin(5 * a + nivel)
                        - 0.017 * abs(y / 0.18) ** 2
                    )
                m.vertices.append((x, y, z))
                w = min(0.69, max(0, (1.13 - z) * 3))
                m.pesos.append({"tronco": 1 - w, "quadril": w})
    for i in range(n):

        def unir(j, k, cor):
            b = (i + 1) % n
            m.faces.append(
                (inicio + j * n + i, inicio + j * n + b, inicio + k * n + b, inicio + k * n + i)
            )
            m.superficies.append((cor, False))

        for j, k in [(0, 1), (1, 2), (2, 3), (7, 6), (6, 5), (5, 4), (4, 0)]:
            unir(j, k, "tinta" if j == 4 else "casaco")
    for i in range(12):
        a = i * 2.3
        pts = [
            orbita(
                a + t * (3.7 + i % 4 * 0.52),
                0.78 + i * 0.066 + 0.21 * cos(5 * t + i),
                -0.149 + 0.011 * sin(t * 4 + i),
            )
            for t in np.linspace(0, 1, 14)
        ]
        faixa(
            m,
            pts,
            [0.00015 + (0.004 if i < 4 else 0.0018) * sin(pi * t) for t in np.linspace(0, 1, 14)],
            "risco" if i % 3 != 1 else "tinta",
            TRONCO,
            Vector((0.1, cos(a), sin(a))),
        )
    # Abas assimétricas das costas.
    for i in range(9):
        y = (i - 4) * 0.038
        pontos = [
            (-0.091, y, 1.16),
            (-0.118, y - 0.017, 1.05),
            (-0.14, y + 0.025, 0.973),
            (-0.19 - 0.044 * cos(i), y + 0.118 + 0.079 * cos(i), 0.866 + 0.084 * sin(4 * i)),
        ]
        faixa(
            m,
            pontos,
            [0.008, 0.043, 0.034, 0.0002],
            "casaco" if i % 4 else "calca",
            [TRONCO, TRONCO, {"tronco": 0.7, "quadril": 0.3}, {"quadril": 0.67, "tronco": 0.33}],
            Y,
        )


def grafite(m):
    # Fios de cachecol, incluindo fitas que se desprendem lateralmente.
    # Grafite quebrado nas bordas dos ombros e da gola.
    for i in range(15):
        s = (-1) ** i
        ts = np.linspace(0, 1, 12)
        pts = [
            (
                -0.106 - 0.095 * t + 0.035 * cos(i + t * 5),
                s * (0.095 + 0.18 * t + 0.056 * sin(7 * t + i)),
                1.366
                + 0.045 * cos(t * 5 + i)
                - (0.09 + 0.44 * (i % 5) / 5) * t
                + 0.053 * sin(t * 9 + i),
            )
            for t in ts
        ]
        faixa(
            m,
            pts,
            [0.0001 + sin(pi * t) * (0.003 if i % 3 else 0.006) for t in ts],
            "tinta" if i % 4 else "risco",
            [{"tronco": 1 - 0.61 * t, "quadril": 0.61 * t} for t in ts],
            Y,
        )
    for i in range(19):
        f = i / 18
        ts = np.linspace(0, 1, 11)
        pts = [
            (
                -0.074 - (0.48 + 0.32 * f) * t,
                0.036 + 0.19 * t + 0.11 * sin(t * 6 + i * 0.21) * t,
                1.421 - t * (0.16 + 0.36 * f) + t * 0.09 * cos(t * 8 + i * 0.3),
            )
            for t in ts
        ]
        larg = [
            0.00012
            + (0.021 if i in (3, 7, 10) else 0.0028) * (1 - t) ** 0.6 * (0.65 + sin(t * 9 + i) * 0.34)
            for t in ts
        ]
        faixa(
            m,
            pts,
            larg,
            "risco" if i % 7 == 0 else "cachecol",
            [{"cachecol": 1 - min(1, t * 2.1), "ponta_cachecol": min(1, t * 2.1)} for t in ts],
            Vector((0, 0.35, 1)),
        )
    # Mechas em curva que quebram a silhueta inclusive de frente.
    for i in range(24):
        a = tau * i / 24
        z = 1.645 + 0.058 * sin(i * 2.3) + 0.014 * cos(a)
        pts = [
            (0.014 + 0.136 * cos(a), 0.118 * sin(a), z),
            (0.014 + 0.16 * cos(a + 0.35), 0.15 * sin(a + 0.35), z + 0.047),
            (-0.01 + 0.16 * cos(a + 0.59), 0.161 * sin(a + 0.59), z + 0.049),
            (-0.078 + 0.16 * cos(a + 0.89), 0.168 * sin(a + 0.89), z + 0.019 + 0.049 * sin(3 * a)),
        ]
        faixa(m, pts, [0.021, 0.028, 0.017, 0.0004], "cabelo", {"cabeca": 1})
    for s, lado in [(1, "e"), (-1, "d")]:
        for j in range(31):
            k = j % 4
            b = ["cabeca", "braco_" + lado, "coxa_" + lado, "canela_" + lado][k]
            z = [1.69, 1.364, 0.868, 0.498][k]
            y = [0.092, 0.191, 0.125, 0.101][k] * s
            phase = RNG.uniform(0, tau)
            ts = np.linspace(0, 1, 10)
            pts = [
                (
                    -0.028 - 0.081 * sin(pi * t + phase) - t * (0.11 + 0.078 * cos(phase * 4)),
                    y + s * (0.057 * sin(t * 6 + phase) + (0.026 + 0.069 * sin(phase)) * t),
                    z - t * [0.146, 0.238, 0.315, 0.262][k] + 0.063 * cos(phase + t * 4),
                )
                for t in ts
            ]
            if k >= 2:
                pts = [(0.018 + x * 0.39, y, z) for x, y, z in pts]
            faixa(
                m,
                pts,
                [0.00014 + 0.0025 * (1 - t) for t in ts],
                "risco" if j % 7 == 0 else "tinta",
                {b: 1},
                Vector((0.34, 1, 0.29)),
            )


class Corpo(ORIGINAL):
    def volume(self, aneis, pesos, superficie, faixas_duras=()):
        n = len(aneis[0])
        if superficie == "casaco" and n == 16:
            if len(aneis) == 8:
                casaco(self)
            return
        if superficie == "cachecol" and n == 10:
            # Tecido desalinhado para não cobrir o centro das costas.
            aneis = [[(x, y + 0.19 * max(0, -x - 0.09), z) for x, y, z in anel] for anel in aneis]
        if superficie in ("calca", "casaco") and len(aneis) == 10:
            for j, anel in enumerate(aneis):
                cx, cy, _ = np.mean(anel, axis=0)
                for i, (x, y, z) in enumerate(anel):
                    amp = 0.092 if 1 < j < 8 else 0.027
                    r = 1 + amp * (1.15 + sin(i * 5 + j * 4))
                    anel[i] = (cx + (x - cx) * r, cy + (y - cy) * r, z + amp * 0.13 * sin(2 * i + j))
        if n == 24:
            aneis = [anel[::2] for anel in aneis]
        elif n in (10, 12, 14, 16) or (n == 8 and superficie == "cabelo"):
            aneis = [anel[::2] for anel in aneis]
        super().volume(aneis, pesos, superficie, faixas_duras)

    def fechar(self):
        self.materiais.update(
            tinta=base.material("tinta", "07070a"), risco=base.material("risco", "a9a79d")
        )
        obj = super().fechar()
        mesh = obj.data
        mesh.materials.clear()
        mat = base.material("grafite_vazio", "ffffff")
        mat.use_backface_culling = False
        tree = mat.node_tree
        tex = tree.nodes.new("ShaderNodeTexImage")
        tex.image = bpy.data.images.load(str(PASTA / "cores/heroi_vazio.png"))
        tree.links.new(tex.outputs[0], tree.nodes["Principled BSDF"].inputs["Base Color"])
        mesh.materials.append(mat)
        uv = mesh.uv_layers.new(name="pigmento")
        nomes = ["casaco", "cachecol", "calca", "pele", "cabelo", "sapato", "risco", "tinta"]
        luz = Vector((-0.35, -0.47, 0.81)).normalized()
        for face, (nome, _) in zip(mesh.polygons, self.superficies):
            face.material_index = 0
            idx = nomes.index(nome) if nome != "sola" else 7
            if idx == 3 and face.center.z > 1.43:
                idx = 7
            valor = luz.dot(face.normal)
            grad = int(np.digitize(valor, [-0.36, 0.22, 0.75]))
            if idx == 6:
                grad = 2 + int(valor > 0)
            elif idx == 7:
                grad = 1
            elif idx == 4 and grad == 3 and valor < 0.88:
                grad = 2
            for li in face.loop_indices:
                x, y, z = mesh.vertices[mesh.loops[li].vertex_index].co
                a = face.normal
                u = y if abs(a.x) > abs(a.y) else x
                v = z if abs(a.z) < 0.84 else y + 0.6 * x
                uv.data[li].uv = (
                    (grad + 0.5 + 0.456 * sin(8 * u + z * 1.6)) / 4,
                    1 - (idx + 0.5 + 0.455 * cos(v * 14 + 3 * u)) / 8,
                )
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
        z = max(z, 0.13 * (cos(radians(ang)) - 1) + (0.176 if ang > 0 else -0.058) * sin(radians(ang)))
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
            8 + 2.3 * cos(a),
            -8 + 3 * f,
            2 * sin(a + 0.6),
            (-13 + 4 * f, 22 + 2 * cos(a), 14),
            (4 - 3 * f, 15, 20 + 2 * f),
            pano=14 + 7 * sin(a - 0.7),
            vento=-37 + 11 * cos(a),
            ponta=11 * sin(a - 1.4),
            desloc=0.016 * sin(a),
            olhar=2 * cos(a - 0.7),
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
        16,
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
        35,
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
        -14,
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
    fios_a2 = base.fios
    base.Modelo = Corpo
    base.fios = grafite
    try:
        corpo = base.corpo(rig)
    finally:
        base.Modelo = ORIGINAL
        base.fios = fios_a2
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

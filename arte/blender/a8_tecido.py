"""Alfaiataria, drapeado e linhas de grafite do A8. Distâncias em metros."""

from math import sin, cos, pi, tau, exp, sqrt, copysign
import random
from mathutils import Vector


def suave(x):
    x = min(1, max(0, x))
    return x * x * (3 - 2 * x)


def peso(a, b, t):
    t = suave(t)
    return {a: 1 - t, b: t} if 0 < t < 1 else {b if t else a: 1}


def cintura(z):
    return peso("quadril", "tronco", (z - 0.886) / 0.242)


def sinal(v, k):
    return copysign(abs(v) ** k, v)


def gauss(x):
    return exp(-x * x)


def grade(m, n, k, ponto, ossos, cor, fechar=True, inverter=False):
    ini = len(m.vertices)
    tam = n if fechar else n + 1
    for j in range(k + 1):
        t = j / k
        for i in range(tam):
            a = i / n * tau if fechar else i / n
            p = ponto(a, t)
            m.vertices.append(tuple(p))
            m.pesos.append(ossos(p, t) if callable(ossos) else ossos)
            if j and (fechar or i < n):
                u = ini + j * tam + i
                v = ini + j * tam + (i + 1) % tam
                f = (u - tam, v - tam, v, u)
                m.faces.append(f[::-1] if inverter else f)
                m.superficies.append((cor(a, t) if callable(cor) else cor, True))


def cordao(m, caminho, w, pesos, cor, n=5):
    pts = [Vector(p) for p in caminho]
    eixos = []
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(0, i - 1)]).normalized()
        u = d.orthogonal().normalized() if not i else (u - d * d.dot(u)).normalized()
        eixos.append((u, d.cross(u)))

    def ponto(a, t):
        i = round(t * (len(pts) - 1))
        u, v = eixos[i]
        return pts[i] + (u * cos(a) + v * sin(a)) * (w(t) if callable(w) else w)

    grade(m, n, len(pts) - 1, ponto, pesos, cor)


def friso(m, fn, k, r, b, cor="costura", n=5):
    cordao(m, [fn(i / k) for i in range(k + 1)], r, b, cor, n)


def risco(m, fn, k, w, b, cor, eixo=(0, 1, 0), perfil=0.78):
    def p(u, t):
        largura = w * (0.015 + sin(t * pi) ** perfil)
        return Vector(fn(t)) + Vector(eixo) * (largura * (2 * u - 1))

    grade(m, 1, k, p, b, cor, False)


def interpolar(z, pontos):
    for a, b in zip(pontos, pontos[1:]):
        if z <= b[0]:
            f = max(0, (z - a[0]) / (b[0] - a[0]))
            return tuple(x + (y - x) * f for x, y in zip(a[1:], b[1:]))
    return pontos[-1][1:]


def prega(a, z, altura, amplitude, onda, largura, angulo, abertura):
    d = a - angulo
    delta = (z - altura - onda * sin(d)) / largura
    return amplitude * (gauss(delta) - 0.72 * gauss(delta + 1.56)) * exp((cos(d) - 1) / abertura)


def membros(m, s, lado):
    braco = "braco_" + lado
    ante = "antebraco_" + lado
    coxa = "coxa_" + lado
    canela = "canela_" + lado

    def ombro(p, t):
        z = p[2]
        if z > 1.34:
            return peso(braco, "tronco", (z - 1.34) / 0.102)
        return peso(ante, braco, (z - 1.057) / 0.15)

    def perna(p, t):
        z = p[2]
        if z > 0.81:
            return peso(coxa, "quadril", (z - 0.81) / 0.147)
        return peso(canela, coxa, (z - 0.428) / 0.167)

    # Volume do deltoide e do cotovelo sob o tecido. A boca assenta no punho.
    def manga(a, t, off=0):
        z = 0.954 + 0.497 * t
        x, y, rx, ry = interpolar(
            z,
            [
                (0.954, -0.003, 0.204, 0.047, 0.047),
                (0.983, -0.003, 0.205, 0.069, 0.068),
                (1.022, -0.011, 0.208, 0.076, 0.07),
                (1.111, -0.033, 0.209, 0.08, 0.073),
                (1.162, -0.037, 0.213, 0.082, 0.076),
                (1.222, -0.035, 0.21, 0.074, 0.072),
                (1.33, -0.02, 0.203, 0.087, 0.076),
                (1.39, -0.018, 0.196, 0.085, 0.068),
                (1.424, -0.018, 0.187, 0.063, 0.05),
                (1.451, -0.018, 0.153, 0.013, 0.018),
            ],
        )
        ang = a * s
        ond = 0.0035 * cos(7 * ang + 9 * t) + 0.0028 * sin(11 * ang - 8 * t)
        for h, v, f, ra, an, ab in [
            (1.37, 0.007, -0.084, 0.029, 2, 0.34),
            (1.309, 0.009, -0.059, 0.025, 2, 0.7),
            (1.237, 0.006, 0.073, 0.015, 1, 0.61),
            (1.188, 0.011, 0.034, 0.017, 2.6, 1.4),
            (1.152, 0.012, -0.032, 0.015, 0.6, 0.77),
            (1.113, 0.012, 0.029, 0.012, 0.8, 0.96),
            (1.075, 0.013, -0.05, 0.015, 1.91, 1.44),
            (1.036, 0.011, 0.033, 0.012, 2.5, 1.36),
            (1.007, 0.01, -0.028, 0.012, 0.9, 0.87),
            (0.98, 0.009, 0.018, 0.015, 3.7, 0.84),
        ]:
            ond += prega(ang, z, h + 0.003 * s, v, f, ra, an, ab)
        d = off + ond * suave(t * 16) * suave((1 - t) * 8)
        return x + (rx + d) * cos(a), y * s + (ry + d) * sin(a), z

    grade(m, 40, 63, manga, ombro, "casaco")
    for ofs in [-0.05, 0.05]:
        friso(
            m,
            lambda t: manga(s * (1.78 + ofs + 0.095 * cos(4 * t)), 0.033 + 0.87 * t, 0.0007),
            65,
            0.00088,
            ombro,
            "pesponto",
            4,
        )

    # Punho canelado.
    def punho(a, t):
        r = 0.044 + 0.0037 * t + 0.00125 * cos(a * 32) + 0.004 * sin(pi * t) ** 0.32
        return -0.004 + r * cos(a), s * 0.205 + r * sin(a), 0.919 + 0.056 * t + 0.004 * sin(a * s)

    grade(m, 96, 8, punho, {ante: 1}, "punho")
    for t in [0.09, 0.9]:
        friso(m, lambda f: punho(tau * f, t), 40, 0.0014, {ante: 1}, "pesponto")

    # Calça de corte amplo com compressão no joelho e no peito do pé.
    def calca(a, t, off=0):
        z = 0.128 + t * 0.846
        x, y, rx, ry = interpolar(
            z,
            [
                (0.128, -0.011, 0.09, 0.065, 0.062),
                (0.158, -0.012, 0.09, 0.074, 0.068),
                (0.206, -0.014, 0.09, 0.074, 0.069),
                (0.251, -0.020, 0.091, 0.065, 0.065),
                (0.354, -0.009, 0.09, 0.072, 0.066),
                (0.46, 0.014, 0.089, 0.069, 0.07),
                (0.515, 0.033, 0.088, 0.075, 0.07),
                (0.599, 0.026, 0.09, 0.083, 0.073),
                (0.777, -0.004, 0.093, 0.102, 0.082),
                (0.88, -0.007, 0.092, 0.108, 0.083),
                (0.974, -0.009, 0.08, 0.085, 0.07),
            ],
        )
        ang = s * a
        d = 0.003 * cos(6 * a + z * 5) + 0.003 * sin(9 * a - z * 6)
        for h, v, f, ra, an, ab in [
            (0.845, 0.012, 0.076, 0.021, 3, 0.45),
            (0.79, 0.007, -0.083, 0.023, 0.6, 0.53),
            (0.68, 0.008, -0.105, 0.022, 2.4, 0.42),
            (0.599, 0.006, 0.072, 0.015, 0, 0.8),
            (0.55, 0.007, -0.058, 0.018, 2.3, 1.1),
            (0.507, 0.009, 0.047, 0.014, 2.7, 0.74),
            (0.478, 0.01, -0.036, 0.017, 1.4, 0.82),
            (0.443, 0.009, -0.042, 0.016, 3, 0.56),
            (0.39, 0.007, 0.079, 0.023, 1, 0.61),
            (0.282, 0.011, 0.067, 0.026, 1.5, 0.57),
            (0.224, 0.011, -0.04, 0.014, 1, 1),
            (0.197, 0.012, 0.033, 0.012, 1.8, 1.04),
            (0.171, 0.01, -0.023, 0.015, 4, 1.2),
        ]:
            d += prega(ang, z, h + 0.004 * s, v, f, ra, an, ab)
        r = off + d * suave(t * 12) * suave((1 - t) * 7)
        return x + (rx + r) * sinal(cos(a), 0.9), s * y + (ry + r) * sinal(sin(a), 0.9), z

    grade(m, 40, 80, calca, perna, "calca")
    for ang in (1.644, 1.72):
        friso(m, lambda t: calca(ang * s, t * 0.948, 0.001), 82, 0.00115, perna, "pesponto", 4)
    for u in (0.007, 0.025):
        friso(m, lambda t: calca(t * tau, u, 0.002), 44, 0.002, perna, "punho")
    for ang in [1.39, 1.45]:
        friso(
            m,
            lambda t: calca(s * (ang - 0.79 * t), 0.909 - 0.178 * t, 0.002),
            28,
            0.0016,
            perna,
            "punho",
        )
    # Traços que se soltam das costuras.
    rng = random.Random(101 + s)
    for fn, pesos in [(manga, ombro), (calca, perna)]:
        for i in range(23):
            a = s * rng.uniform(0.8, 3.58)
            h = rng.uniform(0.29, 0.86)
            comprimento = rng.uniform(0.12, 0.32)

            def fio(t):
                x, y, z = fn(a + 0.28 * sin(t * 4 + i), max(0.05, h - comprimento * t), 0.001)
                return (
                    x - (0.076 if fn is manga else 0.039) * t * t,
                    y + s * t * (0.026 + 0.035 * sin(i + t * 4)),
                    z,
                )

            risco(
                m,
                fio,
                9,
                rng.uniform(0.0004, 0.0017),
                pesos,
                "reflexo" if i % 6 == 0 else "tinta",
                (0.7, 0.45, 0),
            )


def torax(m):
    # Cada raio liga a abertura oblíqua à borda do molde no plano YZ.
    def regiao(a, t, frente):
        y = 0.067 * cos(a) - 0.077 * sin(a)
        z = 0.025 * cos(a) + 0.099 * sin(a)
        raio = (abs(y / 0.208) ** 5 + abs(z / (0.218 if z > 0 else 0.314)) ** 5) ** (-0.2)
        r = 0.9 + 0.032 * sin(7 * a + 0.1) + 0.017 * cos(11 * a)
        k = r + (raio - r) * t
        z = 1.248 + z * k
        y *= k
        y *= 0.84 + 0.16 * suave((z - 1.039) / 0.298)
        y *= 1 - 0.134 * suave((z - 1.407) / 0.056)
        rx = 0.116 + 0.022 * suave((z - 1.133) / 0.18) + 0.014 * gauss((z - 1.018) / 0.058)
        if frente < 0:
            rx += 0.008
        # Pregas oblíquas espiralam na direção em que o casaco se desfaz.
        p = 0.0045 * cos(a * 13 + 6 * t) + 0.006 * sin(7 * a + 4 * t) + 0.003 * sin(22 * a - 6 * t)
        p += 0.008 * sin(62 * z - 24 * y + 1.5 * sin(24 * y)) * gauss((z - 1.04) / 0.105)
        p += 0.006 * sin(a * 9 + 10 * t) * gauss((z - 1.35) / 0.12)
        x = frente * ((rx + p) * (1 - t**5) ** 0.47 - 0.035 * gauss(t / 0.076))
        x -= 0.013 - 0.018 * suave((z - 1.09) / 0.37)
        if t == 1:
            x = -0.013 + 0.018 * suave((z - 1.09) / 0.37)
        return x, y, z

    osso = lambda p, t: cintura(p[2])
    for s in [-1, 1]:
        grade(m, 124, 32, lambda a, t: regiao(a, t, s), osso, "casaco", inverter=s == 1)

    def abertura(a, t):
        x, y, z = regiao(a, 0, -1)
        X = regiao(a, 0, 1)[0]
        return x + (X - x) * t, y * (1 - 0.076 * sin(pi * t)), z + 0.0045 * sin(a * 7) * sin(pi * t)

    grade(m, 124, 6, abertura, osso, "tinta", inverter=True)

    # Barra e acabamento da cintura sob o casaco.
    def base(a, t):
        r = 0.008 * cos(9 * a + 3 * t) * sin(pi * t)
        return (
            -0.011 + (0.104 + r + 0.014 * t) * cos(a) * (0.29 + 0.71 * suave(t * 2)),
            (0.116 + r + 0.044 * t) * sin(a),
            0.814 + 0.185 * t + 0.042 * sin(a) ** 2 * (1 - t),
        )

    grade(m, 64, 15, base, osso, "calca")

    def barra(a, t):
        r = 0.003 * sin(17 * a) + 0.005 * cos(11 * a + 4 * t) + 0.004 * sin(5 * a)
        return (
            -0.013 + (0.122 + r + 0.01 * t) * cos(a),
            (0.168 + r + 0.012 * t) * sin(a),
            0.914 + 0.095 * t + 0.015 * sin(a * 3 + 0.6),
        )

    grade(m, 96, 10, barra, osso, lambda a, t: "punho" if t < 0.6 else "casaco")
    for t in [0.048, 0.39]:
        friso(m, lambda f: barra(f * tau, t), 78, 0.0013, osso, "pesponto")
    # Faixas nas costas. Comprimentos irregulares e recortes que seguem o viés da lã.
    rng = random.Random(67)
    for i in range(17):
        y = (i / 16 - 0.5) * 0.26
        w = rng.uniform(0.009, 0.026)
        comprimento = rng.uniform(0.105, 0.246)
        d = rng.uniform(0.124, 0.239)

        def tecido(u, t):
            u = 2 * u - 1
            return (
                -0.097 - 0.053 * sin(2.84 * t) - t * 0.087 + 0.003 * u * u + 0.013 * sin(t * 5 + i),
                y + d * t + u * w * (1 - t**2.5),
                1.093 - comprimento * t + 0.027 * u + 0.016 * sin(t * 4 + i),
            )

        grade(m, 4, 12, tecido, osso, "casaco" if i % 3 else "punho", False)
        for j in range(6):
            u = rng.random()

            def risco_aba(t):
                x, y, z = tecido(u, t)
                return x - 0.003 - 0.072 * t * t, y + 0.048 * t * t, z + 0.035 * sin(t * 6 + j) * t

            risco(
                m,
                risco_aba,
                16,
                rng.uniform(0.0006, 0.00152),
                osso,
                ["tinta", "punho", "reflexo", "tinta", "pesponto", "calca"][j],
                (0, 0.3, 0.8),
            )
    # Aba com forro e pesponto. O zíper se abre acima da cintura.
    for s in [-1, 1]:

        def aba(u, t):
            z = 0.917 + 0.524 * t
            y = s * (
                0.006
                + 0.089 * suave((z - 1.067) / 0.149)
                + 0.046 * u
                + 0.011 * t**4
                - 0.012 * sin(12 * t) * t
            )
            x = (
                0.144
                - 0.011 * sin(6 * t)
                + 0.005 * sin(21 * t)
                + 0.004 * cos(6 * u)
                - 0.039 * u * u
                - 0.043 * gauss(t / 0.068)
            )
            return x, y, z

        grade(m, 9, 52, aba, osso, "punho", False, s < 0)
        friso(m, lambda t: aba(0.015, t), 62, 0.0023, osso, "couro")
        friso(m, lambda t: aba(0.15, t), 62, 0.00096, osso, "pesponto")
        for i in range(61):
            t = (i + 0.5) / 61
            friso(m, lambda f: aba(0.062 * f, t), 1, 0.00103, osso, "metal", 4)

        # Bolso enviesado embutido com vivo e reforço.
        def bolso(u, t):
            y = s * (0.148 - 0.079 * t + 0.013 * u)
            return (
                0.115 - 0.036 * gauss(t / 0.29) + 0.012 * sin(pi * u),
                y,
                0.982 + 0.142 * t + 0.006 * u,
            )

        grade(m, 5, 23, bolso, osso, "punho", False, s < 0)
        for u in (0.06, 0.9):
            friso(m, lambda t: bolso(u, t), 18, 0.0015, osso, "pesponto")
        # Linha curva que une o ombro ao corpo do casaco.
        for h in [-0.003, 0.003]:

            def pala(t):
                return (
                    -0.062 - 0.07 * sin(pi * t),
                    s * (0.118 + 0.052 * sin(2 * t) + h),
                    1.451 - 0.247 * t,
                )

            friso(m, pala, 34, 0.0013, osso, "pesponto")
    cordao(m, [(0.126, 0, 1.07), (0.14, 0, 1.067), (0.143, 0, 1.063)], 0.009, osso, "couro", 10)
    for a in [0, 1]:
        friso(
            m,
            lambda f: (0.141 + a * 0.001, 0.008 * cos(f * tau), 1.049 + 0.021 * sin(f * tau)),
            24,
            0.0026,
            osso,
            "metal",
        )
    # Hachura de carvão sobre o tecido, seguindo o corte da peça.
    for i in range(150):
        a = rng.uniform(0, tau)
        d = rng.uniform(0.12, 0.42)
        u = rng.uniform(0.14, 0.76)

        def traco(t):
            x, y, z = regiao(a + d * t, u + 0.19 * t, -1)
            return x - 0.002, y, z

        risco(
            m,
            traco,
            8,
            rng.uniform(0.0004, 0.0016),
            osso,
            ["tinta", "reflexo", "pesponto", "calca", "reflexo"][i % 5],
            (0, 1, -0.18),
        )
    # Órbita interrompida. Os grafismos seguem a torção real do peito.
    for i in range(62):
        a0 = rng.uniform(0, tau)
        comprimento = rng.uniform(1.1, 4.9)
        largo = rng.uniform(0.0004, 0.0021)
        profundidade = rng.uniform(0.002, 0.013)
        ex = rng.uniform(-0.028, 0.29)

        def fio(t):
            a = a0 + t * comprimento
            u = ex + 0.105 * sin(4 * t + i) + 0.16 * t**3
            x, y, z = regiao(a, u, -1)
            return min(x, -0.138) - profundidade + 0.019 * cos(t * 6 + i), y, z

        risco(
            m,
            fio,
            26,
            largo,
            osso,
            ["tinta", "reflexo", "risco", "tinta", "po"][i % 5],
            (0, cos(a0), sin(a0)),
        )
    for i in range(26):
        a0 = rng.uniform(0, tau)
        largura = rng.uniform(0.002, 0.012)

        def fragmento(t):
            a = a0 + t * 0.77
            x, y, z = regiao(a, 0.03 + 0.17 * t * t, -1)
            return x - 0.009, y, z

        risco(
            m,
            fragmento,
            10,
            largura,
            osso,
            ["casaco", "tinta", "punho", "po"][i % 4],
            (0, cos(a0), sin(a0)),
        )


def cachecol(m):
    def gola(p, t):
        return peso("tronco", "cabeca", (p[2] - 1.454) / 0.114)

    grade(
        m,
        42,
        11,
        lambda a, t: (0.019 + 0.012 * t + 0.068 * cos(a), 0.065 * sin(a), 1.398 + 0.194 * t),
        gola,
        "rosto",
    )
    # Duas voltas de lã comprimidas e nervuras que cruzam sob a mandíbula.
    for i in range(3):

        def laco(a, t):
            r = 0.005 * sin(3 * a + 0.21 * i) + 0.004 * sin(a * 9) + 0.012 * sin(t * pi)
            r += 0.005 * sin(t * 5 * pi + sin(a * 4 + i)) + 0.0028 * sin(13 * t * pi + sin(3 * a))
            z = (
                1.413
                + 0.037 * i
                + 0.081 * t
                - 0.029 * cos(a + 0.5)
                + 0.022 * sin(a * 2 + i * 2)
                + 0.006 * cos(5 * a)
            )
            return (0.018 + (0.149 - 0.021 * i + r) * cos(a), (0.138 - 0.014 * i + r) * sin(a), z)

        grade(m, 73, 16, laco, gola, "cachecol")
        for t in (0.035, 0.95):
            friso(m, lambda f: laco(f * tau, t), 74, 0.0016, gola, "fio")

    def peso_cauda(p, t):
        if t < 0.18:
            return peso("tronco", "cachecol", t / 0.18)
        return peso("cachecol", "ponta_cachecol", (t - 0.12) / 0.39)

    rng = random.Random(349)
    for j in range(2):

        def cauda(u, t):
            a = 2 * u - 1
            w = (
                (0.057 + 0.014 * sin(8 * t + j))
                * (1 - 0.81 * suave((t - 0.77) / 0.25))
                * (1 - 0.31 * j)
            )
            f = t * (0.72 - 0.12 * j) + t**4 * (0.051 * sin(12 * u) + 0.043 * cos(23 * u) + 0.03 * a)
            c = 0.60 + 0.71 * sin(t * 6 + j) + 0.3 * j
            r = w * a
            ond = (0.008 * sin(a * 7 + t * 9) + 0.003 * sin(a * 11 + t * 6)) * (1 - 0.61 * t)
            return (
                -0.065 - f,
                0.064 + t * 0.242 + 0.068 * sin(7 * t) * t + j * 0.03 + r * cos(c) - ond * sin(c),
                1.472
                - (0.40 + 0.094 * j) * t
                + 0.098 * sin(8 * t - j * 0.8) * t
                + r * sin(c)
                + ond * cos(c),
            )

        grade(m, 21, 59, cauda, peso_cauda, "cachecol", False)
        for u in [0.01, 0.063, 0.95, 0.99]:
            friso(m, lambda t: cauda(u, t), 61, lambda t: 0.00135 * (1 - 0.8 * t), peso_cauda, "fio", 4)
        for i in range(36):
            u = rng.random()

            def fita(t):
                x, y, z = cauda(u, t)
                return (
                    x - t**3 * (0.124 + 0.09 * sin(2 * i)),
                    y + t * t * 0.093 * sin(i + 7 * t),
                    z + t**2 * 0.137 * sin(t * 6 + 0.42 * i),
                )

            risco(
                m,
                fita,
                34,
                rng.uniform(0.00055, 0.004),
                peso_cauda,
                ["fio", "cachecol", "tinta", "cachecol", "reflexo"][i % 5],
                (0, cos(i), sin(i)),
            )
    # Curvas soltas descrevem o volume de ar deixado pelo movimento.
    for i in range(39):
        phase = rng.uniform(0, tau)
        amp = rng.uniform(0.044, 0.224)
        tam = rng.uniform(0.55, 0.85)

        def onda(t):
            return (
                -0.083 - tam * t,
                0.065 + 0.31 * t + amp * t * sin(t * 6 + phase),
                1.476 - 0.41 * t + amp * sin(7 * t + phase * 0.9) * t + 0.081 * sin(3 * t),
            )

        risco(
            m,
            onda,
            26,
            rng.uniform(0.00041, 0.00127),
            peso_cauda,
            ["reflexo", "tinta", "fio", "tinta", "po"][i % 5],
            (0, cos(phase), sin(phase)),
        )
    for i in range(59):
        s = (-1) ** i
        f = rng.uniform(0.12, 0.44)
        p = rng.uniform(0, tau)

        def curva(t):
            return (
                -0.066 - t * 0.178 + 0.032 * sin(p + 5 * t),
                s * (0.095 + 0.13 * t + 0.049 * sin(4 * t + p)),
                1.424 - t * f + 0.052 * sin(p + 5 * t),
            )

        risco(
            m,
            curva,
            15,
            rng.uniform(0.00038, 0.00154),
            lambda v, t: peso("tronco", "quadril", (0.05 + t * 0.55)),
            ["tinta", "tinta", "reflexo", "po", "tinta"][i % 5],
            (0, 0.65, 0.57),
        )


def vestir(m):
    torax(m)
    membros(m, 1, "e")
    membros(m, -1, "d")
    cachecol(m)

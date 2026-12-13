"""Mãos e sapatos do Ninguém. As medidas das seções abaixo estão em milímetros."""

from math import copysign, cos, pi, sin, tau

from mathutils import Vector


def potencia(x, k):
    return copysign(abs(x) ** k, x)


class Forma:
    """Varredura de perfis orientados com espelhamento para o outro lado."""

    def __init__(self, m, osso, s, y):
        self.m = m
        self.osso = osso
        self.s = s
        self.y = y

    def perfil(self, aneis, cor, suave=True, fechado=True):
        m = self.m
        n = len(aneis[0])

        def pol(f, suave):
            m.faces.append(f if self.s == 1 else f[::-1])
            m.superficies.append((cor, suave))

        for j, anel in enumerate(aneis):
            a = len(m.vertices)
            for x, y, z in anel:
                m.vertices.append((x * 0.001, self.s * (self.y + y) * 0.001, max(0, z) * 0.001))
                m.pesos.append({self.osso: 1})
            if j == 0 and fechado:
                for k in range(1, n - 1):
                    pol((a, a + k + 1, a + k), False)
            if j:
                for k in range(n):
                    b = a + k
                    c = a + (k + 1) % n
                    pol((b - n, c - n, c, b), suave)
        if fechado:
            for k in range(1, n - 1):
                pol((a, a + k, a + k + 1), False)

    def cordao(self, pts, r, cor, n=6, normal=(0, 0, 1), fechado=True):
        pts = list(map(Vector, pts))
        u = Vector(normal)
        aneis = []
        for i, p in enumerate(pts):
            direcao = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            v = direcao.cross(u)
            if v.length < 0.001:
                v = direcao.orthogonal()
            v.normalize()
            u = v.cross(direcao)
            raio = r[i] if isinstance(r, (list, tuple)) else r
            h, w = raio if isinstance(raio, tuple) else (raio, raio)
            aneis.append([p + h * cos(tau * k / n) * u + w * sin(tau * k / n) * v for k in range(n)])
        self.perfil(aneis, cor, fechado=fechado)


def mao(a):
    # Palma, eminências tenar e hipotenar e a passagem pelo pulso.
    aneis = []
    for x, y, z, w, h in [
        (7, -2, 817, 27, 7),
        (6, -1, 824, 38, 13),
        (5, 0, 831, 41, 16),
        (4, -1, 840, 40, 16),
        (3, -2, 851, 39, 16),
        (1, -3, 863, 38, 17),
        (-1, -4, 881, 34, 18),
        (-2, -2, 899, 30, 19),
        (-3, 0, 913, 29, 19),
        (-3, 0, 921, 30, 20),
        (-4, 0, 933, 28, 21),
        (-5, -2, 950, 31, 24),
        (-6, -4, 967, 34, 27),
    ]:
        anel = []
        for i in range(28):
            t = tau * i / 28
            u = potencia(cos(t), 0.79)
            v = potencia(sin(t), 0.79)
            arco = 3.5 * u * u * max(0, (911 - z) / 95)
            alto = z + max(0, (844 - z) / 27) * (5 * u * u - 4 * u)
            anel.append((x + w * u, y + h * v - arco, alto))
        aneis.append(anel)
    a.perfil(aneis, "pele")

    # Cada dedo tem um alinhamento próprio desde o carpo até a unha.
    for x, z, raio, comprimento, abertura, flexao, torcao in [
        (-24, 836, 8.2, 60, -7, 23, -0.18),
        (-5, 829, 9.1, 76, -3, 24, -0.1),
        (15, 826, 9.6, 81, 2, 20, 0.04),
        (35, 828, 9.7, 75, 7, 14, 0.16),
    ]:
        # Tendão extensor sobre o dorso.
        a.cordao(
            [
                ((x - 5) * 0.41 - 4, 17, 922),
                ((x - 5) * 0.58, 16.3 - 2.2 * (x / 35) ** 2, 901),
                (x * 0.68, 13 - 3.1 * (x / 35) ** 2, 877),
                (x * 0.9, 14.0 - 5 * (x / 35) ** 2, 855),
                (x, 11, z),
            ],
            [0.4, 1.1, 1.55, 1.65, 0.8],
            "pele",
            7,
            normal=(0, 1, 0),
        )

        def centro(t):
            q = max(0, t - 0.41)
            return (
                x + abertura * t + 3 * t * t,
                4.1 + 2 * sin(pi * t) - flexao * (0.21 * t + 0.75 * q + 1.24 * max(0, t - 0.745)),
                z - t * comprimento,
            )

        pontos = []
        raios = []
        for t, r in [
            (-0.19, 0.45),
            (-0.1, 0.96),
            (0, 1.09),
            (0.083, 1.02),
            (0.195, 0.88),
            (0.34, 0.83),
            (0.399, 0.94),
            (0.45, 0.95),
            (0.50, 0.86),
            (0.614, 0.78),
            (0.68, 0.778),
            (0.723, 0.835),
            (0.764, 0.80),
            (0.812, 0.732),
            (0.895, 0.75),
            (0.948, 0.627),
            (0.986, 0.37),
            (1, 0.17),
        ]:
            pontos.append(centro(t))
            raios.append((raio * r * (1.24 if t < 0.11 else 1.08), raio * r * 0.954))
        a.cordao(pontos, raios, "pele", 12, normal=(0, 1, 0))
        # A unha acompanha a curvatura do último segmento.
        unha = []
        for j, largura in [(12, 0.29), (13, 0.62), (14, 0.72), (15, 0.67), (16, 0.35)]:
            p = Vector(pontos[j])
            d = (Vector(pontos[j + 1]) - Vector(pontos[j - 1])).normalized()
            v = d.cross(Vector((torcao, 1, 0))).normalized()
            u = v.cross(d)
            h, w = raios[j]
            unha.append(
                [
                    p + u * ((h + 0.54) * cos(largura * i / 3)) + v * w * sin(largura * i / 3)
                    for i in range(-3, 4)
                ]
                + [p + u * (h - 2) + v * w * sin(largura * i / 3) for i in range(3, -4, -1)]
            )
        a.perfil(unha, "unha")

    # A oposição do polegar acontece no plano da palma.
    a.cordao(
        [
            (14, -8, 896),
            (20, -10, 887),
            (28, -12, 873),
            (37, -15, 860),
            (47, -19, 845),
            (51, -20, 835),
            (52, -20, 824),
            (52, -22, 818),
            (51, -24, 813),
            (49, -27, 804),
            (47, -29, 800),
            (46, -30, 799),
        ],
        [
            (8, 9),
            (12, 14),
            (15, 15),
            (14, 14),
            (11, 11),
            (10, 10.2),
            (9.4, 9.7),
            (9.6, 10),
            (8.6, 9.4),
            (7.3, 8.2),
            (4, 4.2),
            (1, 1),
        ],
        "pele",
        14,
        normal=(1, 0, 0),
    )
    a.cordao(
        [(60, -21, 817), (59.5, -23, 814), (56.6, -26.5, 807), (54.7, -28, 803)],
        [(0.65, 2), (1.22, 4.9), (1.26, 4.8), (1, 2.4)],
        "unha",
        8,
        normal=(1, 0, 0),
    )


# O perfil inclui a assimetria de cada lado, o arco plantar e a elevação do bico.
# x, centro transversal, meia largura, base da sola e altura do couro.
PERFIL = [
    (-80, 0, 8, 20, 62),
    (-78, 0, 20, 14, 88),
    (-72, 0, 33, 8, 118),
    (-63, 0, 43, 4, 134),
    (-52, 0, 48, 3, 143),
    (-34, 0, 50, 3, 149),
    (-13, 0, 50, 3, 151),
    (4, 1, 49, 4, 154),
    (16, 2, 48, 12, 150),
    (33, 3, 47, 14, 140),
    (49, 4, 47, 13, 127),
    (65, 4, 49, 8, 111),
    (79, 4, 52, 4, 99),
    (95, 3, 55, 3, 90),
    (113, 2, 56, 3, 83),
    (128, 0, 56, 3, 80),
    (141, -2, 55, 3, 79),
    (155, -4, 52, 4, 77),
    (169, -6, 47, 7, 74),
    (181, -7, 39, 12, 71),
    (191, -8, 29, 18, 64),
    (197, -8, 17, 21, 55),
    (200, -8, 4, 24, 48),
]


def secao(x):
    for a, b in zip(PERFIL, PERFIL[1:]):
        if a[0] <= x <= b[0]:
            t = (x - a[0]) / (b[0] - a[0])
            return tuple(u + (v - u) * t for u, v in zip(a[1:], b[1:]))
    raise ValueError(x)


def nivel(x):
    return 23 + max(0, x - 132) ** 2 * 0.0033 + max(0, -x - 53) ** 2 * 0.008


def sola(a):
    # Tiras de borracha vulcanizada, vira do couro e debrum sobre a sola.
    aneis = []
    for x, y, w, f, h in PERFIL:
        z = nivel(x)
        forma = [(min(4, w * 0.32), f), (1, f + 1.4), (0, f + 3), (0, z - 2), (1, z), (3, z + 1)]
        anel = [(x, y + w - i, v) for i, v in forma]
        anel.extend((x, y - w + i, v) for i, v in forma[::-1])
        aneis.append(anel)
    a.perfil(aneis, "sola")
    for s in (-1, 1):
        for delta, r, material in [(-3, 0.72, "tinta"), (1, 1.65, "couro")]:
            a.cordao(
                [(x, y + s * (w - 1.5), nivel(x) + delta) for x, y, w, f, h in PERFIL], r, material, 6
            )
        # Costura em pesponto.
        for x in range(-69, 189, 7):
            pontos = []
            for xx in (x, x + 4.5):
                y, w, *_ = secao(xx)
                pontos.append((xx, y + s * (w - 2), nivel(xx) + 2.65))
            a.cordao(pontos, 0.58, "costura", 4, fechado=False)
    for x in [-54, -40, -26, -12, 89, 104, 119, 134, 149, 163]:
        y, w, f, _ = secao(x)
        for s in (-1, 1):
            a.cordao(
                [(x + 4, y + 3 * s, 3), (x - 3, y + s * w * 0.65, 3), (x + 2, y + s * (w - 6), 3)],
                [(3, 5.1)] * 3,
                "sola",
                8,
            )


def couro(x, t, extra=0):
    y, w, f, h = secao(x)
    base = nivel(x) - 1.1
    curva = potencia(cos(t), 0.78)
    vertical = potencia(sin(t), 0.75)
    vinco = sin(0.41 * x + 2.42 * curva) * max(0, 1 - abs(x - 106) / 28) ** 0.5
    centro = (h + base) / 2
    return (
        x,
        y + (w - 3 + extra) * curva,
        centro + ((h - base) / 2 + extra) * vertical + 1.9 * vinco * vertical,
    )


def sapato(a):
    sola(a)
    xs = sorted([q[0] for q in PERFIL[1:-1]] + [91, 101, 107, 118, 123])
    a.perfil([[couro(x, tau * i / 24) for i in range(24)] for x in xs], "sapato")
    # Biqueira de couro e linha transversal de união.
    a.perfil(
        [
            [
                (x + max(0, x - 186) * 0.09, y, z)
                for _, y, z in [couro(x, tau * i / 24, 1.6) for i in range(24)]
            ]
            for x in [126, 128, 135, 144, 155, 170, 182, 190, 197, 199.2]
        ],
        "couro",
    )
    for x, r, cor in [(126, 1.2, "tinta"), (130, 0.74, "costura")]:
        a.cordao([couro(x, -0.63 + i * 0.127, 1.7) for i in range(36)], r, cor, 5)
    # Contraforte no calcanhar e gola acolchoada.
    a.perfil(
        [
            [couro(x, tau * i / 22, 1.55) for i in range(22)]
            for x in [-80, -78, -72, -63, -52, -40, -33]
        ],
        "couro",
    )
    a.cordao([couro(-35, -0.61 + i * 0.13, 1.75) for i in range(35)], 0.85, "costura", 5)
    a.cordao(
        [
            (-12 + 54 * cos(tau * i / 32), 46 * sin(tau * i / 32), 137 + 6 * cos(tau * i / 32))
            for i in range(33)
        ],
        6,
        "couro",
        8,
        fechado=False,
    )
    a.cordao(
        [(-68, 0, 104), (-72, 0, 131), (-68, 0, 155), (-58, 0, 161), (-52, 0, 140)],
        [(1.7, 7.2)] * 5,
        "sapato",
        7,
        normal=(1, 0, 0),
    )

    def ponto(x, y, extra=0):
        cy, w, _, h = secao(x)
        k = abs((y - cy) / (w - 3))
        z = (nivel(x) + h - 1.1) / 2 + (h - nivel(x) + 1.1) / 2 * (1 - k ** (2 / 0.78)) ** 0.375
        return x, y, z + extra

    # Língua e fitas externas dos ilhoses.
    perfil = [(17, 12), (26, 10), (43, 5), (63, 5), (79, 4), (94, 1), (108, -4)]
    a.cordao(
        [ponto(x, 0, h) for x, h in perfil],
        [(3.5, 30), (6, 30), (6, 28), (6, 26), (5, 23), (4, 22), (2, 17)],
        "couro",
        14,
    )
    ilhoses = [(21, 26), (35, 24.5), (49, 23), (63, 21), (77, 19.5), (91, 17)]
    for s in [-1, 1]:
        a.cordao([ponto(x, s * y, 3.2) for x, y in ilhoses], [(3.9, 9)] * 6, "couro", 10)
        a.cordao([ponto(x, s * (y + 7), 5) for x, y in ilhoses], 0.94, "costura", 5)
        for x, y in ilhoses:
            a.cordao(
                [
                    ponto(x + 4 * cos(tau * j / 10), s * y + 4 * sin(tau * j / 10), 8.1)
                    for j in range(11)
                ],
                1.1,
                "metal",
                5,
                fechado=False,
            )
        for i, ((x0, y0), (x1, y1)) in enumerate(zip(ilhoses, ilhoses[1:])):
            faixa = []
            for k in range(7):
                t = k / 6
                altura = 8.6 + sin(pi * t) * (5.4 + 3 * (s > 0) + max(0, 2 - i) * 2.3)
                faixa.append(ponto(x0 + (x1 - x0) * t, s * (y0 - (y0 + y1) * t), altura))
            a.cordao(faixa, [(1.72, 2.65)] * 7, "cadarco", 7)
        # Duas alças soltas, com pontas de comprimentos diferentes.
        a.cordao(
            [
                (27 + 12 * sin(t), s * (3 + 49 * sin(t / 2)), 159 + 5 * sin(t) - 7 * sin(t / 2))
                for t in (tau * i / 16 for i in range(17))
            ],
            1.9,
            "cadarco",
            6,
        )
        ponta = [
            (26, 0, 158),
            (36, 19 * s, 157),
            (42, 35 * s, 144),
            (43, 49 * s, 123),
            (49, 54 * s, 106),
            (53, 55 * s, 92 - 10 * s),
        ]
        a.cordao(ponta, 1.85, "cadarco", 6)
        a.cordao(ponta[-2:], 2, "metal", 6)
    a.cordao([(21, -6, 161), (24, 0, 162), (26, 5, 161)], 4.6, "cadarco", 9)


def extremidades(m):
    for s, lado in [(1, "e"), (-1, "d")]:
        mao(Forma(m, "mao_" + lado, s, 206))
        sapato(Forma(m, "pe_" + lado, s, 86))

"""Cabeça adulta de Ninguém e linhas de cabelo em volume para o A8.

Coordenadas locais em milímetros, relativas ao eixo do crânio.
As mechas e seus fios usam a mesma curva guia, com defasagem na ponta.
"""

from math import pi, tau
import numpy as np


def _unit(v):
    return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def _curva(guia, t):
    # Catmull-Rom, com tangentes livres nas duas extremidades.
    g = np.array(guia, dtype=float)
    s = t * (len(g) - 1)
    i = np.minimum(s.astype(int), len(g) - 2)
    u = (s - i)[:, None]
    g = np.vstack([2 * g[0] - g[1], g, 2 * g[-1] - g[-2]])
    a, b, c, d = (g[i + j] for j in range(4))
    return b + 0.5 * u * ((c - a) + u * ((2 * a - 5 * b + 4 * c - d) + u * (3 * (b - c) + d - a)))


def _tecer(m, malha, cor, fita=False):
    n, k = malha.shape[:2]
    base = len(m.vertices)
    p = (malha.reshape(-1, 3) + [38, 0, 1500]) * 0.001
    m.vertices.extend(map(tuple, p.tolist()))
    m.pesos.extend({"cabeca": 1.0} for _ in range(n * k))

    def face(*indices):
        m.faces.append(indices)
        m.superficies.append((cor, True))

    for j in range(n - 1):
        a = base + j * k
        for i in range(k - 1 if fita else k):
            b = a + (i + 1) % k
            face(a + i, b, b + k, a + i + k)
    if not fita:
        a = base + (n - 1) * k
        for i in range(1, k - 1):
            face(base, base + i + 1, base + i)
            face(a, a + i, a + i + 1)


def _rosto(m):
    # Altura, nuca, perfil, largura, projeção nasal e abertura da ponte.
    perfil = [
        (37, 54, 78, 17, 0, 9),
        (39, 38, 84, 27, 0, 9),
        (43, 20, 88, 35, 0, 9),
        (50, -2, 89, 46, 0, 9),
        (57, -16, 87, 52, 0, 9),
        (63, -22, 86, 55, 0, 9),
        (70, -25, 87, 56, 0, 9),
        (76, -27, 88, 58, 0, 9),
        (82, -32, 89, 60, 1, 9),
        (87, -40, 90, 62, 6, 8),
        (90, -51, 90, 64, 16, 9),
        (93, -60, 89, 66, 23, 10),
        (97, -69, 89, 68, 24, 10),
        (100, -76, 88, 70, 22, 10),
        (106, -83, 87, 71, 19, 9),
        (116, -89, 86, 73, 15, 9),
        (129, -95, 85, 74, 9, 10),
        (138, -97, 85, 74, 5, 11),
        (146, -99, 87, 74, 3, 11),
        (154, -100, 89, 75, 1, 12),
        (164, -100, 89, 76, 0, 12),
        (182, -98, 85, 77, 0, 12),
        (199, -95, 79, 76, 0, 12),
        (217, -87, 68, 69, 0, 12),
        (232, -73, 52, 58, 0, 12),
        (245, -51, 35, 41, 0, 12),
        (253, -29, 19, 22, 0, 12),
        (255, -15, 4, 9, 0, 12),
    ]
    a = np.arange(72) * tau / 72
    s, c = np.sin(a), np.cos(a)
    rings = []
    for z, b, f, r, n, w in perfil:
        y = r * s
        x = b + (f - b) * (0.5 + 0.5 * c)
        x += np.maximum(0, c) ** 5 * n * 0.76 * np.exp(-0.5 * (y / w) ** 2)
        # Mandíbula mais plana e maçãs do rosto sem expressão.
        x += (
            np.maximum(c, 0)
            * s**2
            * (21 * np.exp(-(((z - 65) / 28) ** 2)) + 19 * np.exp(-(((z - 115) / 23) ** 2)))
        )
        rings.append(np.stack([x, y, z + 0 * y], axis=1))
    _tecer(m, np.array(rings), "rosto")
    for side in (-1, 1):
        # Borda da hélice e dobras da concha.
        a = np.arange(28) * tau / 28 * side
        s, c = np.sin(a), np.cos(a)
        anel = []
        for amp, dist in [
            (0.4, 61),
            (0.72, 76),
            (1, 82),
            (0.96, 88),
            (0.83, 89),
            (0.73, 84),
            (0.54, 84),
            (0.39, 86),
            (0.31, 82),
            (0.05, 81),
        ]:
            h = s * 31 * amp
            x = -13 + amp * 15.5 * c * (1 + 0.26 * s) - h * 0.21
            anel.append(np.stack((x, side * (dist + h * 0.14 - x * 0.25), 119 + h), axis=1))
        _tecer(m, np.array(anel), "rosto")


def _couro(m):
    a = np.arange(48) * tau / 48
    c, s = np.cos(a), np.sin(a)
    rings = []
    for t in np.linspace(0, 1, 17):
        base = 160 + 45 * c + 4 * np.sin(a * 5) + 4 * np.cos(a * 12)
        theta = (1 - t) * np.arcsin((base - 171) / 111) + t * 1.51
        f = 1 + 0.019 * np.sin(13 * a + theta * 7)
        x = -9 + 104 * c * np.cos(theta) * f
        y = 85 * s * np.cos(theta) * f
        z = 171 + 111 * np.sin(theta)
        rings.append(np.stack([x, y, z], axis=1))
    _tecer(m, np.array(rings), "cabelo")


def _mecha(m, guia, largura, rng, material="cabelo"):
    # O referencial permanece contínuo quando a mecha se dobra sobre si.
    t = np.linspace(0, 1, 29 if largura >= 18 else 23)
    p = _curva(guia, t)
    eixo = _unit(np.gradient(p, axis=0))
    radial = p - [0, 0, 165]
    transversal = _unit(np.cross(radial, eixo))
    for i in range(1, len(t)):
        if transversal[i - 1] @ transversal[i] < 0:
            transversal[i] *= -1
    for _ in range(3):
        transversal[1:-1] = 0.25 * (transversal[:-2] + 2 * transversal[1:-1] + transversal[2:])
        transversal = _unit(np.cross(np.cross(eixo, transversal), eixo))
    normal = np.cross(eixo, transversal)
    fase = rng.uniform(0, tau)
    giro = (0.4 * np.sin(t * 5 + fase) + rng.uniform(-0.5, 0.6) * t)[:, None]
    l = transversal * np.cos(giro) + normal * np.sin(giro)
    h = normal * np.cos(giro) - transversal * np.sin(giro)
    forma = (0.63 + 0.54 * np.sin(4 * t + 0.17)) * (1 - t**2) + 0.008
    w = largura * forma
    a = np.arange(9 if largura >= 18 else 7) * tau / (9 if largura >= 18 else 7)
    seccao = l[:, None, :] * np.cos(a)[None, :, None] + 0.56 * h[:, None, :] * np.sin(a)[None, :, None]
    _tecer(m, p[:, None, :] + w[:, None, None] * seccao, material)
    # Lâminas de grafite de espessuras diferentes pincelam a superfície.
    for i in range(9 if largura >= 18 else 5):
        livre = i < 3
        b = rng.uniform(0.16, pi - 0.16) + 0.27 * np.sin(6 * t + fase + i)
        dist = 1 + rng.uniform(-0.06, 0.07)
        q = p + dist * w[:, None] * (l * np.cos(b[:, None]) + 0.56 * h * np.sin(b[:, None]))
        if livre:
            q += (t**1.8 * rng.uniform(-21, 29) + np.sin(4 * t + fase + i) * t * 12)[
                :, None
            ] * transversal + (t**1.2 * rng.uniform(4, 28))[:, None] * normal
        if livre:
            for _ in range(4):
                q[1:-1] = 0.25 * (q[:-2] + 2 * q[1:-1] + q[2:])
        radius = rng.uniform(0.18, 0.61) if livre else rng.uniform(0.3, 1.35)
        espessura = radius * (np.sin(pi * t) ** 0.75 + 0.04)
        borda = l * espessura[:, None]
        cor = "tinta" if i % 3 == 1 else "reflexo"
        if i == 3 and rng.random() < 0.21:
            cor = "risco"
        _tecer(m, np.stack([q - borda, q + borda], axis=1), cor, True)


def _cabelo(m):
    r = np.random.default_rng(2701)
    # Franja e ondas assimétricas por cima da testa.
    guias = [
        (
            29,
            [
                (-66, -19, 216),
                (-45, -22, 254),
                (18, -34, 276),
                (73, -19, 258),
                (110, 3, 224),
                (117, 18, 181),
                (107, 16, 151),
            ],
        ),
        (
            23,
            [
                (-29, 36, 234),
                (19, 20, 262),
                (73, 7, 246),
                (114, 12, 208),
                (113, 33, 169),
                (90, 49, 150),
            ],
        ),
        (
            21,
            [
                (35, -35, 229),
                (64, -15, 244),
                (99, 4, 229),
                (122, -10, 206),
                (115, -21, 177),
                (91, -23, 164),
            ],
        ),
        (
            17,
            [
                (41, 17, 218),
                (79, -3, 233),
                (104, -32, 224),
                (111, -44, 191),
                (99, -47, 155),
                (105, -38, 133),
            ],
        ),
        (
            24,
            [(-65, -9, 247), (-14, -7, 282), (39, 9, 275), (74, 37, 255), (90, 59, 233), (99, 75, 195)],
        ),
        (
            26,
            [(-31, 49, 233), (-6, 47, 267), (43, 42, 265), (75, 47, 237), (82, 62, 201), (71, 66, 168)],
        ),
        (20, [(61, 20, 221), (96, 35, 233), (110, 58, 210), (98, 66, 171), (82, 63, 144)]),
        (
            20,
            [
                (12, -65, 186),
                (56, -77, 208),
                (66, -66, 236),
                (44, -39, 256),
                (7, -29, 262),
                (-31, -42, 256),
            ],
        ),
        (
            26,
            [
                (66, -43, 207),
                (69, -56, 244),
                (15, -56, 269),
                (-48, -40, 263),
                (-87, -25, 243),
                (-123, -5, 252),
            ],
        ),
        (
            23,
            [
                (42, 43, 233),
                (2, 60, 274),
                (-54, 34, 278),
                (-95, 13, 250),
                (-129, -19, 247),
                (-142, -36, 276),
            ],
        ),
        (
            28,
            [
                (23, -20, 221),
                (-8, -50, 260),
                (-59, -52, 264),
                (-105, -52, 243),
                (-138, -30, 223),
                (-153, -28, 196),
            ],
        ),
        (
            25,
            [
                (0, 50, 213),
                (-31, 68, 241),
                (-74, 54, 247),
                (-118, 27, 230),
                (-136, 12, 209),
                (-141, -12, 177),
            ],
        ),
        (
            21,
            [
                (-48, 13, 197),
                (-98, 19, 219),
                (-128, 1, 213),
                (-130, -24, 190),
                (-120, -39, 167),
                (-128, -51, 146),
            ],
        ),
        (23, [(-62, 42, 198), (-105, 28, 199), (-126, 15, 176), (-132, -6, 159), (-125, -28, 134)]),
        (14, [(-51, -15, 220), (-82, -32, 261), (-99, -44, 273), (-122, -40, 269), (-145, -19, 280)]),
        (20, [(-53, -36, 179), (-92, -44, 198), (-113, -51, 180), (-119, -48, 146), (-137, -31, 134)]),
        (17, [(-55, 40, 159), (-97, 0, 163), (-111, -14, 137), (-97, -3, 104), (-86, 20, 86)]),
    ]
    guias += [
        (
            16,
            [
                (-18, -31, 240),
                (-43, -44, 272),
                (-77, -42, 283),
                (-115, -25, 280),
                (-140, 0, 295),
                (-143, 28, 317),
            ],
        ),
        (18, [(-47, -31, 233), (-85, -55, 268), (-119, -55, 274), (-144, -18, 261), (-169, -12, 273)]),
        (14, [(-73, -54, 222), (-105, -62, 237), (-136, -58, 219), (-162, -30, 202), (-176, -31, 164)]),
        (
            17,
            [
                (33, -46, 234),
                (55, -64, 268),
                (90, -39, 264),
                (105, -17, 243),
                (119, 27, 233),
                (121, 59, 257),
            ],
        ),
        (21, [(62, 36, 206), (90, 21, 229), (102, 2, 207), (98, -17, 188), (86, -24, 147)]),
        (15, [(-25, 10, 252), (24, -12, 286), (82, 19, 277), (104, 48, 242), (107, 44, 208)]),
        (11, [(-65, 16, 242), (-27, 52, 293), (24, 44, 295), (70, 25, 286), (101, 20, 264)]),
        (13, [(6, -70, 199), (54, -84, 216), (84, -64, 238), (91, -41, 228), (80, -28, 197)]),
    ]
    for i, (w, pontos) in enumerate(guias):
        _mecha(m, pontos, w, r, "reflexo" if i in (4, 11) else "cabelo")
    for lado in (-1, 1):
        for i in range(7):
            delta = r.uniform(-8, 8)
            guia = [
                (73 - i * 7, lado * 37, 213 - i * 8),
                (58 - i * 7, lado * 71, 238 - i * 12 + delta),
                (9 - i * 8, lado * (87 - i * 2), 242 - i * 14 + delta),
                (-58 - i * 6, lado * (78 - i * 3), 221 - i * 11 + delta),
                (-91 - i * 4, lado * (62 - i * 4), 213 - i * 14 + delta),
                (-119 - i * 2, lado * (35 - i * 3), 223 - i * 16 + r.uniform(-17, 17)),
                (-132 + i * 3, lado * (31 - i * 3), 207 - i * 17 + r.uniform(-12, 12)),
            ]
            _mecha(m, guia, 23 - i * 1.6, r, "reflexo" if i == 2 else "cabelo")
        for i in range(5):
            guia = [
                (17 - i * 9, lado * 56, 154 - i * 3),
                (-9 - i * 13, lado * 75, 173 - i * 8),
                (-62 - i * 9, lado * (72 - 6 * i), 156 - 9 * i),
                (-94 - i * 3, lado * (46 - 8 * i), 125 - 8 * i),
                (-99 + i * 3, lado * (15 - 6 * i), 101 - 6 * i),
            ]
            _mecha(m, guia, 14 - i, r)
        _mecha(
            m,
            [
                (34, lado * 46, 217),
                (55, lado * 75, 205),
                (40, lado * 83, 177),
                (14, lado * 79, 157),
                (10, lado * 78, 127),
            ],
            18,
            r,
        )


def cabeca(m):
    _rosto(m)
    ini = len(m.vertices)
    _couro(m)
    _cabelo(m)
    # Reserva exata para a cabeleira dentro da estatura de 1,80 m.
    topo = max(p[2] for p in m.vertices[ini:])
    for i in range(ini, len(m.vertices)):
        x, y, z = m.vertices[i]
        if z > 1.676:
            m.vertices[i] = (x, y, 1.676 + (z - 1.676) * 0.124 / (topo - 1.676))

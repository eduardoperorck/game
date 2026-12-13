"""A16 · Contraste dos funcionários e viseiras de papel dobrado.

blender -b --factory-startup --python arte/blender/a16_corretores.py
Reutiliza a modelagem, o atlas e a animação do A12.
"""
from pathlib import Path
import sys

import numpy as np

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import a12_corretores as arquivo


class Revisao(arquivo.Corte):
    def cabeca(self):
        super().cabeca()
        # Uma senha dobrada sobre a testa. A dobra central avança em +X.
        # Os lados curtos somem nas têmporas para que as costas fiquem escuras.
        for lado in (-1, 1):
            def recorte(cor, pontos):
                self.rosto(arquivo.C, cor, [(x, y * lado, z) for x, y, z in pontos], lado < 0)

            h = 9 if self.arq else 0
            recorte('tinta', [(154, 0, 1710), (113, 82, 1723),
                              (108, 83, 1777), (152, 0, 1762)])
            recorte('risco', [(157, 0, 1723), (116, 78, 1734 + h),
                              (113, 78, 1769), (156, 0, 1756)])
            recorte('po', [(116, 78, 1734 + h), (74, 97, 1741 + h),
                           (72, 97, 1766), (113, 78, 1769)])
            recorte('metal', [(74, 97, 1746 + h), (15, 94, 1756),
                              (14, 94, 1764), (72, 97, 1766)])
            self.tubo(arquivo.C, 'tinta', [(161, 0, 1733), (114, 82 * lado, 1743 + h),
                                          (70, 99 * lado, 1750 + h)], [1, 3, 1], 4)
            self.tubo(arquivo.C, 'risco', [(69, 97 * lado, 1753),
                                           (69, 101 * lado, 1753)], 7, 8)
        self.tubo(arquivo.C, 'metal', [(159, 0, 1724), (158, 0, 1755)], 1.7, 4)

    def tronco(self):
        super().tronco()
        # Filete no alto das ombreiras, com espessura irregular de pincel seco.
        largura = 198 if self.arq else 228
        for lado in (-1, 1):
            self.tubo(arquivo.T, 'po', [
                (82, 93 * lado, 1440), (6, (largura + 58) * lado, 1495),
                (-110, (largura + 27) * lado, 1433), (-96, 103 * lado, 1440)
            ], [1.5, 5.6, 4, .8], 5)
            self.tubo(arquivo.T, 'reflexo', [
                (-96, 100 * lado, 1438), (-136, 84 * lado, 1314),
                (-131, 83 * lado, 1258)
            ], [4.5, 3.1, .45], 4)
        # Crachá sem nome com presilha escura.
        self.rosto(arquivo.T, 'punho', [(163, 53, 1216), (130, 155, 1226),
                                         (127, 152, 1299), (161, 51, 1289)])
        self.rosto(arquivo.T, 'risco', [(165, 56, 1222), (135, 151, 1231),
                                         (132, 148, 1294), (163, 54, 1285)])
        self.tubo(arquivo.T, 'tinta', [(152, 103, 1278), (152, 101, 1304)], 6, 6)

    def pintar(self, mesh):
        super().pintar(mesh)
        # U é o valor de luz no atlas do A12. Mantemos a trama e a oclusão
        # por vértice. Luz fria nos planos superiores e rebote no dorso.
        camada = mesh.uv_layers.active.data
        uv = np.empty((len(camada), 2), dtype='f')
        camada.foreach_get('uv', uv.ravel())
        indices = np.empty(len(camada), dtype=np.int32)
        mesh.loops.foreach_get('vertex_index', indices)
        x, y, z = np.asarray(self.vertices)[indices].T
        pigmento = np.floor(16 * (1 - uv[:, 1])).astype(int)
        u = uv[:, 0]
        ombros = np.exp(-((z - 1.422) / .103) ** 2)
        costas = np.clip(-x * 9, 0, 1)
        for i, nome in enumerate(arquivo.heroi.PIGMENTOS):
            m = pigmento == i
            if nome == 'casaco':
                u[m] = .25 + .76 * u[m] + .089 * ombros[m] + .045 * costas[m]
            elif nome == 'punho':
                u[m] = .145 + .88 * u[m]
            elif nome in ('pesponto', 'cachecol', 'calca'):
                u[m] = .12 + .88 * u[m]
            elif nome == 'risco':
                u[m] = .601 + .21 * u[m]
            elif nome == 'cabelo':
                u[m] += .091 * np.clip((z[m] - 1.72) / .12, 0, 1)
        np.clip(u, .018, .988, out=u)
        camada.foreach_set('uv', uv.ravel())


if __name__ == '__main__':
    arquivo.PASTA = Path(__file__).resolve().parents[1] / 'entrada/a16'
    arquivo.PASTA.mkdir(exist_ok=True, parents=True)
    arquivo.Corte = Revisao
    arquivo.criar('corretor', False)
    arquivo.criar('arquivista', True)

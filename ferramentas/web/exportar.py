"""Exporta o jogo para o navegador, no formato que o artefato do Claude aceita.

O servidor do artefato não serve arquivos .pck, então o pacote do jogo vai
dentro de um .js (em base64) e a página o entrega ao Godot pela memória.

Uso, na raiz do projeto:
    python3 ferramentas/web/exportar.py <caminho do godot>
Sai em builds/web/.
"""
import base64
import hashlib
import pathlib
import subprocess
import sys

RAIZ = pathlib.Path(__file__).resolve().parents[2]
SAIDA = RAIZ / "builds" / "web"
BUSCA = (
    "Versão do jogo Ninguém que roda no navegador: um jogo de plataforma 2.5D com visual de "
    "história em quadrinhos. O jogador anda, pula, dá dash, golpeia um inimigo de repartição e "
    "conversa com uma menina numa fila. Protótipo em blocos cinza, estilo metroidvania."
)

godot = sys.argv[1] if len(sys.argv) > 1 else "godot"
SAIDA.mkdir(parents=True, exist_ok=True)
for velho in SAIDA.iterdir():
    velho.unlink()
subprocess.run([godot, "--headless", "--path", str(RAIZ), "--export-release", "Web",
                str(SAIDA / "index.html")], check=True)

pck = SAIDA / "index.pck"
dados = base64.b64encode(pck.read_bytes()).decode()
# O nome muda a cada versão, para o navegador nunca usar um pacote velho guardado.
marca = hashlib.sha256(dados.encode()).hexdigest()[:10]
# O artefato aceita até 32 MiB por arquivo: o pacote vai em partes de 24 MB,
# que a página junta na ordem.
PARTE = 24_000_000
partes = [dados[i:i + PARTE] for i in range(0, len(dados), PARTE)]
nomes_pacote = []
for i, pedaco in enumerate(partes):
    nome = f"pacote-{marca}-{i + 1}.js"
    (SAIDA / nome).write_text(f'(window.PACOTE_NINGUEM = window.PACOTE_NINGUEM || []).push("{pedaco}");\n')
    nomes_pacote.append(nome)
pck.unlink()

html = (SAIDA / "index.html").read_text()
html = html.replace("</title>", f'</title>\n<meta name="claude:search" content="{BUSCA}">', 1)
scripts = "".join(f'<script src="{n}"></script>\n\t\t' for n in nomes_pacote)
html = html.replace('<script src="index.js"></script>', f'{scripts}<script src="index.js"></script>', 1)
antes = "\t\tengine.startGame({"
assert antes in html, "o modelo de página do Godot mudou"
html = html.replace(antes, """\t\tconst pacote = Uint8Array.from(atob(window.PACOTE_NINGUEM.join('')), (c) => c.charCodeAt(0));
\t\tengine.config.args = ['--main-pack', 'index.pck'].concat(engine.config.args);
\t\tconst iniciar = (opcoes) => {
\t\t\tengine.config.update(opcoes);
\t\t\treturn Promise.all([engine.init('index'), engine.preloadFile(pacote, 'index.pck')]).then(() => engine.start());
\t\t};
\t\tiniciar({""", 1)
(SAIDA / "index.html").write_text(html)
print("Pronto:", sorted(p.name for p in SAIDA.iterdir()))

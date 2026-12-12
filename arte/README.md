# Arte (arquivos-fonte)

Os arquivos de trabalho, antes de entrar no Godot. Tudo aqui vai pelo Git LFS automaticamente, e o Godot ignora esta pasta (por causa do `.gdignore`).

| Pasta | Conteúdo |
|---|---|
| `blender/` | Modelos, rigs e animações (`.blend`) |
| `krita/` | Desenhos, texturas e efeitos 2D (`.kra`) |
| `referencias/` | Imagens de referência de estilo, só para estudo |

## Regras

- **Nomes** em minúsculas, sem acento, com sublinhado: `protagonista_lapis.blend`.
- **Exportar:** o arquivo final (`.glb` para 3D, `.png` para 2D) vai para a pasta do jogo onde ele é usado, como `personagens/protagonista/protagonista.glb`. Aqui ficam só as fontes (`.blend`, `.kra`).
- **Animação "em dois":** anime com interpolação constante no Blender e exporte com todos os quadros assados (bake). No Godot, deixe a interpolação das faixas de animação em **Nearest**. Senão, o motor suaviza o movimento e o efeito de desenho some.
- **Um estilo por área:** a fatia só precisa de dois, o do Purgatório e o do Esquecido por descuido.
- **O protagonista** tem três estados de traço: lápis, tinta e cor.

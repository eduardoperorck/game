# Arte (arquivos-fonte)

Os arquivos de trabalho, antes de entrar no Unreal. Tudo aqui vai pelo Git LFS automaticamente.

| Pasta | Conteúdo |
|---|---|
| `blender/` | Modelos, rigs e animações (`.blend`) |
| `krita/` | Desenhos, texturas e efeitos 2D (`.kra`) |
| `exportado/` | O que vai para o Unreal (`.fbx`, `.png`) |
| `referencias/` | Imagens de referência de estilo, só para estudo |

## Regras

- **Nomes** em minúsculas, sem acento, com sublinhado: `protagonista_lapis.blend`.
- **Animação "em dois":** anime com interpolação constante no Blender e exporte com todos os quadros assados (bake). Senão, o Unreal suaviza o movimento e o efeito de desenho some.
- **Um estilo por área:** a fatia só precisa de dois, o do Purgatório e o do Esquecido por descuido.
- **O protagonista** tem três estados de traço: lápis, tinta e cor.

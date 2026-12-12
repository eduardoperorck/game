# Convenções no Godot

Nomes e pastas consistentes evitam perder arquivos quando o projeto crescer. Elas seguem o guia de estilo oficial do Godot, com nomes em português e sem acento.

## Pastas

Cada coisa fica junto do que usa: a cena, o script e os recursos de um personagem moram na mesma pasta.

```
salas/              uma cena por sala (prototipo.tscn, depois purgatorio_fila.tscn...)
personagens/
├── protagonista/   cena, script e o que só ele usa
└── npc/            menina, senhora, e a área de conversa (interacao.gd)
inimigos/           o Corretor e os próximos (quando existirem)
sistemas/
├── memoria/        registro (autoload) e lembravel.gd
├── roteiro/        executa as tags do Ink (autoload)
└── camera/
visual/             shaders e materiais de HQ
└── materiais/
interface/          diálogo, retrato falado, menus (quando existirem)
testes/
dados/              CSVs lidos pelo jogo
narrativa/          roteiro em Ink
```

## Nomes

| O quê | Formato | Exemplo |
|---|---|---|
| Arquivos e pastas | minúsculas com sublinhado | `camera_lateral.gd`, `protagonista.tscn` |
| Nós na cena | PascalCase | `EscadaRelogio`, `Degrau1` |
| `class_name` | PascalCase | `Protagonista`, `Lembravel` |
| Autoloads | PascalCase | `Memoria`, `Roteiro` |
| Funções e variáveis | minúsculas com sublinhado | `definir_traco()`, `velocidade_dash` |
| Constantes | maiúsculas | `CAMINHO_DADOS` |
| Sinais | no passado | `pousou`, `memoria_mudou` |
| Ações de controle | verbo, minúsculas | `pular`, `mover_esquerda` |
| Ids de memória | iguais aos de `dados/memorias.csv` | `escada_relogio` |

- Sem acento e sem espaço em nomes de arquivos, nós e variáveis. Nos textos que aparecem na tela, acento à vontade.
- Variáveis e funções privadas começam com sublinhado: `_timer_dash`, `_aplicar()`.
- Booleanas começam com um verbo ou com "pode", "esta" ou "tem": `pode_dar_dash`, `em_dash`, `existe`.
- Use tipos sempre que der: `var velocidade := 7.0`, `func existe(id: StringName) -> bool`.

## Camadas de colisão

| Camada | Uso |
|---|---|
| 1 · mundo | chão, paredes, plataformas, a escada |
| 2 · protagonista | o `CharacterBody3D` do protagonista |
| 3 · inimigos | Corretores (quando existirem) |
| 4 · ataques | golpes que machucam (quando existirem) |

Áreas de conversa e de chegada ficam sem camada e só enxergam a camada 2.

## O plano 2.5D

- O jogo acontece no plano Z = 0. O protagonista tem o eixo Z travado.
- O que está atrás do jogador (a fila, o fundo) fica com Z negativo e sem colisão.
- Uma unidade do Godot é um metro. O protagonista tem 1,8 m.

## Regras

- Para mover ou renomear um arquivo, use o painel **Sistema de Arquivos** do Godot, nunca o Windows Explorer.
- Bloco cinza de fase: `CSGBox3D` com **Use Collision** ligado. Fácil de esticar no editor.
- Um material novo de HQ começa como cópia de um de `visual/materiais/`.

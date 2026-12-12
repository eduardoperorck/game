# A5 · Relíquias

**Estado:** integrado (PR 5; modelos em `dados/reliquias/modelos/`, ícones em `visual/icones/`)

## O que é

Relíquias são pequenos objetos que o jogador equipa (até três). Cada uma muda um número do personagem. Duas do mesmo deus ativam uma **sinergia**. Hoje elas aparecem como losangos coloridos.

| Arquivo | Relíquia | Deus | Efeito | Forma |
|---|---|---|---|---|
| `botao` | Botão de casaco | nenhum | +1 de vida | Botão grande de casaco, com linha solta |
| `bilhete` | Bilhete de trem | O Destino | Dash recarrega mais rápido | Bilhete de papel picotado, dobrado |
| `ponteiro` | Ponteiro de relógio | O Destino | Janela do combo mais longa | Ponteiro de minuto, de metal |
| `lacre` | Lacre de cera | A Honra | Finalizador bate +1 | Lacre vermelho-escuro com selo |
| `luva` | Luva de boxe velha | A Honra | Golpe para cima lança mais alto | Luva gasta, uma só |
| `sabao` | Pedra de sabão | A Lavadeira | Fica invulnerável mais tempo depois do dash | Sabão de pedra, gasto num canto |

## O que entregar (em `arte/entrada/a5/`)

1. Um `.glb` por relíquia, com o nome da tabela. Tamanho de mão (10 a 20 cm), mas o jogo mostra com escala 3x no balcão. Até 800 triângulos cada.
2. Um ícone PNG de 128 x 128 por relíquia, fundo transparente, para o HUD: `icone_botao.png` e assim por diante.
3. Uma imagem `a5_previa.png` com todas lado a lado.

Cores dos deuses: Destino em ouro velho, Honra em vermelho-escuro, Lavadeira em azul acinzentado. Sem deus, o branco-papel da paleta.

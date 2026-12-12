# A2 · Protagonista

**Estado:** integrado (PR 2; em `personagens/protagonista/modelo/protagonista.glb`)

## Quem é

Ninguém. Um adulto comum, de quem o mundo esqueceu. Nada nele chama atenção, e isso é o ponto: roupa simples, sem logotipo, sem detalhe que conte a história dele. Um cachecol é a única marca, e ele balança no movimento. O rosto pode ser simples, com olhos pontuais, como em desenho animado.

Ele precisa funcionar de perfil, pequeno na tela: silhueta clara, cabeça um pouco grande, mãos e pés legíveis.

## O que entregar (em `arte/entrada/a2/`)

1. `protagonista.glb`, seguindo as regras de `arte/pedidos/README.md`.
2. Esqueleto simples e estas animações, com estes nomes:

| Nome | O que é | Quadros (a 12 por segundo) |
|---|---|---|
| `parado` | Respiração leve, em laço | 8 a 12 |
| `andar` | Ciclo de caminhada, em laço | 8 |
| `pulo_subindo` | Pose de subida | 2 a 3 |
| `pulo_caindo` | Pose de queda | 2 a 3 |
| `pousar` | Amortece no chão | 3 |
| `dash` | Corpo inclinado para a frente, cachecol para trás | 2 a 4 |
| `atacar` | Golpe rápido para a frente, com as mãos | 4 a 6 |
| `dano` | Recuo com o golpe | 3 |

3. Se o modelo foi gerado por script, o script em `arte/blender/protagonista.py`.
4. Uma imagem `a2_previa.png` com o modelo de perfil.

## Como o jogo vai usar

Ele substitui a cápsula de `personagens/protagonista/protagonista.tscn`. O shader do jogo faz o lápis, a tinta e a cor. Por isso o modelo vem só com as cores base, sem sombra pintada.

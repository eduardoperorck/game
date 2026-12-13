# A16 · Ajustes da rodada A9–A15

**Estado:** aberto

Pequenos ajustes no que já foi integrado. O resto da rodada ficou muito bom (ver os comentários nos PRs 10 a 16).

## 1. Sombra do dash vista de trás e de frente (A14)

A sombra desenhada corre **de lado** (para a direita), e o jogo vira o desenho quando o dash vai para a esquerda da tela. Mas a câmera fica atrás do herói: o dash mais comum é **para a frente**, longe da câmera, e aí a sombra aparece de perfil, como se corresse de lado.

| Arquivo | Quadros | O que mostra |
|---|---|---|
| `dash_sombra_costas_entrar.png` | 6 | o corpo vira sombra **de costas** para a câmera, esticando para o fundo da tela |
| `dash_sombra_costas_corpo.png` | 6 em laço | a sombra de costas indo para longe (mais alta que larga, os fios para trás, para perto da câmera) |
| `dash_sombra_frente_corpo.png` | 6 em laço | a mesma vindo **em direção** à câmera, com os dois olhos brancos |

Mesmo formato do A14: 512 px por quadro, 24 q/s, centro do peito.

## 2. Corretor some no fundo escuro (A12)

Na arena (cinza-azulada, escura) o Corretor quase vira só a silhueta: o terno, a cabeça e o carimbo ficam no mesmo tom. Para dar para ler de longe numa luta:

- clarear um pouco o terno (cinza-azulado médio) ou pôr uma borda de luz pintada nos ombros e nas costas;
- deixar a cara do carimbo e o crachá bem branco-osso (já estão quase lá);
- um detalhe claro que mostre **para onde ele olha** (óculos, viseira ou o crachá maior).

Mandar o `corretor.glb` e o `arquivista.glb` de novo, com os mesmos ossos e animações.

## 3. Ícone "Some na sombra" (A15)

O pedido era "só os dois olhos brancos numa nuvem negra". O ícone ficou com estilhaços e sem os olhos. Refazer com os **dois olhos** bem visíveis no meio da nuvem.

## O que entregar

Em `arte/entrada/a16/`: as 3 folhas da sombra, os dois GLBs revisados e o ícone.

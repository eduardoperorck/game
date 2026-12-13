# A14 · Efeitos do dash de sombra e do pulo (desenhados à mão)

**Estado:** aberto · **prioridade** (pode vir antes dos outros abertos)

Regras técnicas: `arte/pedidos/README.md`. Este pedido é **2D**: folhas de quadros (flipbook) que o jogo toca em cartões virados para a câmera ou deitados no chão.

## Por que

O dono jogou e achou os efeitos do **dash** e do **pulo** "feios e bizarros". Hoje eles são feitos só por código:

- **dash:** o corpo some em ruído (fica cheio de buracos, parece defeito), e no lugar dele aparecem bolhas redondas de fumaça que parecem pedras;
- **pulo duplo:** um punhado das mesmas bolhas e um anel liso embaixo dos pés;
- **pouso:** só o corpo achatando.

Falta desenho de verdade: fumaça com forma, direção e ritmo.

## Cores: só escuras

O dono pediu: **nada de roxo nem violeta**. A sombra é **negra**:

- miolo: preto `#0B0B0D` e carvão `#1A1A1E`;
- meio-tom: `#2C2C31`;
- luz e borda: cinza-osso `#8E8B84`, pouca;
- traço: contorno de tinta preto, grosso por fora e fino por dentro (o mesmo acabamento de HQ do A8).

Precisa ler sobre o chão cinza-escuro do Purgatório. Por isso use a borda cinza-osso nas pontas dos fios, e não em volta de tudo.

## Referências (de função, não de desenho)

- a sombra do Zed (LoL) e o "shade" do Hollow Knight;
- a fumaça de tinta de *Sifu* e de *Hades*;
- os efeitos 2D desenhados de *Arcane*;
- as linhas de velocidade dos mangás.

## 1. Dash de sombra (o herói **vira** a sombra)

O dash dura **0,18 s** e anda cerca de **3,6 m**. O corpo some no começo e volta no fim. O jogo põe o desenho no lugar dele.

| Arquivo | Quadros | Laço | Como o jogo usa | O que mostra |
|---|---|---|---|---|
| `dash_sombra_entrar.png` | 6 | não | cartão de frente para a câmera, no corpo | o corpo explode para trás em fios de tinta; o contorno da pessoa ainda dá para ver no quadro 1 |
| `dash_sombra_corpo.png` | 6 | sim | cartão que anda junto com o herói | uma **mancha de tinta com forma de gente deitada para a frente**, esticada no sentido do dash; dois pontos claros de olho na frente; fios saindo para trás |
| `dash_sombra_rastro.png` | 8 | não | vários cartões largados no caminho | pedaços de fumaça que esticam, enrolam e somem **comidos de fora para dentro** (sem fade de transparência) |
| `dash_sombra_sair.png` | 6 | não | cartão no corpo, no fim | os fios voltam e se fecham numa silhueta de pé, que vira o herói |
| `dash_riscos.png` | 4 | não | cartão de frente para a câmera | linhas de velocidade negras, de mangá, apontando para trás |
| `dash_chao.png` | 6 | não | deitado no chão (visto de cima) | marca de arrasto: duas faixas de poeira escura que abrem e somem |

- Desenhe o corpo **de lado, indo para a direita**; o jogo espelha.
- Ponto de apoio: o centro do quadro fica no **peito** (1 m de altura); a figura ocupa uns 80% da altura do quadro.

## 2. Pulo, pulo duplo e pouso

| Arquivo | Quadros | Laço | Como o jogo usa | O que mostra |
|---|---|---|---|---|
| `pulo_chao.png` | 6 | não | deitado no chão | anel de poeira que abre do pé (pulo normal) |
| `pulo_duplo_sopro.png` | 8 | não | cartão de frente, embaixo dos pés | **uma lufada de sombra que empurra o herói para cima**: um leque de fios negros para baixo e para os lados, como um passo no ar |
| `pulo_duplo_degrau.png` | 6 | não | deitado, embaixo dos pés, no ar | um "degrau" de tinta que racha e se desfaz (o chão que ele pisou no ar) |
| `pousar_leve.png` | 6 | não | cartão de frente, no pé | dois sopros de poeira baixos, para os lados |
| `pousar_pesado.png` | 8 | não | cartão de frente + deitado | poeira mais alta, pedrinhas e uma rachadura curta no chão |

- Ponto de apoio dos cartões de pé: **embaixo, no meio** (onde fica o pé).

## 3. Ícones das habilidades da espada (HUD)

O HUD agora tem a barra de habilidades do jeito do Valorant (C, Q, E, X). Hoje cada caixa mostra só as iniciais.

| Arquivo | Habilidade | O que mostra |
|---|---|---|
| `icone_lancador.png` | C · Lançador | a espada cortando para cima, uma seta curva |
| `icone_corte_em_linha.png` | Q · Corte em linha | um risco reto e longo, com o herói de sombra na ponta |
| `icone_aparar.png` | E · Aparar | a espada de lado segurando um golpe, faísca no ponto de choque |
| `icone_mil_cortes.png` | X · Mil cortes | vários riscos cruzados em volta de um ponto, estilo estrela |

- 256 × 256 px, fundo transparente, desenho branco-osso `#ECE8DF` com contorno preto (o jogo escurece e pinta de dourado quando precisa).
- Traço grosso, para ler em 60 px.

## Formato

- PNG com fundo transparente, **folha na horizontal**, **512 × 512 px por quadro**.
- Tocado a **24 quadros por segundo** (o dash inteiro cabe em uns 5 quadros: o desenho precisa ler rápido).
- Cores chapadas, **sem degradê suave nem transparência parcial no miolo** (o jogo corta em alfa); a borda pode ter 1–2 px de antisserrilhado.
- Um GIF de cada efeito sobre fundo cinza `#3A3A40`, e um GIF do herói fazendo o dash e o pulo duplo **visto de trás, pela câmera do jogo** (pode ser montagem).

## O que entregar

Em `arte/entrada/a14/`: as 11 folhas, os 4 ícones, os GIFs e uma linha por arquivo no PR dizendo quadros e ponto de apoio.

## Como o jogo vai usar

- Sai o ruído que abre buracos no corpo: o corpo some rápido (2 quadros) e o `dash_sombra_corpo` entra no lugar.
- Saem as bolhas redondas (`FumacaToon`) do dash e do pulo duplo; elas ficam só para a Névoa, até ela ganhar desenho também.
- O pedido A13 continua com as **animações** (as poses do corpo); este pedido é o **desenho dos efeitos**.

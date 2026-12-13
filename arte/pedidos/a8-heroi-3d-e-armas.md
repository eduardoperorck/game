# A8 · Herói em 3D, dash e armas (referências: League of Legends e Arcane)

**Estado:** integrado (falta só o escudo, que entrou no pedido depois)

## O que mudou

O jogo virou **3D em terceira pessoa**: a câmera fica atrás do herói, a uns 5 m, um pouco acima do ombro, com campo de visão de 65°. O jogador vê o herói **quase sempre de costas**, girando em volta com o mouse. É o jeito de WoW, Zelda e Fortnite. A cena de teste é `salas/arena.tscn`.

Tudo o que foi feito até o A7 pensava numa câmera de lado (2D/2.5D): animações de perfil, rastro do dash na horizontal da tela, armas lidas de lado. Este pedido refaz o que o jogador vê de costas.

**Este pedido troca a direção de arte do A1 no 3D.** O A1 continua valendo para a paleta e o clima, mas o acabamento muda (veja "Estilo").

## Referências (só para entender: o desenho final é nosso)

As referências servem para mostrar **como a coisa funciona e o clima**. Não copie o desenho, o nome, o símbolo nem o logo de nenhuma delas. Cada peça precisa parecer nossa: misture as ideias, mude a forma, ponha a marca do jogo (o que é lembrado existe; o que é esquecido se apaga).

### Estilo: Arcane (Fortiche)

- Modelos 3D com **textura pintada à mão**, com a luz e a sombra **pintadas na textura** (não só no shader). Pinceladas visíveis, bordas de cor, pouca textura fotográfica.
- Fundos pintados em 2D sobre geometria simples (projeção).
- **Efeitos desenhados à mão em 2D** (fumaça, faísca, rastro, magia) por cima do 3D, não partículas realistas.
- Leitura: [80.lv · textura em Arcane](https://80.lv/articles/a-closer-look-at-texturing-in-arcane), [80.lv · fundos de Arcane, pintura + 3D](https://80.lv/articles/arcane-artists-show-how-they-combine-traditional-art-3d-for-backgrounds), [Creative Bloq · temporada 2 (aquarela, carvão)](https://www.creativebloq.com/art/2d-animation/how-the-creative-team-behind-netflixs-arcane-pushed-the-animation-even-further-for-the-second-season), [Red Shark · o processo da Fortiche](https://redsharknews.com/why-netflixs-arcane-looks-so-good-how-fortiche-ramped-up-the-animation-pipeline).

### Clima: Ilha das Sombras, mas não verde

- Sombrio, arriscado, um lugar que está se apagando. Névoa que se mexe, correntes, lanternas, coisas penduradas balançando.
- **Sem o verde-espectral** da Ilha das Sombras. Base: azul-noite e violeta acinzentado (a paleta do A1). Destaques: branco-osso (o que ainda é lembrado) e ouro velho / âmbar (luz, golpe forte).
- O cenário **não pode ser parado**: névoa correndo no chão, tecido e corrente balançando, luz de lanterna tremendo. Neste pedido só o conceito disso (item 1); os modelos vêm depois.

## O que entregar (em `arte/entrada/a8/`)

Faça em duas etapas. **Entregue a etapa 1 sozinha primeiro** e espere a revisão.

### Etapa 1: a folha de estilo (antes de qualquer modelo)

1. `estilo_3d.png` (1920 x 1080): o herói **de costas, visto pela câmera do jogo** (atrás e acima do ombro), no meio de um canto da arena, com um inimigo à frente erguendo o golpe. Pintado no estilo acima. É o quadro que o jogo vai tentar parecer.
2. `estilo_detalhes.png`: três recortes do mesmo quadro: o tratamento da pele/roupa (pincelada), um rastro de dash, e a névoa do chão.
3. Uma linha em texto (na descrição do PR) com a paleta: 6 a 8 cores em hex.

### Etapa 2: herói, dash e armas

#### 2.1 Animações do herói para 3D (`heroi_3d.glb`)

O mesmo herói do A2 (mesmo esqueleto e nomes de osso, para não quebrar o jogo), com animações novas. Regras:

- **Paradas no lugar** (sem root motion): o jogo é que move o corpo. O quadril pode balançar, mas a raiz fica no zero.
- Frente do modelo em **+X** (como no A2); o jogo gira.
- 30 quadros por segundo. As de laço precisam emendar o último quadro no primeiro.
- Pensadas para serem **lidas de costas**: braço e arma abrindo para os lados, não só para a frente; ombros e quadril girando.

| Nome | Quadros | Laço | O que mostra |
|---|---|---|---|
| `parado` | 60 | sim | respiração, arma na mão |
| `andar` | 30 | sim | |
| `correr` | 20 | sim | tronco inclinado, braços largos |
| `andar_lado_e`, `andar_lado_d`, `andar_tras` | 30 | sim | andar com alvo travado (de frente para o inimigo) |
| `pulo_subindo`, `pulo_topo`, `pulo_caindo` | 8 cada | não | |
| `pousar` | 8 | não | |
| `dash` | 6 | não | corpo baixo e esticado, quase deitado na direção do dash |
| `deslizar` | 16 | não | de lado no chão, uma perna esticada (passa embaixo de uma viga de 1 m) |
| `golpe_1`, `golpe_2`, `golpe_3` | 10 a 14 | não | o combo; o 3 é maior, com o corpo todo; cada um começa onde o outro termina |
| `golpe_cima` | 12 | não | lançador: de baixo para cima, o herói sobe junto (o jogo faz o pulo) |
| `golpe_ar` | 10 | não | golpe curto no ar, usado no combo depois do lançador |
| `mergulho` | 6 + 10 | não | descer reto com a arma para baixo, e o impacto no chão |
| `tiro` | 12 | não | puxar e soltar (arco) ou girar e jogar (lanterna) |
| `dano`, `cair` | 10, 30 | não | |

Se der, uma versão dos três golpes do combo para cada família de arma: **uma mão** (espada), **duas adagas**, **duas mãos** (machado), **haste** (lança), **arco** e **corrente**. Se não der, faça a da espada e diga no PR.

#### 2.2 O dash em 3D

O rastro do A2 é uma faixa horizontal na tela: funciona de lado, mas não de costas. Agora:

- `dash_fantasma.png`: 4 quadros (folha 4 x 1, 512 px cada), a **silhueta do herói em grafite**, do denso ao que some. O jogo larga 3 ou 4 dessas no caminho do dash, viradas para a câmera.
- `dash_risco.png`: 4 quadros de **riscos de velocidade** saindo do corpo para trás (como linhas de ação de mangá), legíveis quando o herói dá dash **para longe da câmera** (o caso mais comum).
- `dash_poeira.png`: um sopro de pó/névoa no chão, onde o dash começa.

#### 2.3 As sete armas (`armas/<nome>.glb`)

Origem no **punho**, apontando para **+X**, em metros, até 2.000 triângulos, um material com **textura pintada à mão** de 1024 px (luz pintada, como no estilo). O jogo já usa estes números (alcance, abertura do golpe), então o tamanho importa.

| Arquivo | Como luta no jogo | Tamanho | Referência de função e clima (não copiar) |
|---|---|---|---|
| `espada.glb` | equilibrada, golpe largo de 130°, 2,2 m | lâmina 0,8 m | a lâmina quebrada e rúnica da Riven; a espada larga do Garen |
| `adagas.glb` (duas iguais) | rápidas, curtas, marcam o inimigo | 0,4 m cada | as lâminas do Talon; os kamas da Akali |
| `machado.glb` | lento, pesado, pega em volta (200°) | cabo 0,9 m | o machado do Darius; os do Olaf |
| `lanca.glb` | longa e estreita (45°), 3,4 m | 2 m | a lança e o escudo do Pantheon; as lanças da Kalista; a do Xin Zhao |
| `arco.glb` | de longe, segue a mira da câmera | 1,1 m de altura | o arco de gelo da Ashe; o arco corrompido do Varus |
| `lanterna.glb` + `corrente.glb` | joga a lanterna na corrente e **puxa o inimigo** até o herói | lanterna 0,3 m; corrente em elos que repetem | a lanterna e o gancho do Thresh: a lanterna guarda o que foi esquecido (sem a luz verde: âmbar ou branco-osso) |
| `escudo.glb` | jogado: pula entre até três inimigos e volta para a mão | 0,75 m de diâmetro | o escudo do Capitão América (Marvel) e o do Braum (LoL): redondo, gira no ar |

Para cada arma, um efeito 2D de golpe (folha de 4 quadros, 512 px): o **risco do golpe visto de cima e de trás** (um arco deitado), da largura que a tabela diz. Para o arco, a flecha; para a lanterna, o brilho e o elo da corrente esticada.

## Como o jogo vai usar

- `heroi_3d.glb` troca o modelo de `personagens/heroi/heroi.tscn`; o código já chama `parado`, `andar`, `pulo_*`, `pousar`, `dash`, `deslizar`, `dano` e um golpe genérico.
- As armas vão no osso `mao_d` (girado 90°: o modelo em +X segue os dedos).
- A folha de estilo decide o shader novo do 3D (hoje o jogo usa o shader de HQ do A1).
- As armas de hoje são caixas provisórias em `sistemas/armas/arma.gd` (`formas()`).

# A13 · Animações de parkour, combos fluidos e a transformação em sombra

**Estado:** aberto

Regras técnicas: `arte/pedidos/README.md`, seção "Regras técnicas do 3D". As animações vão **no mesmo `heroi_3d.glb`** do herói adulto (PR 8), com o mesmo esqueleto e os mesmos nomes de osso. 30 quadros por segundo, **sem root motion** (o jogo move o corpo), laços que emendam.

## Por que

O dono jogou e achou o movimento **"robotizado"**: as poses trocam duras, o pulo e o pulo duplo não convencem, e os golpes não emendam. O jogo é de **combos e cancelamentos** (como a Riven do LoL: uma ação corta a outra) e de **parkour**. Já está no código:

- deslizar → Q (a rasteira derruba, o herói avança e joga o inimigo para cima, e sobe junto);
- dash → golpe com **investida** (o herói voa até 7 m até o alvo em 0,12 s e golpeia);
- golpe → Q; golpe → dash; troca de arma no ar.

Hoje tudo isso usa as animações do A8, que foram feitas para ações soltas. Este pedido faz as **transições** e o **parkour**.

Referências de movimento (função, não desenho): o parkour de *Mirror's Edge* e de *Dying Light*; *Prince of Persia: The Lost Crown*; os cancelamentos da Riven e o Q do Lee Sin (LoL); a sombra do Zed (LoL) e o Ekko; o Homem-Aranha da Insomniac (Marvel) no ar.

## 1. A transformação em sombra (o dash)

O dono quer que o herói **vire a sombra** no dash, e não só deixe uma sombra para trás. O jogo já escurece o corpo e acende a borda em roxo durante o dash (shader); faltam a animação e o desenho.

| Nome | Quadros | O que mostra |
|---|---|---|
| `sombra_entrar` | 4 | o corpo se curva para a frente e começa a se desfazer: braços e cachecol viram fios |
| `sombra` | 6, laço | o corpo esticado, quase deitado, como fumaça com forma de gente |
| `sombra_sair` | 6 | os fios se juntam de volta e ele cai em pé, pronto para golpear |

E em 2D (`efeitos/`, folha na horizontal, 512 px por quadro, fundo transparente):

- `sombra_dissolver.png` (8 q.): o corpo se desfazendo em fios de grafite e fumaça violeta.
- `sombra_juntar.png` (8 q.): o contrário.
- `sombra_rastro.png` (4 q., laço): a fumaça que fica no caminho.

Sem o verde: violeta, azul-noite, preto, com a borda branca-osso.

## 2. Pulo e parkour

| Nome | Quadros | Laço | O que mostra |
|---|---|---|---|
| `pulo_impulso` | 4 | não | antecipação: dobra os joelhos e joga os braços |
| `pulo_subindo` | 8 | sim | o corpo esticado subindo |
| `pulo_topo` | 10 | sim | o corpo leve, quase parado no ar |
| `pulo_caindo` | 8 | sim | braços abertos, pernas prontas |
| `pulo_duplo` | 16 | não | **mortal para a frente encolhido** (joelhos no peito), abrindo no fim; o centro do giro é o quadril |
| `pousar_leve`, `pousar_pesado` | 6, 12 | não | o pesado dobra até o chão |
| `rolamento` | 16 | não | cair de alto e rolar para a frente, já correndo |
| `correr_comecar` | 8 | não | arrancada, o corpo inclinado |
| `correr_parar` | 12 | não | derrapada, o pé de trás freando |
| `virar_180` | 10 | não | virar para trás correndo |
| `parede_correr_e`, `parede_correr_d` | 20 | sim | correr na parede (para depois) |
| `parede_pulo` | 10 | não | empurrar a parede e saltar para o lado oposto |

## 3. Combos e transições

| Nome | Quadros | O que mostra |
|---|---|---|
| `deslizar_entrar` | 6 | do correr para o deslize, sem pular pose |
| `deslizar` | 12, laço | de lado no chão, uma perna esticada |
| `deslizar_golpe_cima` | 14 | **do deslize direto para o lançador**: levanta girando e corta para cima (o Q saindo do deslize) |
| `investida` | 6 | voar até o alvo com a arma à frente (o golpe que corta o dash) |
| `investida_golpe` | 10 | o corte que sai da investida |
| `golpe_ar_1`, `golpe_ar_2`, `golpe_ar_3` | 10, 10, 14 | combo no ar; o 3 crava para baixo |
| `tiro_ar` | 10 | atirar com o arco no ar, apontando para baixo |
| `trocar_arma` | 8 | girar a arma nas costas e sacar a outra (rápido, o golpe vem logo depois) |

Todos precisam **começar em pose parecida com a de onde vêm** (o jogo mistura em 0,06 s): o `deslizar_golpe_cima` começa na pose do `deslizar`; a `investida` começa na pose do `sombra_sair`.

## O que entregar

- O `heroi_3d.glb` com as animações novas somadas às de agora (as antigas ficam), em `arte/entrada/a13/`.
- As folhas 2D em `arte/entrada/a13/efeitos/`.
- Um GIF curto de cada grupo: o dash de sombra, o pulo com o pulo duplo, e o combo deslizar → Q → golpes no ar, vistos **de trás, pela câmera do jogo**.

## Como o jogo vai usar

- O dash toca `sombra_entrar`, `sombra` e `sombra_sair` com o shader de sombra por cima, e larga `sombra_rastro` no caminho.
- O pulo duplo toca `pulo_duplo` no lugar do giro feito no código.
- Os cancelamentos tocam as transições (`deslizar_golpe_cima`, `investida`).

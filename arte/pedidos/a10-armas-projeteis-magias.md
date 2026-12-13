# A10 · Armas novas, escudo, projéteis e efeitos de magia

**Estado:** integrado em parte (flecha 3D, escudo novo, saída e impacto da flecha, lanterna e escudo). Martelo, foice, manoplas, pistola-lâmina e magias: aprovados, esperando o kit de cada um.

Regras técnicas: `arte/pedidos/README.md`, seção "Regras técnicas do 3D". Mesmo acabamento do herói adulto do A8 (PR 8): detalhado, pintado à mão, luz pintada na textura.

O dono acha os projéteis "muito padronizados, só um flash branco". Este pedido dá **cara própria a cada tiro, impacto e magia**. O Claude está fazendo agora uma versão provisória no código; os desenhos daqui entram no lugar dela.

Referências servem para **função e clima**, nunca para copiar desenho, nome ou símbolo. Cada peça precisa parecer nossa e caber na regra do mundo: **o que é lembrado existe; o que é esquecido se apaga**. Sem o verde da Ilha das Sombras.

## 1. O escudo que faltou no A8

`armas/escudo.glb`: redondo, 0,75 m de diâmetro, origem na alça, frente em +X. É jogado, **gira deitado no ar**, pula entre até três inimigos e volta para a mão. Referência de função: o escudo do Capitão América (Marvel) e o do Braum (LoL). O nosso: madeira escura com aro de ferro velho e marcas riscadas de nomes, como uma lápide redonda.

## 2. Quatro armas novas (`armas/<nome>.glb`)

Origem no punho, frente em +X, até 20 mil triângulos, textura de 1024 px.

| Arquivo | Como vai lutar | Tamanho | Referência de função (não copiar) |
|---|---|---|---|
| `martelo.glb` | jogado longe; segurar o botão chama de volta, acertando quem estiver no caminho | cabo 0,6 m, cabeça 0,35 m | o martelo do Thor (Marvel); o da Poppy (LoL) |
| `foice.glb` + `foice_corrente.glb` | gira em volta do herói; segurar estica a corrente | lâmina 0,7 m; elos que repetem | Kayn, Pyke (LoL) |
| `manoplas.glb` (duas, esquerda e direita) | socos curtos, combo longo, o último joga o inimigo para cima | antebraço inteiro | as manoplas da Vi (Arcane) e do Sett |
| `pistola_lamina.glb` | combo de perto que termina num tiro | 0,5 m | Gangplank, Graves, Lucian (LoL) |

## 3. Projéteis (`efeitos/projeteis/`)

Para cada um: **o objeto em voo**, **o clarão de saída** e **o impacto**. Folhas na horizontal, 512 px por quadro, fundo transparente. O objeto em voo pode ser um `.glb` pequeno (até 3 mil triângulos) em vez de folha, se ficar melhor girando em 3D.

| Projétil | Em voo | Saída | Impacto |
|---|---|---|---|
| Flecha (arco) | `flecha.glb` + `flecha_rastro.png` (4 q.): risco de grafite que fica para trás | `flecha_saida.png` (4 q.): a corda soltando, lascas de luz | `flecha_impacto.png` (6 q.): estilhaço em estrela, a flecha quebrando |
| Lanterna (corrente) | `lanterna_brilho.png` (4 q., laço): halo âmbar tremendo em volta da lanterna | `lanterna_saida.png` (4 q.) | `lanterna_impacto.png` (6 q.): a lanterna abre e solta almas de papel (âmbar e branco-osso) |
| Escudo | `escudo_rastro.png` (4 q.): arco de giro deitado | | `escudo_impacto.png` (6 q.): pancada seca, lascas de madeira |
| Martelo | `martelo_rastro.png` (4 q.) | | `martelo_impacto.png` (6 q.): raio curto que bate no chão (ouro velho, não azul) |
| Tiro da pistola | `bala.png` (4 q.): risco curto e brilhante | `pistola_saida.png` (4 q.): fumaça de pólvora pintada | `bala_impacto.png` (6 q.) |

O impacto genérico de hoje (`visual/efeitos/` do A6) continua para os golpes de perto.

## 4. Efeitos das três magias (`efeitos/magias/`)

| Magia | O que faz no jogo | Desenhar |
|---|---|---|
| Rebobinar | o herói volta para onde estava 2,5 s atrás | `rebobinar_rastro.png` (4 q.): o caminho de volta como fita de filme rasgada; `rebobinar_chegada.png` (6 q.): ponteiros de relógio girando ao contrário |
| Mão da lembrança | uma mão enorme cai no alvo e joga todos para cima | `mao_da_lembranca.glb` (até 20 mil, com animação `cair` de 14 quadros, 3 m de altura): mão de papel e tinta, dedos que se desfazem em fios; `mao_circulo.png` (4 q., laço): o círculo de aviso no chão; `mao_impacto.png` (8 q.) |
| Sombra | uma sombra corre à frente e repete os golpes | `sombra_corpo.png` (4 q., laço): fumaça negra (preto e carvão, sem roxo) para pôr em volta da silhueta do herói; `sombra_troca.png` (6 q.): o estalo de trocar de lugar |

## 5. Riscos dos golpes das armas novas

Como no A8: `golpe_<arma>.png`, 4 quadros, o risco visto de cima e de trás.

## O que entregar

- Tudo em `arte/entrada/a10/`, com as pastas acima.
- Uma folha `a10_previa.png` com cada arma e projétil, e um GIF curto de cada projétil em voo.
- Se der, animações novas do herói para as armas novas no mesmo `heroi_3d.glb` (`golpe_1_martelo`, `golpe_1_foice`, `golpe_1_manoplas`, `golpe_1_pistola`, e assim até 3, e `arremesso_martelo`). Se não der, diga no PR: o jogo usa a animação da espada.

## Como o jogo vai usar

- As armas entram em `dados/armas_rpg/` e nos pedestais da arena.
- O projétil em voo é um sprite virado para a câmera, ou o `.glb` girando; o rastro é largado a cada 0,05 s e some em 0,3 s.
- A saída aparece na mão do herói; o impacto, no ponto do acerto, virado para a câmera.

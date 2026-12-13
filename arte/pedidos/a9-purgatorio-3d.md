# A9 · Mapa: o Purgatório em 3D

**Estado:** aprovado (etapa 2 no PR 16). Guardado em `arte/entrada/a9/`; entra no jogo quando o dono abrir a fase do mapa.

Regras técnicas: `arte/pedidos/README.md`, seção "Regras técnicas do 3D". Mesmo acabamento do herói adulto do A8: detalhado, pintado à mão, luz pintada na textura, estilo Arcane.

## O que é

O primeiro lugar de verdade do jogo, no lugar da arena cinza. É o começo da história (`docs/fatia-vertical.md`, salas 1 a 3): uma **repartição sem fim onde os mortos esperam numa fila**, o guichê onde se é registrado, e os escritórios do Arquivo, por onde o herói foge.

O kit do A3 (portas de enrolar, balcão, arquivos) foi feito para o jogo lateral, simples e chapado. Este pedido refaz o lugar **para ser andado em volta, com a câmera atrás do herói**, e no acabamento detalhado.

## Clima

- Ilha das Sombras, **sem o verde**: azul-noite, violeta acinzentado, branco-osso nas coisas ainda lembradas, ouro velho e âmbar nas luzes.
- Burocracia que apodrece: papel por toda parte, carimbos, filas, números de senha, arquivos que vão até o teto e somem no escuro.
- O que foi esquecido **se apaga**: bordas de objetos que viram rabisco de grafite e somem, como o cachecol do herói.
- **Nada parado**: névoa correndo no chão, papéis voando, fitas e correntes balançando, lâmpadas tremendo, painéis de senha trocando de número.

Referências de clima (não copiar): os fundos pintados de Arcane (Fortiche); a Ilha das Sombras do LoL (sem o verde); os escritórios infinitos de *Control* e *Severance*; o tribunal de *Beetlejuice*.

## O lugar (planta)

Três trechos ligados, uns 120 m no total. A câmera fica a 5 m atrás do herói e um pouco acima: **paredes e tetos precisam deixar a câmera passar** (tetos a 6 m ou mais, ou abertos no escuro).

| Trecho | Tamanho | O que tem | Para que serve no jogo |
|---|---|---|---|
| 1 · A fila | corredor de 60 x 14 m | a fila de mortos (silhuetas simples, sem rosto), pedestais com fita, bancos, malas, um piano, painéis de senha pendurados | andar, pular as malas e o piano, conversar |
| 2 · O guichê | salão de 25 x 25 m | o balcão alto, o desenhista atrás, carimbos, papel até o teto, uma porta lateral | parada da história; depois o alarme |
| 3 · Os escritórios | 40 x 16 m, **dois andares** (o segundo a 3,5 m) | mesas, arquivos de aço como plataformas, estantes que tombam, escadas, uma viga a 1 m do chão | primeira luta: plataformas, deslizar, pulo duplo |

Números do herói, para medir as plataformas: pula 2,6 m (com o pulo duplo, uns 4,5 m); o dash anda uns 5 m; ele **desliza por baixo de algo a 1 m** do chão; tem 1,8 m de altura e anda a 7,5 m/s.

## O que entregar (em `arte/entrada/a9/`)

Em duas etapas, como no A8. **Entregue a etapa 1 sozinha** e espere a revisão.

### Etapa 1 · Conceito

1. `a9_conceito_fila.png`, `a9_conceito_guiche.png`, `a9_conceito_escritorios.png` (1920 x 1080): cada trecho **visto pela câmera do jogo**, com o herói de costas.
2. `a9_planta.png`: a planta vista de cima, com as medidas, por onde o herói anda, onde pula e onde luta.

### Etapa 2 · Kit e mapa

1. **Kit** (`kit/<peça>.glb`): as peças que repetem (piso, parede, porta de enrolar, coluna, arquivo, mesa, cadeira, estante, balcão, pedestal com fita, banco, mala, piano, painel de senha, luminária, pilha de papel, escada), na grade de 1 m, até 20 mil triângulos cada, com **um atlas de textura** para o kit todo se der.
2. **Mapa montado** (`purgatorio.glb`): os três trechos montados com o kit, na posição certa. Para o chão e as paredes que o herói toca, ponha uma malha simples com o nome terminando em `-colonly` (o Godot vira isso em colisão e não desenha). Marque com objetos vazios:
   - `inicio` (onde o herói começa),
   - `inimigo_1`, `inimigo_2`... (onde os inimigos aparecem),
   - `conversa_<nome>` (onde ficam os personagens que falam).
3. **Coisas que se mexem**, cada uma com a animação em laço no próprio `.glb`: `luminaria_balanca.glb`, `fita_balanca.glb`, `painel_senha.glb` (troca de número), `papeis_voando.glb`, `corrente_pendurada.glb`.
4. **Efeitos 2D** (`efeitos/`): `nevoa_chao.png` (folha de 8 quadros em laço, para correr no chão), `poeira_luz.png` (partículas num raio de luz), `papel_voando.png` (6 quadros).
5. **Fundo** (`ceu.png`, 4096 x 2048, panorama equirretangular): o escuro em volta, com arquivos que somem no alto, luzes muito longe e a fila que continua até perder de vista.
6. Se der, o script do Blender que monta o mapa, em `arte/blender/`.

## Como o jogo vai usar

- `purgatorio.glb` entra como uma cena nova, `salas/purgatorio.tscn`, e vira a cena inicial no lugar da arena (a arena fica como sala de teste).
- O `ceu.png` vai no fundo (um `Sky` com o panorama), com névoa de volume escura por cima.
- O jogo põe uma luz lateral fria e algumas lâmpadas âmbar que tremem.
- As coisas que se mexem tocam a animação delas em laço, cada uma começando num quadro diferente.

## Revisão da etapa 1 (PR 9)

Aprovada. As três pinturas acertam o clima: a luz que guia o olhar, a névoa no chão, o vermelho só no alarme, o herói lendo bem de costas. A planta e o corte resolvem as alturas (viga de 1 m, galeria a 3,5 m, teto a 9,5 m nos escritórios).

Para a etapa 2:

- Siga a planta do PR 9, com a curva pela porta lateral e os 125 m.
- Os números de senha (047) e de balcão (04) são ótimos: faça o painel da fila trocar de número em laço.
- O sol que entra pelas janelas altas vira raio de luz no jogo: entregue a janela com o vidro e o jogo põe o raio e a poeira.
- O desenhista, a menina e a senhora entram depois, num pedido de personagens. Na etapa 2, só marque onde eles ficam (`conversa_<nome>`).
- A fila de mortos pode ser uma ou duas silhuetas que repetem, com pequenas variações, para não pesar.

# A11 · Itens

**Estado:** aprovado e pausado (o dono tirou os itens do jogo por agora). Guardado em `arte/entrada/a11/`.

Regras técnicas: `arte/pedidos/README.md`, seção "Regras técnicas do 3D". Mesmo acabamento do A8.

## O que é um item

O herói leva **três itens** ao mesmo tempo. Eles decidem o jeito de jogar: um herói com Coração de ferro e Dente faminto aguenta tudo; um com Botas e Pedra-trovão corre e espalha raios. Alguns são **mágicos**: têm um efeito que se usa com as teclas 1, 2 e 3.

Na lore, cada item é **uma lembrança que virou objeto**: alguém lembrava muito daquilo, e por isso ele existe e tem poder. Por isso todos parecem **usados, gastos, de alguém**: nada novo nem brilhante.

## Os nove itens

Referências servem para **função**, nunca para copiar o desenho.

| Arquivo | Item | Efeito no jogo | De quem era (ideia de lore) | Referência de função |
|---|---|---|---|---|
| `ampulheta` | Ampulheta parada | **usar:** vira estátua de vidro por 2 s; nada o atinge, e os inimigos perdem a trava | de um relojoeiro que pediu mais um minuto | Zhonya (LoL); a Joia do Tempo (Marvel) |
| `espelho` | Espelho rachado | **usar:** solta um reflexo do herói que chama os inimigos por 3 s | de uma atriz esquecida | Shaco, LeBlanc (LoL); Loki (Marvel) |
| `frasco` | Frasco de lembrança | **usar:** cura 3 de vida; 2 cargas, que voltam ao descansar | o remédio de uma avó | as poções de RPG |
| `coracao` | Coração de ferro | mais 3 de vida; recupera 1 a cada 6 s fora da luta | o relógio de bolso de um bombeiro | Warmog, Heartsteel (LoL) |
| `dente` | Dente faminto | a cada 4 acertos, cura 1 | de um cão de guarda | Bloodthirster (LoL); Vampira (Marvel) |
| `botas` | Botas do mensageiro | 20% mais rápido; dois dashes seguidos | de um carteiro que nunca entregou a última carta | Flash (DC); as botas de Hermes |
| `pedra_trovao` | Pedra-trovão | a cada 4 golpes, um raio pula em até 3 inimigos | um para-raios de igreja | Statikk Shiv (LoL); Thor (Marvel) |
| `lamina_eco` | Lâmina-eco | depois de uma magia, o próximo golpe tira 3 a mais e solta uma onda | o diapasão de um afinador de pianos | Sheen, Lich Bane (LoL) |
| `anel` | Anel da vontade | a magia recarrega 35% mais rápido | uma aliança que ninguém tirou | o anel do Lanterna Verde (DC) |

## O que entregar (em `arte/entrada/a11/`)

Para cada item:

1. `<item>.glb`: o objeto, até 10 mil triângulos, origem no centro da base, de 15 a 40 cm. Ele fica girando em cima de um pedestal na arena e flutua do lado do herói quando ele usa o item.
2. `icones/<item>.png`: o ícone do HUD, 256 x 256, fundo transparente, contorno de nanquim, legível pequeno (48 px).
3. `usos/<item>.png`, só para os mágicos (ampulheta, espelho, frasco): o efeito de usar, 6 quadros, 512 px. A estátua de vidro rachando; o reflexo se partindo; o frasco abrindo em fios de luz.

E mais:

- `espaco_vazio.png` e `espaco_cheio.png` (128 x 128): a moldura dos três espaços de item no HUD.
- `a11_previa.png`: os nove juntos, com o nome.

## Como o jogo vai usar

- Cada item vira um recurso `Item` em `dados/itens/`.
- Os ícones ficam no HUD, no canto de baixo, com o número da tecla e a recarga por cima.
- Os modelos ficam em pedestais na arena para pegar com E.

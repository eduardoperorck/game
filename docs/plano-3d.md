# Plano do 3D

O jogo virou 3D em terceira pessoa (2026-12-13). Este é o plano daqui para a frente. Cada fase termina com o jogo publicado no navegador para o dono jogar.

## Feito

- **3D-1 · Arena e herói:** câmera atrás do ombro, movimento, pulo, dash, deslizar, combo, lançador, trava de alvo, seis armas de RPG, inimigo que avisa antes de bater.
- **3D-2 · Combate no ar e magias:** lançador com combo no ar, rasteira, pulo duplo, dois atacantes por vez, escudo que ricocheteia, três magias (F).
- **A8 · Arte do herói:** herói adulto pintado à mão (183 mil triângulos), sete armas modeladas, riscos dos golpes e dash desenhados.

## Fase 3D-3 · Itens, projéteis e troca de arma (feito)

1. **Itens:** o herói leva **3 itens** ao mesmo tempo. Eles decidem o jeito de jogar (mais vida, mais magia, mais velocidade, efeitos nos golpes). Alguns são **itens mágicos de verdade**, com um efeito que se usa (teclas 1, 2 e 3). Um painel mostra as características do herói (vida, dano, velocidade, recarga) mudando com os itens.
2. **Projéteis com animação:** cada tiro com cara própria. A flecha gira e deixa rastro; a lanterna balança e brilha na corrente; o escudo gira e deixa um arco. Cada um tem um clarão na saída e um impacto próprio na chegada. Por enquanto feito no código; depois troca pelos desenhos do A10.
3. **Arma e magia trocáveis:** dois espaços de arma e um de magia; trocar no meio da luta (o jeito exato o dono decide depois).

## Fase 3D-4 · O primeiro lugar de verdade (quando o A9 chegar)

- O Purgatório em 3D: a fila e o guichê, montados com o kit do A9, no lugar da arena cinza.
- Cenário que se mexe: névoa correndo no chão, tecido e corrente balançando, luz de lanterna tremendo.
- Luz lateral e fundo escuro, mais perto da pintura do A8.

## Fase 3D-5 · Inimigos de verdade (quando o A12 chegar)

- O Corretor em 3D, com animações e o aviso do golpe desenhado.
- Um segundo tipo que ataca de longe, para usar o dash e o escudo.

## Fase 3D-6 · A história volta

- As falas (Ink) e a memória (o que é lembrado existe) voltam para o 3D, sala por sala, como em `docs/fatia-vertical.md`.

## Pedidos de arte para o GPT

| Pedido | O quê | Estado |
|---|---|---|
| A9 | Mapa: o Purgatório em 3D (kit, céu, coisas que se mexem) | aberto |
| A10 | Armas novas, o escudo, projéteis e efeitos das magias | aberto |
| A11 | Itens: modelos e ícones | aberto |
| A12 | Inimigos 3D: o Corretor | aberto |
| A13 | Animações de parkour, combos e a transformação em sombra | aberto |

Ordem sugerida para o GPT: A10, A11, A9, A12. Os dois primeiros alimentam o que o Claude está fazendo agora.

## Orçamento de desempenho (navegador)

A cena toda deve ficar abaixo de 1,5 milhão de triângulos na tela (o contorno de HQ desenha cada modelo duas vezes).

| Peça | Triângulos | Textura |
|---|---|---|
| Herói | até 200 mil | 1024 a 2048 |
| Inimigo | até 40 mil (aparecem vários) | 1024 |
| Arma | até 20 mil | 1024 |
| Item | até 10 mil | 1024 |
| Peça de cenário | até 20 mil cada | 2048, ou atlas |

# A6 · Efeitos de golpe e quadro de HQ

**Estado:** integrado (PR 6; em `visual/efeitos/`; os respingos voltam em branco no A7)

## O que é

O combate tem um **combo por ritmo**: golpe 1, golpe 2, e um final. Se o jogador espera um instante antes do terceiro golpe, sai o **final pausado**: o jogo congela e a cena vira um quadrinho torto, com uma onomatopeia grande. Hoje tudo isso é texto e retângulos (`sistemas/combate/quadro_hq.gd`).

## O que entregar (em `arte/entrada/a6/`)

1. **Onomatopeias** em PNG com fundo transparente, letra desenhada à mão, contorno preto grosso, cor ouro velho com sombra chapada. Uns 1024 px de largura:
   - `pow.png` (mãos vazias)
   - `tranc.png` (chave)
   - `carimba.png` (carimbo)
   - `dong.png` (relógio)
2. **Moldura do quadro**: `moldura_quadro.png`, 1600 x 900, borda preta irregular de nanquim, miolo transparente. Pode ter um canto de legenda (caixa de texto de HQ) embaixo à esquerda.
3. **Risco do golpe**: `risco_golpe.png`, uma meia-lua de pincel seco, branca, fundo transparente, 512 x 256. O jogo pinta de outras cores.
4. **Faíscas de impacto**: `impacto_1.png` a `impacto_3.png`, estrelas de HQ pequenas, 256 x 256.
5. **Tinta** (para a magia, que vem depois): `respingo_1.png` a `respingo_3.png`, manchas de nanquim, 256 x 256.

## Como o jogo vai usar

As onomatopeias entram no quadro do final pausado, uma por arma. O risco substitui a meia-lua desenhada no código. As faíscas aparecem no ponto do acerto.

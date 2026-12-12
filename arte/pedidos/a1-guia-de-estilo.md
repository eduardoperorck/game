# A1 · Guia de estilo

**Estado:** integrado (paleta do Purgatório aplicada no protótipo em 2026-12-12)

## O que é o jogo

Ação e aventura lateral em 2.5D. O mundo segue uma regra: **o que é lembrado existe**. Coisas esquecidas viram rascunho e somem. O visual mistura 3D com regras de desenho 2D, na linha dos filmes do Aranhaverso: cores chapadas, sombras em faixas, retícula de pontos de gibi e contorno preto.

O protagonista é Ninguém: alguém de quem o mundo esqueceu. Ele começa desenhado a lápis, sem cor. Quando alguém lembra dele, o traço vira tinta. No fim, ganha cor.

A fatia do jogo tem duas áreas:

- **Purgatório:** uma repartição pública sem fim. Filas, guichês, carimbos, papel, arquivos de aço. Cores lavadas, bege, cinza e verde-repartição. O Arquivo, que manda ali, não tem estilo próprio: é tudo formulário.
- **Esquecido por descuido:** onde vão parar as coisas perdidas. Montes de guarda-chuvas, chaves, meias e brinquedos. Mais cor, mais bagunça, um pouco melancólico. No centro, uma fonte.

## O que entregar (em `arte/entrada/a1/`)

1. `a1_paleta.md`: uma tabela com as cores, em hexadecimal, para cada área: fundo, chão, objetos, personagens, sombra e destaque. Entre 8 e 12 cores por área.
2. `a1_purgatorio.png` e `a1_esquecido.png`: uma imagem de referência de cada área, vista de lado como no jogo, com o protagonista pequeno na cena.
3. `a1_protagonista_tracos.png`: o protagonista de perfil, três vezes, lado a lado: a lápis, a tinta e em cor.

## Como o jogo vai usar

Eu passo as cores da paleta para os materiais do jogo e uso as imagens como alvo do visual. Elas não entram no jogo.

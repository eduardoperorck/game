# A3 · Guichê do Purgatório (kit de cenário)

**Estado:** integrado (PR 3; em `cenario/modelos/`, montado em `salas/sandbox.gd`)

## O que é

O cenário inicial do jogo, a partir da sua imagem `arte/entrada/a2/a2_purgatorio.png`: um guichê de repartição com portas de enrolar, arquivos de gaveta, balcão com carimbo e papéis, piso de ladrilho e um pedestal de fila com fita.

Hoje o jogo usa este lugar como **sandbox**: uma sala longa onde se testa movimento, combate, armas e relíquias. Ela está montada com caixas cinzas em `salas/sandbox.gd`. O kit vai trocar essas caixas.

## Como a sala é

A câmera segue um **trilho 3D**: o chão faz curvas para o fundo e volta. O jogador anda em uma de três **faixas** (fundo, meio, frente), separadas por 1,6 m. Por isso as peças precisam ficar boas vistas de lado **e** um pouco de frente, nas curvas.

## O que entregar (em `arte/entrada/a3/`)

Cada peça em um `.glb` separado, com a origem no chão, no centro da base. Regras de `arte/pedidos/README.md`.

| Arquivo | Peça | Tamanho aproximado |
|---|---|---|
| `piso_ladrilho.glb` | Placa de piso, repete lado a lado | 2 x 2 m |
| `persiana.glb` | Porta de enrolar fechada (o fundo da sala), repete | 3 m de largura, 5 m de altura |
| `persiana_meia.glb` | Porta de enrolar meio aberta, com escuro atrás | 3 x 5 m |
| `balcao.glb` | Trecho de balcão de atendimento, repete | 3 m de largura, 1,1 m de altura, 0,8 m de fundo |
| `arquivo_gavetas.glb` | Arquivo de aço com 4 gavetas | 0,5 x 1,4 x 0,6 m |
| `estante.glb` | Estante alta de pastas (ela tomba no jogo; gira pela base) | 1,2 x 3,2 x 0,5 m |
| `pedestal_fila.glb` | Pedestal com fita retrátil | 1 m de altura |
| `placa_senha.glb` | Painel de senha pendurado, com o número em branco | 1 x 0,5 m |
| `lanterna.glb` | Luminária pendurada, com o fio (o jogador quica nela) | fio de 4 m, cúpula de 0,6 m |
| `espinhos.glb` | Grampos e pregos de grampeador no chão, repete | 2 x 0,4 m |
| `pilha_papel.glb` | Pilha de papel, para enfeitar | 0,4 m |

## Como o jogo vai usar

O shader do jogo faz o lápis, a retícula e o contorno. As peças vêm só com cor base chapada, na paleta do A1. Peças que repetem precisam encaixar sem emenda visível.

Uma imagem `a3_previa.png` com as peças lado a lado ajuda na revisão.

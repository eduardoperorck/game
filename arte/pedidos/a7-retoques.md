# A7 · Retoques do A4, A5 e A6, e o grampeador

**Estado:** pausado (era do jogo lateral; o dono pausou. Não fazer.)

As entregas A3 a A6 foram aprovadas e já estão no jogo. Faltam estes retoques, e uma arma nova que entrou depois do pedido A4.

## 1. Manchas de tinta em branco (A6)

`respingo_1.png` a `respingo_3.png` vieram em nanquim quase preto. No fundo escuro do Purgatório elas somem. Refaça em **branco**, como o `risco_golpe.png`: o jogo pinta na cor certa. Mesmo tamanho (256 x 256), fundo transparente.

## 2. O relógio parado às 4h12 (A4)

O texto da arma diz "Parou às 4h12". Ponha os ponteiros nessa hora: o das horas logo depois do 4, o dos minutos no 12 minutos (um pouco depois do 2). Só isso muda no `relogio.glb`.

## 3. O lacre partido (A5)

No jogo a relíquia se chama "Lacre partido": uma promessa quebrada. Faça uma rachadura que atravesse o selo, com um pedaço um pouco deslocado. O resto do `lacre.glb` continua igual, e o ícone `icone_lacre.png` acompanha.

## 4. O grampeador e o grampo (arma nova)

Uma quarta arma, de longe. Ela dispara grampos que voam pelo caminho.

| Arquivo | O que é | Tamanho |
|---|---|---|
| `grampeador.glb` | Grampeador de mesa, pesado, de metal, com a tampa um pouco aberta. Origem no ponto onde a mão segura (a base), apontando para **+X** (a boca do grampeador para a frente) | 25 cm |
| `grampo.glb` | Um grampo dobrado, o projétil | 3 cm (o jogo amplia) |

Cor: cinza-azul do Arquivo (`#8C9EAD` como referência, dentro da paleta do A1). Até 1.500 triângulos o grampeador, 200 o grampo. As mesmas regras de `arte/pedidos/README.md`.

## 5. A onomatopeia do grampeador (A6)

`tchac.png`: a palavra **TCHAC!**, no mesmo estilo das outras (letra desenhada, contorno preto grosso, ouro velho com sombra chapada e retícula), 1024 px de largura, fundo transparente.

## O que entregar (em `arte/entrada/a7/`)

- `respingo_1.png`, `respingo_2.png`, `respingo_3.png`
- `relogio.glb`
- `lacre.glb`, `icone_lacre.png`
- `grampeador.glb`, `grampo.glb`
- `tchac.png`
- `a7_previa.png` com o relógio, o lacre, o grampeador e o grampo

## Para conferir antes de abrir o pull request

O jogo agora mostra as armas na mão do protagonista: a arma continua a linha do braço (pende quando ele está parado e estica no golpe). Se der, mostre o grampeador assim na prévia.

# A4 · Armas iniciais

**Estado:** integrado (PR 4; em `dados/armas/modelos/`; o grampeador vai no A7)

## O que é

No começo o jogador **escolhe** uma de três armas. Cada uma é um objeto comum, com uma história, e muda o jeito de lutar. Hoje elas são formas provisórias montadas no código (`sistemas/armas/arma.gd`, função `formas`).

| Arma | Deus | Como luta | Forma |
|---|---|---|---|
| **Chave** | Os Ancestrais | Lenta e forte. Empurra longe. Abre portas | Chave antiga de ferro, grande, segurada como um porrete. Uns 70 cm |
| **Carimbo** | O Arquivo | Rápido e fraco. Marca o alvo como "pendente"; o golpe seguinte cobra +1 | Carimbo de repartição, cabo de madeira e base de borracha. Uns 35 cm |
| **Relógio parado** | O Destino | Longo alcance. O dano chega meio segundo depois, com um "tic" | Relógio de bolso pesado preso numa corrente, girado como mangual. Corrente de 1,2 m |

## O que entregar (em `arte/entrada/a4/`)

1. `chave.glb`, `carimbo.glb`, `relogio.glb`. A origem é o ponto onde a mão segura. A arma aponta para **+X**, como se o braço estivesse esticado para a frente.
2. No relógio, a corrente pode ser só uma forma (o jogo não precisa de física nela).
3. Até 1.500 triângulos por arma. Cor base chapada, paleta do A1. Pode ter um detalhe de cor do deus (ouro velho para o Destino, cinza-azul para o Arquivo, ferrugem para os Ancestrais).
4. Uma imagem `a4_previa.png` com as três de perfil, na mão do protagonista se possível.

## Como o jogo vai usar

A arma vai presa ao osso `mao_d` do protagonista. Ela aparece também exposta no balcão do sandbox, girando devagar, para o jogador escolher.

## Acréscimo: o grampeador

Uma quarta arma, de longe. Grampeador de mesa, pesado, de metal, segurado pela base. Uns 25 cm. Entregar também `grampeador.glb` e `grampo.glb` (o projétil: um grampo de 3 cm, que o jogo mostra ampliado).


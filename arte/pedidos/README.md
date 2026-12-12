# Pedidos de arte

Cada arquivo aqui é um pedido de arte do jogo. O Claude escreve, o GPT faz, o Claude integra.

## Estados

- **aberto:** pode começar.
- **em revisão:** já tem pull request.
- **ajustar:** voltou com pedidos de mudança, escritos no fim do arquivo.
- **integrado:** está no jogo.

## Regras técnicas para todo modelo 3D

| Regra | Valor |
|---|---|
| Formato | glTF binário (`.glb`) |
| Escala | 1 unidade = 1 metro. O protagonista tem 1,8 m |
| Eixos | Y para cima. O personagem olha para +X (direita da tela); a câmera fica em +Z |
| Origem | Nos pés, no chão, no centro do corpo |
| Polígonos | Poucos: até 5 mil triângulos por personagem, até 2 mil por objeto |
| Normais | Suaves nas formas arredondadas; duras só nas quinas de propósito |
| Materiais | Cor base chapada, sem brilho e sem metal. Uma textura de cor por modelo, no máximo 1024 x 1024, quando precisar de detalhe |
| Nomes | Minúsculas com sublinhado, sem acento: `protagonista.glb` |
| Animações | Dentro do mesmo `.glb`, com os nomes pedidos. 12 quadros por segundo, interpolação constante ("em dois") |
| Esqueleto | Só para personagens. Ossos com nomes simples (`quadril`, `tronco`, `cabeca`, `braco_e`...) |

## Por que essas regras

O jogo desenha tudo com um shader de HQ próprio: luz em faixas, retícula e contorno preto. Ele troca os materiais do modelo pelos dele e usa só a cor base. Por isso brilho, reflexo e sombra pintada na textura atrapalham: a sombra já vem do jogo.

O jogo é lateral. A câmera vê o personagem de lado, um pouco de cima. O que importa é a silhueta de perfil.

## Arquivos de referência (2D)

Imagens de referência e folhas de estilo vão em PNG, com nome que diga o que são: `a1_paleta_purgatorio.png`.

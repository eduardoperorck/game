# Pedidos de arte

Cada arquivo aqui é um pedido de arte do jogo. O Claude escreve, o GPT faz, o Claude integra.

## Estados

- **aberto:** pode começar.
- **em revisão:** já tem pull request.
- **ajustar:** voltou com pedidos de mudança, escritos no fim do arquivo.
- **integrado:** está no jogo.
- **pausado:** não fazer até o dono liberar.

Um pedido **aberto** marcado com **prioridade** vem antes dos outros abertos, mesmo com número maior.

## Regras técnicas do 3D (a partir do A9)

O jogo agora é 3D em terceira pessoa, com a câmera atrás do herói. O acabamento é o do A8: **detalhado, pintado à mão, com a luz pintada na textura** (o jogo não ilumina esses modelos; só põe o contorno de nanquim por cima). Estas regras valem no lugar da tabela antiga, que era do jogo lateral.

| Regra | Valor |
|---|---|
| Formato | `.glb`, 1 unidade = 1 metro, Y para cima |
| Frente | Personagens, armas e itens apontam para **+X** (como o A8). Peças de cenário: tanto faz, diga no PR |
| Origem | Personagem: nos pés. Arma: no punho. Item: no centro da base. Cenário: no canto de baixo, na grade de 1 m |
| Triângulos | Herói até 200 mil; inimigo até 40 mil; arma até 20 mil; item até 10 mil; peça de cenário até 20 mil |
| Textura | Uma por modelo (ou um atlas por kit), 1024 ou 2048 px, luz e sombra pintadas, sem brilho nem metal |
| Animações | No mesmo `.glb`, 30 quadros por segundo, **sem root motion**, laços que emendam |
| Efeitos 2D | PNG com fundo transparente, folha de quadros na horizontal, 512 px por quadro |
| Nomes | Minúsculas com sublinhado, sem acento |
| Gerador | Pode mandar o script do Blender em `arte/blender/`, como no A8 |

O que o dono quer ver: **clima sombrio da Ilha das Sombras, sem o verde** (negro, carvão, azul-noite, branco-osso, ouro velho; nada de roxo), estilo Arcane, e um mundo que **se mexe**.

## Regras técnicas antigas (jogo lateral, até o A7)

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

# Armas e magias: ideias para o 3D

O dono pediu armas de RPG "de verdade" e magia, puxando ideias do League of Legends, da Marvel e da DC. Este documento junta as ideias. As referências servem para **como a coisa funciona**; o desenho, o nome e a história são nossos, e cada uma precisa caber na regra do mundo: **o que é lembrado existe**.

Legenda: ✅ já está na arena · 🧪 próximo protótipo · 💭 ideia guardada.

## Armas

| | Arma | Como luta | Inspiração (função, não desenho) | Ligação com a lore |
|---|---|---|---|---|
| ✅ | Espada | equilibrada, golpe largo, combo de três | Riven, Garen | a arma de quem ainda lembra o próprio nome |
| ✅ | Adagas | rápidas, marcam o inimigo; o golpe seguinte no marcado tira mais | Talon, Akali | marcar é lembrar de alguém para depois |
| ✅ | Machado | lento, 3 de dano, pega em volta e joga longe | Darius, Olaf | |
| ✅ | Lança | longa e estreita | Pantheon, Kalista, Xin Zhao | |
| ✅ | Arco | de longe, segue a mira da câmera | Ashe, Varus | |
| ✅ | Lanterna e corrente | joga a lanterna, puxa o inimigo até você | Thresh | a lanterna guarda o que foi esquecido |
| ✅ | Escudo de arremesso | pula entre até três inimigos e volta para a mão | Capitão América (Marvel); Braum | |
| 🧪 | Martelo que volta | joga longe; segurar o botão chama de volta, acertando quem estiver no caminho | Thor (Marvel); Poppy | só volta para quem "merece": quem lembra |
| 🧪 | Foice com corrente | gira em volta; segurar estica o alcance | Kayn, Pyke, Thresh | |
| 🧪 | Manoplas | socos curtos, combo longo, o último joga para cima | Vi (Arcane), Sett, Lee Sin | encaixa no estilo Arcane |
| 🧪 | Pistola e lâmina | combo de perto que termina num tiro | Gangplank, Graves, Lucian | |
| 💭 | Bumerangue de lâmina | vai e volta, dá para pegar no ar e jogar de novo | Sivir; Batarangue (DC) | |
| 💭 | Chicote | puxa e arremessa inimigos leves | Mulher-Gato (DC); Evelynn | |
| 💭 | Arpão | cravado no chão, vira ponto para se puxar (deslocamento) | Pyke; Homem-Aranha (Marvel) | |

## Magias (uma por vez, tecla F)

| | Magia | O que faz | Inspiração | Ligação com a lore |
|---|---|---|---|---|
| ✅ | Rebobinar | volta para onde estava 2,5 s atrás, com a vida de então | Ekko (LoL) | lembrar do próprio passado e voltar a ele |
| ✅ | Mão da lembrança | uma mão enorme cai no alvo e joga todos para cima | constructos do Lanterna Verde (DC) | **a lembrança vira forma**: o coração da lore |
| ✅ | Sombra | uma sombra corre à frente, repete os golpes; F de novo troca de lugar | Zed (LoL) | a sombra é a parte de você que o mundo esqueceu |
| ✅ | Névoa negra | uma onda de névoa que deixa os inimigos lentos e esquecidos (perdem a trava em você) | a Névoa Negra da Ilha das Sombras | esquecer como arma |
| 🧪 | Roubar o golpe | toma a última magia ou o golpe especial de um inimigo e usa uma vez | Sylas (LoL); Vampira (Marvel) | lembrar o que é do outro |
| ✅ | Portal | dois portais; o que entra num sai no outro (herói, inimigo, projétil) | Doutor Estranho (Marvel) | |
| ✅ | Correntes do registro | prende os inimigos em volta no lugar por 2 s | Morgana, Thresh | |
| 💭 | Possessão | entra num inimigo caído e luta com o corpo dele por uns segundos | Viego (LoL); Deadman (DC) | o morto que ainda é lembrado |
| 💭 | Parar o tempo | tudo congela por 1,5 s, menos o herói | Zhonya, Bardo; o Flash (DC) | |
| 💭 | Eco | o último combo se repete sozinho um segundo depois | Ekko, o Eco | |

## Como isso entra no jogo

- Arma é um `Arma` em `dados/armas_rpg/` (números: dano, alcance, abertura, avanço, tiro, ricochete, volta, puxa).
- Magia é um `Magia` em `dados/magias/`; o efeito fica no `Heroi` (`usar_magia`), escolhido pelo id.
- A arte das armas está no pedido A8. As magias ganham um pedido de efeitos 2D (estilo Arcane, desenhados à mão) quando as melhores forem escolhidas.

## Perguntas para o dono

1. Arma e magia ao mesmo tempo (uma de cada), ou duas armas para trocar?
2. A magia deve gastar algo (memória, "lembranças" juntadas no mapa) em vez de só recarregar com o tempo? Isso amarraria a magia à lore.
3. Das 🧪, quais testar primeiro?

## Respostas do dono (2026-12-13)

1. Arma e magia podem ser as duas, e dá para trocar. O jeito de trocar fica para depois.
2. A magia vai gastar algo, mas ainda não está decidido o quê. Por enquanto segue com recarga por tempo.
3. Ainda sem escolha.

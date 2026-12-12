# Diário de desenvolvimento

Uma linha por sessão: a data, o que foi feito e o próximo passo. Se der, um vídeo curto por semana.

| Data | O que fiz | Próximo passo |
|---|---|---|
| 2026-12-11 | Repositório criado, com estrutura, `.gitignore` e Git LFS. Abertura escrita em Ink (`narrativa/abertura.ink`). | Criar o projeto Unreal seguindo `docs/guia-primeiro-prototipo.md`. |
| 2026-12-11 | Especificação da fatia sala por sala (`docs/fatia-vertical.md`), convenções do Unreal, dados da memória em CSV e teste automático do roteiro. | Primeiro push do projeto Unreal; depois, o dash e o material de HQ. |
| 2026-12-12 | O Unreal não rodou no PC (erro de memória nos shaders). Troca para o Godot 4.8. Protótipo jogável: pulo com coiote e buffer, dash, câmera lateral, shader de lápis, tinta e cor, registro da memória e a escada que só existe quando a menina lembra. 16 testes automáticos. | Abrir no Godot, jogar e fazer os exercícios do guia. |
| 2026-12-12 | Combate: golpe com pausa no impacto, 5 de vida, empurrão e pisca ao levar dano, volta ao checkpoint sem vida. O Corretor patrulha, persegue, ergue o carimbo (aviso de 0,6 s), bate e fica 1 s parado; três golpes e vira papel picado. Boneco de treino na sala. 24 testes. | Jogar o combate e ajustar os números no Inspetor. |
| 2026-12-12 | Primeiro PR do GPT (A1, guia de estilo) revisado e juntado. Paleta escura do Purgatório aplicada no protótipo. Jogo exportado para o navegador e publicado como artefato. | Jogar pelo navegador; depois, a etapa 2 (encontros). |
| 2026-12-12 | O E não fazia nada perto da fila (só a menina falava). Agora cada pessoa da fila diz uma frase, e uma delas aponta para a menina. Testes com a tecla E de verdade. 26 testes. | Etapa 2: encontros. |
| 2026-12-12 | Etapa 2: o arquivista lança formulários em arco (o dash atravessa, o golpe rasga). Lutas com portas que fecham e câmera presa, que recomeçam se o protagonista cair. Falas dos Corretores lidas do `abertura.ink`. Corredor da sala 3 com os três encontros em ordem; a saída do protótipo leva até ele. Base `Sala` comum às salas. 33 testes. | Etapa 3: diálogo com o Ink dentro do Godot. |
| 2026-12-12 | Protagonista do GPT (A2) no jogo, com as 10 animações. Sandbox no guichê do Purgatório, agora a cena inicial: trilho 3D com curvas e três faixas, salto na parede, plataformas finas, deslizar, pogo. Combo por ritmo (golpe 1, golpe 2, final rápido ou pausado), golpe para cima e para baixo, dash cancela, final pausado vira quadro de HQ. Três armas (chave, carimbo, relógio), seis relíquias com sinergias, hábitos que sobem com o uso. Pedidos A3 a A6 para o GPT. 43 testes. | Jogar o sandbox e ajustar os números; depois a tinta e a escolha da arma. |

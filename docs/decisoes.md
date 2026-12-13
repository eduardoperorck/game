# Registro de decisões

Formato: data, decisão e por quê. Uma decisão nova não apaga a antiga: escreva outra embaixo, dizendo o que mudou.

## 2026-12-11 · Motor: Unreal Engine 5

Vontade de aprender o motor, precedentes de jogos parecidos (Bloodstained, em 2.5D; Hi-Fi Rush, com visual de desenho animado) e peso na carreira. Plano B: Godot 4, se o PC ou o motor travarem o projeto.

## 2026-12-11 · Blueprints primeiro

C++ só quando um sistema pedir. Os primeiros candidatos são o registro da memória, como Subsystem, e o plugin do Ink.

## 2026-12-11 · Template: Third Person, variante Side Scroller

Já vem com câmera lateral e movimento travado num plano. A variante Platformer serve de estudo para o dash e o pulo na parede.

## 2026-12-11 · Lumen, Nanite e Virtual Shadow Maps desligados

O visual de HQ não precisa de luz realista, e o PC fica mais leve.

## 2026-12-11 · Uma versão do Unreal até a fatia vertical

Escolher a versão estável mais recente agora e não atualizar no meio do caminho.

## 2026-12-11 · Narrativa em Ink

As falas ficam em `narrativa/`, em Ink, e são testadas no Inky. A integração com o Unreal será pelo plugin Inkpot, que é distribuído como código C++. Por isso, provavelmente vai exigir transformar o projeto em C++, o que se faz criando uma classe C++ vazia. Isso fica para depois da Fase 3.

## 2026-12-11 · Versionamento

Git e GitHub, com Git LFS para os binários. O projeto Unreal fica na subpasta `Ninguem/`.

## 2026-12-11 · Codinome: Ninguém

O título definitivo fica para depois que o mundo estiver definido.

## 2026-12-11 · Meta: a fatia vertical

Os primeiros 30 minutos da bíblia, jogáveis do começo ao fim. Ideia que não cabe nela vai para `ideias/depois-da-fatia.md`.

## 2026-12-12 · Motor: Godot 4.8 (o plano B entrou)

O Unreal não rodou no PC: deu erro de memória ao compilar os shaders. Era exatamente o caso previsto para o plano B. O Godot é leve, abre em segundos e roda até sem tela, o que permite testar o jogo automaticamente a cada push. Esta decisão substitui as de 2026-12-11 sobre Unreal, Blueprints, template, Lumen e versão do Unreal.

## 2026-12-12 · GDScript

Todo o código em GDScript, a linguagem própria do Godot: simples, sem compilar, e com a melhor documentação. C# exigiria a versão .NET do Godot e o SDK do .NET, sem ganho para um projeto deste tamanho.

## 2026-12-12 · Renderizador Compatibility

O mais leve dos três (usa OpenGL 3.3). Pela mesma razão do erro no Unreal, e porque o visual de HQ não precisa de luz realista: a luz é desenhada no próprio shader. Se um dia faltar algo, dá para trocar para Forward+ em Configurações do Projeto.

## 2026-12-12 · Uma versão do Godot até a fatia vertical

Godot 4.8 estável. Atualizar só entre fases, e só depois de rodar os testes na versão nova.

## 2026-12-12 · O projeto Godot fica na raiz do repositório

Assim o jogo lê `dados/` e `narrativa/` direto, como `res://dados/memorias.csv`. As pastas que não são do jogo (`docs`, `ferramentas`, `ideias`, `arte`) têm um `.gdignore`. Substitui a subpasta `Ninguem/` de 2026-12-11.

## 2026-12-12 · Registro da memória como autoload

`sistemas/memoria/memoria.gd`, carregado sozinho com o nome `Memoria`. Lê `dados/memorias.csv` (sem a conversão do Godot para tradução: o `.import` do CSV usa `importer="keep"`). Qualquer coisa que dependa de memória escuta o sinal `memoria_mudou`.

## 2026-12-12 · Ink: integração adiada, contrato pronto

O roteiro continua em Ink e testado no Inky. As tags já são executadas pelo autoload `Roteiro`, e um teste do Godot confere que todas as tags de `narrativa/abertura.ink` seguem o contrato. Falta escolher como o Godot vai rodar o Ink: o inkgd (GDScript puro, mas sem versão oficial para o Godot 4) ou o godot-ink (oficial e mais rápido, mas exige C#). A decisão fica para a Fase 5, e a primeira opção a testar é o inkgd. Substitui a decisão do Inkpot.

## 2026-12-12 · Física Jolt

O motor de física 3D que vem embutido no Godot desde a versão 4.4, mais estável que o antigo. Se aparecer algum problema, dá para voltar ao GodotPhysics3D em Configurações do Projeto, em Física.

## 2026-12-12 · Direção de arte: a do GPT (pedido A1)

Penumbra, vazio e silêncio, em vez do papel claro do primeiro protótipo. O Purgatório é cinza-carvão, com uma luz fria e poucos vultos. O Esquecido por descuido é ainda mais escuro, em roxo, com restos de cor nos objetos perdidos. As cores exatas estão em `arte/entrada/a1/a1_paleta.md`. O dono aprovou: "o GPT fez certo".

## 2026-12-12 · Jogar pelo navegador

O jogo é exportado para a web (sem threads, para rodar sem cabeçalhos especiais) e publicado num artefato do Claude. Assim o dono joga a mesma versão que o Claude testa, sem `git pull`. O servidor do artefato não serve `.pck`; por isso `ferramentas/web/exportar.py` põe o pacote dentro de um `.js`.

## 2026-12-12 · Exportar sem converter as cenas para binário

O Godot 4.8, ao converter as cenas de texto para binário na exportação, perdia listas de texto (`PackedStringArray`) definidas na cena, como as falas da menina. No editor funcionava, no navegador não. Por isso `editor/export/convert_text_resources_to_binary=false` no `project.godot`. O pacote fica um pouco maior, sem outra diferença.

## 2026-12-12 · Trilho 3D em vez do plano fixo

O dono achou o jogo "muito 2D". O caminho agora é um `Trilho` (um `Path3D`, em `sistemas/movimento/trilho.gd`). O protagonista anda **ao longo** dele: `velocity.x` é a velocidade no caminho, e o corpo é posto de volta na curva a cada quadro. Há três faixas (fundo, meio, frente, a 1,6 m uma da outra); W e S trocam de faixa só dentro de zonas marcadas (grupo `troca_de_faixa`). A câmera fica ao lado da curva e olha para o protagonista. Salas sem trilho continuam no plano X, como antes.

## 2026-12-12 · O sandbox é a cena inicial

`salas/sandbox.tscn` abre primeiro. Ele é montado por código (`salas/sandbox.gd`) com caixas provisórias, até chegar o kit do A3. Uma porta no balcão leva à abertura (`salas/prototipo.tscn`). F1 abre um painel de teste: troca de arma, +50 acertos no último golpe, vida cheia.

## 2026-12-12 · Combate: combo, armas e relíquias como dados

O combo é por ritmo: o terceiro golpe é o final rápido, ou o final pausado se o jogador espera 0,22 s ou mais. O final pausado congela o jogo num quadro de HQ (`QuadroHQ`). Armas (`Arma`) e relíquias (`Reliquia`) são recursos em `dados/armas/` e `dados/reliquias/`: dá para criar uma nova no editor sem mexer no código. Cada golpe tem nome, e o autoload `Habitos` conta os acertos por nome: 50 viram costume, 200 viram hábito, e cada nível dá +1 de dano.

## 2026-12-12 · Modelos .glb fora do LFS

Os `.glb` do jogo vão no Git comum, marcados como binários. São pequenos (o protagonista tem 300 KB), e o ambiente do Claude na nuvem não alcança o servidor do LFS, o que travava o push. Imagens, áudio e `.blend` continuam no LFS.

## 2026-12-12 · Faixas em qualquer lugar

O dono achou que trocar de faixa só em zonas marcadas seria difícil de levar para as fases. Agora W e S trocam de faixa em qualquer chão com trilho, desde que a faixa nova esteja livre (um teste de colisão, não uma zona). Para não brigar com W + J (golpe para cima) nem com S + Shift (deslizar) e S + espaço (descer da plataforma), a troca espera 0,1 s: se o golpe, o dash ou o pulo vier junto, ela é cancelada. Os inimigos ficam na faixa do meio por enquanto; trocar de faixa também é um jeito de sair do caminho deles.

## 2026-12-12 · Arma de longe: o grampeador

O dono sentiu falta de luta à distância. A arma tem `projetil = true`: o golpe solta um grampo que segue o trilho até o alcance. O acerto conta como o golpe que o soltou, então combo, hábito e relíquias valem igual. É a quarta arma do arsenal; se ela entra entre as armas iniciais da escolha, fica para quando a escolha for feita.

## 2026-12-12 · Como a arte 3D entra no jogo

`ModeloHQ` (`sistemas/visual/modelo_hq.gd`) troca os materiais de um `.glb` pelo shader de HQ, usando a cor base de cada material do modelo, com o contorno calculado pelas normais. Peças repetidas (piso, portas de enrolar, balcão, grampos) viram uma malha só e são desenhadas com `MultiMesh`: o navegador aguenta melhor. O piso fica sem contorno, porque o contorno de cada placa escurecia o chão inteiro. As armas vão no osso `mao_d` giradas 90°: o modelo aponta para +X e o osso segue os dedos em +Y, então a arma continua a linha do braço.

## 2026-12-12 · Ícones e efeitos 2D fora do LFS

`visual/icones/` também fica no Git comum, como `visual/efeitos/`: são pequenos e o ambiente do Claude não alcança o servidor do LFS.


## 2026-12-13 · O jogo vira 3D em terceira pessoa

O dono achou o trilho com faixas ruim de jogar, e os itens "antigos". Escolheu o 3D com a câmera atrás do herói (WoW, Zelda, Fortnite). A cena inicial agora é `salas/arena.tscn`; o sandbox de trilho e as salas antigas continuam no projeto, sem mudança, até o 3D ser aprovado.

- `Heroi` (`personagens/heroi/`): WASD relativo à câmera, o corpo vira para onde anda. Pulo com coiote, buffer e corte; dash (atravessa inimigos e golpes); C desliza no chão e, no ar, desce batendo em volta. Combo por ritmo igual ao do 2D (golpe 1, golpe 2, final rápido ou pausado com quadro de HQ). Q lança o inimigo e o herói sobe junto; golpeando no ar o corpo quase para, para emendar golpes no alto.
- Mira: sem trava, o golpe vira sozinho para o inimigo mais perto à frente. Tab trava num alvo (Zelda): a câmera e o herói seguem ele.
- `CameraOrbita`: braço de mola que encurta na parede; mouse preso com um clique (Esc solta), analógico direito no controle.
- Armas de RPG em `dados/armas_rpg/` (espada, adagas, machado, lança, arco, lanterna com corrente), com dois números novos: `abertura` (a largura do golpe, em graus) e `avanco` (o passo de cada golpe). Visual provisório até o A8.
- `Combatente`: inimigo simples que persegue, para, avisa (o "!" e a área vermelha no chão) e bate; um dash para o lado escapa.
- Teclas novas: `travar` (Tab), `lancar` (Q), `abaixar` (C). O caderno de golpes foi para o I.

## 2026-12-13 · Direção de arte do 3D

O dono quer as armas inspiradas no League of Legends (a lanterna do Thresh, as lanças do Pantheon e da Kalista) e o acabamento do Arcane: textura pintada à mão, luz pintada, efeitos 2D por cima do 3D. O clima é o da Ilha das Sombras, mas sem o verde. O cenário precisa se mexer (névoa, correntes, lanternas). As referências servem para função e clima; o desenho é nosso. Pedido A8 em rascunho, esperando o dono liberar. Primeiro vem o personagem (movimento, ações, relação com o cenário); a dinâmica do cenário vem depois.

## 2026-12-13 · Rodada 2 do 3D

- **Lançador:** o herói pulava na hora do golpe e caía antes do inimigo chegar ao alto, então o combo no ar não emendava. Agora o herói só sobe se o golpe acerta, e sobe **na mesma velocidade do inimigo**; no topo os dois ficam pairando (0,8 s) e cada golpe no ar renova o tempo. O final do combo no ar crava o inimigo no chão.
- **Rasteira:** deslizar atravessa os inimigos e joga quem estiver na frente para longe e para o alto (1 de dano).
- **Pulo duplo:** um pulo extra no ar, com cambalhota. Combina com o lançador e com a escalada.
- **Vez de atacar:** no máximo dois inimigos avisam e batem ao mesmo tempo; os outros rodeiam o herói a 4 m, esperando.
- **Magia (F):** uma por vez, pega nos altares. Rebobinar (Ekko), Mão da lembrança (constructos do Lanterna Verde) e Sombra (Zed). Recurso `Magia` em `dados/magias/`.
- **Escudo de arremesso** (Capitão América, Braum): pula entre até três inimigos e volta para a mão.
- Ideias de armas e magias, com o que já está no jogo e o que vem depois: `docs/armas-e-magias.md`.

## 2026-12-13 · A8 integrado

- O herói usa um shader próprio (`visual/heroi_memoria.gdshader`): sem luz da cena (a luz já está pintada), mistura vazio/vestígio/lembrança pelo valor `memoria`, e soma um pouco de volume e uma borda lilás para não sumir no chão escuro.
- As armas usam `ModeloHQ.pintado`: a textura sem luz da cena, com o contorno de nanquim por cima.
- O golpe escolhe a animação pela família da arma (`golpe_N_<familia>`), e cai para `golpe_N` quando não existe.
- O risco do golpe é a folha do GPT (4 quadros) num sprite virado para a câmera; armas sem folha usam o risco antigo.
- O escudo ainda usa um disco provisório: o pedido dele entrou depois da entrega.

## 2026-12-13 · Itens e projéteis (fase 3D-3)

- **Itens:** o herói leva três (`Bolsa`, filha do `Heroi`). Os números (vida, velocidade, dashes, recarga da magia) ficam no recurso `Item`, em `dados/itens/`. Os efeitos especiais ficam na `Bolsa`, pelo id. Os itens mágicos se usam nas teclas 1, 2 e 3. Com os três espaços cheios, o item novo troca o mais antigo.
- Os inimigos miram primeiro num `isca` perto (o reflexo do Espelho) e ignoram o herói `escondido` (a estátua da Ampulheta).
- **Projéteis:** cada arma de longe tem um estilo (`Arma.estilo_do_tiro()`: flecha, lanterna, escudo). A cara fica no `Projetil` e em `Efeitos3D` (estrela, anel, faíscas, papéis, raio) e `Rastro3D` (a fita que segue o tiro). É tudo provisório, feito no código, até os desenhos do A10.
- A lanterna agora volta para a mão pela corrente, como o escudo.

## 2026-12-13 · Troca de arma

- O herói tem duas armas: a da mão e a das costas (`Heroi.armas`). X (ou direcional para baixo no controle) troca.
- No pedestal, com as costas livres, a arma de agora vai para as costas; com as duas cheias, a nova troca a da mão. `equipar_arma` continua trocando só a da mão.
- Trocar no meio do combo não zera o combo: ele continua com a arma nova. O primeiro acerto até 1 s depois da troca é o **golpe de troca** (+1 de dano, anel dourado, "Troca!" na tela). Isso premia misturar armas, como espada e machado no mesmo combo.

## 2026-12-13 · Três magias novas

- **Névoa negra:** onda de 7 m em volta do herói. Os inimigos ficam lentos (andam e erguem o golpe a 35%) por 4 s e esquecem o herói por 2,4 s (o golpe que estava subindo se desfaz).
- **Correntes do registro:** prendem por 2 s todos num raio de 3,5 m do alvo (o travado, ou o melhor à frente da câmera). Presos, não andam nem batem. Se não houver ninguém, a magia não sai e não gasta a recarga.
- **Portal:** o primeiro F abre um portal 2,2 m à frente; o segundo, onde o herói estiver, abre o par e só então gasta a recarga. Por 8 s, quem entra num sai andando para a frente do outro: herói, inimigos e tiros (os tiros entraram no grupo `projetil`).
- Os estados dos inimigos ficam no `Combatente` (`desacelerar`, `esquecer`, `prender`), para outras armas e itens usarem depois.
- "Roubar o golpe" ficou para quando os inimigos tiverem mais de um golpe.

## 2026-12-13 · Fluidez e cancelamentos

- O movimento ficou menos "robô": aceleração e freio mais suaves, o corpo inclina na curva e na arrancada (`_inclinar`), e as animações se misturam em 0,06 s em vez de trocar duro.
- O dash vira sombra: o shader do herói ganhou `sombra` (corpo escuro, borda roxa), o corpo estica, a arma some, e uma fita de fumaça segue o peito. Fumaça na entrada e na saída.
- O pulo duplo é um mortal que gira pelo quadril, com uma lufada de sombra embaixo.
- **Cancelamentos (estilo Riven):** J ou Q cortam o deslize e a segunda metade do dash; o golpe que sai assim é uma **investida** (voa até 7 m até o alvo em 0,12 s, depois golpeia). O Q corta um golpe que já valeu.
- A proposta do sistema de armas, habilidades, magias e atributos está em `docs/sistema-de-combate.md`, com as decisões abertas.
- O pedido A13 pede as animações de parkour, das transições e da sombra.

## 2026-12-13 · Sombra de verdade, corpo vivo, armas à vista

- **Dash:** o corpo derrete em sombra (shader `desfeito`: some dos pés para cima com borda negra; volta da cabeça para os pés). O contorno preto sai durante a sombra, senão fica a silhueta. No lugar do corpo, uma nuvem escura com dois olhos claros anda junto e larga fumaça pelo caminho. Saíram os fantasmas de grafite e a fita.
- **Fumaça toon (`FumacaToon`):** nuvens de dois tons (atlas de 4 formas gerado por script) que somem corroendo de fora para dentro. Cada nuvem tem um passe de borda empurrado para trás: as que se encostam viram uma massa só com uma borda só por fora. Serve para o dash, o pulo duplo, a Névoa e o `Efeitos3D.fumaca`.
- **Névoa:** onda de nuvens até a borda e um tapete baixo e escuro que gira devagar; o meio fica ralo para o herói não sumir. Quem esquece o herói ganha uma coroa de névoa.
- **Corpo vivo (`CorpoVivo`, um SkeletonModifier3D):** por cima das animações, o tronco torce contra as pernas (o passo vem dos pés da própria animação), os braços balançam, o corpo inclina na corrida, a cabeça segura o olhar, o cachecol vai atrás com mola, o corpo respira parado, o pouso dá um tranco. Some nos golpes, dash e deslize.
- **Armas à vista:** a arma reserva fica presa nas costas, na diagonal (o eixo mais comprido do modelo na diagonal, o mais fino para fora). Na troca as duas dão um "pop" e o braço faz o gesto de sacar.
- **HUD:** dois cartões embaixo à esquerda com o desenho da arma (o modelo 3D num visor pequeno): o da mão grande e dourado, o das costas menor com a tecla X.
- **Decisões do dono:** habilidades por arma no jeito do Valorant, teclas de Valorant/Fortnite, loadout entre arma, magia e item, itens viram atributos e talentos, pontos de nível e de memórias. Plano em `docs/sistema-de-combate.md` (fase 3D-5).
- **Cores:** o dono pediu sem roxo. A sombra, a fumaça e a Névoa ficam negras e cinza-carvão (borda cinza escura, para ler no chão escuro).

## 2026-12-13 · Teclas do Valorant e o kit da espada

- **Teclas:** C lançador · Q habilidade · E assinatura · X suprema · F magia (perto de altar, F pega: a magia não sai) · 1 e 2 escolhem a arma, a rodinha troca · 3, 4 e 5 itens · V ou Ctrl desliza. No navegador o Ctrl sai do deslize, porque Ctrl + W fecha a aba.
- **Kit (`Habilidades`, um nó filho do herói):** cada arma tem C, Q, E e X numa tabela (`Habilidades.KITS`). Por enquanto só a espada tem o kit inteiro; as outras têm o lançador no C.
- **Espada:**
  - C **Lançador** (o de antes).
  - Q **Corte em linha** (recarga 6 s): avança 5 m em 0,15 s, sem poder ser atingido, atravessando; 2 de dano em quem estiver até 1,3 m do caminho. Vai no alvo travado, ou no melhor à frente.
  - E **Aparar** (recarga 8 s, ou 2 s se aparar certo): 0,5 s parado; o golpe que chegar não tira vida, e o herói devolve 3 de dano e prende quem bateu por 1,2 s.
  - X **Mil cortes** (gasta a Lembrança cheia): vira sombra, prende até 5 inimigos em 9 m e aparece de um lado diferente a cada corte, 8 cortes de 2. Sem ninguém perto, não sai e não gasta.
- **Lembrança:** 0 a 100. Cada acerto dá 5, aparar dá 15; os cortes da suprema não dão. Barra branca embaixo da vida, dourada quando cheia. No ringue tem um altar que enche (para testar).
- **HUD:** barra de habilidades no pé da tela (C, Q, E, X e a magia F), com a recarga escurecendo e os segundos; a X enche com a Lembrança. As letras são provisórias até o GPT desenhar os ícones.

## 2026-12-13 · Kits das outras armas

- **O que:** as seis armas que faltavam ganharam Q, E e X (tabela em `docs/sistema-de-combate.md`). As habilidades são montadas com poucas peças comuns: mover o corpo (com ou sem gravidade, até pousar), janela de defesa, tiro que persegue, rachadura no chão, peça caindo do alto, e uma sequência de momentos.
- **Por que assim:** cada kit novo vira poucas linhas, e o que já funciona na espada (atravessar, aparar) serve às outras.
- **Escolhas:** a marca dobra **um** golpe e some; a fúria não deixa o herói ser empurrado, mas ele ainda perde vida; a corrente da lanterna só prende depois de puxar (preso não se mexe).
- **Sem alvo:** as habilidades que precisam de alvo (puxão, flecha marcada, marca, corrente) não saem e não gastam a recarga. Na falta de alguém na frente, pegam o mais perto em volta.
- **Ícones:** pedido A15, depois do A14.

## 2026-12-13 · Rodada "LoL": C por arma, atordoar e HUD limpo

- **Pedido do dono:** o C era igual em todas; aparar devia atordoar (W da Fiora); a X do arco e a da lança estavam parecidas; a X das adagas não era de assassino; itens demais no HUD.
- **O que mudou:** cada arma ganhou um C próprio, inspirado em campeões do LoL (a espada segue com o lançador do combo). O aparar estoca no fim e atordoa se aparou. A X do arco virou Olho de águia (alcance dobrado e +1). A X das adagas virou invisibilidade (os inimigos perdem o herói; o primeiro golpe bate triplo).
- **Atordoado** usa o "preso" que já existia, agora com estrelas em cima da cabeça para dar para ler.
- **Recarga por arma:** cada arma guarda a sua. Trocar de arma não divide nem zera.
- **HUD limpo:** saíram os itens (espaços e altares), os textos do canto e a linha de controles (F1 mostra). A caixa da magia só aparece se tiver magia. O sistema de itens continua no código, desligado na arena (`COM_ITENS`).
- **Ícones:** o A15 passa a 24 (entram os C).

# Guia: o primeiro protótipo no Godot

**Meta da Fase 0:** um boneco que anda, pula e dá dash numa sala lateral, com visual de HQ e uma coisa que aparece quando alguém lembra dela.

**Pronto quando:** o boneco pula numa sala 2.5D no Godot, a escada aparece quando a menina lembra dela, e está tudo no GitHub.

A primeira versão disso já está no repositório. Este guia mostra como abrir, como funciona por dentro e o que mexer primeiro para aprender o Godot.

---

## Parte 1 · Abrir e jogar (15 minutos)

1. Baixe o **Godot 4.8** em godotengine.org. Escolha a versão normal, não a .NET.
2. Descompacte e abra o executável. Não precisa instalar.
3. No Gerenciador de Projetos, clique em **Importar** e escolha o `project.godot` da pasta do repositório.
4. Clique em **Importar e editar**. Na primeira vez, o Godot leva alguns segundos importando os arquivos.
5. Aperte **F5** para jogar.

### Controles

| Ação | Teclado | Controle |
|---|---|---|
| Andar | A / D ou setas | Analógico ou direcional |
| Pular (segurar = mais alto) | Espaço | A |
| Dash | Shift ou K | RB ou RT |
| Conversar | E | Y |
| Recomeçar | R | Back |

### O que testar

1. Pule por cima das malas e do piano.
2. Suba nas duas plataformas.
3. Atravesse o vão com pulo e dash: só pulando, não dá. Se cair, você volta ao último checkpoint.
4. Do outro lado, a escada aparece só como rascunho a lápis. Tente subir: ela não segura ninguém.
5. Converse com a menina de vermelho, no fim da fila (E três vezes). Na última fala ela lembra da escada, a escada ganha cor e fica sólida, e o seu traço passa de lápis para tinta.
6. Suba a escada até a saída.
7. Se você se afastar da menina antes da última fala, ela esquece a conversa.

---

## Parte 2 · Conhecer o editor (1 hora)

O Godot organiza tudo em **cenas**, e cada cena é uma árvore de **nós**. Um nó faz uma coisa só: um corpo com física, uma malha, uma câmera, um texto. Um **script** dá comportamento a um nó.

Abra `salas/prototipo.tscn` (clique duas vezes no painel **Sistema de Arquivos**, embaixo à esquerda).

| Painel | Onde fica | Para quê |
|---|---|---|
| Cena | em cima, à esquerda | a árvore de nós da cena aberta |
| Sistema de Arquivos | embaixo, à esquerda | os arquivos do projeto |
| Inspetor | à direita | as propriedades do nó selecionado |
| Viewport | no centro | a cena em 3D; arraste com o botão do meio para girar |
| Saída | embaixo | mensagens e erros quando o jogo roda |

### A árvore da sala

- `Ambiente`: a cor do papel ao fundo.
- `Camera`: a câmera lateral (`sistemas/camera/camera_lateral.gd`). Segue o protagonista e olha um pouco à frente.
- `Protagonista`: uma instância de `personagens/protagonista/protagonista.tscn`. Clique no ícone de claquete ao lado do nome para abrir a cena dele.
- `Checkpoints`: os pontos de volta quando se cai no vão.
- `Cenario`: chão, paredes, móveis e plataformas, todos `CSGBox3D`.
- `Fila`: as pessoas atrás do plano do jogo, só decoração.
- `Menina`: o corpo, a área de conversa (`Conversa`) e os textos.
- `EscadaRelogio`: os degraus e o relógio. O script `lembravel.gd` liga e desliga tudo conforme a memória `escada_relogio`.
- `Chegada`: a área no alto que mostra o fim do protótipo.
- `HUD`: os textos fixos na tela.

### Os autoloads

Dois scripts carregam sozinhos antes de qualquer cena e ficam disponíveis em todo lugar. Veja em **Projeto → Configurações do Projeto → Globais**:

- `Memoria` (`sistemas/memoria/memoria.gd`): o registro da memória. Lê `dados/memorias.csv`.
- `Roteiro` (`sistemas/roteiro/roteiro.gd`): executa as tags do roteiro em Ink.

### Os controles

Em **Projeto → Configurações do Projeto → Mapa de Entrada** estão as ações (`pular`, `dash`...). O código nunca pergunta pela tecla Espaço, só pela ação `pular`. Trocar a tecla é trocar ali.

---

## Parte 3 · Como funciona por dentro

### O protagonista (`personagens/protagonista/protagonista.gd`)

Um `CharacterBody3D` com o eixo Z travado: anda em X e Y como num jogo 2D. A cada quadro de física, `_physics_process` faz, em ordem:

1. Confere se está no chão. No chão, recarrega o tempo de coiote e o dash no ar.
2. Anda: acelera até a velocidade máxima e freia rápido no chão.
3. Cai: aplica a gravidade, mais forte na queda. Soltar o pulo cedo corta a subida.
4. Pula, se o botão foi apertado há pouco (buffer) e se ainda está no chão ou acabou de sair dele (coiote).
5. Dá dash, se a recarga acabou. Durante o dash, a gravidade para e ele fica invulnerável.

A gravidade e a força do pulo não são números soltos: saem de `altura_pulo` e `tempo_ate_o_topo`. Mude a altura no Inspetor e o pulo continua com a mesma sensação.

### A regra do mundo (`sistemas/memoria/`)

- `memoria.gd` guarda a força de cada memória. Uma memória existe quando a força chega ao limite do CSV.
- `lembrar()` e `apagar()` mudam a força e avisam pelo sinal `memoria_mudou`.
- `lembravel.gd`, num nó com peças filhas, escuta esse sinal. Esquecida, a coisa vira rascunho sem colisão. Lembrada, ganha cor e colisão.

### O visual de HQ (`visual/`)

- `hq.gdshader`: luz em três faixas, retícula de pontos na meia-luz e o parâmetro `lembrado` (0 lápis, 0,5 tinta, 1 cor). A luz é uma direção fixa no próprio shader, não depende das lâmpadas da cena.
- `contorno.gdshader`: o traço preto em volta, desenhado como uma casca um pouco maior. Fica no **Next Pass** de cada material.
- `materiais/`: os materiais prontos. Clique num deles para mudar as cores no Inspetor, em **Shader Parameters**.

### A conversa (`personagens/npc/interacao.gd`)

Uma `Area3D` que percebe quando o protagonista chega perto. Cada E mostra a próxima fala. Na última, executa as tags do roteiro, como `memoria: lembrar escada_relogio`. Quando o Ink estiver ligado ao Godot, as falas vão sair do roteiro, e as tags já vão funcionar do mesmo jeito.

---

## Parte 4 · Exercícios para aprender (primeira semana)

Faça um por dia. Depois de cada um, jogue (F5), rode os testes (abra `testes/testes.tscn` e aperte F6) e faça um commit.

1. **Mexa no pulo.** Selecione o `Protagonista` dentro da cena dele e mude `altura_pulo`, `gravidade_na_queda` e `corte_do_pulo` no Inspetor. Ache o pulo que você acha gostoso e anote os números no `DIARIO.md`.
2. **Construa um pedaço de fase.** Na sala, selecione `Plataforma2`, aperte Ctrl+D para duplicar e arraste a cópia com as setas coloridas. Mude o tamanho em **Size**. Deixe **Use Collision** ligado.
3. **Mude as cores.** Abra `visual/materiais/menina.tres` e troque a `cor`. Teste `lembrado` em 0, 0,5 e 1 para ver lápis, tinta e cor.
4. **Crie uma memória nova.** Acrescente uma linha em `dados/memorias.csv` (por exemplo, `ponte_de_ontem`). Na sala, crie um `Node3D`, ponha o script `lembravel.gd`, escolha o id e coloque um `CSGBox3D` com colisão como filho. Faça um segundo NPC (duplique a `Menina`) que lembra da ponte.
5. **Leia um script inteiro.** Abra `protagonista.gd` e leia com calma. Passe o mouse sobre qualquer palavra e aperte Ctrl+clique para ver a documentação.
6. **Quebre um teste de propósito.** Mude `velocidade_dash` para 5 e rode os testes. Veja o teste do dash falhar, entenda a mensagem e volte o número.
7. **Grave um vídeo curto** do protótipo para o diário.

## Próximas fases

- **Fase 1, fundamentos:** o tutorial oficial do Godot "Seu primeiro jogo 3D" (está na documentação, em Primeiros passos) e o tutorial da rosquinha do Blender. Depois, um boneco simples no Blender, com rig, andar e pular, levado para o Godot no lugar da cápsula.
- **Fase 2, movimento e combate:** o ataque do protagonista e o primeiro Corretor, com a máquina de estados descrita em `docs/fatia-vertical.md`. O movimento já tem coiote, buffer e dash; falta escalar.

O protótipo já adiantou partes das fases 3 e 4 (o registro da memória, a escada e o shader de lápis, tinta e cor), em versão de blocos cinza.

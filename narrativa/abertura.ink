// abertura.ink — os primeiros 30 minutos (cenas 1 a 7)
// Fonte: Bíblia do mundo, seção "Os primeiros 30 minutos".
// Teste no Inky (editor oficial do Ink). No jogo, as tags são executadas por sistemas/roteiro/roteiro.gd.
//
// Tags que o jogo lê (formato "# chave: valor", no fim da linha):
//   cena      → qual cena começou
//   fala      → quem fala (o jogo mostra o balão e o retrato)
//   som       → som ou música
//   flash     → fragmento de memória na tela
//   abrir     → abre uma tela do jogo (retrato_falado, campo_nome)
//   combate   → começa uma luta
//   memoria   → ação no registro da memória (encontrar <id>, lembrar <id>)
//   traco     → muda o traço do protagonista (lapis, tinta, cor)
//   angustia  → efeito da angústia (inicio, forte, fim)
//   transicao → troca de sala ou de camada
//   titulo    → mostra a tela de título

// ---------- Estado (o registro da memória do jogo espelha estas variáveis) ----------
VAR nome = "Ninguém"
VAR escolha_fila = "nenhuma"     // "trocou" ou "ficou"
VAR eixo_eu_nos = 0              // provisório: negativo = eu, positivo = nós
VAR encontros_menina = 0
VAR menina_lembra = false
VAR memoria_escada = false       // achou a lembrança da escada
VAR forca_escada_relogio = 0     // força da memória da escada no registro
VAR traco = "lapis"              // lapis, tinta, cor

-> a_fila


// =====================================================================
// CENA 1 · A fila (0 a 5 min). Ensina: andar, pular, conversar.
// =====================================================================
=== a_fila ===
Água. Muita água. # cena: a_fila # som: agua # flash: maos_molhadas
Um grito abafado. # flash: grito_abafado
Uma luz se apagando. Depois, nada. # flash: luz_apagando
Você acorda em pé, no meio de uma fila enorme.
"Atenção, fila de revisão. A guerra de ontem foi cancelada. Pedimos desculpas pelo transtorno." # fala: alto-falante
"Cancelaram de novo? Eu tinha perdido um irmão nessa." # fala: homem do balão
"...Bom. Agora não perdi mais." # fala: homem do balão
Na sua frente, um piano espera a vez. Atrás, um cachorro boceja.
-> menina ->
-> senhora


// A menina esquece o protagonista a cada encontro.
// Túnel: chame com "-> menina ->" e a história volta para onde estava.
=== menina ===
~ encontros_menina++
"Oi! Prazer, quem é você?" # fala: menina
{ encontros_menina > 1:
    Ela já perguntou isso antes. Ela não lembra.
}
+ "Eu... não sei."
    "Que legal. Eu também não lembro de muita coisa. Acho." # fala: menina
+ "Ninguém, eu acho."
    "Prazer, Ninguém! Que nome triste. Combina com a fila." # fala: menina
+ [Ficar em silêncio.]
    "Tímido. Tudo bem, eu falo pelos dois." # fala: menina
- ->->


// A primeira escolha. O jogo registra em silêncio e não comenta.
=== senhora ===
Uma senhora toca no seu braço.
"Moço. Hoje é o dia em que me apagam." # fala: senhora
"Você troca de lugar comigo? Só um pouquinho. Quero lembrar do meu marido mais um pouco." # fala: senhora
* [Trocar de lugar.]
    ~ escolha_fila = "trocou"
    ~ eixo_eu_nos++
    Ela aperta sua mão. A mão dela está quente.
    "Ele assobiava errado. Todas as músicas. Eu quero lembrar disso." # fala: senhora
* [Ficar onde está.]
    ~ escolha_fila = "ficou"
    ~ eixo_eu_nos--
    Ela sorri, como quem já esperava essa resposta, e volta para o lugar dela.
- -> o_guiche


// =====================================================================
// CENA 2 · O guichê (5 a 10 min). Ensina: criação de personagem.
// =====================================================================
=== o_guiche ===
"Próximo." # cena: o_guiche # fala: funcionário
"Nome?" # fala: funcionário
* "Não lembro."
* "Isso é uma pergunta difícil."
- "Documento? Certidão? Uma foto? Alguém que lembre do senhor?" # fala: funcionário
O funcionário digita. Digita mais. Para.
"Hm. Não consta." # fala: funcionário
"Sem registro, sem rosto. Vamos fazer um retrato falado." # fala: funcionário
Um desenhista do Arquivo puxa uma cadeira e aponta o lápis.
"Me diga como você é. Eu desenho o resto." # fala: desenhista
* [Descrever o próprio rosto.]
    O lápis corre. Aos poucos, um rosto aparece no papel. Você não tem certeza se é o seu. # abrir: retrato_falado
- "E o nome? Sem nome não tem pasta." # fala: funcionário
* [Escrever um nome.]
    // O jogo grava o nome digitado na variável "nome".
    O funcionário lê, franze a testa e carimba mesmo assim: PENDENTE. # abrir: campo_nome
* [Deixar em branco.]
    ~ nome = "Ninguém"
    O funcionário escreve NINGUÉM com letra de forma e carimba: PENDENTE.
- "Aguarde ser chamado. Ou apagado. O que vier primeiro." # fala: funcionário
-> a_fuga


// =====================================================================
// CENA 3 · A fuga (10 a 15 min). Ensina: combate.
// =====================================================================
=== a_fuga ===
Uma sirene. Luzes vermelhas. # cena: a_fuga # som: sirene
"Atenção: item sem registro em circulação no setor 4." # fala: alto-falante
Dois Corretores do Arquivo se aproximam, de prancheta na mão.
"Bom dia. Viemos descartar um item sem registro." # fala: corretor
"O senhor pode assinar aqui, aqui e aqui antes de ser descartado?" # fala: corretor
* [Correr.]
* [Pegar a caneta e correr.]
    Você leva a caneta. O Corretor parece mais ofendido com isso do que com a fuga.
- A luta começa. # combate: corretores
O chão se abre. A calha de descarte engole você. # transicao: calha_descarte
-> os_perdidos


// Falas soltas dos Corretores durante a luta. O jogo chama este trecho
// com ChoosePathString("falas_corretores") e mostra uma por vez.
=== falas_corretores ===
{~"Formulário 27-B! Alguém tem uma caneta?"|"Por favor, pare de esquivar. Isso atrasa o protocolo."|"Item resistindo ao descarte. Anotar em três vias."|"Isso vai constar no seu registro. Ah, é. O senhor não tem."} # fala: corretor
-> DONE


// =====================================================================
// CENA 4 · Os perdidos (15 a 20 min). Ensina: explorar, achar memórias.
// =====================================================================
=== os_perdidos ===
Você cai num monte de guarda-chuvas. # cena: os_perdidos # transicao: esquecido_por_descuido
Em volta: chaves, meias sem par, cartas nunca enviadas. Uma música toca pela metade e para.
"Opa! Gente nova! Quer dizer... gente esquecida nova." # fala: amigo imaginário
É um bicho de pelúcia do tamanho de um homem, com um tapa-olho desenhado de canetinha.
"Capitão Bolota, a seu dispor. Capitão de quê, nunca ficou claro." # fala: amigo imaginário
"A menina que me inventou cresceu e virou contadora. Aí eu vim parar aqui." # fala: amigo imaginário
* "Que lugar é este?"
    "O Esquecido por descuido. Ninguém quis apagar nada daqui. Só esqueceram." # fala: amigo imaginário
* "Como eu saio?"
    "Saída é palavra forte. Mas tem umas lembranças por aí que abrem caminhos." # fala: amigo imaginário
- Entre os guarda-chuvas, um deles brilha. Preso nas varetas, há um pedaço de lembrança: uma escada de ferro, com um relógio no alto. # memoria: encontrar escada_relogio
~ memoria_escada = true
"Uma escada! Eu lembro de quando ela existia. Quer dizer, quase lembro." # fala: amigo imaginário
-> a_fonte


// =====================================================================
// CENA 5 · A fonte (20 a 24 min). Ensina: a angústia como bússola.
// =====================================================================
=== a_fonte ===
Mais adiante, uma fonte velha. A água corre para baixo, por uma fenda. # cena: a_fonte
Suas mãos tremem. Você não sabe por quê. # angustia: inicio
O som fica abafado, como se você estivesse debaixo d'água. # angustia: forte
"Ih. Isso aí é coisa do fundo." # fala: amigo imaginário
"Lá embaixo eu não vou. Mas a escada... a escada levava lá para cima." # fala: amigo imaginário
O tremor passa. A fenda está fechada, por enquanto. # angustia: fim
-> a_escada


// =====================================================================
// CENA 6 · A escada (24 a 28 min). Ensina: lembrar e ser lembrado.
// =====================================================================
=== a_escada ===
Você sobe de volta até o Purgatório, por um caminho que não foi feito para ser subido. # cena: a_escada # transicao: purgatorio
A fila é tão longa que chega até aqui. A menina avançou poucos passos desde a última vez.
-> menina ->
* [Contar sobre a escada do relógio.]
    "Tinha uma escada aqui. De ferro, com um relógio no alto."
- Ela fica parada. Depois arregala os olhos.
"A escada do relógio! Como eu esqueci? Minha avó me levava lá todo domingo." # fala: menina
~ forca_escada_relogio++
~ menina_lembra = true
O chão treme. Onde havia uma parede, agora há uma escada de ferro. Ela sempre esteve ali. # memoria: lembrar escada_relogio
A menina olha para você, confusa.
"Ei... eu lembro de você." # fala: menina
~ traco = "tinta"
Seu contorno, que era só lápis, fica firme. Pela primeira vez, alguém lembra de você. # traco: tinta
-> a_lavadeira


// =====================================================================
// CENA 7 · A Lavadeira (28 a 30 min). Ensina: o mundo está aberto.
// =====================================================================
=== a_lavadeira ===
Você desce pela escada nova até a fonte. # cena: a_lavadeira # transicao: esquecido_por_descuido
Uma mulher está curvada na beira da água, lavando roupas que não estão ali.
Ela levanta o rosto. Depois, você não vai conseguir lembrar dele.
"Você me pediu para esquecer." # fala: lavadeira
"Por que está procurando?" # fala: lavadeira
* "Quem é você?"
* "O que eu esqueci?"
* [Não responder.]
- A água leva a pergunta embora. Quando você olha de novo, ela não está mais lá.
Na parede, um cartaz do Arquivo, ainda molhado de cola: # som: silencio
PROCURA-SE: NINGUÉM. RECOMPENSA: NADA.
A escada sobe, rumo ao Paraíso. A água desce, rumo às camadas mais fundas. # titulo
-> END

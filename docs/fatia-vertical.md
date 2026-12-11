# Especificação da fatia vertical

Traduz as cenas da bíblia ("Os primeiros 30 minutos") em salas, sistemas e assets do Unreal. Os números são pontos de partida: ajuste jogando.

## Controles

| Ação | Teclado | Controle (Xbox) |
|---|---|---|
| Mover | A / D | Analógico esquerdo |
| Pular (segurar = mais alto) | Espaço | A |
| Dash (com invulnerabilidade curta; serve de esquiva) | Shift | RT |
| Atacar | J ou clique esquerdo | X |
| Interagir e conversar | E | Y |
| Avançar fala | Espaço ou E | A |

## O mapa

```mermaid
flowchart LR
  subgraph P[Purgatório]
    S1[1 · A fila] --> S2[2 · O guichê] --> S3[3 · A fuga]
    S6[6 · A escada]
  end
  subgraph E[Esquecido por descuido]
    S4[4 · Os perdidos] --> S5[5 e 7 · A fonte]
  end
  S3 -->|calha de descarte| S4
  S5 -.->|subida difícil| S6
  S6 <-->|escada do relógio| S5
```

A fila é tão longa que atravessa o Purgatório: começa na sala 1 e chega até a sala 6.

## Salas

### Sala 1 · A fila (Purgatório, 0 a 5 min)

- **Ensina:** andar, pular e conversar.
- **Layout:** sala longa e plana. A fila atravessa a tela da esquerda para a direita. O piano, o cachorro e as malas são obstáculos baixos para o primeiro pulo.
- **Começo:** tela preta, som de água e os três flashes. O protagonista aparece em pé, já na fila.
- **Personagens:** a menina (esquece ele), a senhora (a primeira escolha), o homem do balão e o alto-falante.
- **Saída:** depois da escolha da senhora, a fila anda e a porta do guichê se abre.
- **Ink:** `a_fila`, `menina`, `senhora`.

### Sala 2 · O guichê (Purgatório, 5 a 10 min)

- **Ensina:** a criação de personagem, dentro da história.
- **Layout:** sala pequena, com balcão e o desenhista. A câmera chega mais perto.
- **Mecânica:** `W_RetratoFalado`, com três partes (cabeça, cabelo e roupa) e três opções em cada uma. Depois, o campo de nome. Sem combate.
- **Saída:** o alarme dispara e uma porta lateral se abre para os escritórios.
- **Ink:** `o_guiche`.

### Sala 3 · A fuga (escritórios do Arquivo, 10 a 15 min)

- **Ensina:** atacar, usar o dash como esquiva e lutar em plataformas.
- **Layout:** corredor longo, em dois andares, com mesas e arquivos de aço como plataformas. Um checkpoint na entrada.
- **Encontros, em ordem:** um Corretor sozinho (ensina o ataque); um Corretor arquivista, que lança formulários (ensina o dash); dois Corretores juntos (junta tudo).
- **Saída:** um chão falso cede sobre a calha de descarte, e a tela corta para a sala 4.
- **Ink:** `a_fuga`; as falas da luta vêm de `falas_corretores`.

### Sala 4 · Os perdidos (Esquecido por descuido, 15 a 20 min)

- **Ensina:** explorar e achar memórias.
- **Layout:** sala vertical e aberta. Montes de guarda-chuvas, chaves e meias servem de plataformas. Um caminho principal e um opcional.
- **Personagem:** o Capitão Bolota, que anda na frente e mostra o caminho.
- **Memórias:** `escada_relogio` (encontrar), num guarda-chuva que brilha, no caminho principal; `fragmento_maos_molhadas`, no caminho opcional.
- **Saída:** à direita, para a fonte.
- **Ink:** `os_perdidos`.

### Sala 5 · A fonte (Esquecido por descuido, 20 a 24 min e 28 a 30 min)

- **Ensina:** a angústia como bússola.
- **Layout:** a fonte no centro. À esquerda, a fenda para baixo, fechada nesta fatia. À direita, a subida difícil de volta ao Purgatório, com as plataformas mais exigentes da fatia: é o teste final de movimento.
- **Mecânica:** `BP_FonteAngustia`. Quanto mais perto da fenda, mais forte o efeito: tremor, traço falhando e som abafado.
- **Saída:** a subida difícil leva à sala 6. Na volta, pela escada, acontece a cena da Lavadeira.
- **Ink:** `a_fonte` e, depois, `a_lavadeira`.

### Sala 6 · A escada (Purgatório, 24 a 28 min)

- **Ensina:** lembrar e ser lembrado.
- **Layout:** o fim da fila, contra uma parede. Na parede há um vão onde a escada vai aparecer. Lá no alto, uma saída fechada mostra o Paraíso de longe.
- **Mecânica:** conversar com a menina lembra a escada. A escada (`BP_Lembravel`, com `Id` = `escada_relogio`) aparece e vira atalho entre as salas 6 e 5. O traço do protagonista passa de lápis para tinta.
- **Saída:** descer pela escada até a sala 5, para a cena da Lavadeira e a tela de título.
- **Ink:** `a_escada`.

## O inimigo: o Corretor

- **Visual:** funcionário do Arquivo, de terno cinza e prancheta. É desenhado como formulário, sem estilo próprio, como todo o Arquivo.
- **Vida:** três golpes.
- **Comportamento:** patrulha; quando vê o jogador, se aproxima e ataca com o carimbo. Ele ergue o carimbo por 0,6 s antes de bater (um sinal claro) e depois fica 1 s se recuperando, que é a janela para punir.
- **Variante, o Corretor arquivista:** mantém distância e lança formulários em arco.
- **Derrota:** ele não morre, é "arquivado" e vira papel picado.
- **Falas:** uma de `falas_corretores` a cada poucos segundos de luta.
- **Implementação:** `BP_Corretor` (Character), com uma máquina de estados simples em Blueprint (`E_EstadoCorretor`: Patrulha, Perseguir, Atacar, Recuperar e Atordoado). Behavior Tree fica para depois da fatia.

## Sistemas e assets

| Sistema | Assets | Fase do plano |
|---|---|---|
| Personagem | `BP_Protagonista` (do template), `IA_Dash`, `IA_Atacar`, `IA_Interagir` | 2 |
| Inimigo | `BP_Corretor`, `E_EstadoCorretor` | 2 |
| Registro da memória | `BP_MemoriaGameInstance`, `S_Memoria`, `DT_Memorias` | 3 |
| Coisas lembráveis | `BP_Lembravel` | 3 |
| Checkpoints e save | `BP_Checkpoint`, `SG_Ninguem` (SaveGame) | 3 |
| Visual de HQ | `M_PP_HQ` | 4 |
| Traço do protagonista | `MI_Protagonista`, com o parâmetro `Lembrado` (0 lápis, 0,5 tinta, 1 cor) | 4 |
| Angústia | `BP_FonteAngustia`, `MPC_Angustia`, `M_PP_Angustia` | 4 e 5 |
| Diálogo | `W_Dialogo` e o plugin Inkpot, lendo `narrativa/abertura.ink` | 5 |
| Retrato falado | `W_RetratoFalado` | 5 |

## O contrato entre o Ink e o Unreal

O roteiro avisa o jogo do que fazer por meio de tags no fim das linhas. O teste em `ferramentas/ink` confere todas as tags a cada mudança no roteiro.

| Tag | O Unreal faz |
|---|---|
| `cena: <id>` | Marca o começo da cena (útil para checkpoint e depuração) |
| `fala: <quem>` | Mostra o balão e o retrato de quem fala |
| `som: <id>` | Toca o som ou a música |
| `flash: <id>` | Mostra um fragmento de memória na tela |
| `abrir: retrato_falado` ou `campo_nome` | Abre a tela correspondente e espera o jogador |
| `combate: <id>` | Ativa o encontro e trava a câmera até acabar |
| `memoria: encontrar/lembrar/apagar <id>` | Chama o registro da memória; o id precisa existir em `dados/memorias.csv` |
| `traco: lapis`, `tinta` ou `cor` | Muda o parâmetro `Lembrado` do protagonista |
| `angustia: inicio`, `forte` ou `fim` | Liga, aumenta ou desliga o efeito da angústia |
| `transicao: <id>` | Troca de sala ou de camada |
| `titulo` | Mostra a tela de título |

## Os dados da memória

`dados/memorias.csv` lista tudo que pode ser lembrado na fatia. Ele vira uma DataTable no Unreal:

1. Crie a estrutura `S_Memoria` (**botão direito → Blueprint → Structure**) com estes campos, com os nomes exatamente assim:
   - `Nome` (Text)
   - `Descricao` (Text)
   - `ForcaInicial` (Integer)
   - `LimiteParaExistir` (Integer)
   - `Camada` (Name)
2. Arraste `dados/memorias.csv` para o Content Browser e escolha `S_Memoria` como tipo de linha. O nome da DataTable fica `DT_Memorias`.
3. A primeira coluna do CSV vira o nome da linha, que é o `Id`.
4. No **Event Init** do `BP_MemoriaGameInstance`, leia todas as linhas e preencha o mapa `Forca` com a `ForcaInicial` de cada uma.
5. Quando o CSV mudar, use **Reimport** na DataTable.

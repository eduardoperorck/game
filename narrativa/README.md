# Narrativa

As falas do jogo, escritas em [Ink](https://www.inklestudios.com/ink/), a linguagem de roteiro da inkle.

| Arquivo | Conteúdo |
|---|---|
| `abertura.ink` | As sete cenas dos primeiros 30 minutos, da fila até a Lavadeira |

## Como testar

1. Baixe o **Inky**, o editor oficial do Ink (grátis).
2. Abra `abertura.ink`.
3. Jogue na janela da direita. Os erros aparecem em vermelho.

## Convenções

- **Um arquivo por ato ou região.** Quando crescer, um arquivo principal junta os outros com `INCLUDE`.
- **Nomes de cena (knots)** em minúsculas, com sublinhado: `a_fila`, `o_guiche`.
- **Tags no fim da linha**, no formato `# chave: valor`. O jogo lê as tags para saber quem fala, que som tocar, qual tela abrir e o que mudar no registro da memória. A lista completa está no topo de `abertura.ink`.
- **Variáveis** espelham o registro da memória do jogo: `menina_lembra`, `forca_escada_relogio`, `escolha_fila` e as outras.
- **Escolhas que voltam** (como a conversa com a menina, que esquece tudo) usam `+`. As escolhas únicas usam `*`.
- **O tom** segue a bíblia: frases curtas, humor seco, tragédia sem discurso.

## Integração com o Unreal

Fica para depois da Fase 3, pelo plugin Inkpot. Até lá, o roteiro evolui aqui e é testado no Inky.

## Estado

`abertura.ink` compila sem erros nem avisos. Os dois caminhos extremos (sempre a primeira opção e sempre a última) vão do começo ao fim.

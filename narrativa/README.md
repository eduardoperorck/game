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

## Integração com o Godot

As tags já funcionam no jogo: o autoload `Roteiro` (`sistemas/roteiro/roteiro.gd`) executa cada uma, e o protótipo usa as mesmas tags na conversa com a menina. Falta o Godot rodar o próprio Ink, o que fica para a Fase 5 (veja `docs/decisoes.md`). Até lá, o roteiro evolui aqui e é testado no Inky.

## Teste automático

Em `ferramentas/ink`, rode `npm install` uma vez e depois `npm test`. O teste compila o roteiro, joga a história centenas de vezes com escolhas ao acaso e confere se as tags seguem o contrato com o jogo (descrito em `docs/fatia-vertical.md`). Todo id usado em `# memoria:` precisa existir em `dados/memorias.csv`.

## Estado

`abertura.ink` passa nos dois testes automáticos. No do Ink, compila sem erros, as 300 jogadas ao acaso chegam ao final, e todas as tags seguem o contrato. No do Godot, todas as tags são aceitas pelo `Roteiro`.

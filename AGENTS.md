# Instruções para agentes de IA neste repositório

Duas IAs trabalham aqui, cada uma numa parte. O dono do projeto decide; as IAs não mudam a divisão por conta própria.

| | Claude | GPT |
|---|---|---|
| Faz | Código GDScript, cenas, shaders, testes, integração da arte | Arte 3D e 2D: modelos, texturas, referências |
| Mexe em | Todo o projeto, menos o trabalho em andamento em `arte/entrada/` | Só `arte/entrada/` e `arte/blender/` |
| Entrega | Direto na `main`, com os testes passando | Pull request de uma branch `gpt/<pedido>` |

## O fluxo combinado

1. O Claude escreve o pedido em `arte/pedidos/` (estado **aberto**).
2. O GPT faz a arte e abre o pull request (o pedido fica **em revisão**).
3. O Claude revisa: confere se os arquivos estão só em `arte/entrada/<número>/` e se seguem o pedido.
4. Se a arte muda a direção do jogo (paleta, clima, proporções), o Claude mostra ao dono antes de juntar. A decisão vai para `docs/decisoes.md`.
5. O Claude junta o pull request, aplica a arte no jogo e marca o pedido como **integrado**.
6. O Claude publica a versão do jogo para o navegador (`ferramentas/web/exportar.py`) no link de sempre, e o dono joga por lá.

A direção de arte do A1 (`arte/entrada/a1/`) vale para o clima e a paleta. No 3D, o acabamento é o do A8 (veja `arte/pedidos/README.md`).

## Se você é o GPT

1. Leia os pedidos em `arte/pedidos/`. Faça só pedidos com estado **aberto**. Comece pelos marcados **prioridade**; depois, pelo número mais baixo.
2. Leia `arte/pedidos/README.md`: ele tem as regras técnicas que todo arquivo precisa seguir (escala, eixos, formato).
3. Trabalhe numa branch `gpt/<número>-<nome>`, por exemplo `gpt/a2-protagonista`.
4. Ponha o que fizer em `arte/entrada/<número>/`, por exemplo `arte/entrada/a2/`. Se gerar o modelo por script do Blender, o script vai em `arte/blender/` e o `.glb` exportado vai na entrada.
5. Abra um pull request para a `main` com o título `Arte <número>: <nome>`. Na descrição, liste os arquivos e o que ficou diferente do pedido.
6. Não altere código (`.gd`), cenas (`.tscn`), materiais (`.tres`), `project.godot`, testes nem documentos fora de `arte/`. Se o pedido parecer exigir isso, escreva na descrição do pull request.

## Se você é o Claude

- Escreva cada pedido de arte em `arte/pedidos/` antes de precisar dele.
- Ao integrar, mova a arte de `arte/entrada/` para a pasta do jogo onde ela é usada, e marque o pedido como **integrado**.
- Ao terminar uma etapa, exporte para o navegador e publique no mesmo artefato "Ninguém · jogar no navegador".
- Mantenha os testes passando (`testes/testes.tscn` e `ferramentas/ink`).

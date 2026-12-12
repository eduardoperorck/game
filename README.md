# Ninguém (codinome)

Jogo de ação e aventura lateral em 2.5D, com um mundo em camadas, um sistema de memória e visual de HQ. Projeto de hobby, feito em Godot 4.8.

> O que é lembrado existe.

## Documentos do projeto

- [Bíblia do mundo](https://claude.ai/artifact/Rrsvo4XHKmuXu6HASUVfdG): mundo, deuses, protagonista, temas e os primeiros 30 minutos.
- [Plano de desenvolvimento](https://claude.ai/artifact/68jMaji3rrLZQ4aB4Duo4e): motor, escopo, arquitetura, fases e riscos.
- [docs/decisoes.md](docs/decisoes.md): registro das decisões técnicas.
- [docs/guia-primeiro-prototipo.md](docs/guia-primeiro-prototipo.md): como abrir o projeto no Godot, o que já existe e os primeiros exercícios.
- [docs/fatia-vertical.md](docs/fatia-vertical.md): os primeiros 30 minutos sala por sala, com controles, inimigo, sistemas e o contrato entre o Ink e o jogo.
- [docs/convencoes-godot.md](docs/convencoes-godot.md): pastas, nomes e camadas de colisão.

## Estrutura

O projeto Godot fica na raiz: abrir o `project.godot` abre o jogo.

```
game/
├── project.godot   configuração do projeto (controles, autoloads, renderizador)
├── salas/          uma cena por sala (hoje: o protótipo)
├── personagens/    protagonista e NPCs
├── sistemas/       memória, roteiro, câmera
├── visual/         shaders e materiais de HQ
├── testes/         testes automáticos do jogo
├── dados/          tabelas lidas pelo jogo (memorias.csv)
├── narrativa/      roteiro em Ink (testar no Inky)
├── ferramentas/    teste automático do roteiro (Node.js)
├── arte/           arquivos-fonte do Blender e do Krita
├── docs/           decisões e guias
├── ideias/         o que fica para depois da fatia vertical
└── DIARIO.md       uma linha por sessão de trabalho
```

As pastas `docs`, `ferramentas`, `ideias` e `arte` têm um arquivo `.gdignore`, para o Godot não importar o que está nelas.

## Primeira vez num PC novo

1. Instale o Git for Windows (já vem com o Git LFS).
2. Baixe o **Godot 4.8** em godotengine.org, a versão normal (não a .NET). Não precisa instalar: é só descompactar e abrir.
3. Clone o repositório:

   ```bash
   git clone https://github.com/eduardoperorck/game.git
   ```

4. Ative o LFS, uma vez por PC:

   ```bash
   git lfs install
   ```

5. No Godot, clique em **Importar**, escolha o arquivo `project.godot` da pasta do repositório e depois **Importar e editar**. Aperte **F5** para jogar.

O resto está no [guia do primeiro protótipo](docs/guia-primeiro-prototipo.md).

## Testes

### Do jogo

No editor: abra `testes/testes.tscn` e aperte **F6**. O resultado aparece no painel **Saída**.

Sem abrir o editor (troque `godot` pelo caminho do executável):

```bash
godot --headless --path . --import
```

```bash
godot --headless --path . --fixed-fps 60 res://testes/testes.tscn
```

O teste confere o registro da memória, as tags do roteiro, o pulo, o dash e a regra do mundo: a escada só segura o protagonista depois de lembrada.

### Do roteiro

Precisa do Node.js 18 ou mais novo.

```bash
cd ferramentas/ink
npm install
npm test
```

O teste compila o Ink, joga a história centenas de vezes com escolhas ao acaso e confere as tags que o jogo vai ler.

O GitHub roda os dois testes sozinho a cada push.

## Regras do repositório

- Arquivos binários (Blender, imagens, áudio) vão pelo Git LFS automaticamente, conforme o `.gitattributes`.
- A pasta `.godot/` é um cache que o editor recria sozinho. Ela fica fora do Git.
- Os arquivos `.import` e `.uid` que o Godot cria ao lado dos outros **vão** para o Git: eles guardam as configurações de importação e os identificadores dos arquivos.
- Mova e renomeie arquivos pelo painel **Sistema de Arquivos** do Godot, nunca pelo Windows Explorer. Assim o Godot corrige as referências.
- Commits pequenos, com mensagem clara. Experimento arriscado vai numa branch.
- O GitHub tem uma cota gratuita de LFS. Acompanhe o uso nas configurações da conta, em Billing.
- Ideia nova que não cabe na fatia vertical vai para [ideias/depois-da-fatia.md](ideias/depois-da-fatia.md).

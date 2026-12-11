# Ninguém (codinome)

Jogo de ação e aventura lateral em 2.5D, com um mundo em camadas, um sistema de memória e visual de HQ. Projeto de hobby, feito em Unreal Engine 5.

> O que é lembrado existe.

## Documentos do projeto

- [Bíblia do mundo](https://claude.ai/artifact/Rrsvo4XHKmuXu6HASUVfdG): mundo, deuses, protagonista, temas e os primeiros 30 minutos.
- [Plano de desenvolvimento](https://claude.ai/artifact/68jMaji3rrLZQ4aB4Duo4e): motor, escopo, arquitetura, fases e riscos.
- [docs/decisoes.md](docs/decisoes.md): registro das decisões técnicas.
- [docs/guia-primeiro-prototipo.md](docs/guia-primeiro-prototipo.md): passo a passo das duas primeiras semanas no Unreal.

## Estrutura

```
game/
├── Ninguem/        projeto Unreal (criado pelo editor; ver o guia)
├── narrativa/      roteiro em Ink (testar no Inky)
├── arte/           arquivos-fonte do Blender e do Krita
├── docs/           decisões e guias
├── ideias/         o que fica para depois da fatia vertical
└── DIARIO.md       uma linha por sessão de trabalho
```

## Primeira vez num PC novo

1. Instale o Git for Windows (já vem com o Git LFS).
2. Clone o repositório:

   ```bash
   git clone https://github.com/eduardoperorck/game.git
   ```

3. Ative o LFS, uma vez por PC:

   ```bash
   git lfs install
   ```

4. Se o projeto Unreal ainda não existir, siga o [guia do primeiro protótipo](docs/guia-primeiro-prototipo.md).

## Regras do repositório

- Arquivos binários (Unreal, Blender, imagens, áudio) vão pelo Git LFS automaticamente, conforme o `.gitattributes`.
- As pastas que o Unreal gera sozinho (`Binaries`, `Intermediate`, `Saved`, `DerivedDataCache`) ficam fora do Git, conforme o `.gitignore`.
- Feche o Unreal antes de puxar mudanças (`git pull`).
- Commits pequenos, com mensagem clara. Experimento arriscado vai numa branch.
- O GitHub tem uma cota gratuita de LFS. Acompanhe o uso nas configurações da conta, em Billing.
- Ideia nova que não cabe na fatia vertical vai para [ideias/depois-da-fatia.md](ideias/depois-da-fatia.md).

# A12 · Inimigos 3D: o Corretor

**Estado:** integrado (o Corretor nos inimigos da arena, com animações, aviso e apagar). Ajuste no A16.

Regras técnicas: `arte/pedidos/README.md`, seção "Regras técnicas do 3D". Mesmo acabamento do herói adulto do A8. Até **40 mil triângulos** por inimigo, porque aparecem vários de uma vez.

## O que é

Os Corretores são os funcionários do Arquivo: apagam quem não devia estar lá. Na bíblia, são os primeiros inimigos (`docs/fatia-vertical.md`, sala 3). Hoje, no jogo, são cápsulas.

Clima: funcionários de repartição que já esqueceram quem eram. Terno gasto, mangas de proteção, crachá sem nome, rosto **apagado** (como o do herói, mas liso, sem traço nenhum). Onde a pessoa foi esquecida, o corpo vira rabisco de grafite. Cores: cinza-azulado e violeta, com um único destaque branco-osso (o carimbo, o crachá). Sem verde.

Referências de função e clima (não copiar): os Corretores de *Control*; os fantasmas da Ilha das Sombras do LoL (sem o verde); os burocratas de *Beetlejuice*.

## Os dois tipos

| Arquivo | Inimigo | Como luta hoje no jogo | Arma |
|---|---|---|---|
| `corretor.glb` | Corretor | anda até o herói, ergue o carimbo (aviso de 0,6 s), bate de cima para baixo | um carimbo enorme, de cabo longo |
| `arquivista.glb` | Corretor arquivista | fica longe e joga formulários que cortam; foge se o herói chega perto | uma pilha de pastas debaixo do braço |

Os dois com 1,9 m, frente em +X, origem nos pés, esqueleto com os mesmos nomes de osso do herói.

## Animações (30 quadros por segundo, sem root motion)

| Nome | Quadros | Laço | O que mostra |
|---|---|---|---|
| `parado` | 60 | sim | respirando, olhando em volta |
| `andar` | 30 | sim | |
| `rodear_e`, `rodear_d` | 30 | sim | andar de lado esperando a vez de atacar |
| `aviso` | 18 | não | o golpe sendo erguido, bem lido de longe e **de qualquer ângulo** (é o que avisa o jogador para dar dash) |
| `golpe` | 10 | não | |
| `recuperar` | 20 | não | cansado depois do golpe: a janela para o herói bater |
| `dano` | 8 | não | |
| `lancado` | 12 | não | jogado para cima, girando (o lançador do herói) |
| `no_ar` | 20 | sim | pairando, braços soltos (o combo no ar) |
| `cair` | 20 | não | batendo no chão |
| `atordoado` | 40 | sim | |
| `morrer` | 30 | não | o corpo vira rabisco e se apaga, do pé para a cabeça |
| `arremesso` (só arquivista) | 16 | não | jogar um formulário |

## Efeitos 2D (`efeitos/`)

- `aviso.png` (6 quadros): o sinal de perigo por cima da cabeça, desenhado à mão (um carimbo de "INDEFERIDO" se formando).
- `formulario.png` (4 quadros, laço): o papel girando no ar (o projétil do arquivista).
- `apagar.png` (8 quadros): o corpo se desfazendo em grafite ao morrer.

## O que entregar

Tudo em `arte/entrada/a12/`, com `a12_previa.png` (os dois de frente, de costas e de lado) e um GIF do `aviso` visto de trás do herói.

## Como o jogo vai usar

- `corretor.glb` troca a cápsula de `inimigos/combatente/combatente.tscn`. O código já tem os estados PARADO, PERSEGUIR, AVISO, RECUPERAR e ATORDOADO, e o pairar depois do lançador; cada um chama a animação com o mesmo nome.
- O arquivista vira um inimigo novo, com o formulário como projétil.

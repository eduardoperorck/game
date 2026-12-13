# A15 · Ícones das habilidades das outras armas (HUD)

**Estado:** integrado

Depois do A14 (que já pede os 4 ícones da espada). Mesmo formato daqueles.

## Por que

Cada arma agora tem o seu kit no jeito do Valorant: **C**, **Q** e **E** (habilidades com recarga) e **X** (a suprema, que enche com a Lembrança). A tabela completa está em `docs/sistema-de-combate.md`. Na barra do HUD cada caixa mostra só as iniciais. Faltam os ícones.

## Os ícones

| Arquivo | Arma · tecla | Habilidade | O que mostra |
|---|---|---|---|
| `icone_passo_das_sombras.png` | Adagas · Q | Passo das sombras | silhueta de sombra surgindo atrás de outra, duas adagas |
| `icone_marca.png` | Adagas · E | Marca | um alvo/olho riscado em X, uma adaga cravada |
| `icone_some_na_sombra.png` | Adagas · X | Some na sombra | só os dois olhos brancos numa nuvem negra |
| `icone_golpe_no_chao.png` | Machado · Q | Golpe no chão | machado cravado e o chão rachando em volta |
| `icone_furia.png` | Machado · E | Fúria | machado com fumaça negra subindo, olhos brancos |
| `icone_racha_o_chao.png` | Machado · X | Racha o chão | uma rachadura longa e reta, pedras saltando |
| `icone_salto_com_a_lanca.png` | Lança · Q | Salto com a lança | arco de salto pontilhado, lança apontada para baixo |
| `icone_puxao.png` | Lança · E | Puxão | corrente saindo da ponta da lança, seta voltando |
| `icone_chuva_de_lancas.png` | Lança · X | Chuva de lanças | várias lanças caindo em pé |
| `icone_recuo.png` | Arco · Q | Recuo | arco com seta para trás e uma flecha para a frente |
| `icone_flecha_marcada.png` | Arco · E | Flecha marcada | flecha fazendo curva até um alvo (só a flecha em ouro velho) |
| `icone_olho_de_aguia.png` | Arco · X | Olho de águia | um olho com a pupila em forma de ponta de flecha, raios de ouro velho |
| `icone_luz_que_cega.png` | Lanterna · Q | Luz que cega | lanterna com raios em cone |
| `icone_lanterna_no_chao.png` | Lanterna · E | Lanterna no chão | lanterna pousada com um círculo de luz em volta |
| `icone_corrente_em_todos.png` | Lanterna · X | Corrente em todos | correntes saindo de um centro para vários lados |
| `icone_investida.png` | Escudo · Q | Investida | escudo de frente com riscos de velocidade |
| `icone_lamina_que_quica.png` | Adagas · C | Lâmina que quica | uma adaga e uma linha quebrada em zigue-zague |
| `icone_giro.png` | Machado · C | Giro | machado deitado com um círculo de corte em volta |
| `icone_estocada.png` | Lança · C | Estocada | lança reta furando, risco longo |
| `icone_leque.png` | Arco · C | Leque | sete flechas abertas em leque |
| `icone_acoite.png` | Lanterna · C | Açoite | corrente fazendo um arco largo |
| `icone_golpe_do_escudo.png` | Escudo · C | Golpe do escudo | escudo com três estrelinhas em cima (atordoa) |
| `icone_bloqueio.png` | Escudo · E | Bloqueio | escudo segurando um golpe, faísca no choque |
| `icone_parede_de_escudos.png` | Escudo · X | Parede de escudos | seis escudos pequenos em roda |

O **C** da espada (lançador) usa o `icone_lancador.png` do A14. A espada agora atordoa no aparar: o `icone_aparar.png` do A14 pode ganhar as estrelinhas.

## Formato

- 256 × 256 px, fundo transparente, desenho branco-osso `#ECE8DF` com contorno preto. O jogo escurece na recarga e pinta de dourado quando precisa.
- Traço grosso, para ler em 60 px. Sem roxo, sem gradiente colorido.
- Pode mandar numa folha só (6 × 4) **e** nos arquivos soltos.

## O que entregar

Em `arte/entrada/a15/`: os 24 PNGs e uma folha de prova com todos lado a lado, em fundo escuro.

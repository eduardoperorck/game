# Convenções no Unreal

Nomes e pastas consistentes evitam perder assets quando o projeto crescer.

## Pastas dentro de Content

O conteúdo do template fica onde o Unreal colocou. O que é do jogo vai para `Content/Ninguem/`:

```
Content/Ninguem/
├── Personagens/      protagonista e NPCs
├── Inimigos/         Corretor e os próximos
├── Sistemas/
│   ├── Memoria/      registro, lembráveis, DataTable
│   └── Angustia/
├── Materiais/        materiais e pós-processamento
├── UI/               widgets (diálogo, retrato falado)
├── Narrativa/        arquivos Ink importados
└── Mapas/            uma fase por sala ou camada
```

## Prefixos

| Prefixo | Tipo | Exemplo |
|---|---|---|
| `BP_` | Blueprint | `BP_Lembravel` |
| `W_` | Widget (UI) | `W_Dialogo` |
| `M_` | Material | `M_PP_HQ` |
| `MI_` | Material Instance | `MI_Protagonista` |
| `MPC_` | Material Parameter Collection | `MPC_Angustia` |
| `T_` | Textura | `T_Papel_Lapis` |
| `SM_` | Static Mesh | `SM_Escada_Relogio` |
| `SK_` | Skeletal Mesh | `SK_Protagonista` |
| `A_` | Animação | `A_Protagonista_Pulo` |
| `S_` | Structure | `S_Memoria` |
| `E_` | Enum | `E_EstadoCorretor` |
| `DT_` | DataTable | `DT_Memorias` |
| `IA_` | Input Action | `IA_Dash` |
| `IMC_` | Input Mapping Context | `IMC_Ninguem` |
| `SG_` | SaveGame | `SG_Ninguem` |
| `L_` | Mapa (level) | `L_Purgatorio` |

## Regras

- Sem acento e sem espaço nos nomes de assets e variáveis.
- Variáveis booleanas começam com um verbo ou com "Pode", "Esta" ou "Tem": `PodeDarDash`, `EstaNoAr`.
- Ids de memória em minúsculas, com sublinhado, iguais aos de `dados/memorias.csv`: `escada_relogio`.
- Para mover ou renomear um asset, use o próprio Content Browser, nunca o Windows Explorer. Depois, clique com o botão direito na pasta e escolha **Fix Up Redirectors**.

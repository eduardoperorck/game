# Guia: as duas primeiras semanas no Unreal

**Meta:** um boneco que anda, pula e dá dash numa sala lateral, com um material de HQ simples e um objeto que aparece quando o jogador "lembra" dele.

**Pronto quando:** o boneco pula numa sala 2.5D no Unreal, a escada aparece ao "lembrar", e está tudo no GitHub.

Os números abaixo (força do dash, tempo de recarga, quantidade de faixas) são pontos de partida. Mude à vontade e anote o que funcionou no `DIARIO.md`.

---

## Semana 1

### Passo 1 · Criar o projeto (dia 1)

1. Clone o repositório e rode `git lfs install` (veja o README).
2. Abra o Unreal pelo Epic Games Launcher.
3. Escolha **Games → Third Person**.
4. Em **Variant**, escolha **Side Scroller**. Essa variante existe desde o Unreal 5.6 e já vem com câmera lateral e movimento travado num plano.
5. Em **Project Defaults**:
   - **Blueprint** (não C++, por enquanto);
   - **Target Platform:** Desktop;
   - **Quality Preset:** Scalable (mais leve para o PC);
   - **Starter Content:** desligado;
   - **Raytracing:** desligado.
6. **Project Location:** a pasta do repositório clonado (por exemplo, `C:\Dev\game`).
7. **Project Name:** `Ninguem` (sem acento e sem espaço).
8. Clique em **Create**. O Unreal cria `game/Ninguem/Ninguem.uproject`.

### Passo 2 · Deixar o editor leve (dia 1)

Em **Edit → Project Settings → Engine → Rendering**:

- **Dynamic Global Illumination Method:** None (desliga o Lumen).
- **Reflection Method:** None, ou Screen Space.
- **Shadow Map Method:** Shadow Maps (no lugar de Virtual Shadow Maps).
- **Generate Mesh Distance Fields:** desligado (pede para reiniciar).

E também:

- Não ative o **Nanite** nos modelos.
- Em **Edit → Editor Preferences → Performance**, ligue **Use Less CPU when in Background**.
- No viewport, em **Settings → Engine Scalability Settings**, use Medium ou Low enquanto edita.

Reinicie o editor.

### Passo 3 · Primeiro commit (dia 1)

Feche o Unreal e, na pasta do repositório:

```bash
git add .
git commit -m "Cria o projeto Unreal a partir do template Side Scroller"
git push
```

Confira se os arquivos do Unreal foram pelo LFS:

```bash
git lfs ls-files
```

A lista deve mostrar arquivos `.uasset` e `.umap`.

### Passo 4 · Conhecer o template (dias 2 e 3)

- Aperte **Play** e jogue a fase de exemplo.
- Na pasta da variante, no Content Browser, abra o Blueprint do personagem.
- No componente **Character Movement**, procure a seção **Planar Movement**: as opções **Constrain to Plane** e **Plane Constraint Normal** são o que trava o boneco no 2D.
- Mexa em **Jump Z Velocity**, **Gravity Scale** e **Air Control**, e sinta a diferença. Anote os valores de que gostar.

### Passo 5 · Dash (dias 4 e 5)

**Opção A, estudar um pronto:** crie um projeto temporário, fora do repositório, com a variante **Platformer**, que já tem dash e pulo na parede. Estude como ele foi feito e traga o que quiser com **botão direito no asset → Asset Actions → Migrate**.

**Opção B, fazer do zero:**

1. No Content Browser: **botão direito → Input → Input Action**, com o nome `IA_Dash`.
2. Abra o Input Mapping Context da variante (o arquivo que começa com `IMC_`) e ligue `IA_Dash` ao Shift esquerdo e a um botão do controle.
3. No Blueprint do personagem, crie a variável booleana `PodeDarDash`, começando em verdadeiro.
4. Monte o evento:
   - **EnhancedInputAction IA_Dash (Started)** → **Branch** (`PodeDarDash`);
   - **Launch Character**, com Launch Velocity = **Get Actor Forward Vector × 1500** e **XY Override** marcado;
   - **Set PodeDarDash** = falso → **Delay** 0,6 → **Set PodeDarDash** = verdadeiro.

---

## Semana 2

### Passo 6 · Material de HQ simples (dias 1 a 3)

A posterização transforma o degradê de luz em faixas chapadas. É o primeiro passo para o visual do Aranhaverso.

1. No Content Browser, crie um **Material** com o nome `M_PP_HQ`.
2. Nos detalhes do material:
   - **Material Domain:** Post Process;
   - **Blendable Location:** After Tonemapping.
3. Monte os nós:
   - **SceneTexture** (Scene Texture Id: PostProcessInput0), saída **Color**;
   - **ComponentMask** (R, G, B);
   - **Multiply** por 4 → **Floor** → **Divide** por 4;
   - ligue o resultado em **Emissive Color**.
4. Na fase, adicione um **Post Process Volume**, marque **Infinite Extent (Unbound)** e, em **Rendering Features → Post Process Materials**, adicione `M_PP_HQ`.

O número 4 é a quantidade de faixas. Teste 3, 4 e 5.

**Próximo passo, opcional:** o contorno. Pode ser feito por pós-processamento, comparando a profundidade entre pixels vizinhos, ou no próprio modelo, com a técnica do casco invertido. Fica para a Fase 4 se a semana apertar.

### Passo 7 · O primeiro objeto lembrável (dias 4 e 5)

Este é o registro da memória do plano, na versão mais simples possível.

**O registro:**

1. **Blueprint Class → GameInstance**, com o nome `BP_MemoriaGameInstance`.
2. Variável `Forca`: tipo **Name**, como **Map** de Name para **Integer**.
3. **Event Dispatcher** `MemoriaMudou`, com uma entrada `Id` (Name).
4. Funções:
   - `ObterForca(Id)` → Integer: **Find** no mapa; se não achar, devolve 0.
   - `Lembrar(Id)`: `ObterForca(Id) + 1` → **Add** no mapa → **Call MemoriaMudou**(Id).
   - `Apagar(Id)`: **Add** 0 no mapa → **Call MemoriaMudou**(Id).
5. Em **Project Settings → Maps & Modes**, defina **Game Instance Class** = `BP_MemoriaGameInstance`.

**A coisa lembrável:**

1. **Blueprint Class → Actor**, com o nome `BP_Lembravel`.
2. Um componente **Static Mesh**. Um cubo esticado serve de escada por enquanto.
3. Variáveis editáveis na instância (**Instance Editable**): `Id` (Name) e `Limite` (Integer, padrão 1).
4. Função `Atualizar`: **Get Game Instance** → **Cast to BP_MemoriaGameInstance** → `ObterForca(Id) >= Limite` → **Set Actor Hidden In Game** (o contrário do resultado) e **Set Actor Enable Collision** (o resultado).
5. **Event BeginPlay:** ligue um evento ao `MemoriaMudou` (**Bind Event**). Quando o `Id` recebido for igual ao seu, chame `Atualizar`. Depois, chame `Atualizar` uma vez.

**O gatilho:**

1. **Blueprint Class → Actor**, com o nome `BP_BotaoLembrar`, e um componente **Box Collision**.
2. Variável editável `IdParaLembrar` (Name).
3. **On Component Begin Overlap** → **Do Once** → **Get Game Instance** → **Cast** → `Lembrar(IdParaLembrar)`.

**O teste:** coloque na fase um `BP_Lembravel` com `Id` = `escada_relogio`, num lugar alto que o boneco não alcança, e um `BP_BotaoLembrar` com o mesmo Id. Quando o boneco passar pelo botão, a escada aparece e abre o caminho.

---

## Checklist do fim das duas semanas

- [ ] O boneco anda, pula e dá dash.
- [ ] A câmera é lateral, e o movimento está travado no plano.
- [ ] O pós-processamento deixa as cores em faixas.
- [ ] A escada aparece quando o jogador "lembra".
- [ ] Está tudo no GitHub.
- [ ] Anotei no `DIARIO.md` como o PC se comportou.

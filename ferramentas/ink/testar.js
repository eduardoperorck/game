#!/usr/bin/env node
// Testa a narrativa em Ink.
//
// 1. Compila cada arquivo .ink de narrativa/ e mostra erros e avisos.
// 2. Joga a história muitas vezes, escolhendo opções ao acaso, e procura
//    becos sem saída, laços infinitos e cenas que nunca são alcançadas.
// 3. Confere o contrato de tags com o jogo: só chaves conhecidas, com
//    valores válidos, e todo id de memória precisa existir em dados/memorias.csv.
//
// Uso: npm test (dentro de ferramentas/ink). Variável JOGADAS muda o número de jogadas.

const fs = require('fs');
const path = require('path');
const { Compiler, CompilerOptions, Story } = require('inkjs/full');

const RAIZ = path.resolve(__dirname, '..', '..');
const PASTA_NARRATIVA = path.join(RAIZ, 'narrativa');
const CSV_MEMORIAS = path.join(RAIZ, 'dados', 'memorias.csv');
const JOGADAS = Number(process.env.JOGADAS || 300);
const LIMITE_LINHAS = 5000;

// ---------- Dados ----------

function lerIdsDeMemoria() {
  const texto = fs.readFileSync(CSV_MEMORIAS, 'utf8').replace(/^﻿/, '');
  const linhas = texto.split(/\r?\n/).slice(1).filter((l) => l.trim());
  return new Set(linhas.map((l) => l.split(',')[0].trim()));
}

// ---------- Contrato de tags (o que o jogo sabe ler; ver sistemas/roteiro/roteiro.gd) ----------

const SNAKE = /^[a-z0-9_]+$/;

function criarContrato(idsDeMemoria) {
  return {
    cena: (v) => SNAKE.test(v),
    fala: (v) => v.length > 0,
    som: (v) => SNAKE.test(v),
    flash: (v) => SNAKE.test(v),
    abrir: (v) => ['retrato_falado', 'campo_nome'].includes(v),
    combate: (v) => SNAKE.test(v),
    memoria: (v) => {
      const m = v.match(/^(encontrar|lembrar|apagar) ([a-z0-9_]+)$/);
      return Boolean(m) && idsDeMemoria.has(m[2]);
    },
    traco: (v) => ['lapis', 'tinta', 'cor'].includes(v),
    angustia: (v) => ['inicio', 'forte', 'fim'].includes(v),
    transicao: (v) => SNAKE.test(v),
    titulo: (v) => v === '',
  };
}

function separarTag(tag) {
  const i = tag.indexOf(':');
  return i < 0 ? [tag.trim(), ''] : [tag.slice(0, i).trim(), tag.slice(i + 1).trim()];
}

// ---------- Jogar ----------

function geradorAleatorio(semente) {
  let s = semente >>> 0 || 1;
  return () => (s = (Math.imul(s, 1664525) + 1013904223) >>> 0) / 2 ** 32;
}

function jogar(json, escolher, inicio) {
  const story = new Story(json);
  if (inicio) story.ChoosePathString(inicio);
  const linhas = [];
  const tags = [];
  for (;;) {
    while (story.canContinue) {
      linhas.push(story.Continue().trim());
      tags.push(...story.currentTags);
      if (linhas.length > LIMITE_LINHAS) throw new Error('linhas demais: possível laço infinito');
    }
    if (story.currentChoices.length === 0) break;
    story.ChooseChoiceIndex(escolher(story.currentChoices.length));
  }
  return { story, linhas, tags };
}

// ---------- Testar um arquivo ----------

function testarArquivo(arquivo, contrato) {
  const problemas = [];
  const caminho = path.join(PASTA_NARRATIVA, arquivo);
  // countAllVisits = true: conta as visitas a todas as cenas, para achar as que nunca são alcançadas.
  const compilador = new Compiler(fs.readFileSync(caminho, 'utf8'), new CompilerOptions(null, [], true));
  let historia;
  let excecao = null;
  try {
    historia = compilador.Compile();
  } catch (e) {
    excecao = e; // os erros detalhados costumam ficar em compilador.errors
  }
  for (const aviso of compilador.warnings) console.log(`  aviso: ${aviso}`);
  if (compilador.errors.length || !historia) {
    for (const erro of compilador.errors) problemas.push(`erro de compilação: ${erro}`);
    if (!problemas.length) problemas.push(`a compilação falhou: ${excecao ? excecao.message : 'motivo desconhecido'}`);
    return problemas;
  }

  const json = historia.ToJson();
  const cenas = [...historia.mainContentContainer.namedContent.keys()].filter((k) => !k.startsWith('global'));
  const visitadas = new Set();
  const tagsVistas = new Map();
  const finais = new Map();
  const aleatorio = geradorAleatorio(42);
  const escolherAoAcaso = (n) => Math.floor(aleatorio() * n);
  const anotarTags = (tags) => tags.forEach((t) => tagsVistas.set(t, (tagsVistas.get(t) || 0) + 1));

  for (let i = 0; i < JOGADAS; i++) {
    let r;
    try {
      r = jogar(json, escolherAoAcaso);
    } catch (e) {
      problemas.push(`jogada ${i + 1}: ${e.message}`);
      break;
    }
    cenas.forEach((c) => r.story.state.VisitCountAtPathString(c) > 0 && visitadas.add(c));
    anotarTags(r.tags);
    const fim = r.linhas.filter(Boolean).at(-1) || '(vazio)';
    finais.set(fim, (finais.get(fim) || 0) + 1);
  }

  // Cenas que o começo nunca alcança são chamadas pelo jogo (ex.: falas de combate).
  const chamadasPeloJogo = cenas.filter((c) => !visitadas.has(c));
  for (const cena of chamadasPeloJogo) {
    for (let i = 0; i < 20; i++) {
      try {
        anotarTags(jogar(json, escolherAoAcaso, cena).tags);
      } catch (e) {
        problemas.push(`cena ${cena}: ${e.message}`);
        break;
      }
    }
  }

  for (const [tag, vezes] of tagsVistas) {
    const [chave, valor] = separarTag(tag);
    if (!contrato[chave]) problemas.push(`tag desconhecida: "# ${tag}" (${vezes}x)`);
    else if (!contrato[chave](valor)) problemas.push(`valor inválido na tag: "# ${tag}"`);
  }

  console.log(`  ${cenas.length} cenas; ${JOGADAS} jogadas ao acaso; ${tagsVistas.size} tags diferentes`);
  if (chamadasPeloJogo.length) console.log(`  chamadas pelo jogo: ${chamadasPeloJogo.join(', ')}`);
  for (const [fim, vezes] of finais) console.log(`  final (${vezes}x): ${fim}`);
  return problemas;
}

// ---------- Principal ----------

const contrato = criarContrato(lerIdsDeMemoria());
const arquivos = fs.readdirSync(PASTA_NARRATIVA).filter((f) => f.endsWith('.ink')).sort();
let total = 0;
for (const arquivo of arquivos) {
  console.log(`\n${arquivo}`);
  const problemas = testarArquivo(arquivo, contrato);
  problemas.forEach((p) => console.log(`  PROBLEMA: ${p}`));
  total += problemas.length;
}
console.log(total ? `\n${total} problema(s) encontrado(s).` : '\nTudo certo.');
process.exit(total ? 1 : 0);

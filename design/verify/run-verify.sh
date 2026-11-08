#!/usr/bin/env bash
# Usage: run-verify.sh file-check|audit|geometry FILE [--only BOARD]... [--subset|--subset-names FILE.json] [--dumps FILE.json] [--overrides FILE.json]
# Injects design/ref data into the script because eval has no fs/require.
# geometry            print {hash, boards} (x, y, width, height of every node per top-level board) on stdout; compare two files with diff
# --subset            compare only token names present in the file (fixture runs)
# --subset-names FILE JSON array of variable names to compare exactly (missing ones fail)
# --dumps   use a {boardName: {tree}} JSON instead of design/ref/boards/*.json
# --overrides FILE  audit only: deliberate token deviations (default design/verify/overrides.json)
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec node - "$here" "$@" <<'JS'
const fs = require('fs');
const path = require('path');
const { spawnSync } = require('child_process');

const [, , here, mode, file, ...rest] = process.argv;
const die = (msg) => {
  console.log(JSON.stringify({ failures: [msg], counts: {} }, null, 2));
  process.exit(2);
};
if (!['file-check', 'audit', 'geometry'].includes(mode) || !file) {
  die('usage: run-verify.sh file-check|audit|geometry FILE [--only BOARD]... [--subset|--subset-names FILE.json] [--dumps FILE.json] [--overrides FILE.json]');
}
if (!fs.existsSync(file)) die(`file not found: ${file}`);

if (mode === 'geometry' && rest.length) die(`geometry takes no options, got: ${rest.join(' ')}`);

const only = [];
let subset = false;
let subsetNames = null;
let dumpsFile = null;
let overridesFile = path.join(here, 'overrides.json');
for (let i = 0; i < rest.length; i++) {
  if (rest[i] === '--only') only.push(rest[++i]);
  else if (rest[i] === '--subset') subset = true;
  else if (rest[i] === '--subset-names') subsetNames = JSON.parse(fs.readFileSync(rest[++i], 'utf8'));
  else if (rest[i] === '--dumps') dumpsFile = rest[++i];
  else if (rest[i] === '--overrides') overridesFile = rest[++i];
  else die(`unknown argument: ${rest[i]}`);
}

const ref = path.join(here, '..', 'ref');
const tokens = fs.readFileSync(path.join(ref, 'tokens.json'), 'utf8');
let prelude = `const TOKENS = ${tokens};\n`;
if (subsetNames) prelude += `const TOKEN_SUBSET = ${JSON.stringify(subsetNames)};\n`;
else if (subset) prelude += 'const TOKEN_SUBSET = true;\n';

const droppedKeys = ['id', 'x', 'y', 'w', 'h', 'layoutChild', 'radius', 'strokes', 'fills', 'shadows', 'opacity', 'text'];
const slimNode = (key, value) => {
  if (droppedKeys.includes(key)) return undefined;
  if (key === 'flex') return { dir: value.dir };
  return value;
};
if (mode === 'audit') {
  let dumps;
  if (dumpsFile) {
    dumps = JSON.parse(fs.readFileSync(dumpsFile, 'utf8'));
  } else {
    dumps = {};
    const dir = path.join(ref, 'boards');
    for (const name of fs.readdirSync(dir).sort()) {
      if (!name.endsWith('.json') || name.startsWith('_')) continue;
      const dump = JSON.parse(fs.readFileSync(path.join(dir, name), 'utf8'));
      dumps[dump.boardName] = { tree: dump.tree };
    }
  }
  const slim = JSON.stringify(dumps, slimNode);
  prelude += `const DUMPS = ${slim};\n`;
  prelude += `const ONLY = ${JSON.stringify(only)};\n`;
  const overrides = JSON.parse(fs.readFileSync(overridesFile, 'utf8'));
  if (overrides.version !== 1 || !Array.isArray(overrides.overrides) || (overrides.hitWrappers && !Array.isArray(overrides.hitWrappers))) die(`${overridesFile}: expected {"version": 1, "overrides": [...]}`);
  prelude += `const OVERRIDES = ${JSON.stringify(overrides)};\n`;
}

const body = fs.readFileSync(path.join(here, `${mode}.js`), 'utf8');
const run = spawnSync('openpencil', ['eval', file, '--stdin', '--json'], {
  input: prelude + body,
  encoding: 'utf8',
  maxBuffer: 256 * 1024 * 1024,
});
if (run.error) die(`could not run openpencil: ${run.error.message}`);
if (run.status !== 0) die(`openpencil eval failed (${run.status}): ${(run.stdout + run.stderr).trim()}`);

let result;
try {
  result = JSON.parse(run.stdout);
  if (typeof result === 'string') result = JSON.parse(result);
} catch (e) {
  die(`unparseable eval output: ${run.stdout.slice(0, 500)}`);
}
if (!result || !Array.isArray(result.failures)) die(`eval returned no failures list: ${run.stdout.slice(0, 500)}`);
if (mode === 'geometry') {
  const lines = [];
  for (const [board, nodes] of Object.entries(result.boards)) {
    const entries = Object.entries(nodes).map(([p, g]) => `   ${JSON.stringify(p)}: ${JSON.stringify(g)}`);
    lines.push(`  ${JSON.stringify(board)}: {\n${entries.join(',\n')}\n  }`);
  }
  const text = `{\n${lines.join(',\n')}\n}`;
  const hash = require('crypto').createHash('sha256').update(text).digest('hex').slice(0, 16);
  console.log(`{"hash": "${hash}", "boards": ${text}}`);
} else {
  console.log(JSON.stringify(result, null, 2));
  process.exitCode = result.failures.length ? 1 : 0;
}
JS

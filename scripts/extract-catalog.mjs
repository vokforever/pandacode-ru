#!/usr/bin/env node
/*
 * Extract a TypeScript locale catalog (the shape used by PR #176) into the
 * ru/ru.json shape: { ui, backend }.
 *
 * Usage:
 *   node scripts/extract-catalog.mjs path/to/ru.ts ru/ru.json
 *
 * The source file is expected to contain:
 *   export default { "English": "Русский", ... };
 *   export const backend = { "Error": "Ошибка", ... };
 */
import { readFileSync, writeFileSync } from 'node:fs';
import vm from 'node:vm';

const [input, output] = process.argv.slice(2);
if (!input || !output) {
  console.error('Usage: node scripts/extract-catalog.mjs <catalog.ts> <out.json>');
  process.exit(2);
}

const source = readFileSync(input, 'utf8')
  .replace(/^\/\/.*$/gm, '')
  .replace(/export default\s*\{/, 'exports.ui = {')
  .replace(/export const backend\s*=\s*\{/, 'exports.backend = {');

const sandbox = { exports: {} };
vm.runInNewContext(source, sandbox, { timeout: 10_000 });
const ui = sandbox.exports.ui ?? {};
const backend = sandbox.exports.backend ?? {};
if (!Object.keys(ui).length) {
  console.error('No UI catalog found. Expected "export default { ... }".');
  process.exit(1);
}

writeFileSync(output, `${JSON.stringify({ ui, backend }, null, 2)}\n`);
console.log(`${Object.keys(ui).length} UI strings, ${Object.keys(backend).length} backend strings -> ${output}`);

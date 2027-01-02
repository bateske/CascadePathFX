// Whether the page knows all scripts of the saloon, so that each gets its version and none can be an old one: node tools/tests/page.mjs
import assert from 'node:assert/strict';
import {existsSync, readFileSync} from 'node:fs';
import path from 'node:path';
import {fileURLToPath} from 'node:url';

const docs = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../docs'), page = readFileSync(path.join(docs, 'index.html'), 'utf8'), home = path.join(docs, 'arcade/saloon');
const known = new Set(page.match(/const scripts = '([^']+)'/)[1].split(' ')), used = new Set(), todo = ['main'];
while (todo.length) { const n = todo.pop(); if (used.has(n)) continue; used.add(n); const text = readFileSync(path.join(home, n + '.js'), 'utf8'); for (const [, f] of text.matchAll(/^(?:import|export)\b[^;]*?\bfrom\s*'(\.[^']+)\.js'/gm)) todo.push(path.posix.join(path.posix.dirname(n), f)); }
for (const n of used) assert(known.has(n), `index.html does not know ${n}.js`);
for (const n of known) assert(existsSync(path.join(home, n + '.js')), `index.html asks for ${n}.js, and there is none`);
const version = page.match(/window\.page = '([^']+)'/)[1]; assert.equal(page.match(/src="arcade\/saloon\/main\.js\?v=([^"]+)"/)[1], version, 'main.js has another version than the page');
console.log(`page: ok, ${used.size} scripts, version ${version}`);

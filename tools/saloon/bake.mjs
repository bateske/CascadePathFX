// Light the saloon once and for all: node tools/saloon/bake.mjs [paths per texel] [size of the map] [how much of the graphics card, 0.9 if nobody says] [corners]
// With `corners` only what is lit at its corners is done again, and the maps stay: enough when no board has moved.
import {mkdirSync, readFileSync, writeFileSync} from 'node:fs';
import {gzipSync} from 'node:zlib';
import path from 'node:path';
import {MeshoptEncoder} from '../../build/saloon/node_modules/meshoptimizer/index.js';
import {lab, ROOT} from './lab.mjs';

const only = process.argv.includes('corners'), [spp = 384, map = 2048, load = .9] = process.argv.slice(2).filter(a => a !== 'corners').map(Number), out = path.join(ROOT, 'docs/arcade/saloon/light'), corners = {}, maps = {};
mkdirSync(out, {recursive: true}); await MeshoptEncoder.ready; let total = 0, book;
const b = await lab({save(name, data) {
  if (name.startsWith('corner:')) corners[decodeURIComponent(name.slice(7))] = data;
  else if (name === 'light.json') book = JSON.parse(data);
  else { maps[name] = data; total += data.length; }
}});
try { await b.go(`tools/saloon/bake.html?spp=${spp}&map=${map}&load=${load}${only ? '&only=corners' : ''}`); await b.until('window.done === true', 1200000); } finally { await b.close(); }
// a graphics card that is busy elsewhere may drop the work halfway: then the light that is there stays
if ([...b.said].some(l => /peak NaN|CONTEXT_LOST/.test(l)) || !book || !Object.keys(corners).length) { console.error('the graphics card let go of it: nothing was written, try again'); process.exit(1); }
if (only) { const {map, spp, sun, peaks} = JSON.parse(readFileSync(path.join(out, 'light.json'), 'utf8')); Object.assign(book, {map, spp, sun, peaks}); }
for (const [name, data] of Object.entries(maps)) writeFileSync(path.join(out, name), data);
const blobs = []; let at = 0;
for (const [name, data] of Object.entries(corners)) { const c = book.corners[name], stride = c.kinds * 4, enc = MeshoptEncoder.encodeVertexBuffer(new Uint8Array(data), data.length / stride, stride); c.at = [at, enc.length]; blobs.push(enc); at += enc.length; }
const bin = Buffer.concat(blobs); writeFileSync(path.join(out, 'corners.bin'), bin); writeFileSync(path.join(out, 'light.json'), JSON.stringify(book, (k, x) => typeof x === 'number' && !Number.isInteger(x) ? +x.toPrecision(6) : x));
console.log('maps', (total / 1e6).toFixed(2), 'MB, corners', (gzipSync(bin).length / 1e6).toFixed(2), 'MB on the wire');

// Build the saloon: make every piece, lay the light map out and write docs/arcade/saloon/scene.*
//
//   npm install --prefix build/saloon three three-mesh-bvh meshoptimizer opentype.js esbuild
//   python tools/saloon/fetch.py && python tools/saloon/texture.py
//   node tools/saloon/build.mjs && node tools/saloon/bake.mjs
import {mkdirSync, readFileSync, writeFileSync} from 'node:fs';
import {gzipSync} from 'node:zlib';
import {MeshoptEncoder} from '../../build/saloon/node_modules/meshoptimizer/index.js';
import {THREE, Book, lathe, rnd, seed, solid, v} from './parts.mjs';
import materials from './materials.mjs';
import {outside, STREET} from './outside.mjs';
import {GLASS} from './lantern.mjs';
import {inside, BOTTLES, SCREEN, PLACES, WINDOWS, SILL, HIGH, LEFT, W, PARLOUR} from './inside.mjs';

const OUT = new URL('../../docs/arcade/saloon/', import.meta.url), MAP = 2048, GAP = 2;
await MeshoptEncoder.ready;
const b = new Book(materials); if (Object.keys(materials).length > 64) throw new Error('more than 64 materials');
Object.assign(b, {panes: [], glass: [], flames: [], bottles: [], nodes: {}, loose: new Set(), touch: {}});
b.nodes.doorL = new THREE.Matrix4().setPosition(-.640, 0, 4.744).toArray();
b.nodes.doorR = new THREE.Matrix4().setPosition(.640, 0, 4.744).toArray();
await outside(b); await inside(b);

// ---- one chunk for everything that moves, shows and is lit alike
const chunks = new Map();
for (const p of b.parts) {
  const key = [p.node === 'shade' ? 'shade' : p.atlas, p.node, p.when || (p.dry ? 'dry' : ''), p.kind].join(' ');
  if (!chunks.has(key)) chunks.set(key, {key, node: p.node, atlas: p.atlas || 'out', when: p.when || (p.dry ? 'dry' : ''), kind: p.kind, parts: []});
  chunks.get(key).parts.push(p);
}

// ---- the light map: every board is one strip, packed tightest first
function pack(atlas) {
  const all = b.parts.filter(p => p.kind === 'L' && p.atlas === atlas && p.node !== 'shade');
  const fit = D => {
    const R = all.map(p => ({p, w: Math.ceil(p.size[0] * D * p.lm) + 1 + GAP * 2, h: Math.ceil(p.size[1] * D * p.lm) + 1 + GAP * 2}));
    for (const r of R) if (r.w > MAP) { r.w = MAP; }
    R.sort((p, q) => q.h - p.h || q.w - p.w);
    let sky = [[0, 0, MAP]]; // x, y, width
    for (const r of R) {
      let best = null;
      for (let i = 0; i < sky.length; i++) { const x = sky[i][0]; if (x + r.w > MAP) break; let y = 0, k = i, left = r.w; while (left > 0) { y = Math.max(y, sky[k][1]); left -= sky[k][2]; k++; } if (y + r.h <= MAP && (!best || y < best.y)) best = {x, y}; }
      if (!best) return null;
      r.x = best.x; r.y = best.y; const next = [], x1 = best.x + r.w;
      for (const [x, y, w] of sky) { if (x + w <= best.x || x >= x1) next.push([x, y, w]); else { if (x < best.x) next.push([x, y, best.x - x]); if (x + w > x1) next.push([x1, y, x + w - x1]); } }
      next.push([best.x, best.y + r.h, r.w]); next.sort((p, q) => p[0] - q[0]);
      sky = []; for (const s of next) { const l = sky.at(-1); if (l && l[1] === s[1] && l[0] + l[2] === s[0]) l[2] += s[2]; else sky.push(s); }
    }
    return R;
  };
  let lo = 10, hi = 700, best; for (let i = 0; i < 11; i++) { const m = (lo + hi) / 2, r = fit(m); if (r) { best = r; lo = m; } else hi = m; }
  let used = 0;
  for (const r of best) { const sx = Math.min(lo * r.p.lm, (MAP - GAP * 2 - 1) / r.p.size[0]), sy = lo * r.p.lm; used += r.w * r.h; r.p.uv2 = r.p.chart.map((c, i) => (i & 1 ? r.y + GAP + .5 + c * sy : r.x + GAP + .5 + c * sx) / MAP); }
  console.log(`${atlas}: ${all.length} strips, ${lo.toFixed(0)} texels a metre, ${(used / MAP / MAP * 100).toFixed(0)}% full`);
}
pack('out'); pack('in');

// ---- bytes
const oct = (x, y, z) => { const s = 1 / (Math.abs(x) + Math.abs(y) + Math.abs(z)); let a = x * s, c = y * s; if (z < 0) [a, c] = [(1 - Math.abs(c)) * (a < 0 ? -1 : 1), (1 - Math.abs(a)) * (c < 0 ? -1 : 1)]; return [Math.round(a * 32767), Math.round(c * 32767)]; };
const blobs = []; let at = 0; const put = bytes => { const here = at; blobs.push(bytes); at += bytes.length; const pad = (4 - at % 4) % 4; if (pad) { blobs.push(new Uint8Array(pad)); at += pad; } return [here, bytes.length]; };
const u8 = a => new Uint8Array(a.buffer, a.byteOffset, a.byteLength);
function write(name, c) {
  const n = c.parts.reduce((s, p) => s + p.pos.length / 3, 0), m = c.parts.reduce((s, p) => s + p.idx.length, 0);
  const lo = [1e9, 1e9, 1e9], hi = [-1e9, -1e9, -1e9]; for (const p of c.parts) for (let i = 0; i < p.pos.length; i++) { lo[i % 3] = Math.min(lo[i % 3], p.pos[i]); hi[i % 3] = Math.max(hi[i % 3], p.pos[i]); }
  const size = Math.max(hi[0] - lo[0], hi[1] - lo[1], hi[2] - lo[2]);
  const P = new Uint16Array(n * 4), N = new Int16Array(n * 2), U = new Uint16Array(n * 2), L = c.kind === 'L' ? new Uint16Array(n * 2) : null, I = new Uint32Array(m);
  let k = 0, e = 0;
  for (const p of c.parts) {
    let u0 = 1e9, v0 = 1e9; for (let i = 0; i < p.uv.length; i += 2) { u0 = Math.min(u0, p.uv[i]); v0 = Math.min(v0, p.uv[i + 1]); } u0 = Math.floor(u0); v0 = Math.floor(v0);
    for (const i of p.idx) I[e++] = i + k;
    for (let i = 0; i < p.pos.length / 3; i++, k++) {
      for (let j = 0; j < 3; j++) P[k * 4 + j] = Math.round((p.pos[i * 3 + j] - lo[j]) / size * 65535);
      P[k * 4 + 3] = p.m | Math.min(15, Math.round((p.wear?.[i] || 0) * 15)) << 6 | Math.min(63, Math.round(p.tint * 31)) << 10; // material, wear, tint
      N.set(oct(p.nor[i * 3], p.nor[i * 3 + 1], p.nor[i * 3 + 2]), k * 2);
      U[k * 2] = Math.min(65535, Math.round((p.uv[i * 2] - u0) / 16 * 65535)); U[k * 2 + 1] = Math.min(65535, Math.round((p.uv[i * 2 + 1] - v0) / 16 * 65535));
      if (L) { L[k * 2] = Math.round(p.uv2[i * 2] * 65535); L[k * 2 + 1] = Math.round(p.uv2[i * 2 + 1] * 65535); }
    }
  }
  const [map, unique] = MeshoptEncoder.reorderMesh(I, true, true), re = (a, w) => { const r = new a.constructor(unique * w); for (let i = 0; i < n; i++) if (map[i] !== 0xffffffff) for (let j = 0; j < w; j++) r[map[i] * w + j] = a[i * w + j]; return r; };
  const enc = (a, w) => put(MeshoptEncoder.encodeVertexBuffer(u8(re(a, w)), unique, w * 2));
  return {name, node: c.node, ...(b.loose.has(c.node) ? {loose: true} : {}), atlas: c.atlas, when: c.when, kind: c.kind, verts: unique, count: m, low: lo.map(x => +x.toFixed(5)), size: +size.toFixed(5), I: put(MeshoptEncoder.encodeIndexBuffer(u8(I), m, 4)), P: enc(P, 4), N: enc(N, 2), U: enc(U, 2), ...(L ? {L: enc(L, 2)} : {})};
}
const list = [...chunks.values()].map(c => write(c.key, c));
seed(3);
const shapes = BOTTLES.map((prof, i) => { const t = new Book(materials); lathe(t, prof, {mat: 'whisky', seg: i === 4 ? 20 : 22, tint: 1}); return write('bottle' + i, {node: 'bottle', atlas: 'in', when: '', kind: 'V', parts: t.parts.map(p => ({...p, uv: p.uv.map(x => Math.max(0, x))}))}); });
{ const t = new Book(materials); lathe(t, GLASS, {mat: 'whisky', seg: 48, tint: 1}); for (const p of t.parts) p.uv = p.uv.map(x => Math.max(0, x)); shapes.push(write('globe', {node: 'globe', atlas: 'out', when: '', kind: 'V', parts: t.parts})); }
{ const t = new Book(materials); for (const g of b.clear) solid(t, g, {node: 'boy', atlas: 'in', mat: 'whisky', uvs: true, tint: 1}); for (const p of t.parts) p.uv = p.uv.map(() => 0); shapes.push(write('case', {node: 'boy', atlas: 'in', when: '', kind: 'V', parts: t.parts})); } // the handheld's clear case

const means = JSON.parse(readFileSync(new URL('means.json', OUT)));
const round = x => Array.isArray(x) ? x.map(round) : typeof x === 'number' ? +x.toFixed(5) : x && typeof x === 'object' ? Object.fromEntries(Object.entries(x).map(([k, y]) => [k, round(y)])) : x;
const table = Object.entries(materials).map(([name, {to, ...m}]) => { if (to) m.tint = to.map((c, i) => c / Math.max(means[m.layer][i], .004)); return {name, ...m, layer: means.layers.indexOf(m.layer), mean: means[m.layer].map((c, i) => c * m.tint[i])}; });
mkdirSync(OUT, {recursive: true});
const bin = Buffer.concat(blobs); writeFileSync(new URL('scene.bin', OUT), bin);
writeFileSync(new URL('scene.json', OUT), JSON.stringify(round({layers: means.layers, materials: table, chunks: list, shapes, nodes: b.nodes, panes: b.panes, glass: b.glass, flames: b.flames, bottles: b.bottles, keys: b.keys, touch: b.touch, screen: SCREEN, places: Object.fromEntries(Object.entries(PLACES).map(([k, p]) => [k, p.toArray()])), windows: WINDOWS.map(([z, w, x = LEFT]) => ({x, z, w, y: SILL, h: HIGH})), front: STREET, corners: {...PARLOUR, left: LEFT, right: W}})));
for (const c of [...list, ...shapes]) console.log(c.name.padEnd(24), String(c.verts).padStart(7), 'points', String(c.count / 3).padStart(7), 'triangles');
console.log('total', list.reduce((s, c) => s + c.count / 3, 0), 'triangles,', (bin.length / 1e6).toFixed(2), 'MB,', (gzipSync(bin).length / 1e6).toFixed(2), 'MB on the wire');

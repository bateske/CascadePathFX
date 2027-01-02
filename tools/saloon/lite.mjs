// The building as a phone gets it: node tools/saloon/lite.mjs [millimetres, 1.7 if nobody says]
// Seven hundred thousand triangles are more than a phone has room for, and on its screen most of them are smaller than a
// dot. This takes away every corner that can go without anything moving further than so much, looks at the light that is
// baked into the corners as well, and writes docs/arcade/saloon/lite/scene.* and lite/light/*. Run it after build.mjs and bake.mjs.
import {mkdirSync, readFileSync, writeFileSync} from 'node:fs';
import {gzipSync} from 'node:zlib';
import {MeshoptDecoder, MeshoptEncoder, MeshoptSimplifier} from '../../build/saloon/node_modules/meshoptimizer/index.js';

const FROM = new URL('../../docs/arcade/saloon/', import.meta.url), OUT = new URL('lite/', FROM), MM = +(process.argv[2] || 1.7) / 1000;
await Promise.all([MeshoptDecoder.ready, MeshoptEncoder.ready, MeshoptSimplifier.ready]);
const book = JSON.parse(readFileSync(new URL('scene.json', FROM))), bin = readFileSync(new URL('scene.bin', FROM)), light = JSON.parse(readFileSync(new URL('light/light.json', FROM))), spots = readFileSync(new URL('light/corners.bin', FROM));

// What bends in somebody's hand or is pressed down needs its points, and how deep the snow lies is read from its rows
const WHOLE = c => ['poster', 'white', 'black'].includes(c.node) || c.when === 'snow';
// What is held before the eyes or stands right before them is looked at from closer by. The houses and lanterns of the street never are
const near = c => c.node === 'boy' ? .25 : ['a', 'b', 'stick', 'bell', 'mug', 'candle'].includes(c.node) ? .4 : /^door/.test(c.node || '') ? .5 : c.when === 'wood' || c.when === 'gold' ? .6 : c.node === 'sign' ? .8 : /^(lamp|globe)/.test(c.node || '') ? 1.3 : c.atlas === 'out' ? 1.6 : 1;

const blobs = [], lit = []; let at = 0, lat = 0;
const put = bytes => { const here = at; blobs.push(bytes); at += bytes.length; const pad = (4 - at % 4) % 4; if (pad) { blobs.push(new Uint8Array(pad)); at += pad; } return [here, bytes.length]; };
const u8 = a => new Uint8Array(a.buffer, a.byteOffset, a.byteLength), read = (from, n, stride, [o, size]) => { const d = new Uint8Array(n * stride); MeshoptDecoder.decodeVertexBuffer(d, n, stride, from.subarray(o, o + size)); return d; };
const pick = (a, w, map, n) => { const r = new a.constructor(n * w); for (let i = 0; i < map.length; i++) if (map[i] !== 0xffffffff) for (let j = 0; j < w; j++) r[map[i] * w + j] = a[i * w + j]; return r; };
const unoct = (a, b) => { let x = a / 32767, y = b / 32767, z = 1 - Math.abs(x) - Math.abs(y); if (z < 0) [x, y] = [(1 - Math.abs(y)) * (x < 0 ? -1 : 1), (1 - Math.abs(x)) * (y < 0 ? -1 : 1)]; const l = Math.hypot(x, y, z) || 1; return [x / l, y / l, z / l]; };

function thin(c) {
  const wide = c.verts > 65535 ? 4 : 2, raw = new Uint8Array(c.count * wide); MeshoptDecoder.decodeIndexBuffer(raw, c.count, wide, bin.subarray(c.I[0], c.I[0] + c.I[1]));
  let I = Uint32Array.from(wide === 4 ? new Uint32Array(raw.buffer) : new Uint16Array(raw.buffer)); const P = new Uint16Array(read(bin, c.verts, 8, c.P).buffer), N = new Int16Array(read(bin, c.verts, 4, c.N).buffer), U = new Uint16Array(read(bin, c.verts, 4, c.U).buffer), L = c.L ? new Uint16Array(read(bin, c.verts, 4, c.L).buffer) : null;
  const q = light.corners[c.name], kinds = q?.kinds || 0, C = q ? read(spots, c.verts, kinds * 4, q.at) : null, k = c.size / 65535;
  if (!WHOLE(c)) {
    // everything that may not jump when a corner goes, in metres: a slope, the place in the scan and in the light map, how worn it is and its tone, and the light that is baked into the corner
    const pos = new Float32Array(c.verts * 3), dims = 3 + 2 + 2 + (L ? 2 : 0) + Math.min(kinds, 5) * 3, A = new Float32Array(c.verts * dims), weights = [.0100, .0100, .0100, .010, .010, .015, .015, ...(L ? [.6, .6] : []), ...Array(Math.min(kinds, 5) * 3).fill(.012)];
    for (let i = 0; i < c.verts; i++) { for (let j = 0; j < 3; j++) pos[i * 3 + j] = P[i * 4 + j] * k; A.set(unoct(N[i * 2], N[i * 2 + 1]), i * dims); let o = i * dims + 3; A[o++] = U[i * 2] / 65535 * 16; A[o++] = U[i * 2 + 1] / 65535 * 16; A[o++] = (P[i * 4 + 3] >> 6 & 15) / 15; A[o++] = (P[i * 4 + 3] >> 10) / 31; if (L) { A[o++] = L[i * 2] / 65535; A[o++] = L[i * 2 + 1] / 65535; } for (let j = 0; j < Math.min(kinds, 5); j++) for (let e = 0; e < 3; e++) A[o++] = C[(i * kinds + j) * 4 + e] / 255; }
    [I] = MeshoptSimplifier.simplifyWithAttributes(I, pos, 3, A, dims, weights, null, 3, MM * near(c), ['ErrorAbsolute', 'PreserveFolds']);
  }
  const m = I.length, [map, n] = MeshoptEncoder.reorderMesh(I, true, true), enc = (a, w, size) => put(MeshoptEncoder.encodeVertexBuffer(u8(pick(a, w, map, n)), n, size));
  if (q) { const e = MeshoptEncoder.encodeVertexBuffer(pick(C, kinds * 4, map, n), n, kinds * 4); q.at = [lat, e.length]; lit.push(e); lat += e.length; }
  const index = n > 65535 ? I : Uint16Array.from(I); return {...c, verts: n, count: m, I: put(MeshoptEncoder.encodeIndexBuffer(u8(index), m, n > 65535 ? 4 : 2)), P: enc(P, 4, 8), N: enc(N, 2, 4), U: enc(U, 2, 4), ...(L ? {L: enc(L, 2, 4)} : {})};
}

const weight = list => list.reduce((s, c) => s + c.verts * (16 + (c.L ? 4 : 0) + (light.corners[c.name]?.kinds || 0) * 4) + c.count * (c.verts > 65535 ? 4 : 2), 0), all = [...book.chunks, ...book.shapes], before = [all.reduce((s, c) => s + c.count / 3, 0), weight(all)];
const chunks = book.chunks.map(thin), shapes = book.shapes.map(thin);
for (const [i, c] of [...chunks, ...shapes].entries()) if (all[i].count > 6000) console.log(c.name.padEnd(24), String(all[i].count / 3).padStart(7), '->', String(c.count / 3).padStart(7), 'triangles', String(all[i].verts).padStart(7), '->', String(c.verts).padStart(7), 'points');
mkdirSync(new URL('light/', OUT), {recursive: true}); const big = Buffer.concat(blobs), dots = Buffer.concat(lit);
writeFileSync(new URL('scene.bin', OUT), big); writeFileSync(new URL('scene.json', OUT), JSON.stringify({...book, chunks, shapes})); writeFileSync(new URL('light/corners.bin', OUT), dots); writeFileSync(new URL('light/light.json', OUT), JSON.stringify({...light, map: light.map / 4}));
const now = [...chunks, ...shapes]; console.log(`${before[0]} -> ${now.reduce((s, c) => s + c.count / 3, 0)} triangles, ${(before[1] / 2 ** 20).toFixed(1)} -> ${(weight(now) / 2 ** 20).toFixed(1)} MiB on the card, ${(gzipSync(big).length / 1e6).toFixed(2)} + ${(gzipSync(dots).length / 1e6).toFixed(2)} MB on the wire`);

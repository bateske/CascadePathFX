// The street front: siding, timbers, sign, swing doors, lanterns, windows, a wheel, and the snow
// that settles on them. Metres. The porch is y = 0, the wall stands at z = 4.8, the street is +z.
import {readFileSync} from 'node:fs';
import {MeshoptSimplifier} from '../../build/saloon/node_modules/meshoptimizer/index.js';
import {lantern, FLAME} from './lantern.mjs';
import {band, knocked, THREE, v, rnd, seed, board, planks, slab, solid, lathe, pipe, ball, at, screw, line, curve, inset, letters, place} from './parts.mjs';
const X = v(1, 0, 0), Y = v(0, 1, 0), Z = v(0, 0, 1), F = 4.8, PI = Math.PI, out = {atlas: 'out'};
const HW_ = 5.5, WY = 1.20, WH = 1.45, SIGN = [0, 2.955, F + .30], BIG = 3.3; // window sill and height; where the sign stands and how much larger than drawn

export function gltf(name) {
  const dir = new URL('../../build/scans/' + name + '/', import.meta.url), g = JSON.parse(readFileSync(new URL(name + '.gltf', dir))), bin = readFileSync(new URL(g.buffers[0].uri, dir));
  const read = i => { const a = g.accessors[i], w = g.bufferViews[a.bufferView], n = {SCALAR: 1, VEC2: 2, VEC3: 3, VEC4: 4}[a.type], A = {5123: Uint16Array, 5125: Uint32Array, 5126: Float32Array}[a.componentType], s = (w.byteOffset || 0) + (a.byteOffset || 0); return new A(bin.buffer.slice(bin.byteOffset + s, bin.byteOffset + s + a.count * n * A.BYTES_PER_ELEMENT)); };
  return g.meshes.map(m => { const p = m.primitives[0], q = new THREE.BufferGeometry(); q.setAttribute('position', new THREE.BufferAttribute(read(p.attributes.POSITION), 3)); q.setAttribute('normal', new THREE.BufferAttribute(read(p.attributes.NORMAL), 3)); q.setAttribute('uv', new THREE.BufferAttribute(read(p.attributes.TEXCOORD_0), 2)); q.setIndex(new THREE.BufferAttribute(Uint32Array.from(read(p.indices)), 1)); return q; });
}
export async function thin(g, share, err = .01) { // fewer triangles, same shape
  await MeshoptSimplifier.ready;
  const p = g.attributes.position.array, extra = new Float32Array(p.length / 3 * 5);
  for (let i = 0; i < p.length / 3; i++) { extra.set(g.attributes.normal.array.subarray(i * 3, i * 3 + 3), i * 5); extra.set(g.attributes.uv.array.subarray(i * 2, i * 2 + 2), i * 5 + 3); }
  const [idx] = MeshoptSimplifier.simplifyWithAttributes(new Uint32Array(g.index.array), p, 3, extra, 5, [.5, .5, .5, .3, .3], null, Math.floor(g.index.count * share / 3) * 3, err);
  const map = new Map(), pos = [], nor = [], uv = [], out = [];
  for (const i of idx) { if (!map.has(i)) { map.set(i, pos.length / 3); pos.push(...p.subarray(i * 3, i * 3 + 3)); nor.push(...g.attributes.normal.array.subarray(i * 3, i * 3 + 3)); uv.push(...g.attributes.uv.array.subarray(i * 2, i * 2 + 2)); } out.push(map.get(i)); }
  const q = new THREE.BufferGeometry(); q.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); q.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3)); q.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); q.setIndex(out); return q;
}

// A sash window in a frame. M puts x to the right, y up and z towards the viewer, with the origin at the middle of the sill.
export function sash(b, M, {w, h, cols = 3, rows = 4, depth = .10, mat = 'timber', casing = .15, atlas, kind, lm = 1, sillOut = .07, node}) {
  const x = X.clone().transformDirection(M), y = Y.clone().transformDirection(M), z = Z.clone().transformDirection(M), P = (a, c, d) => v(a, c, d).applyMatrix4(M), o = {mat, atlas, lm, node};
  for (const s of [-1, 1]) {
    board(b, {...o, len: h + .02, wid: casing, thk: .045, at: P(s * (w / 2 + casing / 2), h / 2, .045), along: y, face: z, r: .006});
    board(b, {...o, len: h, wid: depth, thk: .02, at: P(s * w / 2, h / 2, .02 - depth / 2), along: y, face: x.clone().multiplyScalar(-s), caps: false});
  }
  board(b, {...o, len: w + casing * 2 + .10, wid: casing, thk: .055, at: P(0, h + casing / 2, .055), along: x, face: z, r: .006});
  board(b, {...o, len: w + casing * 2 + .16, wid: .11, thk: .035, at: P(0, h + casing + .035, .035), along: x, face: y, r: .008});
  board(b, {...o, len: w + casing * 2 + .14, wid: .12 + sillOut, thk: .05, at: P(0, 0, sillOut / 2), along: x, face: y, r: .01, closed: true});
  board(b, {...o, len: w + casing * 2 + .02, wid: .10, thk: .03, at: P(0, -.10, .03), along: x, face: z, r: .006});
  board(b, {...o, len: w, wid: depth, thk: .02, at: P(0, h, .02 - depth / 2), along: x, face: y.clone().negate(), caps: false});
  const half = h / 2, bar = .024;
  for (const [y0, dz] of [[0, -.035], [half, -.07]]) { // the lower sash runs in front
    const s = {...o, mat, thk: .035, r: .004, closed: true, warp: .0004, lm: lm * 1.2};
    for (const q of [-1, 1]) board(b, {...s, len: half, wid: .05, at: P(q * (w / 2 - .025), y0 + half / 2, dz), along: y, face: z});
    for (const [c, k] of [[y0 + .032, .064], [y0 + half - .02, .04]]) board(b, {...s, len: w - .10, wid: k, at: P(0, c, dz), along: x, face: z});
    for (let i = 1; i < cols; i++) board(b, {...s, len: half - .10, wid: bar, thk: .024, at: P(-w / 2 + .05 + (w - .1) * i / cols, y0 + half / 2 + .01, dz - .005), along: y, face: z, caps: false});
    for (let i = 1; i < rows / 2; i++) board(b, {...s, len: w - .10, wid: bar, thk: .024, at: P(0, y0 + .064 + (half - .104) * i * 2 / rows, dz - .005), along: x, face: z, caps: false});
    b.panes.push({kind, corner: P(-w / 2 + .04, y0 + .05, dz - .018).toArray(), right: x.clone().multiplyScalar(w - .08).toArray(), up: y.clone().multiplyScalar(half - .08).toArray(), whole: P(-w / 2, 0, dz - .018).toArray(), size: [w, h], from: [.04, y0 + .05]});
  }
}

export function tree(h) { const p = []; const n = 5; for (let i = 0; i < n; i++) { const y = h * (.12 + .88 * i / n), w = h * .26 * (1 - i / n) + .004; p.push([w * (i ? .55 : 1), y + (i ? .004 : 0)], [w * 1.0, y]); } const r = [[.006, 0], [.006, h * .12], ...p.map(q => q), [0, h]]; return [...r, ...r.slice(0, -1).reverse().map(q => [-q[0], q[1]])]; }
export const OX = [[-.68, .40], [-.64, .31], [-.56, .33], [-.47, .36], [-.44, .22], [-.44, 0], [-.35, 0], [-.35, .20], [-.29, .28], [.20, .30], [.28, .22], [.27, 0], [.35, 0], [.39, .20], [.44, .34], [.48, .12], [.515, .12], [.50, .52], [.44, .64], [.10, .61], [-.12, .64], [-.34, .73], [-.44, .66], [-.51, .62], [-.55, .72], [-.63, .79], [-.59, .64], [-.67, .52]];
export const MAN = [[-.17, 0], [-.08, 0], [0, .32], [.08, 0], [.17, 0], [.09, .36], [.10, .60], [.16, .42], [.20, .45], [.13, .70], [.05, .76], [.06, .81], [.16, .83], [.16, .87], [.08, .88], [.06, 1], [-.06, 1], [-.08, .88], [-.16, .87], [-.16, .83], [-.06, .81], [-.05, .76], [-.12, .70], [-.23, .48], [-.19, .44], [-.09, .58], [-.08, .36]];
export const WOMAN = [[-.24, 0], [.24, 0], [.11, .46], [.15, .40], [.18, .44], [.11, .70], [.05, .75], [.10, .80], [.11, .92], [.05, 1], [-.05, 1], [-.10, .92], [-.12, .80], [-.04, .75], [-.11, .70], [-.18, .44], [-.15, .40], [-.11, .46]];

function sign(b) {
  b.nodes.sign = at(...SIGN).toArray(); const S = at(0, 0, 0, 0, 0, 0, BIG), out = {atlas: 'out', node: 'sign', scale: 1 / BIG}, o = {...out, matrix: S, lm: 3.0}, cy = -.824, R = 1.479, a0 = Math.atan2(.42 - cy, .80);
  const edge = line([-.80, .045], [.80, .045], [.80, .25], [.80, .285, .035, -PI / 2, -3 * PI / 2, 8], [.80, .42], [0, cy, R, a0, PI - a0, 44], [-.80, .42], [-.80, .285, .035, PI / 2, -PI / 2, 8], [-.80, .25]);
  // sun and frost have opened the wood along its grain: from the ends inwards, and in the middle
  const old = knocked(edge, {step: .010, much: 1.6, deep: .0034, seed: 23}), split = (p, side, y, l, w) => { // side -1: the left end
    const X0 = side * .80, i0 = p.findIndex((q, i) => { const n = p[(i + 1) % p.length]; return Math.abs(q[0] - X0) < .008 && Math.abs(n[0] - X0) < .008 && (q[1] - y) * (n[1] - y) <= 0; }); if (i0 < 0) throw new Error('no edge to split at ' + y);
    const way = p[(i0 + 1) % p.length][1] > p[i0][1] ? 1 : -1, n = 9, lip = q => Array.from({length: n}, (_, i) => { const t = i / n; return [X0 - side * l * t, y + .0035 * Math.sin(t * 9 + y * 90) * t - .003 * t * t + q * w * (1 - t) ** .7]; }); let a = i0, c = (i0 + 1) % p.length; while (Math.abs(p[a][1] - y) < w * 1.4) a = (a + p.length - 1) % p.length; while (Math.abs(p[c][1] - y) < w * 1.4) c = (c + 1) % p.length;
    const rest = []; for (let i = c; ; i = (i + 1) % p.length) { rest.push(p[i]); if (i === a) break; } return [...rest, ...lip(-way), [X0 - side * l, y + .0035 * Math.sin(9 + y * 90) - .003], ...lip(way).reverse()];
  };
  const SPLITS = [[-1, .118, .255, .0036], [-1, .372, .130, .0026], [1, .176, .185, .0032], [1, .092, .085, .0022], [1, .392, .215, .0030]], cut_ = SPLITS.reduce((p, q) => split(p, ...q), old);
  const shake = (x, y, l, w) => { const up = [], down = []; for (let i = 0; i <= 12; i++) { const t = i / 12, k = Math.sin(PI * t) ** .8 * w, c = .0028 * Math.sin(t * 7 + x * 40) + .0012 * Math.sin(t * 19); up.push([x + l * t, y + c + k]); if (i && i < 12) down.unshift([x + l * t, y + c - k * .8]); } return [...up, ...down]; };
  slab(b, {...o, outline: cut_, holes: [shake(-.50, .4505, .30, .0016), shake(.30, .4350, .20, .0014), shake(-.40, .0735, .26, .0015), shake(.36, .222, .17, .0016)], thk: .036, r: .0028, mat: 'signboard', back: true, wear: 1, reach: .020, dents: {step: .5, much: 0}});
  // the painted line has worn off where the edge has, and wherever the wood is open
  const line_ = knocked(edge, {step: .012, much: 0}); band(b, {...out, outline: line_, from: .016, to: .025, mat: 'gilt', wear: .8, matrix: S.clone().multiply(at(0, 0, .0012)), gone: (x, y) => SPLITS.some(([s, h, l, w]) => x * s > .70 && Math.abs(y - h) < .011) || Math.sin(x * 61 + y * 97) + Math.sin(x * 23 - y * 41 + 2) > 1.62});
  board(b, {...out, wear: 1, scale: 1, mat: 'crimson', len: 1.64 * BIG, wid: .16, thk: .20, at: v(0, .05, .085), along: X, face: Z, closed: true, r: .016, lm: 1.2});
  for (const x of [-.76, -.57, -.38, -.19, 0, .19, .38, .57, .76]) lathe(b, [[0, .026], [.018, .023], [.031, .012], [.036, 0]], {...out, scale: 1, mat: 'iron', matrix: at(x * BIG, .05, .085, PI / 2), seg: 18});
  const put = (l, x, y, rot, thk, mat, z = .022) => slab(b, {...out, wear: .8, kind: 'V', outline: l.outline, holes: l.holes, thk, r: Math.min(.0045, thk * .4), mat, matrix: S.clone().multiply(at(x, y, z, 0, 0, rot)), sharp: .8});
  { const word = letters('CASCADE', .185, .004), Rb = 1.69, c = .388 - Rb, k = 1.30 / word.width; for (const l of word) { const t = l.x * k / Rb; put(l, Math.sin(t) * Rb, c + Math.cos(t) * Rb, -t, .022, 'gilt'); } }
  slab(b, {...o, outline: line([-.015, .052, .325, 0, PI, 40]), thk: .008, r: .002, mat: 'cream', wear: .9, dents: {step: .008, much: 1.4, deep: .003, seed: 9}, matrix: S.clone().multiply(at(0, 0, .007)), lm: 3.6});
  { const word = letters('PATH', .115, .002), Rb = .95, c = .218 - Rb; for (const l of word) { const t = l.x / Rb; put(l, -.015 + Math.sin(t) * Rb, c + Math.cos(t) * Rb, -t, .010, 'redletter', .017); } }
  for (const l of letters('FX', .125, .004)) put(l, .575 + l.x, .092, 0, .020, 'gilt');
  for (const [x, h] of [[-.655, .15], [-.565, .19], [-.475, .135]]) put({outline: tree(h), holes: []}, x, .066, 0, .006, 'leaf', .006);
  const cut = (shape, x, k, holes = []) => put({outline: shape.map(p => [p[0] * k, p[1] * k]), holes: holes.map(h => h.map(p => [p[0] * k, p[1] * k]))}, x, .058, 0, .004, 'soot', .0115);
  cut(MAN, -.285, .092); cut(OX, -.198, .088); cut(OX, -.094, .088);
  const kW = .10, wx = .035, r = (a, c, d, e) => [[a, c], [d, c], [d, e], [a, e]];
  cut([[-.52, .40], [.52, .40], [.56, .52], [.62, 1.0], [.31, .93], [0, .91], [-.31, .93], [-.62, 1.0], [-.56, .52]], wx, kW, [[[-.50, .57], [-.21, .57], [-.21, .85], [-.55, .90]], r(-.16, .57, .16, .84), [[.21, .57], [.50, .57], [.55, .90], [.21, .85]]]);
  for (const s of [-1, 1]) { const w = (a, q) => line([s * .34, .23, a, 0, 2 * PI * (1 - 1 / 22), 21]); put({outline: w(.23).map(p => [p[0] * kW, p[1] * kW]), holes: [w(.185).map(p => [p[0] * kW, p[1] * kW])]}, wx, .058, 0, .004, 'soot', .0119); for (let i = 0; i < 4; i++) { const a = i * PI / 4, c = Math.cos(a), d = Math.sin(a), q = .018; cut([[s * .34 - c * .2 - d * q, .23 - d * .2 + c * q], [s * .34 - c * .2 + d * q, .23 - d * .2 - c * q], [s * .34 + c * .2 + d * q, .23 + d * .2 - c * q], [s * .34 + c * .2 - d * q, .23 + d * .2 + c * q]], wx, kW); } }
  cut(WOMAN, .145, .088); cut(WOMAN, .190, .072); cut(MAN, .226, .060); cut(WOMAN, .260, .048);
  for (const s of [-1, 1]) for (const y of [.55, 1.45]) board(b, {atlas: 'out', mat: 'iron', len: .12, wid: .08, thk: .30, at: v(s * .85, SIGN[1] + y, F + .28), along: Y, face: Z}); // what holds it
  return edge;
}

// One leaf. s = 1 hangs on the left, s = -1 on the right. The hinge is the origin.
const TOP = [[0, 1.966], [.075, 1.968], [.115, 1.995], [.155, 2.040], [.215, 2.058], [.285, 2.045], [.335, 2.012], [.385, 2.010], [.46, 2.048], [.545, 2.080], [.63, 2.090]];
const LOW = [[.63, .705], [.56, .712], [.49, .742], [.43, .762], [.37, .752], [.32, .725], [.27, .715], [.20, .738], [.14, .752], [.075, .728], [0, .720]];
function leaf(b, s) {
  const node = s > 0 ? 'doorL' : 'doorR', o = {...out, node, lm: 1.7, wear: .85}, dents = {step: .012, much: 1.2, deep: .0030, seed: s + 3}, t = .036, m = p => s > 0 ? p : p.map(q => [-q[0], q[1]]).reverse(), Zt = t / 2, w = .63, st = .098;
  slab(b, {...o, dents, mat: 'stain', outline: m([[0, 1.865], [w, 1.865], ...curve(TOP, 40).reverse()]), thk: t, r: .005, back: true, matrix: at(0, 0, Zt)});
  slab(b, {...o, dents, mat: 'stain', outline: m([...curve(LOW, 40).reverse(), [w, .905], [0, .905]]), thk: t, r: .005, back: true, matrix: at(0, 0, Zt)});
  for (const x of [st / 2, w - st / 2]) board(b, {...o, mat: 'stain', len: .958, wid: st - .002, thk: t, at: v(s * x, 1.385, Zt), along: Y, face: Z, closed: true, r: .004, caps: false, warp: .0006});
  const x0 = st, x1 = w - st, mid = s * (x0 + x1) / 2, il = x1 - x0;
  for (const [y, k] of [[1.853, 1], [.917, 1]]) board(b, {...o, mat: 'stain', len: il, wid: .024, thk: t + .010, at: v(mid, y, Zt + .005), along: X, face: Z, closed: true, r: .006, caps: false, tint: .85});
  for (const x of [x0 + .010, x1 - .010]) board(b, {...o, mat: 'stain', len: .93, wid: .020, thk: t + .010, at: v(s * x, 1.385, Zt + .005), along: Y, face: Z, closed: true, r: .006, caps: false, tint: .85});
  const n = 28; for (let i = 0; i < n; i++) { const y = .945 + (1.825 - .945) * i / (n - 1), a = .62 + rnd(-.03, .03); board(b, {...o, mat: 'stain', len: il - .03, wid: .043, thk: .008, at: v(mid, y, .004), along: X, face: v(0, Math.sin(a), Math.cos(a)), closed: true, r: .003, caps: false, wear: 0, warp: .0008, tint: rnd(.78, 1.12), lm: 1.3}); }
  const P = at(mid, 1.42, Zt + .021);
  slab(b, {...o, mat: 'plate', outline: line([-.187, -.073], [.187, -.073], [.187, .073], [-.187, .073]).map(p => p), thk: .013, r: .004, back: true, matrix: P, lm: 2.5});
  for (const [x, y] of [[-.172, -.058], [.172, -.058], [.172, .058], [-.172, .058]]) lathe(b, [[0, .004], [.004, .0035], [.0065, 0]], {...o, mat: 'iron', matrix: P.clone().multiply(at(x, y, 0, PI / 2)), seg: 12});
  const word = letters(s > 0 ? 'PRESS' : 'START', .068, .001), k = Math.min(1, .31 / word.width);
  for (const l of word) slab(b, {...o, kind: 'V', mat: 'soot', outline: l.outline, holes: l.holes, thk: .003, r: .0008, matrix: P.clone().multiply(at(l.x * k, -.034, .0018, 0, 0, 0, v(k, 1, 1)))});
  for (const y of [1.735, 1.0]) {
    slab(b, {...o, mat: 'brass', outline: line([.006, y - .062], [.052, y - .062], [.058, y - .056], [.058, y + .056], [.052, y + .062], [.006, y + .062]).map(p => [s * p[0], p[1]]), thk: .003, r: .001, matrix: at(0, 0, Zt + .003), kind: 'V'});
    for (const d of [-.042, 0, .042]) screw(b, at(s * .036, y + d, Zt + .003), .0055, {...o, mat: 'brass'});
  }
}

export const STREET = [-2.6, 2.6].map(x => ({x, y: WY, w: 1.36, h: WH})); // the windows beside the door

export async function outside(b) {
  seed(11);
  const wins = STREET.map(w => w.x), HW = 5.5, holes = [[HW - .93, -1, HW + .93, 2.75], ...wins.map(c => [HW + c - .84, WY - .068, HW + c + .84, WY + WH + .07])];
  // lap siding: weathered above, painted below, upright boards at the foot
  planks(b, {...out, mat: 'siding', at: v(-HW, 1.32, F), w: 2 * HW, h: 4.7, wid: .187, along: X, face: Z, joint: 2.6, lap: .020, thk: .022, r: .005, holes: holes.map(q => [q[0], q[1] - 1.32, q[2], q[3] - 1.32]), warp: .004});
  planks(b, {...out, mat: 'navy', at: v(-HW, .37, F), w: 2 * HW, h: .95, wid: .19, along: X, face: Z, joint: 2.8, lap: .020, thk: .022, r: .005, holes: holes.map(q => [q[0], q[1] - .37, q[2], q[3] - .37]), warp: .004});
  for (const s of [-1, 1]) planks(b, {...out, mat: 'navy', w: .37, h: HW - .94, wid: .115, along: Y, face: Z, thk: .02, r: .004, warp: .001, at: v(s > 0 ? HW : -.94, 0, F + .012)});
  for (const s of [-1, 1]) board(b, {...out, mat: 'timber', len: 5.72, wid: .17, thk: .05, at: v(s * (HW - .02), 2.98, F + .020), along: Y, face: Z, r: .007, warp: .002});
  // the timbers round the door
  for (const s of [-1, 1]) {
    board(b, {...out, wear: .9, mat: 'timber', len: 2.66, wid: .295, thk: .16, at: v(s * .797, 1.33, F + .125), along: Y, face: Z, r: .012, lm: 1.5, warp: .004, tint: 1});
    board(b, {...out, mat: 'timber', len: 2.6, wid: .20, thk: .14, at: v(s * .83, 4.12, F + .10), along: Y, face: Z, r: .012, warp: .004, tint: .8});
    board(b, {...out, mat: 'timber', len: 2.66, wid: .33, thk: .02, at: v(s * .65, 1.33, F - .04), along: Y, face: v(-s, 0, 0), r: .006, tint: .85, caps: false});
    for (const [x, y] of [[-.05, 2.35], [.06, 1.30], [-.04, .35]]) lathe(b, [[0, .010], [.009, .009], [.015, .004], [.017, 0]], {...out, mat: 'iron', matrix: at(s * .797 + x, y, F + .125, PI / 2), seg: 14});
    for (const y of [1.735, 1.0]) { // the fixed half of the hinge
      lathe(b, [[0, .078], [.006, .076], [.011, .070, 1], [.011, .024, 1], [.0095, .023], [.0095, -.023], [.011, -.024, 1], [.011, -.070, 1], [.006, -.076], [0, -.078]], {...out, mat: 'brass', matrix: at(s * .640, y, F - .056), seg: 16});
      slab(b, {...out, kind: 'V', mat: 'brass', outline: line([-.024, -.066], [.024, -.066], [.024, .066], [-.024, .066]), thk: .003, r: .001, matrix: at(s * .6485, y, F - .038, 0, -s * PI / 2)});
      for (const d of [-.045, 0, .045]) screw(b, at(s * .645, y + d, F - .030, 0, -s * PI / 2), .005, {...out, mat: 'brass'});
    }
  }
  board(b, {...out, wear: 1, mat: 'timber', len: 1.93, wid: .185, thk: .24, at: v(0, 2.745, F + .215), along: X, face: Z, r: .014, closed: true, lm: 1.6, warp: .005, tint: .95});
  board(b, {...out, mat: 'timber', len: 1.32, wid: .34, thk: .02, at: v(0, 2.655, F - .04), along: X, face: v(0, -1, 0), tint: .8, caps: false});
  planks(b, {...out, mat: 'siding', at: v(-.72, 2.84, F + .01), w: 1.44, h: 2.4, wid: .187, along: X, face: Z, lap: .02, thk: .02, r: .005});
  const edge = sign(b);
  leaf(b, 1); leaf(b, -1);

  b.wear = .7; for (const c of wins) sash(b, at(c, WY, F + .01), {w: 1.36, h: WH, cols: 2, rows: 4, atlas: 'out', kind: 'street', casing: .17, sillOut: .10}); delete b.wear;

  // lanterns, each on an iron arm that somebody was proud of
  for (const [i, s] of [-1, 1].entries()) {
    const x = s * 1.345, y = 2.70, z = F + .47, K = 1.12, name = 'lamp' + i;
    b.nodes[name] = at(x, y, z, 0, s * .10, 0).toArray(); lantern(b, name, K, {...out});
    b.glass.push({node: name, k: K, out: true}); b.flames.push({at: [x, y + FLAME * K, z], size: 0, out: true});
    board(b, {...out, mat: 'iron', len: .40, wid: .10, thk: .018, at: v(x, 2.64, F + .050), along: Y, face: Z, r: .005, closed: true, lm: 1.4});
    for (const q of [2.50, 2.78]) lathe(b, [[0, .013], [.012, .011], [.019, 0]], {...out, mat: 'iron', matrix: at(x, q, F + .050, PI / 2), seg: 14});
    const S = (py, pz) => v(x, 2.64 + py, F + pz), curl = Array.from({length: 26}, (_, j) => { const t = j / 25, a = PI * .5 - t * 7.6, r = .098 * (1 - t * .80); return S(.030 + Math.sin(a) * r, .47 + .098 * 0 + Math.cos(a) * r); });
    pipe(b, [S(-.02, .05), S(.05, .12), S(.11, .24), S(.128, .37), ...curl], .019, {...out, mat: 'iron', seg: 12, step: .014, shape: t => 1.25 - .55 * t});
    pipe(b, [S(-.13, .05), S(-.11, .13), S(-.03, .20), S(.06, .215), S(.082, .17), S(.050, .135), S(.022, .155)], .013, {...out, mat: 'iron', seg: 10, step: .012, shape: t => 1.2 - .5 * t});
    pipe(b, Array.from({length: 18}, (_, j) => { const a = j / 18 * 2 * PI; return v(x + Math.cos(a) * .024, 2.690 + Math.sin(a) * .042, F + .47 + .004 * Math.sin(a)); }), .008, {...out, mat: 'iron', loop: true, seg: 8, steps: 26});
  }

  { // the wheel against the wall
    const W = at(-2.42, .665, F + .245, -.13, .05, .4), o = {...out, mat: 'timber'}, R = .655;
    const ring = (r, n) => line([0, 0, r, 0, 2 * PI * (1 - 1 / n), n - 1]);
    slab(b, {...o, kind: 'V', outline: ring(R - .012, 72), holes: [ring(R - .080, 72)], thk: .058, r: .006, back: true, matrix: W.clone().multiply(at(0, 0, .029))});
    lathe(b, [[R - .013, -.032, 1], [R, -.032, 1], [R, .032, 1], [R - .013, .032, 1]], {...out, mat: 'iron', matrix: W.clone().multiply(at(0, 0, 0, PI / 2)), seg: 72});
    lathe(b, [[0, .115], [.040, .112], [.052, .105, 1], [.060, .070], [.088, .045], [.094, 0], [.088, -.045], [.060, -.07], [0, -.10]], {...o, matrix: W.clone().multiply(at(0, 0, 0, PI / 2)), seg: 28});
    for (const y of [.078, .042]) lathe(b, [[.066 + (.078 - y) * .6, y - .008, 1], [.072 + (.078 - y) * .6, y - .008, 1], [.070 + (.078 - y) * .6, y + .008, 1], [.06, y + .009, 1]], {...out, mat: 'iron', matrix: W.clone().multiply(at(0, 0, 0, PI / 2)), seg: 28});
    lathe(b, [[0, .012], [.018, .010], [.024, 0], [.026, -.01]], {...out, mat: 'iron', matrix: W.clone().multiply(at(0, 0, .115, PI / 2)), seg: 18});
    for (let i = 0; i < 12; i++) lathe(b, [[.021, .06], [.024, .14], [.020, .30], [.017, .46], [.020, R - .075]], {...o, tint: rnd(.8, 1.15), matrix: W.clone().multiply(at(0, 0, 0, 0, 0, i * PI / 6)), seg: 10});
  }

  planks(b, {...out, mat: 'porch', at: v(-HW - .1, 0, F - .1), w: 6.6, h: 2 * HW + .2, wid: .20, along: Z, face: Y, joint: 0, thk: .03, r: .006, gap: .007, uneven: .0015, warp: .003, lm: .75});

  { // straw that the wind has swept against the wall
    const pos = [], nor = [], uv = [], idx = [];
    for (let i = 0; i < 1100; i++) {
      const side = rnd() < .62, x = side ? -2.35 + (rnd() + rnd() - 1) * 1.5 : rnd() < .5 ? rnd(1.0, 4.2) : rnd(-4.2, -1.0), z = F + .06 + rnd() ** 2.2 * (side ? .55 : .28), l = rnd(.05, .17), a = rnd(2 * PI), up = rnd() < .25 ? rnd(.1, .5) : rnd(0, .08), wd = rnd(.0011, .0024);
      const d = v(Math.cos(a) * Math.cos(up), Math.sin(up), Math.sin(a) * Math.cos(up)), y = .004 + (side ? rnd() * rnd() * .06 * Math.max(0, 1 - (z - F) * 2) : 0), c = v(-d.z, 0, d.x).normalize(), k = pos.length / 3, bend = rnd(-.02, .02);
      for (let j = 0; j <= 3; j++) { const t = j / 3 - .5, p = v(x, y, z).addScaledVector(d, t * l).addScaledVector(c, bend * (1 - 4 * t * t)); p.y = Math.max(p.y, .003); for (const q of [-1, 1]) { pos.push(p.x + c.x * wd * q, p.y, p.z + c.z * wd * q); nor.push(c.x * q * .5, .85, c.z * q * .5); uv.push(j / 3 * l, q * wd); } }
      for (let j = 0; j < 3; j++) { const e = k + j * 2; idx.push(e, e + 2, e + 1, e + 1, e + 2, e + 3); }
    }
    b.add({...out, mat: 'straw', tint: 1, pos, nor, uv, idx, kind: 'V', dry: true});
  }

  // Beams over the porch. They stand behind the visitor and only their shadows are seen.
  for (const x of [2.35, 3.15, 4.0, 4.9, 5.8]) solid(b, new THREE.BoxGeometry(.15, .16, 4.4), {node: 'shade', mat: 'soot', matrix: at(x, 3.95, F + 2.4)});
  solid(b, new THREE.BoxGeometry(5, .16, .15), {node: 'shade', mat: 'soot', matrix: at(4.6, 3.8, F + 4.4)});
  solid(b, new THREE.BoxGeometry(.16, 4, .16), {node: 'shade', mat: 'soot', matrix: at(3.3, 1.9, F + 4.4)});
  snow(b, edge);
}

// ---- snow, only there when it snows
function cap(b, pts, wide, high, o = {}) { // a soft roll of snow along a line, lying across `over`
  const n = Math.max(3, Math.round(pts.reduce((s, p, i) => i ? s + p.distanceTo(pts[i - 1]) : 0, 0) / (o.step || .022))), c = new THREE.CatmullRomCurve3(pts, false, 'centripetal'), q = c.getSpacedPoints(n), m = 8, over = (o.over || Z).clone().normalize();
  const pos = [], uv = [], idx = [], f1 = rnd(9), f2 = rnd(9);
  for (let i = 0; i <= n; i++) {
    const s = i * (o.step || .022), end = Math.min(1, Math.min(i, n - i) / 2.2), k = Math.sqrt(end) * (1 + .22 * Math.sin(s * 17 + f1) + .16 * Math.sin(s * 41 + f2) + .10 * Math.sin(s * 93)), e = 1 + .10 * Math.sin(s * 29 + f2) + .07 * Math.sin(s * 67 + f1);
    for (let j = 0; j <= m; j++) { const a = PI * j / m, y = Math.sin(a) ** .75 * high * k - .004 - (j === 0 || j === m ? high * .22 * end : 0); const p = q[i].clone().addScaledVector(over, -Math.cos(a) * wide * .54 * e * (.5 + .5 * end)); pos.push(p.x, p.y + y, p.z); uv.push(s, j / m * wide); }
  }
  for (let i = 0; i < n; i++) for (let j = 0; j < m; j++) { const a = i * (m + 1) + j; idx.push(a, a + m + 1, a + 1, a + 1, a + m + 1, a + m + 2); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals();
  const up = g.attributes.normal; let sum = 0; for (let i = 0; i < up.count; i++) sum += up.getY(i); if (sum < 0) { g.setIndex(idx.map((_, i) => idx[i - i % 3 + 2 - i % 3])); g.computeVertexNormals(); }
  solid(b, g, {...out, mat: 'snow', when: 'snow', tint: 1, ...o});
  b.parts.at(-1).when = 'snow';
}
function snow(b, edge) {
  seed(77);
  const S = (x, y, z) => v(x, y, z), top = edge.filter(p => p[1] > .419).map(p => S(p[0] * BIG, p[1] * BIG, -.055)).sort((p, q) => p.x - q.x);
  cap(b, top, .17, .085, {node: 'sign', step: .04}); cap(b, [S(-2.68, .125, .02), S(0, .125, .02), S(2.68, .125, .02)], .14, .045, {node: 'sign', step: .04}); cap(b, [S(-.955, 2.838, F + .10), S(0, 2.838, F + .10), S(.955, 2.838, F + .10)], .25, .030);
  for (const s of [1, -1]) {
    const node = s > 0 ? 'doorL' : 'doorR'; cap(b, curve(TOP, 30).map(p => S(s * p[0], p[1], 0)), .046, .020, {node});
    cap(b, [S(s * .13, 1.494, .044), S(s * .5, 1.494, .044)], .02, .008, {node, step: .012});
    const name = s < 0 ? 'lamp0' : 'lamp1', K = 1.12, dome = prof => { lathe(b, prof.map(([r, y]) => [r * K, y * K]), {...out, node: name, mat: 'snow', tint: 1, matrix: at(.004 * K, -.40 * K, 0, .035, 0, .075).multiply(at(0, .40 * K, 0)), seg: 40}); b.parts.at(-1).when = 'snow'; };
    dome([[.110, -.340], [.120, -.318], [.160, -.322], [.215, -.334], [.262, -.358], [.292, -.398], [.300, -.428]]); dome([[.104, -.262], [.096, -.226], [.070, -.196], [.036, -.182], [0, -.178]]);
    cap(b, [S(s * 1.345, 2.775, F + .24), S(s * 1.345, 2.792, F + .37), S(s * 1.345, 2.785, F + .47)], .040, .026, {step: .012, over: X});
  }
  for (const c of [-2.6, 2.6]) {
    cap(b, [S(c - .92, WY, F + .08), S(c, WY, F + .08), S(c + .92, WY, F + .08)], .17, .055);
    cap(b, [S(c - .92, WY + WH + .205, F + .05), S(c + .92, WY + WH + .205, F + .05)], .11, .05);
    for (const y of [WY + WH / 2 + .02, WY + .085]) cap(b, [S(c - .62, y, F - .018), S(c + .62, y, F - .018)], .045, .026);
    for (const y of [WY + .092 + (WH / 2 - .104) / 2, WY + WH / 2 + .080 + (WH / 2 - .104) / 2]) cap(b, [S(c - .62, y, F - .03), S(c + .62, y, F - .03)], .03, .018);
  }
  { // on the wheel
    const W = at(-2.42, .665, F + .245, -.13, .05, 0), rim = (r, a, z) => { const p = []; for (let i = 0; i <= 26; i++) { const t = a + (z - a) * i / 26; p.push(S(Math.cos(t) * r, Math.sin(t) * r, 0).applyMatrix4(W)); } return p; };
    cap(b, rim(.655, .45, PI - .30), .072, .032); cap(b, rim(.578, PI + .55, 2 * PI - .55), .062, .024);
    for (let i = 0; i < 12; i++) { const a = i * PI / 6 + .4; if (Math.abs(Math.cos(a)) < .35) continue; const p = r => S(Math.cos(a) * r, Math.sin(a) * r + .017, 0).applyMatrix4(W); cap(b, [p(.10), p(.57)], .040, .017); }
  }
  { // drifts over the porch, with the way to the door trodden down
    const nx = 170, nz = 96, x0 = -HW_ - .1, z0 = F - .02, w = 2 * HW_ + .2, d = 6.2, pos = [], uv = [], idx = [];
    const n2 = (x, z) => Math.sin(x * 2.1 + 1.3 * Math.sin(z * 1.7)) * .5 + Math.sin(x * 5.3 - z * 3.1) * .25 + Math.sin(x * 11.7 + z * 9.1) * .12 + Math.sin(x * 23 - z * 17) * .06;
    const steps = []; for (let i = 0; i < 13; i++) steps.push([(i % 2 ? .13 : -.13) + rnd(-.03, .03), F + .35 + i * .42 + rnd(-.04, .04), rnd(-.15, .15)]);
    const H = (x, z) => {
      const wall = Math.max(0, z - F), side = THREE.MathUtils.smoothstep(Math.abs(x), .62, 1.25), post = Math.exp(-((Math.abs(x) - 1.0) ** 2) / .10);
      let h = .035 + side * (.05 + .20 * Math.exp(-wall / .42) + .10 * Math.exp(-wall / 1.6)) + .13 * post * Math.exp(-wall / .30) + .022 * n2(x, z) * (.35 + side);
      h *= THREE.MathUtils.lerp(.55 + .45 * THREE.MathUtils.smoothstep(wall, .1, 1.2), 1, side);
      for (const [a, c, t] of steps) { const u = (x - a) * Math.cos(t) - (z - c) * Math.sin(t), q = (x - a) * Math.sin(t) + (z - c) * Math.cos(t), r = Math.hypot(u / .058, q / .15); h -= .030 * THREE.MathUtils.smoothstep(1.15 - r, 0, .35) - .010 * Math.exp(-((r - 1.25) ** 2) / .03); }
      if (Math.abs(x) < .66 && z < F + .12) h -= .06 * (1 - THREE.MathUtils.smoothstep(z, F - .02, F + .12));
      return h;
    };
    const rem = t => t * t * .75 + t * .25; // finer by the wall
    for (let j = 0; j <= nz; j++) for (let i = 0; i <= nx; i++) { const x = x0 + w * i / nx, z = z0 + d * rem(j / nz); pos.push(x, H(x, z), z); uv.push(x, z); }
    for (let j = 0; j < nz; j++) for (let i = 0; i < nx; i++) { const a = j * (nx + 1) + i; idx.push(a, a + nx + 1, a + 1, a + 1, a + nx + 1, a + nx + 2); }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals();
    solid(b, g, {...out, mat: 'snow', tint: 1}); b.parts.at(-1).when = 'snow';
  }
}

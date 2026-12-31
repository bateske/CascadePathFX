// The machine once more, for whoever has played every song without a fault: not gilded boards, but one lump of gold
// as large as a wardrobe, that somebody has worked on until it was roughly the same machine.
//
// It is described as a distance (how far from here to the metal), so the pieces run into one another like something
// that was never put together. Three things take turns on it: here it is simply the machine, smooth and with soft
// edges, there somebody has left broad flat cuts, and in between the lump is still as it came out of the river. Then a
// skin is drawn over it and thinned to what the eye can tell.
import {createHash} from 'node:crypto';
import {existsSync, mkdirSync, readFileSync, writeFileSync} from 'node:fs';
import {MeshoptSimplifier} from '../../build/saloon/node_modules/meshoptimizer/index.js';

const {min, max, abs, sqrt, floor, hypot} = Math, sat = x => max(0, min(1, x)), step = (a, b, x) => { const t = sat((x - a) / (b - a)); return t * t * (3 - 2 * t); };
const join = (a, b, k) => { const h = max(k - abs(a - b), 0) / k; return min(a, b) - h * h * k * .25; }, cutOut = (a, b, k) => -join(-a, b, k); // b is taken out of a
const both = (a, b, k) => -join(-a, -b, k); // where one and the other are, with the edge between them worn round
const SOFT = .009, box = (x, y, z, x0, x1, y0, y1, z0, z1, r = min(SOFT, (x1 - x0) * .48, (y1 - y0) * .48, (z1 - z0) * .48)) => { const a = max(x0 - x, x - x1) + r, b = max(y0 - y, y - y1) + r, c = max(z0 - z, z - z1) + r, m = max(a, b, c); return (m <= 0 ? m : hypot(max(a, 0), max(b, 0), max(c, 0))) - r; };
const egg = (x, y, z, X, Y, Z, a, b, c) => { const p = (x - X) / a, q = (y - Y) / b, r = (z - Z) / c, k = hypot(p, q, r); return k < 1e-6 ? -min(a, b, c) : k * (k - 1) / hypot(p / a, q / b, r / c); };
const polygon = P => (x, y) => { let d = 1e9, s = 1; for (let i = 0, j = P.length - 1; i < P.length; j = i++) { const [ax, ay] = P[i], [bx, by] = P[j], ex = bx - ax, ey = by - ay, wx = x - ax, wy = y - ay, t = sat((wx * ex + wy * ey) / (ex * ex + ey * ey)), qx = wx - ex * t, qy = wy - ey * t; d = min(d, qx * qx + qy * qy); const a = y >= ay, b = y < by, c = ex * wy > ey * wx; if (a && b && c || !a && !b && !c) s = -s; } return s * sqrt(d); };

const chance = (x, y, z, n) => { let h = Math.imul(x, 374761393) ^ Math.imul(y, 668265263) ^ Math.imul(z, 2147483647 - 1640531527) ^ Math.imul(n, 1274126177); h = Math.imul(h ^ h >>> 13, 1274126177); h = Math.imul(h ^ h >>> 16, 2246822519); return ((h ^ h >>> 15) >>> 0) / 4294967296; };
function noise(x, y, z, n) {
  const X = floor(x), Y = floor(y), Z = floor(z); let a = x - X, b = y - Y, c = z - Z; a = a * a * (3 - 2 * a); b = b * b * (3 - 2 * b); c = c * c * (3 - 2 * c); const l = (p, q, t) => p + (q - p) * t, h = (i, j, k) => chance(X + i, Y + j, Z + k, n);
  return l(l(l(h(0, 0, 0), h(1, 0, 0), a), l(h(0, 1, 0), h(1, 1, 0), a), b), l(l(h(0, 0, 1), h(1, 0, 1), a), l(h(0, 1, 1), h(1, 1, 1), a), b), c);
}
// how far to the nearest of many points thrown about at random, and to the next one (squared, in cells)
const near = [0, 0]; function cells(x, y, z, n) {
  const X = floor(x), Y = floor(y), Z = floor(z); let a = 9, b = 9;
  for (let i = -1; i < 2; i++) for (let j = -1; j < 2; j++) for (let k = -1; k < 2; k++) { const p = X + i + .1 + .8 * chance(X + i, Y + j, Z + k, n) - x, q = Y + j + .1 + .8 * chance(X + i, Y + j, Z + k, n + 1) - y, r = Z + k + .1 + .8 * chance(X + i, Y + j, Z + k, n + 2) - z, d = p * p + q * q + r * r; if (d < a) { b = a; a = d; } else if (d < b) b = d; }
  near[0] = a; near[1] = b; return near;
}

// the same without the creases: every point near by has its say
function soft(x, y, z, n) {
  const X = floor(x), Y = floor(y), Z = floor(z); let s = 0; for (let i = -1; i < 2; i++) for (let j = -1; j < 2; j++) for (let k = -1; k < 2; k++) { const p = X + i + .1 + .8 * chance(X + i, Y + j, Z + k, n) - x, q = Y + j + .1 + .8 * chance(X + i, Y + j, Z + k, n + 1) - y, r = Z + k + .1 + .8 * chance(X + i, Y + j, Z + k, n + 2) - z; s += Math.exp(-9 * (p * p + q * q + r * r)); } return -Math.log(s) / 9 + .12;
}

// ---- the machine, with the measures of cabinet() in inside.mjs
const HEAD = 1.850, SAG = .050, RAD = (.446 ** 2 + SAG ** 2) / (2 * SAG);
export function nugget({side, places, rear, front}) {
  const along = [front.z - rear.z, front.y - rear.y], l = hypot(...along), over = (y, z) => ((z - rear.z) * -along[1] + (y - rear.y) * along[0]) / l; // how high over the deck
  const flank = polygon(side), core = polygon([[-.70, 0], [.283, 0], [.283, .80], [.302, .8287], [.0366, .999], [.044, 1.0], [.044, 1.60], [-.70, 1.60]]);
  const arch = x => HEAD - RAD + sqrt(RAD * RAD - x * x), spots = Object.values(places);
  // lumps that were too good to be cut away: middle, half size
  const LUMPS = [[-.485, .035, .20, .105, .075, .12], [.500, .045, .235, .090, .085, .10], [.47, .02, -.30, .13, .10, .20], [-.49, .03, -.25, .11, .12, .20], [-.03, .010, .285, .16, .040, .042], [-.150, 1.893, -.020, .180, .042, .105], [.105, 1.900, .000, .125, .050, .095], [.290, 1.868, -.03, .13, .045, .11], [-.345, 1.866, -.01, .11, .040, .10], [.492, 1.862, .010, .060, .052, .095], [-.490, 1.868, .000, .066, .046, .10], [-.498, .52, -.10, .040, .20, .16], [.500, .38, -.02, .038, .15, .17], [.498, 1.34, -.16, .034, .16, .15], [-.497, 1.44, -.20, .036, .12, .13], [-.520, .795, .285, .030, .055, .060], [.523, .785, .280, .030, .058, .065]];
  let raw = 0, cutting = 0;
  const shape = (x, y, z) => {
    const s = abs(x), up = over(y, z);
    let d = both(core(z, y), s - .470, .02);
    for (const e of [-1, 1]) d = cutOut(d, box(x, y, z, e * .213 - .170, e * .213 + .170, .150, .690, .264, 1), .022); // two panels below
    d = join(d, box(x, y, z, -.466, .466, .820, .8425, .2955, .318), .005);
    d = join(d, box(x, y, z, -.476, .476, .992, 1.090, -.02, .046), .012); d = join(d, box(x, y, z, -.474, .474, 1.084, 1.112, -.02, .083), .010);
    d = join(d, box(s, y, z, .4115, .472, 1.09, 1.59, -.05, .059), .012);
    d = join(d, both(flank(z, y), abs(s - .4845) - .0205, .022), .016);
    d = join(d, box(x, y, z, -.531, .531, .755, .831, .20, .344), .014);
    d = join(d, box(x, y, z, -.488, .488, 0, .062, .2, .297), .020);
    // where the picture tube sits: the edge is slanted, one long cut on each side
    { const deep = .55 * max(0, z - .046), a = s - .403 - deep, b = abs(y - 1.340) - .2195 - deep; d = cutOut(d, max(max(a, b), -(z + .13)), .014); }
    // the head
    d = join(d, box(x, y, z, -.516, .516, 1.575, 1.617, -.40, .142), .014);
    { const top = arch(min(s, .446)), roof = both(max(y - top - .034, 1.6 - y), max(s - .47, max(-.198 - z, z - .102)), .018); d = join(d, roof, .012); d = join(d, box(s, y, z, .446, .505, 1.60, 1.852, -.194, .107), .014); d = join(d, box(s, y, z, .432, .517, 1.846, 1.877, -.20, .118), .012);
      d = cutOut(d, max(max(s - .4320 - .4 * max(0, z - .078), 1.6275 - y), max(y - top + .0130, .066 - z)), .010); }
    for (const [X, Y, Z, a, b, c] of LUMPS) { const q = abs(x - X) - a; if (q < .08) d = join(d, egg(x, y, z, X, Y, Z, a, b, c), .055); }
    if (d > .075 || d < -.055) { raw = cutting = 0; return d; }
    // Which of the three it is here. What a hand touches, and what stands round the picture and the name, is smooth
    const calm = max(step(.080, .030, abs(up)) * step(.470, .45, s) * step(.02, .06, z), step(.055, .03, abs(y - .793)) * step(.26, .30, z) * step(.47, .36, s), step(.475, .455, s) * step(-.03, .02, z) * step(1.09, 1.12, y) * step(1.872, 1.850, y));
    const w = noise(x * 5 + 3, y * 5, z * 5, 7) - .5, patch = noise(x * 2.1 + 7.3, y * 1.9 + 1.7, z * 2.3 + 4.1, 23), other = noise(x * 2.6 + 1.1, y * 2.3 + 8.9, z * 2.4 + 5.5, 29);
    const foot = step(.26, .03, y + .10 * (patch - .5)), roof_ = step(1.868, 1.895, y), panel = step(.31, .28, z) * step(.17, .21, y) * step(.67, .63, y) * step(.37, .33, s) * step(.045, .08, s) * step(.2, .24, z), wall = step(.470, .492, s) * step(.36, .54, patch), ends = step(.40, .50, s) * step(.70, .74, y) * step(.86, .83, y) * step(.24, .28, z);
    raw = max(foot, roof_, panel * (x < 0 ? 1 : 0), wall, ends) * (1 - .96 * calm); cutting = sat(max(panel * (x > 0 ? 1 : 0), step(.44, .56, other), .9 * step(.99, 1.01, y) * step(1.095, 1.08, y) * step(.47, .45, s)) * (1 - raw) * (1 - .85 * calm));
    // the river's work: large round swellings that have grown into one another
    let bump = 0; if (raw > .01) { const big = soft(x * 6.2 + w, y * 5.4 + w * .8, z * 6.2 - w, 11), small = soft(x * 14 + w, y * 13, z * 14, 31); bump = raw * (.046 * (.50 - big) + .0085 * (.5 - small) + .012 * w); }
    // the chisel: few cuts, broad and shallow; and the whole of it a little out of true, as things are that were never measured
    let hollow = .0034 * (noise(x * 4.2, y * 4.2, z * 4.2, 19) - .5) * (1 - raw) * (1 - .6 * calm); if (cutting > .01) hollow += cutting * .0165 * (cells(x * 10.5 + w, y * 7 + 4, z * 7, 71)[0] - .24);
    const deck = step(.030, .012, abs(up)) * step(.462, .45, s) * step(.03, .06, z); if (deck > 0) hollow = hollow * (1 - deck) + deck * .0012 * noise(x * 7, y * 5, z * 5, 37) * (1 - spots.reduce((m, p) => max(m, 1 - step(.060, .10, hypot(x - p.x, y - p.y, z - p.z))), 0)); // the iron plates of the controls lie on something flat
    return d - bump + (deck > 0 ? hollow : -hollow);
  };
  shape.kind = (x, y, z) => { shape(x, y, z); return 1 + raw - cutting; }; return shape;
}

// ---- the skin: one point in every cell the surface goes through, then only as many as it takes
export async function skin(shape, {low, high, cell = .0078, most = 38000, seen = () => true}) {
  await MeshoptSimplifier.ready; const N = [0, 1, 2].map(i => Math.ceil((high[i] - low[i]) / cell) + 1), [X, Y, Z] = N, D = new Float32Array(X * Y * Z).fill(1), at = (i, j, k) => i + X * (j + Y * k), S = 6;
  for (let k = 0; k < Z; k += S) for (let j = 0; j < Y; j += S) for (let i = 0; i < X; i += S) {
    const half = S * cell / 2, d = shape(low[0] + i * cell + half, low[1] + j * cell + half, low[2] + k * cell + half), far = abs(d) > S * cell * .87 + .045;
    for (let c = k; c < min(Z, k + S); c++) for (let b = j; b < min(Y, j + S); b++) for (let a = i; a < min(X, i + S); a++) D[at(a, b, c)] = far ? d : shape(low[0] + a * cell, low[1] + b * cell, low[2] + c * cell);
  }
  const id = new Int32Array(X * Y * Z).fill(-1), P = [], I = [];
  for (let k = 0; k < Z - 1; k++) for (let j = 0; j < Y - 1; j++) for (let i = 0; i < X - 1; i++) {
    let n = 0, x = 0, y = 0, z = 0, mask = 0; for (let c = 0; c < 8; c++) if (D[at(i + (c & 1), j + (c >> 1 & 1), k + (c >> 2))] < 0) mask |= 1 << c; if (!mask || mask === 255) continue;
    for (let c = 0; c < 8; c++) for (const e of [1, 2, 4]) if (!(c & e) && (mask >> c & 1) !== (mask >> (c | e) & 1)) { const f = c | e, p = D[at(i + (c & 1), j + (c >> 1 & 1), k + (c >> 2))], q = D[at(i + (f & 1), j + (f >> 1 & 1), k + (f >> 2))], t = p / (p - q); x += (c & 1) + (e === 1 ? t : 0); y += (c >> 1 & 1) + (e === 2 ? t : 0); z += (c >> 2) + (e === 4 ? t : 0); n++; }
    id[at(i, j, k)] = P.length / 3; P.push(low[0] + (i + x / n) * cell, low[1] + (j + y / n) * cell, low[2] + (k + z / n) * cell);
  }
  for (let k = 1; k < Z - 1; k++) for (let j = 1; j < Y - 1; j++) for (let i = 1; i < X - 1; i++) { const d = D[at(i, j, k)] < 0; for (const [e, u, w] of [[[1, 0, 0], [0, 1, 0], [0, 0, 1]], [[0, 1, 0], [0, 0, 1], [1, 0, 0]], [[0, 0, 1], [1, 0, 0], [0, 1, 0]]]) if (d !== D[at(i + e[0], j + e[1], k + e[2])] < 0) { const q = (a, b) => id[at(i - u[0] * a - w[0] * b, j - u[1] * a - w[1] * b, k - u[2] * a - w[2] * b)], a = q(0, 0), b = q(1, 0), c = q(1, 1), f = q(0, 1); if (d) I.push(a, b, c, a, c, f); else I.push(a, c, b, a, f, c); } }
  const pos = new Float32Array(P), nor = new Float32Array(P.length), slope = (x, y, z, e = .0042) => { const a = shape(x + e, y, z) - shape(x - e, y, z), b = shape(x, y + e, z) - shape(x, y - e, z), c = shape(x, y, z + e) - shape(x, y, z - e), n = hypot(a, b, c) || 1; return [a / n, b / n, c / n]; };
  for (let i = 0; i < pos.length; i += 3) nor.set(slope(pos[i], pos[i + 1], pos[i + 2]), i);
  let idx = []; for (let i = 0; i < I.length; i += 3) { const m = [0, 1, 2].map(q => (pos[I[i] * 3 + q] + pos[I[i + 1] * 3 + q] + pos[I[i + 2] * 3 + q]) / 3); if (seen(...m)) idx.push(I[i], I[i + 1], I[i + 2]); }
  const [thin, err] = MeshoptSimplifier.simplifyWithAttributes(new Uint32Array(idx), pos, 3, nor, 3, [.35, .35, .35], null, most * 3, .01, ['LockBorder']), use = new Map(), out = {pos: [], nor: [], idx: [], raw: []};
  for (const i of thin) { if (!use.has(i)) { use.set(i, use.size); out.pos.push(...pos.subarray(i * 3, i * 3 + 3)); out.nor.push(...nor.subarray(i * 3, i * 3 + 3)); } out.idx.push(use.get(i)); }
  // and for the light: how raw it is here (over 1) or how much cut (below), and how deep in a cleft
  out.uv = []; for (let i = 0; i < out.pos.length; i += 3) { const p = out.pos.slice(i, i + 3), n = out.nor.slice(i, i + 3), open = h => sat(shape(p[0] + n[0] * h, p[1] + n[1] * h, p[2] + n[2] * h) / h); out.uv.push(shape.kind ? shape.kind(...p) : 1, (open(.010) + open(.022) + open(.045)) / 3); }
  out.of = idx.length / 3; out.err = err; return out;
}

// Drawn once, and kept until something about it changes
export async function gold(what) {
  const own = readFileSync(new URL(import.meta.url), 'utf8'), key = createHash('sha256').update(own + JSON.stringify(what)).digest('hex').slice(0, 16), dir = new URL('../../build/saloon/nugget/', import.meta.url), file = new URL(key + '.json', dir);
  if (existsSync(file)) return JSON.parse(readFileSync(file, 'utf8'));
  const t = Date.now(), s = await skin(nugget(what), {low: [-.62, -.024, -.735], high: [.62, 2.01, .42], seen: (x, y, z) => y > .003 && z > -.68 && !(abs(x) < .38 && abs(y - 1.34) < .20 && z < -.05) }), round = a => a.map(x => +x.toFixed(5)), out = {pos: round(s.pos), nor: round(s.nor), uv: round(s.uv), idx: s.idx};
  mkdirSync(dir, {recursive: true}); writeFileSync(file, JSON.stringify(out)); console.log(`the lump of gold: ${s.of} triangles thinned to ${s.idx.length / 3}, ${((Date.now() - t) / 1000).toFixed(1)} s`); return out;
}

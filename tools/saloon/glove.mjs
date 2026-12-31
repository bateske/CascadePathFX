// The leather glove that is the pointer: node tools/saloon/glove.mjs
// A hand modelled as distances, so that fingers grow out of the palm without a seam. A net is laid
// over it, every corner is hung on the bones near it, and stitches, wear and shade are painted on.
// Units: the hand is 1 long. Palm away from the viewer (-z), fingers up (+y), thumb to the left.
import {writeFileSync} from 'node:fs';
import {MeshoptEncoder, MeshoptSimplifier} from '../../build/saloon/node_modules/meshoptimizer/index.js';
await MeshoptEncoder.ready; await MeshoptSimplifier.ready;
const {sin, cos, PI, hypot, max, min, abs, sqrt, floor, round, exp} = Math, sat = x => max(0, min(1, x)), mix = (a, b, k) => a + (b - a) * k, ease = (a, b, x) => { x = sat((x - a) / (b - a)); return x * x * (3 - 2 * x); };
const smin = (a, b, k) => { const h = max(k - abs(a - b), 0) / k; return min(a, b) - h * h * k / 4; }, smax = (a, b, k) => -smin(-a, -b, k);
const hash = (x, y, z) => { const s = sin(x * 127.1 + y * 311.7 + z * 74.7) * 43758.5453; return s - floor(s); }, noise = (x, y, z) => { const i = floor(x), j = floor(y), k = floor(z), a = x - i, b = y - j, c = z - k, u = a * a * (3 - 2 * a), v = b * b * (3 - 2 * b), w = c * c * (3 - 2 * c), h = (p, q, r) => hash(i + p, j + q, k + r); return mix(mix(mix(h(0, 0, 0), h(1, 0, 0), u), mix(h(0, 1, 0), h(1, 1, 0), u), v), mix(mix(h(0, 0, 1), h(1, 0, 1), u), mix(h(0, 1, 1), h(1, 1, 1), u), v), w); }, fbm = (x, y, z) => noise(x, y, z) * .5 + noise(x * 2.1, y * 2.1, z * 2.1) * .27 + noise(x * 4.3, y * 4.3, z * 4.3) * .15 + noise(x * 8.7, y * 8.7, z * 8.7) * .08;

// ---- the bones: where a digit starts, which way it leans, its three lengths and how thick it is
export const DIGITS = [
  {n: 'index', at: [-.198, .395, 0], lean: .13, l: [.190, .125, .085], r: [.079, .072, .066]},
  {n: 'middle', at: [-.052, .425, .008], lean: .03, l: [.205, .138, .088], r: [.080, .073, .067]},
  {n: 'ring', at: [.096, .405, .004], lean: -.08, l: [.188, .125, .084], r: [.076, .070, .064]},
  {n: 'pinky', at: [.226, .345, -.006], lean: -.22, l: [.150, .096, .072], r: [.068, .062, .057]},
  {n: 'thumb', at: [-.165, .105, -.030], lean: .82, l: [.170, .130, .098], r: [.098, .082, .072]},
];
for (const d of DIGITS) { d.dir = [-sin(d.lean), cos(d.lean), 0]; d.side = [cos(d.lean), sin(d.lean), 0]; d.end = d.l[0] + d.l[1] + d.l[2]; }
// along a digit: how far up, how far aside, how far in front
const along = (d, x, y, z) => { const a = x - d.at[0], b = y - d.at[1], c = z - d.at[2]; return [a * d.dir[0] + b * d.dir[1], a * d.side[0] + b * d.side[1], c]; };
const girth = (d, h) => { const [a, b, c] = d.l, t = h < a ? mix(d.r[0], d.r[1], sat(h / a)) : mix(d.r[1], d.r[2], sat((h - a) / (b + c))); return t * (1 + .055 * exp(-(((h - a) / .035) ** 2)) + .04 * exp(-(((h - a - b) / .03) ** 2)) + .05 * exp(-(((h - d.end + .02) / .05) ** 2))); };
const finger = (d, x, y, z) => { const [h, s, f] = along(d, x, y, z), t = max(-.02, min(d.end - d.r[2] * .55, h)), r = girth(d, t); return hypot(h - t, s, f * 1.06) - r; };
const ell = (x, y, z, cx, cy, cz, a, b, c) => { const p = hypot((x - cx) / a, (y - cy) / b, (z - cz) / c), q = hypot((x - cx) / (a * a), (y - cy) / (b * b), (z - cz) / (c * c)); return p * (p - 1) / max(q, 1e-6); };
function hand(x, y, z) {
  // the palm: a flat cushion, wide at the knuckles, with the heel and the ball of the thumb on it
  const w = mix(.168, .268, ease(-.02, .34, y)), t = mix(.085, .098, ease(0, .3, y)), cx = .012, dx = abs(x - cx) - (w - t), dz = abs(z) - .012, dy = abs(y - .20) - .175; let d = hypot(max(dx, 0), max(dz, 0), max(dy, 0)) + min(max(dx, dz, dy), 0) - t;
  d = smin(d, ell(x, y, z, -.150, .165, -.055, .125, .165, .095), .08); d = smin(d, ell(x, y, z, .165, .12, -.050, .085, .150, .080), .07); d = smin(d, ell(x, y, z, 0, .01, 0, .150, .12, .092), .07);
  let f = 9; for (const q of DIGITS) f = q.n === 'thumb' ? f : min(f, finger(q, x, y, z)); d = smin(d, f, .055); d = smin(d, finger(DIGITS[4], x, y, z), .075);
  // knuckles under the leather, and folds where it has been bent ten thousand times
  for (const q of DIGITS) { const [h, s, front] = along(q, x, y, z); if (q.n !== 'thumb') d -= .013 * exp(-((h + .012) ** 2 + s * s * .8 + (front - .085) ** 2) / .0030); if (abs(s) < .11 && abs(front) < .12) for (const [k, a] of [[q.l[0], 1], [q.l[0] + q.l[1], .7]]) d += a * (.0042 * exp(-(((h - k - .020 + s * s * 2) / .0065) ** 2)) + .0050 * exp(-(((h - k + .003 - s * s * 2) / .0065) ** 2)) + .0038 * exp(-(((h - k + .025 + s * s * 2) / .006) ** 2))) * (front > 0 ? 1 : .8); }
  d += .004 * (fbm(x * 9, y * 7, z * 9) - .5) + .0045 * exp(-(((y - .045 - .25 * x * x) / .012) ** 2)) * noise(x * 14, 3, z * 14) + .004 * exp(-(((y - .012 + .3 * x * x) / .010) ** 2));
  // three raised darts on the back of the hand
  if (z > 0) for (const [a, b] of [[-.115, -.10], [.012, .0], [.138, .09]]) { const k = sat((y - .13) / .20), cxx = mix(a * .72, a, k) + b * .04; if (y > .10 && y < .36) d -= .0085 * exp(-(((x - cxx) / .0075) ** 2)) * ease(.10, .15, y) * (1 - ease(.31, .36, y)); }
  return d;
}
// the cuff: a stiff flared tube with a rolled edge, a strap round the wrist, a star of brass on it
const cuffR = y => { const k = sat((-.02 - y) / .33); return [mix(.182, .300, k ** 1.15), mix(.122, .185, k ** 1.15)]; };
function cuff(x, y, z) { const [a, b] = cuffR(y), cx = .006, p = hypot((x - cx) / a, z / b), wave = .012 * sin(Math.atan2(z / b, (x - cx) / a) * 3 + 1) * sat((-.1 - y) / .2), d = (p - 1) * min(a, b) * 1.12 - wave, shell = abs(d) - .0125, top = y - .004, low = -.345 - y - .018 * cos((x - cx) * 7); let q = smax(smax(shell, top, .015), low, .012); const e = hypot(d, y + .336 + .018 * cos((x - cx) * 7)) - .019; return smin(q, e, .012); }
function strap(x, y, z) { const yy = y + .052, p = hypot((x - .006) / .196, z / .138), d = abs((p - 1) * .150) - .013, h = abs(yy) - .024; return smax(d, h, .012); }
const star = (x, y) => { const a = Math.atan2(x, y), k = (a / (2 * PI) * 5 % 1 + 1) % 1, r = hypot(x, y), t = abs(k - .5) * 2, edge = .0315 / (1 + (1 - t) * 1.35); return r - edge; };
function brass(x, y, z) { const cx = -.072, cy = -.052, cz = .140, X = x - cx, Y = y - cy, Z = z - cz + X * .18, r = hypot(X, Y); let d = smax(r - .043, abs(Z) - .011 + r * r * 2.2, .006); d = min(d, smax(star(X, Y), abs(Z - .012) - .007, .004)); const s = hypot(x - .115, y + .052, (z - .128) * 1.4) - .017; return min(d, s); }
// fringe: strips of leather that hang from the outer seam of the cuff
const FR = Array.from({length: 11}, (_, i) => { const y = -.055 - i * .0262, k = hash(i, 3, 1), [a] = cuffR(y); return {y, a: a + .004, l: .165 + .05 * k + .03 * sin(i * .6), drop: .62 + .20 * k, z: -.012 + .030 * (hash(i, 7, 2) - .5), w: .0098}; });
function fringe(x, y, z) { let d = 9; if (x < .16 || x > .60 || y > 0 || y < -.60) return x < .16 ? .16 - x + .02 : 1; for (const f of FR) { const t = sat((x - f.a) / (f.l * .82)), cy = f.y - f.drop * f.l * t * (.35 + .65 * t), cz = f.z + .014 * sin(t * 5 + f.y * 40), slope = 1 + .9 * t; const q = max(abs(y - cy) / slope - f.w * (1 - .25 * t), abs(z - cz) - .0052, f.a - .012 - x, x - f.a - f.l * .82); d = min(d, q * .8); } return d; }
const PARTS = [hand, cuff, strap, brass, fringe];
const solid = (x, y, z) => { let b = 9, i = 0; PARTS.forEach((f, k) => { const d = f(x, y, z); if (d < b) { b = d; i = k; } }); return [b, i]; };

// ---- surface nets, each part on its own so that edges between them stay sharp
function net(f, lo, hi, step) {
  const n = lo.map((v, i) => Math.ceil((hi[i] - v) / step) + 1), at = (i, j, k) => i + n[0] * (j + n[1] * k), D = new Float32Array(n[0] * n[1] * n[2]); for (let k = 0; k < n[2]; k++) for (let j = 0; j < n[1]; j++) for (let i = 0; i < n[0]; i++) D[at(i, j, k)] = f(lo[0] + i * step, lo[1] + j * step, lo[2] + k * step);
  const V = [], I = [], id = new Int32Array(D.length).fill(-1);
  for (let k = 0; k + 1 < n[2]; k++) for (let j = 0; j + 1 < n[1]; j++) for (let i = 0; i + 1 < n[0]; i++) { let c = 0, x = 0, y = 0, z = 0; const v = (a, b, e) => D[at(i + a, j + b, k + e)], cut = (a, b, e, p, q, r) => { const s = v(a, b, e), t = v(p, q, r); if (s < 0 === t < 0) return; const u = s / (s - t); x += a + (p - a) * u; y += b + (q - b) * u; z += e + (r - e) * u; c++; };
    for (const a of [0, 1]) for (const b of [0, 1]) { cut(0, a, b, 1, a, b); cut(a, 0, b, a, 1, b); cut(a, b, 0, a, b, 1); } if (c) { id[at(i, j, k)] = V.length / 3; V.push(lo[0] + (i + x / c) * step, lo[1] + (j + y / c) * step, lo[2] + (k + z / c) * step); } }
  const quad = (a, b, c, d, flip) => { if (a < 0 || b < 0 || c < 0 || d < 0) return; flip ? I.push(a, c, b, a, d, c) : I.push(a, b, c, a, c, d); };
  for (let k = 1; k + 1 < n[2]; k++) for (let j = 1; j + 1 < n[1]; j++) for (let i = 1; i + 1 < n[0]; i++) { const o = D[at(i, j, k)] < 0; if (o !== D[at(i + 1, j, k)] < 0) quad(id[at(i, j - 1, k - 1)], id[at(i, j, k - 1)], id[at(i, j, k)], id[at(i, j - 1, k)], !o); if (o !== D[at(i, j + 1, k)] < 0) quad(id[at(i - 1, j, k - 1)], id[at(i - 1, j, k)], id[at(i, j, k)], id[at(i, j, k - 1)], !o); if (o !== D[at(i, j, k + 1)] < 0) quad(id[at(i - 1, j - 1, k)], id[at(i, j - 1, k)], id[at(i, j, k)], id[at(i - 1, j, k)], !o); }
  return {V, I};
}
const grad = (f, x, y, z, e = .0016) => { const a = f(x + e, y, z) - f(x - e, y, z), b = f(x, y + e, z) - f(x, y - e, z), c = f(x, y, z + e) - f(x, y, z - e), l = hypot(a, b, c) || 1; return [a / l, b / l, c / l]; };
const jobs = [[hand, [-.62, -.16, -.22], [.46, .93, .22], .0110, 17000], [cuff, [-.36, -.42, -.24], [.36, .03, .24], .0085, 7000], [strap, [-.25, -.10, -.18], [.25, .0, .18], .0070, 2600], [brass, [-.13, -.11, .09], [.15, .01, .17], .0042, 2200], [fringe, [.16, -.60, -.06], [.60, -.02, .06], .0062, 2600]];

const P = [], N = [], C = [], S = [], W = [], idx = [];
jobs.forEach(([f, lo, hi, step, most], part) => {
  let {V, I} = net(f, lo, hi, step); const kept = {p: P.length, c: C.length, i: S.length, a: W.length};
  const base = P.length / 3;
  for (let i = 0; i < V.length; i += 3) {
    let [x, y, z] = V.slice(i, i + 3); for (let k = 0; k < 2; k++) { const d = f(x, y, z), g = grad(f, x, y, z); x -= g[0] * d * .8; y -= g[1] * d * .8; z -= g[2] * d * .8; } const n = grad(f, x, y, z, part === 0 ? .0030 : .0018); P.push(x, y, z); N.push(...n);
    // shade: how much of the way out is free
    let ao = 0; for (let k = 1; k <= 5; k++) { const h = .012 * k * k * .5 + .006; ao += sat(solid(x + n[0] * h, y + n[1] * h, z + n[2] * h)[0] / h) / 5; } ao = .25 + .75 * ao;
    // leather: buckskin, darker where it is held, paler where it bends; thread along the seams
    let r = .37, g = .188, b = .082, gloss = .45, stitch = 0; const big = fbm(x * 5 + 3, y * 5, z * 5), fine = fbm(x * 17, y * 17, z * 17 + 9); let dark = .58 + .80 * big + .34 * (fine - .5);
    if (part === 0) {
      let best = 9, q0 = null, h0 = 0, s0 = 0, f0 = 0; for (const q of DIGITS) { const d = finger(q, x, y, z); if (d < best) { best = d; q0 = q; [h0, s0, f0] = along(q, x, y, z); } }
      if (best < .03 && h0 > 0) { const tip = ease(q0.end - .16, q0.end, h0); dark *= 1 - .42 * tip * (.55 + .45 * ease(.05, -.05, f0)); gloss += .22 * tip; const seam = abs(f0 + .010); if (h0 > .03 && abs(s0) > q0.r[2] * .6) { dark *= 1 - .50 * exp(-((seam / .0045) ** 2)); const st = exp(-(((seam - .013) / .0042) ** 2)) * ease(.10, .35, sin(h0 * 190) * .5 + .5); if (f0 > -.01) stitch = st; } for (const k of [q0.l[0], q0.l[0] + q0.l[1]]) dark *= 1 + .16 * exp(-(((h0 - k) / .045) ** 2)) * ease(0, .05, f0); }
      if (z < 0) dark *= 1 - .22 * ease(-.02, -.10, z) * ease(.0, .2, y); // the palm is dark with use
      if (z > .05 && y > .11 && y < .355) for (const [a, c] of [[-.115, -.10], [.012, .0], [.138, .09]]) { const k = sat((y - .13) / .20), cx = mix(a * .72, a, k) + c * .04, e = abs(x - cx); dark *= 1 - .30 * exp(-(((e - .010) / .004) ** 2)); }
      { const e = abs(y - .035 - .20 * x * x); if (z > .0) dark *= 1 - .25 * exp(-((e / .006) ** 2)); }
    }
    if (part === 1) { r = .23; g = .098; b = .046; gloss = .55; const [a, c] = cuffR(y), an = Math.atan2(z / c, (x - .006) / a), inside = hypot((x - .006) / a, z / c) < 1; const low = -.345 - .018 * cos((x - .006) * 7); for (const o of [.034, .048]) stitch = max(stitch, inside ? 0 : exp(-(((y - low - o) / .0040) ** 2)) * ease(.10, .35, sin(an * a * 170) * .5 + .5)); dark *= inside ? .30 : 1; }
    if (part === 2) { r = .17; g = .066; b = .028; gloss = .62; stitch = max(exp(-(((abs(y + .052) - .017) / .0032) ** 2)) * ease(.10, .35, sin(Math.atan2(z, x) * 34) * .5 + .5), 0); }
    if (part === 3) { r = .98; g = .66; b = .26; gloss = 1; dark = .86 + .2 * big; }
    if (part === 4) { r = .30; g = .15; b = .072; dark *= .72 + .5 * hash(floor((y + .05) / .0262), 1, 1) * .4; }
    dark *= 1 - .22 * ease(.50, .75, fine) * (part === 3 ? .3 : 1); const th = [.74, .62, .40]; C.push(...[r, g, b].map((v, q) => sat(mix(v * dark, th[q] * (.75 + .3 * big), stitch * .85))), part === 3 ? 1 : gloss * .8); W.push(ao);
    // the bones: 0 palm, then three for each digit
    let one = 0, two = 0, k = 0; if (part === 0) { let best = 9, j = 0; DIGITS.forEach((q, m) => { const d = finger(q, x, y, z); if (d < best) { best = d; j = m; } }); const q = DIGITS[j], [h] = along(q, x, y, z), B = 1 + j * 3, w = .050, [a, m] = q.l; if (best < .12) { if (h < a / 2) { one = 0; two = B; k = ease(-w, w * (q.n === 'thumb' ? 1.5 : 1), h) * (1 - ease(.02, .11, best)); } else if (h < a + m / 2) { one = B; two = B + 1; k = ease(a - w, a + w, h); } else { one = B + 1; two = B + 2; k = ease(a + m - w * .85, a + m + w * .85, h); } } } S.push(one, two, round(k * 255));
  }
  // fewer triangles, but not where the thread runs
  const count = V.length / 3, attr = new Float32Array(count * 5); for (let i = 0; i < count; i++) { for (let k = 0; k < 3; k++) attr[i * 5 + k] = sqrt(sat(C[(base + i) * 4 + k])); attr[i * 5 + 3] = W[base + i]; attr[i * 5 + 4] = S[(base + i) * 3 + 2] / 255 + S[(base + i) * 3]; }
  const [out] = MeshoptSimplifier.simplifyWithAttributes(new Uint32Array(I), new Float32Array(P.slice(kept.p)), 3, attr, 5, [.10, .10, .10, .05, .05], null, Math.min(I.length, most * 3), .05, []); for (const i of out) idx.push(i + base);
});
// ---- pack
const n = P.length / 3, stride = 16, raw = new Uint8Array(n * stride), dv = new DataView(raw.buffer), R = 1.0, oct = ([x, y, z]) => { const s = abs(x) + abs(y) + abs(z); let a = x / s, b = y / s; if (z < 0) [a, b] = [(1 - abs(b)) * (a < 0 ? -1 : 1), (1 - abs(a)) * (b < 0 ? -1 : 1)]; return [round(a * 127), round(b * 127)]; };
for (let i = 0; i < n; i++) { const o = i * stride; for (let k = 0; k < 3; k++) dv.setInt16(o + k * 2, round(P[i * 3 + k] / R * 32767), true); const q = oct(N.slice(i * 3, i * 3 + 3)); dv.setInt8(o + 6, q[0]); dv.setInt8(o + 7, q[1]); for (let k = 0; k < 4; k++) raw[o + 8 + k] = round(sqrt(sat(C[i * 4 + k])) * 255); raw[o + 12] = S[i * 3]; raw[o + 13] = S[i * 3 + 1]; raw[o + 14] = S[i * 3 + 2]; raw[o + 15] = round(W[i] * 255); }
const [map, unique] = MeshoptEncoder.reorderMesh(new Uint32Array(idx), true, true), I2 = new Uint32Array(idx); const V2 = new Uint8Array(unique * stride); { const J = I2.map(i => map[i]); const wide = unique > 65535; if (wide) throw new Error('too many corners'); for (let i = 0; i < n; i++) if (map[i] !== 0xffffffff) V2.set(raw.subarray(i * stride, (i + 1) * stride), map[i] * stride); I2.set(J); }
const keepAll = unique; const already = I2.every(i => i < unique), IB = MeshoptEncoder.encodeIndexBuffer(new Uint8Array(new Uint16Array(I2).buffer), I2.length, 2), VB = MeshoptEncoder.encodeVertexBuffer(V2, unique, stride), head = new Uint32Array([unique, I2.length, VB.length, IB.length]);
writeFileSync('docs/arcade/saloon/glove.bin', Buffer.concat([Buffer.from(head.buffer), VB, Buffer.alloc((4 - VB.length % 4) % 4), IB])); console.log(`glove: ${unique} corners, ${I2.length / 3} triangles, ${((16 + VB.length + IB.length) / 1024).toFixed(0)} kB`, already ? '' : 'BAD');

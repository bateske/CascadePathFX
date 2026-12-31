// The joiner's bench. Every piece is made here: boards with eased edges and a slight warp, slabs
// cut from an outline, turned work, pipes and cut type. A piece remembers its material, its
// place in the light map (kind L) or is lit at its corners instead (kind V).
import * as THREE from '../../build/saloon/node_modules/three/build/three.module.js';
import {readFileSync} from 'node:fs';
import * as opentype from '../../build/saloon/node_modules/opentype.js/dist/opentype.mjs';
export {THREE};
export const v = (x, y, z) => new THREE.Vector3(x, y, z);

let state = 7;
export const seed = n => { state = n; };
export function rnd(a = 1, b) {
  state = state + 0x6D2B79F5 | 0;
  let t = Math.imul(state ^ state >>> 15, 1 | state);
  t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t;
  t = ((t ^ t >>> 14) >>> 0) / 4294967296;
  return b === undefined ? t * a : a + t * (b - a);
}

// Metres that one picture covers, and where the scanned planks meet (rows of 1024).
export const TILE = {siding: 1.8, navy: .8, timber: .62, wall: 1.9, floor: 1.9, porch: 2, mahogany: 1.1, cherry: .9, pine: .74,
  table: 1, worn: .55, stain: .9, leather: .32, iron: .5, brass: .35, snow: 1.1, crimson: .8, green: .9, plain: .5, poster: 1, lantern: 1, stool: 1};
const SEAMS = {siding: [40, 118, 197, 276, 355, 434, 512, 590, 669, 748, 826, 906, 986], wall: [50, 162, 277, 392, 508, 621, 737, 852, 962],
  floor: [84, 278, 374, 462, 607, 726, 815, 919, 993], porch: [124, 266, 412, 556, 702, 856, 1002],
  table: [54, 165, 282, 390, 495, 585, 712, 813, 921], stain: [105, 241, 377, 513, 648, 786, 920]};

// chance of its own for the wear, so that the rest of the room stays as it was
const mix32 = n => { let s = n | 0; return () => { s = s + 0x6D2B79F5 | 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; };
// An outline that has been about for a while: points every `step`, and dents where it was knocked.
export function knocked(p, {step = .02, much = 1, deep = .004, seed: n = 1} = {}) {
  const own = mix32(n * 7919), q = []; p.forEach((a, i) => { const c = p[(i + 1) % p.length], l = Math.hypot(c[0] - a[0], c[1] - a[1]), k = Math.max(1, Math.round(l / step)); for (let j = 0; j < k; j++) q.push([a[0] + (c[0] - a[0]) * j / k, a[1] + (c[1] - a[1]) * j / k]); });
  const e = sideNormals(q), at = [0]; q.forEach((a, i) => { const c = q[(i + 1) % q.length]; at.push(at[i] + Math.hypot(c[0] - a[0], c[1] - a[1])); }); const L = at.at(-1), off = q.map(() => 0);
  for (let i = Math.round(L / step * .10 * much); i > 0; i--) { const x = own() * L, l = step * (.8 + 1.6 * own() ** 2), d = deep * (.25 + .75 * own() ** 2); q.forEach((_, j) => { let t = Math.abs(at[j] - x); t = Math.min(t, L - t) / l; if (t < 1) off[j] = Math.max(off[j], d * (1 - t * t) ** 2); }); }
  return q.map((a, i) => { const m = e[(i + q.length - 1) % q.length], c = e[i], l = Math.hypot(m[0] + c[0], m[1] + c[1]) || 1; return [a[0] - (m[0] + c[0]) / l * off[i], a[1] - (m[1] + c[1]) / l * off[i]]; });
}

export class Book {
  constructor(materials) { this.materials = materials; this.parts = []; this.names = Object.keys(materials); }
  add(p) {
    const m = this.names.indexOf(p.mat);
    if (m < 0) throw new Error('no material ' + p.mat);
    if (p.pos.some(x => !Number.isFinite(x)) || p.nor.some(x => !Number.isFinite(x))) throw new Error('a broken piece of ' + p.mat);
    this.parts.push({node: 'room', kind: 'V', lm: 1, tint: 1, ...p, m});
  }
  layer(mat) { return this.materials[mat].layer; }
}

const frame = (at, along, face) => {
  const x = along.clone().normalize(), z = face.clone().normalize(), y = new THREE.Vector3().crossVectors(z, x).normalize();
  return new THREE.Matrix4().makeBasis(x, y, new THREE.Vector3().crossVectors(x, y)).setPosition(at);
};
export const place = (at, along = v(1, 0, 0), face = v(0, 0, 1)) => frame(at, along, face);

// A board lies along x, shows its face towards +z, and `at` is the middle of that face.
export function board(b, o) {
  const {len, wid, thk = .02, mat, r = .004, warp = .0016, closed = false, caps = true} = o;
  const M = o.matrix || frame(o.at, o.along || v(1, 0, 0), o.face || v(0, 0, 1));
  const h = wid / 2, e = Math.min(r, h * .9, thk * .9), prof = [], use = o.wear ?? b.wear ?? 0, f = Math.min(.016, h * .45), soft = use > 0 && wid > .03 && len > .08; // f: how far from an edge the years reach
  const arc = (cy, cz, a0, a1, w = 1) => { for (let i = 0; i <= 2; i++) { const a = a0 + (a1 - a0) * i / 2; prof.push([cy + e * Math.cos(a), cz + e * Math.sin(a), Math.cos(a), Math.sin(a), w]); } };
  prof.push([-h, -thk + (closed ? e : 0), -1, 0, .3]);
  arc(-h + e, -e, Math.PI, Math.PI / 2);
  if (soft) prof.push([-h + e + f, 0, 0, 1, 0], [h - e - f, 0, 0, 1, 0]);
  arc(h - e, -e, Math.PI / 2, 0);
  prof.push([h, -thk + (closed ? e : 0), 1, 0, .3]);
  if (closed) { arc(h - e, -thk + e, 0, -Math.PI / 2); arc(-h + e, -thk + e, -Math.PI / 2, -Math.PI); }
  const s = [0]; for (let i = 1; i < prof.length; i++) s.push(s[i - 1] + Math.hypot(prof[i][0] - prof[i - 1][0], prof[i][1] - prof[i - 1][1]));
  const per = s.at(-1), front = s[3] + (h - e);
  const n = Math.max(1, Math.round(len / (o.seg || .4))), xs = [-len / 2, -len / 2 + e];
  for (let i = 1; i < n; i++) xs.push(-len / 2 + len * i / n);
  if (soft && caps) xs.push(-len / 2 + e + f, len / 2 - e - f);
  // what knocked against it: a few dents in the front edges, most of them near the ends
  const own = b.wear !== undefined || o.wear !== undefined ? mix32(b.parts.length * 7919 + Math.round(len * 1e4) + Math.round(wid * 1e5)) : null, dents = [];
  if (soft && !o.smooth) for (const side of [-1, 1]) for (let i = Math.floor(own() * 1.99 + len * 2.6 * use); i > 0; i--) { const l = .005 + .016 * own() ** 2, u = own(), x = (u < .4 ? (own() < .5 ? -1 : 1) * (.5 - .12 * own() ** 2) : own() - .5) * len, q = {side, l, x, d: Math.min(e * 1.5 + .0008, .0010 + .0034 * own() ** 2) * Math.min(1.3, use + .25)}; dents.push(q); for (const t of [-1, -.45, 0, .45, 1]) { const c = x + t * l; if (Math.abs(c) < len / 2 - e * 1.02) xs.push(c); } }
  xs.sort((a, c) => a - c); for (let i = xs.length - 1; i > 0; i--) if (xs[i] - xs[i - 1] < 1e-4) xs.splice(i, 1);
  xs.push(len / 2 - e, len / 2); if (xs.at(-3) >= len / 2 - e - 1e-4) xs.splice(-3, 1);
  const layer = b.layer(mat), T = (TILE[layer] || 1) * (o.scale || 1), seams = SEAMS[layer];
  let mid = rnd(), fit = 1;
  if (seams && !o.whole) {
    let k = Math.floor(rnd(seams.length)), a = seams[k], z = k + 1 < seams.length ? seams[k + 1] : seams[0] + 1024;
    mid = (a + z) / 2048; const room = (z - a - 10) / 1024 * T; fit = room / wid;
  }
  const ou = rnd(), flip = rnd() < .5 ? -1 : 1, bow = rnd(-1, 1) * warp, twist = rnd(-1, 1) * warp, ph = rnd(6.28);
  const pos = [], nor = [], uv = [], idx = [], chart = [], wear = [], P = v(), N = v(), nm = new THREE.Matrix3().getNormalMatrix(M);
  const put = (x, y, z, nx, ny, nz, cu, cv, tu, tv, w = 0) => {
    const t = x / len; wear.push(Math.min(1, w * use * (.62 + .38 * Math.sin(x * 23 + ph * 3) * Math.sin(x * 9.1 + ph)))); z += bow * Math.sin(t * 3.1 + ph) + twist * t * y / h * 2; y += bow * .6 * Math.cos(t * 4 + ph * 2);
    P.set(x, y, z).applyMatrix4(M); N.set(nx, ny, nz).applyMatrix3(nm).normalize();
    pos.push(P.x, P.y, P.z); nor.push(N.x, N.y, N.z); uv.push(tu, tv); chart.push(cu, cv); return pos.length / 3 - 1;
  };
  for (let i = 0; i < xs.length; i++) {
    const end = i === 0 || i === xs.length - 1, side = end ? (i ? 1 : -1) : 0;
    for (let j = 0; j < prof.length; j++) {
      let [y, z, ny, nz, w] = prof[j], q = e * .55, tilt = side * .7; const y0 = y;
      if (end) { y -= ny * q; z -= nz * q; }
      if (w === 1) for (const d of dents) if (d.side * y0 > 0) { const t = (xs[i] - d.x) / d.l; if (Math.abs(t) < 1) { const k = d.d * (1 - t * t) ** 2; y -= d.side * k * .8; z -= k; tilt += -4 * t * (1 - t * t) * d.d / d.l * .9; } }
      if (soft && caps) w = Math.max(w, 1 - Math.max(0, len / 2 - Math.abs(xs[i]) - e) / f);
      put(xs[i], y, z, tilt, ny * (end ? .7 : 1), nz * (end ? .7 : 1), xs[i] + len / 2, s[j], ou + flip * xs[i] / T, mid + (s[j] - front) / T * Math.min(fit, 1), Math.max(0, w));
    }
  }
  const w = prof.length;
  for (let i = 0; i + 1 < xs.length; i++) for (let j = 0; j + 1 < w; j++) { const a = i * w + j; idx.push(a, a + 1, a + w, a + 1, a + w + 1, a + w); }
  let cw = len;
  if (caps) for (const side of [-1, 1]) {
    const c0 = pos.length / 3, u0 = cw + .02, q = e * .55; cw = u0 + thk;
    for (const [y, z, ny, nz] of prof) put(side * len / 2, y - ny * q, z - nz * q, side, 0, 0, u0 - z, y + h, ou + z / T * .4, mid + y / T * .35, .8);
    for (let j = 1; j + 1 < w; j++) side > 0 ? idx.push(c0, c0 + j + 1, c0 + j) : idx.push(c0, c0 + j, c0 + j + 1);
  }
  b.add({node: o.node, atlas: o.atlas, mat, tint: o.tint ?? rnd(.82, 1.14), kind: 'L', lm: o.lm ?? 1, pos, nor, uv, idx, chart, wear, size: [cw, Math.max(per, wid)], hue: o.hue});
}

// Boards side by side over a rectangle, with staggered joints. `at` is the lower left corner of the face.
export function planks(b, o) {
  const {w, h, wid = .2, gap = .003, joint = 0, holes = [], along, face} = o;
  const x = along.clone().normalize(), z = face.clone().normalize(), y = new THREE.Vector3().crossVectors(z, x);
  const rows = Math.max(1, Math.round(h / wid)), pitch = h / rows;
  for (let i = 0; i < rows; i++) {
    const y0 = i * pitch, y1 = y0 + pitch; let runs = [[0, w]];
    for (const [hx0, hy0, hx1, hy1] of holes) if (y1 > hy0 + .02 && y0 < hy1 - .02)
      runs = runs.flatMap(([a, c]) => [[a, Math.min(c, hx0)], [Math.max(a, hx1), c]].filter(([p, q]) => q - p > .02));
    for (let [a, c] of runs) {
      while (c - a > .02) {
        let l = joint ? Math.min(c - a, joint * rnd(.45, 1.15)) : c - a; if (c - a - l < .35) l = c - a;
        const at = o.at.clone().addScaledVector(x, a + l / 2).addScaledVector(y, y0 + pitch / 2).addScaledVector(z, rnd(-1, 1) * (o.uneven || 0));
        const tilt = o.lap ? z.clone().addScaledVector(y, o.lap / pitch).normalize() : z;
        board(b, {...o, at, len: l - (joint ? gap * .7 : 0), wid: pitch - gap + (o.lap ? .012 : 0), along: x, face: tilt, matrix: undefined});
        a += l;
      }
    }
  }
}

// ---- outlines. Counter-clockwise, seen from the front.
export function line(...cmd) { // points, or [cx, cy, r, a0, a1, n] for a piece of a circle
  const p = [];
  for (const c of cmd) if (c.length === 2) p.push(c); else { const [x, y, r, a, z, n = 8] = c; for (let i = 0; i <= n; i++) { const t = a + (z - a) * i / n; p.push([x + r * Math.cos(t), y + r * Math.sin(t)]); } }
  return p.filter((q, i) => { const l = p[(i + p.length - 1) % p.length]; return Math.hypot(q[0] - l[0], q[1] - l[1]) > 1e-5; });
}
export const curve = (pts, n = 24) => new THREE.CatmullRomCurve3(pts.map(p => v(p[0], p[1], 0)), false, 'centripetal').getPoints(n).map(p => [p.x, p.y]);
export const area = p => p.reduce((s, q, i) => { const n = p[(i + 1) % p.length]; return s + q[0] * n[1] - n[0] * q[1]; }, 0) / 2;
const sideNormals = p => p.map((q, i) => { const n = p[(i + 1) % p.length], dx = n[0] - q[0], dy = n[1] - q[1], l = Math.hypot(dx, dy) || 1; return [dy / l, -dx / l]; });
export function inset(p, d) {
  const e = sideNormals(p);
  return p.map((q, i) => { const a = e[(i + p.length - 1) % p.length], c = e[i], k = 1 + a[0] * c[0] + a[1] * c[1], f = d / Math.max(k, .45); return [q[0] - (a[0] + c[0]) * f, q[1] - (a[1] + c[1]) * f]; });
}

// A painted line: the band between an outline and the same outline drawn smaller.
export function band(b, {outline, from, to, matrix, gone = () => false, ...o}) {
  const A = inset(outline, from), B = inset(outline, to), pos = [], nor = [], uv = [], idx = [], n = v(0, 0, 1).transformDirection(matrix), l = A.length;
  for (const q of [A, B]) for (const [x, y] of q) { pos.push(...v(x, y, 0).applyMatrix4(matrix).toArray()); nor.push(n.x, n.y, n.z); uv.push(x * 2, y * 2); }
  for (let i = 0; i < l; i++) { const j = (i + 1) % l; if (gone((A[i][0] + A[j][0]) / 2, (A[i][1] + A[j][1]) / 2)) continue; idx.push(i, j, l + j, i, l + j, l + i); }
  b.add({...o, kind: 'V', pos, nor, uv, idx, wear: pos.filter((_, i) => i % 3 === 0).map(() => o.wear ?? 0)});
}

// A slab: an outline with a rounded front edge. `grain` is the angle of the wood.
export function slab(b, o) {
  const {outline, holes = [], thk = .02, r = .003, mat, back = false, grain = 0, sharp = .7} = o, M = o.matrix || new THREE.Matrix4();
  const layer = b.layer(mat), T = (TILE[layer] || 1) * (o.scale || 1), ou = rnd(), ov = rnd(), cg = Math.cos(grain), sg = Math.sin(grain);
  const pos = [], nor = [], uv = [], idx = [], chart = [], P = v(), N = v(), nm = new THREE.Matrix3().getNormalMatrix(M), flip = M.determinant() < 0;
  const use = o.wear ?? b.wear ?? 0, wear = [], f = o.reach || .016;
  const put = (x, y, z, nx, ny, nz, cu, cv, tu, tv, w = 0) => { P.set(x, y, z).applyMatrix4(M); N.set(nx, ny, nz).applyMatrix3(nm).normalize(); pos.push(P.x, P.y, P.z); nor.push(N.x, N.y, N.z); uv.push(tu, tv); chart.push(cu, cv); wear.push(Math.min(1, w * use * (.7 + .3 * Math.sin(x * 31 + y * 17) * Math.sin(y * 13 - x * 11)))); return pos.length / 3 - 1; };
  const tri = (a, c, d) => flip ? idx.push(a, d, c) : idx.push(a, c, d);
  let main = area(outline) < 0 ? outline.slice().reverse() : outline; if (o.dents) main = knocked(main, {seed: b.parts.length + 1, ...o.dents}); const holed = holes.map(h => area(h) > 0 ? h.slice().reverse() : h);
  const xs = main.map(p => p[0]), ys = main.map(p => p[1]), x0 = Math.min(...xs), y0 = Math.min(...ys), W = Math.max(...xs) - x0, H = Math.max(...ys) - y0;
  const tu = (x, y) => [ou + (x * cg + y * sg) / T, ov + (-x * sg + y * cg) / T];
  const loops = [main, ...holed], ins = loops.map(l => inset(l, r));
  const deep = use > 0 && o.dents ? inset(main, r + f) : null; // the rim of the face is worn, its middle is not
  const faceAt = (z, nz, u0) => {
    if (deep) { const a = pos.length / 3, n = main.length; for (const [l, w] of [[ins[0], 1], [deep, 0]]) for (const [x, y] of l) put(x, y, z, 0, 0, nz, u0 + x - x0, y - y0, ...tu(x, y), w); for (let i = 0; i < n; i++) { const j = (i + 1) % n; if (nz > 0) { tri(a + i, a + j, a + n + i); tri(a + j, a + n + j, a + n + i); } else { tri(a + i, a + n + i, a + j); tri(a + j, a + n + i, a + n + j); } } }
    const rim = deep || ins[0], base = pos.length / 3; [rim, ...ins.slice(1)].forEach((l, k) => { for (const [x, y] of l) put(x, y, z, 0, 0, nz, u0 + x - x0, y - y0, ...tu(x, y), k ? .8 : deep ? 0 : .5); });
    const t = THREE.ShapeUtils.triangulateShape(rim.map(p => new THREE.Vector2(...p)), ins.slice(1).map(l => l.map(p => new THREE.Vector2(...p))));
    for (const [a, c, d] of t) nz > 0 ? tri(base + a, base + c, base + d) : tri(base + a, base + d, base + c);
  };
  faceAt(0, 1, 0); let cw = W; if (back) { faceAt(-thk, -1, cw + .02); cw += W + .02; }
  let ch = H, row = 0; const strip = r * 1.6 + thk;
  for (let k = 0; k < loops.length; k++) {
    const l = loops[k], q = ins[k], e = sideNormals(l); let s = 0, wrap = H + .02 + row * (strip + .02);
    for (let i = 0; i < l.length; i++) {
      const j = (i + 1) % l.length, prev = e[(i + l.length - 1) % l.length], next = e[j], me = e[i];
      const sm = (a, c) => { const d = a[0] * c[0] + a[1] * c[1]; if (d < sharp) return a; const m = [a[0] + c[0], a[1] + c[1]], g = Math.hypot(...m); return [m[0] / g, m[1] / g]; };
      const n0 = sm(me, prev), n1 = sm(me, next), len = Math.hypot(l[j][0] - l[i][0], l[j][1] - l[i][1]);
      if (s + len > cw && s > 0) { row++; s = 0; wrap = H + .02 + row * (strip + .02); }
      const ring = [[q, 0, 0, 1], [l, -r * .35, .72, .7], [l, -r, 1, 0], [l, -thk, 1, 0]], at = pos.length / 3, vv = [0, r * .8, r * 1.6, strip];
      ring.forEach(([c, z, side, up], m) => { for (const [ii, n, u] of [[i, n0, s], [j, n1, s + len]]) { let [x, y] = c[ii]; if (m === 1) { x = (q[ii][0] + l[ii][0] * 2.4) / 3.4; y = (q[ii][1] + l[ii][1] * 2.4) / 3.4; } const [a0, a1] = tu(x, y); put(x, y, z, n[0] * side, n[1] * side, up, Math.min(u, cw), wrap + vv[m], a0 + n[1] * z / T, a1 + z / T, [1, 1, .5, .42][m]); } });
      for (let m = 0; m < 3; m++) { const a = at + m * 2; tri(a, a + 2, a + 1); tri(a + 1, a + 2, a + 3); }
      s += len;
    }
    row++;
  }
  ch = H + .02 + row * (strip + .02);
  b.add({node: o.node, atlas: o.atlas, mat, tint: o.tint ?? rnd(.9, 1.08), kind: o.kind || 'L', lm: o.lm ?? 1, pos, nor, uv, idx, chart, wear, size: [cw, ch]});
}

// Any three.js geometry, lit at its corners.
export function solid(b, g, o) {
  if (!g.index) { const n = g.attributes.position.count; g.setIndex([...Array(n).keys()]); }
  const M = o.matrix || new THREE.Matrix4(), T = o.uvs ? 1 : (TILE[b.layer(o.mat)] || 1) * (o.scale || 1), ou = o.uvs ? 0 : rnd(), ov = o.uvs ? 0 : rnd();
  g = g.clone().applyMatrix4(M);
  const uv = Array.from(g.attributes.uv.array); for (let i = 0; i < uv.length; i += 2) { const a = uv[i] / T + ou, c = uv[i + 1] / T + ov; uv[i] = a; uv[i + 1] = c; }
  let idx = Array.from(g.index.array); if (M.determinant() < 0) for (let i = 0; i < idx.length; i += 3) [idx[i], idx[i + 1]] = [idx[i + 1], idx[i]];
  b.add({node: o.node, atlas: o.atlas, mat: o.mat, tint: o.tint ?? rnd(.9, 1.1), pos: Array.from(g.attributes.position.array), nor: Array.from(g.attributes.normal.array), uv, idx, kind: 'V', flat: o.flat});
}

// Turned work: a profile [radius, height] spun round y. A third number of 1 keeps that corner sharp.
// `disc` lays the grain flat over the end that lies on the axis, so that it does not run together there.
export function lathe(b, prof, o) {
  let turn = 0; { const q = [[0, prof[0][1]], ...prof, [0, prof.at(-1)[1]]]; for (let i = 0; i < q.length; i++) { const a = q[i], c = q[(i + 1) % q.length]; turn += a[0] * c[1] - c[0] * a[1]; } } if (turn < 0) prof = prof.slice().reverse(); // the outside is on the right hand going up
  const seg = o.seg || 32, pos = [], nor = [], uv = [], idx = [], rows = [];
  const norm = (p, q) => { const dx = q[0] - p[0], dy = q[1] - p[1], l = Math.hypot(dx, dy) || 1; return [dy / l, -dx / l]; };
  let s = 0;
  for (let i = 0; i < prof.length; i++) {
    const a = i ? norm(prof[i - 1], prof[i]) : null, c = i + 1 < prof.length ? norm(prof[i], prof[i + 1]) : null;
    if (i) s += Math.hypot(prof[i][0] - prof[i - 1][0], prof[i][1] - prof[i - 1][1]);
    const sharp = a && c && (prof[i][2] || a[0] * c[0] + a[1] * c[1] < .55);
    if (sharp) rows.push([prof[i], a, s, 1], [prof[i], c, s]);
    else { const m = a && c ? [a[0] + c[0], a[1] + c[1]] : a || c, l = Math.hypot(...m); rows.push([prof[i], [m[0] / l, m[1] / l], s]); }
  }
  const R = Math.max(...prof.map(p => p[0])), z = prof.at(-1), first = prof[0][0] === 0 && (z[0] !== 0 || prof[0][1] > z[1]);
  for (const [p, n, t] of rows) for (let j = 0; j <= seg; j++) { const a = j / seg * Math.PI * 2, c = Math.cos(a), d = Math.sin(a); pos.push(p[0] * c, p[1], p[0] * d); nor.push(n[0] * c, n[1], n[0] * d); if (o.disc) { const q = first ? t : s - t; uv.push(q * c, q * d); } else uv.push(t, a * R); }
  for (let i = 0; i + 1 < rows.length; i++) { if (rows[i][3]) continue; for (let j = 0; j < seg; j++) { const a = i * (seg + 1) + j, c = a + seg + 1; if (rows[i + 1][0][0] > 1e-6) idx.push(a, c, c + 1); if (rows[i][0][0] > 1e-6) idx.push(a, c + 1, a + 1); } }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx);
  solid(b, g, o);
}

// A pipe along points. `round` smooths the path.
export function pipe(b, pts, r, o) {
  const c = o.smooth === false ? Object.assign(new THREE.CurvePath(), {curves: pts.slice(1).map((p, i) => new THREE.LineCurve3(pts[i], p))}) : new THREE.CatmullRomCurve3(pts, !!o.loop, 'centripetal');
  const L = c.getLength(), n = o.steps || Math.max(2, Math.round(L / (o.step || .03))), m = o.seg || 10;
  const g = new THREE.TubeGeometry(c, n, r, m, !!o.loop), uv = g.attributes.uv; for (let i = 0; i < uv.count; i++) uv.setXY(i, uv.getX(i) * L, uv.getY(i) * r * 6.28);
  if (o.shape) { const p = g.attributes.position, cen = c.getSpacedPoints(n); for (let i = 0; i <= n; i++) for (let j = 0; j <= m; j++) { const k = i * (m + 1) + j, q = v().fromBufferAttribute(p, k).sub(cen[i]).multiplyScalar(o.shape(i / n)).add(cen[i]); p.setXYZ(k, q.x, q.y, q.z); } }
  solid(b, g, o);
}
export const ball = (b, r, o) => { const g = new THREE.SphereGeometry(r, o.seg || 16, o.rows || 12), u = g.attributes.uv; for (let i = 0; i < u.count; i++) { const a = u.getX(i) * 6.2832, t = (1 - u.getY(i)) * r * 3.1416; o.disc ? u.setXY(i, t * Math.cos(a), t * Math.sin(a)) : u.setXY(i, u.getX(i) * r * 6.28, u.getY(i) * r * 3.14); } solid(b, g, o); };
export const at = (x, y, z, rx = 0, ry = 0, rz = 0, s = 1) => new THREE.Matrix4().compose(v(x, y, z), new THREE.Quaternion().setFromEuler(new THREE.Euler(rx, ry, rz)), typeof s === 'number' ? v(s, s, s) : s);

// A screw head lying in the plane of M, facing +z.
export function screw(b, M, r, o) {
  const T = M.clone().multiply(at(0, 0, 0, Math.PI / 2));
  lathe(b, [[0, r * .42], [r * .55, r * .36], [r * .9, r * .12], [r, 0], [r, -.002]].map(p => [p[0], p[1]]), {...o, matrix: T, seg: 14});
  const g = new THREE.BoxGeometry(r * 1.7, r * .2, r * .1); solid(b, g, {...o, mat: 'soot', matrix: M.clone().multiply(at(0, 0, r * .40, 0, 0, rnd(3)))});
}

// ---- cut type
const type = (() => { const f = readFileSync(new URL('../arcade/type/CascadeWood.ttf', import.meta.url)); return opentype.parse(f.buffer.slice(f.byteOffset, f.byteOffset + f.byteLength)); })();
export function letters(word, size, track = 0) { // [{outline, holes, mid}], capitals one `size` high
  const cap = type.charToGlyph('H').getBoundingBox().y2, k = size / cap; let x = 0; const out = [];
  const glyphs = [...word].map(c => type.charToGlyph(c));
  glyphs.forEach((g, i) => {
    const box = g.getBoundingBox(), loops = []; let cur;
    const last = () => cur.at(-1);
    for (const c of g.path.commands) {
      if (c.type === 'M') loops.push(cur = [[c.x, c.y]]);
      else if (c.type === 'L') cur.push([c.x, c.y]);
      else if (c.type === 'Q') { const [a, d] = last(); for (let t = 1; t <= 5; t++) { const q = t / 5, p = 1 - q; cur.push([p * p * a + 2 * p * q * c.x1 + q * q * c.x, p * p * d + 2 * p * q * c.y1 + q * q * c.y]); } }
      else if (c.type === 'C') { const [a, d] = last(); for (let t = 1; t <= 6; t++) { const q = t / 6, p = 1 - q; cur.push([p ** 3 * a + 3 * p * p * q * c.x1 + 3 * p * q * q * c.x2 + q ** 3 * c.x, p ** 3 * d + 3 * p * p * q * c.y1 + 3 * p * q * q * c.y2 + q ** 3 * c.y]); } }
    }
    const mid = (box.x1 + box.x2) / 2, clean = loops.map(l => line(...l.map(p => [(p[0] - mid) * k, p[1] * k]))).map(l => { const a = l[0], z = l.at(-1); return Math.hypot(a[0] - z[0], a[1] - z[1]) < 1e-5 ? l.slice(0, -1) : l; }).filter(l => l.length > 2);
    clean.sort((a, c) => Math.abs(area(c)) - Math.abs(area(a)));
    if (clean.length) out.push({outline: clean[0], holes: clean.slice(1), x: x + mid * k, w: (box.x2 - box.x1) * k});
    x += g.advanceWidth * k + track; if (glyphs[i + 1]) x += type.getKerningValue(g, glyphs[i + 1]) * k;
  });
  const a = out[0].x - out[0].w / 2, z = out.at(-1).x + out.at(-1).w / 2; for (const l of out) l.x -= (a + z) / 2;
  return Object.assign(out, {width: z - a});
}

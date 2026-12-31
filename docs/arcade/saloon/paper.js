// The wanted poster is a sheet of paper: 588 points that keep their distances, resist being bent,
// push against the air and may not pass through the wall or the cabinet. A hand that is never seen
// takes it off its nail, turns it over in the air and holds it up; the paper does the rest.
import * as T from './vendor/three.js';

const NX = 20, NY = 27, N = (NX + 1) * (NY + 1), WIDE = .45, HIGH = .60, NAIL = .272;
const V = (x = 0, y = 0, z = 0) => new T.Vector3(x, y, z), sat = x => Math.max(0, Math.min(1, x)), ease = x => { x = sat(x); return x * x * (3 - 2 * x); }, mix = (a, b, k) => a + (b - a) * k;
// how it has hung all these years (as in tools/saloon/inside.mjs), without its torn edges
const hang = (s, t) => { const x = (s - .5) * WIDE, y = (t - .5) * HIGH, c = Math.abs(s - .5) * 2, low = Math.max(0, .5 - t) * 2, curl = low * low * c ** 3 * .042 + Math.max(0, t - .5) * 2 * c ** 5 * .018 + low * .010; return [x - Math.sign(x) * curl * .22, y + low * curl * .25, .004 + curl + .0022 * Math.sin(s * 9 + t * 4) + .0018 * Math.sin(t * 13)]; };
export const CABINET = {x: .56, y: 2.00, front: .39, back: -.75};

export class Paper {
  // full: how large it is, compared with the poster
  constructor(home, full = 1) {
    this.home = home; this.full = full; this.turn = new T.Quaternion(); this.at = V(); home.decompose(this.at, this.turn, V()); this.wall = this.at.z - .001; this.mode = 'wall'; this.t = 0; this.k = 0; this.size = full; this.heard = []; this.still = globalThis.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
    const n = 3 * N, id = (i, j) => j * (NX + 1) + i; this.rest = new Float32Array(n); this.x = new Float32Array(n); this.was = new Float32Array(n); this.to = new Float32Array(n); this.from = new Float32Array(n); this.nor = new Float32Array(n); this.hold = new Float32Array(N);
    for (let j = 0; j <= NY; j++) for (let i = 0; i <= NX; i++) this.rest.set(hang(i / NX, j / NY), 3 * id(i, j));
    const a = [], L = [], soft = [], tie = (i, j, k, l, c) => { if (k < 0 || k > NX || l > NY) return; const p = 3 * id(i, j), q = 3 * id(k, l), r = this.rest; a.push(p, q); L.push(Math.hypot(r[p] - r[q], r[p + 1] - r[q + 1], r[p + 2] - r[q + 2])); soft.push(c); };
    // weave first, then the slant, then what keeps it from being bent
    for (let j = 0; j <= NY; j++) for (let i = 0; i <= NX; i++) { tie(i, j, i + 1, j, 0); tie(i, j, i, j + 1, 0); tie(i, j, i + 1, j + 1, 4e-6); tie(i, j, i - 1, j + 1, 4e-6); tie(i, j, i + 2, j, 1.6e-4); tie(i, j, i, j + 2, 1.6e-4); tie(i, j, i + 5, j, 5e-4); tie(i, j, i, j + 5, 5e-4); }
    this.a = new Uint16Array(a); this.L = new Float32Array(L); this.soft = new Float32Array(soft); this.place(this.rest, this.at, this.turn, full, this.x); this.was.set(this.x); this.to.set(this.x); this.c = this.at.clone(); this.q = this.turn.clone(); this.normals();
  }
  // the finer mesh that is drawn lies on the coarse one as a smooth surface, torn edges and all
  dress(g, uBox) {
    const P = g.attributes.aP, U = g.attributes.aU, b = uBox.value, n = P.count, full = U.array instanceof Uint16Array ? 65535 : 32767; this.n = n; this.P = new Float32Array(n * 4); this.O = new Float32Array(n * 4); this.st = new Float32Array(n * 2); this.Q = new Int16Array(n * 2); this.I = new Uint16Array(n * 16); this.W = new Float32Array(n * 48); this.R = new Float32Array(n * 3);
    const four = f => { const f2 = f * f, f3 = f2 * f; return [[(-f + 2 * f2 - f3) / 2, (2 - 5 * f2 + 3 * f3) / 2, (f + 4 * f2 - 3 * f3) / 2, (f3 - f2) / 2], [(-1 + 4 * f - 3 * f2) / 2, (-10 * f + 9 * f2) / 2, (1 + 8 * f - 9 * f2) / 2, (3 * f2 - 2 * f) / 2]]; };
    const line = (x, m) => { const i = Math.max(0, Math.min(m - 1, Math.floor(x))), [w, d] = four(x - i), out = new Map(), add = (k, a, b) => { const o = out.get(k) || [0, 0]; o[0] += a; o[1] += b; out.set(k, o); }; for (let k = 0; k < 4; k++) { const at = i + k - 1; if (at < 0) { add(0, 2 * w[k], 2 * d[k]); add(1, -w[k], -d[k]); } else if (at > m) { add(m, 2 * w[k], 2 * d[k]); add(m - 1, -w[k], -d[k]); } else add(at, w[k], d[k]); } const o = [...out].map(([k, [a, b]]) => [k, a, b]); while (o.length < 4) o.push([0, 0, 0]); return o; };
    for (let v = 0; v < n; v++) { const s = (U.getX(v) * (U.normalized ? 16 : 16 / full) - .02) / .96, t = (1 - U.getY(v) * (U.normalized ? 16 : 16 / full) - .02) / .96, a = line(sat(s) * NX, NX), c = line(sat(t) * NY, NY); this.st[v * 2] = sat(s); this.st[v * 2 + 1] = sat(t); let k = 0; for (const [j, w, d] of c) for (const [i, u, e] of a) { this.I[v * 16 + k] = 3 * (j * (NX + 1) + i); this.W[v * 48 + k] = u * w; this.W[v * 48 + 16 + k] = e * w; this.W[v * 48 + 32 + k] = u * d; k++; } this.P[v * 4 + 3] = P.getW(v); }
    const o = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]; for (let v = 0; v < n; v++) { this.sample(this.rest, v, o); const x = P.getX(v) * b.w + b.x - o[0], y = P.getY(v) * b.w + b.y - o[1], z = P.getZ(v) * b.w + b.z - o[2]; for (let k = 0; k < 3; k++) this.R[v * 3 + k] = x * o[3 + 3 * k] + y * o[4 + 3 * k] + z * o[5 + 3 * k]; }
    b.set(0, 0, 0, 1); const put = (name, a, size, norm) => { const q = new T.BufferAttribute(a, size, norm); q.usage = T.DynamicDrawUsage; g.setAttribute(name, q); return q; }; this.out = [put('aP', this.P, 4), put('aN', this.Q, 2, true), put('aO', this.O, 4)]; this.write(); this.write();
  }
  sample(x, v, o) {
    const {I, W} = this, i = v * 16, w = v * 48; let a = 0, b = 0, c = 0, ux = 0, uy = 0, uz = 0, vx = 0, vy = 0, vz = 0; for (let k = 0; k < 16; k++) { const p = I[i + k], q = W[w + k], s = W[w + 16 + k], t = W[w + 32 + k], X = x[p], Y = x[p + 1], Z = x[p + 2]; a += X * q; b += Y * q; c += Z * q; ux += X * s; uy += Y * s; uz += Z * s; vx += X * t; vy += Y * t; vz += Z * t; }
    let l = 1 / (Math.hypot(ux, uy, uz) || 1); ux *= l; uy *= l; uz *= l; l = 1 / (Math.hypot(vx, vy, vz) || 1); vx *= l; vy *= l; vz *= l; let nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx; l = 1 / (Math.hypot(nx, ny, nz) || 1); o[0] = a; o[1] = b; o[2] = c; o[3] = ux; o[4] = uy; o[5] = uz; o[6] = vx; o[7] = vy; o[8] = vz; o[9] = nx * l; o[10] = ny * l; o[11] = nz * l;
  }
  write() {
    if (!this.out) return; const {P, O, Q, R, n, x, size, bits} = this, e = this.home.elements, o = this.o ||= new Float64Array(12), X = e[12], Y = e[13], Z = e[14];
    const at = this.pt ||= V(), up = this.pn ||= V();
    for (let v = 0; v < n; v++) { const p = v * 4, q = v * 3; O[p] = P[p]; O[p + 1] = P[p + 1]; O[p + 2] = P[p + 2]; this.sample(x, v, o); const a = R[q] * size, b = R[q + 1] * size, c = R[q + 2] * size; let wx = o[0] + a * o[3] + b * o[6] + c * o[9], wy = o[1] + a * o[4] + b * o[7] + c * o[10], wz = o[2] + a * o[5] + b * o[8] + c * o[11];
      const part = bits ? bits.id[this.cell[v]] : 0; O[p + 3] = part; if (part) { const f = bits.list[part]; at.set(wx, wy, wz).sub(f.c0).applyQuaternion(f.q).add(f.c); up.set(o[9], o[10], o[11]).applyQuaternion(f.q); wx = at.x; wy = at.y; wz = at.z; o[9] = up.x; o[10] = up.y; o[11] = up.z; } wx -= X; wy -= Y; wz -= Z;
      P[p] = wx * e[0] + wy * e[1] + wz * e[2]; P[p + 1] = wx * e[4] + wy * e[5] + wz * e[6]; P[p + 2] = wx * e[8] + wy * e[9] + wz * e[10]; let nx = o[9] * e[0] + o[10] * e[1] + o[11] * e[2], ny = o[9] * e[4] + o[10] * e[5] + o[11] * e[6]; const nz = o[9] * e[8] + o[10] * e[9] + o[11] * e[10], l = 1 / (Math.abs(nx) + Math.abs(ny) + Math.abs(nz)); nx *= l; ny *= l; if (nz < 0) { const a = nx, b = ny; nx = (1 - Math.abs(b)) * (a < 0 ? -1 : 1); ny = (1 - Math.abs(a)) * (b < 0 ? -1 : 1); } Q[v * 2] = Math.round(nx * 32767); Q[v * 2 + 1] = Math.round(ny * 32767); }
    for (const a of this.out) a.needsUpdate = true;
  }
  place(shape, c, q, size, out, how) { const p = V(); for (let i = 0; i < N; i++) { p.fromArray(shape, 3 * i); if (how) how(p, (i % (NX + 1)) / NX, Math.floor(i / (NX + 1)) / NY); p.multiplyScalar(size).applyQuaternion(q).add(c); p.toArray(out, 3 * i); } }
  normals() { const {x, nor} = this, w = NX + 1; for (let j = 0; j <= NY; j++) for (let i = 0; i <= NX; i++) { const p = 3 * (j * w + i), a = 3 * (j * w + Math.max(0, i - 1)), b = 3 * (j * w + Math.min(NX, i + 1)), c = 3 * (Math.max(0, j - 1) * w + i), d = 3 * (Math.min(NY, j + 1) * w + i), ux = x[b] - x[a], uy = x[b + 1] - x[a + 1], uz = x[b + 2] - x[a + 2], vx = x[d] - x[c], vy = x[d + 1] - x[c + 1], vz = x[d + 2] - x[c + 2], nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx, l = 1 / (Math.hypot(nx, ny, nz) || 1); nor[p] = nx * l; nor[p + 1] = ny * l; nor[p + 2] = nz * l; } }

  // ---- on fire (see burn.js): behind the burning line the sheet curls up and draws together, and trembles in the draught
  kindle(when, NXb, NYb) {
    const at = (i, j) => when[Math.max(0, Math.min(NYb - 1, j)) * NXb + Math.max(0, Math.min(NXb - 1, i))]; this.cell ||= Uint16Array.from({length: this.n}, (_, v) => Math.round(this.st[v * 2 + 1] * (NYb - 1)) * NXb + Math.round(this.st[v * 2] * (NXb - 1))); this.bits = null; this.when = new Float32Array(N); this.off = new Float32Array(N * 4);
    for (let j = 0; j <= NY; j++) for (let i = 0; i <= NX; i++) { const k = j * (NX + 1) + i, a = Math.round(i / NX * (NXb - 1)), b = Math.round(j / NY * (NYb - 1)); let s = 0; for (let x = -1; x < 2; x++) for (let y = -1; y < 2; y++) s += at(a + x, b + y); this.when[k] = s / 9; let gx = at(a + 2, b) - at(a - 2, b), gy = at(a, b + 2) - at(a, b - 2); const l = Math.hypot(gx, gy) || 1; this.off.set([gx / l, gy / l, .35 + .65 * Math.abs(Math.sin(i * 1.7 + j * .9) * Math.sin(i * .6 - j * 1.3 + 2)), Math.sin(i * 12.9 + j * 78.2) * 40], k * 4); }
  }
  char(now, time, calm) {
    const {rest, x, off, when} = this, p = V(); for (let k = 0; k < N; k++) { const a = now - when[k], d = ease((a + 1.1) / 1.9), q = k * 4, shake = calm ? 0 : d * .0042 * Math.sin(time * 11 + off[q + 3]) + .0012 * Math.sin(time * 7 + off[q + 3] * .1) * sat(now); p.set(rest[3 * k] + off[q] * d * .014, rest[3 * k + 1] + off[q + 1] * d * .014, rest[3 * k + 2] + d * (.010 + .034 * off[q + 2]) + Math.abs(shake)).applyQuaternion(this.turn).add(this.at); p.toArray(x, 3 * k); }
    this.write();
  }
  // where a point of the sheet is now, and on which piece
  point(s, t, part, out) { const i = Math.min(NX - 1, Math.floor(s * NX)), j = Math.min(NY - 1, Math.floor(t * NY)), f = s * NX - i, g = t * NY - j, w = NX + 1, a = 3 * (j * w + i), {x} = this, m = k => (x[a + k] * (1 - f) + x[a + 3 + k] * f) * (1 - g) + (x[a + 3 * w + k] * (1 - f) + x[a + 3 * w + 3 + k] * f) * g; out.set(m(0), m(1), m(2)); const q = part && this.bits?.list[part]; return q ? out.sub(q.c0).applyQuaternion(q.q).add(q.c) : out; }
  // on its nail, at once
  home_() { this.bits = null; this.mode = 'wall'; this.t = this.k = 0; this.size = this.full; this.heard = []; this.place(this.rest, this.at, this.turn, this.full, this.x); this.was.set(this.x); this.to.set(this.x); this.c.copy(this.at); this.q.copy(this.turn); this.normals(); this.write(); this.write(); }
  // another one, brought from where the hands are
  fresh(from, turn) { this.bits = null; this.place(this.rest, from, turn, 1, this.x); this.was.set(this.x); this.to.set(this.x); this.c.copy(from); this.q.copy(turn); this.size = 1; this.k = 1; this.mode = 'out'; this.write(); this.write(); this.toggle(); }

  toggle() { this.t = 0; this.a0 = this.c.clone(); this.q0 = this.q.clone(); this.k0 = this.k; this.s0 = this.size; this.heard = []; const rest = this.mode === 'wall'; this.mode = this.mode === 'out' ? 'back' : 'out'; this.peel = rest ? .20 : 0; return this.mode === 'out'; }
  // where the hand wants the sheet now: a path that keeps clear of the cabinet, a turn, a bend
  guide(view) {
    const t = this.t, c = V(), q = new T.Quaternion(), spin = new T.Quaternion(), e = new T.Euler(), calm = this.still, hold = this.hold, path = (a, b, d, f, u) => { const v = 1 - u; return c.set(0, 0, 0).addScaledVector(a, v * v * v).addScaledVector(b, 3 * v * v * u).addScaledVector(d, 3 * v * u * u).addScaledVector(f, u * u * u); };
    if (this.mode === 'out') {
      const L = calm ? .9 : 1.55, u = sat((t - this.peel) / L), g = 1 - (1 - u * u / (u + .16) * 1.16) ** 2.1, near = view.at, far = this.a0.z < near.z - 1.2, k = ease(u * 1.25); path(this.a0, far ? V(1.36, 1.98, -1.60) : this.a0.clone().lerp(near, .33), far ? V(.86, near.y - .16, near.z + .20) : this.a0.clone().lerp(near, .67), near, g);
      const r = far && !calm ? ease(u / .86) : 0, sway = far && !calm ? Math.sin(Math.PI * sat(u / .9)) : 0; q.copy(this.q0).slerp(view.turn, k).multiply(spin.setFromEuler(e.set(r * 2 * Math.PI, sway * .45, sway * -.55)));
      const held = ease((u - .72) / .28), up = this.peel ? ease(t / this.peel) * (1 - ease((t - this.peel) / .25)) : 0, arch = sway * .16; this.k = mix(this.k0, 1, ease(u * 1.1)); this.size = mix(this.s0, view.size, ease(u));
      this.place(this.rest, c, q, this.size, this.to, (p, s, v) => { p.z += up * .20 * (1 - v) ** 2 - arch * ((2 * v - 1) ** 2 - .33); p.y += up * .10 * (1 - v) ** 2; p.z += held * (.034 * (2 * s - 1) ** 2 + .030 * (1 - v) ** 3); });
      const free = sat((t - this.peel) / .08); for (let j = 0; j <= NY; j++) for (let i = 0; i <= NX; i++) { const v = j / NY, s = Math.abs(i / NX - .5) * 2; hold[j * (NX + 1) + i] = mix(mix(900 * (1 - v) ** 3 + 60, 100 + 420 * v ** 6, free), 150 + 420 * v ** 3 + 260 * s ** 4 * (.25 + .75 * v), held); }
      this.pin = t < this.peel; if (!this.pin && this.peel && !this.heard.nail) { this.heard.nail = 1; this.say?.('off'); } if (u > .80 && !this.heard.snap) { this.heard.snap = 1; this.say?.('snap'); }
    } else {
      const L = calm ? .8 : 1.30, u = sat((t - .10) / L), g = mix(u, u * u * (3 - 2 * u), .45), far = this.a0.z > this.at.z + 1.2, wait = Math.sin(Math.PI * sat(t / .22)) * .05; path(this.a0, far ? V(.86, this.a0.y - .16, this.a0.z + .20) : this.a0.clone().lerp(this.at, .33), far ? V(1.42, 2.02, -1.55) : this.a0.clone().lerp(this.at, .67), this.at, g); c.z += wait;
      const r = far && !calm ? ease(u / .93) : 0, sway = far && !calm ? Math.sin(Math.PI * u) : 0; q.copy(this.q0).slerp(this.turn, ease(u * 1.15)).multiply(spin.setFromEuler(e.set(sway * -.50, r * 2 * Math.PI, sway * .6)));
      const after = Math.max(0, t - .10 - L), swing = calm ? 0 : -.20 * Math.exp(-after * 3.4) * Math.sin(after * 9.5) * sat(after * 30); if (after > 0) { const p = V(0, NAIL, 0).applyQuaternion(this.turn), z = spin.setFromAxisAngle(V(0, 0, 1), swing); q.premultiply(z); c.add(p).sub(V(0, NAIL, 0).applyQuaternion(q)); }
      const arch = sway * .15; this.k = mix(this.k0, 0, ease(u)); this.size = mix(this.s0, 1, ease(u)); this.place(this.rest, c, q, this.size, this.to, (p, s, v) => { p.z += arch * ((2 * s - 1) ** 2 - .33); });
      const flat = ease(after / 1.1); for (let j = 0; j <= NY; j++) for (let i = 0; i <= NX; i++) { const v = j / NY; hold[j * (NX + 1) + i] = after > 0 ? mix(60 + 900 * v ** 4, 1100, flat) : 130 + 380 * sat(1 - Math.abs(i / NX - .5) * 5) ** 2; } this.pin = false;
      if (after > 0 && !this.heard.slap) { this.heard.slap = 1; this.say?.('slap'); } if (after > 1.5) this.mode = 'wall';
    }
    this.c.copy(c); this.q.copy(q);
  }
  // view: {at, turn, size} before the eyes; puff: {at, by} air pushed by the pointer
  step(dt, view, puff) {
    if (this.mode === 'wall') return false; dt = Math.min(dt, .05); this.t += dt; this.from.set(this.to); this.guide(view); const {x, was, to, from, a, L, soft, hold, nor, size} = this, steps = Math.ceil((this.mode === 'out' && this.t > 1.9 ? 480 : 840) * dt), h = dt / steps, hh = h * h, n = this.L.length, near = this.mode === 'back' && this.t > 1.38, z0 = this.wall + .0025, {x: cx, y: cy, front, back} = CABINET;
    if (this.mode === 'wall') { this.place(this.rest, this.at, this.turn, this.full, x); was.set(x); to.set(x); this.size = this.full; this.k = 0; this.write(); this.write(); return true; }
    const pin = this.pin ? [NX / 2 + NY * (NX + 1), NX / 2 + (NY - 1) * (NX + 1)] : null, air = near ? 2.2 : 3.4;
    if (this.h) { const k = h / this.h; if (Math.abs(k - 1) > .001) for (let i = 0; i < 3 * N; i++) was[i] = x[i] - (x[i] - was[i]) * k; } this.h = h; // the same speed, whatever the length of a frame
    for (let s = 0; s < steps; s++) {
      this.normals(); const f = (s + 1) / steps;
      for (let i = 0; i < N; i++) { const p = 3 * i, k = hold[i], d = 2 * Math.sqrt(k) * .42 + 1.5; let ux = (to[p] - from[p]) / dt, uy = (to[p + 1] - from[p + 1]) / dt, uz = (to[p + 2] - from[p + 2]) / dt, vx = (x[p] - was[p]) / h, vy = (x[p + 1] - was[p + 1]) / h, vz = (x[p + 2] - was[p + 2]) / h;
        // the air: hard to push broadside, easy to cut edgeways
        let wx = ux * .62, wy = uy * .62, wz = uz * .62; if (puff) { const r = (x[p] - puff.at.x) ** 2 + (x[p + 1] - puff.at.y) ** 2 + (x[p + 2] - puff.at.z) ** 2, g = Math.exp(-r / .012); wx += puff.by.x * g; wy += puff.by.y * g; wz += puff.by.z * g; }
        const nx = nor[p], ny = nor[p + 1], nz = nor[p + 2]; let vn = (vx - wx) * nx + (vy - wy) * ny + (vz - wz) * nz; const j = -vn * (1 - 1 / (1 + (air * Math.abs(vn) + .8) * h)); vx += j * nx; vy += j * ny; vz += j * nz; vy -= 2.6 * h;
        const m = 1 / (1 + h * d + hh * k), gx = mix(from[p], to[p], f), gy = mix(from[p + 1], to[p + 1], f), gz = mix(from[p + 2], to[p + 2], f); vx = (vx + h * (k * (gx - x[p]) + d * ux)) * m; vy = (vy + h * (k * (gy - x[p + 1]) + d * uy)) * m; vz = (vz + h * (k * (gz - x[p + 2]) + d * uz)) * m;
        was[p] = x[p]; was[p + 1] = x[p + 1]; was[p + 2] = x[p + 2]; x[p] += vx * h; x[p + 1] += vy * h; x[p + 2] += vz * h; }
      for (let c = 0; c < n; c++) { const p = a[2 * c], q = a[2 * c + 1], dx = x[p] - x[q], dy = x[p + 1] - x[q + 1], dz = x[p + 2] - x[q + 2], l = Math.sqrt(dx * dx + dy * dy + dz * dz) || 1e-9, g = (l - L[c] * size) / (l * (2 + soft[c] / hh)); x[p] -= dx * g; x[p + 1] -= dy * g; x[p + 2] -= dz * g; x[q] += dx * g; x[q + 1] += dy * g; x[q + 2] += dz * g; }
      for (let i = 0; i < N; i++) { const p = 3 * i; if (x[p + 2] < z0) { x[p + 2] = z0; was[p + 2] = z0; was[p] = mix(was[p], x[p], .05); was[p + 1] = mix(was[p + 1], x[p + 1], .05); } const e = cx - Math.abs(x[p]); if (e > 0 && x[p + 1] < cy && x[p + 2] < front && x[p + 2] > back) { const z = front - x[p + 2]; if (z < e) x[p + 2] = front; else x[p] += Math.sign(x[p]) * e; } }
      this.press?.(x, was); // what else is in the way (sheets.js)
      if (pin) for (const i of pin) for (let k = 0; k < 3; k++) x[3 * i + k] = was[3 * i + k];
    }
    if (this.mode === 'back') { const after = this.t - (this.still ? .9 : 1.40); if (after > .8) { const k = ease((after - .8) / .7); for (let i = 0; i < 3 * N; i++) x[i] = mix(x[i], to[i], k * .25); } }
    this.write(); return true;
  }
}

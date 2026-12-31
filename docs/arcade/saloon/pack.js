// Paper that lies on paper. The sheets of music are one pack, on the piano, on the way to the hand and spread out in it,
// and all of them live in one space: along the paper, and out of it towards the eye. A sheet is a net of 99 places, and
// what a place knows is how far out it stands. So of two that meet one always lies over the other; where they touch they
// push each other, bend, and slide along, and none can get through its neighbour. The picture card draws a smooth sheet
// over the net (LAYER in sheets.js). A pack that has come to rest costs nothing.
import * as T from './vendor/three.js';

export const GX = 9, GY = 11, ROWS = 24;
const GN = GX * GY, sat = x => Math.max(0, Math.min(1, x));
const four = f => { const g = f * f, h = g * f; return [(-f + 2 * g - h) / 2, (2 - 5 * g + 3 * h) / 2, (f + 4 * g - 3 * h) / 2, (h - g) / 2]; };

export class Pack {
  constructor(wide, high) {
    this.wide = wide; this.high = high; this.free = Array.from({length: ROWS}, (_, i) => ROWS - 1 - i); this.data = new Float32Array(GN * ROWS * 2); this.net = new T.DataTexture(this.data, GX, GY * ROWS, T.RGFormat, T.FloatType); this.net.minFilter = this.net.magFilter = T.NearestFilter; this.net.needsUpdate = true; this.lain = false;
    this.X = new Float32Array(GN); this.Y = new Float32Array(GN); for (let j = 0; j < GY; j++) for (let i = 0; i < GX; i++) { this.X[j * GX + i] = (i / (GX - 1) - .5) * wide; this.Y[j * GX + i] = (j / (GY - 1) - .5) * high; }
  }
  // x, y, w: where it lies in the plane of the pack and how it is turned; base: the shape all of them share there, d: how far out of that
  // each place stands, z: the two together, as it is drawn. to, tx, ty, tw: where all that would like to be
  layer() { const f = () => new Float32Array(GN); return {row: this.free.pop(), z: f(), base: f(), d: f(), v: f(), was: f(), old: f(), to: f(), k: f().fill(200), x: 0, y: 0, w: 0, vx: 0, vy: 0, vw: 0, px: 0, py: 0, pw: 0, tx: 0, ty: 0, tw: 0, m: 1, stir: 1, calm: 0}; }
  // at once, and without a thought for how it got there
  put(l) { l.d.set(l.to); this.sum(l); l.was.set(l.z); l.v.fill(0); l.x = l.px = l.tx; l.y = l.py = l.ty; l.w = l.pw = l.tw; l.vx = l.vy = l.vw = 0; l.calm = 0; this.lain = false; }
  sum({z, d, base}) { for (let i = 0; i < GN; i++) z[i] = d[i] + base[i]; }
  // all: from the lowest to the uppermost. gap: how close two may come. floor: how thick a sheet lies on what is below it, if they lie on anything.
  // air: how fast the whole pack moves broadside, and what is added to that along x and y
  step(dt, all, gap, floor, air) {
    dt = Math.min(dt, .05); const windy = Math.abs(air[0]) + Math.abs(air[1]) * .15 + Math.abs(air[2]) * .15 > .03; let busy = windy; for (const l of all) if (l.stir > 2e-5 || l.calm < 6) busy = true; if (!busy) { if (!this.lain) { for (const l of all) { l.was.set(l.z); l.px = l.x; l.py = l.y; l.pw = l.w; } this.write(all); this.lain = true; } return false; }
    this.lain = false; const steps = Math.max(1, Math.ceil(dt * 190)), h = dt / steps, n = all.length, {X, Y} = this; for (const l of all) { l.was.set(l.z); l.px = l.x; l.py = l.y; l.pw = l.w; l.cx = l.x; l.cy = l.y; l.cw = l.w; }
    for (let s = 0; s < steps; s++) {
      const om = 17, a = h * om * om, b = 1 / (1 + 1.75 * om * h + a * h), f = (s + 1) / steps;
      for (const l of all) {
        l.vx = Math.max(-4, Math.min(4, (l.vx + a * (l.tx - l.x)) * b)); l.vy = (l.vy + a * (l.ty - l.y)) * b; l.vw = (l.vw + a * (l.tw - l.w)) * b; l.x += l.vx * h; l.y += l.vy * h; l.w += l.vw * h;
        const {d: z, v, to, k, old} = l, c = Math.cos(l.w), q = Math.sin(l.w), slip = 5 * Math.min(1.6, Math.abs(l.vx)) / this.wide; /* what is drawn along lifts the edge that goes first */
        for (let i = 0; i < GN; i++) { const px = l.x + X[i] * c - Y[i] * q, py = l.y + X[i] * q + Y[i] * c, wind = air[0] + air[1] * px + air[2] * py, c_ = 1.5 + .62 * Math.sqrt(k[i]); old[i] = z[i]; v[i] = (v[i] + h * (k[i] * (to[i] - z[i]) - 1.5 * Math.max(-3, Math.min(3, wind)) + slip * X[i] * Math.sign(l.vx))) / (1 + h * c_ + h * h * k[i]); z[i] += h * v[i]; }
      }
      for (let i = 0; i < n; i++) for (let j = i + 1; j < n; j++) this.lie(all[i], all[j], j - i);
      for (let r = 0; r < 2; r++) { for (const l of all) this.bend(l); for (const p of this.pairs) this.meet(p, gap, h); if (floor) for (let i = 0; i < n; i++) { const z = all[i].d, lo = i * floor; for (let e = 0; e < GN; e++) if (z[e] < lo) z[e] = lo; } }
      this.pairs.length = 0; for (const {d: z, v, old} of all) for (let i = 0; i < GN; i++) v[i] = Math.max(-5, Math.min(5, (z[i] - old[i]) / h));
    }
    for (const l of all) { this.sum(l); let m = 0; for (let i = 0; i < GN; i++) m = Math.max(m, Math.abs(l.z[i] - l.was[i])); m = Math.max(m, Math.abs(l.x - l.px), Math.abs(l.y - l.py), Math.abs(l.w - l.pw) * .2); l.calm = m / dt < .0015 ? l.calm + 1 : 0; l.stir = 0; }
    this.write(all); return true;
  }
  pairs = [];
  // Whether two can touch at all, and how one looks from the other. Of those far apart in the pack only what is pulled out of it matters
  lie(A, B, apart) {
    if (apart > 3 && !A.out && !B.out) return; const {wide, high} = this, c = Math.cos(A.w), s = Math.sin(A.w), dx = B.x - A.x, dy = B.y - A.y, x = c * dx + s * dy, y = c * dy - s * dx, w = B.w - A.w, C = Math.cos(w), S = Math.sin(w), S_ = Math.abs(S); if (Math.abs(x) > wide * (.5 + C / 2) + high * S_ / 2 || Math.abs(y) > high * (.5 + C / 2) + wide * S_ / 2) return; this.pairs.push({A, B, x, y, C, S});
  }
  // B lies over A. Every place of the one is held against the other sheet, and both give way
  meet({A, B, x, y, C, S}, gap, h) {
    const {X, Y, wide, high} = this, a = A.d, b = B.d, wa = A.m, wb = B.m; let hits = 0;
    for (let turn = 0; turn < 2; turn++) for (let i = 0; i < GN; i++) {
      let u, v; if (turn) { const p = X[i] - x, q = Y[i] - y; u = C * p + S * q; v = C * q - S * p; } else { u = x + C * X[i] - S * Y[i]; v = y + S * X[i] + C * Y[i]; }
      u = (u / wide + .5) * (GX - 1); v = (v / high + .5) * (GY - 1); if (u < -.04 || v < -.04 || u > GX - .96 || v > GY - .96) continue;
      const p = Math.max(0, Math.min(GX - 2, u | 0)), q = Math.max(0, Math.min(GY - 2, v | 0)), f = u - p, g = v - q, e = q * GX + p, w0 = (1 - f) * (1 - g), w1 = f * (1 - g), w2 = (1 - f) * g, w3 = f * g, net = turn ? b : a, on = w0 * net[e] + w1 * net[e + 1] + w2 * net[e + GX] + w3 * net[e + GX + 1], deep = turn ? a[i] + gap - on : on + gap - b[i]; if (deep <= 0) continue; hits++;
      const sum = w0 * w0 + w1 * w1 + w2 * w2 + w3 * w3, l = deep / (turn ? wa + wb * sum : wb + wa * sum), t = turn ? l * wb : -l * wa; if (turn) a[i] -= l * wa; else b[i] += l * wb; net[e] += t * w0; net[e + 1] += t * w1; net[e + GX] += t * w2; net[e + GX + 1] += t * w3;
    }
    if (hits > 4) { const r = Math.min(.12, hits / GN * h * 5), dx = (B.vx - A.vx) * r, dy = (B.vy - A.vy) * r; A.vx += dx * wa; B.vx -= dx * wb; A.vy += dy * wa; B.vy -= dy * wb; } // paper does not slide on paper for nothing
  }
  // paper bends, but not in a small place, and hardly in two ways at once
  bend(l) {
    const {d: z, to} = l, three = (a, b, c, k) => { const t = (z[a] - 2 * z[b] + z[c] - to[a] + 2 * to[b] - to[c]) * k; z[a] -= t; z[b] += 2 * t; z[c] -= t; };
    for (let j = 0; j < GY; j++) { const r = j * GX; three(r, r + 4, r + 8, .13); for (let i = 1; i < GX - 1; i++) three(r + i - 1, r + i, r + i + 1, .145); } for (let i = 0; i < GX; i++) { three(i, i + 5 * GX, i + 10 * GX, .11); for (let j = 1; j < GY - 1; j++) three(i + (j - 1) * GX, i + j * GX, i + (j + 1) * GX, .14); }
    for (let j = 0; j < GY - 1; j++) for (let i = 0; i < GX - 1; i++) { const a = j * GX + i, b = a + 1, c = a + GX, d = c + 1, t = (z[a] - z[b] - z[c] + z[d] - to[a] + to[b] + to[c] - to[d]) * .11; z[a] -= t; z[b] += t; z[c] += t; z[d] -= t; }
  }
  write(all) { const D = this.data; for (const {row, z, was} of all) for (let i = 0, o = row * GN * 2; i < GN; i++) { D[o++] = z[i]; D[o++] = was[i]; } this.net.needsUpdate = true; }
  // how far out a point between the places stands, as it is drawn
  height(l, s, t, net = l.z) { const x = sat(s) * (GX - 1), y = sat(t) * (GY - 1), i = Math.min(GX - 2, Math.floor(x)), j = Math.min(GY - 2, Math.floor(y)), a = four(x - i), b = four(y - j), at = (p, q) => p < 0 ? 2 * at(0, q) - at(1, q) : p > GX - 1 ? 2 * at(GX - 1, q) - at(GX - 2, q) : q < 0 ? 2 * at(p, 0) - at(p, 1) : q > GY - 1 ? 2 * at(p, GY - 1) - at(p, GY - 2) : net[q * GX + p]; let z = 0; for (let q = 0; q < 4; q++) for (let p = 0; p < 4; p++) z += a[p] * b[q] * at(i + p - 1, j + q - 1); return z; }
  // the four corners of one, from the left to the right
  span(l) { const c = Math.abs(Math.cos(l.w)) * this.wide / 2 + Math.abs(Math.sin(l.w)) * this.high / 2; return [l.x - c, l.x + c]; }
}

// What lies below the uppermost sheet of a pile at rest is one body: of every sheet only what looks out from under those
// above it, and its cut edges all round. low(x, y): how the lowest lies; thick: how much each one adds
export function block(all, wide, high, low, thick, over) {
  const lines = [0, .022, .05, .085, .14, .24, .37, .5, .63, .76, .86, .915, .95, .978, 1], m = lines.length, P = [], N = [], U = [], I = [], O = [], idx = [], n = all.length, inside = (l, x, y) => { const c = Math.cos(l.w), s = Math.sin(l.w), a = x - l.x, b = y - l.y; return Math.abs(c * a + s * b) < wide / 2 - .0015 && Math.abs(c * b - s * a) < high / 2 - .0015; };
  all.forEach((l, i) => {
    const c = Math.cos(l.w), s = Math.sin(l.w), up = over[i], ink = l.ink, first = P.length / 3, spots = [], e = .0015;
    for (const t of lines) for (const u of lines) { const a = (u - .5) * wide, b = (t - .5) * high, x = l.x + c * a - s * b, y = l.y + s * a + c * b, z = low(x, y) + i * thick, dx = (low(x + e, y) - low(x - e, y)) / e / 2, dy = (low(x, y + e) - low(x, y - e)) / e / 2, q = 1 / Math.hypot(dx, dy, 1); P.push(x, y, z); N.push(-dx * q, -dy * q, q); U.push(u, t); I.push(...ink); O.push(...up); spots.push(all.slice(i + 1).map(o => inside(o, x, y))); }
    for (let j = 1; j < m; j++) for (let k = 1; k < m; k++) { const a = (j - 1) * m + k - 1, b = a + 1, d = a + m, f = d + 1; if (spots[a].some((v, o) => v && spots[b][o] && spots[d][o] && spots[f][o])) continue; idx.push(first + a, first + b, first + d, first + d, first + b, first + f); }
    const edge = []; for (let k = 0; k < m; k++) edge.push([lines[k], 0, 0, -1]); for (let k = 0; k < m; k++) edge.push([1, lines[k], 1, 0]); for (let k = m; k--;) edge.push([lines[k], 1, 0, 1]); for (let k = m; k--;) edge.push([0, lines[k], -1, 0]);
    edge.forEach(([u, t, nx, ny], k) => { const a = (u - .5) * wide, b = (t - .5) * high, x = l.x + c * a - s * b, y = l.y + s * a + c * b, z = low(x, y) + i * thick, at = P.length / 3; for (const d of [0, thick]) { P.push(x, y, z - d); N.push(c * nx - s * ny, s * nx + c * ny, 0); U.push(u, t); I.push(0, 0, 0, ink[3]); O.push(0, 0, 0, 0); } if (k) idx.push(at - 2, at - 1, at, at, at - 1, at + 1); });
  });
  const g = new T.BufferGeometry(); for (const [k, a, size] of [['position', P, 3], ['normal', N, 3], ['uv', U, 2], ['aInk', I, 4], ['aOver', O, 4]]) g.setAttribute(k, new T.BufferAttribute(new Float32Array(a), size)); g.setIndex(idx); g.sheets = n; return g;
}

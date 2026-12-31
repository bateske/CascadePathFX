// Beer in a mug, reckoned. The mug stands still in here and the world leans: whoever tilts or shakes it tilts and shakes the pull of
// the earth, and the beer runs after it. Its surface is a field of columns joined by pipes; no drop is made or lost on the way. The
// head swims on it, is carried along, drags at the wall and calms the whole: a beer with a head slops far less than one without.
// What it touches it leaves something on: thick at first, and running down; then a lace that stays.
export const RI = .0375, FLOOR = .0190, TALL = .150, WIDE = 2 * RI * 1.10; // metres: inside, how thick the bottom is, how high, what the field covers
const N = 44, D = WIDE / N, DEEP = .0190, LEVEL = Math.PI * RI * RI; // waves in a cup feel no more than this much of the depth
export const WA = 160, WH = 72; // the wall, unrolled
const min = Math.min, max = Math.max, abs = Math.abs, exp = Math.exp, sqrt = Math.sqrt;
// a number as sixteen bits, for the picture card
const f32 = new Float32Array(1), i32 = new Int32Array(f32.buffer), half = v => { f32[0] = v; const x = i32[0], s = x >> 16 & 0x8000, e = (x >> 23 & 255) - 112; if (e <= 0) return s; if (e > 30) return s | 0x7bff; return s | e << 10 | x >> 13 & 1023; };

export class Brew {
  constructor() {
    const f = n => new Float32Array(n), M = N * N; this.h = f(M); this.F = f(M); this.fx = f(M); this.fz = f(M); this.ox = f(M); this.oz = f(M); this.vol = f(M); this.n = f(M); this.out = f(M); this.u = f(M); this.w = f(M); this.cells = []; this.film = f(WA * WH); this.wet = f(WA * WH); this.pic = new Uint16Array(M * 4); this.lace = new Uint8Array(WA * WH * 4); this.N = N;
    // how much of every column lies in the mug, and how wide its doors are open
    const at = (i, k) => { let c = 0; for (let a = 0; a < 6; a++) for (let b = 0; b < 6; b++) { const x = (i + (a + .5) / 6) * D - WIDE / 2, z = (k + (b + .5) / 6) * D - WIDE / 2; if (x * x + z * z < RI * RI) c++; } return c / 36; }, edge = (x0, z0, x1, z1) => { let c = 0; for (let a = 0; a < 12; a++) { const t = (a + .5) / 12, x = x0 + (x1 - x0) * t, z = z0 + (z1 - z0) * t; if (x * x + z * z < RI * RI) c++; } return c / 12; };
    let all = 0; for (let k = 0; k < N; k++) for (let i = 0; i < N; i++) { const c = k * N + i, x = i * D - WIDE / 2, z = k * D - WIDE / 2, v = at(i, k); this.vol[c] = v; if (v > .02) { this.cells.push(c); all += v; } if (i < N - 1) this.ox[c] = edge(x + D, z, x + D, z + D); if (k < N - 1) this.oz[c] = edge(x, z + D, x + D, z + D); }
    this.all = all; this.set = new Uint8Array(M); for (const c of this.cells) this.set[c] = 1; for (let c = 0; c < M; c++) { if (!this.set[c] || !this.set[c + 1]) this.ox[c] = 0; if (!this.set[c] || !this.set[c + N]) this.oz[c] = 0; } /* nothing seeps out */ for (const c of this.cells) if (this.vol[c] < .30) this.vol[c] = .30; // a sliver would be full at once
    // whoever lies outside takes the height of the nearest one inside: the drawing asks for it at the wall
    this.near = []; for (let k = 0; k < N; k++) for (let i = 0; i < N; i++) { const c = k * N + i; if (this.set[c]) continue; let best = 0, d = 1e9; for (const o of this.cells) { const a = o % N - i, b = Math.floor(o / N) - k, q = a * a + b * b; if (q < d) { d = q; best = o; } } if (d < 12) this.near.push(c, best); }
    this.ring = new Int32Array(WA); for (let a = 0; a < WA; a++) { const t = a / WA * Math.PI * 2, i = Math.floor((Math.cos(t) * RI * .955 + WIDE / 2) / D), k = Math.floor((Math.sin(t) * RI * .955 + WIDE / 2) / D); this.ring[a] = k * N + i; }
    this.spin = 0; this.turned = 0; this.stir = 0; this.wild = 0; this.mean = 0; this.head = 0; this.fill(0, 0);
  }
  // deep: metres of beer, head: metres of foam on it
  fill(deep, head) { this.h.fill(deep); for (const c of this.cells) { const x = (c % N + .5) / N - .5, z = (Math.floor(c / N) + .5) / N - .5; this.F[c] = head * (1 + .10 * Math.sin(x * 31 + z * 17) * Math.sin(z * 27 - x * 11)); } this.fx.fill(0); this.fz.fill(0); this.film.fill(0); this.wet.fill(0); this.mean = deep; this.head = head; this.spin = this.stir = 0; }
  clean() { this.film.fill(0); this.wet.fill(0); }
  // so much of it goes down somebody's throat; some of the head goes with it
  drink(deep) { const k = this.mean > 1e-5 ? max(0, this.mean - deep) / this.mean : 0; for (const c of this.cells) { this.h[c] *= k; this.F[c] *= 1 - (1 - k) * .35; } }
  // and back it comes, from above: so many metres of it in this moment, and so much head. It falls into the middle, digs a hole there and stirs up all the rest
  pour(deep, head, hard = 1) {
    const {h, F, fx, fz, vol, cells} = this, r = .0095, ox = (Math.random() - .5) * .006, oz = (Math.random() - .5) * .006; let near = 0, all = 0; for (const c of cells) { const x = (c % N + .5) * D - WIDE / 2 - ox, z = (Math.floor(c / N) + .5) * D - WIDE / 2 - oz, d = x * x + z * z; all += vol[c]; if (d < r * r) near += vol[c]; }
    for (const c of cells) { const x = (c % N + .5) * D - WIDE / 2 - ox, z = (Math.floor(c / N) + .5) * D - WIDE / 2 - oz, d = Math.sqrt(x * x + z * z); if (d < r) { h[c] += deep * all / near; F[c] *= .90; const k = .00045 * hard * d / r; fx[c] += k * x / (d + 1e-6) + (Math.random() - .5) * .0002; fz[c] += k * z / (d + 1e-6) + (Math.random() - .5) * .0002; } F[c] += head * (.5 + Math.random()); }
  }
  // g: what pulls, in the mug's own directions, m/s². turn: how fast the mug is being turned about itself, rad/s. top: how high it may stand
  step(dt, g, turn) {
    const {h, F, fx, fz, ox, oz, vol, cells, out, u, w, set} = this, down = max(1.2, -g.y), n = max(3, min(24, Math.ceil(dt / .0024))) /* a wave may not run further than one column in a step, or the whole thing flies apart */, q = dt / n; let mean = 0, head = 0; for (const c of cells) { mean += h[c] * vol[c]; head += F[c] * vol[c]; } let sum = 0; for (const c of cells) sum += vol[c]; mean /= sum; head /= sum; const cover = min(1, head / .006), rub = exp(-q * (1.3 + 3.4 * cover)), thick = .00000055 * (1 + 5 * cover) / (D * D);
    // it stays behind when the mug turns, and is taken along slowly
    this.spin += (turn - this.spin) * (1 - exp(-dt * (.45 + .9 * cover))); const lag = this.spin - turn, whirl = this.spin * this.spin; this.turned += lag * dt; const top = TALL - FLOOR - .004; let most = 0;
    for (let s = 0; s < n; s++) {
      for (const c of cells) { const i = c % N, k = Math.floor(c / N), H = h[c] + F[c] * .16;
        if (ox[c] > 0) { const e = c + 1, deep = min(DEEP, max(h[c], h[e])), a = -down * (h[e] + F[e] * .16 - H) / D + g.x + whirl * ((i + 1) * D - WIDE / 2), lap = (i ? fx[c - 1] : 0) + fx[c + 1] + (k ? fx[c - N] : 0) + (k < N - 1 ? fx[c + N] : 0) - 4 * fx[c]; fx[c] = (fx[c] + q * deep * a + lap * min(.2, q * thick * 60)) * rub; } else fx[c] = 0;
        if (oz[c] > 0) { const e = c + N, deep = min(DEEP, max(h[c], h[e])), a = -down * (h[e] + F[e] * .16 - H) / D + g.z + whirl * ((k + 1) * D - WIDE / 2), lap = (i ? fz[c - 1] : 0) + fz[c + 1] + (k ? fz[c - N] : 0) + (k < N - 1 ? fz[c + N] : 0) - 4 * fz[c]; fz[c] = (fz[c] + q * deep * a + lap * min(.2, q * thick * 60)) * rub; } else fz[c] = 0; }
      // nobody gives more than there is
      for (const c of cells) { let o = max(0, fx[c]) * ox[c] + max(0, fz[c]) * oz[c]; if (c % N) o += max(0, -fx[c - 1]) * ox[c - 1]; if (c >= N) o += max(0, -fz[c - N]) * oz[c - N]; const has = h[c] * vol[c] * D * .9; out[c] = o * q > has ? has / (o * q) : 1; }
      for (const c of cells) { if (ox[c] > 0) fx[c] *= fx[c] > 0 ? out[c] : out[c + 1]; if (oz[c] > 0) fz[c] *= fz[c] > 0 ? out[c] : out[c + N]; }
      let over = 0; for (const c of cells) { const i = c % N, d = (i ? fx[c - 1] * ox[c - 1] : 0) - fx[c] * ox[c] + (c >= N ? fz[c - N] * oz[c - N] : 0) - fz[c] * oz[c]; h[c] = max(0, h[c] + d * q / D / vol[c]); if (h[c] > top) { over += (h[c] - top) * vol[c]; h[c] = top; } } if (over > 0) { over /= sum; for (const c of cells) h[c] += over; }
    }
    // the head: carried by what is under it, spread by its own weight, thicker where it is churned
    const ff = this.n, fx_ = this.ax ||= new Float32Array(N * N), fz_ = this.az ||= new Float32Array(N * N); let churn = 0; for (const c of cells) { const i = c % N, a = i ? fx[c - 1] * ox[c - 1] : 0, b = fx[c] * ox[c], e = c >= N ? fz[c - N] * oz[c - N] : 0, l = fz[c] * oz[c], deep = max(.004, min(DEEP, h[c])); u[c] = (a + b) * .5 / deep; w[c] = (e + l) * .5 / deep; churn += (u[c] * u[c] + w[c] * w[c]) * vol[c]; most = max(most, abs(h[c] - mean)); } churn = sqrt(churn / sum);
    const slow = .82, cap = .45 * D / dt; for (const c of cells) { const i = c % N, face = (v, a, b) => { v = max(-cap, min(cap, v * slow)); return v * (v > 0 ? F[a] : F[b]) + (F[a] - F[b]) * .0011 * (1 + churn * 6); }; let d = 0; if (ox[c] > 0) d -= face((u[c] + u[c + 1]) * .5, c, c + 1) * ox[c]; if (i && ox[c - 1] > 0) d += face((u[c - 1] + u[c]) * .5, c - 1, c) * ox[c - 1]; if (oz[c] > 0) d -= face((w[c] + w[c + N]) * .5, c, c + N) * oz[c]; if (c >= N && oz[c - N] > 0) d += face((w[c - N] + w[c]) * .5, c - N, c) * oz[c - N]; ff[c] = max(0, F[c] + d * dt / D / vol[c]); }
    // it is stiff: a slope lies there for a long time, a heap does not
    for (let r = 0; r < 4; r++) { for (const c of cells) { const i = c % N; if (i < N - 1 && ox[c] > 0) { const d = ff[c] - ff[c + 1], k = min(.22, .03 + max(0, abs(d) / D - .16) * .5) * ox[c]; fx_[c] = d * k; } else fx_[c] = 0; if (oz[c] > 0) { const d = ff[c] - ff[c + N], k = min(.22, .03 + max(0, abs(d) / D - .16) * .5) * oz[c]; fz_[c] = d * k; } else fz_[c] = 0; } for (const c of cells) ff[c] = max(0, ff[c] + ((c % N ? fx_[c - 1] : 0) - fx_[c] + (c >= N ? fz_[c - N] : 0) - fz_[c]) / max(.3, vol[c])); }
    const shaken = max(0, churn - .05), make = mean > .003 ? dt * min(1, shaken * 5) * .014 * max(0, 1 - head / .030) : 0, fade = head > .0055 ? exp(-dt / 170) : exp(-dt / 900); const sink = 1 - exp(-dt * 2.2); for (const c of cells) { const f = ff[c], most = .003 + h[c] * .9; /* little beer carries little head */ if (f > most) ff[c] = f + (most - f) * sink; } for (const c of cells) F[c] = min(.045, ff[c] * fade + make * (.5 + 40 * abs(h[c] - mean))) * (mean > .0008 ? 1 : exp(-dt * .8));
    this.mean = mean; this.head = head; this.churn = churn; this.stir += (min(1, churn * 3.2) - this.stir) * (1 - exp(-dt * (churn * 3.2 > this.stir ? 6 : .35))); this.wild = most; this.wall(dt, g);
  }
  // what clings to the glass
  wall(dt, g) {
    const {film, wet, ring, h, F} = this, dy = TALL / WH, put = 1 - exp(-dt * 16), rinse = exp(-dt * 7), dry = exp(-dt / 5), run = min(.9, dt / dy * .016 * min(1.5, -g.y / 9.8));
    for (let a = 0; a < WA; a++) { const c = ring[a], t = a / WA * Math.PI * 2, H = FLOOR + h[c], T = H + F[c] + .0012, side = (g.x * -Math.sin(t) + g.z * Math.cos(t)) * dt * .0011 / (RI * Math.PI * 2 / WA), s = max(-.45, min(.45, side));
      for (let j = 0; j < WH; j++) { const y = (j + .5) * dy, i = j * WA + a; let v = film[i]; if (y < H - .001) { v *= rinse; wet[i] = 1; } else if (y < T) { v += (.66 - v) * put; wet[i] = 1; }
        else { const up = j < WH - 1 ? film[i + WA] : 0, k = run * v * v, m = run * up * up; v += up * m - v * k; /* what is thick runs down */ const from = film[j * WA + (a + (s > 0 ? WA - 1 : 1)) % WA], r = abs(s) * v; v += (from * from - v * v) * r; v -= dt * (v > .34 ? (v - .30) * .60 : v * .0035); wet[i] *= dry; }
        film[i] = max(0, v); } }
  }
  // for the picture card: how far from the middle height, how thick the head, how fast it moves
  paint() {
    const {h, F, u, w, pic, lace, film, wet, mean, near} = this, put = (c, o) => { const k = c * 4; pic[k] = half((h[o] - mean) * 16); pic[k + 1] = half(F[o] * 16); pic[k + 2] = half(u[o]); pic[k + 3] = half(w[o]); }; for (const c of this.cells) put(c, c); for (let i = 0; i < near.length; i += 2) put(near[i], near[i + 1]);
    for (let i = 0; i < WA * WH; i++) { lace[i * 4] = film[i] * 255; lace[i * 4 + 1] = wet[i] * 255; } }
  // how much is left, of a mug that was filled so high
  left(full) { return this.mean / full; }
}

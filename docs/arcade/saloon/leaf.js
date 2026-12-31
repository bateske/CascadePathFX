// What a leaf does on its way over. It is not moved along a curve: it is a sheet of rag paper that somebody takes by the edge.
// The finger leads, the rest is dragged along and bends, the far corner comes last. Past the middle it is let go. It falls as
// far as the air lets it, the edge flaps once, and it lies down on a cushion that has to get out from under it first. The next
// leaf clings to it for a moment and drops back. All of it is reckoned at thirteen by seven places on each leaf; what is
// known of a place is only how far over it is, from 0 on the right to 1 on the left, so a leaf can neither stretch nor tear.
const NA = 13, NB = 7, N = NA * NB, DA = 1 / (NA - 1), DB = 1 / (NB - 1), {PI, sin, cos, exp, abs, min, max, floor, ceil} = Math, mix = (a, b, k) => a + (b - a) * k;
// how stiff along and across, how much is lost in bending; weight, air, and what a finger holds with
const STIFF = 46, TWIST = 30, LOSS = .11, WEIGHT = 13, AIR = 8.2, GRIP = 7000, PULL = 900, CLING = 26;

export class Leaves {
  constructor(all, ns, nv, even) {
    this.all = all; this.f = new Float32Array(N); this.time = 0; this.ns = ns; this.nv = nv; this.row = new Float32Array(NA); this.out = new Float32Array((ns + 1) * (nv + 1)); for (const a of all) Object.assign(a, {T: new Float32Array(N), V: new Float32Array(N), awake: false, hand: null, grab: null, free: 0, luck: a.i * 1.7, down: true});
    const four = (x, n) => { const i = min(n - 2, floor(x)), f = x - i, g = f * f, h = g * f, at = k => max(0, min(n - 1, k)); return [at(i - 1), i, i + 1, at(i + 2), (-h + 2 * g - f) / 2, (3 * h - 5 * g + 2) / 2, (-3 * h + 4 * g + f) / 2, (h - g) / 2]; }, u = i => (i / ns) ** 1.35;
    this.along = Array.from({length: ns + 1}, (_, i) => four((i ? (u(i) + u(i - 1)) / 2 : 0) * (NA - 1), NA)); this.up = Array.from({length: nv + 1}, (_, j) => four(even(j / nv, 1.6) * (NB - 1), NB));
  }
  // lies where it is told to, at once
  put(a, t) { a.T.fill(t); a.V.fill(0); a.t = t; a.awake = false; a.hand = a.grab = null; a.free = 0; }
  edge(a, v) { const y = max(0, min(NB - 1.001, v * (NB - 1))), b = floor(y); return mix(a.T[b * NA + NA - 1], a.T[b * NA + NA * 2 - 1], y - b); }
  hold(v) { const g = new Float32Array(N); for (let b = 0; b < NB; b++) for (let i = 0; i < NA; i++) g[b * NA + i] = exp(-(((1 - i * DA) / .13) ** 2) - ((b * DB - v) / .15) ** 2); return g; }
  // somebody turns it. v: how high up the edge the finger is. quick: one of many, run off under the thumb
  turn(a, to, {wait = 0, long = .7, quick = false, v = .2} = {}) { a.at = 0; a.wait = wait; a.quick = quick; a.grab = null; a.hand = null; a.next = {to, long, v}; a.heard = false; }
  // somebody has it between two fingers and has not made up their mind
  take(a, v) { a.at = 1; a.hand = null; a.awake = true; a.free = 0; a.luck += 1.3; const H = this.edge(a, v); a.grab = {H, v: 0, at: v, row: Float32Array.from({length: NB}, (_, b) => exp(-(((b * DB - v) / .20) ** 2)))}; return a.grab; }

  // cap: how far the cover lets them. heard(a, what): when it leaves and when it is down. Says whether anything has moved
  step(dt, cap, heard) {
    dt = min(dt, .05); const n = max(1, ceil(dt * 300)), h = dt / n, all = this.all; let any = false, flow = 0;
    for (let k = 0; k < n; k++) {
      this.time += h;
      for (const a of all) { if (a.at < 1 && a.next && (a.wait -= h) <= 0) { const {to, long, v} = a.next, from = this.edge(a, v); a.next = null; a.to = to; a.awake = true; a.free = 0; a.down = false; a.luck += 2.1; a.hand = {g: this.hold(v), u: 0, from, goal: a.to ? .80 : .20, long: long * max(.45, abs(a.to - from))}; heard(a, 'off'); } if (a.awake) this.push(a, h); }
      this.meet(h); if (cap < 1) for (const a of all) for (let q = 0; q < N; q++) if (a.T[q] > cap) { a.T[q] = cap; a.V[q] = min(a.V[q], 0); }
    }
    for (const a of all) if (a.awake) { any = true; let far = 0, fast = 0, sum = 0; for (let q = 0; q < N; q++) { far = max(far, abs(a.to - a.T[q])); fast = max(fast, abs(a.V[q])); sum += a.T[q]; } flow += sum / N - a.t; a.t = sum / N; if (!a.down && !a.hand && !a.grab && abs(a.to - a.t) < .045) { a.down = true; heard(a, 'down'); } if (!a.hand && !a.grab && !a.next && (far < .0012 && fast < .05 || a.free > 2.2)) { this.put(a, a.to); a.at = 1; } }
    this.flow = dt > 0 ? flow / dt : 0; /* leaves in a second, to the left: what the book feels of it */ return any;
  }
  // held by its edge: how far each row's end is from where the finger is. That pulls at all of the row, and it comes along nearly straight
  pull(a, d) { d.x ||= new Float32Array(NB); d.z ||= new Float32Array(NB); const X = cos(PI * d.H) * .985, Z = sin(PI * d.H) * .985; for (let b = 0; b < NB; b++) { let x = 0, z = 0; for (let i = 0; i < NA; i++) { const w = i && i < NA - 1 ? DA : DA / 2, t = PI * a.T[b * NA + i]; x += cos(t) * w; z += sin(t) * w; } d.x[b] = X - x; d.z[b] = Z - z; } }
  push(a, h) {
    const {T, V} = a, f = this.f, d = a.grab || a.hand; let H = 0, Hv = 0; if (a.grab) this.pull(a, d); else if (d) { const u = d.u = min(1, d.u + h / d.long), e = d.goal - d.from; H = d.from + e * (.75 * u + .25 * u * u * (3 - 2 * u)); Hv = e * (.75 + 1.5 * u * (1 - u)) / d.long; } else a.free += h;
    const g = d?.g, will = 3 + 40 * a.free, wind = a.quick ? 5 : 13, w1 = this.time * 11 + a.luck * 5, w2 = this.time * 17.3 + a.luck * 9;
    for (let b = 0; b < NB; b++) for (let i = 0; i < NA; i++) {
      const q = b * NA + i, t = T[q], v = V[q], w = i * DA, l = i ? q - 1 : q, r = i < NA - 1 ? q + 1 : q, o = b ? q - NA : q, u = b < NB - 1 ? q + NA : q, over = sin(PI * t);
      let F = (STIFF * (T[l] + T[r] - 2 * t) + LOSS * (V[l] + V[r] - 2 * v)) / (DA * DA) + (TWIST * (T[o] + T[u] - 2 * t) + LOSS * .5 * (V[o] + V[u] - 2 * v)) / (DB * DB) - WEIGHT * cos(PI * t) * (.35 + .65 * w) - (1.2 + AIR * w) * v + (a.grab ? d.row[b] * (PULL * (d.z[b] * cos(PI * t) - d.x[b] * sin(PI * t)) - 26 * (v - d.v)) : 0) + wind * w * w * over * (sin(w1 + b * 1.1 - w * 3) + .6 * sin(w2 - b * 1.7 - w * 5)); // it flaps, and never twice alike
      if (g) F += g[q] * (GRIP * (H - t) + 125 * (Hv - v)); else if (!d) { const e = a.to - t, c = 1 - abs(e) / .24; F += will * e; if (c > 0 && e * v > 0) F -= 34 * c * c * v; } // the air under it is in no hurry
      f[q] = F;
    }
    for (let q = 0; q < N; q++) { V[q] += f[q] * h; T[q] += V[q] * h; if (T[q] < 0) { T[q] = 0; V[q] *= -.12; } else if (T[q] > 1) { T[q] = 1; V[q] *= -.12; } }
    if (a.hand && a.hand.u > .88) a.hand = null; // that will do
  }
  // no leaf goes through another: they keep their order, and what meets moves on together. One that leaves in a hurry takes its neighbour a little way along
  meet(h) {
    for (let k = 0; k < this.all.length - 1; k++) {
      const a = this.all[k], b = this.all[k + 1]; if (!a.awake && !b.awake) continue; const lone = !a.quick && !b.quick; let pull = 0;
      for (let q = 0; q < N; q++) { const t = a.T[q], s = b.T[q], gap = .012 * sin(PI * (t + s) / 2); if (t - s < gap) { const m = (t + s) / 2, v = (a.V[q] + b.V[q]) / 2; a.T[q] = min(1, m + gap / 2); b.T[q] = max(0, m - gap / 2); a.V[q] = b.V[q] = v; if (!a.awake && a.T[q] < a.to - 1e-3) a.awake = true; if (!b.awake && b.T[q] > b.to + 1e-3) b.awake = true; }
        else if (lone) { const w = q % NA * DA, v = a.V[q] - b.V[q]; if (v <= 0) continue; const c = CLING * w * v * exp(-(t - s) / .05) * h; if (a.V[q] > 0 && !b.to && !b.hand && !b.grab) { b.V[q] += c; pull = max(pull, c); if (c > 2e-3 && !b.awake) { b.awake = true; b.free = 0; b.down = true; } } else if (b.V[q] < 0 && a.to && !a.hand && !a.grab) { a.V[q] -= c; if (c > 2e-3 && !a.awake) { a.awake = true; a.free = 0; a.down = true; } } } }
      if (!a.awake) a.V.fill(0); if (!b.awake) b.V.fill(0);
    }
  }
  // the same for every point it is drawn with, smoothly
  spread(a) { const {out, row, ns, nv} = this, T = a.T; for (let j = 0; j <= nv; j++) { const [b0, b1, b2, b3, y0, y1, y2, y3] = this.up[j]; for (let i = 0; i < NA; i++) row[i] = T[b0 * NA + i] * y0 + T[b1 * NA + i] * y1 + T[b2 * NA + i] * y2 + T[b3 * NA + i] * y3; for (let i = 0; i <= ns; i++) { const [a0, a1, a2, a3, x0, x1, x2, x3] = this.along[i]; out[j * (ns + 1) + i] = max(0, min(1, row[a0] * x0 + row[a1] * x1 + row[a2] * x2 + row[a3] * x3)); } } return out; }
}

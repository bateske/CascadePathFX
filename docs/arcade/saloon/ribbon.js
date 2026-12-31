// The ribbon in the notebook is a piece of cloth: a net of points, three abreast, that keep their distance from one another,
// have a weight, rub on the paper and hang from a knot. Whoever takes hold of it can lay it wherever it will reach. When a
// leaf turns it is swept back to where it belongs, for nobody wants to shut a book on a crease.
const COLS = 3, RATE = 480, {sqrt, exp, max, min, abs, floor} = Math;

export class Cloth {
  // rows: how far each lies from the knot, and how wide it is there
  constructor(rows) {
    this.m = rows.length; const n = this.n = this.m * COLS; this.p = new Float64Array(n * 3); this.q = new Float64Array(n * 3); this.v = new Float64Array(n * 3); this.home = new Float64Array(n * 3); this.was = new Float64Array(n * 3); this.lift = new Float64Array(this.m); this.far = rows.map(r => r.l); this.held = null; this.still = this.idle = 0; this.first = 1; this.old = new Float64Array(n * 3);
    // what holds it together: threads along and across, and slanting ones, which let it lie askew a little; and a stiffness, or it would be water
    const tie = this.tie = [], at = (j, i) => j * COLS + i, add = (a, b, l, soft) => tie.push([a * 3, b * 3, l, soft]), side = (j, i) => (i - 1) * rows[j].wide / 2, dist = (j, i, k, h) => Math.hypot(rows[k].l - rows[j].l, side(k, h) - side(j, i));
    for (let j = 0; j < this.m; j++) { for (let i = 0; i < COLS; i++) if (j) add(at(j - 1, i), at(j, i), dist(j - 1, i, j, i), 0); for (let i = 1; i < COLS; i++) { add(at(j, i - 1), at(j, i), dist(j, i - 1, j, i), 0); if (j) { add(at(j - 1, i - 1), at(j, i), dist(j - 1, i - 1, j, i), 1.5); add(at(j - 1, i), at(j, i - 1), dist(j - 1, i, j, i - 1), 1.5); } } add(at(j, 0), at(j, 2), rows[j].wide, .4); if (j > 1) for (let i = 0; i < COLS; i++) add(at(j - 2, i), at(j, i), dist(j - 2, i, j, i), 12); if (j > 4) add(at(j - 5, 1), at(j, 1), rows[j].l - rows[j - 5].l, 60); }
  }
  reset() { this.p.set(this.home); this.q.set(this.home); this.was.set(this.home); this.v.fill(0); this.held = null; this.still = this.idle = 0; }
  middle(j, a = this.p) { const k = (j * COLS + 1) * 3; return [a[k], a[k + 1], a[k + 2]]; }
  // how far it is from where it belongs, over the paper
  strayed(foot) { let d = 0; for (let j = 1; j < this.m; j++) { const a = this.middle(j), b = this.middle(j, this.home); if (b[1] > foot || a[1] > foot + .003) d = max(d, Math.hypot(a[0] - b[0], a[1] - b[1])); } return d; }
  // which row a ray passes, if it comes closer than r
  near(o, d, r, from = 1) { let best = r, row = -1; for (let j = from; j < this.m; j++) { const [x, y, z] = this.middle(j), t = (x - o.x) * d.x + (y - o.y) * d.y + (z - o.z) * d.z, e = Math.hypot(o.x + d.x * t - x, o.y + d.y * t - y, o.z + d.z * t - z); if (e < best) { best = e; row = j; } } return row; }
  take(j) { this.held = {j, at: this.middle(j), to: null}; this.still = this.idle = 0; }
  drop() { this.held = null; this.still = this.idle = 0; }

  // swept: a leaf is on its way, and what lies on the paper goes with it. loose: the first row that nothing presses down.
  // ground(x, y): how high it is there. foot: where the paper ends. brink(x, y): whether an edge is near. exit(x, y): the
  // nearest way out from under it. walls(p, k): keeps a point between the covers while they move.
  // edge: the place that what is held must be led round, if it comes from between the leaves
  step(dt, {swept, loose, ground, foot, brink, exit, walls, edge = null, weight = 5.5}) {
    const {p, q, v, home, was, m, n, tie, held} = this, steps = max(1, min(16, Math.round(dt * RATE))), h = dt / steps, w = new Uint8Array(n).fill(1), first = this.first = max(1, loose), go = [0, 0, 0];
    for (let j = 0; j < m; j++) for (let i = 0; i < COLS; i++) { const a = j * COLS + i, k = a * 3, pinned = j < first; if (pinned) w[a] = 0; if (!swept && !pinned) continue; const back = 1 - exp(-dt * (pinned ? swept ? 15 : 30 : p[k + 1] < foot ? 5 : 15)), stray = Math.hypot(p[k] - was[k], p[k + 1] - was[k + 1]); for (let c = 0; c < 3; c++) { p[k + c] += home[k + c] - was[k + c]; p[k + c] += (home[k + c] - p[k + c]) * (j ? back : 1); } if (swept && stray > .003 && p[k + 1] > foot) p[k + 2] = max(p[k + 2], home[k + 2] + min(.012, stray * .3)); }
    was.set(home); this.over(); this.idle = held || swept ? 0 : this.idle + dt; this.old.set(p);
    if (held) { const a = this.middle(first - 1), reach = (this.far[held.j] - this.far[first - 1]) * .985; for (let c = 0; c < 3; c++) go[c] = held.to ? held.to[c] : held.at[c];
      for (let i = 0; i < 4; i++) { const l = this.way(a, go, ground); if (l <= reach) break; const f = reach / l; go[0] = a[0] + (go[0] - a[0]) * f; go[1] = a[1] + (go[1] - a[1]) * f; const g = ground(go[0], go[1]); go[2] = max(a[2] + (go[2] - a[2]) * f, g < -1 ? -9 : g + .003); }
      if (edge && go[1] > foot - .001) { const b = edge(a), left = max(.0004, reach - Math.hypot(b[0] - a[0], b[1] - a[1], b[2] - a[2])), d = Math.hypot(go[0] - b[0], go[1] - b[1], go[2] - b[2]), f = min(1, left / (d || 1)); for (let c = 0; c < 3; c++) go[c] = b[c] + (go[c] - b[c]) * f; } w[held.j * COLS + 1] = 0; }
    const near = [], every = []; if (!swept) for (let j = first; j < m; j++) { const a = this.middle(j - 1), b = this.middle(j); if (j === first) continue; /* it only just comes out of the knot, or from between the leaves */ every.push(j); if (brink(a[0], a[1]) || brink(b[0], b[1])) near.push(j); }
    const damp = exp(-h * 5), k2 = 1 - exp(-h * 40);
    for (let s = 0; s < steps; s++) {
      for (let a = 0, k = 0; a < n; a++, k += 3) { q[k] = p[k]; q[k + 1] = p[k + 1]; q[k + 2] = p[k + 2]; if (!w[a]) continue; const on = !swept && ground(p[k], p[k + 1]) > -1; v[k] *= damp; v[k + 1] = v[k + 1] * damp - weight * (on ? .52 : .95) * h; v[k + 2] = v[k + 2] * damp - weight * (on ? .85 : .16) * h; /* the book leans back a little in the hand */ p[k] += v[k] * h; p[k + 1] += v[k + 1] * h; p[k + 2] += v[k + 2] * h; }
      if (held) { const b = held.at, f = min(k2, 1.8 * h / (Math.hypot(go[0] - b[0], go[1] - b[1], go[2] - b[2]) || 1)); for (let c = 0; c < 3; c++) b[c] += (go[c] - b[c]) * f; b[2] = max(b[2], ground(b[0], b[1]) + .0022); const k = (held.j * COLS + 1) * 3; for (let c = 0; c < 3; c++) p[k + c] = b[c]; }
      for (const [a, b, l, soft] of tie) { const wa = w[a / 3], wb = w[b / 3]; if (!wa && !wb) continue; const x = p[b] - p[a], y = p[b + 1] - p[a + 1], z = p[b + 2] - p[a + 2], d = sqrt(x * x + y * y + z * z) || 1e-9, f = (d - l) / d / (wa + wb + soft); if (wa) { p[a] += x * f; p[a + 1] += y * f; p[a + 2] += z * f; } if (wb) { p[b] -= x * f; p[b + 1] -= y * f; p[b + 2] -= z * f; } }
      this.taut(first - 1, first, m, w); if (held) { this.taut(held.j, held.j + 1, m, w); this.taut(held.j, first, held.j, w); }
      if (swept) for (let k = first * COLS * 3; k < n * 3; k += 3) walls(p, k); else { for (let a = first * COLS; a < n; a++) if (w[a]) this.rest(a * 3, floor(a / COLS), ground, exit); this.span(s < steps - 1 ? near : every, ground, w); }
      for (let k = 0; k < n * 3; k++) v[k] = (p[k] - q[k]) / h;
    }
    // Threads rub on one another. Whatever still pulls it to and fro a second after it was let go is given less and less, and then it lies
    const keep = 1 - min(1, max(0, (this.idle - .7) / .9)); if (keep < 1) for (let k = first * COLS * 3; k < n * 3; k++) { p[k] = this.old[k] + (p[k] - this.old[k]) * keep; v[k] *= keep; }
    let fast = 0; for (let k = first * COLS * 3; k < n * 3; k++) fast = max(fast, abs(v[k])); this.still = held || swept || fast > .016 ? 0 : this.still + 1; return this.still < 24;
  }
  // how long the way is from a to b, if whatever lies between them has to be climbed
  way(a, b, ground) { let l = 0, x = a[0], y = a[1], z = a[2]; for (let i = 1; i <= 20; i++) { const f = i / 20, u = a[0] + (b[0] - a[0]) * f, v = a[1] + (b[1] - a[1]) * f, w = max(a[2] + (b[2] - a[2]) * f, i < 20 ? ground(u, v) + .0006 : -9); l += Math.hypot(u - x, v - y, w - z); x = u; y = v; z = w; } return l; }
  // it does not stretch, however hard one pulls
  taut(from, a, b, w) { const p = this.p, [x, y, z] = this.middle(from); for (let j = a; j < b; j++) { const l = abs(this.far[j] - this.far[from]) * 1.012 + .0002; for (let i = 0; i < COLS; i++) { const e = j * COLS + i, k = e * 3; if (!w[e]) continue; const dx = p[k] - x, dy = p[k + 1] - y, dz = p[k + 2] - z, d = sqrt(dx * dx + dy * dy + dz * dz), r = l + (i === 1 ? 0 : .0004); if (d > r) { const f = r / d; p[k] = x + dx * f; p[k + 1] = y + dy * f; p[k + 2] = z + dz * f; } } } }
  // paper beneath it: it cannot go through, and it does not slip unless it is pulled
  rest(k, j, ground, exit) {
    const p = this.p, q = this.q, x = p[k], y = p[k + 1], g = ground(x, y); if (g < -1) return; const top = g + .00036 + this.lift[j], deep = top - p[k + 2]; if (deep <= 0) return;
    if (deep > .0010) { const [gap, u, v] = exit(x, y); if (gap < deep) { p[k] = u; p[k + 1] = v; q[k] += u - x; q[k + 1] += v - y; return; } } // inside the leaves, and an edge is nearer than their top: it goes round the edge
    const r = (ground(x + .0008, y) - ground(x - .0008, y)) / .0016, s = abs(r) < 2 ? r : 0, l = 1 / sqrt(1 + s * s), d = deep * l, nx = -s * l; p[k] += nx * d; p[k + 2] += l * d;
    const dx = p[k] - q[k], dy = p[k + 1] - q[k + 1], dz = p[k + 2] - q[k + 2], dn = dx * nx + dz * l; if (dn > 0) { q[k] += nx * dn; q[k + 2] += l * dn; } /* paper does not throw it back */ const tx = dx - nx * dn, tz = dz - l * dn, t = sqrt(tx * tx + dy * dy + tz * tz), rub = min(1, .95 * d / (t || 1e-12)); p[k] -= tx * rub; p[k + 1] -= dy * rub; p[k + 2] -= tz * rub;
  }
  // and what lies between two points goes over an edge as well, not through it
  span(rows, ground, w) { const p = this.p, q = this.q; for (const j of rows) for (let i = 0; i < COLS; i++) { const b = j * COLS + i, a = b - COLS, A = a * 3, B = b * 3; for (const f of [.25, .5, .75]) { const e = 1 - f, deep = ground(p[A] * e + p[B] * f, p[A + 1] * e + p[B + 1] * f) + .0003 + this.lift[j] - p[A + 2] * e - p[B + 2] * f; if (deep <= 0 || deep > .012) continue; const wa = w[a] ? e : 0, wb = w[b] ? f : 0, s = wa * e + wb * f; if (s < .05) continue; p[A + 2] += deep * wa / s; p[B + 2] += deep * wb / s; if (w[a]) q[A + 2] = max(q[A + 2], p[A + 2]); if (w[b]) q[B + 2] = max(q[B + 2], p[B + 2]); /* it is stopped, not thrown */ } } }
  // where it crosses itself, the end nearer to the hand lies on top
  over() { const L = this.lift; for (let j = 0; j < this.m; j++) { const a = this.middle(j); let on = 0; for (let i = 0; i < j - 4; i++) { const k = (i * COLS + 1) * 3, d = Math.hypot(a[0] - this.p[k], a[1] - this.p[k + 1]); if (d < .0066) on = max(on, L[i] + .0009 * min(1, (.0066 - d) / .0016)); } L[j] += (on - L[j]) * .35; } }
}

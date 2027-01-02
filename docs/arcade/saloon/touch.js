// Everything in the bar that a hand can move. A ray from the pointer finds what it touches; each thing
// then behaves as itself: bottles rock against their neighbours and their drink sloshes, the mug
// is lifted and set down, the piano plays, the candle goes out, the poster comes off its nail.
import * as T from './vendor/three.js';
import {pitch} from './sound.js';
const KEY = new Map(); for (let i = 0; i < 52; i++) for (const black of [false, true]) if (!black || ![1, 4].includes(i % 7)) KEY.set(pitch(i, black), {i, black}); // which key a note is
import {Burn} from './burn.js';

const V = (x = 0, y = 0, z = 0) => new T.Vector3(x, y, z), M = () => new T.Matrix4(), sat = x => Math.max(0, Math.min(1, x)), ease = x => { x = sat(x); return x * x * (3 - 2 * x); }, mix = (a, b, k) => a + (b - a) * k, rnd = (a, b) => a + Math.random() * (b - a);
const UP = V(0, 1, 0), RADIUS = [.039, .037, .0485, .030, .0275], TALL = [.299, .348, .248, .217, .0665];

export class Touch {
  constructor(S, eye, sound, spot) {
    this.S = S; this.eye = eye; this.sound = sound; this.spot = spot; this.held = null; this.hover = null; this.o = V(); this.d = V(); this.busy = 0; const n = S.nodes;
    // ---- bottles and glasses
    this.bottles = S.book.bottles.map((b, i) => { const e = b.m, k = Math.hypot(e[0], e[1], e[2]), home = new T.Matrix4().fromArray(e); const r = RADIUS[b.shape] * k, h = TALL[b.shape] * k, own = Math.abs(Math.sin(i * 12.9898 + 4.1) * 43758.5453) % 1 - .5, mass = Math.PI * r * r * h * 720; /* in ordinary bottles: how much more there is of it. All else follows from that */ return {b, k, mass, home, at: V(e[12], e[13], e[14]), r, h, turn: M().extractRotation(home), back: M().extractRotation(home).invert(), x: 0, z: 0, vx: 0, vz: 0, lift: 0, sx: 0, sz: 0, ux: 0, uz: 0, rough: 0, awake: false, glass: b.shape === 4, near: [], pace: 14.5 * mass ** -.52 * (1 + own * .10), dull: 3.5 * mass ** -.40 * (1 - own * .16), size: b.shape === 4 ? .55 * (1 + own * .16) : mass ** .52 * (1 + own * .12)}; }); // a heavy one rocks slowly, for a long time, and rings low; a small one is quick, high and soon done. No two are quite alike
    for (const p of this.bottles) for (const q of this.bottles) if (p !== q && Math.abs(p.at.y - q.at.y) < .05) { const d = Math.hypot(p.at.x - q.at.x, p.at.z - q.at.z); if (d < p.r + q.r + .05) p.near.push({q, x: (q.at.x - p.at.x) / d, z: (q.at.z - p.at.z) / d, gap: Math.max(.001, d - p.r - q.r)}); }
    // ---- the piano
    const {n: count, pitch: w, deep} = S.book.keys; this.keys = {count, w, deep}; this.white = M().copy(n.white.home).invert(); this.lid = {a: 0, v: 0, shut: false}; this.fallBack = M().copy(n.fall.home).invert(); this.keyState = new Map(); this.data = S.keys.image.data;
    // ---- the rest
    this.stool = {y: 0, vy: 0, goal: 0, turn: 0, up: 0, lifted: 0, x: 0, z: 0, tx: 0, tz: 0}; this.candle = {lit: true, level: 1, lean: V(0, 1, 0), at: V().setFromMatrixPosition(n.candle.home), to: V(), v: V(), held: null, way: null, tx: 0, tz: 0, still: true}; this.poster = {k: 0, out: false, rx: 0, ry: 0}; this.mug = {t: -1}; this.feet = {soft: 0, loud: 0}; const f = S.book.flames[S.candle.i].at; this.wick = V(...f); this.candle.home = this.candle.at.clone(); this.candle.up = this.wick.clone().sub(this.candle.at); this.burn = new Burn(S, (what, k) => sound[what === 'burn' ? 'burn' : what]?.(k)); this.toys = S.book.touch || {}; this.boy = {out: false, k: 0, hue: 0, rx: 0, ry: 0, dist: .3}; this.clock = {t: -1, long: 9}; this.m = M(); this.m2 = M(); this.e = new T.Euler(); this.q = V(); this.play = new Map();
    // ---- what a candle in the hand has to go around: rods and boxes that stand upright
    const rod = (x, z, r, y, top, more) => ({x, z, r, y, top, ...more}), box = (x0, x1, z0, z1, y, top, sides) => ({box: true, x0, x1, z0, z1, y, top, sides}), e = k => n[k].home.elements;
    this.solids = [box(-.535, .535, -.74, .11, 0, 2.05, 'xXZ'), box(-.545, .545, -.74, .39, 0, 1.02, 'xXZ'), box(1.12, 3.2, -2.95, -2.27, 0, this.candle.home.y, 'xZ'), box(1.12, 3.2, -2.95, -1.92, 0, .86, 'xZ'), box(-3.2, -1.63, -6, 1.3, 0, 1.105, 'X'),
      ...this.bottles.filter(p => p.at.x + p.r > -2.56).map(p => rod(p.at.x, p.at.z, p.r, p.at.y - .02, p.at.y + p.h)), rod(e('mug')[12], e('mug')[14], .068, 1.08, 1.245, {tin: true}), rod(e('stool')[12], e('stool')[14], .19, 0, .60, {stool: true}), ...S.book.glass.filter(q => !q.out).map(q => rod(e(q.node)[12], e(q.node)[14], .16 * q.k, e(q.node)[13] - 1.0 * q.k, e(q.node)[13]))];
    if (this.toys.boy) this.solids.push(rod(e('boy')[12] - .008, e('boy')[14] - .008, .056, 1.08, 1.105 + this.toys.boy.h, {boy: true}));
    // the family waits behind its doors
    if (this.toys.clock) S.pose('parade', M().copy(n.parade.home).multiply(M().makeRotationY(this.toys.clock.within)));
  }
  // Out of whatever it has got into, by the shortest way that leads out; onto it if that is a finger's breadth.
  clear(p, wide = .054, high = .27) {
    let hit = null; for (let k = 0; k < 4; k++) { let any = false; for (const o of this.solids) {
      if (p.y >= o.top - .001 || p.y + high <= o.y || o.boy && this.boy.k > 0) continue; let x, z, need;
      if (o.box) { const cx = Math.max(o.x0, Math.min(o.x1, p.x)), cz = Math.max(o.z0, Math.min(o.z1, p.z)); x = p.x - cx; z = p.z - cz; const d = Math.hypot(x, z); if (d >= wide) continue; if (d > 1e-5) { need = wide - d; x /= d; z /= d; } else { const w = {x: p.x - o.x0, X: o.x1 - p.x, z: p.z - o.z0, Z: o.z1 - p.z}, s = [...o.sides].sort((a, b) => w[a] - w[b])[0]; need = w[s] + wide; x = s === 'x' ? -1 : s === 'X' ? 1 : 0; z = s === 'z' ? -1 : s === 'Z' ? 1 : 0; } }
      else { const s = o.stool ? this.stool : null; x = p.x - o.x - (s?.x || 0); z = p.z - o.z - (s?.z || 0); const d = Math.hypot(x, z); need = o.r + wide - d; if (need <= 0) continue; if (d > 1e-5) { x /= d; z /= d; } else { x = 0; z = 1; } }
      any = true; hit = o; if (o.top - p.y < .022) p.y = o.top; else { p.x += x * need; p.z += z * need; } } if (!any) break; } return hit;
  }
  // One step of the way to where the hand wants it. It slides along what it meets, and where that leads nowhere it is lifted over.
  go(p, to, dt, rate) {
    const c = this.candle, g = to.clone(), q = V(); this.clear(g); if (c.over) { let open = true; for (let i = 0; open && i <= 14; i++) { q.lerpVectors(p, g, i / 14); q.y = g.y; open = !this.clear(q); } if (open) c.over = 0; else g.y = Math.max(g.y, c.over); }
    const far = p.distanceTo(g), len = Math.min(far * (1 - Math.exp(-dt * rate)), 4.2 * dt), n = Math.max(1, Math.min(48, Math.ceil(len / .010))), flat = () => Math.hypot(g.x - p.x, g.z - p.z), before = flat(); let hit = null; for (let i = 0; i < n; i++) { const d = p.distanceTo(g); if (d < 1e-6) break; p.addScaledVector(q.subVectors(g, p), Math.min(1, len / n / d)); hit = this.clear(p) || hit; }
    c.stuck = hit && before > .03 && before - flat() < len * .25 ? (c.stuck || 0) + dt : Math.max(0, (c.stuck || 0) - dt * 2); if (hit && c.stuck > .09 && hit.top - p.y < .52) { c.over = hit.top + .014; c.stuck = 0; } return far;
  }
  aim(x, y) { const e = this.eye, a = x / innerWidth * 2 - 1, b = 1 - y / innerHeight * 2; this.o.copy(e.at); this.d.copy(e.ray[0]).multiplyScalar(a).addScaledVector(e.ray[1], b).add(e.ray[2]).normalize(); }
  // where the ray meets a box that lies in a space of its own
  box(back, lo, hi) { const o = this.o.clone().applyMatrix4(back), d = this.d.clone().transformDirection(back); let a = 0, b = 99; for (const k of ['x', 'y', 'z']) { let p = (lo[k] - o[k]) / d[k], q = (hi[k] - o[k]) / d[k]; if (p > q) [p, q] = [q, p]; a = Math.max(a, p); b = Math.min(b, q); } return a < b && a > 0 ? {t: a, at: o.addScaledVector(d, a)} : null; }
  rod(c, r, h) { const {o, d} = this, x = o.x - c.x, z = o.z - c.z, A = d.x * d.x + d.z * d.z, B = x * d.x + z * d.z, D = B * B - A * (x * x + z * z - r * r); if (D < 0) return null; let t = (-B - Math.sqrt(D)) / A, y = o.y + d.y * t - c.y; if (y > h && d.y < 0) { t = (h + c.y - o.y) / d.y; if ((x + d.x * t) ** 2 + (z + d.z * t) ** 2 > r * r) return null; y = h; } return t > 0 && y > 0 && y <= h ? {t, at: V(o.x + d.x * t, y, o.z + d.z * t)} : null; }
  // what lies under the pointer
  find(x, y) {
    this.aim(x, y); const S = this.S, n = S.nodes; if (this.sheets?.out) return this.sheets.under(x, y); if (this.cards?.held) return this.cards.under(x, y); if (this.poster.out) return {kind: 'poster', t: .1}; if (this.boy.out) return {kind: 'boy', t: .1}; if (this.beer?.held) return {kind: 'beer', t: .1, on: this.beer.under((m, lo, hi) => this.box(m, lo, hi))}; let best = null; const offer = (hit, kind, more) => { if (hit && (!best || hit.t < best.t)) best = {kind, ...hit, ...more}; };
    { const s = S.book.screen; let c = (s.z - this.o.z) / this.d.z, px = 0, py = 0; for (let i = 0; i < 4; i++) { px = this.o.x + this.d.x * c - s.x; py = this.o.y + this.d.y * c - s.y; c = (s.z - (px * px + py * py) / (2 * s.round) - this.o.z) / this.d.z; } if (Math.abs(px) < s.a && Math.abs(py) < s.b) return {kind: 'screen', t: c, u: px / s.a / 2 + .5, v: py / s.b / 2 + .5}; // the glass is round
      c = -this.o.z / this.d.z; px = this.o.x + this.d.x * c; py = this.o.y + this.d.y * c; if (Math.abs(px) < .53 && py < 1.92 && py > .1) return null; }
    { const p = this.pane('alley'); if (p) offer(p, 'pane'); }
    for (const p of this.bottles) offer(this.rod(p.at, p.r * 1.12, p.h), p.glass ? 'glass' : 'bottle', {p});
    offer(this.rod(V(n.mug.home.elements[12], 1.105, n.mug.home.elements[14]), .062, .135), 'mug'); if (!this.burn.burning) offer(this.box(this.m.copy(n.poster.home).invert(), V(-.225, -.30, -.02), V(.225, .30, .02)), 'poster');
    offer(this.rod(V(this.wick.x, this.wick.y - .205, this.wick.z), .052, .255), 'candle');
    const {count, w, deep} = this.keys, open = this.lid.a < .3; if (open) { const h = this.box(this.white, V(0, -.03, .012), V(count * w, .026, deep)); if (h) offer(h, 'key', this.key(h.at)); }
    { const a = this.box(this.m.copy(n.fall.m).invert(), V(-.76, -.004, -.014), V(.76, .197, .036)); offer(a, 'fall'); }
    offer(this.sheets?.find((m, lo, hi) => this.box(m, lo, hi)), 'sheet'); offer(this.cards?.find((m, lo, hi) => this.box(m, lo, hi)), 'card'); offer(this.beer?.find((m, lo, hi) => this.box(m, lo, hi)), 'beer');
    for (const k of ['soft', 'loud']) offer(this.box(this.m.copy(n[k].home).invert(), V(-.035, -.03, -.03), V(.035, .04, .13)), 'pedal', {k});
    if (this.toys.boy) { const {w, h} = this.toys.boy; offer(this.box(this.m.copy(n.boy.home).invert(), V(-w, 0, -.004), V(w, h, .014)), 'boy'); offer(this.box(this.m.copy(n.clock.home).invert(), V(...this.toys.clock.lo), V(...this.toys.clock.hi)), 'clock'); }
    const s = this.stool, c = V(n.stool.home.elements[12] + s.x, s.up, n.stool.home.elements[14] + s.z); offer(this.rod(V(c.x, c.y + .45 + s.y, c.z), .215, .14), 'seat'); offer(this.rod(c, .20, .46), 'legs');
    return best;
  }
  // a pane of glass under the last ray: those of the street from outside, those of the side from within
  pane(kind) { for (const p of this.S.book.panes) { if (p.kind !== kind) continue; const [x, y, z] = p.corner, s = kind === 'street', t = s ? (z - this.o.z) / this.d.z : (x - this.o.x) / this.d.x; if (!(t > 0)) continue; const at = this.o.clone().addScaledVector(this.d, t), k = s ? (at.x - x) / p.right[0] : (at.z - z) / p.right[2], v = (at.y - y) / p.up[1]; if (k > 0 && k < 1 && v > 0 && v < 1) return {t, at, kind: 'pane'}; } return null; }
  // black keys stand higher and end sooner
  key(at) { const {w, deep, count} = this.keys, i = Math.max(0, Math.min(count - 1, Math.floor(at.x / w))), f = at.x / w - i, has = k => k >= 0 && k < count - 1 && ![1, 4].includes(k % 7); if (at.z < deep * .64) { if (f > .68 && has(i)) return {i, black: true}; if (f < .32 && has(i - 1)) return {i: i - 1, black: true}; } return {i, black: false}; }
  lantern(x, y, lamps) { this.aim(x, y); let best = null; for (const l of lamps) { const e = this.S.nodes[l.n].m.elements, k = this.S.nodes[l.n].globe.k, h = this.rod(V(e[12], e[13] - 1.0 * k, e[14]), .29 * k, .85 * k); if (h && (!best || h.t < best.t)) best = {...h, l, k}; } return best; }

  // Of what stands about only what was brought: on a telephone held across, the room for the thumbs reaches over the bar and the piano
  brought(x, y) { if (this.taken() || this.sheets?.out || this.cards?.held) return null; this.aim(x, y); const f = (m, lo, hi) => this.box(m, lo, hi); return this.beer?.find(f) || this.cards?.find(f) || this.sheets?.find(f) || null; }
  // something is held before the eyes already
  taken() { return this.poster.out || this.boy.out || !!this.beer?.held; }

  down(x, y, id) {
    let h = this.find(x, y); if (h?.kind === 'pane') { const s = this.S.strike(this.o, this.d); if (s && s.far < h.t + .05) h = null; } /* a window has bars, and there may be a shelf before it: only who touches glass touches glass */ if (!h) { if (this.shelves(x, y)) this.play.set(id, {kind: 'bottle', x, y, at: performance.now()}); return null; } const s = this.sound; Object.assign(h, {x, y}); h.when = performance.now(); this.busy = 4; this.play.set(id, h);
    if (h.kind === 'bottle' || h.kind === 'glass') this.nudge(h);
    else if (h.kind === 'mug') { if (this.mug.t < 0) { this.mug.t = 0; s.pew(); } }
    else if (h.kind === 'key') this.press(h, true, id);
    else if (h.kind === 'sheet' || h.kind === 'leaf') this.sheets.touch(h, this.finger);
    else if (h.kind === 'card') this.cards.touch(h, this.finger);
    else if (h.kind === 'fall') { this.lid.shut = !this.lid.shut; this.lid.v += this.lid.shut ? 1.4 : -2.2; s.creak(.03, null, 200); if (this.lid.shut) for (const k of [...this.keyState.keys()]) this.lift(k); }
    else if (h.kind === 'pedal') { this.feet[h.k + 'On'] = true; s.foot(h.k, true); }
    else if (h.kind === 'candle') { this.candle.held = {x, y, t: 0, on: false, low: h.at.y}; s.voice(); } // a touch blows it out or lights it; a hand that stays takes it along
    else if (h.kind === 'boy') { const b = this.boy; b.out = !b.out; if (b.out) { s.knock(.035, 420); s.chirp(b.hue); b.hue = (b.hue + 1) % 5; } else s.cloth(); } // a different light every time
    else if (h.kind === 'beer') { if (h.on === undefined) { this.cards?.later(); this.beer.take(); } else this.beer.press(h.on, id, this.finger); }
    else if (h.kind === 'clock') { if (this.clock.t < 0) { this.clock.t = 0; s.knock(.03, 700); s.creak(.012, null, 640); this.clock.long = s.comb(); } }
    else if (h.kind === 'poster' && this.burn.spent) this.renew();
    else if (h.kind === 'poster') { this.poster.out = !this.poster.out; s.paper(1); }
    else if (h.kind === 'seat') { const k = this.stool; k.goal = k.goal > .11 ? 0 : k.goal + .045; s.squeak(); }
    else if (h.kind === 'pane') { s.tap(); this.ontap?.(); }
    else if (h.kind === 'legs') { this.stool.held = {x, y, on: false}; s.cloth(); }
    return h;
  }
  move(x, y, id) {
    const h = this.play.get(id); if (!h) return; this.busy = 4;
    if (h.kind === 'key' && this.lid.a < .3) { this.aim(x, y); const {count, w, deep} = this.keys, a = this.box(this.white, V(0, -.03, .012), V(count * w, .026, deep)), k = a && this.key(a.at); if (k && (k.i !== h.i || k.black !== h.black)) { this.press(h, false, id); Object.assign(h, k); this.press(h, true, id); } else if (!k && h.i >= 0) { this.press(h, false, id); h.i = -1; } }
    if (h.kind === 'bottle' || h.kind === 'glass') this.sweep(h, x, y);
    if (h.kind === 'sheet' && this.finger && this.sheets.fan.on) this.sheets.thumb(this.sheets.under(x, y).i); if (h.kind === 'card' && this.finger && this.cards.fan.on) this.cards.thumb(this.cards.under(x, y).i);
    if (h.kind === 'beer') this.beer.turn(id, Math.hypot(x - h.x, y - h.y));
    if (h.kind === 'candle') { const g = this.candle.held; if (g) { g.nx = x; g.ny = y; if (Math.hypot(x - g.x, y - g.y) > 7) this.take(); } }
    if (h.kind === 'legs') { const s = this.stool, g = s.held; if (!g) return; if (Math.hypot(x - g.x, y - g.y) > 6) g.on = true; if (g.on) { this.aim(x, y); const t = (.30 - this.o.y) / this.d.y; if (t > 0) { const e = this.S.nodes.stool.home.elements; s.tx = Math.max(-.42, Math.min(.75, this.o.x + this.d.x * t - e[12])); s.tz = Math.max(-.12, Math.min(.60, this.o.z + this.d.z * t - e[14])); } } }
  }
  up(id) { const h = this.play.get(id); if (!h) return; this.play.delete(id); if (h.kind === 'beer') this.beer.release(id); if (h.kind === 'candle') { const c = this.candle; if (c.held && !c.held.on) this.snuff(); else if (c.held) this.put(); c.held = null; } if (h.kind === 'key' && h.i >= 0) this.press(h, false, id); if (h.kind === 'pedal') { this.feet[h.k + 'On'] = false; this.sound.foot(h.k, false); } if (h.kind === 'legs') { const s = this.stool; if (!s.held?.on) { s.hop = 1; } s.held = null; } }

  // ---- a bottle is pushed where it is touched: the higher, the more it rocks
  nudge(h) { const p = h.p, dir = V(this.d.x, 0, this.d.z).normalize(), side = rnd(-.5, .5), hit = p.glass ? 0 : mix(1.6, 3.4, sat(h.at.y / p.h)) * p.mass ** -.42; if (p.glass) { if (p.t === undefined || p.t < 0) { p.t = 0; this.sound.clink(p.size, .30); } this.wake(p); return; } this.wake(p); p.vx += (dir.x * .55 - dir.z * side + side * .5) * hit; p.vz += (dir.z + dir.x * side + rnd(-.8, .8)) * hit; this.sound.clink(p.size, .16); this.sound.slosh?.(.5); }
  // a hand that stays down and moves runs along the shelves: every bottle it comes to is brushed the way it goes, and rings
  shelves(x, y) { this.aim(x, y); const t = (-2.42 - this.o.x) / this.d.x, Y = this.o.y + this.d.y * t, z = this.o.z + this.d.z * t; return t > 0 && Y > 1.10 && Y < 2.95 && z > -4.6 && z < .1; }
  sweep(h, x, y) {
    const X = h.x, Y = h.y, dx = x - X, dy = y - Y, far = Math.hypot(dx, dy); if (far < 2) return; const now = performance.now(), n = Math.min(48, Math.ceil(far / 5)), fast = Math.min(3, far / innerHeight * 1000 / Math.max(6, now - (h.when || now - 16))), e = this.eye;
    const way = V().addScaledVector(e.ray[0], dx / innerWidth * 2).addScaledVector(e.ray[1], -dy / innerHeight * 2).setY(0).normalize(); h.x = x; h.y = y; h.when = now;
    for (let i = 1, k = 0; i <= n; i++) { const g = this.find(X + dx * i / n, Y + dy * i / n), p = g && (g.kind === 'bottle' || g.kind === 'glass') ? g.p : null; if (p === h.p) continue; h.p = p; if (!p || now - (p.brushed || 0) < 90) continue; p.brushed = p.rang = now;
      // no two are touched in the same place: each is knocked its own way, as hard as chance will have it, and rocks at its own pace
      const push = mix(.45, 1.9, sat(fast / 2.2)) * (p.glass ? .5 : p.mass ** -.42) * rnd(.6, 1.35), a = rnd(-1, 1) * 1.05, c = Math.cos(a), s = Math.sin(a), in_ = rnd(-.25, .75) * mix(.6, 1.4, sat(fast / 2.2)); this.wake(p); p.vx += (way.x * c - way.z * s) * push + this.d.x * in_; p.vz += (way.z * c + way.x * s) * push + this.d.z * in_; if (k++ < 6) this.sound.clink(p.size, mix(.07, .17, sat(fast / 2)), undefined, .016 * i / n); if (now - (this.sloshed || 0) > 260) { this.sloshed = now; this.sound.slosh?.(.25); } }
  }
  wake(p) { p.awake = true; p.still = 0; }
  bottle(p, dt) {
    const steps = 3, h = dt / steps, w = p.pace; let ax = 0, az = 0;
    for (let i = 0; i < steps; i++) {
      // it stands on a rim: a spring that is stiff at once and never lets it lie down
      const a = Math.hypot(p.x, p.z) + 1e-5, k = w * w * (1 + a * 3), fx = -p.x * k - p.vx * p.dull, fz = -p.z * k - p.vz * p.dull; ax = fx; az = fz; p.vx += fx * h; p.vz += fz * h; p.x += p.vx * h; p.z += p.vz * h; const b = Math.hypot(p.x, p.z); if (b > .24) { p.x *= .24 / b; p.z *= .24 / b; p.vx *= .5; p.vz *= .5; }
      if (!p.glass) for (const {q, x, z, gap} of p.near) { const reach = (p.x * x + p.z * z) * Math.min(p.h, q.h) * .72 - (q.x * x + q.z * z) * Math.min(p.h, q.h) * .72; if (reach > gap) { const v = (p.vx - q.vx) * x + (p.vz - q.vz) * z; if (v > 0) { const m = p.mass, n = q.mass, j = 1.55 * v / (1 / m + 1 / n); p.vx -= j / m * x; p.vz -= j / m * z; q.vx += j / n * x; q.vz += j / n * z; if (v > .22) { this.wake(q); if (performance.now() - (p.rang || 0) > 45) { p.rang = q.rang = performance.now(); this.sound.clink(Math.sqrt(p.size * q.size), sat(v * .34)); } } } const over = (reach - gap) / (Math.min(p.h, q.h) * .72) * .5; p.x -= over * x; p.z -= over * z; } }
    }
    if (p.t >= 0) { p.t += dt / 1.5; const t = p.t, l = ease(t * 3.4) * (1 - ease((t - .74) / .24)), shake = l * Math.sin(t * 46) * Math.max(0, 1 - Math.abs(t - .45) * 3.4); p.lift = l * .085; p.x = shake * .22 + l * .05; p.z = shake * .10 - l * .16; ax = -Math.sin(t * 46) * 60 * l; az = ax * .4; if (t > .97 && !p.set) { p.set = true; this.sound.knock(.05, 420); this.sound.clink(.62, .22); } if (t >= 1) { p.t = -1; p.lift = 0; p.set = false; p.x = p.z = 0; } }
    // the drink: a pendulum as long as the bottle is wide, pushed by every change of pace
    const L = p.r * .62, g = Math.sqrt(9.81 / L); for (let i = 0; i < steps; i++) { p.ux += (-g * g * p.sx - 2.1 * p.ux - ax * .55) * h; p.uz += (-g * g * p.sz - 2.1 * p.uz - az * .55) * h; p.sx += p.ux * h; p.sz += p.uz * h; } p.sx = Math.max(-.7, Math.min(.7, p.sx)); p.sz = Math.max(-.7, Math.min(.7, p.sz)); p.rough += (sat((Math.abs(p.ux) + Math.abs(p.uz)) * .10) - p.rough) * Math.min(1, dt * 9); 
    // it turns about the rim it leans on
    const a = Math.hypot(p.x, p.z), {m, m2, q} = this; if (a > 1e-5) { q.set(p.z / a, 0, -p.x / a); m.makeRotationAxis(q, a); } else m.identity(); const tilt = m.clone(); const foot = V(p.x, 0, p.z).multiplyScalar(a > 1e-5 ? p.r * .8 / a * sat(a * 40) : 0), at = foot.clone().sub(foot.clone().applyMatrix4(m)).add(p.at); at.y += p.lift; m2.copy(p.home); m2.setPosition(0, 0, 0); m2.premultiply(m); m2.setPosition(at);
    const up = V(p.sx, 1, p.sz).normalize().applyMatrix4(tilt.invert()).applyMatrix4(p.back); this.S.stand(p.b, m2, up, p.rough);
    if (Math.abs(p.vx) + Math.abs(p.vz) + Math.abs(p.ux) * .3 + Math.abs(p.uz) * .3 + a < .012 && !(p.t >= 0)) { if ((p.still += dt) > .4) { p.awake = false; p.x = p.z = p.vx = p.vz = p.sx = p.sz = p.ux = p.uz = p.rough = 0; this.S.stand(p.b, p.home, UP, 0); } } else p.still = 0;
  }

  // ---- piano
  press(h, down) { if (h.i < 0) return; const id = h.i * 2 + +h.black, m = pitch(h.i, h.black); if (down) { this.keyState.set(id, {to: 1, a: this.keyState.get(id)?.a || 0, was: 0}); this.sound.play(m, rnd(.62, .82)); this.onkey?.(m, id); } else { const k = this.keyState.get(id); if (k) k.to = 0; this.sound.stop(m); } }
  // a key from the other keyboard. Whoever plays has opened the lid first
  strike(m, down) { const k = KEY.get(m); if (!k) return; if (down && this.lid.shut) { this.lid.shut = false; this.lid.v -= 2.6; this.sound.creak(.03, null, 200); } this.press(k, down); }
  // and one that goes down by itself (duet.js). Whoever lies on it with a finger has it
  ghost(m, down) { const k = KEY.get(m); if (!k) return; const id = k.i * 2 + +k.black; if (down && this.lid.shut) { this.lid.shut = false; this.lid.v -= 2.6; this.sound.creak(.03, null, 200); } if (down) this.keyState.set(id, {to: 1, a: this.keyState.get(id)?.a || 0, was: 0}); else { const q = this.keyState.get(id); if (q && ![...this.play.values()].some(h => h.kind === 'key' && h.i === k.i && !!h.black === k.black)) q.to = 0; } }
  // where a key is struck, in the room
  keyAt(id) { const {w, deep} = this.keys, black = id & 1; return V(((id >> 1) + (black ? 1 : .5)) * w, black ? .013 : .001, deep * (black ? .40 : .74)).applyMatrix4(this.S.nodes.white.home); }
  // something small and heavy has fallen on one
  brush(i, v) { const id = i * 2, k = this.keyState.get(id); if (k?.to) return; this.keyState.set(id, {to: 0, a: Math.max(k?.a || 0, v * .8), was: k?.a || 0}); if (v > .25) { const m = pitch(i, false); this.sound.play(m, v * .22); this.sound.stop(m); } }
  lift(id) { const k = this.keyState.get(id); if (k) k.to = 0; this.sound.stop(pitch(id >> 1, id & 1)); }
  snuff() { const c = this.candle; if (c.lit) { c.lit = false; this.sound.puff(); c.blow = .32; } else { this.sound.match(); c.strike = .25; } }

  // ---- the candle in a hand. It goes where the pointer is seen: over the piano, up to the wall where the poster hangs,
  // in front of the machine, along the bar; how near or far that is follows from what stands there
  take() { const c = this.candle, g = c.held; if (g.on) return; g.on = true; c.way = null; c.still = false; this.sound.knock(.03, 900); }
  reach(x, y) {
    this.aim(x, y); const {o, d} = this, k = -1 / d.z, q = d.x * k, r = d.y * k, on = (a, b, x) => ease((x - a) / (b - a)), low = .11, wall = o.z + 2.89, wx = o.x + q * wall - 1.80, wy = o.y + r * wall - 2.0, out = Math.hypot(Math.max(0, Math.abs(wx) - .225), Math.max(0, Math.abs(wy + .105) - .31)), y0 = o.y + r * (o.z + 2.42);
    let z = mix(-1.80, -2.42, on(1.40, 1.56, y0)); z = mix(z, -2.795, this.burn.state === 'whole' || this.burn.burning ? 1 - on(.0, .13, out) : 0); z = mix(.66, z, on(.285, .335, q)); if (q < 0) z = mix(.66, Math.max(-1.9, o.z + 1.97 / q), on(.33, .41, -q)); // on the left, along the middle of the bar
    z = Math.max(z, o.z - 2.86 / Math.max(.01, Math.abs(q))); z = Math.min(z, .95);
    const at = V(o.x + q * (o.z - z), o.y + r * (o.z - z) - low, z), over = at.x < -1.66 && at.x > -2.5 ? 1.106 : z < -2.40 && at.x > 1.12 ? this.candle.home.y : at.x > 1.1 && at.x < 1.8 && z < -1.4 ? .66 : .10; at.y = Math.max(over, Math.min(2.75, at.y)); at.x = Math.max(-2.42, Math.min(2.86, at.x)); return at;
  }
  // put down: on the piano or on the bar it stays, from anywhere else it is carried home
  put() {
    const c = this.candle, a = c.to, lid = a.x > 1.22 && a.x < 2.80 && a.z < -2.30 && a.y > 1.40, bar = a.x < -1.62 && a.y > 1.0 && a.y < 1.75 && a.z > -4; let goal = c.home;
    if (lid) goal = V(Math.max(1.34, Math.min(2.70, a.x)), c.home.y, Math.max(-2.74, Math.min(-2.50, a.z))); else if (bar) { goal = V(Math.max(-2.24, Math.min(-1.86, a.x)), 1.108, a.z); const mug = this.S.nodes.mug.home.elements, boy = this.S.nodes.boy.home.elements; for (let i = 0; i < 8; i++) for (const [x, z, r] of [...this.bottles.filter(b => Math.abs(b.at.y - 1.105) < .05).map(b => [b.at.x, b.at.z, b.r + .09]), [mug[12], mug[14], .15], [boy[12], boy[14], .19]]) { const dx = goal.x - x, dz = goal.z - z, l = Math.hypot(dx, dz) || 1; if (l < r) { goal.z += (dz < 0 ? -1 : 1) * (r - l + .004); } } }
    c.way = {t: 0, from: c.at.clone(), to: goal, long: .22 + .30 * c.at.distanceTo(goal), over: goal === c.home && (c.at.z > -1.2 || c.at.x < 1) ? V(1.30, 1.62, .35) : c.at.clone().lerp(goal, .5).add(V(0, .05, 0))};
  }
  // a new poster, from the bundle that is always there
  renew() { const v = this.eye, q = new T.Quaternion().setFromEuler(this.e.set(-.5, .3, .2)); this.burn.reset(); this.S.paper.fresh(V(v.at.x + .55, v.at.y - 1.05, v.at.z - .95), q); this.sound.paper(1); }
  candles(dt, time) {
    const c = this.candle, S = this.S, g = c.held; if (g) { g.t += dt; if (!g.on && g.t > .30) this.take(); if (g.on) { c.to.copy(this.reach(g.nx ?? g.x, g.ny ?? g.y)); if (!g.nx) c.to.y = Math.max(c.to.y, c.home.y + .02); } }
    if (c.still) return; const was = this.q.copy(c.at).clone();
    if (c.way) { const w = c.way; w.t += dt / w.long; const u = ease(w.t), v = 1 - u; c.to.set(0, 0, 0).addScaledVector(w.from, v * v).addScaledVector(w.over, 2 * u * v).addScaledVector(w.to, u * u); const left = this.go(c.at, c.to, dt, 26); if (w.t >= 1 && left < .005 || w.t > 2.2) { c.over = 0; c.at.copy(w.to); c.way = null; c.down = true; this.sound.knock(.05, 620); this.sound.clink(1.5, .10); } }
    else if (g?.on) this.go(c.at, c.to, dt, 15);
    c.v.lerp(this.q.copy(c.at).sub(was).divideScalar(Math.max(dt, .001)), Math.min(1, dt * 12)); const calm = g?.on || c.way ? 1 : 0; c.tx = mix(c.tx, calm * Math.max(-.22, Math.min(.22, c.v.z * .07)), Math.min(1, dt * 10)); c.tz = mix(c.tz, calm * Math.max(-.22, Math.min(.22, -c.v.x * .07)), Math.min(1, dt * 10));
    const m = this.m.makeRotationFromEuler(this.e.set(c.tx, 0, c.tz)); this.q.copy(c.up).applyMatrix4(m); this.wick.copy(c.at).add(this.q); this.m2.extractRotation(S.nodes.candle.home); m.multiply(this.m2).setPosition(c.at); S.pose('candle', m); S.carry(this.wick.x, this.wick.y, this.wick.z); S.candle.away = ease(c.at.distanceTo(c.home) / .16);
    if (c.down && Math.abs(c.tx) + Math.abs(c.tz) + c.v.length() < .004) { c.down = false; c.tx = c.tz = 0; c.still = true; c.v.set(0, 0, 0); }
  }

  // Somebody has been here overnight and put everything back (main.js, after the fifth beer)
  home() {
    for (const id of [...this.play.keys()]) this.up(id); const {S, candle: c, stool: s, lid: l, poster: p, boy: b} = this, n = S.nodes;
    Object.assign(c, {lit: true, level: 1, held: null, way: null, over: 0, stuck: 0, blow: 0, strike: 0, tx: 0, tz: 0, still: false, down: true}); c.at.copy(c.home); c.to.copy(c.home); c.v.set(0, 0, 0);
    Object.assign(s, {y: 0, goal: 0, turn: 0, up: 0, hop: 0, x: 0, z: 0, tx: 0, tz: 0, ax: 0, az: 0, held: null}); Object.assign(l, {a: 0, v: 0, shut: false}); S.pose('fall', n.fall.home);
    p.out = false; p.k = 0; this.burn.forget(); S.paper.home_(); S.paperU.value.x = 0; if (n.boy) { b.out = false; b.k = b.hue = 0; S.pose('boy', n.boy.home); S.held.value.x = 0; }
  }
  // a storm has the whole shelf by the shoulders: now this one, now that one
  rattle(dt) { if ((this.rattled = (this.rattled || 0) - dt) > 0) return; this.rattled = rnd(.015, .11) / this.storm; const p = this.bottles[Math.floor(Math.random() * this.bottles.length)]; if (p.glass) return; const a = rnd(0, 6.283), k = rnd(.25, 1.15) * this.storm * p.mass ** -.42; this.wake(p); p.vx += Math.cos(a) * k; p.vz += Math.sin(a) * k; if (Math.random() < .3) this.sound.clink(p.size, rnd(.03, .09) * this.storm); }
  step(dt, time) {
    if (this.storm > .2) this.rattle(dt); this.candles(dt, time); this.burn.step(dt, time, this.candle.level > .5 && !this.candle.still ? this.wick : null);
    const S = this.S, n = S.nodes, {m, m2, e} = this; this.busy = Math.max(0, this.busy - dt); for (const p of this.bottles) if (p.awake) this.bottle(p, dt);
    if (this.keyState.size) { const d = this.data; for (const [id, k] of this.keyState) { k.was = k.a; k.a += (k.to - k.a) * Math.min(1, dt * (k.to ? 38 : 20)); if (!k.to && k.a < .004 && k.was < .01) { k.a = 0; } const o = ((id & 1) * 64 + (id >> 1)) * 4; d[o] = k.a * .062; d[o + 1] = k.was * .062; if (!k.to && k.a === 0 && k.was === 0) this.keyState.delete(id); } S.keys.needsUpdate = true; }
    { const l = this.lid, goal = l.shut ? 1 : 0; if (Math.abs(goal - l.a) > 1e-4 || Math.abs(l.v) > 1e-3) { l.v += ((goal - l.a) * (l.shut ? 22 : 30) - l.v * 6.2) * dt; l.a += l.v * dt; if (l.a > 1) { l.a = 1; if (l.v > .25) { this.sound.knock(.22 * Math.min(1, l.v), 120); this.sound.knock(.05, 300, .03); } l.v *= -.18; } if (l.a < 0) { l.a = 0; if (l.v < -.25) this.sound.knock(.08, 190); l.v *= -.15; } S.pose('fall', m.copy(n.fall.home).multiply(m2.makeRotationX(l.a * (Math.PI / 2 + .20)))); } }
    for (const k of ['soft', 'loud']) { const to = this.feet[k + 'On'] ? 1 : 0; if (Math.abs(to - this.feet[k]) > .002) { this.feet[k] += (to - this.feet[k]) * Math.min(1, dt * 22); S.pose(k, m.copy(n[k].home).multiply(m2.makeRotationX(this.feet[k] * .16))); } }
    { // the stool: a seat on a screw, and legs that may be picked up and put elsewhere
      const s = this.stool, y0 = s.y; s.y += (s.goal - s.y) * Math.min(1, dt * 3.4); s.turn += (s.y - y0) * 62; const held = s.held?.on; if (s.hop > 0) { s.hop -= dt * 1.7; if (s.hop <= 0) { s.hop = 0; this.sound.knock(.12, 130); this.sound.knock(.06, 170, .06); } } const want = held ? .10 : s.hop > 0 ? .085 * Math.sin(Math.PI * s.hop) : 0, was = s.up; s.up += (want - s.up) * Math.min(1, dt * (held ? 9 : 16)); if (!held && was > .02 && s.up <= .02 && !s.hop) { this.sound.knock(.14, 125); this.sound.knock(.06, 180, .05); }
      const px = s.x, pz = s.z; s.x += (s.tx - s.x) * Math.min(1, dt * 9); s.z += (s.tz - s.z) * Math.min(1, dt * 9); s.ax = mix(s.ax || 0, Math.max(-.3, Math.min(.3, (s.x - px) / dt * .16)), Math.min(1, dt * 8)); s.az = mix(s.az || 0, Math.max(-.3, Math.min(.3, (s.z - pz) / dt * .16)), Math.min(1, dt * 8));
      const h = n.stool.home.elements, wob = s.hop > 0 ? .05 * Math.sin(s.hop * 13) : 0; m.makeRotationFromEuler(e.set(-s.az, 0, s.ax + wob)); m.setPosition(h[12] + s.x, s.up, h[14] + s.z); m2.makeRotationY(.5); this.sm ||= M(); this.sm.copy(m).multiply(m2); S.pose('stool', this.sm); m2.makeRotationY(.5 + s.turn); m2.setPosition(0, s.y, 0); this.sm.copy(m).multiply(m2); S.pose('seat', this.sm); S.U.uStool.value.set(h[12] + s.x, s.up, h[14] + s.z, 1); }
    { const g = this.mug; if (g.t >= 0) { g.t += dt / 1.9; const t = g.t, l = ease(t * 3) * (1 - ease((t - .72) / .26)), sh = l * Math.sin(t * 40) * Math.max(0, 1 - Math.abs(t - .42) * 4); S.pose('mug', m.copy(n.mug.home).premultiply(m2.makeTranslation(l * .10, l * .15, l * .07)).multiply(m2.makeRotationFromEuler(e.set(l * .30 + sh * .13, 0, l * -.22 + sh * .16)))); if (t > .965 && !g.set) { g.set = true; this.sound.pew(); } if (t >= 1) { g.t = -1; g.set = false; S.pose('mug', n.mug.home); } } }
    { const c = this.candle; if (c.blow > 0) { c.blow -= dt; c.level = Math.max(0, c.level - dt * (c.blow < .14 ? 9 : .6)); c.lean.set(-.9 * ease(1 - c.blow / .32), .55, -.6); if (c.blow <= 0) { c.level = 0; c.smoke = 2.6; } } else if (c.strike > 0) { c.strike -= dt; if (c.strike <= 0) c.lit = true; } else { c.level += ((c.lit ? 1 : 0) - c.level) * Math.min(1, dt * 3.2); c.lean.lerp(this.q.set(.05 * Math.sin(time * 1.7) - Math.max(-.7, Math.min(.7, c.v.x * .55)), Math.max(.12, c.level) * (1 - Math.min(.30, c.v.length() * .10)), .04 * Math.sin(time * 1.3) - Math.max(-.7, Math.min(.7, c.v.z * .55))), Math.min(1, dt * 7)); } S.candle.level = c.level * (1 + .05 * Math.sin(time * 9.1 + Math.sin(time * 3.7) * 2) * c.level); S.lean.value.copy(c.lean); }
    if (this.toys.boy) { // the small machine is picked up and held before the eyes. It goes on playing there, and so can whoever holds it
      const b = this.boy, to = [[0, 0, 0], [5, .22, .10], [.16, 3.4, .42], [.24, .55, 6.5], [2.9, .40, 4.6]][b.hue], k = S.screenU.uScreenC.value.y; b.on ||= V(); b.on.lerp(this.q.set(...to), Math.min(1, dt * 12)); S.led.value.copy(b.on).multiplyScalar(k);
      if (b.out || b.k > 0) {
        b.k = sat(b.k + dt * (b.out ? 1.15 : -1.35)); const v = this.eye, {w, h} = this.toys.boy, u = ease(b.k), half = v.half, dist = b.dist = Math.max(.22, h / (half * 2 * .80), w * 2 / (v.wide * 2 * .84)), shift = v.shift || 0, back = V().setFromMatrixColumn(v.look, 2), up = V().setFromMatrixColumn(v.look, 1), right = V().setFromMatrixColumn(v.look, 0), hub = V(0, h / 2, .004);
        b.rx += ((this.my || 0) * .30 - b.rx) * Math.min(1, dt * 7); b.ry += ((this.mx || 0) * .42 - b.ry) * Math.min(1, dt * 7); const from = hub.clone().applyMatrix4(n.boy.home), to = v.at.clone().addScaledVector(back, -dist).addScaledVector(up, shift * dist).addScaledVector(right, v.ray[2].dot(right) * dist), mid = from.clone().lerp(to, .42).add(V(0, .20, .12));
        m.makeBasis(right, up, back).multiply(m2.makeRotationFromEuler(e.set(b.rx + .015 * Math.sin(time * .9), b.ry + .3 * Math.sin(Math.PI * u), .012 * Math.sin(time * .7)))); const turn = new T.Quaternion().setFromRotationMatrix(n.boy.home).slerp(new T.Quaternion().setFromRotationMatrix(m), u), at = from.multiplyScalar((1 - u) ** 2).addScaledVector(mid, 2 * u * (1 - u)).addScaledVector(to, u * u);
        if (b.k === 0) { S.pose('boy', n.boy.home); this.sound.knock(.05, 520); this.sound.knock(.03, 840, .05); } else S.pose('boy', m.makeRotationFromQuaternion(turn).setPosition(at).multiply(m2.makeTranslation(-hub.x, -hub.y, -hub.z))); S.held.value.x = u; }
      // the clock is right. When it is touched its doors open and out come the people nobody knew were in there; they stand in the open for a while, and in they go again
      const c = this.clock, day = new Date(), mins = day.getHours() * 60 + day.getMinutes() + day.getSeconds() / 60, full = -Math.PI * 2; if (mins !== c.mins) { c.mins = mins; S.pose('hour', m.copy(n.hour.home).multiply(m2.makeRotationZ(full * mins / 720))); S.pose('minute', m.copy(n.minute.home).multiply(m2.makeRotationZ(full * mins / 60))); }
      if (c.t >= 0) { c.t += dt; const done = c.t >= c.long + .5, open = done ? 0 : ease(c.t / .5) * (1 - ease((c.t - c.long + .3) / .6)), x = done ? 0 : sat((c.t - .45) / (c.long - .9)), in_ = this.toys.clock.within; S.pose('parade', m.copy(n.parade.home).multiply(m2.makeRotationY(done ? in_ : in_ + (.30 - in_) * ease(x / .34) - .60 * sat((x - .30) / .40) + (in_ + full + .30) * ease((x - .66) / .34)))); S.pose('clockL', m.copy(n.clockL.home).multiply(m2.makeRotationY(-1.95 * open))); S.pose('clockR', m.copy(n.clockR.home).multiply(m2.makeRotationY(1.95 * open))); if (done) { c.t = -1; this.sound.knock(.03, 620); } } }
    { // the poster: off its nail, over the cabinet's shoulder, before the eyes, and back
      const p = this.poster, w = S.paper; if (w && (p.out !== (w.mode === 'out'))) w.toggle(); if (w && w.mode !== 'wall') {
        w.say ||= what => { const s = this.sound; if (what === 'off') { s.knock(.05, 900); s.paper(1.1); } else if (what === 'snap') s.paper(.7); else { s.knock(.10, 210); s.paper(.9); } };
        const v = this.eye, dist = .74, half = v.half, shift = v.shift || 0, size = Math.min(1, half * 2 * dist * .84 / .60), back = V().setFromMatrixColumn(v.look, 2), up = V().setFromMatrixColumn(v.look, 1), right = V().setFromMatrixColumn(v.look, 0), at = v.at.clone().addScaledVector(back, -dist).addScaledVector(up, shift * dist).addScaledVector(right, v.ray[2].dot(right) * dist);
        p.rx += ((this.my || 0) * .34 - p.rx) * Math.min(1, dt * 7); p.ry += ((this.mx || 0) * .48 - p.ry) * Math.min(1, dt * 7); m.makeBasis(right, up, back).multiply(m2.makeRotationFromEuler(e.set(p.rx + .02 * Math.sin(time * .9), p.ry, .03 + .015 * Math.sin(time * .7))));
        w.step(dt, {at, turn: new T.Quaternion().setFromRotationMatrix(m), size}, null); S.paperU.value.x = w.k; } }
  }
}

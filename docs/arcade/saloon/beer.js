// The house buys whoever brought all five to Oregon a beer. It comes sliding down the bar out of nowhere, as it should, or, where the
// frame is too narrow for a bar, over the top of the machine. A touch, and it is held up to the light: it turns with the hand, and
// what is in it comes after. Another, and it goes to the mouth: for as long as somebody holds on, or for one good swig if they only
// tap. Then the room is seen through the bottom of the glass. An empty one goes back by itself, and does not stay empty (pour.js).
import * as T from './vendor/three.js';
import {Mug} from './mug.js';
import {FLOOR, TALL, RI} from './brew.js';
import {Pour, sources as pouring} from './pour.js';
import {thing, planning, advance, moving, climb, TIN, H, GLASS} from './slide.js';
export const sources = pouring;

const V = (x = 0, y = 0, z = 0) => new T.Vector3(x, y, z), sat = x => Math.max(0, Math.min(1, x)), mix = (a, b, k) => a + (b - a) * k, ease = x => { x = sat(x); return x * x * (3 - 2 * x); }, R = (a = 1, b = 0) => b + Math.random() * (a - b);
const FULL = .102, HEAD = .021, HUB = .080, GONE = .0035, THIRD = 1 / 3, LONG = 5; // metres of beer and of head, where it is held, what counts as empty, a swig, seconds for all of it
const BAR = {x: -1.735, y: 1.105, z: -1.80, yaw: -.62}, TOP = {x: .012, y: 1.882, z: .034, yaw: -.45};
// the head of the machine is a bow between two posts with caps on them (see cabinet() in inside.mjs)
const bow = x => Math.abs(x) > .43 ? 1.876 : 1.848 - 2.0142 + Math.sqrt(2.0482 ** 2 - x * x);
// and once it is gold a row of lumps: how high under the foot of a mug, every eight centimetres from -.56 on
const LUMPS = [1.920, 1.925, 1.927, 1.934, 1.939, 1.941, 1.946, 1.946, 1.949, 1.950, 1.950, 1.941, 1.925, 1.922, 1.920], lumps = x => { const i = Math.max(0, Math.min(13.99, (x + .56) / .08)), k = Math.floor(i); return mix(LUMPS[k], LUMPS[k + 1], ease(i - k)); };
const calm = matchMedia('(prefers-reduced-motion: reduce)');

// a thing on a spring that remembers how fast it was
class Spring { constructor(x = 0) { this.x = x; this.v = 0; } to(goal, w, z, dt) { const n = Math.max(1, Math.ceil(dt * 120)), h = dt / n; for (let i = 0; i < n; i++) { this.v += ((goal - this.x) * w * w - 2 * z * w * this.v) * h; this.x += this.v * h; } return this.x; } }

export class Beer {
  // free: whether the room is anybody's to touch
  constructor(R_, S, F, eye, sound, spot) {
    this.R = R_; Object.assign(this, {S, F, eye, sound, spot}); this.mug = new Mug(R_, S); F.glass = this.mug; this.brew = this.mug.brew; this.out = false; this.k = 0; this.m = 0; this.dist = .34; this.mx = this.my = 0; this.yaw = new Spring(-.6); this.pitch = new Spring(.1); this.px = new Spring(); this.py = new Spring(); this.where = BAR; this.at = V(); this.q = new T.Quaternion(); this.rest = {p: V(), q: new T.Quaternion()}; this.slide = null; this.thirst = null; this.age = 0;
    this.M = new T.Matrix4(); this.m2 = new T.Matrix4(); this.back = new T.Matrix4(); this.e = new T.Euler(0, 0, 0, 'YXZ'); this.surface = V(); this.speed = V(); this.push = V(); this.g = V(0, -9.8, 0); this.fresh = 3; this.gulps = 0; this.had = 0; this.bar = true; this.think = null; this.dry = 0; this.pour = new Pour(S, this.mug, sound); const n = S.nodes.mug; this.tin = {x: n.home.elements[12], z: n.home.elements[14], a: Math.atan2(-n.home.elements[2], n.home.elements[0])}; this.tin0 = {...this.tin}; this.tier = 4; this.lo = V(-.05, 0, -.05); this.hi = V(.093, .152, .05);
  }
  get on() { return this.mug.on; } get held() { return this.out || this.k > 0; } get left() { return this.brew.mean / FULL; } get empty() { return this.brew.mean < GONE * .5; }
  setTier(t) { this.mug.setTier(t); }

  // ---- it is brought. What they had left decides out of what: a glass that has seen everything, or lead crystal
  serve(dollars = 200) {
    const t = sat(Math.log((Math.max(0, dollars) + 12) / 27) / Math.log(312 / 27)); this.dirt = (1 - t) ** 1.25; this.crystal = t * t; this.brew.fill(FULL, HEAD); this.brew.clean(); this.rime = .56; this.dew = .30; this.age = 0; this.out = false; this.k = this.m = 0; this.thirst = null; this.come();
  }
  room() { const a = innerWidth / innerHeight; if (a < 1) return TOP; const v = this.eye; BAR.z = Math.max(-3.1, Math.min(-1.80, v.at.z + BAR.x / (.88 * v.wide))); /* the narrower the frame, the further down the bar */ return BAR; }
  come() {
    const v = this.eye, bar = this.bar = this.room() === BAR, w = this.where = bar ? {...BAR} : TOP; this.kept = BAR.z; this.frame = innerWidth / innerHeight; this.pour.dry(); this.think = null; this.fresh = 3; this.y = w.y; this.vy = 0; this.mug.on = true; if (calm.matches) { this.slide = null; this.stand(w.x, bar ? w.y : this.over(w.x), w.z, w.yaw, 0); return; }
    // from where nobody can see it
    const far = bar ? Math.max(.5, Math.min(1.1, v.at.z - (Math.abs(w.x - v.at.x) - .10) / (v.wide * 1.06)) - w.z) : Math.max(.60, (v.at.z - w.z) * v.wide * 1.04 + .10); if (bar) { // whoever sends it knows the bar. The tin mug that somebody left there is not quite out of the way
      const wide = innerWidth, seen = (x, z) => { const a = this.spot(x, w.y + .08, z)[0]; return a > wide * .012 && a < wide * .5; }, {tin} = this, near = seen(tin.x, tin.z) && this.hands?.mug.t < 0, tight = (this.hands?.bottles || []).filter(b => Math.abs(b.at.y - 1.105) < .05).map(b => ({x: b.at.x, z: b.at.z, r: b.r})), boy = this.S.nodes.boy?.home.elements; if (boy) tight.push({x: boy[12], z: boy[14], r: .064}); if (!near) tight.push({x: tin.x, z: tin.z, r: .05}, {x: tin.x + .056 * Math.cos(tin.a), z: tin.z - .056 * Math.sin(tin.a), r: .021});
      this.think = planning({x: w.x, z: w.z, far, tin: near ? tin : null, tight, seen}); this.mug.on = false; return; }
    const {v: fast, mu} = climb(w.x, far, x => this.over(x)); this.slide = {far, x: w.x - far, v: fast, mu, w: 1.7, a: w.yaw - 1.6, due: 0, hit: false}; this.y = this.over(-9); this.step(0, 0);
  }
  // it is on its way
  sent(p) { this.mug.on = true; this.fresh = 3; if (!p) { this.stand(this.where.x, this.where.y, this.where.z, this.where.yaw, 0); return; } this.slide = {g: {...p.from}, t: p.tin ? thing(TIN, this.tin.x, this.tin.z, this.tin.a) : null, due: 0, w: p.from.w, v: 1}; this.stand(p.from.x, this.where.y, p.from.z, p.from.a, 0); }
  // the tin mug now stands there
  shove(t) { const n = this.S.nodes.mug, y = n.home.elements[13]; Object.assign(this.tin, {x: t.x, z: t.z, a: t.a}); n.home.makeRotationY(t.a).setPosition(t.x, y, t.z); if (!(this.hands?.mug.t >= 0)) this.S.pose('mug', n.home); this.S.shadowsOld = true; const o = this.hands?.solids.find(o => o.tin); if (o) { o.x = t.x; o.z = t.z; } }
  // as if there had never been any
  clear() { this.pour.dry(); this.think = this.slide = this.thirst = null; this.out = false; this.k = this.m = this.had = this.gulps = this.dry = this.last = 0; this.mug.on = false; this.shove(this.tin0); this.hear(0); }
  over(x) { return this.S.gilded ? lumps(x) : bow(x); }
  stand(x, y, z, yaw, lean) { this.rest.p.set(x, y, z); this.rest.q.setFromEuler(this.e.set(0, yaw, lean)); }

  // ---- hands
  // o, d: the ray under the pointer
  find(box) { return this.on && !this.held && !this.slide && !this.pour.on ? box(this.back.copy(this.mug.m).invert(), V(-.055, 0, -.055), V(.10, .16, .055)) : null; }
  under(box) { return this.m > .02 || !!box(this.back.copy(this.mug.m).invert(), this.lo, this.hi); }
  take() { if (!this.on || this.held || this.slide || this.pour.on) return; this.out = true; this.yaw.x = this.where.yaw; this.pitch.x = 0; this.px.x = this.py.x = 0; this.sound.clink?.(2.6, .10); this.sound.hiss?.(.010, .10, {f: 700, Q: .6, a: .02}); }
  // on: whether it is the mug that is pressed. A finger may also want to turn it: it is given a moment to say so
  press(on, id, finger) { if (!on) { this.close(); return; } if (this.k < .6) return; if (this.empty) { this.close(); return; } this.thirst = {id, t: finger ? -.14 : 0, down: true, from: this.thirst ? this.thirst.from : this.left, last: .9, finger}; }
  turn(id, far) { const h = this.thirst; if (h && h.id === id && h.finger && h.t < 0 && far > 9) this.thirst = null; }
  release(id) { const h = this.thirst; if (!h || h.id !== id || !h.down) return; h.down = false; if (h.t < .26) { h.swig = Math.max(0, h.from - THIRD); if (h.swig < .07) h.swig = 0; if (h.t < 0) h.t = 0; } }
  close() { if (!this.out) return; this.out = false; this.thirst = null; }

  // ---- one frame. mx, my: where the pointer is, from -1 to 1
  step(dt, busy) {
    if (this.think) { const until = performance.now() + 5; do { const p = this.think.next(); if (p.done) { this.think = null; this.sent(p.value); break; } } while (performance.now() < until); }
    if (!this.on) return; const {brew, mug, eye: v} = this, s = this.sound; this.age += dt; if (busy) this.close();
    if (!this.slide && !this.held && !this.pour.on && Math.abs(innerWidth / innerHeight / this.frame - 1) > .02 && (this.room() === BAR !== this.bar || this.bar && Math.abs(BAR.z - this.kept) > .15)) { this.come(); if (this.think) return; } // the frame has been turned: it stands where it can be seen
    if (this.slide) this.arrive(dt); else if (this.bar) this.stand(this.where.x, this.where.y, this.where.z, this.where.yaw, 0); else this.stand(this.where.x, this.over(this.where.x), this.where.z, this.where.yaw, 0);
    const was = this.k; this.k = sat(this.k + dt * (this.out ? 1.30 : this.m > .5 ? 0 : -1.25)); if (was > 0 && this.k === 0) { this.settle = .12; s.knock?.(.050, 118); s.clink?.(3.4, .10, undefined, .01); }
    this.refill(dt, busy); this.thirsty(dt); this.hold(dt); this.swim(dt); this.show(dt); this.hear(dt);
  }
  arrive(dt) {
    const l = this.slide, w = this.where, n = Math.floor((l.due += Math.min(dt, .05)) / H); l.due -= n * H;
    if (this.bar) { const {g, t} = l, was = t && moving(t), hard = n ? advance(g, t, n * H) : 0; l.v = Math.hypot(g.vx, g.vz); l.w = g.w; if (hard > .02) this.nudged(hard); if (t && (was || moving(t))) this.shove(t); this.stand(g.x, w.y, g.z, g.a, 0); /* and it does not wait for the next step of the reckoning: between two of them it runs on */ if (moving(g)) this.rest.p.set(g.x + g.vx * l.due, w.y, g.z + g.vz * l.due); if (!moving(g) && !(t && moving(t))) { const yaw = g.a - Math.round(g.a / 2 / Math.PI) * 2 * Math.PI; Object.assign(w, {x: g.x, z: g.z, yaw}); this.slide = null; } return; }
    // over the cap of the post, down into the bow, and up to the middle of it, as far as the push carries it
    for (let i = 0; i < n && l.v > 0; i++) { l.v = Math.max(0, l.v - 9.81 * (l.mu + (this.over(l.x + .004) - this.over(l.x - .004)) / .008 * (Math.abs(l.x) < .42 ? 1 : 0)) * H); l.x += l.v * H; } const x = l.x, floor = this.over(x); l.w = l.v * 1.35; l.a += l.w * dt; this.vy -= 9.8 * dt; this.y += this.vy * dt; if (this.y <= floor) { if (this.vy < -.35 && !l.hit) { l.hit = true; this.sound.knock?.(.045, 130); this.sound.clink?.(3.2, .12); } this.y = floor; this.vy = 0; l.lean = mix(l.lean || 0, Math.abs(x) < .43 && !this.S.gilded ? -x / 2.05 : 0, 1 - Math.exp(-dt * 26)); } this.stand(x, this.y, w.z, l.a, l.lean || 0);
    if (l.v <= 0) { this.where = {...TOP, x, yaw: l.a - Math.round(l.a / 2 / Math.PI) * 2 * Math.PI}; this.slide = null; }
  }
  // glass against pewter: a small dull note, and the tin scrapes along the wood for as far as it goes
  nudged(k) { const s = this.sound; if (!s.on) return; k = Math.min(1, k * 1.6); s.clink?.(2.3, .16 * k, s.room); for (const [f, a, d] of [[690, 1, .10], [1240, .55, .13], [1980, .25, .08]]) s.tone?.(f * R(1.03, .97), .030 * k * a, d, {to: s.room}); s.hiss?.(.020 * k, .16, {f: 1500, Q: .8, a: .01, bend: .6, at: .02, to: s.room}); }
  // It has been put back, and for a moment nothing happens. more: whether the house still means it
  refill(dt, busy) {
    const p = this.pour, high = x => this.bar ? 1.105 : this.over(x); p.step(dt, this.rest.p.y + FLOOR + this.brew.mean + this.brew.head * .4, this.bar, high, this.k < .02); if (p.on) { this.idle = 0; this.fresh_ = true; return; }
    if (this.held || this.slide || busy || this.enough || this.more && !this.more() || this.left > .93) { this.dry = 0; return; } if ((this.dry += dt) < 1.9) return; this.dry = 0;
    const v = this.eye, at = this.rest.p.clone(), far = Math.abs(v.at.z - at.z), top = Math.max(at.y + .45, v.at.y + ((v.shift || 0) + v.half) * far + .10), need = Math.max(0, FULL - this.brew.mean), froth = Math.max(0, HEAD - this.brew.head); if (!p.mid || p.mid.distanceTo(at) > .02 || p.wet === 0) p.lay(at, this.bar, high);
    p.start(top, at, .55 + 2.0 * need / FULL, (share, s) => { if (s === 2) { this.dew = Math.max(this.dew, .5); this.rime = Math.max(this.rime, .22); return; } this.brew.pour(share * need, share * froth * 1.25, 1 - .4 * s); });
  }
  // how much goes down
  thirsty(dt) {
    const h = this.thirst; if (h) {
      h.t += dt; if (h.t > 0 && this.m > .80) { const all = 1 / (LONG - .52), now = this.left; if (!this.empty) { let much = Math.min(now, all * dt * (h.swig !== undefined ? 1.12 : 1)); this.brew.drink(much * FULL); this.had += much; if (this.left - much < GONE / FULL) { this.had += Math.max(0, this.left - much); this.brew.drink(1); } h.last += dt; if (h.last > .60 && !this.empty) { h.last = R(.06); this.gulp(); } } }
      const done = h.swig !== undefined ? this.left <= h.swig + 1e-3 || this.empty : !h.down || this.empty; if (done && (h.t > .3 || !h.down)) { const over = this.empty; if (!h.down || over) { this.thirst = null; if (over) this.last = .55; } } }
    if (this.last > 0 && !this.thirst && (this.last -= dt) <= 0) this.close(); // nothing in it: back it goes
    const up = this.thirst && this.thirst.t > 0 && this.out; this.m = sat(this.m + dt * (up ? 1 / .50 : this.last > .1 ? 0 : -1 / .62)); this.nod = Math.max(0, (this.nod || 0) - dt * 3.4);
  }
  gulp() { this.nod = 1; this.gulps++; const s = this.sound; if (!s.on) return; const k = R(1.10, .92), v = .55 * R(1.15, .85), to = s.hands; s.tone?.(152 * k, .026 * v, .075, {bend: .62, a: .012, to}); s.hiss?.(.020 * v, .060, {f: 460 * k, Q: 4.2, bend: .55, a: .014, to}); s.tone?.(262 * k, .012 * v, .070, {at: .085, bend: 1.75, a: .016, to}); s.hiss?.(.010 * v, .050, {at: .095, f: 720 * k, Q: 5, bend: 1.6, a: .016, to}); }
  // where it is
  hold(dt) {
    const v = this.eye, u = ease(this.k), e = ease(this.m), full = sat(this.left), tip = mix(.95, .42, full); /* as far as it may be tipped without a word from the landlady */ const d = this.dist = Math.max(.315, .094 / v.half, .088 / v.wide);
    this.yaw.to(this.k > .2 ? -.55 + this.mx * 2.5 : this.where.yaw, 9.5, .82, dt); this.pitch.to(this.k > .2 ? Math.max(-tip * .55, Math.min(tip, .10 + this.my * .62)) : 0, 9.5, .74, dt); this.px.to(this.mx * .020, 8.5, .55, dt); this.py.to(-this.my * .010, 8.5, .6, dt);
    const back = V().setFromMatrixColumn(v.look, 2), up = V().setFromMatrixColumn(v.look, 1), right = V().setFromMatrixColumn(v.look, 0), to = this.M.makeBasis(right, up, back), lean = v.ray[2].dot(right);
    const r = mix(d, .080, e ** 1.25), P = mix(this.pitch.x, mix(2.0, 1.46, full ** .8) + .025 * Math.sin((this.nod || 0) * Math.PI), e), Y = mix(this.yaw.x, 0, ease(this.m * 1.3)), roll = -this.px.v * .55 * (1 - e) - .012 * Math.sin(this.age * .8) * (1 - e);
    const rot = new T.Quaternion().setFromRotationMatrix(to).multiply(new T.Quaternion().setFromEuler(new T.Euler(P, 0, roll, 'XYZ'))).multiply(new T.Quaternion().setFromEuler(new T.Euler(0, Y, 0))), hand = V().copy(v.at).addScaledVector(back, -r).addScaledVector(up, (v.shift || 0) * r + mix(.010, .006, full) * e + this.py.x * (1 - e) + .003 * Math.sin(this.age * 1.1) * (1 - e)).addScaledVector(right, lean * r + (this.px.x - .016 * Math.min(1, v.wide / .5)) * (1 - e));
    const p0 = V(0, HUB, 0).applyQuaternion(this.rest.q).add(this.rest.p); if (this.k > 0) { const mid = p0.clone().lerp(hand, .40).add(V(.02, this.bar ? .13 : .06, .16)); this.at.copy(p0).multiplyScalar((1 - u) ** 2).addScaledVector(mid, 2 * u * (1 - u)).addScaledVector(hand, u * u); this.q.copy(this.rest.q).slerp(rot, u); } else { this.at.copy(p0); this.q.copy(this.rest.q); }
    this.M.compose(this.at, this.q, V(1, 1, 1)).multiply(this.m2.makeTranslation(0, -HUB, 0)); mug_pose(this.mug, this.M, this.fresh);
  }
  // what is in it feels every move
  swim(dt) {
    const {brew} = this; if (dt <= 0) return; const p = V(0, FLOOR + brew.mean * .8 + .01, 0).applyMatrix4(this.M), v = this.slide?.g ? V(this.slide.g.vx, 0, this.slide.g.vz) /* how fast it goes is known there. Measured by how far it came from one picture to the next it would be shaken by every one that comes a little late */ : p.clone().sub(this.surface).divideScalar(dt); if (this.fresh > 0) { this.fresh--; v.set(0, 0, 0); if (this.slide && !this.slide.g) v.copy(this.speed); this.speed.copy(v); this.push.set(0, 0, 0); if (this.slide?.g && !this.slide.old) { this.slide.old = true; const s = v.clone().normalize().multiplyScalar(-GLASS.mu * 9.81); this.push.copy(s); s.applyQuaternion(this.q.clone().invert()); brew.slant(-s.x, -s.z); } } const a = v.clone().sub(this.speed).divideScalar(dt); this.surface.copy(p); this.speed.copy(v); a.clampLength(0, 16); this.push.lerp(a, 1 - Math.exp(-dt / .022));
    this.g.set(0, -9.8, 0).sub(this.push).applyQuaternion(this.q.clone().invert()); const g = this.g, side = Math.hypot(g.x, g.z), most = Math.max(1.4, -g.y) * 1.88; /* past some sixty degrees a height is no height any more */ if (g.y > -4.4 * sat(side / 8)) g.y = -4.4 * sat(side / 8) - .4; if (side > most) { g.x *= most / side; g.z *= most / side; }
    const turn = this.slide ? this.slide.w : this.yaw.v * ease(this.k); this.idle = (this.held || this.slide || this.pour.on || brew.churn > .004) ? 0 : (this.idle || 0) + 1;
    if (this.idle < 90) brew.step(dt, g, turn); else { this.wait = (this.wait || 0) + dt; if (this.idle % 12 === 0) { brew.step(Math.min(.02, this.wait), g, 0); this.wait = 0; } } if (this.idle < 90 || this.idle % 12 === 0) this.mug.soak(); // what stands still needs no hurry
  }
  // what the drawing wants to know
  show(dt) {
    const {mug, brew, S} = this, u = mug.u, e = ease(this.m), eye_ = V().copy(this.eye.at).applyMatrix4(this.back.copy(this.M).invert()), warm = this.held ? 1.5 : 1; this.rime = Math.max(0, this.rime - dt * warm / 95); this.dew += ((this.age < 260 ? .92 : .35) - this.dew) * (1 - Math.exp(-dt * warm / (this.age < 260 ? 26 : 120)));
    mug.near = this.k > 0; const inside = this.m > .5 && eye_.x > -.050 && eye_.x < .092 && eye_.y > -.004 && eye_.y < .164 && Math.abs(eye_.z) < .049, flat = e > .42, near = ease((e - .66) / .34), up = V(0, 1, 0).applyQuaternion(this.q.clone().invert()); mug.time += dt;
    u.uGameC.value.copy(S.screenU.uScreenC.value); u.uBeer.value.set(FLOOR + brew.mean, this.empty ? 0 : .80, brew.head, inside ? 1 : 0); u.uSkin.value.set(this.rime * (1 - .8 * e), this.dew * (1 - .72 * e), this.dirt * (1 - .62 * e), this.crystal); u.uSpin.value.set(brew.turned, mug.time, dt, brew.stir); const lip = -.0165 - .0165 * (1 - sat(this.left)) ** 1.2, steep = near * (mix(.10, .22, sat(this.left * 1.4)) + .010 * Math.sin(this.age * 2.3) + .012 * (this.nod || 0)), lie = up.clone().setY(up.y + steep).normalize(), within = ease((TALL + .034 - eye_.y) / .025), brim = TALL * lie.y - RI * Math.hypot(lie.x, lie.z) - eye_.dot(lie) - .0025 + .06 * within, lies = Math.max(-.11, Math.min(mix(V(0, FLOOR + brew.mean, 0).sub(eye_).dot(up), lip, near), brim)); /* on the way up it lies where it must, and never over the rim as long as that can be seen; at the mouth it stands at the lower lip, and sinks as it is drunk */ u.uMouth.value.set(e, this.empty ? -.4 : lies - .06 * (1 - sat(this.left * 7)) + (.0012 + .0022 * (this.nod || 0)) * Math.sin(this.age * 7) * (.35 + brew.stir) * near, 1 - ease(this.k * 1.6), this.had * .16); u.uFlat.value = flat ? 2 - ease((e - .50) / .42) : 0; u.uTilt.value = steep;
    const high = this.k > 0 ? 1 : 0; mug.foot.uAt.value.set(this.rest.p.x, this.rest.p.y, this.rest.p.z, .105); mug.foot.uFoot.value.set(1 - ease(this.k * 5), sat(this.left * 1.3), .5 * sat(this.age / 60) * (high ? 1 : 1), 0); this.mug.dew.step(dt, this.held || this.age < 200 ? .55 * this.dew : .1);
  }
  hear(dt) {
    const s = this.sound; if (!s.on || !s.ctx) return; if (!this.L) { const c = s.ctx, make = (b, type, f, Q, to) => { const n = c.createBufferSource(), q = c.createBiquadFilter(), v = c.createGain(); n.buffer = b; n.loop = true; q.type = type; q.frequency.value = f; q.Q.value = Q; v.gain.value = 0; n.connect(q); q.connect(v); v.connect(to); n.start(0, Math.random()); return {f: q.frequency, v: v.gain}; }; this.L = {glide: make(s.brown, 'bandpass', 420, .6, s.room), grain: make(s.white, 'bandpass', 1500, .8, s.room), wash: make(s.white, 'bandpass', 480, 1.5, s.hands), fizz: make(s.white, 'highpass', 6800, .4, s.hands)}; }
    const {glide, grain, wash, fizz} = this.L, v = this.slide ? this.slide.v : 0, touch_ = this.slide && !this.bar && this.vy < -.1 ? 0 : 1, near = ease(this.k), c = this.brew.churn || 0, some = sat(this.left * 3); s.to(glide.v, touch_ * Math.min(.20, v * .085), .03); s.to(glide.f, 260 + v * 170, .05); s.to(grain.v, touch_ * Math.min(.012, v * .006), .03);
    const loud = sat((c - .03) * 3.2) * some * mix(.35, 1, near) * (1 - .6 * ease(this.m)); s.to(wash.v, .030 * loud ** 1.4, .05); s.to(wash.f, 300 + 700 * loud + 160 * Math.sin(this.age * 9), .05); s.to(fizz.v, .0016 * near * some * (1 + 2.5 * this.brew.stir) * (1 - .5 * ease(this.m)), .2);
    this.drops = (this.drops || 0) + dt * (loud * 15); while (this.drops > 1) { this.drops -= R(1.6, .4); const f = R(760, 300); s.tone(f, .010 * loud * R(1, .3), R(.07, .03), {bend: R(2.1, 1.4), a: .006, at: R(.05)}); }
  }
}
const mug_pose = (mug, m, fresh) => { mug.pose(m); if (fresh > 0) mug.was.copy(m); };

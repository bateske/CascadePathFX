// Those who sit behind you, by the window on the right, throw coins at whoever plays well. How, nobody has written
// down: where from, where to, how high, how hard and how badly is drawn by lot, and from then on a coin is a
// disc of metal that falls, spins, hits what is in its way, rolls and lies down when it has had enough.
import * as T from './vendor/three.js';
import {ROOMLIGHT, TURN, light, solid, AIRY, put, many} from './props.js';

const V = (x = 0, y = 0, z = 0) => new T.Vector3(x, y, z), sat = x => Math.max(0, Math.min(1, x)), mix = (a, b, k) => a + (b - a) * k, R = (a, b) => a + Math.random() * (b - a), bell = () => { let s = 0; for (let i = 0; i < 6; i++) s += Math.random(); return (s - 3) * 1.41; }; // about one wide
export const GUESTS = [V(1.35, 1.52, 3.55), V(2.05, 1.18, 2.75), V(2.62, 1.22, 3.60), V(2.95, 1.60, 2.55), V(1.85, 1.66, 4.25)]; // two of them stand
const COINS = 96, BITS = 2600, G = 9.81, LID = [.18, .45]; // the piano's lid: how much it gives back, how much it holds on
//                 half width, half as thick, metal, density
const KINDS = [[.0190, .00125, 0, 10.4], [.0190, .00125, 0, 10.4], [.0154, .00105, 0, 10.4], [.0146, .00115, 2, 8.9], [.0135, .00110, 1, 17.2], [.0170, .00125, 1, 17.2]]; // dollars, a half, a large cent, gold

const COIN_VERTEX = `precision highp float; in vec3 position, normal; in vec4 iA, iQ, iB, iR; in vec2 iK; uniform mat4 uVP, uWas; out vec3 vP, vN, vL; out vec4 vNow, vOld; flat out vec2 vK; ${TURN}
void main() { vL = position; vK = iK; vec3 p = position * vec3(iA.w, iK.x, iA.w); vP = iA.xyz + turn(iQ, p); vN = turn(iQ, normal); gl_Position = uVP * vec4(vP, 1.); vNow = gl_Position; vOld = uWas * vec4(iB.xyz + turn(iR, p), 1.); }`;
const COIN_FRAGMENT = `${ROOMLIGHT} in vec3 vP, vN, vL; in vec4 vNow, vOld; flat in vec2 vK;
float disc(vec2 p, vec2 c, float r) { return length(p - c) - r; }
// how high the stamp stands: a rim, beads, thirteen stars and a head on one side, a wreath on the other
float stamp(vec2 p, bool head) { float r = length(p), a = atan(p.y, p.x), h = smoothstep(.90, .94, r) * .9 + smoothstep(.035, .012, abs(r - .865)) * smoothstep(-.2, .5, cos(a * 58.)) * .5;
  if (head) { float d = min(disc(p, vec2(.02, .16), .27), max(disc(p, vec2(.0, -.20), .30), -p.y - .46)); d = min(d, disc(p, vec2(-.20, .13), .17)); d = max(d, -disc(p, vec2(.33, -.02), .11)); h += smoothstep(.05, -.10, d) * (.8 + .15 * sin(p.x * 34. + p.y * 21.)); float s = a / 6.2831853 * 18. + .5, w = floor(s); if (w > -7.5 && w < 5.5) { float b = (fract(s) - .5) * 6.2831853 / 18.; h += smoothstep(.055, .02, length(vec2(r - .70, b * .70))) * .7; } }
  else { float leaf = abs(r - .62 + .035 * sin(a * 26.)) - .055 - .02 * sin(a * 13.); h += smoothstep(.03, -.02, leaf) * step(-.92, sin(a - .0)) * .7; h += smoothstep(.02, -.01, max(abs(p.y + .02) - .05, abs(p.x) - .30)) * .6 + smoothstep(.02, -.01, max(abs(p.y - .17) - .045, abs(p.x) - .20)) * .6; }
  return h; }
void main() {
  vec3 n = normalize(vN), v = normalize(uEye - vP); bool face = abs(vL.y) > .97; vec2 p = vL.xz * (vL.y > 0. ? vec2(1., -1.) : vec2(-1., -1.)); float fine = length(fwidth(p)), show = 1. - smoothstep(.03, .16, fine), rough = .27, worn = vnoise(p * 4. + vK.y * 37.) * .6 + vnoise(p * 11. + vK.y * 91.) * .4;
  vec3 f0 = vK.y < 1. ? vec3(.93, .90, .84) : vK.y < 2. ? vec3(1., .72, .31) : vec3(.86, .46, .28), dark = vec3(1);
  if (face) { float e = max(.012, fine), h = stamp(p, vL.y > 0.), hx = stamp(p + vec2(e, 0.), vL.y > 0.) - h, hy = stamp(p + vec2(0., e), vL.y > 0.) - h; vec3 X = normalize(cross(vec3(0., .31, .95), n)), Y = cross(n, X); vec3 dx = dFdx(vP), dy = dFdy(vP); vec2 ux = dFdx(p), uy = dFdy(p); float det = ux.x * uy.y - ux.y * uy.x; X = normalize(dx * uy.y - dy * ux.y) * sign(det); Y = normalize(dy * ux.x - dx * uy.x) * sign(det); n = normalize(n - (X * hx + Y * hy) / e * .055 * show); dark *= mix(1., .55 + .45 * smoothstep(.0, .6, h), show * .75); }
  else { float a = atan(vL.z, vL.x); dark *= 1. - .35 * smoothstep(-.2, .7, cos(a * 110.)) * (1. - smoothstep(.02, .06, fwidth(a))); }
  dark *= mix(1., .62 + .55 * worn, .7); rough = mix(.20, .44, worn); vec3 E = lightAt(vP, n, 0.), c = gleamAt(vP, n, v, f0 * dark, rough) * 1.25 + f0 * dark * E * mix(.55, 1.15, worn);
  finish(c, n, rough, .35, vNow, vOld); }`;
// a little darkness under whatever lies on something
const UNDER_VERTEX = `precision highp float; in vec3 position; in vec4 iA, iN; uniform mat4 uVP; out vec2 at; out float dark; void main() { at = position.xy; dark = iN.w; vec3 X = normalize(cross(abs(iN.y) > .9 ? vec3(1., 0., 0.) : vec3(0., 1., 0.), iN.xyz)), Y = cross(iN.xyz, X); vec4 w = uVP * vec4(iA.xyz + (X * at.x + Y * at.y) * iA.w + iN.xyz * .0009, 1.); w.z -= .00004 * w.w; gl_Position = w; }`;
const UNDER_FRAGMENT = `precision highp float; layout(location = 0) out vec4 o0; in vec2 at; in float dark; void main() { float r = length(at); o0 = vec4(0., 0., 0., dark * smoothstep(1., .45, r)); }`;
// a spark is a speck that twinkles; the large soft one is the light of a key
const BIT_VERTEX = `precision highp float; in vec3 position; in vec4 iA, iB; uniform mat4 uVP; uniform vec3 uEye; out vec2 at; out vec4 vB; void main() { at = position.xy; vB = iB; vec3 f = normalize(uEye - iA.xyz), X = normalize(cross(vec3(0., 1., 0.), f)), Y = cross(f, X); vec4 w = uVP * vec4(iA.xyz + (X * at.x + Y * at.y) * iA.w + f * (.004 + iA.w * .6 * step(100., iB.w)), 1.); gl_Position = w; }`;
const BIT_FRAGMENT = `precision highp float; layout(location = 0) out vec4 o0; in vec2 at; in vec4 vB; uniform vec3 uFireC; uniform float uLift; 
// light caught by an edge of metal: a point, four needles, and hardly anything round about
float needle(vec2 p, float r) { float px = fwidth(p.x) + fwidth(p.y), w = max(.016, px * .45), a = 1. - smoothstep(0., .92, abs(p.y)), b = 1. - smoothstep(0., .92, abs(p.x)); return (exp(-abs(p.x) / w) * a * a * a + exp(-abs(p.y) / w) * b * b * b) * .8 + smoothstep(max(.075, px), 0., r) * 2.2 + .035 * pow(1. - r, 3.); }
void main() { float r = length(at); if (r > 1.) discard; if (vB.w >= 100.) { float l = vB.w - 100., t = vB.r * 9.; mat2 m = mat2(cos(t), sin(t), -sin(t), cos(t)); o0 = vec4(vec3(1., vB.gb) * uFireC * needle(m * at, r) * l * uLift, 0.); return; } float g = vB.w < 0. ? pow(1. - r, 2.4) : pow(1. - r, 3.) + (1. - smoothstep(.04, .16, fwidth(at.x))) * .75 * (pow(max(0., 1. - abs(at.x) * 9. - abs(at.y) * .95), 2.) + pow(max(0., 1. - abs(at.y) * 9. - abs(at.x) * .95), 2.)); o0 = vec4(vB.rgb * uFireC * g * abs(vB.w) * uLift, 0.); }`;
export const sources = () => [[COIN_VERTEX, COIN_FRAGMENT], [UNDER_VERTEX, UNDER_FRAGMENT], [BIT_VERTEX, BIT_FRAGMENT]];

export class Tips {
  // play: everything a hand can move (touch.js); on(what, ...): hit (how hard, how large, on what), thrown (by whom)
  constructor(S, play, sound) {
    this.S = S; this.play = play; this.sound = sound; this.list = []; this.wait = []; this.bits = []; this.glows = new Map(); this.time = 0; this.rung = 0; const own = light(S);
    // a disc with a rim that is a little rounded
    const rim = [[0, 1, 0], [.90, 1, 0], [.90, 1, .35], [.955, .97, .7071], [1, .72, .94], [1, -.72, -.94], [.955, -.97, -.7071], [.90, -1, -.35], [.90, -1, -0], [0, -1, -0]], round = 40, pos = [], nor = [], idx = [], base = new T.BufferGeometry();
    rim.forEach(([r, y, up], k) => { const flat = up === 0, ny = flat ? Math.sign(y) : up, out = flat ? 0 : Math.sqrt(1 - up * up); for (let i = 0; i <= round; i++) { const a = i / round * 2 * Math.PI; pos.push(r * Math.cos(a), y, r * Math.sin(a)); nor.push(out * Math.cos(a), ny, out * Math.sin(a)); if (k && i < round) { const p = (k - 1) * (round + 1) + i, q = p + round + 1; idx.push(p, p + 1, q, q, p + 1, q + 1); } } });
    base.setAttribute('position', new T.BufferAttribute(new Float32Array(pos), 3)); base.setAttribute('normal', new T.BufferAttribute(new Float32Array(nor), 3)); base.setIndex(idx);
    let g; [g, this.ca] = many(base, COINS, [['iA', 4], ['iQ', 4], ['iB', 4], ['iR', 4], ['iK', 2]]); this.cg = g; this.coins = put(S, S.scene, g, solid(COIN_VERTEX, COIN_FRAGMENT, own));
    const plane = new T.PlaneGeometry(2, 2); plane.deleteAttribute('uv'); plane.deleteAttribute('normal'); [g, this.ua] = many(plane, COINS, [['iA', 4], ['iN', 4]]); this.ug = g; this.under = put(S, S.late, g, solid(UNDER_VERTEX, UNDER_FRAGMENT, own, AIRY), 1);
    [g, this.ba] = many(plane, BITS, [['iA', 4], ['iB', 4]]); this.bg = g; this.sparks = put(S, S.late, g, solid(BIT_VERTEX, BIT_FRAGMENT, own, AIRY), 5);
    // ---- what a coin can hit. Boxes: middle, half size, axes; what it sounds like
    const M = S.nodes.fall.home.clone(), P = new T.Matrix4().makeRotationY(-.13).setPosition(2.02, 0, -2.70), k = 1.10; this.piano = P; this.unpiano = P.clone().invert(); this.askew = {to: this.unpiano, from: P, out: [1, 0, 3, 5]};
    const box = (x0, x1, y0, y1, z0, z1, what, soft) => ({c: V((x0 + x1) / 2 * k, (y0 + y1) / 2 * k, (z0 + z1) / 2 * k), h: V((x1 - x0) / 2 * k, (y1 - y0) / 2 * k, (z1 - z0) / 2 * k), what, soft});
    this.boxes = [box(-.75, .75, .74, 1.332, -.05, .352, 'wood'), box(-.788, .788, 1.300, 1.345, -.30, .4025, 'lid') /* right up to the wall: the slit behind it would swallow half of them */, box(-.75, .75, 0, .60, -.05, .335, 'wood'), box(-.70, .70, .598, .7135, .30, .634, 'wood'), box(-.614, .614, .60, .716, .445, .607, 'keys'), box(-.68, .68, .70, .905, .30, .452, 'wood'), box(-.68, .68, .85, .878, .30, .405, 'wood'), ...[-1, 1].flatMap(s => [box(s * .75 - .028, s * .75 + .028, .60, .755, .30, .628, 'wood'), box(s * .75 - .028, s * .75 + .028, .74, .84, .30, .42, 'wood'), box(s * .665 - .036, s * .665 + .036, 0, .60, .52, .59, 'wood'), box(s * .665 - .043, s * .665 + .043, 0, .10, .27, .63, 'wood')])];
    this.halls = [{lo: V(-.535, 0, -.74), hi: V(.535, 2.05, .11), what: 'wood'}, {lo: V(-.545, 0, -.74), hi: V(.545, 1.0, .39), what: 'wood'}, {lo: V(-3.2, 0, -6), hi: V(-1.63, 1.105, 1.3), what: 'wood'}]; this.q = new T.Quaternion(); this.a = V(); this.b = V(); this.c = V(); this.d = V(); this.n = V(); this.w = V(); this.o = V();
  }
  get awake() { return this.list.some(c => !c.sleep) || this.wait.length > 0; }

  // n coins, one from each of n guests, and nobody waits for anybody. on: who has let go of one
  throw(n, on) { const who = [0, 1, 2, 3, 4].sort(() => Math.random() - .5), order = []; for (let i = 0; i < n; i++) order.push(who[i % 5]); let at = R(.05, .30); order.forEach((g, i) => { this.wait.push({at, g, on, i}); at += R(.06, .20) + Math.random() ** 3 * .75; }); return order; }
  // What a guest has in mind. A coin that stays up on the piano is what they are all after, and there each goes for a place of its own;
  // some are content with the foot of it, some throw at the one who ought to be sitting there, and some do not care or cannot throw.
  aim() {
    const lot = Math.random(), at = (x, y, z) => V(x, y, z).applyMatrix4(this.piano);
    if (lot < .67) { this.along = ((this.along ?? Math.random()) + .618034) % 1; return {to: at(mix(-.80, .80, this.along) + bell() * .05, 1.483, R(.10, .37)), up: 1 - .60 * Math.random() ** 1.3, care: .005 + .050 * Math.random() ** 2.6}; }
    if (lot < .83) return {to: at(bell() * .40, .01, R(.74, 1.08)), up: R(.12, .85), care: .012 + .05 * Math.random() ** 2};
    if (lot < .91) { const e = this.S.nodes.stool.home.elements, s = this.play.stool; return {to: V(e[12] + s.x + bell() * .10, R(.85, 1.40), e[14] + s.z), up: R(.04, .5), care: .015 + .05 * Math.random()}; }
    return {to: V(R(1.0, 2.9), .01, R(-1.7, .7)), up: R(.02, .75) ** 1.4, care: .09 + .11 * Math.random()};
  }
  // is there a lamp on the way?
  lamp(p, v, T_) { for (const l of this.lamps || []) { const n = this.S.nodes[l.n], e = n.home.elements, k = n.globe.k; for (let t = .05; t < T_; t += .02) { const y = p.y + v.y * t - G * t * t / 2 - e[13]; if (y > -1.08 * k && y < -.12 * k && Math.hypot(p.x + v.x * t - e[12], p.z + v.z * t - e[14]) < .29 * k + .10) return true; } } return false; }
  toss(g) {
    const from = GUESTS[g].clone().add(V(bell() * .10, bell() * .08 - .05, bell() * .10)), k = KINDS[Math.floor(Math.random() * KINDS.length)];
    // How high it goes settles how long it is on the way and how hard it is thrown. Whoever takes the trouble throws past the lamp; what an arm makes of it comes on top.
    let v, bad; for (let i = 0; i < 8; i++) { const {to, up, care} = this.aim(), top = mix(Math.max(from.y, to.y) + .10, 3.06, up), T_ = Math.sqrt(2 * (top - from.y) / G) + Math.sqrt(2 * (top - to.y) / G); v = to.clone().sub(from).divideScalar(T_).multiplyScalar(1 + .03 * T_); v.y = Math.sqrt(2 * G * (top - from.y)); bad = care; if (care > .08 || !this.lamp(from, v, T_)) break; }
    v.add(V(bell(), bell(), bell()).multiplyScalar(bad * v.length()));
    const w = V(bell(), bell(), bell()).normalize().multiplyScalar(4 + 85 * Math.random() ** 2), q = new T.Quaternion().setFromEuler(new T.Euler(R(-3, 3), R(-3, 3), R(-3, 3))), r = k[0], h = k[1], m = Math.PI * r * r * 2 * h * k[3] * 1000;
    if (this.list.length >= COINS) { let i = this.list.findIndex(c => c.sleep); this.list.splice(Math.max(0, i), 1); }
    this.list.push({p: from, v, q, w, L: null, r, h, m, ia: m * r * r / 2, id: m * (r * r / 4 + h * h / 3), kind: k[2], tone: Math.random(), was: from.clone(), wq: q.clone(), sleep: false, still: 0, rang: 0, on: null, age: 0, size: 1}); return v;
  }
  // ---- one coin against everything, `h` seconds on
  hit(c, n, deep, at, what) { // n: out of what was hit; at: the point, from the middle of the coin
    const {m, ia, id} = c, ax = this.d.set(0, 1, 0).applyQuaternion(c.q), inv = (o, x) => { const s = x.dot(ax); return o.copy(x).divideScalar(id).addScaledVector(ax, s * (1 / ia - 1 / id)); };
    const vp = this.b.crossVectors(c.w, at).add(c.v), vn = vp.dot(n); c.p.addScaledVector(n, Math.max(0, deep - .0002) * .45); c.touch = true; c.on = {n: n.clone(), what}; if (vn > 0) return;
    const e = vn < -.35 ? (what === 'keys' ? .22 : what === 'paper' ? .10 : what === 'lid' ? LID[0] + .12 * c.tone : .40 + .12 * c.tone) : 0, rn = V().crossVectors(at, n), k = 1 / m + inv(V(), rn).cross(at).dot(n), j = -(1 + e) * vn / k; const push = (dir, x) => { c.v.addScaledVector(dir, x / m); c.w.add(inv(V(), V().crossVectors(at, dir)).multiplyScalar(x)); }; push(n, j);
    const t = vp.crossVectors(c.w, at).add(c.v); t.addScaledVector(n, -t.dot(n)); const s = t.length(); if (s > 1e-4) { t.divideScalar(s); const rt = V().crossVectors(at, t), kt = 1 / m + inv(V(), rt).cross(at).dot(t); push(t, -Math.min(s / kt, (what === 'lid' ? LID[1] : .30) * j)); }
    if (vn < -.22) this.ring(c, -vn, what, at.clone().add(c.p));
  }
  ring(c, v, what, p) { if (this.time - c.rang < .022) return; c.rang = this.time; this.sound.coin?.(sat(v / 5) ** .8, c.r, what, p, c.kind); if (what === 'keys' && v > .5) { const x = this.o.copy(p).applyMatrix4(this.play.white).x / this.play.keys.w, i = Math.floor(x); if (i >= 0 && i < this.play.keys.count) this.play.brush?.(i, sat(v / 7)); } }
  // the point of the coin that is lowest along n, seen from its middle
  low(c, n, out) { const a = this.d.set(0, 1, 0).applyQuaternion(c.q), s = n.dot(a); out.copy(n).addScaledVector(a, -s); const l = out.length(); if (l > 1e-4) out.multiplyScalar(-c.r / l); return out.addScaledVector(a, -Math.sign(s || 1) * c.h); }
  plane(c, n, off, what) { // everything on the side of n is free
    if (c.p.dot(n) - off > c.r + .002) return; const at = V(), a = this.w.set(0, 1, 0).applyQuaternion(c.q), flat = Math.abs(a.dot(n)); if (flat > .985) { // it lies nearly flat, on three points at once, or it would never be still
      const u = V(1, 0, 0); if (Math.abs(a.x) > .8) u.set(0, 0, 1); u.addScaledVector(a, -u.dot(a)).normalize(); const w = V().crossVectors(a, u), down = -Math.sign(a.dot(n)) * c.h; for (let i = 0; i < 3; i++) { const t = i * 2.0944 + c.tone * 6; at.copy(u).multiplyScalar(Math.cos(t) * c.r).addScaledVector(w, Math.sin(t) * c.r).addScaledVector(this.o.set(0, 1, 0).applyQuaternion(c.q), down); const d = off - (c.p.dot(n) + at.dot(n)); if (d > 0) this.hit(c, n, d, at, what); } return; }
    this.low(c, n, at); const d = off - (c.p.dot(n) + at.dot(n)); if (d > 0) this.hit(c, n, d, at, what);
  }
  box(c, lo, hi, what, turn) { // turn: there and back, for what stands askew, and the sides one may come out of
    const p = this.a.copy(c.p); if (turn) p.applyMatrix4(turn.to); const x = p.x < lo.x ? lo.x - p.x : p.x > hi.x ? p.x - hi.x : 0, y = p.y < lo.y ? lo.y - p.y : p.y > hi.y ? p.y - hi.y : 0, z = p.z < lo.z ? lo.z - p.z : p.z > hi.z ? p.z - hi.z : 0; if (x > c.r || y > c.r || z > c.r) return;
    const n = V(), inside = !x && !y && !z; let off; if (inside) { const d = [p.x - lo.x, hi.x - p.x, p.y - lo.y, hi.y - p.y, p.z - lo.z, hi.z - p.z]; let i = 5, best = 1e9; for (const k of turn ? turn.out : [0, 1, 3, 5]) if (d[k] < best) { best = d[k]; i = k; } n.setComponent(i >> 1, i & 1 ? 1 : -1); } else n.set(p.x < lo.x ? -x : x, p.y < lo.y ? -y : y, p.z < lo.z ? -z : z).normalize();
    const edge = this.c.set(Math.max(lo.x, Math.min(hi.x, p.x)), Math.max(lo.y, Math.min(hi.y, p.y)), Math.max(lo.z, Math.min(hi.z, p.z))); if (inside) { const i = Math.abs(n.x) > .5 ? 0 : Math.abs(n.y) > .5 ? 1 : 2; edge.setComponent(i, n.getComponent(i) > 0 ? hi.getComponent(i) : lo.getComponent(i)); }
    if (turn) { n.transformDirection(turn.from); edge.applyMatrix4(turn.from); } this.plane(c, n, edge.dot(n), what);
  }
  rod(c, x, z, r, y0, y1, what) { const dx = c.p.x - x, dz = c.p.z - z, d = Math.hypot(dx, dz); if (d > r + c.r || c.p.y < y0 - c.r || c.p.y > y1 + c.r) return false; if (c.p.y > y1 - .004 && d < r) { this.plane(c, V(0, 1, 0), y1, what); return true; } if (c.p.y > y1 || d < 1e-5) return false; const n = V(dx / d, 0, dz / d); this.plane(c, n, x * n.x + z * n.z + r, what); return true; }
  meet(c) {
    const p = c.p, play = this.play, n = V(); this.plane(c, n.set(0, 1, 0), 0, 'floor'); if (p.z < -2.7) this.plane(c, V(0, 0, 1), p.x > .9 ? -2.875 : -5.2, 'wood'); if (p.x > 3.0) this.plane(c, V(-1, 0, 0), -3.13, 'wood'); if (p.x < -2.5) this.plane(c, V(1, 0, 0), -2.70, 'wood'); if (p.y > 3.2) this.plane(c, V(0, -1, 0), -3.3, 'wood');
    if (p.x > 1.1 && p.z < -1.6 && p.y < 1.55) { for (const b of this.boxes) this.box(c, b.lo ||= b.c.clone().sub(b.h), b.hi ||= b.c.clone().add(b.h), b.what, this.askew); if (this.lie) this.box(c, this.pile.lo, this.pile.hi, 'paper', this.pile); if (this.mail) this.box(c, this.post.lo, this.post.hi, 'card', this.post); }
    for (const b of this.halls) if (p.x > b.lo.x - .03 && p.x < b.hi.x + .03 && p.z > b.lo.z - .03 && p.z < b.hi.z + .03) this.box(c, b.lo, b.hi, b.what, false);
    { const s = play.stool, e = this.S.nodes.stool.home.elements, x = e[12] + s.x, z = e[14] + s.z; if (Math.abs(p.x - x) < .27 && Math.abs(p.z - z) < .27 && p.y < .80) { this.rod(c, x, z, .200, .50 + s.y + s.up, .578 + s.y + s.up, 'leather'); if (p.y < .5 + s.up) this.rod(c, x, z, .045, 0, .5, 'wood'); } }
    { const f = play.candle.at; if (Math.abs(p.x - f.x) < .1 && Math.abs(p.z - f.z) < .1 && p.y < f.y + .3) { this.rod(c, f.x, f.z, .058, f.y, f.y + .018, 'brass'); this.rod(c, f.x, f.z, .016, f.y, f.y + .13, 'wax'); } }
    if (p.y > 1.9) for (const l of this.lamps || []) { const N = this.S.nodes[l.n], e = N.m.elements, k = N.globe.k, x = e[12] - e[4] * .6 * k, z = e[14] - e[6] * .6 * k; if (Math.abs(p.x - x) > .4 || Math.abs(p.z - z) > .4) continue; const vx = c.v.x, vz = c.v.z; if (this.rod(c, x, z, .275 * k, e[13] - k, e[13] - .30 * k, 'tin') && c.v.x * vx + c.v.z * vz < .8 * (vx * vx + vz * vz)) { l.vx += vx * .045; l.vz += vz * .045; } }
    if (p.x < -1.6 && p.z < 1.35) for (const b of play.bottles) { if (Math.abs(p.x - b.at.x) > b.r + .03 || Math.abs(p.z - b.at.z) > b.r + .03 || p.y < b.at.y || p.y > b.at.y + b.h) continue; const v = c.v.length(); if (this.rod(c, b.at.x, b.at.z, b.r * (p.y > b.at.y + b.h * .62 ? .45 : 1), b.at.y, b.at.y + b.h, 'glass') && v > .5) { play.wake(b); if (!b.glass) { b.vx += c.v.x * -.12; b.vz += c.v.z * -.12; } } }
  }
  move(c, h) {
    c.touch = false; c.v.y -= G * h; c.v.multiplyScalar(1 - .06 * h); c.p.addScaledVector(c.v, h);
    // it keeps its swing, not its speed of turning: that is what makes a coin nod while it spins
    const a = this.a.set(0, 1, 0).applyQuaternion(c.q), s = c.w.dot(a), swing = this.b.copy(c.w).multiplyScalar(c.id).addScaledVector(a, s * (c.ia - c.id)), sp = c.w.length(); if (sp > 1e-6) { this.q.setFromAxisAngle(this.c.copy(c.w).divideScalar(sp), sp * h); c.q.premultiply(this.q).normalize(); } a.set(0, 1, 0).applyQuaternion(c.q); const t = swing.dot(a); c.w.copy(swing).divideScalar(c.id).addScaledVector(a, t * (1 / c.ia - 1 / c.id));
    this.meet(c); if (c.touch) { c.w.multiplyScalar(1 - 1.5 * h); c.v.multiplyScalar(1 - .5 * h); const e = c.v.lengthSq() + c.w.lengthSq() * c.r * c.r * .5, flat = Math.abs(this.a.set(0, 1, 0).applyQuaternion(c.q).dot(c.on.n)); if (flat > .97 && e < .06) { c.w.multiplyScalar(1 - 9 * h); c.v.multiplyScalar(1 - 5 * h); } c.still = e < .0035 ? c.still + h : 0; if (c.still > .30) { c.sleep = true; if (flat > .9 && c.on) { const n = c.on.n, up = this.a.dot(n) > 0 ? this.a : this.a.negate(); this.q.setFromUnitVectors(up.normalize(), n); c.q.premultiply(this.q); } } }
    if (c.p.y < -1 || c.p.lengthSq() > 200 || !Number.isFinite(c.p.x)) c.lost = true;
  }
  // a key under a coin goes down and comes up again: the coin hops
  jolt(x) { for (const c of this.list) if (c.on?.what === 'keys' && Math.abs(c.p.distanceTo(x)) < .055) { c.sleep = false; c.still = 0; c.v.y += R(.5, 1.1); c.v.z += R(0, .35); c.w.x += R(-9, 9); } }

  // ---- a key that was the right one
  light(id, at, mult) { this.glows.set(id, {t: 0, mult, at}); const n = [0, 8, 10, 13, 18][mult]; for (let i = 0; i < n; i++) this.spark(at.clone().add(V(R(-.010, .010), R(0, .004), R(-.045, .02))), V(bell() * .055, R(.06, .30), bell() * .05 + .03), R(.35, .95), R(.0016, .0042) * (1 + .12 * mult)); }
  // how: still, a fleck that only flares up where it is; fall, how fast dust sinks
  spark(p, v, life, size, c = [1, .52, .13], how = {}) { if (this.bits.length >= BITS - 30) this.bits.shift(); this.bits.push({p, v, life, t: 0, size, c, s: R(0, 9), f: R(9, 22), ...how}); }
  step(dt, time) {
    this.time += dt; { const n = this.post?.many() || 0; if (n !== this.mail) { if (n < this.mail) for (const c of this.list) if (c.sleep && c.on?.what === 'card') { c.sleep = false; c.still = 0; } this.mail = n; if (n) this.post.hi.z = .002 + n * .00045; } } { const n = this.pile?.many() || 0; if (n !== this.lie) { if (n < this.lie) for (const c of this.list) if (c.sleep && c.on?.what === 'paper') { c.sleep = false; c.still = 0; } this.lie = n; if (n) this.pile.hi.z = .006 + n * .0007; } } // the pile of sheets, as thick as it is
    for (let i = 0; i < this.wait.length; i++) { const w = this.wait[i]; if ((w.at -= dt) > 0) continue; this.wait.splice(i--, 1); const v = this.toss(w.g); w.on?.(w.g, w.i, v.length()); }
    const n = Math.max(1, Math.ceil(dt * 420)), h = dt / n; let any = false; for (const c of this.list) { c.was.copy(c.p); c.wq.copy(c.q); if (c.sleep) { if (c.moved) { c.moved = false; any = true; } continue; } any = c.moved = true; c.age += dt; for (let i = 0; i < n && !c.sleep; i++) this.move(c, h); if (c.age > 14) c.sleep = true; } this.list = this.list.filter(c => !c.lost);
    if (any || this.shown !== this.list.length) { const {iA, iQ, iB, iR, iK} = this.ca, u = this.ua; let k = 0; this.list.forEach((c, i) => { iA.setXYZW(i, c.p.x, c.p.y, c.p.z, c.r); iQ.setXYZW(i, c.q.x, c.q.y, c.q.z, c.q.w); iB.setXYZW(i, c.was.x, c.was.y, c.was.z, 0); iR.setXYZW(i, c.wq.x, c.wq.y, c.wq.z, c.wq.w); iK.setXY(i, c.h, c.kind + c.tone * .98);
        if (c.on && c.touch) { const m = c.on.n; u.iA.setXYZW(k, c.p.x - m.x * c.h, c.p.y - m.y * c.h, c.p.z - m.z * c.h, c.r * 1.45); u.iN.setXYZW(k, m.x, m.y, m.z, .42); k++; } }); this.cg.instanceCount = this.list.length; this.ug.instanceCount = k; for (const a of [iA, iQ, iB, iR, iK, u.iA, u.iN]) a.needsUpdate = true; this.shown = this.list.length; }
    // sparks rise, slow down and go out one by one
    const {iA, iB} = this.ba; let k = 0; const D = this.S.keys.image.data; for (const [id, g] of this.glows) { g.t += dt; const down = this.play.keyState.get(id)?.to, l = sat(g.t / .03) * Math.exp(-Math.max(0, g.t - .05) * (down ? 2.6 : 5.5)) * (.62 + .13 * g.mult), o = ((id & 1) * 64 + (id >> 1)) * 4; D[o + 2] = l < .006 ? 0 : l; this.S.keys.needsUpdate = true; if (l < .006) { this.glows.delete(id); continue; } iA.setXYZW(k, g.at.x, g.at.y + .012, g.at.z - .01, .075); iB.setXYZW(k++, 1, .47, .12, -.26 * l); }
    for (const b of this.bits) { b.t += dt; b.v.multiplyScalar(1 - 1.9 * dt); if (!b.still) { b.v.y += (b.fall ? -b.fall : .05) * dt; b.p.addScaledVector(b.v, dt); b.p.x += Math.sin(b.t * b.f * .4 + b.s) * .012 * dt; if (b.fall && b.p.y < .004) { b.p.y = .004; b.v.y = 0; } } const a = b.t / b.life; if (a >= 1) { b.dead = true; continue; } const l = b.still ? Math.sin(Math.min(1, a) * Math.PI) ** 1.5 : Math.min(1, a * 12) * (1 - a) ** 1.3 * (.55 + .45 * Math.sin(b.t * b.f + b.s)); iA.setXYZW(k, b.p.x, b.p.y, b.p.z, b.size * (.8 + .5 * l)); if (b.still) iB.setXYZW(k++, b.s * .06, b.c[1], b.c[2], 100 + b.lum * l); else iB.setXYZW(k++, b.c[0], b.c[1], b.c[2], (b.lum || 15) * l); } if (this.bits.some(b => b.dead)) this.bits = this.bits.filter(b => !b.dead);
    this.bg.instanceCount = k; if (k) iA.needsUpdate = iB.needsUpdate = true; this.sparks.visible = k > 0;
  }
}

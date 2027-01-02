// Fire, solved as a gas: 32 x 64 x 32 cells of hot air that rises, swirls, cools and may not pile up
// anywhere. The cells lie flat in one picture, a tile for every height. Every lantern has a fire of its own: they lie side
// by side in that picture and are worked out in the same strokes, so eight of them cost the processor no more than one. A
// weaker card burns four, two or one, and lanterns that share a fire look at it from different sides.
import * as T from './vendor/three.js';
import {COMMON} from './glsl.js';
import {shader, pass, target} from './stage.js';

// The fire's box in a lantern's own measure: where its middle is, and half its size.
export const BOX = `const vec3 FIRE_AT = vec3(0., -.622, 0.), FIRE_HALF = vec3(.172, .190, .172);`;
export const LANTERNS = 8;
export const SAMPLE = `vec2 TILE = vec2(0., 1.); // which fire, and how many there are
vec2 cell(vec2 xz, float y) { return (vec2(mod(y, 8.) + TILE.x * 8., floor(y / 8.)) * 32. + clamp(xz * 32., .5, 31.5)) / vec2(256. * TILE.y, 256.); }
vec4 gas(sampler2D t, vec3 p) { float y = clamp(p.y * 64. - .5, 0., 63.), a = floor(y); return mix(textureLod(t, cell(p.xz, a), 0.), textureLod(t, cell(p.xz, min(a + 1., 63.)), 0.), y - a); }`;
const HERE = `${COMMON}${SAMPLE} layout(location = 0) out vec4 o; const vec3 SIZE = vec3(.344, .380, .344);
uniform float uMany; vec3 here() { vec2 g = gl_FragCoord.xy; TILE = vec2(floor(g.x / 256.), uMany); g.x = mod(g.x, 256.); vec2 k = floor(g / 32.); return vec3(fract(g.x / 32.), (k.x + k.y * 8. + .5) / 64., fract(g.y / 32.)); } bool solid(vec3 p) { return length(p.xz - .5) > .485 || p.y < .008; }`;
const STEP = `${HERE} uniform sampler2D t; uniform float dt; uniform vec4 uOwn[8]; uniform vec2 uLeans[8]; // each fire's clock, fuel and wildness
void main() {
  vec3 p = here(); int me = int(TILE.x); float uTime = uOwn[me].x, uFuel = uOwn[me].y, uWild = uOwn[me].z; vec2 uLean = uLeans[me]; vec4 c = gas(t, p); vec3 b = p - c.xyz * dt / SIZE; vec4 s = gas(t, b); float r = length(p.xz - .5);
  s.w = max(0., s.w - dt * (.42 + 1.25 * p.y * p.y + 1.6 * smoothstep(.20, .42, r)) * (.35 + s.w) * (1. + .9 * uWild)); // it cools, and faster at the edge
  s.y += dt * s.w * 2.1; s.xz += dt * uLean * (.3 + p.y);
  vec3 q = p * vec3(6., 5., 6.) + vec3(0., -uTime * 2.3, 0.); vec2 w = vec2(noise3(q + 11.), noise3(q.zyx + 47.)) - .5, w2 = vec2(noise3(q * 2.3 + 5.), noise3(q.zyx * 2.3 + 71.)) - .5; s.xz += dt * (w * 17. + w2 * 13.) * (1. + 1.7 * uWild) * sat(s.w * 1.4) * (.35 + p.y); s.y += dt * (noise3(q.yxz * 1.6) - .5) * 4. * s.w;
  s.xz += dt * (p.xz - .5) * 5. * s.w * smoothstep(.5, .1, p.y); s.xz += dt * (.5 - p.xz) * 3. * s.w * smoothstep(.3, .7, p.y); // it swells, then draws together
  // the wick: an oval of burning oil that is never the same twice
  vec2 e = (p.xz - .5) / vec2(.34, .30); float wick = smoothstep(1.15, .55, length(e) + .30 * (vnoise(p.xz * 13. + uTime * 1.7) - .5)) * smoothstep(.085, .03, p.y); s.w = max(s.w, wick * uFuel * (.86 + .3 * vnoise(vec2(uTime * 5., p.x * 7.)))); s.y = mix(s.y, .42, wick * .5);
  s.xyz *= 1. - .35 * dt; if (solid(p)) s = vec4(0); s.xyz = clamp(s.xyz, -3., 3.); o = s;
}`;
const HOLES = `${HERE} uniform sampler2D t; vec3 v(vec3 p) { return solid(p) ? vec3(0) : gas(t, p).xyz; } void main() { vec3 p = here(), h = vec3(1. / 32., 1. / 64., 1. / 32.); o = vec4(((v(p + vec3(h.x, 0, 0)).x - v(p - vec3(h.x, 0, 0)).x) + (v(p + vec3(0, 0, h.z)).z - v(p - vec3(0, 0, h.z)).z)) * .5 / (SIZE.x * h.x) + (v(p + vec3(0, h.y, 0)).y - v(p - vec3(0, h.y, 0)).y) * .5 / (SIZE.y * h.y)); }`;
const EVEN = `${HERE} uniform sampler2D t, d; float g(vec3 p, float c) { return solid(p) ? c : p.y > 1. ? 0. : gas(t, p).r; } void main() { vec3 p = here(), h = vec3(1. / 32., 1. / 64., 1. / 32.), k = 1. / sq3(SIZE * h); float c = gas(t, p).r; o = vec4((k.x * (g(p + vec3(h.x, 0, 0), c) + g(p - vec3(h.x, 0, 0), c)) + k.y * (g(p + vec3(0, h.y, 0), c) + g(p - vec3(0, h.y, 0), c)) + k.z * (g(p + vec3(0, 0, h.z), c) + g(p - vec3(0, 0, h.z), c)) - gas(d, p).r) / (2. * (k.x + k.y + k.z))); }`.replace('uniform sampler2D t, d;', 'vec3 sq3(vec3 a) { return a * a; } uniform sampler2D t, d;');
const FREE = `${HERE} uniform sampler2D t, d; float g(vec3 p, float c) { return solid(p) ? c : p.y > 1. ? 0. : gas(d, p).r; } void main() { vec3 p = here(), h = vec3(1. / 32., 1. / 64., 1. / 32.); vec4 s = gas(t, p); float c = gas(d, p).r; s.xyz -= .5 * vec3(g(p + vec3(h.x, 0, 0), c) - g(p - vec3(h.x, 0, 0), c), g(p + vec3(0, h.y, 0), c) - g(p - vec3(0, h.y, 0), c), g(p + vec3(0, 0, h.z), c) - g(p - vec3(0, 0, h.z), c)) / (SIZE * h); if (solid(p)) s.xyz = vec3(0); o = s; }`;

export const SOURCES = [STEP, HOLES, EVEN, FREE];

export class Fire {
  // most: so many of them and no more. later: they are lit by whoever asks for it (kindle), and not at once
  constructor(renderer, out, tier = 3, most = 8, later = false) {
    this.R = renderer; this.most = most; this.later = later; const tex = () => ({value: null}), many = this.many = {value: 1}; this.out = out; this.t = 0; this.rest = 0; this.n = 0; this.heat = 1; this.wild = 0;
    this.each = Array.from({length: LANTERNS}, (_, i) => ({at: 61.7 * i, pace: 1 + .09 * Math.sin(i * 2.4 + 1), fuel: 1, heat: 1})); this.own = {value: this.each.map(() => new T.Vector4(0, 1, 0, 0))}; this.leans = {value: this.each.map(() => new T.Vector2())};
    this.m = {step: shader(STEP, {t: tex(), dt: {value: 0}, uMany: many, uOwn: this.own, uLeans: this.leans}), holes: shader(HOLES, {t: tex(), uMany: many}), even: shader(EVEN, {t: tex(), d: tex(), uMany: many}), free: shader(FREE, {t: tex(), d: tex(), uMany: many})}; this.setTier(tier);
  }
  // room for so many fires; they are lit before anybody sees them
  light(n) {
    const R = this.R, t = o => target(256 * n, 256, o), one = this.most < 8 ? {format: T.RedFormat} : {}; /* how hard the air is pressed is a single number */ for (const x of [...this.gas || [], ...this.push || [], this.holes]) x?.dispose(); this.gas = [t(), t()]; this.push = [t(one), t(one)]; this.holes = t(one); this.n = this.many.value = n; this.out.value = this.gas[0].texture;
    for (const x of [...this.gas, ...this.push]) { R.setRenderTarget(x); R.setClearColor(0, 0); R.clear(); } if (!this.later) for (const _ of this.kindle());
  }
  *kindle() { const rounds = this.rounds; this.later = false; this.rounds = 4; for (let i = 0; i < 50; i++) { this.once(1 / 40, 0); if (i % 10 === 9) yield; } this.rounds = rounds; }
  setTier(t) { this.rounds = [4, 5, 7, 9, 12, 14][t]; this.every = t > 1 ? 0 : 1 / 32; const n = Math.min(this.most, [1, 1, 2, 4, 8, 8][t]); if (n !== this.n) this.light(n); }
  heatOf(i) { return this.each[i % this.n].heat; }
  // Indoors the lamps of the street need not burn, nor those behind one's back.
  room(inside) { const a = inside && this.n === LANTERNS ? 2 : 0, b = inside && this.n === LANTERNS ? 6 : this.n; if (this.from === a && this.upto === b && this.fit === this.n) return; this.from = a; this.upto = b; this.fit = this.n; for (const x of [...this.gas, ...this.push, this.holes]) x.viewport.set(a * 256, 0, (b - a) * 256, 256); }
  // wild: a storm outside. The glass keeps the wind off, but it comes in from below and above: the flame
  // ducks, leans, all but goes out and leaps up again
  once(dt, gust, wild = 0) {
    this.t += dt; this.wild += (wild - this.wild) * Math.min(1, dt * 1.6); wild = this.wild; const {R, m, gas, push} = this, u = m.step.uniforms; let sum = 0;
    for (let i = 0; i < this.n; i++) { // the oil comes up in gulps, in every lamp at its own moment
      const e = this.each[i], t = this.t * e.pace + e.at, want = 1.02 + .16 * Math.sin(t * 2.9 + Math.sin(t * 1.3) * 2) + .10 * Math.sin(t * 7.7 + 1) + .07 * Math.sin(t * 13.1) - .22 * gust * Math.max(0, Math.sin(t * 5.1)), duck = Math.max(0, Math.sin(t * 1.9 + 2 * Math.sin(t * .73)) * .7 + Math.sin(t * 6.7 + 1) * .5 + Math.sin(t * 11.3) * .3 - .25), low = 1 - Math.min(.60, wild * (.08 + .50 * duck)); e.fuel += (want * low - e.fuel) * Math.min(1, dt * (14 + 12 * wild)); e.heat += (e.fuel - e.heat) * Math.min(1, dt * 7); sum += e.heat;
      const puff = wild * (1.6 + 3.2 * Math.sin(t * 2.3 + 1.7 * Math.sin(t * 1.1)) * Math.sin(t * 5.3)), cross = wild * 2.6 * Math.sin(t * 7.9 + 2 * Math.sin(t * 2.7)); this.own.value[i].set(t, e.fuel, wild, 0); this.leans.value[i].set(Math.sin(t * .9) * .25 + gust * 1.5 * Math.sin(t * 3.1) + puff, Math.cos(t * .7) * .2 + gust + cross); }
    this.heat = sum / this.n; u.t.value = gas[0].texture; u.dt.value = dt; pass(R, m.step, gas[1]);
    m.holes.uniforms.t.value = gas[1].texture; pass(R, m.holes, this.holes); m.even.uniforms.d.value = this.holes.texture; for (let i = 0; i < this.rounds; i++) { m.even.uniforms.t.value = push[0].texture; pass(R, m.even, push[1]); push.reverse(); }
    m.free.uniforms.t.value = gas[1].texture; m.free.uniforms.d.value = push[0].texture; pass(R, m.free, gas[0]);
  }
  step(dt, gust = 0, wild = 0, inside = false) { this.rest += dt; if (this.rest < this.every) return; this.room(inside); this.once(Math.min(this.rest, 1 / 24), gust, wild); this.rest = 0; }
}

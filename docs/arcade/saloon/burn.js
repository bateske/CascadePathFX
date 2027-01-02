// What happens when somebody holds the candle to the wanted poster.
//
// Paper burns along a line. Ahead of it the sheet turns brown, on it the flames stand, behind it there is a
// black skin that glows at its edge, curls, and breaks off in flakes. So the whole fire is one picture of the
// sheet that says when the line arrives at every point of it: fast upwards, slowly to the side, hardly at all
// down, and never evenly. The paper's shader reads its colours from that picture, the gas its fuel, and the
// room its light. What no longer hangs on the nail comes off and falls, still burning.
//
// Flames and smoke are a gas of 64 x 96 x 16 cells before the wall, solved like the fire in the lanterns.
import * as T from './vendor/three.js';
import {COMMON, SEAL, SHEET, LINE_AT} from './glsl.js';
import {shader, pass, target} from './stage.js';

const V = (x = 0, y = 0, z = 0) => new T.Vector3(x, y, z), sat = x => Math.max(0, Math.min(1, x)), ease = x => { x = sat(x); return x * x * (3 - 2 * x); }, mix = (a, b, k) => a + (b - a) * k, rnd = (a, b) => a + Math.random() * (b - a), step = (a, b, x) => ease((x - a) / (b - a));
const [NX, NY] = SHEET, N = NX * NY, WIDE = .45, HIGH = .60, MANY = 7; // the points of the sheet that is drawn, as in tools/saloon/inside.mjs
const LO = [1.40, 1.47, -2.895], SIZE = [.80, 1.50, .30], LID = 1.484, FLAKES = 260, SPARKS = 90, BITS = 6;

// ---- the gas. Its cells lie flat in one picture: a tile of 64 x 16 for every height
const list = a => a.map(x => x.toFixed(4)).join(', ');
const PLUME = `const vec3 AT = vec3(${list(LO)}), SIZE = vec3(${list(SIZE)}), CELLS = vec3(64., 96., 16.);
vec2 slot(vec2 xz, float y) { return (vec2(mod(y, 8.), floor(y / 8.)) * vec2(64., 16.) + clamp(xz * vec2(64., 16.), vec2(.5), vec2(63.5, 15.5))) / vec2(512., 192.); }
vec4 air(sampler2D t, vec3 p) { float y = clamp(p.y * 96. - .5, 0., 95.), a = floor(y); return mix(textureLod(t, slot(p.xz, a), 0.), textureLod(t, slot(p.xz, min(a + 1., 95.)), 0.), y - a); }`;
const LINE = `uniform highp sampler2D uLine; ${LINE_AT}`;
const HERE = `${COMMON}${PLUME} vec3 here() { vec2 g = gl_FragCoord.xy, s = vec2(64., 16.), k = floor(g / s); return vec3(fract(g.x / 64.), (k.x + k.y * 8. + .5) / 96., fract(g.y / 16.)); }`;
// the air, or the smoke in it. Both at once would be a shader with two outputs: see upper in props.js
const gust = smoke => `${HERE}${LINE} layout(location = 0) out vec4 o; uniform sampler2D t, q; uniform float dt, uTime, uNow; uniform mat4 uBack; uniform vec4 uBits[${BITS}];
void main() {
  vec3 p = here(); vec4 c = air(t, p); vec3 b = p - c.xyz * dt / SIZE; vec4 s = air(t, b), m = air(q, b); if (b.x < 0. || b.x > 1. || b.z > 1. || b.y > 1.) { s.w = 0.; m = vec4(0); }
  s.w = max(0., s.w - dt * (1.0 + 2.7 * s.w)); m.r = m.r * exp(-dt * .20) + dt * s.w * 1.25;
  vec3 w = AT + p * SIZE;${smoke ? '' : ` s.y += dt * (s.w * 7.2 + m.r * .55);
  vec3 n = w * vec3(15., 11., 15.) + vec3(0., -uTime * 1.9, 0.); vec2 a = vec2(noise3(n + 11.), noise3(n.zyx + 47.)) - .5, d = vec2(noise3(n * 2.3 + 5.), noise3(n.zyx * 2.3 + 71.)) - .5; float hot = sat(s.w * 1.5 + m.r * .22);
  s.xz += dt * (a * 15. + d * 13.) * hot * vec2(1., .55); s.y += dt * (noise3(n.yxz * 1.7) - .5) * 7. * hot; s.x += dt * sin(uTime * 1.3 + w.y * 2.) * .5 * hot;`}
  // the line, where the sheet still hangs, and the pieces on their way down
  vec3 l = (uBack * vec4(w, 1)).xyz; vec2 st = l.xy / vec2(${WIDE}, ${HIGH}) + .5; float f = 0.;
  if (uNow > 0. && l.z < .075 && all(greaterThan(st, vec2(-.03))) && all(lessThan(st, vec2(1.03)))) { vec3 k = lineAt(st); if (k.z < .5) { float x = uNow - k.x, near = smoothstep(.075, .03, l.z); f = smoothstep(-.10, .06, x) * smoothstep(.72, .22, x) * near * (.45 + 1.05 * vnoise(st * vec2(13., 17.) + uTime * vec2(1.1, 2.7))); m.r += dt * smoothstep(.3, .7, x) * smoothstep(3.0, 1.0, x) * near * 1.8; } }
  for (int i = 0; i < ${BITS}; i++) if (uBits[i].w > 0.) f = max(f, uBits[i].w * smoothstep(.085, .02, length((w - uBits[i].xyz) * vec3(.8, 1.7, 1.))) * (.5 + .9 * vnoise(w.xy * 34. + uTime * 3.1)));
  ${smoke ? 'o = vec4(min(m.r + dt * f * 2.2, 3.), 0., 0., 1.);' : `s.w = max(s.w, f * 1.12); s.z += dt * f * 2.4;
  s.xyz *= 1. - .55 * dt; if (p.z < 1. / 16.) s.z = max(s.z, 0.); if (p.y < 1. / 96.) s.y = max(s.y, 0.); s.xyz = clamp(s.xyz, -2.6, 2.6); o = s;`}
}`, STEP = gust(false), SMOKE = gust(true);
const H_ = `const vec3 h = 1. / CELLS, D = SIZE / CELLS;`;
const HOLES = `${HERE}${H_} layout(location = 0) out vec4 o; uniform sampler2D t; float g(vec3 p, int k) { if (p.z < 0. && k == 2 || p.y < 0. && k == 1) return 0.; return air(t, p)[k]; }
void main() { vec3 p = here(); o = vec4((g(p + vec3(h.x, 0, 0), 0) - g(p - vec3(h.x, 0, 0), 0)) * .5 / D.x + (g(p + vec3(0, h.y, 0), 1) - g(p - vec3(0, h.y, 0), 1)) * .5 / D.y + (g(p + vec3(0, 0, h.z), 2) - g(p - vec3(0, 0, h.z), 2)) * .5 / D.z); }`;
const PRESS = `float g(sampler2D t, vec3 p, float c) { return p.z < 0. || p.y < 0. ? c : any(greaterThan(p, vec3(1))) || p.x < 0. ? 0. : air(t, p).r; }`;
const EVEN = `${HERE}${H_}${PRESS} layout(location = 0) out vec4 o; uniform sampler2D t, d; void main() { vec3 p = here(), k = 1. / (D * D); float c = air(t, p).r; o = vec4((k.x * (g(t, p + vec3(h.x, 0, 0), c) + g(t, p - vec3(h.x, 0, 0), c)) + k.y * (g(t, p + vec3(0, h.y, 0), c) + g(t, p - vec3(0, h.y, 0), c)) + k.z * (g(t, p + vec3(0, 0, h.z), c) + g(t, p - vec3(0, 0, h.z), c)) - air(d, p).r) / (2. * (k.x + k.y + k.z))); }`;
const FREE = `${HERE}${H_}${PRESS} layout(location = 0) out vec4 o; uniform sampler2D t, d; void main() { vec3 p = here(); vec4 s = air(t, p); float c = air(d, p).r; s.xyz -= .5 * vec3(g(d, p + vec3(h.x, 0, 0), c) - g(d, p - vec3(h.x, 0, 0), c), g(d, p + vec3(0, h.y, 0), c) - g(d, p - vec3(0, h.y, 0), c), g(d, p + vec3(0, 0, h.z), c) - g(d, p - vec3(0, 0, h.z), c)) / D; o = s; }`;

// ---- what one sees of it: walk through the gas, gather fire, lose light in the smoke
const PLUME_VERTEX = `precision highp float; in vec3 position; uniform mat4 uVP; out vec3 vP; void main() { vP = position; gl_Position = uVP * vec4(position, 1); }`;
const PLUME_FRAGMENT = `${COMMON}${PLUME} layout(location = 0) out vec4 o0; in vec3 vP; uniform sampler2D uAir, uMurk; uniform samplerCube uEnv; uniform vec3 uEye, uFireC, uLampC, uBlazeC; uniform vec4 uBlaze, uJit; uniform float uEnvGain, uLift, uTime, uShown; uniform int uPath;
void main() {
  vec3 d = normalize(vP - uEye), a = (AT - uEye) / d, b = (AT + SIZE - uEye) / d, lo = min(a, b), hi = max(a, b); float t0 = max(max(lo.x, lo.y), max(lo.z, 0.)), t1 = min(min(hi.x, hi.y), hi.z); if (t1 <= t0) discard;
  float dt = (t1 - t0) / float(uPath), s = t0 + dt * ign(gl_FragCoord.xy, uJit.z), through = 1.; vec3 sum = vec3(0), room = textureLod(uEnv, vec3(0., .2, 1.), 5.).rgb * uEnvGain * .30 + uLampC * .012;
  for (int i = 0; i < uPath; i++, s += dt) {
    vec3 w = uEye + d * s, p = (w - AT) / SIZE; vec3 n = w * vec3(38., 26., 38.) + vec3(0., -uTime * 3.4, 0.); vec2 lick = vec2(noise3(n), noise3(n.zxy + 19.)) - .5;
    float h = air(uAir, p + vec3(lick.x * .046, lick.y * .040, 0.)).w, m = air(uMurk, p + vec3(lick * .020, 0.).xyz).r, k = smoothstep(.20, .54, h), edge = smoothstep(0., .06, min(p.x, 1. - p.x)) * smoothstep(1., .86, p.y) * smoothstep(1., .80, p.z); if (k + m * edge < .002) continue;
    vec3 hot = mix(vec3(1., .10, .005), mix(vec3(1., .30, .032), vec3(1., .60, .19), smoothstep(.66, 1.10, h)), smoothstep(.18, .66, h)); float den = k * 30.;
    float murk = m * edge * (.55 + .9 * noise3(w * vec3(21., 15., 21.) + vec3(0., -uTime * 1.1, 0.))) * 19., thick = murk + den * .10;
    vec3 q = uBlaze.xyz - w; float below = air(uAir, p - vec3(0., .055, 0.)).w; vec3 glow = room + uBlazeC * uBlaze.w * .040 / (.05 + dot(q, q)) + vec3(1., .30, .05) * uFireC * smoothstep(.10, .7, below) * .12;
    sum += through * dt * (hot * den * uFireC * (.26 + 2.6 * h * h * h) + murk * vec3(.27, .255, .25) * glow); through *= exp(-thick * dt); }
  o0 = vec4(sum * uLift * uShown, (1. - through) * uShown); }`;

// ---- flakes of black skin and scraps of brown paper, and sparks
const FLAKE_VERTEX = `precision highp float; in vec3 position; in vec4 iA, iQ, iS; in vec3 iB; uniform mat4 uVP, uWas; out vec2 at; out vec3 vP, vN; out vec4 vS; out vec4 vNow, vOld;
vec3 turn(vec4 q, vec3 p) { return p + 2. * cross(q.xyz, cross(q.xyz, p) + q.w * p); }
void main() { at = position.xy; vS = iS; float c = iS.w; vec3 p = vec3(at.x, at.y * (.65 + .7 * fract(iS.x * 7.13)), c * (at.x * at.x - .4) + c * .7 * at.x * at.y), n = normalize(vec3(-c * (2. * at.x + .7 * at.y), -c * .7 * at.x, 1.)); p = turn(iQ, p * iA.w); vN = turn(iQ, n); vP = iA.xyz + p; gl_Position = uVP * vec4(vP, 1); vNow = gl_Position; vOld = uWas * vec4(iB + p, 1); }`;
const FLAKE_FRAGMENT = `${COMMON}${SEAL} in vec2 at; in vec3 vP, vN; in vec4 vS; in vec4 vNow, vOld; uniform samplerCube uEnv; uniform vec3 uEye, uFireC, uLampC, uBlazeC; uniform vec4 uBlaze, uJit, uLamp[4]; uniform float uEnvGain, uLift, uTime; // vS: which one, how hot, how far gone, how curled
void main() {
  float s = vS.x * 61.7, r = length(at), a = atan(at.y, at.x), edge = 1. - .30 * vnoise(vec2(a * 1.6 + s, s)) - .28 * vnoise(at * 4.3 + s) - .16 * vnoise(at * 11. + s * 3.) - vS.z * (.55 + .5 * vnoise(at * 7. + s)), k = edge - r; if (k < 0.) discard;
  vec3 n = normalize(vN), v = normalize(uEye - vP); if (dot(n, v) < 0.) n = -n; n = normalize(n + (vec3(vnoise(at * 9. + s), vnoise(at * 9. + s + 40.), .5) - .5) * .7);
  float scrap = step(.72, fract(vS.x * 3.7)), core = scrap * smoothstep(.10, .34, k + .55 * (vnoise(at * 2.3 + s) - .62)); vec3 al = mix(vec3(.014, .012, .011), mix(vec3(.10, .045, .016), vec3(.42, .30, .17), smoothstep(.36, .62, k)), core); al = mix(al, vec3(.10, .095, .09), vS.z * .7 * (1. - core));
  vec3 E = textureLod(uEnv, n, 5.).rgb * uEnvGain * .8, q = uBlaze.xyz - vP; float d2 = dot(q, q) + .01; E += uBlazeC * uBlaze.w * (max(0., dot(n, q) / sqrt(d2)) * .8 + .2) / d2 / PI; q = uLamp[0].xyz - vP; d2 = dot(q, q) + .004; E += uLampC * uLamp[0].w * (max(0., dot(n, q) / sqrt(d2)) * .8 + .2) / d2 / PI;
  float hot = vS.y, rim = exp(-k * k / (.0022 + .014 * hot)), patch_ = pow(vnoise(at * 5. + s + uTime * .7), 3.) * hot; vec3 c = al * E + vec3(1., .20, .022) * uFireC * (rim * (.35 + 1.3 * hot) + patch_ * 1.5) * smoothstep(.0, .25, hot) * (.7 + .5 * vnoise(vec2(uTime * 7. + s, a)));
  o0 = vec4(c * uLift, 1); o1 = vec4(oct(n), .85, 0.); o2 = vec4((vNow.xy / vNow.w - uJit.xy - vOld.xy / vOld.w) * .5, 0, 0); seal(); }`;
const SPARK_VERTEX = `precision highp float; in vec3 position; in vec4 iA; in vec4 iB; uniform mat4 uVP; uniform vec3 uEye; out vec2 at; out float hot; void main() { at = position.xy; hot = iB.w; vec3 f = normalize(uEye - iA.xyz), d = iB.xyz, side = normalize(cross(d + vec3(0., 1e-4, 0.), f)); vec3 p = iA.xyz + side * at.x * iA.w + (normalize(d + 1e-5) * iA.w + d * .011) * at.y; gl_Position = uVP * vec4(p, 1); }`;
const SPARK_FRAGMENT = `precision highp float; layout(location = 0) out vec4 o0; in vec2 at; in float hot; uniform vec3 uFireC; uniform float uLift; void main() { float r = dot(at, at); if (r > 1.) discard; o0 = vec4(mix(vec3(1., .16, .015), vec3(1., .55, .16), hot) * uFireC * hot * 7. * (1. - r) * uLift, 0.); }`;
const STEPS = [12, 14, 18, 26, 34, 44]; // through the smoke, for every step of quality
export const sources = () => [STEP, SMOKE, HOLES, EVEN, FREE, [PLUME_VERTEX, PLUME_FRAGMENT], [FLAKE_VERTEX, FLAKE_FRAGMENT], [SPARK_VERTEX, SPARK_FRAGMENT]];

class Gas {
  // keep: its pictures are there all the time. A phone has them only while something burns
  constructor(R, line, keep = true) {
    this.R = R; this.keep = keep; const tex = () => ({value: null}); this.t = 0; this.rounds = 10; this.air = {value: null}; this.murk = {value: null};
    this.bits = Array.from({length: BITS}, () => new T.Vector4()); this.m = {step: shader(STEP, {t: tex(), q: tex(), dt: {value: 0}, uTime: {value: 0}, uNow: {value: 0}, uLine: {value: line}, uBack: {value: new T.Matrix4()}, uBits: {value: this.bits}}), holes: shader(HOLES, {t: tex()}), even: shader(EVEN, {t: tex(), d: tex()}), free: shader(FREE, {t: tex(), d: tex()})}; this.m.smoke = shader(SMOKE, this.m.step.uniforms); if (keep) this.open();
  }
  open() { const t = o => target(512, 192, o); this.free = t(); this.raw = [t(), t()]; this.smoke = [t({format: T.RedFormat}), t({format: T.RedFormat})]; this.holes = t({type: T.FloatType, format: T.RedFormat, minFilter: T.NearestFilter, magFilter: T.NearestFilter}); this.push = [t({format: T.RedFormat}), t({format: T.RedFormat})]; this.air.value = this.free.texture; this.murk.value = this.smoke[0].texture; this.clear(); }
  shut() { if (this.keep || !this.raw) return; for (const x of [this.free, ...this.raw, ...this.smoke, ...this.push, this.holes]) x.dispose(); this.raw = null; this.air.value = this.murk.value = null; }
  clear() { if (!this.raw) return; const R = this.R; for (const x of [this.free, ...this.raw, ...this.smoke, ...this.push, this.holes]) { R.setRenderTarget(x); R.setClearColor(0, 0); R.clear(); } R.setRenderTarget(null); this.rest = 0; }
  once(dt, now) { for (const _ of this.parts(dt, now)); }
  *parts(dt, now) {
    if (!this.raw) this.open(); const {R, m, raw, smoke, push} = this, u = m.step.uniforms; this.t += dt; u.t.value = this.free.texture; u.q.value = smoke[0].texture; u.dt.value = dt; u.uTime.value = this.t; u.uNow.value = now; pass(R, m.step, raw[1]); pass(R, m.smoke, smoke[1]); yield; raw.reverse(); smoke.reverse(); const v = raw[0].texture;
    m.holes.uniforms.t.value = v; pass(R, m.holes, this.holes); yield; m.even.uniforms.d.value = this.holes.texture; for (let i = 0; i < this.rounds; i++) { m.even.uniforms.t.value = push[0].texture; pass(R, m.even, push[1]); push.reverse(); } yield;
    m.free.uniforms.t.value = v; m.free.uniforms.d.value = push[0].texture; pass(R, m.free, this.free); this.murk.value = smoke[0].texture;
  }
  step(dt, now) { this.rest = Math.min(this.rest + dt, .05); const n = this.rest > .024 ? 2 : 1, h = this.rest / n; if (this.rest < this.every) return; for (let i = 0; i < n; i++) this.once(h, now); this.rest = 0; }
}

export class Burn {
  // say(what, how much): what one hears of it
  constructor(S, say = () => {}) {
    this.S = S; this.say = say; this.now = 0; this.state = 'whole'; this.heat = 0; this.dwell = 0; this.power = 0; const paper = S.paper, U = S.U; this.home = paper.home; this.back = this.home.clone().invert(); this.calm = globalThis.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
    this.data = new Float32Array(N * 4); this.line = S.line; S.line.image = {data: this.data, width: NX, height: NY}; S.line.needsUpdate = true; this.when = new Float32Array(N).fill(99); this.hang = new Float32Array(N); this.id = new Uint8Array(N); this.gone = new Uint8Array(N); this.pieces = [null];
    this.gas = new Gas(S.renderer, S.line, !S.frugal); this.gas.m.step.uniforms.uBack.value.copy(this.back);
    // the box of the gas, and what flies about in it
    const box = new T.BufferGeometry(), P = []; for (let i = 0; i < 8; i++) P.push(...[0, 1, 2].map(k => LO[k] + (i >> k & 1) * SIZE[k])); box.setAttribute('position', new T.BufferAttribute(new Float32Array(P), 3)); box.setIndex([4, 5, 7, 4, 7, 6, 0, 4, 6, 0, 6, 2, 5, 1, 3, 5, 3, 7, 2, 6, 7, 2, 7, 3, 0, 1, 5, 0, 5, 4]);
    const make = (vertexShader, fragmentShader, uniforms, o = {}) => new T.RawShaderMaterial({glslVersion: T.GLSL3, vertexShader, fragmentShader, uniforms, side: T.DoubleSide, blending: T.NoBlending, ...o}), blend = {depthWrite: false, transparent: true, blending: T.CustomBlending, blendSrc: T.OneFactor, blendDst: T.OneMinusSrcAlphaFactor}, side = S.side.in, own = {...U, uLift: side.uLift, uEnv: side.uEnv, uLamp: side.uLamp}, put = (g, m, to, order = 0) => { const q = new T.Mesh(g, m); q.frustumCulled = false; q.matrixAutoUpdate = false; q.visible = false; q.renderOrder = order; to.add(q); return q; };
    this.shown = {value: 1}; this.plume = put(box, make(PLUME_VERTEX, PLUME_FRAGMENT, {...own, uAir: this.gas.air, uMurk: this.gas.murk, uShown: this.shown, uPath: this.path = {value: 26}}, {...blend, side: T.FrontSide}), S.late, 3);
    const many = (n, base, names) => { const g = new T.InstancedBufferGeometry(); g.index = base.index; g.setAttribute('position', base.attributes.position); const out = {}; for (const [k, size] of names) { const a = new T.InstancedBufferAttribute(new Float32Array(n * size), size); a.usage = T.DynamicDrawUsage; g.setAttribute(k, a); out[k] = a; } g.instanceCount = 0; return [g, out]; };
    [this.fg, this.fa] = many(FLAKES, new T.PlaneGeometry(2, 2, 4, 4), [['iA', 4], ['iQ', 4], ['iS', 4], ['iB', 3]]); this.flakes = put(this.fg, make(FLAKE_VERTEX, FLAKE_FRAGMENT, own), S.scene); this.all = [];
    [this.sg, this.sa] = many(SPARKS, new T.PlaneGeometry(2, 2), [['iA', 4], ['iB', 4]]); this.sparks = put(this.sg, make(SPARK_VERTEX, SPARK_FRAGMENT, own, blend), S.late, 4); this.lit = [];
    this.e = new T.Euler(); this.q = new T.Quaternion(); this.setTier(S.tier); this.reset();
  }
  setTier(t) { this.gas.rounds = [5, 6, 8, 10, 13, 16][t]; this.gas.every = t > 1 ? 0 : 1 / 32; this.path.value = STEPS[t]; this.rate = [.4, .5, .8, 1, 1, 1][t]; }
  // every program is used once while there is nothing to see, one in a frame, so that the first fire does not have to wait for the card
  *meeting() { for (const what of ['gas', 'plume', 'flakes', 'sparks']) { if (this.state !== 'whole') return; if (what === 'gas') yield* this.gas.parts(1 / 60, 0); else { if (this[what].geometry.instanceCount === 0) this[what].geometry.instanceCount = 1; this.met = what; } yield; this.met = null; } this.gas.clear(); this.gas.shut(); }
  get burning() { return this.state === 'burning'; }
  get spent() { return this.state === 'gone'; }
  // as if there had never been a fire
  forget() { this.reset(); this.heat = this.soot = this.power = 0; this.all = []; this.lit = []; this.gas.clear(); this.gas.shut(); }
  reset() { this.state = 'whole'; this.now = 0; this.data.fill(0); for (let i = 0; i < N; i++) this.data[i * 4] = 99; this.line.needsUpdate = true; this.id.fill(0); this.gone.fill(0); this.pieces = [null]; this.S.paperU.value.w = 0; this.S.paper.bits = null; for (const m of this.S.nodes.poster.meshes) m.userData.burnt = false; this.dwell = 0; this.cried = false; }

  // ---- the line: from where the flame touched it, along the quickest way to every point
  light(at) {
    const l = at.clone().applyMatrix4(this.back), s0 = sat(l.x / WIDE + .5), t0 = sat(l.y / HIGH + .5), {when, hang, data} = this, seed = Math.random() * 99, lattice = (x, y) => { const h = Math.sin(x * 127.1 + y * 311.7 + seed) * 43758.5453; return h - Math.floor(h); }, noise = (x, y) => { const i = Math.floor(x), j = Math.floor(y), f = ease(x - i), g = ease(y - j); return mix(mix(lattice(i, j), lattice(i + 1, j), f), mix(lattice(i, j + 1), lattice(i + 1, j + 1), f), g); };
    const slow = new Float32Array(N); for (let j = 0; j < NY; j++) for (let i = 0; i < NX; i++) slow[j * NX + i] = Math.exp(1.15 * (noise(i * .13, j * .13) - .5) + .9 * (noise(i * .37 + 9, j * .37) - .5)); when.fill(99);
    const open = [], push = (k, t) => { when[k] = t; let i = open.push(k) - 1; while (i > 0) { const p = i - 1 >> 1; if (when[open[p]] <= when[open[i]]) break; [open[p], open[i]] = [open[i], open[p]]; i = p; } }, pop = () => { const k = open[0], z = open.pop(); if (open.length) { open[0] = z; let i = 0; for (;;) { let c = 2 * i + 1; if (c >= open.length) break; if (c + 1 < open.length && when[open[c + 1]] < when[open[c]]) c++; if (when[open[i]] <= when[open[c]]) break; [open[c], open[i]] = [open[i], open[c]]; i = c; } } return k; };
    const dx = WIDE / (NX - 1), dy = HIGH / (NY - 1), ways = [[1, 0], [-1, 0], [0, 1], [0, -1], [1, 1], [-1, 1], [1, -1], [-1, -1], [1, 2], [-1, 2], [2, 1], [-2, 1], [2, -1], [-2, -1], [1, -2], [-1, -2]].map(([a, b]) => { const l = Math.hypot(a * dx, b * dy), up = b * dy / l; return [a, b, l / (.040 * (up > 0 ? 1 + 1.75 * up ** 1.5 : 1 + .52 * up))]; });
    push(Math.round(t0 * (NY - 1)) * NX + Math.round(s0 * (NX - 1)), .75); const done = new Uint8Array(N);
    while (open.length) { const k = pop(); if (done[k]) continue; done[k] = 1; const i = k % NX, j = (k - i) / NX; for (const [a, b, c] of ways) { const x = i + a, y = j + b; if (x < 0 || y < 0 || x >= NX || y >= NY) continue; const n = y * NX + x, t = when[k] + c * (slow[k] + slow[n]) / 2; if (!done[n] && t < when[n]) push(n, t); } }
    let end = 0; for (let k = 0; k < N; k++) { const i = k % NX, j = (k - i) / NX; if (when[k] > 7) when[k] = 7 + (when[k] - 7) * .55; hang[k] = .75 + 2.1 * noise(i * .42 + 31, j * .42) ** 1.5 + .35 * lattice(i, j); data[k * 4] = when[k]; data[k * 4 + 1] = hang[k]; data[k * 4 + 2] = 0; end = Math.max(end, when[k] + hang[k]); }
    // the height of it: when most of the sheet is alight at once. Somebody sees it from across the street just after that
    const alight = t => { let n = 0; for (let k = 0; k < N; k++) if (t > when[k] - .1 && t < when[k] + .6) n++; return n; }; let top = 0, peak = 3; for (let t = 1; t < end; t += .1) { const n = alight(t); if (n >= top * .97) { top = Math.max(top, n); peak = t; } } this.cry = peak + .75;
    this.end = end; this.line.needsUpdate = true; this.id.fill(0); this.gone.fill(0); this.pieces = [null]; this.now = .001; this.state = 'burning'; this.cried = false; this.check = 0; this.gas.clear(); this.S.paper.kindle(when, NX, NY); this.say('flare');
  }

  // where a point of the sheet is just now
  place(k, out) { const p = this.S.paper, i = k % NX, j = (k - i) / NX; return p.point(i / (NX - 1), j / (NY - 1), this.id[k], out); }
  // what still hangs together, and on what. Black skin carries nothing
  part() {
    const {when, hang, id, gone, data, now} = this, seen = new Uint8Array(N), weak = k => gone[k] || now - when[k] > .16; let fresh = false;
    for (let k0 = 0; k0 < N; k0++) {
      if (seen[k0] || weak(k0)) continue; const me = id[k0], heap = [k0], all = []; seen[k0] = 1; let nail = false; while (heap.length) { const k = heap.pop(), i = k % NX, j = (k - i) / NX; all.push(k); if (Math.abs(i / (NX - 1) - .5) < .07 && j / (NY - 1) > .92) nail = true; for (const [a, b] of [[1, 0], [-1, 0], [0, 1], [0, -1]]) { const x = i + a, y = j + b; if (x < 0 || y < 0 || x >= NX || y >= NY) continue; const n = y * NX + x; if (!seen[n] && id[n] === me && !weak(n)) { seen[n] = 1; heap.push(n); } } }
      if (me === 0 && nail) continue; const p = this.pieces[me]; if (me && p.lead === undefined) { p.lead = all.length; p.keep = all; continue; } if (me && all.length > p.lead) { const was = p.keep; p.keep = all; p.lead = all.length; this.split(was, me); fresh = true; continue; } this.split(all, me); fresh = true;
    }
    for (const p of this.pieces) if (p) { delete p.lead; delete p.keep; }
    // skin that has hung long enough, and skin with nothing left beside it, goes as flakes
    for (let k = 0; k < N; k++) if (!gone[k] && now - when[k] > hang[k]) { gone[k] = 1; if (Math.random() < .115 * this.rate) this.flake(k); }
    if (fresh) { this.line.needsUpdate = true; this.S.paper.bits = {id: this.id, NX, NY, list: this.pieces}; }
  }
  split(cells, from) {
    const {id, gone, data} = this; if (cells.length < 12 || this.pieces.length > MANY) { for (const k of cells) { gone[k] = 1; data[k * 4 + 1] = -9; if (Math.random() < .22 * this.rate) this.flake(k); } return; }
    const n = this.pieces.length, c = V(), p = V(); for (const k of cells) c.add(this.place(k, p)); c.multiplyScalar(1 / cells.length); const old = this.pieces[from];
    const piece = {c0: old ? old.c0.clone().add(c.clone().sub(old.c).applyQuaternion(old.q.clone().invert())) : c.clone(), c, v: old ? old.v.clone().add(V(rnd(-.15, .15), .1, rnd(-.05, .1))) : V(0, 0, .06), q: old ? old.q.clone() : new T.Quaternion(), q0: old ? old.q.clone() : new T.Quaternion(), t: 0, ph: Math.random() * 6.28, w: rnd(3.4, 4.6), side: rnd(-1, 1), yaw: rnd(-.8, .8), cells, down: false}; this.pieces.push(piece);
    // the skin round it goes with it, as far as it is still there
    for (const k of cells) { id[k] = n; data[k * 4 + 2] = n; } const ring = new Set(); for (const k of cells) { const i = k % NX, j = (k - i) / NX; for (let a = -2; a <= 2; a++) for (let b = -2; b <= 2; b++) { const x = i + a, y = j + b, m = y * NX + x; if (x >= 0 && y >= 0 && x < NX && y < NY && id[m] === from && this.now - this.when[m] > .16) ring.add(m); } } for (const k of ring) { id[k] = n; data[k * 4 + 2] = n; }
    this.say('tear');
  }
  ground(x, z) { return x > 1.17 && x < 2.86 && z < -2.44 ? LID : x > 1.17 && x < 2.86 && z < -2.02 ? .80 : .004; }
  fall(p, dt) {
    p.t += dt; if (p.down) { p.q.slerp(p.flat, Math.min(1, dt * 7)); return; } const s = Math.sin(p.t * p.w + p.ph), c = Math.cos(p.t * p.w + p.ph), g = this.ground(p.c.x, p.c.z);
    p.v.y += (-1.9 - p.v.y * (2.1 + .9 * Math.abs(c))) * dt; p.v.x += (c * 1.5 + p.side * .25 - p.v.x * 1.7) * dt; p.v.z += (.42 * ease(p.t / .5) - p.v.z * 1.5) * dt; p.c.addScaledVector(p.v, dt); p.c.z = Math.max(p.c.z, -2.885 + .05 * ease(p.t * 3)); const lie = ease(p.t / 1.1);
    this.q.setFromEuler(this.e.set(-1.05 * lie + .38 * s * lie, p.yaw * lie, .42 * c * ease(p.t / .5), 'YXZ')).multiply(p.q0); p.q.slerp(this.q, Math.min(1, dt * 9));
    if (p.c.y < g + .035) { p.down = true; p.c.y = g + .012; p.v.set(0, 0, 0); p.flat = new T.Quaternion().setFromEuler(this.e.set(-Math.PI / 2 + rnd(-.06, .06), 0, p.yaw * .8, 'YXZ')); this.say('land', .5); }
  }

  // ---- flakes
  flake(k) { const at = this.place(k, V()), a = this.id[k] ? .3 : 1; this.shed(at, rnd(.005, .017) * (Math.random() < .18 ? 1.7 : 1), rnd(.6, 1), V(rnd(-.16, .16), rnd(.02, .50) * a, rnd(.05, .28))); }
  shed(at, size, heat, v) { if (this.all.length >= FLAKES) return; at.z = Math.max(at.z, -2.885); this.all.push({p: at, was: at.clone(), v, size, heat, seed: Math.random(), gone: 0, curl: rnd(-.55, .55), t: 0, ph: Math.random() * 6.28, w: rnd(3, 7), a: rnd(0, 6.28), sp: rnd(-5, 5), q: new T.Quaternion(), axis: V(rnd(-1, 1), rnd(-1, 1), rnd(-.4, .4)).normalize(), slow: rnd(.36, .72), down: false, stay: rnd(16, 34)}); }
  drift(dt, time) {
    const {fa, all} = this, q = this.q; let n = 0; for (let i = all.length - 1; i >= 0; i--) if (all[i].gone >= 1) all.splice(i, 1);
    for (const f of all) {
      f.was.copy(f.p); f.t += dt; f.heat = Math.max(0, f.heat - dt * (f.down ? .55 : .34) * (.6 + f.seed)); if (!f.down) {
        const up = this.power * .55 * Math.max(0, 1 - Math.abs(f.p.x - 1.8) * 2.6) * Math.exp(-f.t * 1.3), s = Math.sin(f.t * f.w + f.ph); f.v.y += (up * 6 + f.heat * .5 - 1.5 - f.v.y * 1.5 / f.slow) * dt; f.v.x += (s * 1.9 + .35 * Math.sin(time * .8 + f.ph) - f.v.x * 1.5) * dt; f.v.z += (Math.cos(f.t * f.w * .8 + f.ph) * 1.1 + .16 - f.v.z * 1.5) * dt; f.p.addScaledVector(f.v, dt); f.a += f.sp * dt * (.5 + Math.abs(s)); if (f.p.z < -2.885) { f.p.z = -2.885; f.v.z = .1; }
        const g = this.ground(f.p.x, f.p.z); if (f.p.y < g + .004) { f.p.y = g + .003; f.down = true; f.t = 0; f.lie = new T.Quaternion().setFromEuler(this.e.set(-Math.PI / 2 + rnd(-.25, .25), rnd(-.2, .2), rnd(0, 6.28))); f.curl *= .6; } }
      else if (f.t > f.stay) f.gone = Math.min(1, f.gone + dt / 5);
      if (f.down) { f.q.slerp(f.lie, Math.min(1, dt * 12)); } else { f.q.setFromAxisAngle(f.axis, f.a); }
      fa.iA.array.set([f.p.x, f.p.y, f.p.z, f.size], n * 4); fa.iQ.array.set([f.q.x, f.q.y, f.q.z, f.q.w], n * 4); fa.iS.array.set([f.seed, f.heat, f.gone, f.curl], n * 4); fa.iB.array.set([f.was.x, f.was.y, f.was.z], n * 3); n++; }
    this.fg.instanceCount = n; this.flakes.visible = n > 0; if (n) for (const a of Object.values(fa)) a.needsUpdate = true;
    // sparks go up with the hot air and die there
    const {sa, lit} = this; let m = 0; for (let i = lit.length - 1; i >= 0; i--) if ((lit[i].t += dt) > lit[i].life) lit.splice(i, 1);
    for (const s of lit) { const k = 1 - s.t / s.life; s.v.y += (1.5 * k - .5 - s.v.y * .9) * dt; s.v.x += (Math.sin(s.t * s.w + s.ph) * 3.4 - s.v.x * 1.2) * dt; s.v.z += (Math.cos(s.t * s.w * .7 + s.ph) * 1.6 + .15 - s.v.z * 1.4) * dt; s.p.addScaledVector(s.v, dt); s.p.z = Math.max(s.p.z, -2.88); sa.iA.array.set([s.p.x, s.p.y, s.p.z, s.size * (.5 + .5 * k)], m * 4); sa.iB.array.set([s.v.x, s.v.y, s.v.z, k ** .7], m * 4); m++; }
    this.sg.instanceCount = m; this.sparks.visible = m > 0; if (m) for (const a of Object.values(sa)) a.needsUpdate = true;
  }

  // flame: where a burning candle is, or null
  step(dt, time, flame) {
    const S = this.S, U = S.U, paper = S.paper; dt = Math.min(dt, .05);
    if (this.state === 'whole') { // held to the sheet for a moment, it catches
      let near = false; if (flame && paper.mode === 'wall') { const l = V().copy(flame).applyMatrix4(this.back); near = l.z < .15 && l.z > -.02 && Math.abs(l.x) < WIDE / 2 + .012 && l.y > -HIGH / 2 - .045 && l.y < HIGH / 2 + .01; if (near) this.touch = V().copy(flame).add(V(0, .018, 0)); }
      this.dwell = near ? this.dwell + dt : Math.max(0, this.dwell - dt * 2); if (this.dwell > .42) this.light(this.touch);
    }
    if (this.burning) {
      const {when, gone, id} = this; this.now += dt; S.paperU.value.w = this.now; if ((this.check -= dt) < 0) { this.check = .07; this.part(); } for (const p of this.pieces) if (p) this.fall(p, dt);
      // how much of it is in flames, and where
      let sum = 0; const at = V(), p = V(), own = this.pieces.map(() => ({n: 0, at: V()})); for (let k = 0; k < N; k += 2) { const a = this.now - when[k]; if (gone[k] || a < -.08 || a > .6) continue; const f = step(-.08, .08, a) * step(.6, .2, a); if (f <= 0) continue; this.place(k, p); sum += f; at.addScaledVector(p, f); const o = own[id[k]]; o.n += f; o.at.addScaledVector(p, f); if (Math.random() < f * dt * .10 * this.rate && this.lit.length < SPARKS) this.lit.push({p: p.clone().add(V(0, 0, .02)), v: V(rnd(-.2, .2), rnd(.3, .9), rnd(.05, .3)), t: 0, life: rnd(.5, 1.7), size: rnd(.0009, .0021), w: rnd(4, 11), ph: Math.random() * 6.28}); }
      const bits = this.gas.bits; for (let i = 0; i < BITS; i++) { const o = own[i + 1]; bits[i].w = o ? Math.min(1, o.n / 7) : 0; if (o?.n) { o.at.multiplyScalar(1 / o.n); bits[i].set(o.at.x, o.at.y + .012, o.at.z, bits[i].w); } }
      const want = sum / 105; this.heat += (want - this.heat) * Math.min(1, dt * 5); if (sum > 1) { at.multiplyScalar(1 / sum); at.y += .10; at.z += .13; this.at ? this.at.lerp(at, Math.min(1, dt * 6)) : this.at = at; }
      if (!this.cried && this.now > this.cry) { this.cried = true; this.say('holler'); }
      paper.char(this.now, time, this.calm); if (this.now > this.end + .3 && this.gone.every(x => x)) { this.state = 'gone'; this.ended = 0; for (const m of S.nodes.poster.meshes) m.userData.burnt = true; S.paperU.value.w = 0; bits.forEach(b => { b.w = 0; }); if (!this.cried) { this.cried = true; this.say('holler'); } }
    } else { this.heat = Math.max(0, this.heat - dt * 1.2); if (this.state === 'gone') this.ended += dt; }
    const live = this.burning || this.state === 'gone' && this.ended < 9; if (live) { this.gas.step(dt, this.burning ? this.now : 0); this.shown.value = this.state === 'gone' ? 1 - ease((this.ended - 5) / 4) : 1; } else if (this.state === 'gone') this.gas.shut(); this.plume.visible = live || this.met === 'plume';
    if (live || this.all.length || this.lit.length) this.drift(dt, time); else { this.flakes.visible = this.met === 'flakes'; this.sparks.visible = this.met === 'sparks'; }
    // the light it gives: it leaps, but it never jumps
    const leap = this.calm ? 1 : 1 + .16 * Math.sin(time * 9.7 + 2 * Math.sin(time * 4.3)) + .10 * Math.sin(time * 23.1 + Math.sin(time * 7.7)); this.power += (this.heat * leap - this.power) * Math.min(1, dt * 14); const w = this.power * .44; U.uBlaze.value.set(this.at?.x || 1.8, this.at?.y || 2, this.at?.z || -2.7, w > .002 ? w : 0);
    const soot = this.state === 'whole' ? this.soot = Math.max(0, (this.soot || 0) - dt * .4) : this.soot = Math.min(1, (this.soot || 0) + dt * .16 * Math.min(1, this.heat * 1.5)); U.uSoot.value = soot; this.say('burn', this.heat);
  }
}

// An empty mug does not stay empty in this house. Beer comes down into it from somewhere above the edge of the picture, and nobody has ever
// seen who holds the jug. What falls gets faster and therefore thinner, and starts to break into beads; some of it jumps out again over the
// rim; and what lands on the bar stays there, a little more of it every time: a film that has crept along the wood, dark at its edge, that
// shows the lamps, and a little foam on it that is gone within half a minute.
import * as T from './vendor/three.js';
import {SEAL} from './glsl.js';
import {ROOMLIGHT, light, AIRY, put, many} from './props.js';

const V = (x = 0, y = 0, z = 0) => new T.Vector3(x, y, z), R = (a = 1, b = 0) => b + Math.random() * (a - b), sat = x => Math.max(0, Math.min(1, x)), ease = x => { x = sat(x); return x * x * (3 - 2 * x); };
const G = 9.81, FAST = 1.5, THICK = .0098, DROPS = 56, LIGHT = ROOMLIGHT.replace(SEAL, '').replace(/void finish.*\n/, '');

// uFall: from which height, to which height, seconds since it began, seconds for which it ran
const FALL_V = `precision highp float; in vec3 position; uniform mat4 uVP; uniform vec3 uEye, uTo; uniform vec4 uFall; out vec3 vP, vX; out vec2 q; out float age, wide; out vec4 vC;
void main() { float s = position.y * .5 + .5, y = mix(uFall.y, uFall.x, s), v = sqrt(${(FAST * FAST).toFixed(3)} + ${(2 * G).toFixed(2)} * max(uFall.x - y, 0.)); age = uFall.z - (v - ${FAST.toFixed(2)}) / ${G.toFixed(2)}; wide = ${THICK.toFixed(4)} * sqrt(${FAST.toFixed(2)} / v);
  vec3 c = vec3(uTo.x, y, uTo.z), f = normalize(vec3(uEye.x - c.x, 0., uEye.z - c.z)); vX = vec3(f.z, 0., -f.x); float d = uFall.x - y; c += vX * (.0016 * sin(age * 7.) + .0011 * sin(age * 19. + 1.)) * min(d, 1.5); q = vec2(position.x * 1.7, y); vP = c + vX * position.x * 1.7 * wide; vC = uVP * vec4(vP, 1.); gl_Position = uVP * vec4(vP + f * .11, 1.); gl_Position.xy = vC.xy / vC.w * gl_Position.w; }`;
const FALL = `${LIGHT} layout(location = 0) out vec4 o0; layout(location = 1) out vec4 still; in vec3 vP, vX; in vec2 q; in float age, wide; in vec4 vC; uniform vec4 uFall; uniform sampler2D uBack; uniform vec2 uIn;
void main() {
  if (age < -.02 || age > uFall.w + .02) discard; float ends = smoothstep(0., .030, age) * smoothstep(0., .050, uFall.w - age), late = smoothstep(.55, 0., uFall.w - age), n = noise3(vec3(age * 23., 3., 1.)), m = noise3(vec3(age * 61., 9., 1.)), fast = sat((.0098 - wide) / .0050);
  float r = (.80 + .34 * n + .26 * (m - .5) * fast) * mix(.35, 1., ends) * mix(1., .35 + 1.1 * smoothstep(.35, .75, m), max(late, .30 * fast)), px = length(fwidth(vP)) / wide, x = q.x / max(r, .02), a = smoothstep(1. + px / r, 1. - px / r, abs(x)) * smoothstep(-.02, .01, age) * smoothstep(-.02, .01, uFall.w - age); a *= min(1., 1.4 / (px + .3)); if (a < .004) discard;
  float up = sqrt(max(0., 1. - min(x * x, 1.))); vec3 V = normalize(uEye - vP), F = normalize(vec3(V.x, 0., V.z)), N = normalize(vX * clamp(x, -1., 1.) + F * (up + .05) + vec3(0., (noise3(vec3(age * 80., x * 2., 4.)) - .5) * .5, 0.)), E = lightAt(vP, N, .7); vec2 u = vC.xy / vC.w * .5 + .5; u.x = u.x - x * .012;
  float deep = 2. * wide * r * up; vec3 pass_ = exp(-deep * vec3(12., 44., 130.)), behind = textureLod(uBack, clamp(u, .002, .998), 0.).rgb / max(uLift, .01), c = behind * pass_ * .85 + E * vec3(.62, .27, .05) * (1. - pass_.b) * .55; // a lens, a finger thick, of beer
  float air = sat(smoothstep(.45, .85, noise3(vec3(age * 38., x * 1.6 + 5., 2.))) * (.25 + .75 * fast) + .22 * fast); c = mix(c, E * vec3(.96, .80, .52) * .80, air * .72); c += gleamAt(vP, N, V, vec3(.03), .12);
  o0 = vec4(c * uLift * a, a); still = vec4(0); }`;

// drops: where, how large; which way, and how much of them is foam
const DROP_V = `precision highp float; in vec3 position; in vec4 iA, iB; uniform mat4 uVP; uniform vec3 uEye; out vec3 vP, vX, vY, vZ; out vec2 q; flat out float foam_; void main() { vZ = normalize(uEye - iA.xyz); vec3 d = iB.xyz - vZ * dot(iB.xyz, vZ); float l = length(d); vY = l > .05 ? d / l : vec3(0, 1, 0); vX = normalize(cross(vY, vZ)); q = position.xy; vP = iA.xyz + (vX * q.x + vY * q.y * (1. + min(l * .35, 1.2))) * iA.w; foam_ = iB.w; vec4 w = uVP * vec4(vP, 1.); w.z -= .0006 * w.w; gl_Position = w; }`;
const DROP = `${LIGHT} layout(location = 0) out vec4 o0; layout(location = 1) out vec4 still; in vec3 vP, vX, vY, vZ; in vec2 q; flat in float foam_; void main() { float l = length(q), px = fwidth(l), a = smoothstep(1., 1. - max(px * 1.5, .1), l); if (a < .01) discard; vec3 N = normalize(vX * q.x + vY * q.y + vZ * sqrt(max(0., 1. - l * l))), E = lightAt(vP, N, .7), c = E * mix(vec3(.60, .24, .04) * (.35 + .65 * (1. - l)), vec3(.94, .84, .66), foam_) + gleamAt(vP, N, vZ, vec3(.03), .10); a *= min(1., .9 / (px * .8 + .2)); o0 = vec4(c * uLift * a, a); still = vec4(0); }`;

// The wet place. position: along the wood. uWet: how much lies there, how much foam, a number of its own, time. uPlace: the middle of it, how far the wood reaches (x, x, z, z)
const POOL_V = `precision highp float; in vec3 position, aWorld; uniform mat4 uVP; out vec3 vP; void main() { vP = aWorld; vec4 w = uVP * vec4(aWorld, 1.); w.z -= .00006 * w.w; gl_Position = w; }`;
const POOL = `${LIGHT} layout(location = 0) out vec4 o0; layout(location = 1) out vec4 still; in vec3 vP; uniform mat4 uVP; uniform vec4 uWet, uPlace, uPool, uStand; uniform vec2 uMid; uniform sampler2D uFroth, uBack;
float field(vec2 p) { // how far inside the wet one is, in metres: a middle that has crept out along the grain, and what was flung further. The more has been spilled the more of it has met
  vec2 d = p - uMid, g = d * vec2(1.25, .88); float n = fbm(p * vec2(17., 11.) + uWet.z), m = vnoise(p * vec2(64., 38.) + uWet.z * 3.), f = uPool.x * (.62 + .76 * n) + .010 * (m - .5) - length(g);
  for (int i = 0; i < 16; i++) { vec3 k = h31(float(i) * 7.13 + uWet.z * 11.); float on = uWet.x * 17. - float(i); if (on <= 0.) break; float a = k.x * 6.2832, s = mix(.055, .175, k.y) * mix(.75, 1.25, uWet.x), r = mix(.004, .017, k.z * k.z) * min(1., on * .5 + .4); f = max(f, r * (.75 + .5 * m) - length((d - s * vec2(cos(a) * .72, sin(a))) * vec2(1.15, .85))); } return f; }
// what is left of the head there, and how thick: islands, then a lace, then single bubbles
float froth(vec2 p, float px, out float k) { float f = field(p), lie = uWet.y; if (f < 0.) { k = 0.; return 0.; } float lod = max(0., log2(px * 1024. / .034)); vec2 u = p / .034; vec4 a = textureLod(uFroth, u, lod), b = textureLod(uFroth, u * .43 + .3, max(0., lod - 1.2)); k = max(a.r, b.g * .8); vec2 d = (p - uMid) * vec2(1.1, .9);
  return smoothstep(.02, .24, lie * (.42 + .85 * smoothstep(.150, .050, length(d))) + .75 * (fbm(p * 46. + uWet.z) - .5) - .10 - (1. - k) * .30 * (1.2 - lie)) * smoothstep(.0, .004, f) * smoothstep(0., .08, lie); }
void main() {
  float edge = min(min(vP.x - uPlace.x, uPlace.y - vP.x), min(vP.z - uPlace.z, uPlace.w - vP.z)); if (edge < 0.) discard; vec3 V = normalize(uEye - vP); float px = length(fwidth(vP.xz)) * .45, k = 0., foam_ = 0., bright = 0.;
  if (uWet.y > .004) for (int i = 0; i < 5; i++) { float h = float(4 - i) * .0011; vec2 p = vP.xz + V.xz / max(V.y, .05) * h; if (p.x > uPlace.y) continue; float t = froth(p, px, k), on = smoothstep(h * 200. - .06, h * 200. + .10, t); if (on * (1. - foam_) > .01) { bright += on * (1. - foam_) * (.60 + .28 * k + 45. * h); foam_ += on * (1. - foam_); } if (foam_ > .97) break; } // it stands up a little, and one looks at it from the side
  vec3 E = lightAt(vP, vec3(0, 1, 0), 0.), c = vec3(0); float f = field(vP.xz), a = 0.; if (f < -.016 && foam_ < .01) discard; float e = max(.0016, px * .5); vec2 s = (vec2(field(vP.xz + vec2(e, 0.)), field(vP.xz + vec2(0., e))) - f) / e;
  float wet = smoothstep(-.4 * px, .0014 + .6 * px, f), damp = smoothstep(-.013, .0, f) * smoothstep(0., .5, uWet.x + .3), rim = exp(-max(f, 0.) / .0028) * wet; vec3 N = normalize(vec3(-.42 * rim * s.x, 1., -.42 * rim * s.y) + .009 * vec3(vnoise(vP.xz * 90.) - .5, 0., vnoise(vP.zx * 90. + 7.) - .5));
  float F = .02 + .98 * pow(1. - sat(dot(N, V)), 5.); c = gleamAt(vP, N, V, vec3(.02), .10) * wet + E * vec3(.20, .070, .008) * wet * .16; c += E * vec3(.95, .62, .34) * rim * .42; a = max(.84 * wet, .55 * damp);
  // seen from this low it is a mirror: what stands behind the bar, upside down, and the mug itself
  vec3 r = reflect(-V, N); r.y = max(r.y, .02); r = normalize(r); float t = r.x < -.01 ? (-2.62 - vP.x) / r.x : 1e3; if (r.z < -.01) t = min(t, (-5.6 - vP.z) / r.z); vec4 q = uVP * vec4(vP + r * min(t, 9.), 1.); vec2 u = q.xy / q.w * .5 + .5, far = smoothstep(vec2(0.), vec2(.05), u) * smoothstep(vec2(1.), vec2(.95), u); vec3 m = mix(E * .10, textureLod(uBack, clamp(u, .002, .998), 0.).rgb / max(uLift, .01), far.x * far.y);
  if (uStand.w > 0.) { vec2 d = vP.xz - uStand.xz, g = r.xz; float A = dot(g, g), B = dot(d, g), C = dot(d, d) - .00205, D = B * B - A * C; if (D > 0. && C > 0.) { float h = (-B - sqrt(D)) / A, y = vP.y + r.y * h - uStand.y; if (h > 0. && y < .15) { float x = sqrt(D / (A * .00205)); vec3 b = y < uStand.w ? E * vec3(.62, .20, .025) * (.35 + .9 * x * x) : y < uStand.w + .022 ? E * vec3(.95, .82, .58) : m * .8 + E * .04; m = mix(m, b, smoothstep(0., .25, x) * smoothstep(.15, .145, y)); } } }
  c += m * F * wet; a = 1. - (1. - a) * (1. - F * wet); c = c * (1. - foam_) + E * vec3(1.06, .99, .86) * bright; a = a * (1. - foam_) + foam_;
  o0 = vec4(c * uLift, a); still = vec4(0); }`;
export const sources = () => [[FALL_V, FALL], [DROP_V, DROP], [POOL_V, POOL]];

export class Pour {
  // mug: whose picture it is drawn into
  constructor(S, mug, sound) {
    this.S = S; this.mug = mug; this.sound = sound; const v = x => ({value: x}), L = light(S), V4 = T.Vector4, solid = (vertexShader, fragmentShader, uniforms) => new T.RawShaderMaterial({glslVersion: T.GLSL3, vertexShader, fragmentShader, uniforms, ...AIRY});
    this.u = {...L, uFall: v(new V4()), uTo: v(V()), uBack: mug.u.uBack, uIn: mug.u.uIn}; this.jet = put(S, mug.over, new T.PlaneGeometry(2, 2, 1, 48), solid(FALL_V, FALL, this.u), 5); this.jet.visible = false;
    const plane = new T.PlaneGeometry(2, 2); plane.deleteAttribute('uv'); plane.deleteAttribute('normal'); [this.g, this.a] = many(plane, DROPS, [['iA', 4], ['iB', 4]]); this.drops = put(S, mug.over, this.g, solid(DROP_V, DROP, {...L}), 6); this.drops.visible = false; this.all = [];
    const p = new T.PlaneGeometry(2, 2, 40, 1), n = p.attributes.position.count; p.setAttribute('aWorld', new T.BufferAttribute(new Float32Array(n * 3), 3)); this.w = {...L, uWet: v(new V4()), uPlace: v(new V4()), uPool: v(new V4()), uMid: v(new T.Vector2()), uFroth: v(mug.froth.texture), uStand: v(new V4()), uBack: mug.u.uBack}; this.pool = put(S, mug.scene, p, solid(POOL_V, POOL, this.w), 0); this.pool.visible = false;
    this.t = -1; this.wet = this.lie = this.shown = 0; this.long = 0; this.high = null;
  }
  get on() { return this.t >= 0; }
  dry() { this.t = -1; this.wet = this.lie = this.shown = 0; this.all.length = 0; this.jet.visible = this.drops.visible = this.pool.visible = false; this.voice(0, 0); }
  // where the wet place is: around the foot of the mug, no further than the wood. high(x): how high that is there
  lay(at, bar, high) {
    const g = this.pool.geometry, P = g.attributes.position, W = g.attributes.aWorld, w = this.w, half = bar ? .30 : .26; w.uMid.value.set(at.x + (bar ? -.012 : 0), at.z + .008); if (bar) w.uPlace.value.set(-2.33, -1.688, at.z - .4, at.z + .4); else w.uPlace.value.set(-.52, .52, at.z - .052, at.z + .052);
    for (let i = 0; i < P.count; i++) { const x = at.x + P.getX(i) * half, z = at.z + P.getY(i) * (bar ? .34 : .06); W.setXYZ(i, x, high(x) + .0009, z); } W.needsUpdate = true; w.uWet.value.z = R(40); this.mid = at.clone(); this.pool.geometry.computeBoundingSphere?.();
  }
  // top: from which height. at: into what. fill(share of it in this moment)
  start(top, at, long, fill) { this.t = 0; this.top = top; this.at = at; this.long = long; this.fill = fill; this.first = false; this.jet.visible = true; this.due = 0; }
  // level: how high the beer stands in the mug by now
  step(dt, level, bar, high, down = true) {
    if (this.mid) this.w.uStand.value.set(this.mid.x, this.mid.y, this.mid.z, down ? Math.max(.012, level - this.mid.y) : 0);
    if (this.t >= 0) {
      const t = this.t += dt, d = this.top - level, down = (Math.sqrt(FAST * FAST + 2 * G * d) - FAST) / G, runs = t > down && t < down + this.long, u = this.u; u.uFall.value.set(this.top, level - .003, t, this.long); u.uTo.value.copy(this.at);
      if (runs) { if (!this.first) { this.first = true; this.sound.hiss?.(.030, .10, {f: 900, Q: .6, a: .006}); } const s = Math.min(1, (t - down) / this.long); this.fill(dt / this.long, s); this.due += dt * (8 + 26 * s * s + (s > .9 ? 46 : 0)); while (this.due > 1) { this.due--; this.fling(s); } this.wet = Math.min(1.25, this.wet + dt / this.long * .20); this.lie = Math.min(1, this.lie + dt / this.long * 1.1); }
      this.voice(runs ? 1 : 0, sat((t - down) / this.long)); if (t > down + this.long + .3) { this.t = -1; this.jet.visible = false; this.fill(0, 2); }
    }
    // the drops: they rise, fall, and are part of the wet place from then on
    const {iA, iB} = this.a; let k = 0; for (const p of this.all) { p.v.y -= G * dt; p.at.addScaledVector(p.v, dt); const floor = bar && p.at.x > -1.685 ? -1 : high(p.at.x); if (p.at.y < floor + p.r * .4) { p.gone = true; if (Math.random() < .35) this.sound.tone?.(R(1500, 700), R(.006, .002), .03, {bend: 1.5}); continue; } if (p.at.y < .2) { p.gone = true; continue; } iA.setXYZW(k, p.at.x, p.at.y, p.at.z, p.r); iB.setXYZW(k++, p.v.x, p.v.y, p.v.z, p.foam); } if (this.all.some(p => p.gone)) this.all = this.all.filter(p => !p.gone);
    this.g.instanceCount = k; this.drops.visible = k > 0; if (k) iA.needsUpdate = iB.needsUpdate = true;
    if (this.t < 0) this.lie *= Math.exp(-dt / 8.5); this.shown += (this.wet - this.shown) * (1 - Math.exp(-dt / 1.1)); this.pool.visible = this.shown > .003; const w = this.w; w.uWet.value.x = this.shown; w.uWet.value.y = this.lie < .02 ? 0 : this.lie; w.uPool.value.x = .150 * Math.min(1, this.shown * 9) ** .5 * (.52 + .62 * this.shown);
  }
  fling(s) { if (this.all.length >= DROPS) return; const a = R(Math.PI * 2), out = R(.62, .22) * (.8 + .5 * s), r = .030, big = R() ** 2; this.all.push({at: V(this.at.x + Math.cos(a) * r, this.at.y + .150, this.at.z + Math.sin(a) * r), v: V(Math.cos(a) * out, R(.95, .45), Math.sin(a) * out), r: .0011 + .0026 * big, foam: Math.random() < .3 + .4 * s ? 1 : 0}); }
  // The air over the beer is a pipe that is closed below: the fuller the mug, the shorter it is and the higher it sings
  voice(on, s) {
    const S = this.sound; if (!S.on || !S.ctx) return; if (!this.L) { if (!on) return; const c = S.ctx, make = (b, type, f, Q) => { const n = c.createBufferSource(), q = c.createBiquadFilter(), v = c.createGain(); n.buffer = b; n.loop = true; q.type = type; q.frequency.value = f; q.Q.value = Q; v.gain.value = 0; n.connect(q); q.connect(v); v.connect(S.hands); n.start(0, Math.random()); return {f: q.frequency, v: v.gain}; }; this.L = [make(S.white, 'bandpass', 600, 7), make(S.white, 'bandpass', 1800, 2.2), make(S.white, 'highpass', 5200, .5), make(S.brown, 'bandpass', 210, 1)]; }
    const f = 343 / 4 / (.131 * (1 - .80 * s) + .023), wob = .8 + .4 * Math.random(); S.to(this.L[0].v, .15 * on * wob, .04); S.to(this.L[0].f, f, .06); S.to(this.L[1].v, .022 * on * wob, .05); S.to(this.L[1].f, f * 3, .06); S.to(this.L[2].v, .008 * on * (.5 + s), .08); S.to(this.L[3].v, .22 * on * (1 - .6 * s) * wob, .05); if (on && Math.random() < .16) S.tone(R(1.25, .8) * f, .012, R(.06, .03), {bend: R(1.7, 1.2), a: .008});
  }
}

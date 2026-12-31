// What answers a hand that touches a thing with nothing to say: the dust of twenty years, no more of it than a finger moves,
// thin as smoke, and so little that one is hardly sure. Metal sounds instead. And when a storm leans on the house, it comes
// down between the boards of the ceiling. It is no picture of a cloud: it is as deep as it is wide, the lamps light it
// from the side they hang on, and where the sun comes in at a window it catches the beam.
import * as T from './vendor/three.js';
import {COMMON, SHADOW} from './glsl.js';
import {solid, AIRY, put, many, light} from './props.js';

const V = (x = 0, y = 0, z = 0) => new T.Vector3(x, y, z), R = (a, b) => a + Math.random() * (b - a), ease = x => { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); };
const MOST = 14;
// iA: where, how thick. iB: how far it reaches along x, y and z, how old (0..1). iC: what colour it is, a number of its own
const VERTEX = `precision highp float; in vec3 position; in vec4 iA, iB, iC; uniform mat4 uVP; uniform vec3 uEye; out vec3 vP; out float deep; flat out vec4 vA, vB, vC;
void main() { vec3 f = normalize(uEye - iA.xyz), X = normalize(cross(vec3(0., 1., 0.), f)), Y = cross(f, X); float r = max(iB.x, max(iB.y, iB.z)); vP = iA.xyz + f * r * .6 + (X * position.x + Y * position.y) * r * 1.12; vA = iA; vB = iB; vC = iC; gl_Position = uVP * vec4(vP, 1.); deep = gl_Position.w; }`;
const FRAGMENT = `${COMMON}${SHADOW} layout(location = 0) out vec4 o0; in vec3 vP; in float deep; flat in vec4 vA, vB, vC; uniform sampler2D tLow, uShadow; uniform Sun uSun; uniform vec3 uEye, uSunC, uLampC, uSky; uniform vec4 uLamp[4], uJit; uniform float uLift; const int N = 26;
// What a finger stirs up is a thimble of dust. The air it hangs in is a field of eddies within eddies, each of which only turns, so that nothing is
// ever squeezed or lost: every place asks where its dust has come from. The older it is, the further that was, and what was a tuft is drawn out into threads
vec3 stir(vec3 p, float age, float own) { float a = .74 * age, f = 1.35; vec3 w = own * vec3(19.1, 7.7, 31.3); for (int i = 0; i < 6; i++) { p += a * sin(p.yzx * f + w + age * vec3(1.7, -2.3, 1.1) * float(i + 1) * .55); p.xy = mat2(.80, -.60, .60, .80) * p.xy; p.yz = mat2(.89, .455, -.455, .89) * p.yz; w = w.zxy * 1.37 + 2.1; a *= .69; f *= 1.72; } return p; }
float dust(vec3 q) {
  float r = dot(q, q); if (r > 1.) return 0.; float rim = (1. - r) * (1. - r), age = vB.w; if (vC.w >= 1.) { vec3 p = stir(q * 1.5, .35 + .5 * age, fract(vC.w)) + vC.w * 37.; float w = noise3(p * 1.1) * .6 + noise3(p * 2.9 + 5.) * .4; return rim * smoothstep(.34 + .16 * age, .80, w); } // a curtain from the ceiling
  vec3 p = stir(q * 1.7, .45 + 1.05 * age, vC.w); float veil = p.x * 5.2, a = 1. - abs(noise3(p * 1.7 + vC.w * 37.) * 2. - 1.); return rim * exp(-dot(p.yz, p.yz) * .55 - veil * veil) * (.10 + 2.1 * a * a * a); } // a veil, no more, and it is folded: where one looks along it there is a line
void main() {
  vec3 ray = vP - uEye; float len = length(ray); vec3 d = ray / len, o = (uEye - vA.xyz) / vB.xyz, k = d / vB.xyz; float a = dot(k, k), b = dot(o, k), h = b * b - a * (dot(o, o) - 1.); if (h <= 0.) discard; h = sqrt(h);
  float wall = texelFetch(tLow, ivec2(gl_FragCoord.xy) / 2, 0).x * len / deep, from = max((-b - h) / a, .04), to = (h - b) / a; bool own = vC.w < 1.; float whole = 1.;
  // What a finger stirred lies on the thing it touched, and is seen whole, however that is shaped and whatever stands near. Only the notebook in the hand hides it. A curtain from the ceiling ends where things begin
  if (own) { float r = max(vB.x, max(vB.y, vB.z)), c = dot(vA.xyz - uEye, d); whole = max(smoothstep(.8, 1., wall), smoothstep(c - r * 2.6, c - r * 1.5, wall)); wall = 1e3; } else to = min(to, wall); if (to <= from || whole <= 0.) discard; float most = .16 * max(uLampC.r, max(uLampC.g, uLampC.b)); /* a pinch of it is no lamp, not even in the sun; and in the darkest corner one sees that something stirs */ float dt = (to - from) / float(N), t = from + dt * ign(gl_FragCoord.xy, uJit.z), T = 1., sun = 6. * (1. - .3) / pow(1.3 + 1.1 * -dot(d, uSun.dir), 1.5) * .16; vec3 S = vec3(0);
  for (int i = 0; i < N; i++, t += dt) { float n = dust(o + k * t); if (n < .004) continue; n *= vA.w * whole * smoothstep(0., .03, wall - t); vec3 p = uEye + d * t, E = uSky + uLampC * (own ? .034 : .010); for (int j = 0; j < 4; j++) { vec3 q = uLamp[j].xyz - p; E += uLampC * uLamp[j].w * .11 / (dot(q, q) + .05); } if (uSun.size.w > .5) E += uSunC * sunray(uShadow, uSun, p) * sun; if (own) E /= 1. + max(E.r, max(E.g, E.b)) / most; float s = 1. - exp(-n * dt); S += T * s * E; T *= 1. - s; }
  if (T > .9995) discard; o0 = vec4(S * vC.rgb * uLift, 1. - T); }`;
export const sources = () => [[VERTEX, FRAGMENT]];

const DUST = [.88, .80, .68], NAILS = 11; // the boards of the ceiling run from the street to the back
export class Puffs {
  constructor(S, F, sound) {
    this.S = S; this.sound = sound; this.all = []; this.next = 0; const plane = new T.PlaneGeometry(2, 2); plane.deleteAttribute('uv'); plane.deleteAttribute('normal'); let g; [g, this.at] = many(plane, MOST, [['iA', 4], ['iB', 4], ['iC', 4]]); this.g = g; const I = S.side.in; this.sky = {value: V()};
    this.mesh = put(S, S.late, g, solid(VERTEX, FRAGMENT, {...light(S), tLow: F.t.tLow, uShadow: I.uShadow, uSun: I.uSun, uSunC: I.uSunC, uSky: this.sky}, {...AIRY, depthTest: false}), 6); this.mesh.visible = false;
  }
  add(o) { if (this.all.length >= MOST) this.all.shift(); this.all.push({t: 0, own: Math.random() * .999, ...o}); }

  // at: where. n: which way is out. tint: what the thing is made of, for its dust has something of it. far: how far from the eye, for
  // what is no larger than a finger there has to be a little larger than a finger to be seen at all
  // It has lain there for years and is only disturbed: it swells, comes up by less than it is wide, and is gone again where it was
  puff(at, n, tint = DUST, k = 1, far = 1.5) { const r = Math.max(.036, Math.min(.070, far * .023)) * R(.92, 1.08) * (.55 + .45 * k); this.add({p: V().copy(at).addScaledVector(n, r * .30).add(V(-r * .38, r * .34, 0)) /* to the side of the finger that is open */, v: V().copy(n).multiplyScalar(r * .45).add(V(R(-.35, .20) * r, R(.75, 1.15) * r, R(-.2, .2) * r)), c: DUST.map((v, i) => v * .84 + Math.min(.9, tint[i] * 1.6) * .16), from: V(.3, .3, .3).multiplyScalar(r), to: V(1.05, .90, 1.05).multiplyScalar(r), life: R(2.1, 2.7), thick: 3.6 * k}); }
  // from between two boards of the ceiling: a thin curtain, which hangs in the air for as long as it likes
  sift(x, z, k = 1) { this.add({p: V(x, 3.20, z), v: V(R(-.03, .03), -.42, 0), c: DUST, from: V(.018, .10, .10), to: V(.12, .52, .26), life: R(2.6, 3.8), thick: .50 * k, own: 1 + Math.random() * .999}); }
  // storm: how hard it blows. Every so often the house gives, and there it comes
  step(dt, storm = 0) {
    if (storm > .3 && (this.next -= dt) < 0) { this.next = R(.25, .75) / storm; const b = Math.floor(R(-NAILS, NAILS)); this.sift(b * .235 + .06, R(-3.6, .7), R(.6, 1.3) * storm); }
    if (!this.all.length) { this.mesh.visible = false; return; } const {iA, iB, iC} = this.at, sky = this.S.side.in.uGain.value[0]; this.sky.value.set(sky.x, sky.y, sky.z).multiplyScalar(.012); let k = 0;
    for (const q of this.all) { q.t += dt; const u = q.t / q.life; if (u >= 1) { q.dead = true; continue; } q.p.addScaledVector(q.v, dt * Math.exp(-q.t * 2.2)); if (storm) q.p.x += Math.sin(q.t * 3 + q.own * 6) * .04 * storm * dt;
      const w = 1 - (1 - u) ** 3, r = c => q.from[c] + (q.to[c] - q.from[c]) * w; iA.setXYZW(k, q.p.x, q.p.y, q.p.z, q.thick * ease(q.t / .30) * (1 - ease(u)) / (r('x') * .5 + (q.own < 1 ? .008 : .03))); iB.setXYZW(k, r('x'), r('y'), r('z'), u); iC.setXYZW(k++, ...q.c, q.own); }
    if (this.all.some(q => q.dead)) this.all = this.all.filter(q => !q.dead); this.g.instanceCount = k; this.mesh.visible = k > 0; if (k) iA.needsUpdate = iB.needsUpdate = iC.needsUpdate = true;
  }

  // ---- the hand
  // h: what the ray met (Stage.strike)
  touch(h) {
    if (!h) return; const m = this.S.book.materials[h.mat], gold = h.gold; if (m.name === 'mirror' || m.name === 'foil') return this.sound.tap(); /* the sign stands behind glass */ if (m.name === 'rail') return this.sound.pole(((.62 - h.at.z) / 1.24 % 1 + 1) % 1); if (m.metal > .5 || gold) return this.sound.ting(gold ? 1.9 : m.name.includes('iron') ? 1.35 : 1, gold);
    this.sound.puff(); this.puff(h.at, h.n, m.mean, 1, h.far);
  }
}

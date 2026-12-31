// Mist in the valley beyond the windows. It lies on the ground like slow water: it is carried by the wind,
// runs off where it stands high, and is born again out of the hollows. The window looks along it,
// so its banks roll before the sky and no two evenings have the same outline.
import * as T from './vendor/three.js';
import {COMMON} from './glsl.js';
import {shader, pass, target} from './stage.js';
const N = 96, LAND = 72; // metres, after which it repeats

const ROLL = `${COMMON} in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D t; uniform float dt, uTime, uMuch, uFresh; uniform vec2 uBlow; const float L = ${LAND}., e = 1. / ${N}.;
float ring(vec2 p) { vec2 a = p * 6.28318 / L; return fbm(vec2(cos(a.x), sin(a.x)) * 1.9 + vec2(cos(a.y), sin(a.y)) * 2.3 + vec2(uTime * .011, -uTime * .007)); } // no seam where it repeats
void main() {
  vec2 p = uv * L; vec4 c = texture(t, uv), s = texture(t, uv - c.xy * dt / L); float r = texture(t, uv + vec2(e, 0)).z, l = texture(t, uv - vec2(e, 0)).z, u = texture(t, uv + vec2(0, e)).z, d = texture(t, uv - vec2(0, e)).z; const float h2 = 2. * L * e;
  vec2 v = s.xy - dt * .22 * vec2(r - l, u - d) / h2; vec2 w = uBlow + 1.1 * (vec2(vnoise(p * .13 + uTime * .05), vnoise(p * .13 + 51. - uTime * .04)) - .5); v = mix(v, w, sat(dt * .20)); v = clamp(v, -5., 5.);
  float div = (texture(t, uv + vec2(e, 0)).x - texture(t, uv - vec2(e, 0)).x + texture(t, uv + vec2(0, e)).y - texture(t, uv - vec2(0, e)).y) / h2, born = uMuch * (.55 + 3.9 * smoothstep(.40, .66, ring(p)));
  float h = mix(s.z, (r + l + u + d) * .25, .02); h = clamp(h - dt * h * div, 0., 11.); h = mix(h, born, uFresh > .5 ? 1. : sat(dt * .11)); o = vec4(v, h, 1.);
}`;
export const SOURCES = [ROLL];

// What a line of sight meets in it. rgb: its light, a: how much of what is behind still shows.
export const MIST = `uniform sampler2D uMist; uniform vec4 uMistK; uniform vec3 uDusk; uniform int uMarch; // how thick, how much colour the evening has
// the window is a slit nine degrees wide, so across it the land is laid out four times as close as along it
vec4 mist(vec3 e, vec3 v, vec3 across, vec3 along, vec3 shade, vec3 rim, float t) {
  float T = 1., n = float(uMarch), s = 17., q = pow(4.6, 1. / max(n, 1.)), j = ign(gl_FragCoord.xy, uJit.z); vec3 S = vec3(0); s *= pow(q, j); for (int i = 0; i < 16; i++) { if (i >= uMarch) break; vec3 p = e + v * s; float ds = s * (q - 1.); s *= q; vec2 g = vec2(dot(p, across) * 4.2, dot(p, along)); float h = texture(uMist, g / ${LAND}.).z; h = h * h * .85; if (p.y > h + 2.4) continue; // what stands high stands steep
    
    float top = h + (noise3(vec3(g.x * .34 - t * .15, p.y * .8 + t * .06, g.y * .13)) - .5) * 2.2 + (noise3(vec3(g.x * .95 - t * .28, p.y * 2.1, g.y * .3)) - .5) * .9, den = smoothstep(-.1, 1.0, top - p.y) * uMistK.x * 1.7, a = 1. - exp(-den * ds); S += T * a * mix(shade, rim, exp(-max(top - p.y, 0.) * .85)); T *= 1. - a; }
  return vec4(S, T); }`;

export class Mist {
  constructor(renderer, U) { this.R = renderer; this.U = U; const o = {wrapS: T.RepeatWrapping, wrapT: T.RepeatWrapping}; this.t = [target(N, N, o), target(N, N, o)]; this.time = Math.random() * 900; this.rest = 0; this.m = shader(ROLL, {t: {value: null}, dt: {value: 0}, uTime: {value: 0}, uMuch: {value: 1}, uFresh: {value: 1}, uBlow: {value: new T.Vector2()}}); for (const x of this.t) { renderer.setRenderTarget(x); renderer.setClearColor(0, 0); renderer.clear(); } }
  once(dt, day, fresh = 0) { const u = this.m.uniforms, w = day.wind; this.time += dt; u.t.value = this.t[0].texture; u.dt.value = dt; u.uTime.value = this.time; u.uMuch.value = day.mist[1]; u.uFresh.value = fresh; u.uBlow.value.set(.5 + .55 * w[2], -.25 + .4 * w[1]); pass(this.R, this.m, this.t[1]); this.t.reverse(); this.U.uMist.value = this.t[0].texture; }
  start(day) { this.once(1 / 30, day, 1); for (let i = 0; i < 40; i++) this.once(.12, day); }
  step(dt, day) { this.rest += dt; if (this.rest < 1 / 31) return; this.once(Math.min(.1, this.rest * 1.7), day); this.rest = 0; } // half as often as the picture; nothing in it is quick
}

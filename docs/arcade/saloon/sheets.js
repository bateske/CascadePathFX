// The first time a song has been played to its end, somebody's sheet of it comes in at the door on the wind, goes once
// round the room and stops before the eyes of whoever played. A click, and it turns over and goes to where music
// belongs, on top of the pile that leans above the keys. A click on the pile, and it lies fanned out in the hand to be
// thumbed through: the one under the finger stands up and shows its title and its stars.
import * as T from './vendor/three.js';
import {Paper} from './paper.js';
import {Pack, block, GY} from './pack.js';
import {engrave, sign, PAGE, STAR, SEAL} from './engraver.js';
import {ROOMLIGHT, light, solid, AIRY, put} from './props.js';

const V = (x = 0, y = 0, z = 0) => new T.Vector3(x, y, z), M = () => new T.Matrix4(), Q = () => new T.Quaternion(), sat = x => Math.max(0, Math.min(1, x)), ease = x => { x = sat(x); return x * x * (3 - 2 * x); }, mix = (a, b, k) => a + (b - a) * k;
const FULL = .5556, WIDE = .45 * FULL, HIGH = .60 * FULL, ACROSS = 40, UP = 54; /* one upon the other, and how far they lean back */
const THICK = .0007, LEAN = .1358, NX = 20, NY = 27;
const VERTEX = `precision highp float; in vec4 aP, aO; in vec2 aN, uv; uniform mat4 modelMatrix, uVP, uWas, uMoved; uniform vec3 uEye; uniform float uNear; out vec3 vP, vN; out vec2 vU; out vec4 vNow, vOld;
vec3 unoct(vec2 e) { vec3 n = vec3(e, 1. - abs(e.x) - abs(e.y)); if (n.z < 0.) n.xy = (1. - abs(n.yx)) * vec2(n.x < 0. ? -1. : 1., n.y < 0. ? -1. : 1.); return normalize(n); }
void main() { vec4 w = modelMatrix * vec4(aP.xyz, 1.); vP = w.xyz; vN = mat3(modelMatrix) * unoct(aN); vU = uv; gl_Position = uVP * w; vNow = gl_Position; vOld = uWas * (uMoved * vec4(aO.xyz, 1.)); vec4 near = uVP * vec4(vP + normalize(uEye - vP) * uNear, 1.); gl_Position.z = near.z / near.w * gl_Position.w; }`;
// A sheet of the pack (pack.js): the net says how far out it stands, and a smooth surface goes through its places
const LAYER = `precision highp float; precision highp int; precision highp sampler2D; in vec2 uv; uniform sampler2D uNet; uniform mat4 uPack, uPackWas, uVP, uWas; uniform vec4 uPose, uPosed; uniform vec2 uRow; uniform vec3 uEye; out vec3 vP, vN; out vec2 vU; out vec4 vNow, vOld;
void four(float x, int m, out int i, out vec4 w, out vec4 d) { i = clamp(int(floor(x)), 0, m - 1); float f = x - float(i), g = f * f, h = g * f; w = .5 * vec4(-f + 2. * g - h, 2. - 5. * g + 3. * h, f + 4. * g - 3. * h, h - g); d = .5 * vec4(-1. + 4. * f - 3. * g, -10. * f + 9. * g, 1. + 8. * f - 9. * g, 3. * g - 2. * f);
  if (i == 0) { w.yz += vec2(2., -1.) * w.x; d.yz += vec2(2., -1.) * d.x; w.x = d.x = 0.; } if (i == m - 1) { w.zy += vec2(2., -1.) * w.w; d.zy += vec2(2., -1.) * d.w; w.w = d.w = 0.; } }
vec2 lie(vec2 o, vec4 p) { return p.xy + vec2(o.x * p.z - o.y * p.w, o.x * p.w + o.y * p.z); }
void main() { int i, j; vec4 a, b, c, e; four(uv.x * 8., 8, i, a, b); four(uv.y * 10., 10, j, c, e); vec2 z = vec2(0.), d = z; for (int q = 0; q < 4; q++) for (int p = 0; p < 4; p++) { vec2 h = texelFetch(uNet, ivec2(clamp(i + p - 1, 0, 8), int(uRow.x) + clamp(j + q - 1, 0, 10)), 0).rg; z += h * a[p] * c[q]; d += h.x * vec2(b[p] * c[q], a[p] * e[q]); }
  vec2 o = (uv - .5) * vec2(${WIDE.toFixed(6)}, ${HIGH.toFixed(6)}); vec4 w = uPack * vec4(lie(o, uPose), z.x, 1.); vP = w.xyz; vec3 n = normalize(vec3(-d * vec2(${(8 / WIDE).toFixed(4)}, ${(10 / HIGH).toFixed(4)}), 1.)); vN = mat3(uPack) * vec3(lie(n.xy, vec4(0., 0., uPose.zw)), n.z); vU = uv; vNow = gl_Position = uVP * w; vOld = uWas * uPackWas * vec4(lie(o, uPosed), z.y, 1.);
  vec4 near = uVP * vec4(vP + normalize(uEye - vP) * uRow.y, 1.); gl_Position.z = near.z / near.w * gl_Position.w; }`; /* between two that touch there is no more than a hair, so the upper one is given a little more */
// and what lies below the uppermost of a pile at rest, all in one
const BLOCK = `precision highp float; in vec3 position, normal; in vec2 uv; in vec4 aInk, aOver; uniform mat4 uPack, uVP, uWas; out vec3 vP, vN; out vec2 vU; out vec4 vNow, vOld; flat out vec4 vInk, vOver; void main() { vec4 w = uPack * vec4(position, 1.); vP = w.xyz; vN = mat3(uPack) * normal; vU = uv; vInk = aInk; vOver = aOver; vNow = gl_Position = uVP * w; vOld = uWas * w; }`;
const written = (leaf, block) => `${ROOMLIGHT} in vec3 vP, vN; in vec2 vU; in vec4 vNow, vOld; uniform sampler2D uPage; uniform vec4 uTone; ${block ? `flat in vec4 vInk, vOver;
#define uInk vInk
#define uOver vOver
` : 'uniform vec4 uInk, uOver;'} // stars, seal, how far from its place, age; light in the hand
// the sheet that lies over this one, where and how it is turned, takes some light from the paper beside its edge
float under(vec2 u) { if (uOver.w <= 0.) return 1.; const vec2 h = vec2(${WIDE.toFixed(6)}, ${HIGH.toFixed(6)}); vec2 q = (u - .5) * h - uOver.xy; float c = cos(uOver.z), s = sin(uOver.z); q = abs(vec2(c * q.x + s * q.y, c * q.y - s * q.x)) - h * .5; return 1. - .46 * exp(-length(max(q, 0.)) / uOver.w); }
float five(vec2 p, float r) { const vec2 a = vec2(.809016994, -.587785252), b = vec2(-.809016994, -.587785252); p.x = abs(p.x); p -= 2. * max(dot(a, p), 0.) * a; p -= 2. * max(dot(b, p), 0.) * b; p.x = abs(p.x); p.y -= r; vec2 q = .45 * vec2(-a.y, a.x) - vec2(0., 1.); float h = clamp(dot(p, q) / dot(q, q), 0., r); return length(p - q * h) * sign(p.y * q.x - p.x * q.y); }
// gold leaf: how thick it lies here, in widths of the page. Below nothing there is none
${leaf}
void main() {
  bool front = gl_FrontFacing; vec3 n = normalize(vN), v = normalize(uEye - vP); if (dot(n, v) < 0.) n = -n; vec3 g = n; vec2 u = vU; vec2 s = u * vec2(9., 12.) + uInk.w * 17.;
  float ink = 1. - texture(uPage, u).r, cloud = fbm(s * .55), fibre = vnoise(s * vec2(26., 4.)) * .5 + vnoise(s * vec2(5., 31.)) * .5, rim = min(min(u.x, 1. - u.x) * .75, min(u.y, 1. - u.y)), old = smoothstep(.10, .0, rim + (cloud - .5) * .09), fox = smoothstep(.71, .80, vnoise(s * 1.9 + 7.)) * .5 + smoothstep(.78, .86, vnoise(s * 4.3 + 3.)) * .5;
  vec3 paper = mix(vec3(.84, .73, .53), vec3(.70, .55, .345), cloud * .55 + old * .55); paper = mix(paper, vec3(.52, .33, .16), fox * .45) * (.95 + .10 * fibre); vec3 al = paper * mix(1., .955, smoothstep(.485, .5, abs(u.x - .5)));
  vec3 page = texture(uPage, u).rgb; al = front ? al * mix(vec3(1.), page * 1.02, .94) * mix(1.32, 1., uInk.z) : al * (1. - .13 * ink); float crease = exp(-abs(u.y - .5 + .002 * sin(u.x * 9.)) * 160.) + .7 * exp(-abs(u.x - .497) * 210.); al *= 1. - .10 * crease; // it has been folded in a pocket
  vec3 X = normalize(cross(vec3(0., 1., .001), g)), Y = cross(g, X); n = normalize(n + (X * (vnoise(s * 5.) - .5) + Y * (vnoise(s * 5. + 40.) - .5)) * .05 + Y * crease * .10 * sign(u.y - .5));
  vec3 E = mix(lightAt(vP, n, .22), textureLod(uEnv, n, 5.).rgb * uEnvGain * uTone.x + uLampC * uTone.y * (max(0., dot(n, normalize(vec3(-.42, .72, .55))) * .82 + .18)), uInk.z); vec3 c = al * E; float rough = .8;
  float d = front ? leaf(u) : -1., e = max(length(fwidth(u)), 4e-4), on = smoothstep(-e * .5, e * .5, d);
  if (on > 0.) { vec2 h = vec2(.0014, 0.); float up = smoothstep(0., .0065, d), dx = smoothstep(0., .0065, leaf(u + h.xy)) - up, dy = smoothstep(0., .0065, leaf(u + h.yx)) - up; vec2 q = (u - vec2(${SEAL.x}, ${SEAL.y})) * vec2(1., ${(PAGE[1] / PAGE[0]).toFixed(5)}); float w = length(q), ring = uInk.y > .5 && w < ${SEAL.r} ? smoothstep(.0035, .0, abs(w - .050)) + smoothstep(.003, -.001, abs(five(q, .034))) : 0.;
    vec3 m = normalize(g + (-X * dx - Y * dy) * 1.5 + (X * (vnoise(s * 21.) - .5) + Y * (vnoise(s * 21. + 9.) - .5)) * .22); vec3 f0 = vec3(1., .70, .27) * (1. - .45 * ring) * (.88 + .24 * vnoise(s * 12.)); vec3 gold = gleamAt(vP, m, v, f0, .30) * mix(2.2, 1.25, uInk.z) + f0 * E * mix(1.5, .80, uInk.z); c = mix(c, gold, on); rough = mix(rough, .3, on); n = normalize(mix(n, m, on)); }
  finish(front ? c * under(u) : c, n, rough, .10 + .3 * on, vNow, vOld); }`;
const GOLD = `float leaf(vec2 u) { vec2 k = vec2(1., ${(PAGE[1] / PAGE[0]).toFixed(5)}); float d = 1.; for (int i = 0; i < 5; i++) { float a = clamp(uInk.x - float(i), 0., 1.); if (a <= 0.) continue; d = min(d, five((u - vec2(${STAR.x}, ${STAR.y} - ${STAR.step} * float(i))) * k, ${STAR.r} * mix(1.7, 1.04, a))); }
  if (uInk.y > 0.) { vec2 q = (u - vec2(${SEAL.x}, ${SEAL.y})) * k; float a = atan(q.y, q.x), r = ${SEAL.r} * mix(1.6, 1., uInk.y); d = min(d, length(q) - r * (1. + .035 * cos(a * 28.))); } return -d; }`, FRAGMENT = written(GOLD), BLOCK_FRAGMENT = written(GOLD, true);
// the shade a sheet throws on the wood behind it
const SHADE_VERTEX = `precision highp float; in vec3 position; uniform mat4 modelMatrix, uVP; out vec2 at; void main() { at = position.xy * 2.; vec4 w = uVP * modelMatrix * vec4(position.xy * vec2(${(WIDE * 1.10).toFixed(4)}, ${(HIGH * 1.06).toFixed(4)}) + vec2(.003, -.005), -.0007, 1.); w.z -= .00001 * w.w; gl_Position = w; }`;
const SHADE_FRAGMENT = `precision highp float; layout(location = 0) out vec4 o0; in vec2 at; uniform float uDark; void main() { vec2 d = smoothstep(vec2(1.), vec2(.86), abs(at)); o0 = vec4(0., 0., 0., .30 * d.x * d.y * uDark); }`;
export const sources = () => [[VERTEX, FRAGMENT], [LAYER, FRAGMENT], [BLOCK, BLOCK_FRAGMENT], [SHADE_VERTEX, SHADE_FRAGMENT]];

// how the pile leans: one shape for all of them, whichever way each is turned, for they lie on one another
const lean = (x, y) => { const c = (Math.abs(x) / .125) ** 3, up = Math.max(0, y / .167), low = Math.max(0, -y / .167), side = c / (1 + c); return .0013 + .0100 * up * up * side + .0014 * low * low * side + .0007 * Math.sin(x * 36 + y * 12) + .0005 * Math.sin(y * 38); };
// the piano's front, as far as paper can get in its way: how far it stands out at this height, in the piano's own space
const front = y => y > 1.485 ? -1 : y > 1.425 ? .4465 : y > .99 ? .3945 : y > .968 ? .392 : -1;
class Sheet extends Paper {
  constructor() { super(M(), FULL); this.wall = -2.87; const r = this.rest; for (let j = 0; j <= NY; j++) for (let i = 0; i <= NX; i++) r.set([(i / NX - .5) * .45, (j / NY - .5) * .60, 0], 3 * (j * (NX + 1) + i)); for (let c = 0; c < this.L.length; c++) { const p = this.a[2 * c], q = this.a[2 * c + 1]; this.L[c] = Math.hypot(r[p] - r[q], r[p + 1] - r[q + 1]); } }
  place(shape, c, q, size, out, how) { super.place(shape, c, q, size, out, how || (c === this.at && this.flat ? p => { p.z = this.flat(p); } : null)); }
  // where on the pile it will lie, or has lain
  lie(m) { this.home.copy(m); m.decompose(this.at, this.turn, V()); }
  // in at the door, over the shoulder on the right, round by the piano, over the machine and down before the eyes
  enter() { this.mode = 'in'; this.t = 0; this.a0 = V(.42, 1.88, 3.9); this.q0 = Q().setFromEuler(new T.Euler(-1.2, .5, .3)); this.place(this.rest, this.a0, this.q0, FULL, this.x); this.was.set(this.x); this.to.set(this.x); this.c.copy(this.a0); this.q.copy(this.q0); this.k = 1; this.heard = []; this.write(); this.write(); }
  guide(view) {
    const t = this.t, c = V(), q = Q(), spin = Q(), e = new T.Euler(), calm = this.still, hold = this.hold;
    if (this.mode === 'in' && calm) { // no flight for those who want less of that: it is held up, and that is all
      const u = sat(t / .5), first = !this.heard.a; c.copy(view.at); c.y -= .05 * (1 - ease(u)); q.copy(view.turn); this.place(this.rest, c, q, FULL, this.to, (p, s, v) => { p.z += .030 * (2 * s - 1) ** 2 + .028 * (1 - v) ** 3; }); if (first) { this.x.set(this.to); this.was.set(this.to); this.from.set(this.to); this.heard.a = 1; this.say?.('flutter'); } hold.fill(420); this.pin = false; if (u >= 1 && !this.heard.d) { this.heard.d = 1; this.say?.('here'); }
    } else if (this.mode === 'in') {
      const L = 4.4, u = sat(t / L), P = [this.a0, V(.66, 1.98, 2.30), V(.80, 1.68, .75), V(1.24, 1.44, -.55), V(1.66, 1.80, -1.55), V(1.16, 2.02, -.72), V(.42, 1.90, .56), V(-.24, 1.62, .86), view.at], n = P.length - 1, w = mix(u, 1 - (1 - u) ** 1.9, .75) * n, i = Math.min(n - 1, Math.floor(w)), f = w - i, at = k => P[Math.max(0, Math.min(n, k))];
      for (const k of ['x', 'y', 'z']) { const a = at(i - 1)[k], b = at(i)[k], d = at(i + 1)[k], g = at(i + 2)[k]; c[k] = .5 * (2 * b + (d - a) * f + (2 * a - 5 * b + 4 * d - g) * f * f + (3 * b - a - 3 * d + g) * f ** 3); }
      const near = ease((u - .70) / .30), loose = 1 - near; c.y += Math.sin(t * 4.1) * .035 * loose; q.copy(this.q0).slerp(view.turn, ease(u * 1.6)).multiply(spin.setFromEuler(e.set(-Math.PI * 2 * (1 - ease(u * 1.12)) + Math.sin(t * 3.1) * .60 * loose, Math.sin(t * 2.1 + .6) * .75 * loose, Math.sin(t * 2.7 + 1) * .40 * loose))); if (near > .999) q.copy(view.turn);
      const flap = loose * .030; this.place(this.rest, c, q, FULL, this.to, (p, s, v) => { p.z += flap * Math.sin(v * 7 - t * 13 + s * 2) + near * (.030 * (2 * s - 1) ** 2 + .028 * (1 - v) ** 3); });
      for (let j = 0; j <= NY; j++) for (let i = 0; i <= NX; i++) { const v = j / NY, s = Math.abs(i / NX - .5) * 2; hold[j * (NX + 1) + i] = mix(120 + 260 * (1 - s) * (1 - Math.abs(v - .5) * 2), 160 + 420 * v ** 3 + 240 * s ** 4 * (.25 + .75 * v), near); }
      this.pin = false; if (u > .30 && !this.heard.a) { this.heard.a = 1; this.say?.('flutter'); } if (u > .55 && !this.heard.b) { this.heard.b = 1; this.say?.('flutter'); } if (u > .90 && !this.heard.c) { this.heard.c = 1; this.say?.('snap'); } if (u >= 1 && !this.heard.d) { this.heard.d = 1; this.say?.('here'); }
    } else if (this.mode === 'out') {
      const u = sat(t / (calm || this.near ? .7 : 1.25)), g = 1 - (1 - u) ** 2.2, a = this.a0, b = view.at, v = 1 - g, k = ease(u * 1.2), far = a.distanceTo(b) > 1; c.set(0, 0, 0).addScaledVector(a, v * v * v).addScaledVector(far ? V(a.x * .8 + .25, 1.55, -1.35) : a, 3 * v * v * g).addScaledVector(far ? V(.86, b.y - .06, b.z - .4) : b, 3 * v * g * g).addScaledVector(b, g * g * g); if (far) c.y += .055 * ease(t / .16) * (1 - ease((t - .25) / .5)); /* out from behind the edge of the lid first */ const sway = far && !calm ? Math.sin(Math.PI * sat(u / .9)) : 0, r = far && !calm ? ease((u - .06) / .86) : 0; q.copy(this.q0).slerp(view.turn, far ? ease((u - .04) * 1.25) : k).multiply(spin.setFromEuler(e.set(0, r * 2 * Math.PI, sway * -.35))); const held = ease((u - .7) / .3);
      const z0 = this.z0, less = z0 ? 1 - ease(t / .42) : 0, k_ = t * Math.exp(-t * 9); if (z0) c.addScaledVector(this.v0, k_); this.k = mix(this.k0, 1, ease(u * 1.1)); this.place(this.rest, c, q, FULL, this.to, (p, s, v) => { if (less) { const i = 3 * (Math.round(v * NY) * (NX + 1) + Math.round(s * NX)); p.x += less * z0[i]; p.y += less * z0[i + 1]; p.z += less * z0[i + 2]; } p.z += held * (.030 * (2 * s - 1) ** 2 + .028 * (1 - v) ** 3) - sway * .10 * ((2 * v - 1) ** 2 - .33); }); for (let j = 0; j <= NY; j++) for (let i = 0; i <= NX; i++) { const v = j / NY, s = Math.abs(i / NX - .5) * 2; hold[j * (NX + 1) + i] = less * 700 + mix(110 + 420 * v ** 6, 160 + 420 * v ** 3 + 240 * s ** 4 * (.25 + .75 * v), held); } this.pin = false; if (u > .8 && !this.heard.snap) { this.heard.snap = 1; this.say?.('snap'); }
    } else if (this.mode === 'join') { // back among the others in the hand, which have made room for it
      const u = sat(t / (calm ? .3 : .46)), g = ease(u), d = this.dock; c.lerpVectors(this.a0, d.c, g).addScaledVector(d.n, .045 * Math.sin(Math.PI * u)); q.copy(this.q0).slerp(d.q, g); this.place(this.rest, c, q, FULL, this.to, (p, s, v) => { p.z += (1 - g) * (.030 * (2 * s - 1) ** 2 + .028 * (1 - v) ** 3) + g * d.z(s, v) / FULL; }); hold.fill(mix(220, 900, g)); this.pin = false; if (t > (calm ? .3 : .56)) this.done = true;
    } else { // over it goes, and to the piano; it comes down behind the edge of the lid on its lower edge, and leans back
      const L = calm ? .8 : 1.35, u = sat((t - .06) / L), g = mix(u, u * u * (3 - 2 * u), .5), a = this.a0, b = this.at, off = V(0, 0, 1).applyQuaternion(this.turn), v = 1 - g, land = b.clone().addScaledVector(off, .11).add(V(0, .078, 0)), far = a.distanceTo(b) > 1.2; c.set(0, 0, 0).addScaledVector(a, v * v * v).addScaledVector(far ? V(.95, a.y + .05, a.z - .1) : a, 3 * v * v * g).addScaledVector(far ? V(b.x * .85 + .2, 1.66, -1.45) : land, 3 * v * g * g).addScaledVector(land, g * g * g);
      const sway = far && !calm ? Math.sin(Math.PI * u) : 0, r = far && !calm ? ease(u / .92) : 0, after = Math.max(0, t - .06 - L), down = ease(after / .24), drop = ease((after - .10) / .22); q.copy(this.q0).slerp(this.turn, ease(u * 1.1)).multiply(spin.setFromEuler(e.set(sway * -.35 + (1 - down) * .16 * ease(u * 2), r * -2 * Math.PI, sway * .4))); if (after > 0) c.copy(b).addScaledVector(off, .11 * (1 - down)).add(V(0, .078 * (1 - drop), 0)); this.k = mix(this.k0, 0, ease(u)); this.place(this.rest, c, q, FULL, this.to, (p, s, v) => { p.z += sway * .12 * ((2 * s - 1) ** 2 - .33) * FULL; if (after > 0) p.z = mix(p.z, this.flat(p), ease(after / .6)); });
      const flat = ease((after - .1) / .7); for (let i = 0; i < hold.length; i++) { const s = Math.abs((i % (NX + 1)) / NX - .5); hold[i] = after > 0 ? mix(260, 1100, flat) : 130 + 380 * sat(1 - s * 5) ** 2; } this.pin = false; if (down > .5 && !this.heard.slap) { this.heard.slap = 1; this.say?.('slap'); } if (after > 1.3) this.mode = 'wall';
    }
    this.c.copy(c); this.q.copy(q);
  }
}

export class Sheets {
  // band: who listens and keeps count (songs.js); say(what, ...): what is heard of it
  constructor(S, eye, band, sound, tips) {
    this.S = S; this.eye = eye; this.band = band; this.sound = sound; this.tips = tips; this.all = new Map(); this.order = []; this.wait = []; this.up = null; this.small = S.tier > 2 ? [576, 768] : [384, 512]; this.k = 0; this.rx = this.ry = 0; this.still = matchMedia('(prefers-reduced-motion: reduce)'); this.large = document.createElement('canvas');
    this.fan = {on: false, k: 0, at: 0, pick: 0, low: 0, gap: null, swap: null, late: 0}; // gap: whom the others have made room for; swap: who has to come out on top before the hand closes
    // The pack, and where it is: this.F, and a moment ago this.Fw. At home it leans on the ledge above the keys, a hair in front of the piano
    this.pack = new Pack(WIDE, HIGH); this.nest = tips.piano.clone().multiply(M().makeTranslation(-.17, .879 * 1.1 + HIGH / 2 * Math.cos(LEAN) + .006, .4148)).multiply(M().makeRotationX(-LEAN)); this.unnest = this.nest.clone().invert(); tips.pile = {to: this.unnest, from: this.nest, out: [3, 5], lo: V(-WIDE / 2, -HIGH / 2, -.05), hi: V(WIDE / 2, HIGH / 2, .01), many: () => this.fan.on || this.fan.k > .001 ? 0 : this.laid.length}; this.F = this.nest.clone(); this.Fw = this.nest.clone(); this.loose = true; this.wide_ = 0; this.leaving = this.joining = null; this.space = [[], []];
    this.own = light(S); this.own.uOver = {value: new T.Vector4(0, 0, 0, 0)}; this.own.uNear = {value: 0}; this.same = {...this.own, uNet: {value: this.pack.net}, uPack: {value: this.F}, uPackWas: {value: this.Fw}}; this.air = [];
    { const uv = [], idx = []; for (let j = 0; j <= UP; j++) for (let i = 0; i <= ACROSS; i++) { uv.push(i / ACROSS, j / UP); if (i && j) { const k = j * (ACROSS + 1) + i, a = k - ACROSS - 2; idx.push(a, a + 1, k - 1, k - 1, a + 1, k); } } const g = this.page = new T.BufferGeometry(); g.setAttribute('uv', new T.BufferAttribute(new Float32Array(uv), 2)); g.setIndex(idx); }
    this.below = put(S, S.scene, new T.BufferGeometry(), solid(BLOCK, BLOCK_FRAGMENT, {...this.own, uPack: {value: this.nest}, uPage: {value: null}, uTone: {value: new T.Vector4(.9, .33, 0, 0)}}, {side: T.DoubleSide})); this.below.visible = false; { const plane = new T.PlaneGeometry(1, 1); plane.deleteAttribute('uv'); plane.deleteAttribute('normal'); this.shade = put(S, S.late, plane, solid(SHADE_VERTEX, SHADE_FRAGMENT, {...this.own, uDark: {value: 1}}, AIRY), 0); this.shade.visible = false; }
    this.ready = document.fonts.load('40px "Cascade Wood"').catch(() => {}).then(() => { const b = band.book; for (const i of Object.keys(b).map(Number).sort((x, y) => b[x].at - b[y].at)) this.make(i); this.lay(true); this.fetch().q = null; });
  }
  get out() { return !!this.up || this.fan.on; }
  get held() { const p = this.up?.paper; return this.fan.on || !!this.up && (!p || p.mode !== 'in' || p.t > 1.5); } // to be put away again
  get laid() { return this.order.map(no => this.all.get(no)).filter(a => !a.paper); }
  // Where the n-th of them lies: they have been put down one after the other, and nobody has ever knocked the edges even
  skew(no) { const h = k => { const x = Math.sin(no * 12.9898 + k * 78.233 + 3) * 43758.5453; return (x - Math.floor(x)) * 2 - 1; }, w = h(3) * .050; return [h(1) * .015, h(2) * .006 + Math.abs(w) * WIDE * .5, w]; }
  slot(i, no) { const [x, y, w] = this.skew(no); return this.nest.clone().multiply(M().makeTranslation(x, y, i * THICK)).multiply(M().makeRotationZ(w)); }
  make(no, large = false) {
    const l = this.pack.layer(), small = document.createElement('canvas'), tex = new T.CanvasTexture(small), b = this.band.book[no]; [small.width, small.height] = this.small; tex.anisotropy = 8; const own = {uPage: {value: tex}, uInk: {value: new T.Vector4(0, 0, 0, no)}, uTone: {value: new T.Vector4(.9, .33, 0, 0)}, uOver: {value: new T.Vector4(0, 0, 0, 0)}}, pose = {uPose: {value: new T.Vector4()}, uPosed: {value: new T.Vector4()}, uRow: {value: new T.Vector2(l.row * GY, 0)}};
    const a = {no, l, own, pose, small, tex, paper: null, skew: this.skew(no), home: M(), mesh: put(this.S, this.S.scene, this.page, solid(LAYER, FRAGMENT, {...this.same, ...own, ...pose}, {side: T.DoubleSide}))}; l.ink = null; this.all.set(no, a); this.order.push(no); this.print(a, large); own.uInk.value.x = b.stars; own.uInk.value.y = b.stars === 5 ? 1 : 0; return a;
  }
  // large: for the one that is held before the eyes
  print(a, large) {
    const b = this.band.book[a.no], s = this.band.songs[a.no], c = this.large; engrave(c, s, a.no, b.stars === 5); sign(c.getContext('2d'), s, b.cents, b.stars === 5); const d = a.small.getContext('2d'); d.imageSmoothingQuality = 'high'; d.drawImage(c, 0, 0, ...this.small); a.tex.needsUpdate = true; this.S.renderer.initTexture(a.tex); /* now, and not when the pile is taken up and all of them are wanted at once */
    if (large) { if (this.fine) { for (const o of this.all.values()) if (o.own.uPage.value === this.fine) o.own.uPage.value = o.tex; this.fine.dispose(); } const t = this.fine = new T.CanvasTexture(c); t.anisotropy = 8; t.needsUpdate = true; a.own.uPage.value = t; this.S.renderer.initTexture(t); } if (this.S.frugal) c.width = c.height = 1; /* it is drawn anew for the next one */
  }

  // ---- one of the pack becomes soft paper (paper.js) for as long as it is in the air, and is one of the pack again when it has come to lie. There are never more than two or three on the way
  fetch() {
    let q = this.air.find(q => !q.a); if (q) return q; const g = new T.BufferGeometry(), n = (ACROSS + 1) * (UP + 1), P = new Float32Array(n * 4), U = new Float32Array(n * 2), uv = new Float32Array(n * 2), idx = []; for (let j = 0; j <= UP; j++) for (let i = 0; i <= ACROSS; i++) { const k = j * (ACROSS + 1) + i, s = i / ACROSS, t = j / UP; P.set([(s - .5) * .45, (t - .5) * .60, 0, 1], k * 4); U.set([(s * .96 + .02) * 32767 / 16, (1 - t * .96 - .02) * 32767 / 16], k * 2); uv.set([s, t], k * 2); if (i && j) { const a = k - ACROSS - 2; idx.push(a, a + 1, k - 1, k - 1, a + 1, k); } }
    g.setAttribute('aP', new T.BufferAttribute(P, 4)); g.setAttribute('aU', new T.BufferAttribute(U, 2)); g.setAttribute('uv', new T.BufferAttribute(uv, 2)); g.setIndex(idx); const paper = new Sheet(); paper.dress(g, {value: new T.Vector4(0, 0, 0, 1)}); g.deleteAttribute('aU'); paper.press = (x, was) => this.press(x, was); const mesh = put(this.S, this.S.scene, g, solid(VERTEX, FRAGMENT, {...this.own, uNear: {value: 0}, uMoved: {value: M()}, uPage: {value: null}, uInk: {value: new T.Vector4()}, uTone: {value: new T.Vector4()}}, {side: T.DoubleSide})); mesh.visible = false; q = {a: null, paper, mesh}; this.air.push(q); return q;
  }
  soften(a) { const q = this.fetch(), p = q.paper; q.a = a; a.own.uOver.value.set(0, 0, 0, 0); /* nothing lies on a sheet in the air */ Object.assign(q.mesh.material.uniforms, a.own); a.paper = p; p.done = p.near = false; p.h = 0; p.lie(a.home); p.flat = this.flat(a); p.say = what => this.say(a, what); q.mesh.matrix.copy(a.home); q.mesh.matrixWorld.copy(a.home); q.mesh.material.uniforms.uMoved.value.copy(a.home); q.mesh.visible = true; this.loose = true; return p; }
  stiffen(a) { const q = this.air.find(q => q.a === a); if (q) { q.a = null; q.mesh.visible = false; } a.paper = null; a.own.uPage.value = a.tex; this.loose = true; }
  flat(a) { const [x, y, w] = a.skew, c = Math.cos(w), s = Math.sin(w); return p => lean(x + FULL * (p.x * c - p.y * s), y + FULL * (p.x * s + p.y * c)) / FULL; }
  // out of the pack as it is this moment, bent and moving as it is
  loosen(a) {
    const l = a.l, F = this.F, W = this.Fw, p = this.soften(a), h = p.h = 1 / 480, dt = this.dt || 1 / 60, c = Math.cos(l.w), s = Math.sin(l.w), P = V(), O = V(), D = V(), id = (i, j) => j * (NX + 1) + i, H = new Float32Array((NX + 1) * (NY + 1)), A = H.slice(), B = H.slice(), short = (d, k, m) => Math.sqrt(Math.max(d * d * .25, d * d - (H[k] - H[m]) ** 2)); for (let j = 0; j <= NY; j++) for (let i = 0; i <= NX; i++) H[id(i, j)] = this.pack.height(l, i / NX, j / NY);
    for (let j = 0; j <= NY; j++) for (const d of [-1, 1]) for (let i = NX / 2 + d; i >= 0 && i <= NX; i += d) A[id(i, j)] = A[id(i - d, j)] + d * short(WIDE / NX, id(i, j), id(i - d, j)); for (let i = 0; i <= NX; i++) { B[id(i, 13)] = -.5 * HIGH / NY; B[id(i, 14)] = .5 * HIGH / NY; for (let j = 15; j <= NY; j++) B[id(i, j)] = B[id(i, j - 1)] + short(HIGH / NY, id(i, j), id(i, j - 1)); for (let j = 12; j >= 0; j--) B[id(i, j)] = B[id(i, j + 1)] - short(HIGH / NY, id(i, j), id(i, j + 1)); }
    for (let j = 0; j <= NY; j++) for (let i = 0; i <= NX; i++) { const u = i / NX, v = j / NY, x = A[id(i, j)], y = B[id(i, j)], px = l.x + c * x - s * y, py = l.y + s * x + c * y; P.set(px, py, H[id(i, j)]); O.copy(P).applyMatrix4(W); D.set(l.vx - l.vw * (py - l.y), l.vy + l.vw * (px - l.x), this.pack.height(l, u, v, l.v)).multiplyScalar(dt).add(P).applyMatrix4(F).sub(O).multiplyScalar(h / dt).clampLength(0, 3 * h); P.applyMatrix4(F); P.toArray(p.x, 3 * (j * (NX + 1) + i)); P.sub(D).toArray(p.was, 3 * (j * (NX + 1) + i)); }
    const mid = this.pack.height(l, .5, .5), z0 = p.z0 ||= new Float32Array(3 * (NX + 1) * (NY + 1)); for (let j = 0; j <= NY; j++) for (let i = 0; i <= NX; i++) z0.set([(A[id(i, j)] - (i / NX - .5) * WIDE) / FULL, (B[id(i, j)] - (j / NY - .5) * HIGH) / FULL, (H[id(i, j)] - mid) / FULL], 3 * id(i, j)); { const m = 3 * (14 * (NX + 1) + 10); p.v0 = V(p.x[m] - p.was[m], p.x[m + 1] - p.was[m + 1], p.x[m + 2] - p.was[m + 2]).divideScalar(h).clampLength(0, 1.2); } p.to.set(p.x); p.c.set(l.x, l.y, mid).applyMatrix4(F); p.q.setFromRotationMatrix(F).multiply(Q().setFromAxisAngle(V(0, 0, 1), l.w)); p.k = a.own.uInk.value.z; p.write(); p.write(); return p;
  }
  // and back into it, with the bend it has arrived with
  tighten(a) { const l = a.l, p = a.paper, B = this.F.clone().invert(), P = V(), R = V(), at = (s, t, o) => p.point(s, t, 0, o).applyMatrix4(B); for (let j = 0; j < GY; j++) for (let i = 0; i < l.z.length / GY; i++) l.z[j * 9 + i] = at(i / 8, j / 10, P).z; at(.5, .5, P); l.x = l.px = P.x; l.y = l.py = P.y; at(1, .5, P).sub(at(0, .5, R)); l.w = l.pw = Math.atan2(P.y, P.x); this.bow(l, this.wide_); for (let q = 0; q < l.z.length; q++) l.d[q] = l.z[q] - l.base[q]; l.was.set(l.z); l.v.fill(0); l.vx = l.vy = l.vw = 0; l.calm = 0; this.stiffen(a); }
  // Nothing in the air gets through the piano, nor through what lies on it. The lid over the keys has an edge that the paper has to come over
  press(x, was) {
    const E = this.unnest.elements, I = this.tips.unpiano.elements, n = this.nest.elements, w = this.tips.piano.elements, many = this.laid.length * THICK; for (let p = 0; p < x.length; p += 3) {
      const X = x[p], Y = x[p + 1], Z = x[p + 2]; if (Z > -1.95 || Y < .96 || Y > 1.70) continue; let up = 0, on = n; const a = E[0] * X + E[4] * Y + E[8] * Z + E[12], b = E[1] * X + E[5] * Y + E[9] * Z + E[13]; if (many && Math.abs(a) < WIDE / 2 + .028 && Math.abs(b) < HIGH / 2 + .030) up = Math.max(0, lean(a, b) + many - (E[2] * X + E[6] * Y + E[10] * Z + E[14]));
      const u = I[0] * X + I[4] * Y + I[8] * Z + I[12], v = I[1] * X + I[5] * Y + I[9] * Z + I[13], q = I[2] * X + I[6] * Y + I[10] * Z + I[14]; if (Math.abs(u) < .86) { const f = front(v) - q; if (f > up && f < .12) { up = f; on = w; } if (v < .996 && v > .90 && q > .4515 && q < .484) { const over = .996 - v, out = .484 - q, in_ = q - .4515; if (over < out && over < in_) { x[p + 1] += over; was[p + 1] += over * .9; } else { up = out < in_ ? out : -in_; on = w; } } }
      if (up > 0 || up < 0 && on === w) for (let k = 0; k < 3; k++) { x[p + k] += on[8 + k] * up; was[p + k] += on[8 + k] * up * .85; } }
  }

  // ---- the pile: a body of its own for what lies below, and the uppermost sheet on it
  lay(now) { this.order.forEach((no, i) => { const a = this.all.get(no); a.home.copy(this.slot(i, no)); a.paper?.lie(a.home); }); this.loose = true; if (now) { this.aims(0, 0, 0); for (const a of this.laid) this.set(a.l, 0); this.rest(); } }
  // It has come to rest. What cannot be seen any more is not drawn any more
  rest() {
    const all = this.laid; this.loose = false; this.F.copy(this.nest); this.Fw.copy(this.nest); for (const {l} of all) { l.was.set(l.z); l.px = l.x; l.py = l.y; l.pw = l.w; } this.pack.write(all.map(a => a.l)); /* also when it never moved, as after coming back another day */ this.pose(all); this.below.geometry.dispose(); const low = all.slice(0, -1).map(a => ({x: a.l.x, y: a.l.y, w: a.l.w, ink: a.own.uInk.value.toArray()})); if (low.length) { this.below.geometry = block(low, WIDE, HIGH, lean, THICK, all.slice(0, -1).map(a => a.own.uOver.value.toArray())); this.below.material.uniforms.uPage.value = all[0].tex; } this.show_();
  }
  show_() { const all = this.laid, f = this.fan; for (const a of this.all.values()) a.mesh.visible = false; all.forEach((a, i) => { a.mesh.visible = this.loose || i === all.length - 1; a.mesh.renderOrder = -1 - i; }); this.below.visible = !this.loose && all.length > 1; for (const q of this.air) if (q.a) { q.mesh.renderOrder = -99; q.mesh.material.uniforms.uNear.value = this.order.indexOf(q.a.no) * .0003 * this.wide_; } const s = this.shade, dark = 1 - ease(f.k * 9); s.visible = all.length > 0 && dark > 0; s.material.uniforms.uDark.value = dark; if (s.visible) { s.matrix.copy(this.slot(0, all[0].no)); s.matrixWorld.copy(s.matrix); } }
  // the drawing gets to know where everybody is, and who throws a shade on whom
  pose(all) { all.forEach((a, i) => { const l = a.l, {uPose, uPosed, uRow} = a.pose, o = all[i + 1]?.l, r = a.own.uOver.value; uPose.value.set(l.x, l.y, Math.cos(l.w), Math.sin(l.w)); uPosed.value.set(l.px, l.py, Math.cos(l.pw), Math.sin(l.pw)); uRow.value.y = i * .0003 * this.wide_; if (o) { const c = Math.cos(l.w), s = Math.sin(l.w), x = o.x - l.x, y = o.y - l.y; r.set(c * x + s * y, c * y - s * x, o.w - l.w, mix(.0032, Math.min(.011, (this.row?.gap || .03) * .35), this.wide_)); } else r.set(0, 0, 0, 0); }); }

  // ---- a song has been played to its end
  earned(e) { if (!e.first && !e.better) { const a = this.all.get(e.song); if (a && a !== this.up) this.print(a, false); return; } this.wait.push({...e, in: e.first ? 1.6 : 1.0}); }
  show(e) {
    let a = this.all.get(e.song); const had = a?.own.uInk.value.x || 0; if (!a) { a = this.make(e.song, true); a.home.copy(this.slot(this.order.length - 1, a.no)); this.soften(a); a.own.uInk.value.x = a.own.uInk.value.y = 0; a.paper.enter(); this.say(a, 'gust'); } else { this.print(a, true); this.take(a); } this.up = a; a.stamp = {from: Math.min(had, e.stars), to: e.stars, seal: e.stars === 5 && had < 5, t: 0, on: false}; a.own.uInk.value.x = a.stamp.from; a.own.uInk.value.y = 0; a.all = e.all;
  }
  // From the pile, or from among those in the hand: whoever lies under others comes out sideways first, between its neighbours
  take(a) { this.up = a; this.loose = true; if (a === this.laid.at(-1)) { this.loosen(a); this.lift(a); } else { this.leaving = a; this.fan.late = 0; if (this.fan.on) this.fan.gap = a.no; this.say(a, 'off'); } }
  lift(a) { const p = a.paper; p.t = 0; p.a0 = p.c.clone(); p.q0 = p.q.clone(); p.k0 = p.k; p.heard = []; p.mode = 'out'; this.say(a, 'off'); }
  clear(a) { const [x0, x1] = this.pack.span(a.l), all = this.laid; for (let i = all.indexOf(a) + 1; i < all.length; i++) { const [p, q] = this.pack.span(all[i].l); if (x0 < q && x1 > p) return false; } return true; }
  // A click: on the pile, which comes to hand; on one in the hand, which comes closer; on that one, and it goes back among the others.
  // h: what under() has said, or the sheet that was hit. finger: a mouse has shown long ago which one it means, a finger has not
  touch(h, finger) {
    const f = this.fan; if (this.joining) return; if (this.up) { if (f.on && this.up.paper?.mode === 'out') this.rejoin(); else this.away(); return; }
    if (f.on) { if (h.i === undefined) return this.close(); if (f.k < .75) return; /* they are not there yet */ if (finger && h.i !== f.pick) return this.thumb(h.i); this.thumb(h.i); const a = this.all.get(this.order[h.i]); if (a.paper) return; this.print(a, true); return this.take(a); }
    const a = this.all.get(h.no); if (!a || a.paper || f.k) return; if (this.order.length < 2) { this.print(a, true); this.take(a); return; }
    f.on = true; f.swap = f.gap = null; f.pick = f.at = this.order.length - 1; this.loose = true; this.say(a, 'off'); this.sound.book?.('riffle');
  }
  // which of those in the hand lies under this point of the window
  under(x, y) { if (this.up || !this.fan.on || !this.row) return {kind: 'sheet', t: .1}; const {left, total, dist, mid} = this.row, e = this.eye, X = (x / innerWidth * 2 - 1) * e.wide * dist - left, Y = (1 - y / innerHeight * 2) * e.half * dist - mid; if (X < -.03 || X > total + .03 || Math.abs(Y) > HIGH / 2 + .05) return {kind: 'leaf', t: .1}; return {kind: 'sheet', t: .1, i: Math.round(sat(X / total) * (this.order.length - 1))}; }
  thumb(i) { const f = this.fan; if (i === undefined || i === f.pick || this.up || this.joining) return; f.pick = i; this.sound.book?.('riffle'); }
  rejoin() { const a = this.up, p = a.paper; this.up = null; this.joining = a; p.mode = 'join'; p.t = 0; p.done = false; p.a0 = p.c.clone(); p.q0 = p.q.clone(); this.say(a, 'off'); }
  // Everything back to the piano. What has been looked at goes on top, as it does with everybody
  close() { const f = this.fan; if (this.joining) { this.up = this.joining; this.joining = null; } const had = this.up; if (had) this.away(); if (!f.on) return; f.on = false; f.late = 0; f.gap = f.swap = null; const no = this.order[f.pick]; if (!had?.paper && no !== undefined && no !== this.order.at(-1)) f.swap = f.gap = no; this.sound.sheet?.('off'); f.heard = false; }
  top(no) { this.order = [...this.order.filter(x => x !== no), no]; this.lay(); }
  away() {
    const a = this.up, p = a?.paper; if (!a || p?.mode === 'in' && p.t < 1.5) return; if (!p) { if (this.fan.on) { this.up = this.leaving = null; a.own.uPage.value = a.tex; } return; } /* it has not come out yet, and stays */ if (a.stamp) { a.own.uInk.value.x = a.stamp.to; a.own.uInk.value.y = this.band.book[a.no].stars === 5 ? 1 : 0; a.stamp = null; }
    if (this.order.at(-1) !== a.no) this.top(a.no); p.lie(a.home); p.t = 0; p.near = false; p.a0 = p.c.clone(); p.q0 = p.q.clone(); p.k0 = p.k; p.heard = []; p.mode = 'back'; this.up = null; this.say(a, 'off'); if (a.all) { a.all = false; this.due = 1.5; }
  }

  // Where everybody would like to be: on the pile, or spread out in the hand, or in between. The one that is meant lies free
  // of the others, which part to its right and are pushed aside by it; of the rest one sees the margin, where the gold is
  // what is common to all of them, wherever one lies and however it is turned: the lean of the pile, the bow of a hand
  bow(l, e) { const {X, Y} = this.pack, c = Math.cos(l.w), s = Math.sin(l.w), mid = this.row?.mid || 0; for (let q = 0; q < X.length; q++) { const x = l.x + X[q] * c - Y[q] * s, y = l.y + X[q] * s + Y[q] * c; l.base[q] = (e < 1 ? lean(x, y) * (1 - e) : 0) + (e > 0 ? e * .007 * Math.min(1.6, Math.abs((y - mid) / HIGH * 2)) ** 2 : 0); } }
  set(l, e) { l.x = l.tx; l.y = l.ty; l.w = l.tw; this.bow(l, e); this.pack.put(l); }
  aims(e, mx, my) {
    const f = this.fan, R = this.row, n = this.order.length, {X, Y} = this.pack, g = f.gap === null ? -1 : this.order.indexOf(f.gap), side = i => i * R.gap + R.part * ease(sat(i - f.at)), way = this.leaving || f.swap !== null ? ease((f.late - .05) / .13) : 1, room = R && g >= 0 && g < n - 1 ? way * Math.max(0, WIDE + .022 - side(g + 1) + side(g)) : 0; let r = 0;
    this.order.forEach((no, i) => {
      const a = this.all.get(no), l = a.l; if (a.paper && a !== this.joining) return; const low = r * THICK; if (!a.paper) r++; let [x, y, w] = a.skew, hot = 0; const pulled = a === this.leaving || no === f.swap; if (pulled && !R) x += WIDE + .045; /* along the ledge, out from between the others */
      if (e > 0) { const d = i - f.at; hot = Math.max(0, 1 - Math.abs(d)); let p = -R.total / 2 + WIDE / 2 + side(i); const o = p / (R.total / 2); if (i === g) p -= room * .5; else if (g >= 0 && i > g) p += room * .5; x = mix(x, p, e); y = mix(y, R.mid - .020 * o * o + .016 * hot, e); w = mix(w, -.075 * o * (1 - hot) + a.skew[2] * .35 * (1 - hot), e); }
      l.stir = Math.max(l.stir, Math.abs(x - l.tx), Math.abs(y - l.ty), Math.abs(w - l.tw) * .2); l.tx = x; l.ty = y; l.tw = w; l.m = mix(1, .35, hot * e); l.out = pulled || i === g; this.bow(l, e); const {to, k} = l, far = (i - (n - 1) / 2) * .0024, up = .036 * hot + (pulled && R ? .042 : 0), curl = .004 + .005 * Math.abs(a.skew[0]) / .015; let stir = 0;
      for (let q = 0; q < to.length; q++) {
        const u = X[q] / WIDE * 2, v = Y[q] / HIGH * 2; let z = low * (1 - e);
        if (e > 0) z += e * (far - .05 * X[q] * (1 - hot) + curl * (v > 0 ? v * v : 0) * Math.abs(u) ** 3 + up * (1 - .16 * u * u) + hot * (X[q] * -mx * .10 + Y[q] * my * .05)); stir = Math.max(stir, Math.abs(z - to[q])); to[q] = z; const t = (1 - v) / 2; k[q] = mix(430, mix(95 + 420 * t * t, 280, hot), e); }
      l.stir = Math.max(l.stir, stir); });
  }
  // The pack comes to hand, and is fanned out on the way; and it is squared up again on the way back
  hand(dt, time, mx, my) {
    const f = this.fan, v = this.eye, n = this.order.length, calm = this.still.matches; this.Fw.copy(this.F);
    if (f.swap !== null) { f.late += dt; const a = this.all.get(f.swap); if (calm || a.paper || f.late > .7 || this.clear(a)) { f.swap = f.gap = null; this.top(a.no); f.pick = f.at = n - 1; } } else f.k = calm ? +f.on : sat(f.k + (f.on ? dt / 1.0 : -dt / .92));
    let e = 0, light = 0; if (!f.k) { if (this.row) { this.row = null; f.gap = null; this.F.copy(this.nest); this.sound.sheet?.('slap'); } }
    else {
      const fresh = !this.row, half = v.half, dist = Math.max(HIGH / (half * 2 * .585), WIDE * 1.45 / (v.wide * 2 * .92), .42), seen = v.wide * 2 * dist, free = WIDE * .94, gap = Math.max(.0045, Math.min(.062, (seen * .88 - WIDE - free) / Math.max(1, n - 1))), part = Math.max(.02, Math.min(free - gap, seen * .95 - WIDE - gap * (n - 1))), total = WIDE + gap * (n - 1) + part, mid = half * dist * .115; this.row = {left: -total / 2, total, dist, mid, gap, part};
      f.at += (f.pick - f.at) * (1 - Math.exp(-dt * 13)); if (Math.abs(f.pick - f.at) < 1e-4) f.at = f.pick; f.low += ((this.up ? 1 : 0) - f.low) * Math.min(1, dt * 6); const back = V().setFromMatrixColumn(v.look, 2), up = V().setFromMatrixColumn(v.look, 1), right = V().setFromMatrixColumn(v.look, 0), far = dist + .16 * f.low, base = v.at.clone().addScaledVector(back, -far).addScaledVector(up, (v.shift || 0) * far - .07 * f.low + .0012 * Math.sin(time * .9)).addScaledVector(right, v.ray[2].dot(right) * far), look = Q().setFromRotationMatrix(M().makeBasis(right, up, back)), one = V(), p0 = V(), q0 = Q();
      // first straight up, for it stands behind the edge of the lid, then in an arc to the hand
      const K = f.k, thick = this.laid.length * THICK, u = ease((K - .05 - thick * 1.6) / (.77 - thick * 1.6)), g = 1 - u, way = V(1.18, 1.62, -.55); e = ease((K - .36) / .64); light = ease(K * 1.2); this.nest.decompose(p0, q0, one); const p = base.clone().multiplyScalar(u * u).addScaledVector(p0, g * g).addScaledVector(way, 2 * u * g); p.y += (.048 + thick * .5) * ease(K / .09) * (1 - ease((K - .2) / .4)); this.F.compose(p, q0.slerp(look, u), V(1, 1, 1));
    }
    this.wide_ = e; if (!this.loose) return; this.aims(e, mx, my); const all = this.laid, layers = all.map(a => a.l), A = this.F.elements, B = this.Fw.elements, rate = c => dt ? (A[8] * (A[c] - B[c]) + A[9] * (A[c + 1] - B[c + 1]) + A[10] * (A[c + 2] - B[c + 2])) / dt : 0; if (calm && f.k !== this.was_) { for (const l of layers) this.set(l, e); this.was_ = f.k; }
    all.forEach(a => { const d = Math.max(0, 1 - Math.abs(this.order.indexOf(a.no) - f.at)); a.own.uInk.value.z = light; a.own.uTone.value.set(mix(.9, mix(.56, .90, d), light), mix(.33, mix(.18, .33, d), light), 0, 0); });
    const moved = this.pack.step(dt, layers, mix(THICK * .92, .0024, e), f.k < .12 ? THICK * .9 : 0, [rate(12), rate(0), rate(4)].map(v => v * ease((f.k - .03) / .12))); /* no draught behind the edge */ this.pose(all); if (!moved && !f.k && !this.leaving && !this.up) this.rest(); else this.show_();
  }
  // the one under a ray in the room, if there is one: those in front lie over those behind
  find(box) { let best = null; if (this.fan.k) return null; for (const a of this.laid) { const h = box(M().copy(a.home).invert(), V(-WIDE / 2, -HIGH / 2, -.004), V(WIDE / 2, HIGH / 2, .012)); if (h && (!best || h.t < best.t - .0004)) best = {...h, no: a.no}; } return best; }
  say(a, what) { this.sound.sheet?.(what); if (what === 'here' || what === 'snap') if (a.stamp) a.stamp.on = true; }

  step(dt, time, mx = 0, my = 0) {
    if (this.due > 0 && (this.due -= dt) <= 0) this.gilded?.(); // not before the last sheet is out of the way
    for (const e of this.wait) e.in -= dt; if (!this.out && !this.fan.k && this.wait[0]?.in <= 0 && !this.busy?.()) this.show(this.wait.shift()); const v = this.eye; this.dt = dt; this.k += ((this.out ? 1 : 0) - this.k) * Math.min(1, dt * (this.out ? 2.6 : 4)); if (this.k < .001) this.k = 0; let view = null; this.hand(dt, time, mx, my); if (!this.up && this.row && this.fan.on) this.dist = this.row.dist;
    if (this.leaving) { const a = this.leaving, f = this.fan; f.late += dt; if (this.still.matches || f.late > .8 || this.clear(a)) { this.leaving = null; const p = this.loosen(a); this.lift(a); p.near = f.on; this.show_(); } }
    for (const a of this.all.values()) {
      const p = a.paper, ink = a.own.uInk.value, lit = a.own.uTone.value; if (!p) continue; { const k = Math.min(1, dt * 9); lit.x += (.9 - lit.x) * k; lit.y += (.33 - lit.y) * k; } // it is out of the shade of the others
      if (!view) { const half = v.half, dist = this.dist = Math.max(HIGH / (half * 2 * .86), WIDE / (v.wide * 2 * .90), .30), shift = v.shift || 0, back = V().setFromMatrixColumn(v.look, 2), up = V().setFromMatrixColumn(v.look, 1), right = V().setFromMatrixColumn(v.look, 0); this.rx += (my * .30 - this.rx) * Math.min(1, dt * 7); this.ry += (mx * .44 - this.ry) * Math.min(1, dt * 7); view = {at: v.at.clone().addScaledVector(back, -dist).addScaledVector(up, shift * dist).addScaledVector(right, v.ray[2].dot(right) * dist), turn: Q().setFromRotationMatrix(M().makeBasis(right, up, back).multiply(M().makeRotationFromEuler(new T.Euler(this.rx + .016 * Math.sin(time * .9), this.ry, -.015 + .012 * Math.sin(time * .7))))), size: 1}; }
      if (p.mode === 'join') { const l = a.l, m = this.pack.height(l, .5, .5, l.to); p.dock = {c: V(l.tx, l.ty, m).applyMatrix4(this.F), n: V().setFromMatrixColumn(this.F, 2), q: Q().setFromRotationMatrix(this.F).multiply(Q().setFromAxisAngle(V(0, 0, 1), l.tw)), z: (s, t) => this.pack.height(l, s, t, l.to) - m}; }
      p.step(dt, view, null); if (p.mode === 'in' && p.t > 3.4) { const k = 1 - Math.exp(-dt * 7 * ease((p.t - 3.4) / .8)); for (let i = 0; i < p.x.length; i++) { const d = (p.to[i] - p.x[i]) * k; p.x[i] += d; p.was[i] += d; } p.write(); } /* a hand smooths it out */ ink.z = p.k;
      if (p.mode === 'join' && p.done) { this.tighten(a); this.joining = null; this.fan.gap = null; this.pose(this.laid); this.pack.write(this.laid.map(a => a.l)); this.show_(); } else if (p.mode === 'wall') { this.stiffen(a); ink.z = 0; this.aims(this.wide_, 0, 0); this.set(a.l, this.wide_); this.pose(this.laid); this.pack.write(this.laid.map(a => a.l)); this.show_(); }
      const s = a.stamp; if (s?.on) { s.t += dt; const each = .34, k = s.from + Math.max(0, s.t - .35) / each, n = Math.min(s.to, k), whole = Math.floor(n + .55); if (whole > (s.heard ?? s.from) && whole <= s.to) { s.heard = whole; this.sound.stamp?.(whole); this.glitter(p, STAR.x, STAR.y - STAR.step * (whole - 1), 14); } ink.x = n >= s.to ? s.to : Math.floor(n) + ease((n % 1) * 2.2); if (k > s.to + .8 && s.seal) { ink.y = Math.min(1, ink.y + dt * 6); if (!s.sealed) { s.sealed = true; this.sound.stamp?.(6); this.glitter(p, SEAL.x, SEAL.y, 34); } } if (k > s.to + (s.seal ? 1.4 : .1)) { a.stamp = null; } }
    }
  }
  glitter(p, x, y, n) { const at = p.point(x, y, 0, V()), d = V().setFromMatrixColumn(this.eye.look, 2); for (let i = 0; i < n; i++) { const a = Math.random() * 6.283, r = Math.random() ** .5; this.tips.spark(at.clone().addScaledVector(d, .006), V(Math.cos(a) * .10 * r, Math.sin(a) * .10 * r + .03, .03), .35 + Math.random() * .6, .0009 + Math.random() * .0016); } }
}

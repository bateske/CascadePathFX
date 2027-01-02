// A tumbleweed. A Russian thistle that has dried up, broken off at the root and goes where the wind wants it, for miles: a ball of
// curved twigs, light as a hat. It comes by only when dust is flying, and most often in a tornado: never on a fine day.
//
// It is one body with a weight of its own that lies off the middle, and it is not quite round, so nobody has to tell it to hop and
// stagger: it does so as soon as it is fast enough. The wind pushes with the square of how much faster it goes, the ground turns it.
import * as T from './vendor/three.js';
import {COMMON, SEAL, SHADOW} from './glsl.js';

const V = (x = 0, y = 0, z = 0) => new T.Vector3(x, y, z), sat = x => Math.max(0, Math.min(1, x)), MOST = 3, WALL = 5.32, BODY = .42;

// Every twig is a ribbon that turns its flat side to whoever looks, never thinner than a pixel
const VERTEX = `precision highp float; in vec4 aA, aT; uniform mat4 uVP, uWas, uM, uOld, uLight; uniform vec3 uEye; uniform float uThin; uniform vec4 uSunward; out vec3 vP, vN, vO; out vec4 vNow, vOld; out float vS; flat out float vK;
void main() {
  vec3 p = (uM * vec4(aA.xyz, 1.)).xyz, t = normalize(mat3(uM) * aT.xyz), v = uSunward.w > .5 ? uSunward.xyz : normalize(uEye - p), s = cross(t, v); float l = length(s); s = l > .02 ? s / l : vec3(0); float side = sign(aT.w), w = max(aA.w * length(uM[0].xyz), uSunward.w > .5 ? .0050 : uThin * distance(uEye, p) * .56);
  vP = p + s * side * w; vN = v; vS = side; vO = aA.xyz; vK = abs(aT.w) - 1.;
#ifdef CAST
  gl_Position = uLight * vec4(vP, 1.); gl_Position.z = max(gl_Position.z, -1.);
#else
  gl_Position = uVP * vec4(vP, 1.); vNow = gl_Position; vOld = uWas * vec4((uOld * vec4(aA.xyz, 1.)).xyz + s * side * w, 1.); vN = normalize(v + s * side * .9);
#endif
}`;
const FRAGMENT = `${COMMON}${SHADOW}${SEAL} in vec3 vP, vN, vO; in vec4 vNow, vOld; in float vS; flat in float vK; uniform samplerCube uEnv; uniform vec3 uSunC, uLampC, uFlash; uniform vec4 uLamp[4], uJit; uniform float uEnvGain, uLift; uniform mat4 uM; uniform Sun uSun; uniform sampler2D uShadow;
void main() {
  vec3 n = normalize(vN), o = vP - uM[3].xyz; float R = length(uM[0].xyz), in_ = sat(length(vO)), deep = mix(.30, 1., in_ * in_); // little light finds its way to the middle
  vec3 al = mix(mix(vec3(.30, .19, .095), vec3(.52, .385, .20), vK), vec3(.20, .12, .06), (1. - in_) * .7), E = textureLod(uEnv, n, 6.).rgb * uEnvGain * deep * (.75 + .25 * n.y), c;
  for (int i = 0; i < 4; i++) { vec3 l = uLamp[i].xyz - vP; float d2 = dot(l, l) + .02; E += uLampC * uLamp[i].w / d2 / PI * (.30 + .70 * sat(dot(n, l) / sqrt(d2))) * deep; }
  c = al * E;
  if (uSun.size.w > .5) { float b = dot(o, uSun.dir), far = -b + sqrt(max(b * b - dot(o, o) + R * R, 0.)), lit = sunlit(uShadow, uSun, vP + uSun.dir * (far + .05), vec3(0), 0., 1); c += al * uSunC * lit * exp(-far / R * 1.15) * (.25 + .75 * sat(dot(n, uSun.dir) * .8 + .2)) / PI; }
  o0 = vec4(c * uLift, 1); o1 = vec4(oct(n), .85, .02); o2 = vec4((vNow.xy / vNow.w - uJit.xy - vOld.xy / vOld.w) * .5, 0, 0); seal();
}`;
const CAST = `precision mediump float; out vec4 o; void main() { o = vec4(1); }`;
export const SOURCES = [[VERTEX, FRAGMENT], [VERTEX, CAST, {CAST: 1}]];

// It grows: some stems from what was the root, each bent outwards and round, branches on them, and twigs that end where the ball does
function grow(rich) {
  let seed = 20117; const R = (a = 1, b = 0) => { seed = (seed * 48271) % 2147483647; return b + (a - b) * seed / 2147483647; }, A = [], K = [], I = [], dir = () => { const z = R(1, -1), a = R(6.2832), r = Math.sqrt(1 - z * z); return V(r * Math.cos(a), z, r * Math.sin(a)); };
  const stem = (p, d, long, n, w0, w1, bend, tint, kids) => { const turn = dir(), path = []; p = p.clone(); d = d.clone(); const h = long / n; for (let i = 0; i <= n; i++) { path.push([p.clone(), d.clone(), w0 + (w1 - w0) * i / n]); const r = p.length(); d.addScaledVector(turn, bend * h * 3).addScaledVector(dir(), .16); if (r > .72) d.addScaledVector(p, -(r - .72) * 3.4 * h * 4 / Math.max(r, .1)); d.normalize(); p.addScaledVector(d, h); if (p.length() > 1) p.setLength(1); }
    const at = A.length / 4; path.forEach(([q, t, w], i) => { for (const s of [-1, 1]) { A.push(q.x, q.y, q.z, w); K.push(t.x, t.y, t.z, s * (1 + tint)); } if (i < n) { const a = at + i * 2; I.push(a, a + 1, a + 2, a + 2, a + 1, a + 3); } }); kids?.(path); };
  const root = V(0, -.16, 0), stems = rich ? 26 : 18; for (let i = 0; i < stems; i++) { const y = 1 - 2 * (i + .5) / stems, a = i * 2.39996, r = Math.sqrt(1 - y * y), d = V(r * Math.cos(a), y, r * Math.sin(a)).addScaledVector(dir(), .25).normalize();
    stem(root, d, R(1.25, .95), 9, .0105, .0048, R(1.3, .5), R(.4), path => { for (let j = 0; j < (rich ? 7 : 5); j++) { const [q, t] = path[2 + Math.floor(R(7.99))]; stem(q, t.clone().multiplyScalar(.6).addScaledVector(dir(), .9).normalize(), R(.62, .32), 6, .0058, .0030, R(2.2, .9), R(.75, .2), at => { for (let k = 0; k < (rich ? 3 : 2); k++) { const [u, s] = at[1 + Math.floor(R(5.99))]; stem(u, s.clone().multiplyScalar(.5).addScaledVector(dir(), .8).normalize(), R(.32, .14), 4, .0036, .0016, R(3, 1), R(1, .5)); } }); } }); }
  const g = new T.BufferGeometry(); g.setAttribute('aA', new T.BufferAttribute(new Float32Array(A), 4)); g.setAttribute('aT', new T.BufferAttribute(new Float32Array(K), 4)); g.setIndex(new T.BufferAttribute(A.length / 4 > 65535 ? new Uint32Array(I) : new Uint16Array(I), 1)); return g;
}

export class Weeds {
  constructor(stage, sound) {
    this.S = stage; this.sound = sound; this.wait = 5 + Math.random() * 9; const {U} = stage, side = stage.side.out, g = grow(!stage.frugal), thin = this.thin = {value: .001}, none = {value: new T.Matrix4()};
    this.all = Array.from({length: MOST}, () => { const uM = {value: new T.Matrix4()}, uOld = {value: new T.Matrix4()}, make = (fragmentShader, uniforms, o = {}) => { const m = new T.Mesh(g, new T.RawShaderMaterial({glslVersion: T.GLSL3, vertexShader: VERTEX, fragmentShader, side: T.DoubleSide, blending: T.NoBlending, uniforms: {uM, uOld, uThin: thin, uEye: U.uEye, uVP: U.uVP, uWas: U.uWas, uLight: stage.soft.uLight, ...uniforms}, ...o})); m.frustumCulled = false; m.matrixAutoUpdate = false; m.visible = false; return m; };
      const seen = make(FRAGMENT, {...U, ...side, uM, uOld, uSunward: {value: new T.Vector4(0, 0, 0, 0)}, uLight: none}), cast = make(CAST, {uSunward: {value: new T.Vector4(...side.uSun.value.dir, 1)}}, {defines: {CAST: 1}}); cast.behind = true; /* the wind goes through it */ seen.renderOrder = -2; stage.scene.add(seen); stage.casts.out.add(cast); return {seen, cast, uM, uOld, on: false, p: V(), v: V(), w: V(), q: new T.Quaternion(), r: .38, t: 0, heavy: V(), long: V(), lane: 6.5}; });
    this.m = new T.Matrix4(); this.s = V(); this.a = V(); this.b = V(); this.down = V(); this.turn = new T.Quaternion();
  }
  // how far the ground is from its middle, as it lies now
  high(o) { const d = this.down.set(0, -1, 0).applyQuaternion(this.turn.copy(o.q).invert()), l = d.dot(o.long); return o.r * (.93 + .075 * (1.5 * l * l - .5) + .06 * d.dot(o.heavy)); }
  come(o, wide, wind) {
    const way = Math.sign(wind[0]) || 1, D = () => V(Math.random() - .5, Math.random() - .5, Math.random() - .5).normalize(); const r = .30 + .17 * Math.random(); Object.assign(o, {on: true, t: 0, high: undefined, rut: .4 + Math.random(), r, lane: WALL + r + .05 + .50 * Math.random() ** 2, way, light: .40 + .30 * Math.random()}); /* close along the house: further out one would look over it */ o.heavy.copy(D()); o.long.copy(D()); o.q.setFromAxisAngle(D(), Math.random() * 6); o.p.set(-way * (wide(o.lane) + o.r + .25), o.r, o.lane); o.v.set(wind[0] * .5, 0, 0); o.w.set(0, 0, -o.v.x / o.r); this.place(o); o.uOld.value.copy(o.uM.value);
  }
  place(o) { o.uM.value.compose(o.p, o.q, this.s.setScalar(o.r)); }
  // wide: how far to the side one sees, at a depth. body: whoever stands or walks there. Gives back the one that stirs up the most
  step(dt, now, {wide, body, thin, coming, calm, away}) {
    if (away) { for (const o of this.all) if (o.on) o.on = o.seen.visible = o.cast.visible = false; return null; } // from the machine nobody sees the street
    this.thin.value = thin; const wind = now.blow || now.wind, dry = sat(1 - now.ground[0] * 1.6) * sat(1 - now.ground[1] * 2) * (now.fall.rain > .02 || now.fall.snow > .02 ? 0 : 1), mad = !!now.blow && now.fall.dust > .5, often = dry * (mad ? 6 : now.fall.dust > .22 ? 1.5 : 0); let most = null;
    if (coming && often && !calm && (this.wait -= dt * often) < 0) { const o = this.all.find(o => !o.on); if (o && (mad || !this.all.some(o => o.on))) this.come(o, wide, wind); this.wait = 16 + Math.random() * 26; }
    for (const o of this.all) { if (o.seen.visible !== o.on) o.seen.visible = o.cast.visible = o.on; if (!o.on) continue; o.uOld.value.copy(o.uM.value); o.t += dt; const n = Math.max(1, Math.ceil(dt * 120)), h = dt / n;
      for (let i = 0; i < n; i++) { const {p, v, w} = o, gust = .50 + .95 * now.gust + .22 * Math.sin(o.t * 1.7 + o.lane * 9), ux = Math.sign(wind[0]) * Math.min(14, 2.9 + .85 * Math.abs(wind[0])) * gust, uz = wind[1] * .16 * gust, dx = ux - v.x, dy = -v.y, dz = uz - v.z, d = Math.hypot(dx, dy, dz) * o.light;
        v.x += dx * d * h; v.y += (dy * d - 9.81) * h; v.z += (dz * d + (o.lane - p.z) * .5) * h; const was = o.high ?? this.high(o); p.addScaledVector(v, h); const s = w.length(); if (s > 1e-4) o.q.premultiply(this.turn.setFromAxisAngle(this.a.copy(w).divideScalar(s), s * h)); const high = this.high(o); o.high = high;
        if (p.y < high) { const hit = -v.y; p.y = high; if (hit > .55) this.heard(o, hit); v.y = Math.max(hit > .35 ? hit * .46 : 0, Math.min(2.2, (high - was) / h * .55)); const k = 1 - Math.exp(-h * 22), gx = v.z / high, gz = -v.x / high; w.x += (gx - w.x) * k; w.z += (gz - w.z) * k; w.y *= 1 - k * .3; v.x -= Math.sign(v.x) * Math.min(Math.abs(v.x), .38 * h); v.z *= 1 - h * .8;
          if ((o.rut -= Math.abs(v.x) * h) < 0) { o.rut = .5 + 2.2 * Math.random(); const up = Math.min(3.6, Math.abs(v.x) * (.28 + .42 * Math.random())); if (up > .5) { v.y = Math.max(v.y, up); v.x *= .90; this.heard(o, up); } } } // a wheel rut, a stone: off it goes
        if (p.z < WALL + o.r) { p.z = WALL + o.r; v.z = Math.abs(v.z) * .5 + .1; } if (p.z > 7.2) { p.z = 7.2; v.z = -Math.abs(v.z) * .4; }
        const bx = p.x - body.x, bz = p.z - body.z, near = Math.hypot(bx, bz), room = o.r + BODY + .30 * sat(Math.abs(body.vz)); if (near < room) { const nx = bx / (near || 1), nz = bz / (near || 1), into = v.x * nx + (v.z - body.vz) * nz; p.x = body.x + nx * room; p.z = body.z + nz * room; if (into < 0) { v.x -= 1.4 * into * nx; v.z -= 1.4 * into * nz; v.y += .5; } } } // it bumps into one's legs and goes round
      this.place(o); if (o.p.x * o.way > wide(o.p.z) + o.r + .3 || o.t > 40 && !coming) o.on = false; if (o.on && (!most || o.v.x * o.v.x > most.v.x * most.v.x)) most = o; }
    return most;
  }
  heard(o, hit) { const s = this.sound, t = performance.now(); if (!s?.on || t < (this.quiet || 0)) return; this.quiet = t + 70; const v = Math.min(1, hit / 2.5); s.brush?.(v, sat(.5 + o.p.x / 9) * 2 - 1); }
  // behind the loading screen each of them is drawn once, before anybody looks
  meet(on) { for (const [i, o] of this.all.entries()) { if (on) { o.p.set(i - 1, o.r, 6.5); this.place(o); o.uOld.value.copy(o.uM.value); } o.seen.visible = o.cast.visible = on || o.on; } }
}

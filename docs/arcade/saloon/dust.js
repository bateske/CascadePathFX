// Dust on the picture tube. A charged screen draws it out of the air: a film as fine as breath, specks and a few
// hairs in it, more in the corners where no cloth ever gets to, and the arcs of the last time somebody wiped it.
// It is there from the start, a twentieth of the glass, and stays as it is until a hand takes it off.
import * as T from './vendor/three.js';
import {COMMON} from './glsl.js';
import {shader, pass} from './stage.js';
const W = 256, H = 144, TURN = Math.random() * 40;

// red: how much of the glass it covers. green: where it is smeared.
const MOTES = `${COMMON} in vec2 uv; layout(location = 0) out vec4 o; uniform vec2 size; uniform float turn;
float specks(vec2 p, float cell, float share, float big, float s) { // p in millimetres
  vec2 q = p / cell, i = floor(q); float a = 0.; for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 j = i + vec2(x, y); vec2 h = h22(j + s), k = h22(j * 1.7 + s + 40.); if (k.x > share) continue; float r = big * (.22 + .78 * pow(k.y, 6.)), t = 6.283 * fract(k.x * 91.); vec2 d = (q - j - h) * cell; d = mat2(cos(t), sin(t), -sin(t), cos(t)) * d; d.x *= .55 + .45 * h.x; d += .25 * r * (vec2(vnoise(d * 3. / r + j), vnoise(d * 3. / r + j + 9.)) - .5); a = max(a, smoothstep(r, r * .35, length(d)) * (.35 + .65 * fract(k.y * 57.))); } return a; }
float hairs(vec2 p, float cell, float share, float s) {
  vec2 q = p / cell, i = floor(q); float a = 0.; for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 j = i + vec2(x, y), h = h22(j + s), k = h22(j * 1.3 + s + 70.); if (k.x > share) continue; float t = 6.283 * fract(k.x * 77.), l = 1.2 + 6.5 * k.y * k.y, c = (h.x - .5) * 1.7 / l; vec2 d = (q - j - h) * cell; d = mat2(cos(t), sin(t), -sin(t), cos(t)) * d; d.y -= c * d.x * d.x + .22 * sin(d.x * 1.9 + h.y * 9.); a = max(a, smoothstep(.17, .05, abs(d.y) / (1. + abs(2. * c * d.x))) * smoothstep(l, l * .7, abs(d.x)) * (.35 + .45 * h.y)); } return a; }
void main() {
  vec2 p = uv * size, c = uv * 2. - 1.; float cloud = fbm(uv * vec2(5., 3.) + turn) * .7 + fbm(uv * vec2(17., 10.) + turn) * .5, corner = pow(length(pow(abs(c), vec2(5.))), 1.) * .9, low = smoothstep(.10, .0, uv.y) * .5;
  // the last cloth went over it in arcs, from an elbow somewhere below
  vec2 e = p - vec2(size.x * .38, -size.y * 1.1); float R = length(e), arc = vnoise(vec2(R * .16, turn)) * .6 + vnoise(vec2(R * .9, 5.)) * .4, went = smoothstep(.10, .45, fbm(vec2(R * .012, atan(e.x, e.y) * 1.6) + turn)) * (1. - .8 * corner);
  float film_ = (.30 + .9 * cloud) * (1. + 2.2 * corner + 1.4 * low) * mix(1., .40 + .85 * arc, went), grain = .55 + .9 * vnoise(p * 7.) * vnoise(p * 3.1 + 7.);
  float s = max(max(specks(p, 5.5, .30, .30, 3. + turn), specks(p, 2.1, .34, .20, 11. + turn)), specks(p, .95, .42, .13, 23. + turn) * .8); s *= .45 + .8 * cloud + 1.2 * corner; float h = hairs(p, 34., .30, 5. + turn);
  o = vec4(sat(film_ * grain * .056 + s * .62 + h * .55), sat(went * .5 * arc + .25 * smoothstep(.62, .8, fbm(uv * vec2(9., 6.) + 3. + turn))), 0., 1.);
}`;
export const SOURCES = [MOTES];

export class Dust {
  constructor(stage) {
    const R = stage.renderer, s = stage.book.screen, w = stage.frugal?.motes || (stage.tier > 2 ? 2048 : 1024), M = new T.WebGLRenderTarget(w, w * 9 / 16, {type: T.UnsignedByteType, format: T.RGFormat, minFilter: T.LinearMipmapLinearFilter, magFilter: T.LinearFilter, generateMipmaps: true, depthBuffer: false});
    this.film = M; pass(R, shader(MOTES, {size: {value: new T.Vector2(s.a * 2000, s.b * 2000)}, turn: {value: TURN}}), M); R.setRenderTarget(null); stage.screenU.uMotes.value = M.texture;
    this.a = new Float32Array(W * H).fill(1); this.bytes = new Uint8Array(W * H); this.at = null; this.tex = new T.DataTexture(this.bytes, W, H, T.RedFormat, T.UnsignedByteType); this.tex.minFilter = this.tex.magFilter = T.LinearFilter; stage.screenU.uDust.value = this.tex; this.send();
  }
  get left() { let s = 0; for (const v of this.a) s += v; return s / this.a.length; } // 1: as it was found
  send() { const {a, bytes} = this; for (let i = 0; i < a.length; i++) bytes[i] = Math.min(255, a[i] * 127.5 + Math.random()); this.tex.needsUpdate = true; }
  // u to the right, v up, both 0 to 1 across the glass; returns how much came off
  wipe(u, v, fresh) {
    const x = u * W, y = v * H, p = fresh || !this.at ? {x, y} : this.at, dx = x - p.x, dy = y - p.y, l = Math.hypot(dx, dy); this.at = {x, y}; const nx = l > .3 ? dx / l : this.dir?.[0] ?? 1, ny = l > .3 ? dy / l : this.dir?.[1] ?? 0; this.dir = [nx, ny]; const R = 15, {a} = this; let off = 0;
    for (let j = Math.max(0, Math.floor(Math.min(y, p.y) - R - 5)); j < Math.min(H, Math.max(y, p.y) + R + 5); j++) for (let i = Math.max(0, Math.floor(Math.min(x, p.x) - R - 5)); i < Math.min(W, Math.max(x, p.x) + R + 5); i++) {
      const t = l ? Math.max(0, Math.min(1, ((i - p.x) * dx + (j - p.y) * dy) / (l * l))) : 0, ex = i - p.x - dx * t, ey = j - p.y - dy * t, d = Math.hypot(ex, ey); if (d > R + 5) continue; const k = j * W + i, side = -ex * ny + ey * nx, streak = .84 + .16 * Math.sin(side * 1.55) * Math.sin(side * .37 + 1);
      if (d < R) { const take = a[k] * streak * Math.min(1, (R - d) / 5) * .82; a[k] -= take; off += take * .05; } else a[k] = Math.min(1.9, a[k] * (1 + .10 * (1 - (d - R) / 5))); // some of it only moves aside
    }
    this.send(); return off;
  }
}

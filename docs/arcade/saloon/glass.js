// Rain on a window. The water is a flat fluid of many hundred parcels that pull together when
// near and push apart when too near. A bead is held by the glass until it has drunk enough others;
// then it runs, feeding on what it meets and leaving little ones behind. All panes show the same
// water, each from another place along it.
import * as T from './vendor/three.js';
import {COMMON} from './glsl.js';
import {shader, pass, target} from './stage.js';

export const PANE = [1.30, .83]; // metres of glass that are simulated
const H = .0135, NX = Math.floor(PANE[0] / H), NY = Math.ceil(PANE[1] / H), W = NX, TALL = PANE[1] / H; // the reach of one parcel is the unit
const SPLAT_V = `precision highp float; in vec3 position; in vec4 iP; uniform vec2 uSize; out vec2 at; flat out vec2 kind; void main() { at = position.xy; kind = iP.zw; vec2 p = iP.xy + position.xy * vec2(1., 1. + .35 * iP.w) * 1.18 * iP.z; gl_Position = vec4(p / uSize * 2. - 1., 0., 1.); }`;
const SPLAT = `precision highp float; in vec2 at; flat in vec2 kind; layout(location = 0) out vec4 o; void main() { float r = 1. - dot(at, at); if (r <= 0.) discard; o = vec4(r * r * kind.x, r * r * kind.y, 0., 1.); }`;
const TRAIL = `${COMMON} in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D t, was; uniform vec2 px; uniform float fade; void main() { float a = textureLod(was, uv, 0.).r, b = textureLod(was, uv + vec2(px.x, 0), 0.).r, c = textureLod(was, uv - vec2(px.x, 0), 0.).r; vec2 s = textureLod(t, uv, 0.).rg; o = vec4(max((a * .96 + (b + c) * .02) * fade, smoothstep(.25, .6, s.r) * smoothstep(.05, .5, s.g))); }`;
const SHAPE = `${COMMON} in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D t, was; uniform vec2 px; float h(vec2 a) { float f = textureLod(t, uv + a * px, 0.).r; return sqrt(max(f - .30, 0.) + .0004); } void main() { float f = textureLod(t, uv, 0.).r; vec2 g = vec2(h(vec2(1, 0)) - h(vec2(-1, 0)), h(vec2(0, 1)) - h(vec2(0, -1))) * 3.1; o = vec4(g / max(1., length(g)), smoothstep(.29, .38, f), textureLod(was, uv, 0.).r); }`;
const noise = (x, y) => { const s = Math.sin(x * 12.9898 + y * 78.233) * 43758.5453; return s - Math.floor(s); };

export const SOURCES = [TRAIL, SHAPE, [SPLAT_V, SPLAT]];

export class Water {
  // edge: how wide the picture of it is. Slopes are always taken over the same distance, so less of it is softer and not flatter
  constructor(renderer, most = 760, edge = 1024) {
    this.R = renderer; this.most = most; this.n = 0; const f = () => new Float32Array(most); Object.assign(this, {x: f(), y: f(), px: f(), py: f(), vx: f(), vy: f(), size: f(), pin: f(), mass: new Int32Array(most), root: new Int32Array(most), next: new Int32Array(most), count: new Int32Array(most), low: f()});
    this.head = new Int32Array(NX * NY); this.wet = new Float32Array(NX * NY); this.debt = 0; this.pairs = new Int32Array(most * 12); this.near = new Float32Array(most * 6);
    const tw = edge, th = edge * .625, quad = new T.PlaneGeometry(2, 2), g = this.g = new T.InstancedBufferGeometry(); g.index = quad.index; g.setAttribute('position', quad.attributes.position); this.data = new Float32Array(most * 2 * 4); this.at = new T.InstancedBufferAttribute(this.data, 4); this.at.setUsage(T.DynamicDrawUsage); g.setAttribute('iP', this.at); g.instanceCount = 0;
    this.scene = new T.Scene(); this.eye = new T.Camera(); const m = new T.Mesh(g, new T.RawShaderMaterial({glslVersion: T.GLSL3, vertexShader: SPLAT_V, fragmentShader: SPLAT, uniforms: {uSize: {value: new T.Vector2(W, TALL)}}, depthTest: false, depthWrite: false, transparent: true, blending: T.CustomBlending, blendSrc: T.OneFactor, blendDst: T.OneFactor})); m.frustumCulled = false; this.scene.add(m);
    const o = {wrapS: T.RepeatWrapping}, lean = edge < 1024, one = lean ? {...o, format: T.RedFormat} : o; this.field = target(tw, th, lean ? {...o, format: T.RGFormat} : o); this.trail = [target(tw / 2, th / 2, one), target(tw / 2, th / 2, one)]; this.shape = target(tw, th, {wrapS: T.RepeatWrapping, minFilter: T.LinearMipmapLinearFilter, generateMipmaps: true}); this.out = {value: this.shape.texture};
    this.mt = shader(TRAIL, {t: {value: this.field.texture}, was: {value: null}, px: {value: new T.Vector2(2 / 1024, 2 / 640)}, fade: {value: 1}}); this.ms = shader(SHAPE, {t: {value: this.field.texture}, was: {value: null}, px: {value: new T.Vector2(1 / 1024, 1 / 640)}});
    for (const t of [this.field, ...this.trail, this.shape]) { renderer.setRenderTarget(t); renderer.setClearColor(0, 0); renderer.clear(); }
  }
  add(x, y, s) { if (this.n >= this.most) return; const i = this.n++; this.x[i] = this.px[i] = (x + W) % W; this.y[i] = this.py[i] = y; this.vx[i] = this.vy[i] = 0; this.size[i] = s; this.pin[i] = 0; }
  drop(i) { const l = --this.n; for (const k of ['x', 'y', 'px', 'py', 'vx', 'vy', 'size', 'pin']) this[k][i] = this[k][l]; }
  // somebody taps on the glass: some of what clung to it lets go
  jolt() { for (let i = 0; i < this.n; i++) if (Math.random() < .22) { this.pin[i] = 0; this.vy[i] -= 2 + Math.random() * 5; } }
  find(i) { const r = this.root; while (r[i] !== i) { r[i] = r[r[i]]; i = r[i]; } return i; }
  // one sixtieth of a second. rain: 0 none, 1 plenty
  once(dt, rain) {
    const {x, y, px, py, vx, vy, size, pin, head, next, root, mass, low, wet} = this; this.debt += dt * rain * 21; while (this.debt > 1) { this.debt--; const X = Math.random() * W, Y = 1 + Math.random() * (TALL - 1), big = Math.random() < .16 ? 2 + Math.floor(Math.random() * 3) : 1; for (let k = 0; k < big; k++) this.add(X + (Math.random() - .5) * .7 * (big - 1), Y + (Math.random() - .5) * .7 * (big - 1), .42 + .62 * Math.random() ** 1.6); }
    for (let i = 0; i < wet.length; i++) wet[i] *= .9975;
    let n = this.n; for (let i = 0; i < n; i++) { // the heavy ones fall, the light ones are held
      const m = mass[i] || 1, cx = Math.floor(x[i]), cy = Math.min(NY - 1, Math.max(0, Math.floor(y[i]))), c = cy * NX + cx, dirt = noise(cx >> 2, cy >> 2), hold = (4.5 + 5.5 * dirt) * (1 - .45 * Math.min(1, wet[c])), over = pin[i] > 0 && m < 12 ? 0 : Math.max(0, m - hold) / hold;
      pin[i] -= dt; if (over > 0) { vy[i] -= dt * 190 * Math.min(1.6, over); vx[i] += dt * 60 * (noise(cx >> 1, cy >> 3) - .5) * Math.min(1, over); wet[c] = 1; }
      const k = Math.exp(-dt * 7.5); vx[i] *= k; vy[i] *= k; px[i] = x[i]; py[i] = y[i]; x[i] += vx[i] * dt; y[i] += vy[i] * dt; if (x[i] < 0) { x[i] += W; px[i] += W; } else if (x[i] >= W) { x[i] -= W; px[i] -= W; }
    }
    // who is near whom
    head.fill(-1); for (let i = 0; i < n; i++) { const c = Math.min(NY - 1, Math.max(0, Math.floor(y[i]))) * NX + Math.min(NX - 1, Math.floor(x[i])); next[i] = head[c]; head[c] = i; root[i] = i; }
    const P = this.pairs, D = this.near; for (let i = 0; i < n; i++) {
      const cx = Math.min(NX - 1, Math.floor(x[i])), cy = Math.min(NY - 1, Math.max(0, Math.floor(y[i]))); let q = 0, rho = 0, rhoN = 0;
      for (let b = -1; b <= 1; b++) { const yy = cy + b; if (yy < 0 || yy >= NY) continue; for (let a = -1; a <= 1; a++) for (let j = head[yy * NX + (cx + a + NX) % NX]; j >= 0; j = next[j]) { if (j === i || q > 22) continue; let dx = x[j] - x[i]; if (dx > W / 2) dx -= W; else if (dx < -W / 2) dx += W; const dy = y[j] - y[i], d2 = dx * dx + dy * dy; if (d2 >= 1) continue; const d = Math.sqrt(d2) + 1e-5, w = 1 - d; rho += w * w; rhoN += w * w * w; P[q] = j; D[q * 3] = dx / d; D[q * 3 + 1] = dy / d; D[q * 3 + 2] = w; q++; if (d < .92 && j > i) { const A = this.find(i), B = this.find(j); if (A !== B) root[B] = A; } } }
      const p = 26 * (rho - 1.5), pn = 64 * rhoN; let sx = 0, sy = 0; for (let k = 0; k < q; k++) { const w = D[k * 3 + 2], f = Math.max(-.05, Math.min(.12, dt * dt * (p * w + pn * w * w) * 3)), j = P[k], fx = D[k * 3] * f * .5, fy = D[k * 3 + 1] * f * .5; x[j] += fx; y[j] += fy; sx -= fx; sy -= fy; } x[i] += sx; y[i] += sy;
    }
    // how much water hangs together, and where its foot is
    const count = this.count; for (let i = 0; i < n; i++) { count[i] = 0; low[i] = 1e9; } for (let i = 0; i < n; i++) { const r = this.find(i); count[r]++; if (y[i] < low[r]) low[r] = y[i]; }
    for (let i = n - 1; i >= 0; i--) {
      const r = root[i] < n ? this.find(i) : i, m = count[r] || 1; mass[i] = m; let dx = x[i] - px[i], dy = y[i] - py[i]; const l = Math.hypot(dx, dy), grip = (m < 6 || pin[i] > 0 ? .030 : .006) , k = l > grip ? (l - grip) / l : 0; dx *= k; dy *= k; const cap = .8; if (l > cap) { dx *= cap / l; dy *= cap / l; } x[i] = px[i] + dx; y[i] = py[i] + dy; vx[i] = dx / dt; vy[i] = dy / dt; if (x[i] < 0) x[i] += W; else if (x[i] >= W) x[i] -= W;
      if (m > 6 && vy[i] < -4 && pin[i] <= 0 && y[i] - low[r] > 1.6 && Math.random() < dt * 5.5) pin[i] = 3 + Math.random() * 14; // left behind
    }
    // it leaves over the sill, and dries when the rain has gone
    for (let i = this.n - 1; i >= 0; i--) if (y[i] < .25 && Math.random() < dt * 5 || y[i] < -.6 || Math.random() < dt * (rain > .03 ? .004 : .016) || this.n > this.most - 60 && mass[i] < 3 && Math.random() < dt * .4) { this.drop(i); mass[i] = mass[this.n]; }
  }
  step(dt, rain) {
    if (rain < .01 && !this.n) { if (!this.dry) { this.dry = true; this.draw(1); } return; } this.dry = false; this.once(Math.min(dt, 1 / 50), rain); this.draw(dt);
  }
  draw(dt) {
    const {R, data} = this; let k = 0; const put = (X, Y, s, f) => { data[k++] = X; data[k++] = Y; data[k++] = s; data[k++] = f; }; for (let i = 0; i < this.n; i++) { const f = Math.min(1, Math.max(0, -this.vy[i] / 14)), s = this.size[i]; put(this.x[i], this.y[i], s, f); if (this.x[i] < 2) put(this.x[i] + W, this.y[i], s, f); else if (this.x[i] > W - 2) put(this.x[i] - W, this.y[i], s, f); if (k >= data.length - 8) break; }
    this.g.instanceCount = k >> 2; this.at.clearUpdateRanges(); this.at.addUpdateRange(0, k); this.at.needsUpdate = true; R.setRenderTarget(this.field); R.setClearColor(0, 0); R.clear(); if (k) R.render(this.scene, this.eye);
    const t = this.trail; this.mt.uniforms.was.value = t[0].texture; this.mt.uniforms.fade.value = Math.exp(-dt / 5); pass(R, this.mt, t[1]); t.reverse(); this.ms.uniforms.was.value = t[0].texture; pass(R, this.ms, this.shape);
  }
}

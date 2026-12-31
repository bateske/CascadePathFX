// The pointer is an old leather glove. It points; over what can be pressed the finger lifts, and comes down
// to press it. It opens before the screen, lies flat to wipe it, taps on window panes and pushes doors. The finger's tip is the true place of the mouse:
// only the wrist lags behind. It has a small canvas of its own above everything, the menus too.
// After the glove of ArduChef; modelled by tools/saloon/glove.mjs.
import {MeshoptDecoder} from './vendor/meshopt.js';
import {get as fetched} from './larder.js';

const {sin, cos, exp, max, min, abs, PI} = Math, mix = (a, b, k) => a + (b - a) * k, clamp = (x, a, b) => max(a, min(b, x)), toward = (dt, s) => 1 - exp(-dt * s);
// where a digit starts, how it leans, its three lengths: the same as in the modelling tool
const DIGITS = [[-.198, .395, 0, .13, .190, .125, .085], [-.052, .425, .008, .03, .205, .138, .088], [.096, .405, .004, -.08, .188, .125, .084], [.226, .345, -.006, -.22, .150, .096, .072], [-.165, .105, -.030, .82, .170, .130, .098]];
// A posture: four fingers as [aside, and how far each joint is bent], the thumb as [towards the palm,
// turned, aside, and its two joints], the wrist as three turns, and what lies on the mouse.
const POSE = {
  point: {f: [[.02, .04, .10, .12], [.03, 1.02, 1.42, .85], [.05, 1.10, 1.46, .85], [.10, 1.16, 1.40, .80]], t: [.52, -.55, -.42, -.62, -.62], w: [-.34, .16, .40], on: 'tip'},
  press: {f: [[.02, .22, .16, .20], [.03, 1.10, 1.46, .88], [.05, 1.18, 1.50, .88], [.10, 1.24, 1.44, .84]], t: [.58, -.55, -.46, -.68, -.66], w: [-.56, .14, .38], on: 'tip'},
  raised: {f: [[.02, -.17, .05, .07], [.03, .98, 1.40, .84], [.05, 1.06, 1.44, .84], [.10, 1.12, 1.38, .80]], t: [.48, -.52, -.38, -.56, -.56], w: [-.18, .17, .40], on: 'tip'},
  offer: {f: [[.06, .04, .13, .12], [.02, .36, .58, .38], [-.01, .44, .64, .42], [-.05, .54, .66, .42]], t: [.27, -.31, -.16, -.25, -.28], w: [-.24, .09, .35], on: 'tip'},
  grip: {f: [[.03, .52, .74, .46], [.01, .66, .86, .52], [-.01, .76, .92, .56], [-.04, .86, .94, .58]], t: [.47, -.50, -.34, -.52, -.50], w: [-.30, .22, .36], on: 'tip'},
  // over the joystick the hand only opens, and closes a little when it takes hold: the finger stays where the mouse is, as everywhere else
  open: {f: [[.10, .02, .16, .14], [.04, .10, .24, .20], [-.06, .14, .28, .22], [-.16, .18, .30, .22]], t: [.18, -.22, .10, -.10, -.16], w: [-.24, .06, .32], on: 'tip'},
  cup: {f: [[.10, .16, .36, .30], [.04, .24, .46, .36], [-.05, .30, .50, .38], [-.14, .36, .50, .36]], t: [.30, -.34, .02, -.20, -.28], w: [-.30, .06, .32], on: 'tip'},
  flat: {f: [[.05, .03, .06, .05], [.02, .01, .05, .05], [-.02, .03, .06, .05], [-.06, .06, .08, .06]], t: [.12, -.15, -.12, -.08, -.10], w: [-.10, .04, .34], on: 'pads'},
  shove: {f: [[.12, -.04, .06, .06], [.03, -.06, .06, .05], [-.07, -.04, .07, .05], [-.18, .00, .09, .06]], t: [.08, -.10, .30, -.04, -.06], w: [.10, -.04, .10], on: 'palm'},
};
// what the hand does over a thing, and what it does to it; anything else is pointed at and pressed
const KIND = {screen: 'offer', door: 'offer', fall: 'offer', leaf: 'point', stick: 'open', rag: 'offer'}, HELD = {stick: 'cup', screen: 'flat', door: 'shove', fall: 'flat', candle: 'grip', rag: 'grip'};
const VERT = `#version 300 es
precision highp float; layout(location = 0) in vec3 p; layout(location = 1) in vec2 n; layout(location = 2) in vec4 c; layout(location = 3) in vec4 s; uniform mat4 B[16]; uniform mat4 M; uniform vec4 F; uniform vec3 D; out vec3 vN, vP; out vec4 vC; out float vA;
void main() { vec3 N = vec3(n, 1. - abs(n.x) - abs(n.y)); if (N.z < 0.) N.xy = (1. - abs(N.yx)) * vec2(N.x < 0. ? -1. : 1., N.y < 0. ? -1. : 1.); mat4 A = B[int(s.x * 255. + .5)] * (1. - s.z) + B[int(s.y * 255. + .5)] * s.z; A = M * A; vec4 w = A * vec4(p, 1.); vN = mat3(A) * N; vP = p; vC = c; vA = s.w; gl_Position = vec4(w.xy * F.xy + F.zw + D.xy, D.z > 0. ? D.z : -w.z * .3, 1.); }`;
const FRAG = `#version 300 es
precision highp float; in vec3 vN, vP; in vec4 vC; in float vA; uniform vec4 uMode; uniform vec3 uKey, uFill, uRim; out vec4 o;
float h(vec3 p) { p = fract(p * vec3(.1031, .1030, .0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float vn(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
float grain(vec3 p) { return vn(p * 95.) * .5 + abs(vn(p * 46. + 7.) - .5) * .9; }
void main() {
  if (uMode.x > .5) { o = vec4(0, 0, 0, uMode.y); return; }
  vec3 N = normalize(vN); if (!gl_FrontFacing) N = -N; float metal = step(.95, vC.a); vec3 e = vec3(.006, 0, 0), g = vec3(grain(vP + e.xyy) - grain(vP - e.xyy), grain(vP + e.yxy) - grain(vP - e.yxy), grain(vP + e.yyx) - grain(vP - e.yyx)); N = normalize(N - (g - N * dot(g, N)) * mix(.30, .05, metal));
  vec3 base = vC.rgb * vC.rgb;
  if (vP.z > .055 && vP.y > .115 && vP.y < .35 && metal < .5) for (int i = 0; i < 3; i++) { vec2 q = i == 0 ? vec2(-.115, -.004) : i == 1 ? vec2(.012, .0) : vec2(.138, .0036); float k = clamp((vP.y - .13) / .20, 0., 1.), t = abs(abs(vP.x - mix(q.x * .72, q.x, k) - q.y) - .0175), y = fract(vP.y * 34.), on = smoothstep(.10, .20, y) * (1. - smoothstep(.72, .82, y)); base = mix(base, vec3(.62, .50, .31) * (.7 + .5 * grain(vP * .6)), (1. - smoothstep(.0028, .0052, t)) * on); base *= 1. - .35 * (1. - smoothstep(.0, .006, abs(t - .0055))) * on; }
  if (vP.y < -.10 && vP.y > -.31 && vP.z > .02 && dot(vN, vec3(0, 0, 1)) > -.2) { // a star and a ring, tooled into the cuff
    vec2 q = vP.xy - vec2(.012, -.205); float rr = length(q), k = abs(fract(atan(q.x, q.y) / 6.28318 * 5.) - .5) * 2., e = rr - .078 / (1. + (1. - k) * 1.35), ring = abs(rr - .094); base *= 1. - .62 * (1. - smoothstep(.0025, .006, abs(e))) - .24 * (1. - smoothstep(-.004, .002, e)); base *= 1. - .5 * (1. - smoothstep(.002, .0045, ring)); }
  { float worn = vn(vP * 9. + 3.), scuff = smoothstep(.62, .80, vn(vP * vec3(26., 11., 26.))) * smoothstep(.45, .7, worn); base *= mix(vec3(1), mix(vec3(.62, .56, .50), vec3(1.10, 1.06, 1.0), smoothstep(.25, .75, worn)), 1. - metal); base = mix(base, base * 1.5 + .012, scuff * .55 * (1. - metal)); base *= 1. - .30 * smoothstep(.55, .85, grain(vP * .5 + 4.)) * (1. - metal); }
  vec3 L = normalize(vec3(-.42, .74, .56)), V = vec3(0, 0, 1), H = normalize(L + V); float nl = dot(N, L), wrap = max(0., (nl + .22) / 1.22), nv = max(N.z, .02), ao = vA * vA, rough = mix(.62 - .28 * vC.a, .20, metal), a = rough * rough, d = max(dot(N, H), 0.), D = a * a / (3.1416 * pow(d * d * (a * a - 1.) + 1., 2.)), fr = pow(1. - nv, 5.);
  vec3 f0 = mix(vec3(.045), base, metal), R = reflect(-V, N), sky = mix(uFill * .35, uFill * 1.5 + uKey * .10, smoothstep(-.5, .9, N.y * .75 + N.z * .4)), env = mix(uFill * .22, uKey * .42 + uFill, smoothstep(-.15, .75, R.y)) + uKey * 1.4 * smoothstep(.82, .97, dot(R, normalize(vec3(-.55, .62, .55))));
  vec3 c = base * (1. - metal) * (uKey * wrap * mix(.55, 1., vA) + sky * ao) + uKey * f0 * D * max(nl, 0.) * mix(.55, 1.4, metal) * vA + env * mix(f0 + fr * .10, f0, metal) * ao * mix(.5, 1.25, metal);
  c += uRim * base * pow(1. - nv, 2.4) * smoothstep(-.1, .8, N.x) * ao * 2.2; c = c * (1. + c * .22) / (1. + c * .58); c = mix(vec3(dot(c, vec3(.3, .5, .2))), c, 1.04); o = vec4(pow(max(c, 0.), vec3(1. / 2.2)), 1);
}`;

export class Glove {
  constructor({calm = false} = {}) {
    this.fine = matchMedia('(any-hover: hover) and (any-pointer: fine)'); this.contrast = matchMedia('(forced-colors: active)'); this.reduced = matchMedia('(prefers-reduced-motion: reduce)'); this.x = this.y = -999; this.show = false; this.down = false; this.kind = null; this.angle = this.omega = this.lean = this.vy = 0; this.k = 90; this.push = 0; this.idle = 0; this.alpha = 0; this.w = Object.fromEntries(Object.keys(POSE).map(n => [n, n === 'point' ? 1 : 0])); this.bones = new Float32Array(16 * 16); this.tick = 0;
    const layer = this.layer = document.createElement('div'); layer.id = 'glove'; layer.setAttribute('aria-hidden', 'true'); this.canvas = layer.appendChild(document.createElement('canvas')); document.body.append(layer); this.canvas.addEventListener('webglcontextlost', () => { this.dead = true; this.off(); });
    this.ready = this.load().catch(e => { console.info('No glove:', e.message); this.dead = true; });
    const track = e => { if (e.pointerType === 'touch' || !this.can) return this.off(); const dx = e.clientX - this.x, dy = e.clientY - this.y; if (this.show && abs(dx) < 400) { this.omega = clamp(this.omega - dx * .030 + dy * .010, -6, 6); this.lean = clamp(this.lean - dx * .010, -1, 1); this.vy = clamp(this.vy + dy * .010, -1, 1); } this.x = e.clientX; this.y = e.clientY; this.target = e.target.closest?.('button, a[href], summary, [role="button"], #stick') || null; if (!this.show) { this.show = true; this.front(); } if (dx || dy) this.idle = 0; this.put(); };
    document.addEventListener('pointermove', track, {capture: true, passive: true}); document.addEventListener('pointerdown', e => { track(e); if (e.pointerType !== 'touch' && e.button === 0) { this.down = true; this.on = this.target ? this.target.id === 'stick' ? 'stick' : this.target.id === 'start' ? 'door' : 'button' : this.kind; this.tap = .13; if (this.on === 'pane') this.rap = 0; } }, true);
    for (const t of ['pointerup', 'pointercancel']) window.addEventListener(t, () => { this.down = false; }, true); document.documentElement.addEventListener('pointerleave', () => this.off()); window.addEventListener('blur', () => this.off()); window.addEventListener('keydown', () => { this.typing = true; }, true);
    new MutationObserver(() => this.front()).observe(document.getElementById('guide'), {attributes: true, attributeFilter: ['open']}); document.addEventListener('fullscreenchange', () => this.front());
  }
  get can() { return this.gl && !this.dead && this.fine.matches && !this.contrast.matches && !this.reduced.matches; }
  // above the sheet with the rules, too
  front() { const l = this.layer; if (!l.showPopover || !this.can) return; try { if (l.matches(':popover-open')) l.hidePopover(); l.popover = 'manual'; l.showPopover(); } catch {} }
  off() { this.show = this.down = false; this.canvas.style.visibility = 'hidden'; document.body.classList.remove('gloved'); }
  async load() {
    const [raw] = await Promise.all([fetched('glove.bin', 'arrayBuffer'), MeshoptDecoder.ready]), [n, m, a, b] = new Uint32Array(raw, 0, 4), V = new Uint8Array(n * 16), I = new Uint8Array(m * 2), at = 16 + a + (4 - a % 4) % 4; MeshoptDecoder.decodeVertexBuffer(V, n, 16, new Uint8Array(raw, 16, a)); MeshoptDecoder.decodeIndexBuffer(I, m, 2, new Uint8Array(raw, at, b));
    const gl = this.canvas.getContext('webgl2', {alpha: true, antialias: true, premultipliedAlpha: true, powerPreference: 'high-performance'}); if (!gl) throw new Error('no second canvas'); const P = gl.createProgram(); for (const [t, s] of [[gl.VERTEX_SHADER, VERT], [gl.FRAGMENT_SHADER, FRAG]]) { const q = gl.createShader(t); gl.shaderSource(q, s); gl.compileShader(q); gl.attachShader(P, q); } gl.linkProgram(P); const beside = gl.getExtension('KHR_parallel_shader_compile'); while (beside && !gl.isContextLost() && !gl.getProgramParameter(P, beside.COMPLETION_STATUS_KHR)) await new Promise(r => setTimeout(r, 30)); // asking for more than that would hold up the page
    if (!gl.getProgramParameter(P, gl.LINK_STATUS)) throw new Error(gl.getProgramInfoLog(P) || gl.getShaderInfoLog(gl.getAttachedShaders(P)[1])); gl.useProgram(P);
    gl.bindVertexArray(gl.createVertexArray()); gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ARRAY_BUFFER, V, gl.STATIC_DRAW); gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ELEMENT_ARRAY_BUFFER, I, gl.STATIC_DRAW); for (const [i, k, t, o] of [[0, 3, gl.SHORT, 0], [1, 2, gl.BYTE, 6], [2, 4, gl.UNSIGNED_BYTE, 8], [3, 4, gl.UNSIGNED_BYTE, 12]]) { gl.enableVertexAttribArray(i); gl.vertexAttribPointer(i, k, t, true, 16, o); }
    this.u = Object.fromEntries(['B', 'M', 'F', 'D', 'uMode', 'uKey', 'uFill', 'uRim'].map(q => [q, gl.getUniformLocation(P, q)])); this.count = m; gl.enable(gl.DEPTH_TEST); this.gl = gl;
  }
  // ---- small matrices, column by column
  mul(a, b) { const o = new Float32Array(16); for (let i = 0; i < 4; i++) for (let j = 0; j < 4; j++) o[i * 4 + j] = a[j] * b[i * 4] + a[4 + j] * b[i * 4 + 1] + a[8 + j] * b[i * 4 + 2] + a[12 + j] * b[i * 4 + 3]; return o; }
  move(x, y, z) { return new Float32Array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, x, y, z, 1]); }
  turn(axis, a) { const c = cos(a), s = sin(a); return new Float32Array(axis === 0 ? [1, 0, 0, 0, 0, c, s, 0, 0, -s, c, 0, 0, 0, 0, 1] : axis === 1 ? [c, 0, -s, 0, 0, 1, 0, 0, s, 0, c, 0, 0, 0, 0, 1] : [c, s, 0, 0, -s, c, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1]); }
  pose(time) {
    const all = Object.entries(this.w), sum = all.reduce((s, [, w]) => s + w, 0), get = f => all.reduce((s, [n, w]) => s + f(POSE[n]) * w, 0) / sum, B = this.bones, {mul, move, turn} = this; B.set(move(0, 0, 0), 0); let tip = [0, 0, 0], pads = [0, 0, 0];
    DIGITS.forEach(([x, y, z, lean, l0, l1, l2], j) => {
      const breath = .018 * sin(time * 1.3 + j * .8), base = mul(move(x, y, z), turn(2, lean)); let m = base, rest = base;
      const q = j < 4 ? [mul(turn(2, get(p => p.f[j][0])), turn(0, -get(p => p.f[j][1]) - breath)), turn(0, -get(p => p.f[j][2]) - breath), turn(0, -get(p => p.f[j][3]))] : [mul(turn(0, -get(p => p.t[0])), mul(turn(1, get(p => p.t[1])), turn(2, get(p => p.t[2])))), turn(2, get(p => p.t[3]) + breath), turn(2, get(p => p.t[4]))];
      [l0, l1, l2].forEach((l, i) => { m = mul(m, q[i]); const r = rest, inv = mul(turn(2, -lean), move(-r[12], -r[13], -r[14])); B.set(mul(m, inv), (1 + j * 3 + i) * 16); if (i === 2) { const e = mul(m, move(0, l * .82, -.035)); if (j === 0) tip = [e[12], e[13], e[14]]; if (j < 3) pads = pads.map((v, k) => v + e[12 + k] / 3); } m = mul(m, move(0, l, 0)); rest = mul(rest, move(0, l, 0)); });
    });
    const on = {tip, palm: [.015, .36, -.20], pads}, a = [0, 1, 2].map(k => get(p => on[p.on][k])), w = [0, 1, 2].map(k => get(p => p.w[k])); return {a, w};
  }
  put() { if (!this.can || !this.size) return; const px = this.px ?? this.x, py = this.py ?? this.y; this.canvas.style.transform = `translate3d(${(px - this.size * .36).toFixed(2)}px,${(py - this.size * .32).toFixed(2)}px,0)`; }

  // over: what of the room lies under the pointer
  // shove: how far a door has been pushed, 0 to 1, while that lasts
  step(dt, time, {over = null, near = 1, soft = 18, shove = null, veil = false, key, fill, rim}) {
    if (!this.show || !this.can) { if (this.show) this.off(); return; } if (!this.target) this.kind = over; else this.kind = this.target.id === 'stick' ? 'stick' : this.target.id === 'start' ? 'door' : 'button'; if (!this.down && this.on) this.on = null;
    this.idle += dt; const away = veil || this.typing && this.idle > 1.6 && !this.down; if (this.idle < .1) this.typing = false; this.alpha += ((away ? 0 : 1) - this.alpha) * toward(dt, veil ? 40 : away ? 5 : 16); this.tap = max(0, (this.tap || 0) - dt);
    let held = this.down || this.tap > 0; if (this.rap !== undefined) { this.rap += dt; held = this.rap < .085; if (this.rap > .16 && !this.down) this.rap = undefined; } // one tap on the glass, however long the button is held
    const what = this.on || this.kind, name = shove ? 'shove' : held ? HELD[what] || 'press' : KIND[what] || (what ? 'raised' : 'point'), quick = this.rap !== undefined ? 42 : held ? 26 : name === 'offer' ? 5 : 11; for (const n in this.w) this.w[n] += ((n === name ? 1 : 0) - this.w[n]) * toward(dt, quick); // it opens gently
    this.up = (this.up || 0) + ((name === 'raised' ? 1 : 0) - (this.up || 0)) * toward(dt, 14); this.away = (this.away || 0) + ((shove ?? 0) - (this.away || 0)) * toward(dt, shove ? 40 : 7); this.push += ((held && name === 'press' ? 1 : 0) - this.push) * toward(dt, 34);
    this.px = this.x; this.py = this.y + this.push * 5 - this.up * 5 - this.away * this.k * .16 + (1 - this.alpha) * 60;
    const grown = clamp(innerHeight * .150, 92, 215) * mix(.66, 1, near); this.k += (grown - this.k) * (this.k < 91 ? 1 : toward(dt, 6)); const S = Math.ceil(this.k * 2.25 / 8) * 8, ratio = min(devicePixelRatio || 1, 2); if (S !== this.size || ratio !== this.ratio) { this.size = S; this.ratio = ratio; this.canvas.width = this.canvas.height = Math.round(S * ratio); this.canvas.style.width = this.canvas.style.height = S + 'px'; }
    this.omega += (-this.angle * 120) * dt; this.omega *= exp(-dt * 13); this.angle = clamp(this.angle + this.omega * dt, -.4, .4); this.lean *= exp(-dt * 9); this.vy *= exp(-dt * 8);
    if (this.alpha < .0005) { this.canvas.style.visibility = 'hidden'; return; } // nobody sees it: then it need not be drawn
    const {gl, u, mul, turn, move} = this, {a, w} = this.pose(time), M = mul(turn(2, w[2] + this.angle), mul(turn(0, w[0] + this.vy * .22), mul(turn(1, w[1] + this.lean * .22), move(-a[0], -a[1], -a[2])))), f = 2 / (S / this.k) * (1 - .20 * this.away), F = [f, f, -1 + 2 * .36, 1 - 2 * .32];
    gl.viewport(0, 0, this.canvas.width, this.canvas.height); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT); gl.uniformMatrix4fv(u.B, false, this.bones); gl.uniformMatrix4fv(u.M, false, M); gl.uniform4fv(u.F, F); gl.uniform3fv(u.uKey, key); gl.uniform3fv(u.uFill, fill); gl.uniform3fv(u.uRim, rim);
    // its shadow: the same hand a few times, flat, each a little further off; none adds to itself
    gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA); const far = mix(1 + .35 * this.up, .35, max(this.push, this.w.flat, this.w.shove, held ? .8 : 0)); for (let i = 0; i < soft; i++) { const q = i * 2.4, r = .088 * Math.sqrt((i + .5) / soft); gl.uniform4f(u.uMode, 1, .60 / soft, 0, 0); gl.uniform3f(u.D, (.10 * far + cos(q) * r * far) * f, (-.13 * far + sin(q) * r * far) * f, .99 - i * .004); gl.drawElements(gl.TRIANGLES, this.count, gl.UNSIGNED_SHORT, 0); }
    gl.disable(gl.BLEND); gl.uniform4f(u.uMode, 0, 0, 0, 0); gl.uniform3f(u.D, 0, 0, 0); gl.clear(gl.DEPTH_BUFFER_BIT); gl.drawElements(gl.TRIANGLES, this.count, gl.UNSIGNED_SHORT, 0);
    this.canvas.style.opacity = this.alpha.toFixed(3); this.put(); if (this.canvas.style.visibility !== 'visible') { this.canvas.style.visibility = 'visible'; document.body.classList.add('gloved'); }
  }
}

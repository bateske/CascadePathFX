// What this machine can do, and what it has to spare just now. Nothing here goes by names: the graphics card is given something to
// draw, the line is judged by what has come through it, and the rest the browser says itself, where it says it at all.
import {FULL} from './glsl.js';

// ---- the card: a square full of the kind of work the saloon consists of. Thousandths of a second for one of them, or 0
export const TRIAL = `precision highp float; uniform sampler2D t; uniform float k; out vec4 o; void main() { vec2 u = gl_FragCoord.xy / 1024.; vec4 s = vec4(0); for (int i = 0; i < 24; i++) { vec4 x = texture(t, u + s.xy * .03 + float(i) * .037 + k); s = s * .9 + x * x * (1.5 - x); s.xy += sin(s.zw * 3. + u); s = normalize(s + .01); } o = s; }`;
export function trial(R, T) {
  const gl = R.getContext(), N = 1024, px = new Float32Array(4); let out, src, mat;
  try {
    const noise = new Uint8Array(512 * 512 * 4); for (let i = 0; i < noise.length; i++) noise[i] = Math.imul(i, 2654435761) >>> 13; src = new T.DataTexture(noise, 512, 512); src.wrapS = src.wrapT = T.RepeatWrapping; src.minFilter = src.magFilter = T.LinearFilter; src.needsUpdate = true;
    out = new T.WebGLRenderTarget(N, N, {type: T.HalfFloatType, depthBuffer: false}); mat = new T.RawShaderMaterial({glslVersion: T.GLSL3, vertexShader: FULL, fragmentShader: TRIAL, uniforms: {t: {value: src}, k: {value: 0}}, depthTest: false, depthWrite: false});
    const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(new Float32Array([-1, -1, 0, 3, -1, 0, -1, 3, 0]), 3)); const m = new T.Mesh(g, mat), eye = new T.Camera(); m.frustumCulled = false; R.setRenderTarget(out);
    const go = n => { const t = performance.now(); for (let i = 0; i < n; i++) { mat.uniforms.k.value = i * .01; mat.uniformsNeedUpdate = true; R.render(m, eye); } gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.FLOAT, px); return performance.now() - t; };
    go(1); let n = 1, best = 1e9; const t0 = performance.now(); // a card that has been asleep needs a moment, so the later ones count; and no clock here is finer than a millisecond everywhere
    for (let i = 0; i < 16 && performance.now() - t0 < 90; i++) { const ms = go(n); if (ms >= 5 || n === 64) best = Math.min(best, ms / n); if (ms < 6) n = Math.min(64, n * 2); } g.dispose(); return best < 1e9 ? best : 0;
  } catch { return 0; } finally { R.setRenderTarget(null); out?.dispose(); src?.dispose(); mat?.dispose(); }
}

// ---- the line. In megabits a second, or null while nothing worth measuring has come (or all of it was here already)
const WIDE = 20, net = navigator.connection; // at twenty everything that is not needed at once takes about eight seconds
export const saving = !!net?.saveData || matchMedia('(prefers-reduced-data: reduce)').matches;
export function rate() {
  const all = performance.getEntriesByType('resource').filter(e => e.transferSize > 3e4 && e.responseEnd > e.responseStart); if (!all.length) return null;
  // several come at once, so it is all that came against all the time in which something was coming
  let bytes = 0, time = 0, end = 0; for (const e of all.sort((a, b) => a.responseStart - b.responseStart)) { bytes += e.transferSize; time += Math.max(0, e.responseEnd - Math.max(end, e.responseStart)); end = Math.max(end, e.responseEnd); } return bytes < 2e5 || time < 1 ? null : bytes * 8 / time / 1000;
}
// What was measured counts for more than what the browser believes: at the beginning that is only a guess of its own
export function thin() { const r = rate(); return saving || (r !== null ? r < WIDE : /2g|3g/.test(net?.effectiveType || '') || net?.downlink < 5); }

// ---- the hour. How far apart two pictures should be, in milliseconds, and whether to hold back
export class Mood {
  constructor(note) {
    this.low = this.hot = false; this.seen = performance.now(); this.steady = 0; const awake = () => { this.seen = performance.now(); }; for (const t of ['pointermove', 'pointerdown', 'keydown', 'focus']) addEventListener(t, awake, {passive: true, capture: true});
    navigator.getBattery?.().then(b => { const look = () => { const low = !b.charging && b.level <= .2; if (low !== this.low) note(low ? 'the battery runs low' : 'the battery will do'); this.low = low; }; look(); for (const t of ['levelchange', 'chargingchange']) b.addEventListener(t, look); }).catch(() => {});
    try { new PressureObserver(r => { const hot = r.at(-1).state === 'critical'; if (hot !== this.hot) note(hot ? 'the machine is under pressure' : 'the pressure is gone'); this.hot = hot; }).observe('cpu', {sampleInterval: 2000})?.catch?.(() => {}); } catch {}
  }
  // somebody who works in another window needs no more than thirty a second, and nobody needs more than a hundred and twenty
  get gap() { const away = !document.hasFocus() && performance.now() - this.seen > 2500; return away || this.steady ? 1000 / 30 : this.low || this.hot ? 1000 / 60 : 1000 / 120; }
}

// Five people sit behind you. None of them was recorded: a throat is a buzz, and a mouth is a few hollows that
// colour it, so what they say is worked out here, from the shape of their mouths while they say it. It is little.
// They are not easily impressed. This file is also a worker: ask it for everything, and it sends one thing at a time.
export const RATE = 24000;
// pitch, size of the head (a small one speaks brighter), how rough, how breathy, how lazily they speak
export const FOLK = [{f: 104, k: 1, rough: .012, air: .05, slow: 1}, {f: 128, k: 1.03, rough: .045, air: .16, slow: 1.12}, {f: 196, k: 1.17, rough: .010, air: .10, slow: .96}, {f: 142, k: 1.06, rough: .014, air: .07, slow: .9}, {f: 86, k: .94, rough: .024, air: .06, slow: 1.18}];
// the hollows of a mouth: four frequencies, how wide open
const SAY = {e: [540, 1800, 2480, 3400, 1], a: [680, 1680, 2420, 3450, 1.1], u: [630, 1200, 2400, 3350, 1], o: [560, 850, 2400, 3300, 1], A: [740, 1120, 2450, 3400, 1.15], i: [290, 2250, 2980, 3600, .75], I: [400, 1960, 2550, 3500, .85], U: [330, 900, 2250, 3200, .8], v: [440, 1050, 2250, 3300, .85], m: [255, 1050, 2150, 3000, .28], n: [270, 1500, 2350, 3100, .30], w: [300, 640, 2150, 3100, .50], y: [280, 2100, 2950, 3500, .55], r: [330, 1080, 1420, 3100, .62], l: [340, 1080, 2700, 3300, .58]};
// [mouth, seconds, loudness, pitch, breath]: it glides from one to the next
const WORDS = {
  eh: [['e', .03, .0, 1.02, 1], ['e', .05, .8, 1.10, .5], ['e', .10, 1, 1.04, 0], ['e', .10, .0, .84, .3]],
  heh: [['e', .05, .15, 1.05, 1.5], ['e', .07, .9, 1.12, .1], ['u', .06, .1, 1.0, 1.4], ['u', .07, .65, .98, .1], ['u', .09, 0, .84, .8]],
  mhm: [['m', .04, 0, .96, 0], ['m', .13, 1, 1.0, 0], ['m', .06, .3, .98, .8], ['m', .10, 1, 1.20, 0], ['m', .13, 0, 1.06, 0]],
  hm: [['m', .05, .0, 1.05, 1], ['m', .11, 1, 1.02, .1], ['m', .16, 0, .82, 0]],
  huh: [['u', .05, .1, 1.0, 1.6], ['u', .09, 1, 1.14, .1], ['u', .10, 0, .95, .4]],
  ah: [['A', .04, 0, .95, .8], ['A', .13, 1, 1.05, 0], ['A', .17, 0, .82, .2]],
  hey: [['e', .06, .15, 1.35, 1.8], ['e', .10, 1.1, 1.62, 0], ['I', .16, 1, 1.50, 0], ['i', .16, 0, 1.12, .2]],
  yeah: [['y', .05, .3, 1.30, 0], ['e', .09, 1, 1.52, 0], ['a', .14, 1.1, 1.42, 0], ['u', .22, 0, 1.02, .2]],
  woo: [['w', .07, .3, 1.45, 0], ['U', .14, 1, 1.95, 0], ['U', .20, 1, 2.05, .1], ['U', .18, 0, 1.55, .5]],
  ha: [['a', .06, .15, 1.3, 2], ['a', .13, 1.15, 1.50, .1], ['A', .15, 0, 1.12, .6]],
  yee: [['y', .05, .4, 1.8, 0], ['i', .16, 1, 2.30, 0], ['i', .16, .9, 2.15, .1], ['I', .14, 0, 1.6, .4]],
  alright: [['o', .04, 0, 1.12, 0], ['o', .10, 1, 1.20, 0], ['l', .06, .7, 1.16, 0], ['r', .08, .8, 1.24, 0], ['A', .13, 1.15, 1.34, 0], ['I', .13, .8, 1.10, 0], ['I', .03, 0, .95, .5]],
  wellnow: [['w', .06, .3, 1.02, 0], ['e', .12, 1, 1.12, 0], ['l', .10, .7, 1.04, 0], ['n', .07, .8, 1.05, 0], ['a', .14, 1.05, 1.20, 0], ['v', .16, .6, .95, 0], ['U', .10, 0, .80, .2]],
  yessir: [['y', .05, .3, 1.15, 0], ['e', .12, 1, 1.28, 0], ['I', .09, .03, 1.2, 1.2], ['u', .05, .6, 1.18, .3], ['r', .20, .8, 1.02, 0], ['r', .10, 0, .82, .2]],
};
export const SMALL = [['mhm', 'eh'], ['heh', 'huh'], ['ah', 'hm'], ['eh', 'huh'], ['hm', 'mhm']], LOUD = [['hey', 'yeah'], ['ha', 'yee'], ['woo', 'hey'], ['yeah', 'woo'], ['ha', 'hey']], DONE = [['yeah', 'alright'], ['wellnow', 'heh'], ['ah', 'woo'], ['alright', 'yessir'], ['wellnow', 'yessir']];

export function speak(word, who, seed = 1) {
  const p = FOLK[who], seq = WORDS[word], sizes = seq.map(s => s[1] * p.slow), long = sizes.reduce((a, b) => a + b, 0) + .10, n = Math.floor(long * RATE), out = new Float32Array(n); let r = seed * 7919 + who * 131 + word.length * 17; const rnd = () => { r = (r * 16807 + 11) % 2147483647; return r / 2147483647; };
  const at = t => { let i = 0; while (i < seq.length - 1 && t > sizes[i]) { t -= sizes[i]; i++; } const k = Math.min(1, t / sizes[i]), a = seq[Math.max(0, i - 1)], b = seq[i], s = k * k * (3 - 2 * k), A = SAY[a[0]], B = SAY[b[0]], m = (x, y) => x + (y - x) * s; return {F: [0, 1, 2, 3].map(j => m(A[j], B[j]) * p.k), open: m(A[4], B[4]), loud: i === 0 ? b[2] * s : m(a[2], b[2]), pitch: i === 0 ? b[3] : m(a[3], b[3]), air: i === 0 ? b[4] : m(a[4], b[4])}; };
  // the buzz: cords that open slowly and slap shut, never twice at quite the same moment
  const y1 = new Float64Array(5), y2 = new Float64Array(5), W = [70, 90, 140, 220, 300]; let ph = 0, wob = 0, shim = 1, last = 0, low = 0, tilt = 0, q = at(0), c = null;
  for (let i = 0; i < n; i++) {
    const t = i / RATE; if (i % 48 === 0) { q = at(t); c = [...q.F, 4300 * p.k].map((f, j) => { const w = W[j] * (1 + q.air * .5), R = Math.exp(-Math.PI * w / RATE), th = 2 * Math.PI * Math.min(f, 11000) / RATE; return [2 * R * Math.cos(th), -R * R, 1 - 2 * R * Math.cos(th) + R * R]; }); }
    const f = p.f * q.pitch * (1 + wob) * (1 + .012 * Math.sin(t * 34 + who)); ph += f / RATE; if (ph >= 1) { ph -= 1; wob = (rnd() - .5) * 2 * p.rough; shim = 1 + (rnd() - .5) * p.rough * 7; }
    const O = .62, flow = ph < O * .68 ? .5 - .5 * Math.cos(Math.PI * ph / (O * .68)) : ph < O ? Math.cos(Math.PI / 2 * (ph - O * .68) / (O * .32)) : 0, buzz = (flow - last) * RATE / 900 * shim; last = flow; const breath = (rnd() - .5) * (p.air + q.air * .55) * (.35 + .65 * flow) * 1.1;
    tilt += (buzz - tilt) * .55; let x = tilt * q.loud + breath * (.18 + Math.min(1, q.loud + q.air * .25)) * (q.loud > .02 || q.air > .3 ? 1 : 0) * .8; for (let j = 0; j < 5; j++) { const [a, b, g] = c[j], y = g * x + a * y1[j] + b * y2[j]; y2[j] = y1[j]; y1[j] = y; x = y; } out[i] = x * (.35 + .65 * q.open);
  }
  let top = 0; for (let i = 0; i < n; i++) { low += (out[i] - low) * .004; out[i] -= low; top = Math.max(top, Math.abs(out[i])); } for (let i = 0; i < n; i++) out[i] *= .8 / (top || 1) * Math.min(1, i / 60, (n - i) / 900); return out;
}
// two hands: a slap of a few thousandths of a second, and the hollow between them. Every pair is another size.
export function clap(who, seed = 1) {
  const n = Math.floor(RATE * .16), out = new Float32Array(n), f = [1150, 1420, 1750, 1300, 930][who]; let r = seed * 48271 + who * 77 + 3; const rnd = () => { r = (r * 16807 + 5) % 2147483647; return r / 2147483647 * 2 - 1; }; let y1 = 0, y2 = 0, z1 = 0, z2 = 0; const R = .955, a = 2 * R * Math.cos(2 * Math.PI * f / RATE), S = .90, b = 2 * S * Math.cos(2 * Math.PI * f * 2.35 / RATE), slaps = [0, .0045 + .002 * who % .004, .0105];
  for (let i = 0; i < n; i++) { const t = i / RATE; let e = 0; for (const [k, s] of slaps.entries()) if (t >= s) e += [.7, .5, 1][k] * Math.exp(-(t - s) * (k < 2 ? 900 : 260)); const x = rnd() * e, y = x + a * y1 - R * R * y2; y2 = y1; y1 = y; const z = x + b * z1 - S * S * z2; z2 = z1; z1 = z; out[i] = y * .10 + z * .10 + x * .22; }
  let top = 0; for (const v of out) top = Math.max(top, Math.abs(v)); for (let i = 0; i < n; i++) out[i] *= .85 / top; return out;
}
if (typeof WorkerGlobalScope !== 'undefined' && self instanceof WorkerGlobalScope && self.name === 'crowd') self.onmessage = () => { for (let w = 0; w < 5; w++) { const b = clap(w); self.postMessage([w, 'clap', b], [b.buffer]); for (const s of new Set([...SMALL[w], ...LOUD[w], ...DONE[w]])) { const b = speak(s, w); self.postMessage([w, s, b], [b.buffer]); } } self.postMessage(null); };

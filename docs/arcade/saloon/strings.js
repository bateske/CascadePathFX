// One note of the piano, string by string. It is also a worker: ask it for [from, to] and it sends them all.
export const RATE = 24000;
// Tacks are pressed into the hammers, as saloon keepers did to be heard over the crowd: metal meets
// the wire near its end, so a note starts like a plucked harpsichord and then rings like a piano.
export function strings(m) {
  const f0 = 440 * 2 ** ((m - 69) / 12), long = Math.min(2.8, 1.0 + 2.0 * 2 ** ((60 - m) / 24)), n = Math.floor(RATE * long), out = new Float32Array(n), B = 3e-4 * 2 ** ((m - 48) / 14), sour = (((m * 7919) % 13) - 6) * .12;
  const ring = (f, a, rate, bite) => { const w = 2 * Math.cos(2 * Math.PI * f / RATE), d = Math.exp(-rate / RATE), b = Math.exp(-9 / RATE); let y1 = 0, y2 = -Math.sin(2 * Math.PI * f / RATE) * a, e = 1, k = bite; for (let i = 0; i < n && e > 2e-4; i++) { const y = w * y1 - y2; y2 = y1; y1 = y; e *= d; k *= b; out[i] += y * e * (1 + k); } };
  for (const cents of m < 34 ? [0, 1.2] : [-1.3, 0, 1.6]) for (let h = 1; h < 25; h++) { const f = f0 * 2 ** ((cents + sour) / 1200) * h * Math.sqrt(1 + B * h * h); if (f > RATE * .45) break; ring(f, Math.abs(Math.sin(Math.PI * h * .118)) * 1.5 / h ** .62 * Math.exp(-f / 7600), 1.2 + .34 * h + f0 / 620, h > 2 ? 1.6 : .2); }
  let top = 0; for (let i = 0; i < n; i++) top = Math.max(top, Math.abs(out[i])); for (let i = 0; i < n; i++) out[i] /= top;
  for (const [f, a] of [[2310, .10], [3470, .13], [4890, .11], [6620, .08], [8350, .05]]) ring(f * (1 + ((m * 31) % 17) * .006), a, 210, 0); // the tack itself
  for (let i = 0; i < n; i++) out[i] = out[i] * .86 * Math.min(1, (i + 4) / 12) * Math.min(1, (n - i) / 2000) + (i < 260 ? (Math.random() - .5) * .16 * (1 - i / 260) ** 2 : 0);
  return out;
}
if (typeof WorkerGlobalScope !== 'undefined' && self instanceof WorkerGlobalScope) self.onmessage = e => { const [a, b] = e.data; for (let m = a; m <= b; m++) { const s = strings(m); self.postMessage([m, s], [s.buffer]); } };

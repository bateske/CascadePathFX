// Who else lives out there. Nobody sees them, and they are seldom heard: a hawk over the hills, crows, somebody's horse, the oxen.
//
// Every voice is a throat and a mouth: a buzz whose pitch runs along a few points, a little breath, something rough on it when
// the animal means it, and resonances that move as the mouth opens. Then a long way through open air, which takes the edge off
// and gives a little back from the hills. All of it is worked out once, behind the loading screen.
export const RATE = 24000, HERD = {hawk: 2, crow: 3, horse: 2, ox: 2, cow: 1};
const TAU = 6.2831853, sat = x => Math.max(0, Math.min(1, x)), ease = x => { x = sat(x); return x * x * (3 - 2 * x); };
// [seconds, value] ... : smoothly from one to the next
const along = l => t => { let i = 0; while (i < l.length - 2 && t > l[i + 1][0]) i++; const [a, x] = l[i], [b, y] = l[i + 1]; return x + (y - x) * ease((t - a) / (b - a)); };

// pitch, loud, mouth: by the second. mouth: [hertz, width, how much] each. sharp: how fast the overtones fall. rough: [how much, times a second]
function voice(d, at, long, {pitch, loud, mouth, sharp = .7, breath = .05, rough = [0, 1], shake = .006}, R) {
  const n = Math.floor(long * RATE), from = Math.floor(at * RATE), f = mouth.map(() => [0, 0, 0, 0]); let p = 0, q = 0, slow = 0, last = 0, fine = 0, A = [];
  for (let i = 0; i < n && from + i < d.length; i++) {
    const t = i / RATE; slow += (R() * 2 - 1 - slow) * .004; fine += (R() * 2 - 1 - fine) * .05; const hz = pitch(t) * (1 + slow * shake * 22 + fine * shake); p += hz / RATE; q += rough[1] * (1 + slow * 3) / RATE; const k = loud(t); if (i % 24 === 0) A = mouth.map(m => { const [c, w, g] = m(t), r = Math.exp(-Math.PI * w / RATE), a = 2 * r * Math.cos(TAU * c / RATE); return [a, -r * r, (1 - r) * g * 2]; });
    const x = p % 1, e = hz / RATE, blep = x < e ? 2 * x / e - (x / e) ** 2 - 1 : x > 1 - e ? ((x - 1) / e) ** 2 + 2 * (x - 1) / e + 1 : 0, saw = 2 * x - 1 - blep; last += (saw - last) * sharp; const s = (last + breath * (R() * 2 - 1) * 2) * (1 - rough[0] * (.5 + .5 * Math.sin(TAU * q + fine * 2))) * k; let out = 0;
    for (let j = 0; j < f.length; j++) { const z = f[j], [a, b, g] = A[j], y = s * g + a * z[0] + b * z[1]; z[1] = z[0]; z[0] = y; out += y - z[2]; z[2] = z[3]; z[3] = y; } d[from + i] += out;
  }
}
const swell = (long, a, b) => t => ease(t / a) * ease((long - t) / b);

export function call(kind, R = Math.random) {
  const rnd = (a, b) => a + (b - a) * R(), LONG = {hawk: 2.7, crow: 2.6, horse: 2.6, ox: 3.2, cow: 2.9}[kind] + .9, d = new Float32Array(Math.floor(LONG * RATE)), still = (c, w, g) => () => [c, w, g];
  if (kind === 'hawk') { // one long scream that slides down and frays at the end
    const k = rnd(.94, 1.06), L = rnd(1.9, 2.3); voice(d, .02, L, {pitch: along([[0, 2150 * k], [.09, 3150 * k], [.35, 3020 * k], [1.2, 2650 * k], [L, 1750 * k]]), loud: t => ease(t / .04) * ease((L - t) / .7) * (.75 + .25 * ease(t / .3)), mouth: [still(2900, 1500, 1), still(5200, 1800, .35)], sharp: .9, breath: .28, rough: [.42, 78], shake: .012}, R);
  } else if (kind === 'crow') {
    const k = rnd(.92, 1.08), n = 3 + Math.floor(R() * 2); for (let i = 0; i < n; i++) { const L = rnd(.25, .31), up = rnd(.97, 1.03) * k; voice(d, .02 + i * rnd(.50, .56), L, {pitch: along([[0, 430 * up], [.05, 590 * up], [.16, 560 * up], [L, 400 * up]]), loud: t => swell(L, .018, .09)(t) * (1 - i * .09), mouth: [still(1250, 340, 1), still(1750, 420, .9), still(2900, 700, .45)], sharp: .9, breath: .30, rough: [.55, 92], shake: .03}, R); }
  } else if (kind === 'horse') { // up, a long shaking way down, and then it only blows through the nose
    const k = rnd(.93, 1.07), L = 1.75, sh = rnd(9.2, 10.8), p = along([[0, 520 * k], [.13, 1020 * k], [.55, 940 * k], [1.2, 700 * k], [L, 380 * k]]), deep = t => .055 + .075 * ease((t - .15) / .7), wob = t => Math.sin(TAU * sh * t * (1 - .06 * t));
    voice(d, .03, L, {pitch: t => p(t) * (1 + deep(t) * wob(t)), loud: t => swell(L, .07, .5)(t) * (1 - ease((t - .25) / .8) * .45 * (.5 + .5 * Math.sin(TAU * sh * t * (1 - .06 * t) + 1.9))), mouth: [still(1050, 420, 1), still(1900, 520, .55), still(3100, 800, .25)], sharp: .75, breath: .16, rough: [.18, 46], shake: .012}, R);
    voice(d, .03 + L - .18, .75, {pitch: along([[0, 210 * k], [.75, 120 * k]]), loud: t => swell(.75, .08, .4)(t) * .55 * (.35 + .65 * Math.max(0, Math.sin(TAU * 13 * t)) ** 1.5), mouth: [still(420, 200, 1), still(1100, 380, .35)], sharp: .4, breath: .5, shake: .02}, R);
  } else { // they low: with the mouth shut at first, then it opens, and at the end the head goes up
    const ox = kind === 'ox', k = rnd(.94, 1.06) * (ox ? 1 : 1.45), L = ox ? rnd(2.3, 2.7) : 2.1, open = t => ease((t - .30) / .45) * (1 - .55 * ease((t - L + .5) / .5));
    voice(d, .03, L, {pitch: along([[0, 92 * k], [.35, 104 * k], [L * .55, 142 * k], [L * .82, 134 * k], [L, 96 * k]]), loud: t => swell(L, .22, .45)(t) * (.42 + .58 * open(t)), mouth: [t => [265 + 300 * open(t), 75 + 60 * open(t), 1], t => [760 + 210 * open(t), 130, .20 + .55 * open(t)], t => [2250, 320, .05 + .16 * open(t)]], sharp: .5, breath: .07, rough: [ox ? .22 : .10, ox ? 31 : 44], shake: .010}, R);
  }
  // the way here: what the air swallows, and what hills and house fronts give back
  let a = 0, b = 0; const k = 1 - Math.exp(-TAU * (kind === 'hawk' ? 4200 : 2900) / RATE); for (let i = 0; i < d.length; i++) { a += (d[i] - a) * k; b += (a - b) * k; d[i] = b; } const dry = d.slice(); for (const [t, v] of [[.061, .22], [.147, .17], [.233, .15], [.371, .11], [.522, .08], [.740, .05]]) { let y = 0; const o = Math.floor(t * (.9 + .2 * R()) * RATE); for (let i = o; i < d.length; i++) { y += (dry[i - o] - y) * .30; d[i] += y * v; } }
  let sum = 0, most = 0; const w = Math.floor(.15 * RATE); for (let i = 0; i < d.length; i++) { sum += d[i] * d[i]; if (i >= w) sum -= d[i - w] * d[i - w]; most = Math.max(most, sum); } const g = .25 / Math.sqrt(most / w + 1e-12), end = .25 * RATE; for (let i = 0; i < d.length; i++) d[i] = Math.tanh(d[i] * g) * Math.min(1, (d.length - i) / end); return d; // all equally loud; how far off one is, is said when it calls
}

// When. Nobody calls in bad weather, nobody calls while somebody else does, and nothing comes by the clock: on the average so many seconds of the right hour go by
const OFTEN = {owl: 420, hawk: 420, crow: 330, horse: 720, ox: 640, cow: 3600}, NIGHT = {owl: 1};
export const wait = mean => -Math.log(1 - Math.random()) * mean;
export class Herd {
  constructor() { this.left = {}; this.hush = 20; for (const k in OFTEN) this.left[k] = wait(OFTEN[k]); }
  // who calls now, if anybody. fair: how nice it is, night: how dark
  step(dt, fair, night) { if (fair < .9) { this.hush = Math.max(this.hush, 8); return null; } this.hush -= dt; for (const k in OFTEN) if (NIGHT[k] ? night > .6 : night < .3) { if ((this.left[k] -= dt) < 0 && this.hush < 0) { this.left[k] = wait(OFTEN[k]); this.hush = 14; return k; } } return null; }
}

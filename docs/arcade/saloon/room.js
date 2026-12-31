// Where the game is heard. The console itself only counts out square waves. Here they leave it through a cone of paper no
// wider than a hand, that cone sits in a box of boards which has notes of its own, and the box stands in a room that has been
// measured: six metres by twelve and three and a third high, wood all round. What the walls send back is worked out from
// where they are, for each ear by itself, so it sounds as large as it looks.
const C = 343, {sin, cos, exp, sqrt, abs, floor, max, min, PI, hypot, log10} = Math;
const rnd = seed => () => { seed = seed + 0x6D2B79F5 | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
// tools/saloon/inside.mjs has the room's measurements; the cone is behind the panel over the controls, the ears are where the eyes are
const ROOM = {x: [-2.80, 3.15], y: [0, 3.35], z: [-7.25, 4.60]}, CONE = [0, 1.22, .10], HEAD = [0, 1.45, 2.05], EAR = .085;
// what each side of it gives back of a sound: shelves full of bottles, boards, floor, ceiling, the far wall, the front with its windows
const BACK = {x: [.72, .82], y: [.84, .80], z: [.80, .74]};

// The box, struck by the cone: the sound itself, what comes round inside it in the next few thousandths of a second, and
// the notes its boards and the air in it hold on to
export function box(rate) {
  const n = floor(rate * .13), h = new Float32Array(n), r = rnd(5), put = (t, a, w) => { const m = t * rate; for (let i = max(0, floor(m - 3 * w)); i <= m + 3 * w; i++) h[i] += a / w / 2.507 * exp(-.5 * ((i - m) / w) ** 2); };
  h[0] = .80; const wide = rate / 48000; for (const [ms, a] of [[.62, -.30], [1.05, .27], [1.58, -.22], [2.21, .24], [2.95, -.17], [3.62, .15], [4.70, -.11], [5.90, .09], [7.40, -.06], [9.1, .05]]) put(ms / 1000, a, (2.2 + ms * .9) * wide);
  // [note, how much louder than the rest, how long until it has died]. The boards first, then the air between them
  for (const [f, gain, long] of [[104, .75, .125], [139, .90, .115], [187, .85, .100], [236, .70, .085], [312, .85, .075], [408, .60, .060], [497, .55, .050], [631, .42, .040], [790, .32, .032], [985, .24, .026], [1240, .16, .020]]) { const d = 6.9 / long, a = gain * 2 * d / rate, w = 2 * PI * f * (1 + (r() - .5) * .02), p = r() * .9; for (let i = 0; i < n; i++) { const t = i / rate; h[i] += a * exp(-d * t) * cos(w * t + p); } }
  const end = floor(rate * .02); for (let i = 0; i < end; i++) h[n - 1 - i] *= i / end; return h;
}

// The room, for the left ear and for the right: every wall is a mirror, and what is seen in it stands further off and has lost
// something. After a few turns nobody can tell the pictures apart, and what is left is a warm murmur that is gone in half a second
export function walls(rate) {
  const n = floor(rate * .72), near = hypot(...CONE.map((v, i) => v - HEAD[i])), out = [];
  for (const side of [-1, 1]) {
    const by = Array.from({length: 7}, () => new Float32Array(n)), at = [HEAD[0] + side * EAR, HEAD[1], HEAD[2]], line = k => { const [a, b] = ROOM['xyz'[k]], [ga, gb] = BACK['xyz'[k]], L = b - a, l = []; for (let m = -2; m <= 2; m++) for (const flip of [0, 1]) { const p = flip ? 2 * a - CONE[k] + 2 * m * L : CONE[k] + 2 * m * L, hits = abs(2 * m - flip), left = abs(m - flip), right = abs(m); l.push({p, flip, hits, g: ga ** left * gb ** right}); } return l; };
    const X = line(0), Y = line(1), Z = line(2);
    for (const x of X) for (const y of Y) for (const z of Z) { const hits = x.hits + y.hits + z.hits; if (!hits || hits > 6) continue; const dx = x.p - at[0], dy = y.p - at[1], dz = z.p - at[2], d = hypot(dx, dy, dz), t = (d - near) / C; if (t < 0 || t * rate > n - 4) continue;
      const faces = (z.flip ? dz : -dz) / d, beam = max(.16, .56 + .44 * faces), ear = 1 + .34 * side * dx / d - .10 * max(0, dz / d); // a box speaks forwards; a head stands in its own light
      const m = t * rate, i = floor(m), f = m - i, a = near / d * x.g * y.g * z.g * beam * ear; by[hits][i] += a * (1 - f); by[hits][i + 1] += a * f; }
    // the more walls it has met the duller it is: wood keeps the high notes, and so do hats, bottles and curtains
    const h = new Float32Array(n), k = 1 - exp(-2 * PI * 4300 / rate); for (let b = 6; b > 0; b--) { let l = 0; for (let i = 0; i < n; i++) { l += (h[i] + by[b][i] - l) * k; h[i] = l; } }
    const r = rnd(31 + side), same = rnd(77); let lo = 0, a = 0, b = 0; const kl = 1 - exp(-2 * PI * 320 / rate), kh = 1 - exp(-2 * PI * 2300 / rate); for (let i = 0; i < n; i++) { const t = i / rate, w = r() * 2 - 1, u = same() * 2 - 1, rise = min(1, max(0, (t - .012) / .040)); lo += (u - lo) * kl; a += (w - a) * kl; b += (w - b) * kh; h[i] += rise * .030 * (lo * 2.6 * exp(-t * 6.9 / .56) + (b - a) * exp(-t * 6.9 / .47) + (w - b) * .30 * exp(-t * 6.9 / .24)); }
    const end = floor(rate * .08); for (let i = 0; i < end; i++) h[n - 1 - i] *= i / end; out.push(h);
  }
  return out;
}

export class Room {
  // built once the page may make a noise; in and out are for whoever has the sound (player.js)
  constructor(ctx) {
    this.ctx = ctx; const rate = ctx.sampleRate, gain = v => { const g = ctx.createGain(); g.gain.value = v; return g; }, filter = (type, f, Q, db = 0) => { const b = ctx.createBiquadFilter(); b.type = type; b.frequency.value = f; b.Q.value = Q; b.gain.value = db; return b; }, fold = (...h) => { const c = ctx.createConvolver(), b = ctx.createBuffer(h.length, h[0].length, rate); h.forEach((d, i) => b.copyToChannel(d, i)); c.normalize = false; c.buffer = b; return c; };
    // the cone: nothing below its own note, not much above seven thousand, and a rough place where paper starts to flap
    this.in = filter('highpass', 128, .9); const cone = [filter('peaking', 2350, 1.3, 2.5), filter('lowpass', 6600, .6), filter('highshelf', 3600, .7, -2)], wood = fold(box(rate)); let at = this.in; for (const f of [...cone, wood]) at = at.connect(f);
    this.out = gain(1); this.straight = gain(1); this.round = gain(1); at.connect(this.straight).connect(this.out); at.connect(fold(...walls(rate))).connect(this.round).connect(this.out); this.level = LEVEL; this.stand(1, 0, true);
  }
  // near: 1 in front of it, 0 out in the street, where the room is all one hears of it. close: with the nose at the glass
  stand(near, close = 0, now = false) { const a = this.level * (.52 + .48 * near + .10 * close), b = this.level * (1.30 - .30 * near - .32 * close); if (this.was && abs(a - this.was[0]) + abs(b - this.was[1]) < .004) return; this.was = [a, b]; const t = this.ctx.currentTime; if (now) { this.straight.gain.value = a; this.round.gain.value = b; } else { this.straight.gain.setTargetAtTime(a, t, .08); this.round.gain.setTargetAtTime(b, t, .08); } }
}
const LEVEL = .61; // measured: with it the game is as loud as it was before it had a box

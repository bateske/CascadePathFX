// Boots, on whatever lies there. A step is a heel that strikes, a sole that rolls, and a toe that pushes off, and the ground
// answers each in its own way: snow breaks in thousands of small grains, mud gives way and then holds on, dry earth thuds
// and grinds, sand runs from under the sole, and a board rings with the hollow below it.
//
// All of it is worked out once, behind the loading screen, several steps for every ground so that no two in a row are the
// same. Grains as in Cook's shakers (1997): many tiny knocks, as dense as the boot presses hard, few of them loud.
export const RATE = 44100, KINDS = {snow: 5, slush: 4, mud: 5, dirt: 5, sand: 5, wood: 6};
const LONG = {snow: .62, slush: .66, mud: .70, dirt: .52, sand: .66, wood: .62}, LOUD = {snow: .085, slush: .080, mud: .080, dirt: .080, sand: .078, wood: .098}; // how long; and how loud on the whole

const TAU = 6.2831853, sat = x => Math.max(0, Math.min(1, x)), bump = (t, at, wide) => { const x = (t - at) / wide; return Math.exp(-x * x); };
// how hard the boot presses, from heel to toe: two hills, as every force plate shows them
const press = t => t < 0 ? 0 : sat(t / .012) * (bump(t, .055, .055) + .34 * bump(t, .17, .10) + .72 * bump(t, .30, .075));

export function step(kind, R = Math.random) {
  const n = Math.floor(LONG[kind] * RATE), d = new Float32Array(n), rnd = (a, b) => a + (b - a) * R(), at = t => Math.max(0, Math.floor(t * RATE));
  // a struck thing: rings at f and dies in `long`
  const ring = (t, f, v, long, bend = 0) => { const a = at(t), m = Math.min(n - a, Math.floor(long * 7 * RATE)); let p = 0; for (let i = 0; i < m; i++) { const s = i / RATE, e = Math.exp(-s / long) * Math.min(1, i / 24); p += TAU * f * (1 + bend * Math.exp(-s / .018)) / RATE; d[a + i] += Math.sin(p) * v * e; } };
  // breath through a mouth that changes its size: noise in a band, f and v by the second
  const breath = (t0, t1, f, v, q = 1) => { const a = at(t0), b = Math.min(n, at(t1)); let x1 = 0, x2 = 0, y1 = 0, y2 = 0; for (let i = a; i < b; i++) { const t = i / RATE, w = TAU * Math.min(15000, f(t)) / RATE, al = Math.sin(w) / (2 * q), c = Math.cos(w), x = R() * 2 - 1, y = (al * (x - x2) + 2 * c * y1 - (1 - al) * y2) / (1 + al); x2 = x1; x1 = x; y2 = y1; y1 = y; d[i] += y * v(t); } };
  // grains: `rate` of them a second where the boot presses with 1. Each a click of its own pitch; the loud ones are rare
  const grains = (rate, lo, hi, v, long, how = press) => { for (let i = 0; i < n; i += 16) { const t = i / RATE, k = how(t); if (k < .01 || R() > rate * k * 16 / RATE) continue; const f = lo * (hi / lo) ** R(), a = v * Math.sqrt(k) * (.12 + .88 * R() ** 5), m = Math.min(n - i, Math.floor(long * 5 * RATE)), g = rnd(.5, 1.6) * long, p = R() * TAU; for (let j = 0; j < m; j++) d[i + j] += a * Math.exp(-j / RATE / g) * (Math.sin(TAU * f * j / RATE + p) * .75 + (R() - .5) * .9); } };
  if (kind === 'snow' || kind === 'slush') { // it packs with a groan made of single cracks, thirty to eighty a second
    const wet = kind === 'slush', beat = rnd(44, 66), rough = t => { const x = (t * beat * (1 - .45 * t)) % 1; return .45 + .55 * Math.exp(-x * 4); }, f0 = rnd(.9, 1.12) * (wet ? .62 : 1);
    ring(0, rnd(62, 74), .16, .040, .4); grains(wet ? 800 : 1900, 620 * f0, 3400 * f0, .30, .0015); grains(300, 330 * f0, 1200 * f0, .42, .0036);
    breath(0, .5, t => f0 * (1250 - 700 * sat(t / .3)), t => .40 * press(t) * rough(t), 1.1); breath(0, .5, t => f0 * (2700 - 900 * sat(t / .3)), t => .08 * press(t) * rough(t + .004), .8);
    if (wet) { breath(.02, .26, t => 900 - 2200 * t, t => .30 * bump(t, .09, .06), 2.6); breath(.34, .52, t => 420 + 3600 * (t - .34), t => .16 * bump(t, .43, .035), 3.4); }
  } else if (kind === 'mud') { // it gives, closes over the toe, and does not want to let go
    const f0 = rnd(.88, 1.14), off = rnd(.40, .45); ring(.004, rnd(56, 66), .30, .055, .5); breath(0, .10, () => 340 * f0, t => .30 * bump(t, .022, .020), .8);
    breath(.01, .33, t => f0 * (1250 * Math.exp(-t * 7.5) + 210), t => .62 * bump(t, .085, .055) * (.7 + .3 * Math.sin(t * 210 * f0)), 3.6); breath(.10, .36, t => f0 * (520 + 190 * Math.sin(t * 46)), t => .20 * bump(t, .24, .07), 4.2);
    breath(off - .10, off + .05, t => f0 * (260 + 1250 * sat((t - off + .10) / .13) ** 2), t => .50 * sat((t - off + .10) / .09) * sat((off + .035 - t) / .03), 5.5); ring(off + .012, 300 * f0, .16, .013, -.45); // there it lets go
    for (let i = 0; i < 13; i++) { const t = rnd(.03, off + .10); ring(t, rnd(330, 1250) * f0, .085 * R() ** 2 + .008, rnd(.004, .013), -.35); } grains(140, 1500, 5200, .07, .0014);
  } else if (kind === 'dirt') { // packed hard by a thousand wagons, with grit on it
    const f0 = rnd(.9, 1.1); ring(0, 84 * f0, .52, .034, .8); ring(.002, 168 * f0, .18, .017, .3); breath(0, .09, () => 420 * f0, t => .55 * bump(t, .012, .014), .7); ring(.135, 98 * f0, .17, .024, .4); breath(.12, .22, () => 520, t => .16 * bump(t, .15, .018), .7);
    grains(520, 1300, 5600, .17, .0010); breath(.20, .44, t => 900 + 2600 * (t - .2), t => .085 * bump(t, .31, .05), .7);
  } else if (kind === 'sand') { // no edge to it at all: it sinks, and then it runs
    const f0 = rnd(.9, 1.12); ring(.01, 58 * f0, .13, .050, .2); let w = 1; const run = () => (w += (.55 + .9 * R() - w) * .004);
    breath(0, .40, t => f0 * (1150 - 760 * sat(t / .22) + 200 * sat((t - .22) / .1)), t => .52 * (sat(t / .035) * bump(t, .075, .075) + .30 * bump(t, .19, .08)) * run(), .65); breath(.20, .64, t => f0 * (650 + 1700 * sat((t - .22) / .22)), t => .24 * bump(t, .355, .085) * run(), .6);
    grains(1300, 1500, 4800, .034, .0008, t => press(t - .02) + .8 * bump(t, .40, .07));
  } else { // a plank over nothing, on joists: the heel, and a tenth of a second later the sole
    const f0 = rnd(.86, 1.16), toe = rnd(.105, .135), hit = (t, v, soft) => { for (const [f, a, l] of [[92, .80, .036], [151, .70, .034], [236, .72, .030], [358, .58, .024], [527, .46, .018], [823, .30, .012], [1310, .17, .008], [2180, .08, .004]]) ring(t + R() * .0004, f * f0 * rnd(.985, 1.015), v * a * soft ** Math.log2(f / 92), l, .10); breath(t, t + .03, () => 2300 * soft, s => v * .20 * soft * Math.exp(-(s - t) / .0035), .7); breath(t, t + .08, () => 330 * f0, s => v * .30 * Math.exp(-(s - t) / .016), .9); };
    hit(0, .42, 1); hit(toe, .15, .74); grains(90, 1800, 5200, .035, .0009); breath(.27, .42, () => 1300, t => .018 * bump(t, .34, .035), .7);
    // the room gives some of it back
    const dry = d.slice(); for (const [t, v] of [[.0071, .20], [.0128, .15], [.0193, .13], [.0287, .10], [.0412, .075], [.0583, .055], [.0790, .038]]) { let y = 0; for (let i = at(t); i < n; i++) { y += (dry[i - at(t)] - y) * .28; d[i] += y * v; } }
  }
  const dull = 1 - Math.exp(-TAU * {snow: 6800, slush: 5200, mud: 7000, dirt: 8000, sand: 4600, wood: 11000}[kind] / RATE); let q1 = 0, q2 = 0; for (let i = 0; i < n; i++) { q1 += (d[i] - q1) * dull; q2 += (q1 - q2) * dull; d[i] = q2; } // it is two metres down to one's boots
  // as loud as all the others of its kind; no click at the end, nothing below hearing
  let lo = 0; const cut = 1 - Math.exp(-TAU * 32 / RATE); for (let i = 0; i < n; i++) { lo += (d[i] - lo) * cut; d[i] -= lo; } let most = 0, sum = 0; const w = at(.09); for (let i = 0; i < n; i++) { sum += d[i] * d[i]; if (i >= w) sum -= d[i - w] * d[i - w]; most = Math.max(most, sum); } let k = LOUD[kind] / Math.sqrt(most / w + 1e-9); let peak = 0; for (let i = 0; i < n; i++) peak = Math.max(peak, Math.abs(d[i])); const fade = at(.05); for (let i = 0; i < n; i++) { const x = d[i] * k, y = Math.tanh(x * 1.6) / 1.6; d[i] = y * Math.min(1, (n - i) / fade); }
  return d;
}

// What is underfoot, out of what the weather has left there: how much of each
export function under(day, street) {
  const [wet, , dust] = day.ground, snow = sat(day.pack / .28), thin = sat(day.pack / .06), left = 1 - snow; if (street <= 0) return {wood: 1};
  const out = {snow: snow * (1 - .85 * sat(wet * 1.3 - .25)), slush: snow * .85 * sat(wet * 1.3 - .25), mud: left * sat(wet * 1.6 - .15), sand: 0, dirt: 0}, rest = Math.max(0, left - out.mud); out.sand = rest * sat(dust * 1.4 - .2); out.dirt = rest - out.sand; if (thin > snow) { const k = (thin - snow) * .5; out.snow += k; }
  if (street < 1) { for (const k in out) out[k] *= street; out.wood = 1 - street * .6; } return out;
}

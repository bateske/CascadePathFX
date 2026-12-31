// The piano sits in. Nobody is on the stool, but the keys go down: it plays along with whatever the machine is playing, a second
// voice that goes its own way where the tune stands still and keeps it company in thirds and sixths where it moves, over a left
// hand that knows what a waltz is and what a march. All of it is made from the tune itself: its notes, and the chords under them.
const RATE = 8000, AHEAD = .075, LOW = 38, sat = x => Math.max(0, Math.min(1, x)), pc = m => (m % 12 + 12) % 12;
const MAJOR = [0, 2, 4, 5, 7, 9, 11], MINOR = [0, 2, 3, 5, 7, 8, 10];
const luck = seed => () => { seed = seed + 0x6D2B79F5 | 0; let t = Math.imul(seed ^ seed >>> 15, 1 | seed); t ^= t + Math.imul(t ^ t >>> 7, 61 | t); return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const near = (p, to, lo = 0, hi = 127) => { let m = Math.round((to - p) / 12) * 12 + p; while (m < lo) m += 12; while (m > hi) m -= 12; return m; }; // the note of that name that lies next to another

// once through a song. pass: how often it has been played already; it is never done twice in the same way
export function arrange(s, pass, seed = 1) {
  const R = luck(seed * 977 + pass * 131 + s.size), out = [], tick = s.size / s.ticks, beat = 4, bar = s.meter, groups = s.ticks / bar, scale = (s.minor ? MINOR : MAJOR).map(x => pc(x + s.key)), at = t => (t + s.pickup + (t % 2 ? s.swing : 0)) * tick, slow = s.bpm < 100, rich = pass % 3;
  const put = (t, m, long, v, late = 0) => { if (m < 24 || m > 100 || t >= s.ticks) return; out.push({at: at(t) + late * RATE, m, long: long * tick / RATE * .96, v}); };
  // ---- the left hand
  const chord = g => s.chords[(g % groups + groups) % groups], root = g => { const c = chord(g); for (const r of c) if (c.includes(pc(r + 7)) && (c.includes(pc(r + 4)) || c.includes(pc(r + 3)))) return r; return c[0]; }; let low = near(root(0), LOW + 5, LOW - 4, LOW + 14);
  for (let g = 0; g < groups; g++) {
    const c = chord(g), r = root(g), t = g * bar, again = g && root(g - 1) === r, third = c.find(x => [3, 4].includes(pc(x - r))) ?? c[1], fifth = pc(r + 7); low = near(again && !slow && g % 2 ? fifth : r, low, LOW - 5, LOW + 12); const mid = [third, fifth, r].map(p => near(p, 57, 50, 63)).sort((a, b) => a - b);
    if (bar === 12) { put(t, low, 10, .46); for (const b of [4, 8]) mid.slice(0, 2 + (rich > 0)).forEach((m, i) => put(t + b, m, 3, .24, i * .006)); }
    else if (slow) { const roll = [low, near(fifth, low + 7, low + 2, low + 12), near(r, low + 12, low + 5, 64), near(third, low + 16, low + 8, 67)]; if (rich === 1) roll.forEach((m, i) => put(t + i * 2, m, bar - i * 2, i ? .27 : .44)); else { put(t, low, bar, .44); put(t + 2, roll[1], bar - 2, .24); put(t + 4, roll[3], 4, .29); put(t + 6, roll[2], 2, .23); } }
    else { put(t, low, 3, .46); mid.forEach((m, i) => put(t + beat, m, 2, .27, i * .005)); if (rich === 2 && bar === 8 && R() < .5) put(t + 6, near(chord(g + 1)[0], low + 2, LOW - 5, LOW + 12), 2, .30); }
  }
  // ---- the right hand. Where the tune takes a step there is a note beside it, and the way from one to the next is as short as it can be
  const tune = s.score.slice().sort((a, b) => a[0] - b[0]), strong = tune.filter(([t, long]) => t % beat === 0 || long >= beat); let last = 74; const up = rich !== 1; // above the tune, and once in three times under it
  for (const [i, [t, long, m]] of strong.entries()) {
    const c = chord(Math.floor(t / bar)), own = pc(m), all = []; for (let q = m - 12; q <= m + 14; q++) if (c.includes(pc(q)) && pc(q) !== own && Math.abs(q - m) > 2) all.push(q); if (!all.length) continue;
    let best = all[0], cost = 1e9; for (const q of all) { const d = q - m, side = up ? d > 0 ? 0 : 7 : d < 0 ? 0 : 7, sweet = [3, 4, 8, 9].includes(Math.abs(d) % 12) ? 0 : 2.5, k = Math.abs(q - last) * .55 + side + sweet + (q > 88 || q < 58 ? 8 : 0) + R() * 1.6; if (k < cost) { cost = k; best = q; } } last = best;
    const next = strong[i + 1]?.[0] ?? s.ticks, room = Math.min(long, next - t); put(t, best, Math.min(room, room >= 8 ? 4 : room), .50); if (rich === 2 && t % bar === 0) put(t, best - 12, Math.min(room, 4), .32, .008);
    // the tune holds its breath: now it is the piano's turn
    if (room >= 6) {
      const c2 = q => c.includes(pc(q)), step = slow ? room >= 10 && rich ? 1 : 2 : 2, dir = best > 81 ? -1 : best < 69 ? 1 : R() < .62 ? 1 : -1; let q = best, d = dir; const from = t + (room >= 8 ? 4 : 2), to = t + room; let k = 0;
      for (let u = from; u < to; u += step, k++) { const run = R() < .45; do q += d; while (run ? !scale.includes(pc(q)) : !c2(q)); if (u % beat === 0) while (!c2(q)) q += d; if (q > 90 || q < 62) { d = -d; q += d * 3; while (!c2(q)) q += d; } put(u, q, step * 1.5, .34 + .08 * (u % beat === 0) + .03 * k); } last = q;
    }
  }
  return out.sort((a, b) => a.at - b.at);
}

export class Duet {
  // band: hears the machine. hands: the piano's keys. sound: what they sound like
  constructor(band, hands, sound) { this.band = band; this.hands = hands; this.sound = sound; this.on = false; this.score = null; this.i = 0; this.song = -1; this.pass = 0; this.was = 0; this.down = []; this.wait = 0; this.loud = 0; this.seed = 1 + Math.floor(Math.random() * 1e4); }
  // wait: seconds until it is sure of the tune
  begin(wait = 2) { if (this.on) return; this.on = true; this.score = null; this.song = -1; this.pass = 0; this.wait = wait; this.loud = 0; }
  end() { if (!this.on) return; this.on = false; this.score = null; this.lift(); }
  lift() { for (const d of this.down) { if (d.hit) this.hands.ghost(d.m, false); d.stop?.(); } this.down = []; }
  // clock: how far into the song the machine is, as one hears it. Whoever plays along with somebody comes in at the beginning of a bar
  step(dt, live) {
    if (!this.on) return; const b = this.band, now = performance.now() / 1000; this.wait -= dt;
    for (let i = this.down.length - 1; i >= 0; i--) { const d = this.down[i]; if (!d.hit && now >= d.from) { d.hit = true; this.hands.ghost(d.m, true); } if (now >= d.to) { if (d.hit) this.hands.ghost(d.m, false); this.down.splice(i, 1); } }
    if (!live || b.song < 0) { this.score = null; return; } const s = b.songs[b.song], at = (b.now % s.size + s.size) % s.size;
    if (b.song !== this.song) { this.song = b.song; this.pass = 0; this.score = null; this.loud = 0; this.wait = Math.max(this.wait, .4); }
    if (!this.score) { const bar = s.meter * s.size / s.ticks, off = ((at - s.pickup * s.size / s.ticks) % bar + bar) % bar; if (this.wait > 0 || off > RATE * .05 && bar - off > RATE * AHEAD) { this.was = at; return; } this.score = arrange(s, this.pass, this.seed); this.i = this.score.findIndex(n => n.at >= at - 200); if (this.i < 0) this.i = this.score.length; this.was = at; }
    let d = at - this.was; if (d < -s.size / 2) { d += s.size; this.pass++; this.score = arrange(s, this.pass, this.seed); this.i = 0; } else if (d < -RATE * .2 || d > RATE * .4) { this.score = null; this.wait = .1; return; } if (d > 0) this.was = at; this.loud = Math.min(1, this.loud + dt / 5);
    const swell = .55 + .45 * this.loud; while (this.i < this.score.length) { const n = this.score[this.i], wait = (n.at - at) / RATE; if (wait > AHEAD) break; this.i++; if (wait < -.06) continue; const late = Math.max(0, wait + (Math.random() - .5) * .012), v = sat(n.v * swell * (.90 + Math.random() * .20)); this.down.push({m: n.m, from: now + late, to: now + late + Math.max(.09, Math.min(n.long, 2.4) * .92), hit: false, stop: this.sound.note?.(n.m, v, late, n.long)}); }
  }
}

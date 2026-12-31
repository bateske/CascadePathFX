// What the beer does. The first one hardly shows; from the second on the floor is no longer quite where it was, and with every mug the head
// goes round a little wider and the lamps have more edges. Nobody has ever stood after the fifth. It goes over sideways like a felled tree,
// there is the floor, and then it is dark. The machine means well and plays something for the night, somebody snores, and somebody else has had
// enough of it: that is what the noise was. Outside it is another day, and whoever gets up there, first on one knee and then on both feet,
// may go in again: the machine knows nothing of what has been.

const R = (a = 1, b = 0) => b + Math.random() * (a - b), sat = x => Math.max(0, Math.min(1, x)), mix = (a, b, k) => a + (b - a) * k, ease = x => { x = sat(x); return x * x * (3 - 2 * x); }, {sin, cos, exp, abs, min, max, PI} = Math;
export const ENOUGH = 5; // mugs
const NONE = {x: 0, y: 0, z: 0, yaw: 0, pitch: 0, roll: 0}, AXES = Object.keys(NONE);
// The cradle song everybody knows: [beats, note], and what goes under it, a bar at a time
const SONG = [[.5, 76], [.5, 76], [1.5, 79], [.5, 76], [1, 76], [2, 79], [.5, 76], [.5, 79], [1, 84], [1.5, 83], [.5, 81], [1, 81], [1, 79], [.5, 74], [.5, 76], [1, 77], [1, 74], [.5, 74], [.5, 76], [2, 77], [.5, 74], [.5, 77], [.5, 83], [.5, 81], [1, 79], [1, 83], [3, 84]], UNDER = [48, 48, 48, 43, 43, 43, 43, 48], BEAT = .60, FIRST = 1.1;
const LONG = FIRST + SONG.reduce((s, n) => s + n[0], 0) * BEAT + .6;
// How somebody gets up. Seconds; what is left to the place where a standing one has their eyes (metres); and where they look
const RISE = [
  [0, {y: -.93, x: .07, z: .12, pitch: -.34, yaw: .12, roll: .21}], [1.3, {y: -.95, x: .06, z: .10, pitch: -.40, yaw: .10, roll: .17}], // on hands and knees, and the head is heavy
  [2.2, {y: -.82, x: .02, z: .06, pitch: .11, yaw: -.07, roll: -.07}], [3.1, {y: -.79, x: -.02, z: .07, pitch: .02, yaw: .05, roll: .03}], // up on the knees: where is this?
  [3.7, {y: -.76, x: -.08, z: -.10, pitch: -.20, yaw: .03, roll: .07}], [4.5, {y: -.40, x: -.05, z: -.20, pitch: -.17, yaw: .00, roll: .03}], // one foot in front, the hand on it, and push
  [5.2, {y: -.07, x: .07, z: -.05, pitch: -.03, yaw: -.03, roll: -.055}], [6.0, {y: -.01, x: -.045, z: .06, pitch: .04, yaw: .015, roll: .035}], [6.9, {y: -.012, x: .02, z: -.01, pitch: -.008, yaw: 0, roll: -.012}], [7.8, NONE], // that was too fast, and it takes three goes to be upright
];
const at = t => { let i = 0; while (i < RISE.length - 2 && t > RISE[i + 1][0]) i++; const [a, A] = RISE[i], [b, B] = RISE[i + 1], k = ease((t - a) / (b - a)); return Object.fromEntries(AXES.map(q => [q, mix(A[q], B[q], k)])); };

export class Stupor {
  // onfall(), onsleep(), onwake(): what the rest of the house does when they go over, when it gets dark, and when somebody is on their feet again. box(): where the machine's voice goes in. calm: whether nothing may sway
  constructor({sound, calm, onfall, onsleep, onwake, box}) { Object.assign(this, {sound, calm, onfall, onsleep, onwake, box}); this.head = {...NONE}; this.phase = ''; this.t = 0; this.mugs = 0; this.lush = 0; this.since = 0; this.lids = 0; this.dark = 0; this.time = R(100); this.wait = 0; this.speed = {...NONE}; this.notes = []; this.cut = this.cut2 = 0; this.woken = false; }
  get out() { return this.phase !== ''; }
  // mugs: how many have gone down by now. free: whether they stand there with empty hands
  step(dt, mugs, free) {
    this.time += dt; if (mugs > this.mugs) this.since = 0; else this.since += dt; this.mugs = mugs; const sober = 1 - ease((this.since - 75) / 240), goal = this.phase === 'rise' ? .55 * (1 - ease((this.t - 1) / 9)) : min(1.05, mugs / ENOUGH) * sober; this.lush += (goal - this.lush) * (1 - exp(-dt / (goal > this.lush ? 2.6 : 1.6)));
    if (!this.phase) { this.sway(dt); this.wait = mugs > ENOUGH - .06 && free ? this.wait + dt : 0; if (this.wait > 1.5) this.go('fall'); } else { this.t += dt; this[this.phase](dt); }
  }
  go(phase) { this.phase = phase; this.t = 0; this.beat = 0; if (phase === 'fall') { this.a = .05; this.v = .20; this.from = {...this.head}; this.hit = 0; this.onfall(); } }
  past(x, dt) { return this.t >= x && this.t - dt < x; }

  // ---- upright, more or less. Slow waves that never meet twice in the same way
  sway() {
    const h = this.head, t = this.time, d = this.lush, a = this.calm.matches ? 0 : max(0, d - .06) ** 1.3 * 1.06, w = (f, p) => sin(t * f + p);
    h.roll = a * (.115 * w(.52, 0) + .050 * w(.93, 1.1) + .020 * w(1.71, 2)); h.yaw = a * (.050 * w(.41, 2) + .028 * w(.79, .4)); h.pitch = a * (.034 * w(.63, .5) + .018 * w(1.27, 1.9)); h.x = a * (.115 * w(.47, .7) + .045 * w(1.08, 2.6)); h.z = a * .060 * w(.37, 1.3); h.y = -a * (.020 + .016 * w(.94, 0));
  }
  // ---- and over. A pole of a man's length that stands on its foot, with the knees going at the same time
  fall(dt) {
    const h = this.head, t = this.t; if (this.calm.matches) { this.lids = 0; this.dark = ease(t / 1.6); if (t > 2.2) this.sink(); return; }
    if (!this.hit) { const n = 4; for (let i = 0; i < n; i++) { const L = mix(1.45, 1.18, ease((t - .3) / 1.1)); this.v += 9.81 * 1.18 / L * sin(this.a) * dt / n; this.a += this.v * dt / n; this.L = L; } const k = ease(t / .7); h.x = this.from.x * (1 - k) - this.L * sin(this.a); h.y = max(.115, this.L * cos(this.a)) - 1.45 + this.from.y * (1 - k); h.roll = mix(this.from.roll, this.a * .94, k); h.pitch = mix(this.from.pitch, -.10 * sin(this.a) + .05 * sin(t * 5), k); h.yaw = mix(this.from.yaw, -.16 * this.a, k); h.z = mix(this.from.z, .16 * sin(this.a), k);
      if (this.past(.35, dt)) this.sound.creak?.(.05, null, 150); if (this.L * cos(this.a) < .115) { this.hit = t; this.v0 = this.v; this.thud(1.6); } return; }
    // the floor is hard, and the head comes up from it once more
    const s = t - this.hit, up = .055 * exp(-s * 5.5) * abs(sin(s * 11)); h.y = .115 + up - 1.45; h.roll = 1.43 + .10 * exp(-s * 4) * cos(s * 11) - .05 * ease(s / 1.6); h.pitch = -.10 + .05 * exp(-s * 3) * sin(s * 13); h.x += exp(-s * 6) * dt * -.20; h.yaw += dt * .010;
    this.lids = max(0, s < .75 ? ease((s - .15) / .22) * (1 - ease((s - .42) / .3)) : s < 1.65 ? .30 + .70 * ease((s - 1.12) / .20) * (1 - ease((s - 1.40) / .25)) : .30 + .70 * ease((s - 1.75) / .85)); this.dark = ease((s - 2.1) / .5); if (s > 2.8) this.sink();
  }
  sink() { this.go('night'); this.lids = 1; this.dark = 1; this.onsleep(); this.lullaby(); this.cut = LONG + 5.4; } // the song is over, and somebody goes on
  // ---- dark. A key or a finger, and the night is over sooner
  hurry() { if (this.phase === 'night' && this.t > 1.5 && this.t < this.cut) { this.cut = this.t; this.hush(); } }
  night(dt) {
    if (this.t < this.cut) { for (let i = 0; i < 9; i++) { const x = 3.6 + i * 4.05; if (x < this.cut - 2.2 && this.past(x, dt)) this.snore(min(.68, .38 + i * .15), i); } return; }
    if (this.past(this.cut, dt) || !this.woken) { this.woken = true; this.snort(); this.hush(); this.cut2 = this.cut + 1.25; } // somebody has taken hold of them
    if (this.past(this.cut2, dt)) this.thrown(); if (this.t > this.cut2 + 1.9) { this.woken = false; this.go('rise'); this.mugs = 0; this.lush = .62; this.since = 0; Object.assign(this.head, this.calm.matches ? NONE : RISE[0][1]); this.speed = {...NONE}; }
  }
  // ---- outside. The body goes where RISE says, the head hangs on it by a neck, and breath and effort go through both
  rise(dt) {
    const t = this.t, h = this.head, v = this.speed, still = this.calm.matches; this.dark = 1 - ease((t - .1) / 1.5); this.lids = still ? 0 : max(1 - ease((t - .35) / 1.6), .9 * ease((t - 2.30) / .12) * (1 - ease((t - 2.45) / .22)), .8 * ease((t - 3.30) / .10) * (1 - ease((t - 3.42) / .18)), .7 * ease((t - 6.15) / .09) * (1 - ease((t - 6.25) / .15)));
    if (!still) { const to = at(t), work = ease(t / .8) * (1 - ease((t - 5) / 3.4)), T_ = this.time, stiff = {x: 6.2, y: 7.5, z: 6.2, yaw: 5.2, pitch: 6.4, roll: 5.0}, n = max(1, Math.ceil(dt * 120)), q = dt / n;
      to.y += .0045 * sin(T_ * 2.1) * work; to.pitch += work * (.010 * sin(T_ * 2.1 + .8) + .006 * sin(T_ * 5.3)); to.roll += work * (.011 * sin(T_ * 1.3) + .004 * sin(T_ * 6.1 + 2)); to.yaw += work * (.012 * sin(T_ * .9 + 1) + .004 * sin(T_ * 4.7)); to.x += work * (.008 * sin(T_ * 1.1 + 2) + .0018 * sin(T_ * 7.9));
      for (let i = 0; i < n; i++) for (const k of AXES) { const w = stiff[k], lag = k === 'pitch' ? -.050 * v.y : k === 'roll' ? .10 * v.x : 0; /* what the neck does when the body is moved */ v[k] += ((to[k] + lag - h[k]) * w * w - 2 * .78 * w * v[k]) * q; h[k] += v[k] * q; } }
    if (this.past(.9, dt)) this.groan(.8, .82); if (this.past(3.35, dt)) { this.sound.cloth?.(); this.groan(.55, .95); } for (const [x, f] of [[4.15, 96], [5.15, 104], [6.0, 100]]) if (this.past(x, dt)) { this.sound.knock?.(.045, f); this.sound.hiss?.(.018, .10, {f: 700, Q: .5, a: .02}); this.sound.creak?.(.018, null, 170); }
    if (this.past(still ? 1.7 : 6.9, dt)) this.onwake(); if (t > (still ? 2 : 9)) { this.phase = ''; Object.assign(h, NONE); this.dark = this.lids = 0; }
  }

  // ---- what there is to hear
  // the floor, all of it at once: boards, then what was in the pockets, then every glass on the shelves
  thud(k) { const s = this.sound; if (!s.on) return; s.tone(58, .62 * k, .26, {bend: .55, a: .004}); s.tone(96, .34 * k, .12, {bend: .6, at: .012}); s.hiss(.26 * k, .10, {f: 240, Q: .6, a: .002}); s.hiss(.05 * k, .22, {f: 1300, Q: .5, a: .01, at: .03}); s.tone(74, .26 * k, .14, {bend: .6, at: .17}); s.hiss(.09 * k, .07, {f: 330, Q: .7, at: .17}); for (let i = 0; i < 5; i++) s.clink?.(R(1.6, .9), R(.07, .02), s.room, R(.22, .04)); }
  thrown() { const s = this.sound; if (!s.on) return; s.hiss(.05, .30, {f: 500, Q: .5, a: .14, bend: 1.5}); setTimeout(() => { this.thud(2.2); s.tone(150, .55, .11, {bend: .5, a: .002}); s.tone(215, .22, .06, {bend: .55, a: .002}); s.hiss(.34, .09, {f: 430, Q: .6, a: .002}); s.tone(132, .30, .09, {bend: .55, at: .21}); s.hiss(.16, .08, {f: 380, Q: .6, at: .21}); /* one also has to hear it out of a small loudspeaker */ s.hiss(.05, .5, {f: 2600, Q: .4, a: .02, bend: .5}); s.tone(46, .5, .34, {bend: .6}); s.knock(.10, 120, .34); s.knock(.06, 140, .52); for (let i = 0; i < 3; i++) setTimeout(() => s.creak(.045 - i * .012, s.room, 190 + i * 25), 700 + i * 520); }, 260); }
  // The machine's own two voices, through its own cone and its own box
  lullaby() {
    const s = this.sound, c = s.ctx; if (!s.on || !s.level) return; const out = c.createGain(), soft = c.createBiquadFilter(), to = this.box?.() || s.room; soft.type = 'lowpass'; soft.frequency.value = 3000; out.gain.value = this.box?.() ? .50 : .22; soft.connect(out); out.connect(to); this.song = out; let t = c.currentTime + FIRST, beat = 0; const all = SONG.reduce((n, q) => n + q[0], 0), slow = b => BEAT * (1 + .30 * ease((b - all + 5) / 5));
    const play = (m, at, long, v, type) => { const o = c.createOscillator(), g = c.createGain(); o.type = type; o.frequency.value = 440 * 2 ** ((m - 69) / 12); g.gain.setValueAtTime(0, at); g.gain.linearRampToValueAtTime(v, at + .012); g.gain.exponentialRampToValueAtTime(v * .30, at + long * .92); g.gain.linearRampToValueAtTime(0, at + long); o.connect(g); g.connect(soft); o.start(at); o.stop(at + long + .02); this.notes.push(o); };
    const times = []; { let b = 0, q = t; for (; b <= all + 3; b += .5) { times.push(q); q += .5 * slow(b); } } const when = b => times[Math.round(b * 2)]; for (const [long, m] of SONG) { play(m, when(beat), (when(beat + long) - when(beat)) * .96, .20, 'square'); beat += long; }
    UNDER.forEach((m, bar) => { const b = 1 + bar * 3, [x, y] = m === 48 ? [64, 67] : [62, 65]; play(m + 12, when(b), .8, .13, 'triangle'); if (bar < 7) { play(x, when(b + 1), .42, .045, 'square'); play(y, when(b + 2), .42, .045, 'square'); } });
  }
  hush() { if (this.song) { this.song.gain.setTargetAtTime(0, this.sound.ctx.currentTime, .05); const n = this.notes; setTimeout(() => n.forEach(o => { try { o.stop(); } catch {} }), 400); this.notes = []; this.song = null; } }
  // In: the palate flaps some thirty times a second in a draught. Out: only the draught, through the lips
  snore(k, i = 0) { const s = this.sound, c = s.ctx; if (!s.on) return; const t = c.currentTime, long = R(1.45, 1.2), f = R(36, 29); this.rasp(t, long, f, k); s.hiss(.070 * k, 1.25, {at: long + .42, f: 620, Q: .9, a: .30, bend: .7}); if (i % 2) s.tone(R(980, 860), .0045 * k, .75, {at: long + .72, a: .25, bend: .86}); }
  rasp(t, long, f, k) {
    const s = this.sound, c = s.ctx, n = c.createBufferSource(), o = c.createOscillator(), flap = c.createGain(), depth = c.createGain(), g = c.createGain(), a = c.createBiquadFilter(), b = c.createBiquadFilter(), sum = c.createGain(); n.buffer = s.brown; n.loop = true; o.type = 'sawtooth'; o.frequency.setValueAtTime(f * .86, t); o.frequency.linearRampToValueAtTime(f * 1.12, t + long * .55); o.frequency.linearRampToValueAtTime(f * .80, t + long); flap.gain.value = .25; depth.gain.value = .9; o.connect(depth); depth.connect(flap.gain); a.type = b.type = 'bandpass'; a.frequency.setValueAtTime(230, t); a.frequency.linearRampToValueAtTime(330, t + long * .6); a.Q.value = 2.2; b.frequency.value = 1050; b.Q.value = 2.6;
    n.connect(flap); flap.connect(a); flap.connect(b); a.connect(sum); b.connect(sum); sum.connect(g); g.connect(s.hands); g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(3.0 * k, t + long * .45); g.gain.linearRampToValueAtTime(2.5 * k, t + long * .85); g.gain.linearRampToValueAtTime(0, t + long); n.start(t, R(3)); o.start(t); n.stop(t + long + .05); o.stop(t + long + .05); }
  snort() { if (this.sound.on) this.rasp(this.sound.ctx.currentTime, .34, 44, .7); }
  groan(v, rate) { const s = this.sound, b = s.folk?.said.get('4ah') || s.folk?.said.get('4hm'); if (!s.on || !b) return; const n = s.ctx.createBufferSource(), g = s.ctx.createGain(); n.buffer = b; n.playbackRate.value = rate; g.gain.value = .22 * v; n.connect(g); g.connect(s.hands); n.start(); }
}

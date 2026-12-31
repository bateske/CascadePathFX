// Whoever plays along with the machine, before a trip begins, has an audience. This is where the three meet:
// the one who listens (songs.js), those who throw (tips.js) and the voices behind (sound.js, crowd.js).
import {Band, FINGERS} from './songs.js';
import {Tips, GUESTS} from './tips.js';
import {Sheets} from './sheets.js';
import {Cards} from './cards.js';
import {get} from './larder.js';
import {Vector3} from './vendor/three.js';

export class Encore {
  // hands: everything a hand can move. ready(): whether somebody stands at the machine and nothing lies in between
  constructor(S, eye, hands, sound, ready) {
    this.S = S; this.eye = eye; this.hands = hands; this.gold = S.U.uGold.value; this.sound = sound; this.ready = ready; this.tips = new Tips(S, hands, sound); sound.seats = GUESTS.map(g => [g.x, g.y - 1.45, g.z - 2.05]); this.band = null; this.down = new Map(); this.idle = 99; /* since a key was last heard: the eye goes by it (attend in main.js) */
    hands.onkey = (m, id) => { this.idle = 0; const n = this.band?.key(m); this.tips.jolt(hands.keyAt(id)); if (n) this.tips.light(id, hands.keyAt(id), n); };
    window.cabinet.piano = (e, down) => this.finger(e, down); addEventListener('blur', () => this.up());
  }
  async load() { const songs = await get('songs.json', 'json'); this.band = new Band(songs, (what, ...a) => this[what]?.(...a)); this.sheets = this.hands.sheets = new Sheets(this.S, this.eye, this.band, this.sound, this.tips); this.sheets.gilded = () => this.gild(); this.sheets.busy = () => !this.ready(); this.cards = this.hands.cards = new Cards(this.S, this.eye, this.sound, this.tips); this.tips.post = this.cards.body; this.cards.busy = () => !this.ready() || this.sheets.out || this.hands.taken(); if (this.band.gold) this.gold.x = 9; this.places(); await Promise.all([this.sheets.ready, this.cards.ready]); }
  // the row under the numbers, and the numbers. A trip is stopped with P, so there P is no note
  finger(e, down) {
    if (!down) { const m = this.down.get(e.code); if (m === undefined) return false; this.down.delete(e.code); this.hands.strike(m, false); return true; }
    const m = FINGERS[e.code]; if (m === undefined || !this.ready() || e.target.closest?.('input, textarea, dialog') || e.code === 'KeyP' && !this.band?.open) return false; if (!e.repeat && !this.down.has(e.code)) { this.down.set(e.code, m); this.hands.strike(m, true); } return true;
  }
  up() { for (const m of this.down.values()) this.hands.strike(m, false); this.down.clear(); }
  // ---- what the listener says
  coins(n) { const who = [0, 1, 2, 3], loud = new Set(); for (let i = n === 4 ? 2 + (Math.random() < .5) : n === 3 ? 1 + (Math.random() < .5) : 0; i > 0; i--) loud.add(who.splice(Math.floor(Math.random() * Math.min(n, who.length)), 1)[0]); this.tips.throw(n, (g, i) => this.sound.please(g, loud.has(i) ? 1 : 0, Math.random() * .30)); }
  end(e) { // all of them say something, and as many as there are stars put their hands together, once
    const all = [0, 1, 2, 3, 4].sort(() => Math.random() - .5); let t = .35; const wild = e.stars === 5 ? 2 : 0; /* all but nothing went wrong: two of them cannot keep it to themselves */ for (const [i, g] of all.entries()) { this.sound.please(g, i < wild ? 3 : 2, t); t += .10 + Math.random() * .36; } const hands = all.slice().sort(() => Math.random() - .5).slice(0, e.stars); t = .9; for (const g of hands) { this.sound.applaud(g, t); t += .06 + Math.random() * .42; } this.sheets?.earned(e); this.last = e;
  }
  // Every song there is, and none of them with less than five stars: now something happens that nobody in here has an explanation for
  gild() { this.sound.gild(); this.turning = 0; this.due = this.from = this.over = 0; for (let g = 0; g < 5; g++) this.sound.please(g, 3, 1.6 + g * .28 + Math.random() * .2); }
  // Where the lump of gold can be seen, in the order in which the gold gets there (round_ in glsl.js): place and way out
  async places() {
    if (this.seen) return; this.seen = []; const all = [], rest = () => new Promise(r => setTimeout(r, 12)); let k = 0;
    for (const {P, I, k: K, low, when} of this.S.skin) if (when === 'gold') for (let t = 0; t < I.length; t += 3) {
      if (++k % 3000 === 0) await rest(); const i = I[t] * 4, j = I[t + 1] * 4, l = I[t + 2] * 4, ux = P[j] - P[i], uy = P[j + 1] - P[i + 1], uz = P[j + 2] - P[i + 2], vx = P[l] - P[i], vy = P[l + 1] - P[i + 1], vz = P[l + 2] - P[i + 2], nx = uy * vz - uz * vy, ny = uz * vx - ux * vz, nz = ux * vy - uy * vx, s = Math.hypot(nx, ny, nz), x = low[0] + (P[i] + P[j] + P[l]) / 3 / K, y = low[1] + (P[i + 1] + P[j + 1] + P[l + 1]) / 3 / K, z = low[2] + (P[i + 2] + P[j + 2] + P[l + 2]) / 3 / K;
      if (nz > -.1 * s && z > -.25 && Math.random() < s / K / K * 9e3) all.push({p: [x, y, z], n: [nx / s, ny / s, nz / s], far: Math.hypot(x, (y - 1.34) * .8, (z - .06) * .8)}); }
    this.seen = all.sort((a, b) => a.far - b.far);
  }
  // a fleck of light that stays where it is, a spark that flies off, and gold dust that sinks to the floor
  fleck(s, size) { this.tips.spark(new Vector3(...s.p), new Vector3(...s.n).multiplyScalar(.012), .14 + Math.random() ** 2 * .7, size, Math.random() < .45 ? [1, .84, .55] : [1, .62, .20], {still: true, lum: 11}); }
  fly(s, k) { const v = new Vector3(...s.n).multiplyScalar((.25 + Math.random() ** 2 * 2.6) * k).add(new Vector3((Math.random() - .5) * 1.3, Math.random() * 1.5 - .2, (Math.random() - .2) * .9).multiplyScalar(k)); this.tips.spark(new Vector3(...s.p), v, .6 + Math.random() * 1.7, .0050 + Math.random() ** 3 * .0170, [1, .55, .14], {lum: 17}); }
  dust(s) { this.tips.spark(new Vector3(...s.p), new Vector3((Math.random() - .5) * .30, .05 + Math.random() * .4, .05 + Math.random() * .40), 1.6 + Math.random() * 2.4, .0036 + Math.random() * .0040, [1, .60, .18], {fall: .60, lum: 14}); }
  turn(dt) {
    this.turning += dt; const all = this.seen, any = () => all[Math.floor(Math.random() * all.length)], big = () => .022 + Math.random() ** 3 * .125, often = (n, f) => { this.due += n * dt; while (this.due > 1) { this.due--; f(); } };
    if (!this.over) {
      const r = this.gold.x = Math.max(.001, this.turning ** 1.25 * .25); let upto = this.from; while (upto < all.length && all[upto].far < r - .01) upto++;
      const edge = all.slice(Math.max(0, upto - 260), upto), at = () => edge[Math.floor(Math.random() * edge.length)], wide = Math.min(1, r / .8); this.from = upto; this.shine = Math.min(1, this.turning / .7) * (.75 + .25 * Math.sin(this.turning * 21) * Math.sin(this.turning * 7.3));
      if (edge.length) often(260 + 760 * wide, () => { const k = Math.random(); if (k < .36) this.fleck(at(), big()); else if (k < .80) this.fly(at(), .55 + .45 * wide); else this.dust(at()); }); if (upto > 40) often(70 * wide, () => this.fleck(all[Math.floor(Math.random() * upto)], big() * .8)); // and what has turned already does not lie still
      if (upto >= all.length) { this.gold.x = 9; this.over = this.turning; this.shine = 1.7; for (let i = 0; i < 700; i++) this.fly(any(), 1.3); for (let i = 0; i < 110; i++) this.fleck(any(), big() * 1.4); } return;
    }
    // it is done. For a while the light cannot leave it alone
    const t = this.turning - this.over, calm = Math.max(0, 1 - t / 7); this.shine = 1.7 * Math.exp(-t * 1.7); often(110 * calm * calm, () => { this.fleck(any(), big()); if (Math.random() < .3) this.dust(any()); }); if (!calm) { this.turning = null; this.shine = 0; }
  }
  step(dt, time, z) {
    this.idle += dt;
    if (this.band && z < 2.5) { const m = this.ready() ? window.cabinet.music(this.band.sizes) : undefined; if (m !== undefined) this.band.step(dt, m); } this.tips.step(dt, time); this.sheets?.step(dt, time, this.hands.mx, this.hands.my); this.cards?.step(dt, time, this.hands.mx, this.hands.my); if (this.turning != null) { this.turn(dt); if (this.shine > .01) this.S.U.uBlaze.value.set(0, 1.22, .62, .34 * this.shine); } // and the whole room is lit by it
  }
}

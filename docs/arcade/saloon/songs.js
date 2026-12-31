// Nobody says so, but the piano knows the songs of the machine. While its title stands on the screen, or its
// songbook lies open, whoever plays along is listened to: in any octave, with a little patience, and in any
// company of other notes that belong to the chord. Once a trip has begun nobody listens any more.
const RATE = 8000, EARLY = .19, LATE = .21, APART = .235, sat = x => Math.max(0, Math.min(1, x));
export const STARS = [.25, .45, .62, .78, .90]; // how much of a song earns one, two ... five
const KEEP = 'saloon-songs';
// Stars and trips are kept in this browser. Ask it, once there is something to lose, not to throw them out when it runs short of room.
// It decides by itself and says nothing; only Firefox would put the question to the player, so there it is left alone.
let asked = false; export const stay = () => { if (asked || /firefox/i.test(navigator.userAgent)) return; asked = true; try { navigator.storage?.persist?.().catch(() => {}); } catch {} };

// When every note is heard, in samples, and which of them count. A hornpipe has ten notes a second, and nobody asks for
// all of them: of two that follow each other too closely only the one on the stronger beat is wanted, and the other is a gift.
export function chart(s) {
  const tick = s.size / s.ticks, notes = s.notes.map(([t, long, m]) => ({t, long, m, at: tick * (t + s.pickup + (t % 2 ? s.swing : 0)) % s.size, must: false, chord: s.chords[Math.floor(t / s.meter)]})).sort((a, b) => a.at - b.at);
  const beat = n => (n.t % s.meter === 0 ? 4 : n.t % 4 === 0 ? 3 : n.t % 2 === 0 ? 2 : 1) + Math.min(n.long, 8) * .11, apart = (a, b) => { const d = Math.abs(a.at - b.at); return Math.min(d, s.size - d); };
  for (const n of notes.slice().sort((a, b) => beat(b) - beat(a) || a.at - b.at)) n.must = !notes.some(o => o.must && apart(o, n) < APART * RATE);
  const many = notes.filter(n => n.must).length, step = [Math.max(5, Math.min(8, many * .28)), Math.max(8, Math.min(18, many * .5)), Math.max(12, Math.min(30, many * .75))].map(Math.round); return {...s, score: s.notes, notes, many, step};
}

export class Band {
  // say(what, ...): hit (which key, how many times it counts), coins (how many), end (what became of the song)
  constructor(songs, say = () => {}) { this.songs = songs.map(chart); this.sizes = songs.map(s => s.size); this.say = say; this.song = -1; this.open = false; this.clock = 0; this.turn = 0; this.gone = 0; this.lag = .09; this.out = 0; this.book = this.read(); this.clear(); }
  read() { try { const b = JSON.parse(localStorage.getItem(KEEP) || '{}'), out = {}; for (const [k, v] of Object.entries(b)) if (this.songs[k] && v?.stars > 0) out[k] = {stars: Math.min(5, v.stars | 0), cents: Math.max(0, v.cents | 0), at: v.at || 0}; return out; } catch { return {}; } }
  keep() { try { localStorage.setItem(KEEP, JSON.stringify(this.book)); stay(); } catch {} }
  get gold() { return this.songs.every((_, i) => this.book[i]?.stars === 5); }
  clear() { this.chain = 0; this.mult = 1; this.slips = 0; this.good = 0; this.paid = 0; this.idle = 9; this.hits = new Set(); this.fresh(); }
  fresh() { this.run = {hit: 0, gift: 0, stray: 0, cents: 0, first: false, last: false}; }
  get now() { return this.turn * this.sizes[this.song] + this.clock - this.lag * RATE; } // what is heard at this moment
  // the first note that has not passed yet, counted since the tune began
  aim() { const s = this.songs[this.song], n = this.now, turn = Math.floor(n / s.size), at = n - turn * s.size; let i = s.notes.findIndex(o => o.at >= at - LATE * RATE); if (i < 0) i = s.notes.length; this.next = turn * s.notes.length + i; }
  note(i) { const s = this.songs[this.song], k = s.notes.length, turn = Math.floor(i / k), n = s.notes[i - turn * k]; return {n, i: i - turn * k, turn, at: turn * s.size + n.at}; }

  // m: what the machine says of its music: which tune, how far, and whether a trip is on
  step(dt, m) {
    this.idle += dt; if (!m) { if (++this.gone > 40 && this.song >= 0) { this.song = -1; this.open = false; this.clear(); } return; } this.gone = 0; const last = this.songs.length - 1, new_ = m.song !== this.song;
    if (new_) { // the songbook is reached from the title only, and is leafed through page by page
      const was = this.song; this.open = m.song === 0 ? m.trip !== 0 : this.open && m.trip !== 0 && (was > 0 || was === 0 && (m.song === 1 || m.song === last)); this.song = m.song; this.turn = 0; this.clock = m.at; this.clear();
    } else if (m.song === 0) { const o = m.trip !== 0; if (o !== this.open) { this.open = o; this.clear(); } }
    const lag = .024 + m.late + this.out * .5; this.lag += (lag - this.lag) * Math.min(1, dt * (new_ ? 1e3 : 2)); const n = m.size; this.clock += dt * RATE; if (this.clock >= n) { this.clock -= n; this.turn++; }
    let off = m.at - this.clock; if (off > n / 2) off -= n; if (off < -n / 2) off += n; if (Math.abs(off) > 1500) { this.clock = m.at; this.turn = 0; this.clear(); this.aim(); return; } this.clock += off * Math.min(1, dt * 2.5); if (this.clock >= n) { this.clock -= n; this.turn++; } else if (this.clock < 0) { this.clock += n; this.turn--; }
    if (new_) { this.aim(); return; } if (!this.open) return; const now = this.now;
    for (let guard = 0; guard < 40; guard++) { const o = this.note(this.next); if (o.at + LATE * RATE > now) break; if (o.n.must && !this.hits.has(this.next)) this.slip(); this.hits.delete(this.next - 200); this.next++; if (o.i === this.songs[this.song].notes.length - 1) this.finish(); }
  }
  // one mistake costs a third of what one has going, two in a row all of it
  slip() { if (this.idle > 3.5) { this.chain = 0; this.mult = 1; this.paid = 0; return; } this.good = 0; this.chain = ++this.slips > 1 ? 0 : Math.floor(this.chain * .67); this.rate(); }
  rate() { const s = this.songs[this.song].step; this.mult = this.chain >= s[2] ? 4 : this.chain >= s[1] ? 3 : this.chain >= s[0] ? 2 : 1; if (this.mult === 1) this.paid = 0; }
  // A key goes down. Tells whether that was a note of the song.
  key(m) {
    if (this.song < 0 || !this.open) return 0; const now = this.now, s = this.songs[this.song], pc = m % 12; let best = null, near = 1e9, known = false;
    for (let i = this.next - 3; i < this.next + 9; i++) { if (i < 0 && this.turn === 0) continue; const o = this.note(i), d = o.at - now; if (d > EARLY * RATE) break; if (d < -LATE * RATE) continue; if (o.n.chord.includes(pc)) known = true; if (o.n.m % 12 !== pc) continue; known = true; if (this.hits.has(i)) continue; const far = Math.abs(d) - (o.n.must ? 500 : 0); if (far < near) { near = far; best = {...o, i}; } }
    if (!best) { const at = (now % s.size + s.size) % s.size, t = Math.floor((at / (s.size / s.ticks) - s.pickup + s.ticks) % s.ticks / s.meter); if (known || s.chords[t]?.includes(pc)) return 0; this.run.stray++; if (this.idle < 3.5) this.slip(); return 0; } // what belongs to the chord does no harm
    this.hits.add(best.i); const r = this.run, k = best.n.at / s.size; this.idle = 0; best.n.must ? r.hit++ : r.gift++; if (k < .30) r.first = true; if (k > .68) r.last = true; if (++this.good > 3) this.slips = 0; this.chain++; const was = this.mult; this.rate(); if (this.mult < was) this.mult = was; r.cents += this.mult;
    if (this.mult > 1 && (this.mult > this.paid || this.mult === 4 && this.chain - this.at >= 16)) { this.paid = this.mult; this.at = this.chain; this.say('coins', this.mult); } this.say('hit', m, this.mult); return this.mult;
  }
  // The last note has been heard. Whoever played from the first verse to the last gets what is due.
  finish() {
    const s = this.songs[this.song], r = this.run, missed = s.many - r.hit, share = sat((r.hit + Math.min(missed, r.gift) * .5 - Math.max(0, r.stray - s.many * .4) * .5) / s.many), stars = STARS.filter(x => share >= x).length; this.share = share; this.fresh(); if (!r.first || !r.last || !stars) return;
    const had = this.book[this.song], first = !had, better = stars > (had?.stars || 0), was = this.gold; this.book[this.song] = {stars: Math.max(stars, had?.stars || 0), cents: Math.max(r.cents, had?.cents || 0), at: had?.at || Date.now()}; this.keep();
    this.say('end', {song: this.song, stars, share, cents: r.cents, first, better, all: this.gold && !was});
  }
}

// ---- the piano on the keyboard: the row under the numbers is white from the middle C on, and the numbers are black
export const FINGERS = {KeyQ: 60, Digit2: 61, KeyW: 62, Digit3: 63, KeyE: 64, KeyR: 65, Digit5: 66, KeyT: 67, Digit6: 68, KeyY: 69, Digit7: 70, KeyU: 71, KeyI: 72, Digit9: 73, KeyO: 74, Digit0: 75, KeyP: 76, BracketLeft: 77, Equal: 78, BracketRight: 79, Backspace: 80, Backslash: 81};

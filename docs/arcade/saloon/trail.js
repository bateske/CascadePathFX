// The sky over the wagon is the sky over the saloon, and the saloon knows it first.
//
// The game rolls its weather anew for every day on the trail, and a day is over in 4.6 seconds. Whoever only watched that
// would always come too late. But what will be rolled can be known (oracle.js), so the sky in here is on its way before
// theirs is, and has arrived when the day does. Nothing holds it back: no weather has to have stayed for a while, none has
// to come before another. It is only blended, over the days that lie next to one another.
//
// What strikes them all at once throws its shadow ahead as well. A tornado that is certain, or as likely as not, is a wind
// that gets up a quarter of a minute before it, and a sky the colour of a bruise. If they take another road it was only
// wind. If it comes, it comes at the very moment: into the picture, and into the room.
//
// The random sky somebody walked in upon is given up from the moment they come through the door, for a journey begins in
// spring, under a fair sky. Slowly at first, faster once they have touched the machine, faster still while they pack, and
// whatever is left of a winter by then is gone before the first day on the trail is over.
//
// The hours cannot follow the wagon's, so they follow its people. As long as they are rested it is day over
// the saloon, the longer they go without a camp the later it gets, and whoever drives them on past that walks
// in the dark until they are let sleep. Then the night passes, and it is morning: over them and in here.
import {stay} from './songs.js';
import {FAIR, HOT, RAIN, STORM, SNOW, COLD, TORNADO, BLIZZARD, wagon, foresee} from './oracle.js';
const CAMP = 4, DRIVE = 10, INCIDENT = 15, ENDING = 20, TITLE = 27, MENUS = [0, 27, 29, 30, 31, 32], OUTFIT = [1, 2, 3], TROUBLE = 2, FILM = 8; // pages, words and a film of the game
const PACE = 1 / 4.6, TICKS = 144, LAG = 1.25; // days in a second, how many ticks the game gives a day, and the seconds that the blending itself takes
const WARM = .44; // the hour at which the sun lies warmest on the boards
const LARAMIE = 5, NEAR = 15, SOON = 2.5; // the last place a tornado comes to; seconds ahead when the wind gets up, and when it has
// what the journal writes, and what one feels of it: how hard, how many seconds at least. The rivers, and a grave to dig
const STRIKES = {16: [.42, 6], 18: [.5, 9], 17: [.30, 5]};
const DOOR = 50, TOUCHED = 15, PACKING = 9, WAITING = 5, ROLLING = 1.6; // seconds until the sky in here is theirs: from the door on, and from each of the next steps
const FRESH = 42; // days a company in good health can go at a steady pace before it is wholly spent
const LATE = [[0, .13], [.32, .33], [.62, .48], [.82, .59], [1, .82]]; // how spent they are, and the hour that it is then
const hour = tired => { let i = 1; while (i < LATE.length - 1 && LATE[i][0] < tired) i++; const [a, p] = LATE[i - 1], [b, q] = LATE[i]; return p + (q - p) * Math.max(0, Math.min(1, (tired - a) / (b - a))); };
const smooth = x => { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); };

export class Trail {
  // wide: over how many days a sky comes and goes. 1 is as hard as the game itself has it
  constructor(day, wide = 1.6) { this.day = day; this.wide = Math.max(1, wide); this.last = null; this.on = false; this.idle = 0; this.tired = 0; this.dawn = 0; this.rate = 0; this.flow = 0; this.past = []; this.ahead = []; this.key = ''; this.eye = 0; this.show = null; this.home = false; this.spring = this.been = this.touched = false; }
  // Somebody is in the room and not on the trail yet. touched: they have had a hand on the machine
  enter(touched) {
    const day = this.day; if (day.hold || this.on || this.home || this.show) return; if (!this.been) { this.been = this.spring = true; day.year = .02; } if (!this.spring) return;
    const here = ['clear', 'after'].map(n => !day.ready || day.ready(n)).every(Boolean); if (!here && !day.led) return; // not before there is a spring to look at
    day.lead(this.lying([1, 0, 0, 0, 0, 0])); this.touched ||= touched; day.long = day.hurry = this.touched ? TOUCHED : DOOR;
  }
  // and now they are in the street again
  out() { this.leave(); if (this.spring) this.day.lead(null); this.been = this.spring = this.touched = false; this.day.hurry = 0; }
  // How much of the old sky may still be there, by the page that is open. Once it is gone the days blend as they always do
  press(page) {
    const day = this.day; if (!day.hurry) return; const a = day.asked; if (day.grip >= 1 && (day.pack < .01 && day.frost < .03 || a.snow + a.bright > .3)) { day.hurry = 0; return; }
    day.long = day.hurry = Math.min(day.hurry, OUTFIT.includes(page) ? PACKING : page === CAMP ? WAITING : ROLLING);
  }
  // l and j: the journal a moment ago and now. A day gained without a mile and with their strength back is a day of rest.
  tire(l, j) {
    const day = this.day, n = j.elapsed - l.elapsed; if (n > 0) { const slept = j.miles === l.miles && (j.health > l.health + .004 || j.health > .995);
      if (slept) { this.tired = 0; const now = day.hour - Math.floor(day.hour), next = Math.floor(day.hour) + 1; if (now > .30 && this.dawn < next) { this.dawn = next; day.haste = true; } } // in the morning there is nothing to sleep through
      else this.tired = Math.min(1.1, this.tired + n / FRESH * (1 + .4 * j.pace) * (1 + 1.3 * Math.max(0, .75 - j.health) / .75 + .25 * Math.min(2, j.sick))); }
    day.goal = this.dawn + hour(this.tired);
  }
  // They are in Oregon. Whatever the sky was doing over them, the sun is out now, and if it was night the morning came in a few seconds
  arrived() {
    const day = this.day; if (day.hold) return; if (!this.home) { const now = day.hour - Math.floor(day.hour); this.home = this.on = true; day.haste = false; day.rush = true; day.goal = Math.floor(day.hour) + (now > WARM + .05 ? 1 : 0) + WARM; this.last = null; this.idle = 0; }
    if (day.rage) { day.rage.held = false; day.rage.left = Math.min(day.rage.left, .1); } day.doom = 0; day.lead({clear: 1}, 5);
  }
  leave() { const day = this.day; this.home = false; if (day.rage) day.rage.held = false; day.doom = 0; if (!this.on) return; this.on = false; day.hurry = 0; day.lead(null); day.goal = null; day.haste = false; this.past = []; this.ahead = []; this.key = ''; }
  begin() { stay(); this.on = true; this.spring = false; this.day.hurry = PACKING; this.tired = 0; this.idle = 0; this.past = []; const day = this.day, now = day.hour - Math.floor(day.hour), late = now > .60; this.dawn = Math.floor(day.hour) + (late ? 1 : 0); day.haste = late; day.goal = this.dawn + hour(0); } // they set out in daylight

  // j: what the journal says now, or nothing while the game is paused or cannot be read
  step(dt, j) {
    const day = this.day; if (this.show) return this.act(dt); if (this.home) return this.arrived(); if (!j || day.hold) { this.rate *= Math.exp(-dt * 4); return; } const l = this.last, f = j.fate, was = l?.fate; this.last = j;
    // is anybody on the trail? The page that is open tells; without that, days that go by one at a time
    const back = l && (j.elapsed < l.elapsed || j.miles < l.miles), page = f ? f.mode : j.trip === 13 && l && j.elapsed === l.elapsed + 1 || this.on ? DRIVE : TITLE;
    if (back) { this.past = []; this.key = ''; this.tired = 0; } if (MENUS.includes(page)) { this.leave(); return; }
    const moved = !l || j.elapsed !== l.elapsed || j.miles !== l.miles || f && was && (f.hour !== was.hour || f.mode !== was.mode || f.row !== was.row); this.idle = moved ? 0 : this.idle + dt; if (this.idle > 300) { if (this.on) this.leave(); this.idle = 1e4; return; } // nobody plays any more: the days pass as they did before
    if (!this.on) { if (page > 20) return; this.begin(); }
    if (l && !back) { this.tire(l, j); if (j.elapsed > l.elapsed) this.past.unshift(l.sky); this.past.length = Math.min(this.past.length, 3); }
    // how fast the days go by
    const h = f ? f.hour / TICKS : .5, gone = l && was ? j.elapsed - l.elapsed + h - was.hour / TICKS : 0; this.rate += ((gone > 0 && gone < .5 ? gone / dt : 0) - this.rate) * (1 - Math.exp(-dt / .5)); this.flow += ((this.rate > .1 ? 1 : 0) - this.flow) * (1 - Math.exp(-dt / .8));
    // what is to come is reckoned again whenever something has changed that it depends on
    if (f) { const asks = page === DRIVE && f.word === TROUBLE || page === INCIDENT ? f.note : -1, key = [f.seed, j.elapsed, j.miles, page, asks, f.stretch > 0].join(); if (key !== this.key) { this.key = key; const w = wagon(f); if (OUTFIT.includes(page)) { w.stock = [6, 500, 100, 10, 2, 1, 1, 1]; w.left = 0; w.target = 0; } this.ahead = foresee(w, 18, asks); } } else this.ahead = [];
    this.struck(l, j, page); day.lead(this.skies(j.sky, h)); this.press(page); this.brew(h, j);
  }
  // Today's sky and those beside it, each by how near it is
  skies(sky, h) {
    const day = this.day, at = (h + LAG * Math.max(this.rate, 0)) * this.flow, wide = 1 + (this.wide - 1) * this.flow, near = x => { x = Math.abs(x) / wide; return x < 1 ? Math.cos(x * Math.PI / 2) ** 4 : 0; }, s = [0, 0, 0, 0, 0, 0]; s[sky] += near(at); this.past.forEach((k, i) => { s[k] += near(at + i + 1); });
    this.ahead.forEach((o, i) => { const m = near(i + 1 - at); if (m) { o.sky.forEach((p, k) => { s[k] += p * m; }); s[sky] += Math.max(0, 1 - o.sure) * m; } }); if (!this.ahead.length) s[sky] += near(1 - at) + near(2 - at) + near(3 - at); const sum = s.reduce((a, b) => a + b, 0) || 1;
    return this.lying(s.map(x => x / sum));
  }
  // On wet boards a fair day is a fresh one, and on snow a thaw. A cold one glitters where snow lies. s: how much of each of the game's six skies
  lying(s) {
    const day = this.day, wet = smooth((day.ground[0] - .25) / .5), white = smooth((day.ground[1] - .12) / .4), fair = s[FAIR], cold = s[COLD]; return {clear: fair * (1 - wet) * (1 - white), after: fair * wet * (1 - white), thaw: fair * white, dust: s[HOT], rain: s[RAIN], storm: s[STORM], snow: s[SNOW], cloud: cold * (1 - white), bright: cold * white};
  }
  // How much of what may come is already in the air. The nearer and the likelier, the more
  brew(h, j) {
    const day = this.day, pace = Math.max(PACE, this.rate), t = j.fate?.raw[87] ?? 99; let doom = 0, white = false; const more = (p, sec, w) => { const k = p * (1 - smooth((sec - SOON) / (NEAR - SOON))); if (k > doom) { doom = k; white = w; } };
    if (t < LARAMIE && j.sky === STORM) more(.5, 0, false); // today it might
    this.ahead.forEach((o, i) => { const sec = (i + 1 - h) / pace; if (o.note[TORNADO]) more(Math.min(1, .35 + o.note[TORNADO]), sec, false); if (o.note[BLIZZARD]) more(Math.min(.85, .3 + o.note[BLIZZARD]), sec, true); if (t < LARAMIE && o.sky[STORM]) more(.5 * o.sky[STORM], sec * 1.5, false); }); day.doom = doom; if (doom > .1 && !day.fury) day.white = white;
  }
  // The thing itself. It is said over the standing wagon, then there is a film of it, and it stays until they have answered
  struck(l, j, page) {
    const day = this.day, f = j.fate, r = day.rage, storm = f && (f.note === TORNADO || f.note === BLIZZARD) && (page === DRIVE && f.word === TROUBLE || page === INCIDENT); if (r?.held && !storm) r.held = false;
    if (storm) { const white = f.note === BLIZZARD, full = page === INCIDENT || f.film === FILM; day.blast(white ? .9 : full ? 1 : .8, white ? 9 : 6, white); if (day.rage) day.rage.held = this.idle < 90; }
    if (!l) return; const on = j.elapsed - l.elapsed; if (j.news && l.news && on >= 0 && on < 6 && j.news.join() !== l.news.join()) { const s = STRIKES[j.news[0]] || !f && {9: [1, 13], 11: [.9, 13, true]}[j.news[0]]; if (s) day.blast(...s); }
    if (j.sky === STORM && l.sky !== STORM) day.blast(.36, 3.5); else if (on > 0 && j.sky === RAIN && l.sky !== RAIN) day.blast(.14, 2); // a day of storm sends a gust ahead even where the sky stays as it is
  }
  // Only to be looked at: ?try=tornado or ?try=blizzard, a quarter of a minute of what is in the air and then the thing itself
  rehearse(what) { this.show = {t: 0, white: what === 'blizzard'}; }
  act(dt) { const s = this.show, day = this.day; s.t += dt; day.white = s.white; day.doom = s.t < NEAR + 2 ? smooth((s.t - 1) / (NEAR - SOON)) : 0; day.lead(s.white ? {snow: 1} : {storm: smooth((s.t - 8) / 6), cloud: 1 - smooth((s.t - 8) / 6)}, 9); if (s.t > NEAR && s.t < NEAR + 14) day.blast(s.white ? .9 : s.t < NEAR + 2 ? .8 : 1, 2, s.white); if (s.t > NEAR + 24) { this.show = null; day.doom = 0; this.on = true; this.leave(); } }
  // for whoever asks: what the next days bring, in words
  get said() { const S = ['fair', 'hot', 'rain', 'storm', 'snow', 'cold'], N = ['illness', 'broken wagon', 'thieves', 'lost ox', 'fire', 'berries', 'mud', 'a grave', 'TORNADO', 'bad water', 'BLIZZARD', 'neighbors']; return this.ahead.slice(0, 12).map((o, i) => { const k = o.sky.indexOf(Math.max(...o.sky)), n = o.note.indexOf(Math.max(...o.note)); return `${i + 1}: ${S[k]} ${Math.round(100 * o.sky[k])}%${o.note[n] > .02 ? ` (${N[n]} ${Math.round(100 * o.note[n])}%)` : ''}`; }); }
}

// Weather that does not stand still. A day has so much of every sky there is (ten of them), and what one sees is their
// mean: any of them may come or go at any time, and nothing jumps. Left to itself it wanders from one to the next. Which
// may follow which depends on the season then, so rain thins out into a cool wet sun and snow into a bright frost, but
// never into July. Once somebody is on the trail, that is where the sky takes its orders from (trail.js).

// Light is in one unit throughout: the sky as brightness, the sun as what falls on a board that faces it.
// air: haze inside, haze outside, how fast it thins upwards, halo round a lamp. air2: what a gust carries, wind, -, how low it creeps.
// kind: water on the panes, frost, fog, dust in the air. ground: wet, snow, dust. fall: what comes down.
// Where something falls there is no sun: it comes back when the last flake is down (mix). Over snow it is a cooler one, for
// much of what arrives has been in thin cloud or on the snow first.
// mist: how thick it lies in the valley that the side windows look upon. steam: how far the panes mist over from inside.
export const WEATHER = {
  clear: {steam: 0, mist: 0.045, pic: 'clear', sky: [.60, .84, 1.25], skyIn: [11, 8.2, 5.2], skyGain: [.42, .50, .56], sunOut: [19, 12.8, 7.0], sunIn: [17, 10.6, 5.0], haze: [1.1, .72, .40, .25], kind: [0, 0, 0, 0], ground: [0, 0, 0], viewGain: [.34, .25, .16], lamp: [6.4, 3.8, 1.8], expose: [.36, 1.35],
    air: [.0036, .006, .3, .5], air2: [.02, .12, 0, 1.2], glow: [.06, .040, .022], wind: [.5, -.15, .5], stock: {shadow: [.012, .0, -.008], light: [1.03, 1.0, .95], colour: 1.05}, lens: [.07, .030, .008, .5], fall: {}},
  cloud: {steam: 0.1, mist: 0.05, pic: 'clear', sky: [.66, .76, .92], skyIn: [4.8, 4.8, 4.8], skyGain: [.21, .23, .25], sunOut: [2.6, 2.0, 1.4], sunIn: [1.6, 1.15, .7], haze: [.50, .51, .52, .34], kind: [0, 0, .06, 0], ground: [0, 0, 0], viewGain: [.16, .145, .125], lamp: [6.8, 4.05, 1.95], expose: [.90, 1.4],
    air: [.0034, .007, .3, .5], air2: [.03, .15, 0, 1.4], glow: [.040, .034, .026], wind: [1.0, -.45, 1.0], stock: {shadow: [.002, .003, .006], light: [1.01, 1.0, .98], colour: 1.0}, lens: [.07, .015, .008, .5], fall: {}},
  dust: {steam: 0, mist: 0.01, pic: 'dust', sky: [.95, .70, .46], skyIn: [3.6, 2.1, 1.0], skyGain: [.26, .16, .07], sunOut: [8.5, 5.2, 2.6], sunIn: [11, 5.6, 2.0], haze: [.70, .47, .27, .70], kind: [0, 0, 0, .9], ground: [0, 0, 1], viewGain: [.30, .19, .095], lamp: [6.4, 3.6, 1.55], expose: [.62, 1.5],
    air: [.0060, .017, .22, .7], air2: [.30, .9, 0, 1.3], glow: [.07, .042, .020], wind: [2.6, -.9, 1.8], stock: {shadow: [.012, .003, -.008], light: [1.02, .99, .94], colour: 1.0}, lens: [.09, .020, .008, .55], fall: {dust: 1}},
  rain: {steam: 0.35, mist: 0.05, pic: 'rain', sky: [.44, .66, 1.12], skyIn: [1.3, 1.9, 3.0], skyGain: [.18, .19, .19], sunOut: [0, 0, 0], sunIn: [0, 0, 0], haze: [.16, .23, .36, .34], kind: [1, 0, .20, 0], ground: [1, 0, 0], viewGain: [.15, .20, .27], lamp: [9.6, 5.7, 2.65], expose: [1.42, 1.35],
    air: [.0020, .0022, .10, .9], air2: [.03, .25, 0, 1.6], glow: [.02, .02, .022], wind: [1.0, -.6, 1.0], stock: {shadow: [-.008, .004, .022], light: [1.0, 1.0, .98], colour: 1.02}, lens: [.08, .012, .008, .6], fall: {rain: 1}},
  storm: {steam: 0.41, mist: 0.045, pic: 'rain', sky: [.34, .50, .86], skyIn: [.82, 1.18, 1.86], skyGain: [.118, .126, .128], sunOut: [0, 0, 0], sunIn: [0, 0, 0], haze: [.11, .155, .25, .38], kind: [1, 0, .24, 0], ground: [1, 0, 0], viewGain: [.100, .134, .182], lamp: [9.8, 5.8, 2.65], expose: [1.66, 1.42], heavy: 1, storm: 1,
    air: [.0022, .0026, .10, .9], air2: [.05, .55, 0, 1.6], glow: [.018, .018, .021], wind: [2.2, -1.1, 1.75], stock: {shadow: [-.008, .004, .022], light: [1.0, 1.0, .98], colour: 1.0}, lens: [.08, .012, .008, .6], fall: {rain: 1}},
  after: {steam: 0.3, mist: 0.065, pic: 'rain', sky: [.62, .78, 1.02], skyIn: [4.6, 4.7, 4.9], skyGain: [.33, .35, .37], sunOut: [10, 6.7, 3.8], sunIn: [11.5, 7.2, 3.6], haze: [.60, .56, .52, .28], kind: [.05, 0, .12, 0], ground: [.8, 0, 0], viewGain: [.34, .33, .33], lamp: [7.0, 4.2, 2.0], expose: [.60, 1.35],
    air: [.0032, .008, .24, .6], air2: [.05, .15, 0, 1.8], glow: [.045, .034, .024], wind: [.5, -.3, .5], stock: {shadow: [.0, .003, .010], light: [1.02, 1.0, .97], colour: 1.06}, lens: [.08, .022, .008, .5], fall: {drip: 1}},
  fog: {steam: 0.72, mist: 0.08, pic: 'fog', sky: [.44, .50, .56], skyIn: [1.1, 1.25, 1.35], skyGain: [.085, .093, .10], sunOut: [.5, .45, .38], sunIn: [0, 0, 0], haze: [.34, .39, .42, .9], kind: [0, 0, 1, 0], ground: [.45, 0, 0], viewGain: [.125, .145, .155], lamp: [7.8, 4.5, 2.1], expose: [1.15, 1.7],
    air: [.0050, .017, .20, 1.2], air2: [.20, .10, 0, 1.5], glow: [.030, .031, .031], wind: [.35, -.5, .35], stock: {shadow: [.0, .006, .010], light: [1.01, 1.0, .97], colour: .96, toe: .004}, lens: [.12, .008, .008, .5], fall: {drip: 1}},
  snow: {steam: 0.1, mist: 0.045, pic: 'snow', sky: [.62, .73, .93], skyIn: [3.7, 4.2, 5.0], skyGain: [1.5, 1.5, 1.45], sunOut: [0, 0, 0], sunIn: [0, 0, 0], haze: [.42, .46, .56, .6], kind: [0, 1, .3, 0], ground: [0, 1, 0], viewGain: [.50, .56, .65], lamp: [7.4, 4.4, 2.1], expose: [.92, 1.4],
    air: [.0028, .010, .1, .8], air2: [.10, .18, 0, 2.2], glow: [.030, .028, .030], wind: [.7, -.45, .8], stock: {shadow: [-.004, .004, .016], light: [1.0, 1.0, 1.0], colour: 1.0}, lens: [.08, .012, .008, .45], fall: {snow: 1}},
  bright: {steam: 0, mist: 0.045, pic: 'snow', sky: [.54, .75, 1.10], skyIn: [6.0, 6.9, 8.3], skyGain: [1.75, 1.75, 1.7], sunOut: [13.4, 10.1, 7.0], sunIn: [14.2, 10.4, 6.9], haze: [.52, .56, .66, .22], kind: [0, .8, .05, 0], ground: [0, 1, 0], viewGain: [.62, .66, .73], lamp: [6.4, 3.8, 1.85], expose: [.46, 1.35],
    air: [.0032, .006, .2, .6], air2: [.05, .12, 0, 2.2], glow: [.045, .036, .028], wind: [.4, -.3, .4], stock: {shadow: [-.002, .003, .014], light: [1.01, 1.0, .99], colour: 1.03}, lens: [.08, .024, .008, .45], fall: {}},
  thaw: {steam: 0.55, mist: 0.065, pic: 'rain', sky: [.52, .66, .88], skyIn: [3.3, 3.5, 3.8], skyGain: [.28, .29, .30], sunOut: [4.4, 3.3, 2.4], sunIn: [4.9, 3.5, 2.3], haze: [.42, .45, .49, .42], kind: [.15, .1, .30, 0], ground: [.8, .3, 0], viewGain: [.38, .39, .40], lamp: [7.2, 4.3, 2.05], expose: [.82, 1.42],
    air: [.0030, .009, .2, .7], air2: [.08, .14, 0, 1.7], glow: [.036, .031, .027], wind: [.6, -.35, .6], stock: {shadow: [-.002, .004, .012], light: [1.0, 1.0, .99], colour: 1.0}, lens: [.08, .015, .008, .5], fall: {drip: 1}},
};
for (const [n, w] of Object.entries(WEATHER)) w.name = n;
// storm is only for the game to call: see trail.js
// The five pictures: how far each is turned, and which part of it the window looks upon.
export const PICTURE = {clear: {turn: .30, look: [.70, .46, 2]}, rain: {turn: .1, look: [.42, .46, 1.7]}, snow: {turn: 0, look: [.44, .42, 2.2]}, fog: {turn: 0, look: [.5, .5, 2]}, dust: {turn: .5, look: [.55, .60, 2]}};

// What may come next, and how likely that is in spring, summer, autumn and winter.
const NEXT = {
  clear: {cloud: [2, 1, 2, 2], dust: [0, 1.4, .3, 0]}, dust: {clear: [1, 2, 1, 1], cloud: [1, 1, 1, 1]},
  cloud: {clear: [1, 3, .6, .3], rain: [2, .8, 3, .3], fog: [.3, 0, 1, .6], snow: [0, 0, .3, 4]},
  rain: {after: [4, 4, 3, 1], fog: [.4, 0, 1, 1]}, storm: {rain: [2, 2, 2, 2], after: [2, 3, 1, 1]}, after: {rain: [1, .5, 2, .6], cloud: [1, 3, 1, 1.5], fog: [.3, 0, 1, .4]},
  fog: {after: [2, 2, 2, .3], cloud: [1, 1, 1, 1], snow: [0, 0, .2, 3]},
  snow: {bright: [3, 3, 3, 2], thaw: [2, 4, 0, 0]}, bright: {snow: [.3, 0, 1, 3], thaw: [3, 4, 1, .15]}, thaw: {after: [3, 3, 1, 1], rain: [1, .3, 1, .5], fog: [.5, 0, 1, 1]},
};
const HOME = {clear: 1.2, dust: 1.5, rain: 2.2, fog: 2.6, snow: 3.1}, SEASON = 560; // seconds from one season to the next
// gold, coral, rose, mauve, straw, ember
const DUSK = [[1, .50, .14], [1, .34, .17], [1, .42, .38], [.78, .50, .62], [.98, .70, .32], [1, .22, .06]];
const HILLS = {rain: 1, fog: .8};

// The hours. Everything above was painted in the last gold of an afternoon, and an hour is told by how it differs
// from that. The sun keeps its place, for all that it ever reaches was worked out once and for good; what changes is
// its strength and its colour, the sky, the lamps and how wide the eye is open. At night the moon stands there instead.
// Each hour holds for a while before it gives way to the next.
// Indoors the lamps would drown all of that, so by day they burn low and the windows give more than they would.
//   at, sun, sky, what the windows look upon, lamps, eye outside and inside in stops, colour of the evening, how much night, print, daylight indoors
const HOURS = [
  [0, [.05, .034, .03], [.26, .27, .36], [.26, .27, .38], 1.15, 1.5, -.15, .95, .42, [1, .985, 1.02], 1.5],
  [.085, [.62, .56, .60], [.66, .68, .80], [.72, .72, .84], .80, .55, .05, 1.05, 0, [1, .99, 1.01], 1.7],
  [.19, [.98, 1.14, 1.50], [.94, 1.0, 1.08], [1.02, 1.12, 1.36], .42, .02, .15, .42, 0, [.985, 1.0, 1.025], 2.3],
  [.33, [1.02, 1.30, 1.95], [1.04, 1.08, 1.10], [1.10, 1.28, 1.62], .34, -.06, .05, .10, 0, [.98, 1.0, 1.03], 2.7],
  [.48, [1, 1, 1], [1, 1, 1], [1, 1, 1], .90, 0, 0, 1, 0, [1, 1, 1], 1.15],
  [.585, [.72, .46, .26], [.64, .55, .58], [.74, .56, .52], 1.0, .55, .02, 1.5, 0, [1.015, .99, .97], 1.2],
  [.665, [0, 0, 0], [.17, .19, .28], [.20, .20, .30], 1.2, 1.7, -.15, .80, .55, [1, .985, 1.02], 1],
  [.74, [0, 0, 0], [.09, .11, .16], [.17, .22, .36], 1.4, 2.0, -.4, .05, 1, [.97, .99, 1.045], 1],
  [.935, [0, 0, 0], [.09, .11, .16], [.17, .22, .36], 1.4, 2.0, -.4, .05, 1, [.97, .99, 1.045], 1],
];
export const TIME = {dawn: .02, sunrise: .085, morning: .19, noon: .33, evening: .48, sunset: .585, dusk: .665, night: .82}, LONG = 300; // seconds from one morning to the next while nobody is on the trail
const MOON = {clear: 1, bright: 1, after: .6, dust: .4, thaw: .4, cloud: .3}; // how much of it gets through
const smooth = x => { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); }, mix = (a, b, k) => a + (b - a) * k, NAMES = Object.keys(WEATHER), POUR = .55; // seconds, twice

// A bag of days: none comes twice before all have been.
export function today(ask) {
  if (WEATHER[ask]) return ask; const all = Object.keys(HOME); let bag = [], last; try { ({bag = [], last} = JSON.parse(localStorage.getItem('saloon-weather') || '{}')); } catch {}
  bag = bag.filter(n => all.includes(n)); if (!bag.length) { bag = all.slice().sort(() => Math.random() - .5); if (bag[0] === last) bag.push(bag.shift()); }
  const name = bag.shift(); try { localStorage.setItem('saloon-weather', JSON.stringify({bag, last: name})); } catch {} return name;
}

// How fast lying snow goes, a second, under every sky. A hard frost with sun takes next to nothing
const MELT = {clear: 1 / 70, cloud: 1 / 110, dust: 1 / 50, rain: 1 / 45, storm: 1 / 34, after: 1 / 60, fog: 1 / 120, thaw: 1 / 80, bright: 1 / 1400}, LAID = {snow: .50, bright: .95, thaw: .45}, MOST = 1.3; // as it lies when the page opens; and more than this the wind carries off again

export class Day {
  constructor(name, {hold = false, time} = {}) {
    this.fury = this.loom = this.doom = 0; this.rage = null; this.stays = time in TIME || hold; this.hour = TIME[time] ?? (hold ? TIME.evening : .13 + Math.random() * .34); this.pace = 1 / LONG; this.goal = null; this.haste = this.rush = false; this.camp = 0; // the hour runs on from one day into the next: 1.2 is the second morning
    this.first = WEATHER[name]; this.from = this.to = name; this.k = 1; this.hold = hold; this.t = 0; this.left = 45 + Math.random() * 30; this.over = 55; this.year = (HOME[name] ?? {cloud: 1.6, after: 2.4, bright: 3.3, thaw: 0}[name] ?? 1) / 4;
    this.asked = null; this.hurry = 0; /* seconds in which another season has to be there, while trail.js says so */ this.led = false; this.grip = 0; this.long = 55; this.much = Object.fromEntries(NAMES.map(n => [n, +(n === name)])); this.half = {...this.much};
    this.tick = 0; this.seed = Math.random() * 900; this.lay(name); this.now = {fall: {rain: 0, snow: 0, dust: 0, drip: 0}}; this.changed = 0; this.frost = name === 'snow' ? .34 : name === 'bright' ? .80 : 0; this.steam = this.first.steam; this.mix();
  }
  // What lies outside when nobody has seen it fall. pack: how deep the snow is; 1 is a good day of it
  lay(name) { this.pack = LAID[name] || 0; this.ground = WEATHER[name].ground.slice(); this.ground[1] = smooth(this.pack / .2); }
  // It grows by what falls, a few minutes for a deep one and one for a blizzard, and goes by what the sky does to it
  settle(dt) {
    const m = this.much, cold = Math.min(1, m.snow + m.bright), warm = NAMES.reduce((s, n) => s + m[n] * (MELT[n] || 0), 0); let p = this.pack; p += dt * this.now.fall.snow / 95 * smooth((MOST - p) / .3); if (cold > .6 && p < .42) p += dt * cold / 60; /* on the trail one drives into a land where it lies already */
    const ask = this.hurry && this.asked; if (ask && (ask.snow || 0) + (ask.bright || 0) < .3) p -= dt * 2 * MOST / this.hurry * (1 - cold); // the deepest drift is gone when the sky is there
    this.pack = Math.max(0, p - dt * warm); this.ground[1] = smooth(this.pack / .2);
  }
  get season() { return Math.floor(this.year * 4) % 4; } // spring, summer, autumn, winter
  // slow noise, 0 to 1
  slow(t, s) { const i = Math.floor(t), f = smooth(t - i), h = n => { const x = Math.sin((n + s) * 127.1) * 43758.5453; return x - Math.floor(x); }; return mix(h(i), h(i + 1), f); }
  // its own next weather, from wherever it has got to
  go(name, over = 70) { this.from = this.to; this.to = name; this.k = 0; this.over = over; this.coming = null; this.left = 60 + Math.random() * 60; }
  choose() { const here = this.season, o = Object.entries(NEXT[this.to]).map(([n, w]) => [n, w[here]]), sum = o.reduce((s, x) => s + x[1], 0); let r = Math.random() * sum; for (const [n, w] of o) if ((r -= w) <= 0) return n; return o[0][0]; }
  // Somebody else knows better: so much of every weather, asked for again and again (trail.js). It is given way to slowly the
  // first time, and at once from then on. Without a word from them the sky takes itself back, just as slowly.
  lead(asked, long = 55) { if (asked) { for (const n in asked) if (asked[n] > .01 && !(this.asked?.[n] > .01)) this.ready?.(n); /* its picture may still have to be fetched */ if (!this.led) { this.led = true; this.long = long; } this.asked = asked; } else if (this.led) { this.led = false; this.long = 45; let best = this.to; for (const n of NAMES) if (this.much[n] > this.much[best]) best = n; if (best === 'storm') best = 'rain'; this.from = this.to = best; this.k = 1; this.coming = null; this.left = 40 + Math.random() * 60; } }
  // Something breaks over the wagon: the wind is up within a breath, holds as long as it is held, and takes its time to lie down.
  // how: how hard. least: seconds it lasts at least. white: with snow in it, not dirt
  blast(how, least, white = false) { const r = this.rage; if (r && r.how > how) return; this.rage = {how, left: least, white, held: r?.held && r.how === how}; }
  storming(dt) {
    const r = this.rage; if (r && (r.left -= dt) <= 0 && !r.held) this.rage = null; if (r) this.white = r.white; const to = this.rage ? this.rage.how : 0; this.fury += (to - this.fury) * (1 - Math.exp(-dt / (to > this.fury ? .55 : 3.8))); if (!to && this.fury < .004) this.fury = 0;
    this.loom += (this.doom - this.loom) * (1 - Math.exp(-dt / (this.doom > this.loom ? 1.1 : 4))); if (!this.doom && this.loom < .004) this.loom = 0;
  }
  step(dt) {
    this.t += dt; this.tick = dt; this.storming(dt); if (!this.stays) { // on the trail the hour goes to where the company's strength has got to, never back, and never at a jump
      const way = this.goal === null ? 0 : this.goal - this.hour, h = this.hour % 1, turns = h < .12 || h > .93 || (h > .54 && h < .75), want = this.goal === null ? 1 / LONG : this.rush ? Math.max(0, Math.min(1 / 10, way / 1.8)) : Math.max(0, Math.min(this.haste ? (turns ? 1 / 125 : 1 / 42) : 1 / 160, way / 9)); // a hurried night still takes its time over dusk and dawn
      this.pace += (want - this.pace) * Math.min(1, dt / (this.rush ? .7 : want < this.pace ? 1.2 : 2.5)); this.hour += this.pace * dt; if (this.haste && way < .02) this.haste = false; if (this.rush && way < .004) this.rush = false;
    }
    this.camp += ((this.haste && this.now.night > .3 ? 1 : 0) - this.camp) * Math.min(1, dt / 3);
    if (!this.hold && !this.led) { this.year = (this.year + dt / SEASON / 4) % 1; if (this.k < 1) this.k = Math.min(1, this.k + dt / this.over); else if ((this.left -= dt) < 15 && !this.coming) { this.coming = this.choose(); this.ready?.(this.coming); } else if (this.left <= 0 && (!this.ready || this.ready(this.coming))) this.go(this.coming, 40 + Math.random() * 20); }
    this.grip = this.led ? Math.min(1, this.grip + dt / this.long) : Math.max(0, this.grip - dt / this.long); this.pour(dt);
    // boards dry in their own time, and snow has one of its own
    const n = this.now, g = this.ground, to = [Math.max(this.mean('ground', 0), n.fall.rain > .1 ? 1 : 0), 0, this.mean('ground', 2)]; for (const i of [0, 2]) g[i] += (to[i] - g[i]) * Math.min(1, dt / (to[i] > g[i] ? [6, 0, 12] : [22, 0, 14])[i]); this.settle(dt);
    { const x = Math.min(1, this.mean('kind', 1) * 1.02); this.frost += Math.max(-dt / Math.min(40, this.hurry || 40), Math.min(dt / 60, x - this.frost)); } // ice takes its time: from the sill to the top in a minute
    this.steam += Math.max(-dt / Math.min(50, this.hurry || 50), Math.min(dt / 60, this.mean('steam') - this.steam)); this.mix();
  }
  // How much there is of every weather. All of them can be there at once, any of them may come and go whenever it likes, and
  // nothing ever jumps: what is wanted runs through two small vessels before it is seen.
  pour(dt) {
    const g = smooth(this.grip), s = smooth(this.k), a = 1 - Math.exp(-dt / POUR), own = n => (n === this.from ? 1 - s : 0) + (n === this.to ? s : 0), ask = this.asked, melt = ask ? .7 * 4 * g * (1 - g) * (own('snow') + own('bright')) * (1 - (ask.snow || 0) - (ask.bright || 0)) : 0; // from January into April one has to go through a thaw
    for (const n of NAMES) { const to = (ask ? mix(own(n), ask[n] || 0, g) : own(n)) * (1 - melt) + (n === 'thaw' ? melt : 0); this.half[n] += (to - this.half[n]) * a; this.much[n] += (this.half[n] - this.much[n]) * a; }
  }
  // the mean of one number over all the weather there is. of: only over those
  mean(f, i, of = this.on) { let s = 0, all = 0; for (const n of of) { const m = this.much[n], x = WEATHER[n][f]; all += m; s += m * (i === undefined ? x || 0 : x[i]); } return all ? s / all : 0; }
  means(f, of) { return WEATHER.clear[f].map((_, i) => this.mean(f, i, of)); }
  // The two there is most of, and how far it is from one to the other. A third is left out without anybody seeing it go: it counts as nothing at the moment when it changes places with the second.
  two(of) { const l = Object.entries(of).filter(x => x[1] > 1e-3).sort((a, b) => b[1] - a[1]), [a, b, c] = l, n = c?.[1] || 0; return b ? [a[0], b[0], (b[1] - n) / Math.max(1e-6, a[1] + b[1] - 2 * n)] : [a[0], a[0], 0]; }
  mix() {
    const {now, much} = this; this.on = NAMES.filter(n => much[n] > 5e-4); const falls = this.on.filter(n => WEATHER[n].fall.rain || WEATHER[n].fall.snow), dry = this.on.filter(n => !falls.includes(n)); let F = 0, D = 0; for (const n of falls) F += much[n]; for (const n of dry) D += much[n]; F = F / (F + D);
    for (const f of ['sky', 'skyIn', 'haze', 'lamp', 'air', 'air2', 'glow', 'wind', 'lens', 'kind']) now[f] = this.means(f);
    // the sun is gone before the first drop falls, and the last one has fallen before it is back
    { const to = Math.min(1, F / .5), most = this.tick / 6; this.shut = this.shut === undefined ? to : this.shut + Math.max(-most, Math.min(most, to - this.shut)); this.tick = 0; } // clouds take their time to close, however much of a hurry the company is in
    const gone = smooth(this.shut / .7), wet = Math.min(smooth((F - .35) / .65), smooth((this.shut - .7) / .3)); for (const f of ['sunOut', 'sunIn']) { const a = this.means(f, dry), b = this.means(f, falls); now[f] = a.map((v, i) => mix(v, b[i], D ? gone : 1)); }
    // light is felt in stops, so it is mixed in stops
    now.expose = [0, 1].map(i => { let s = 0, all = 0; for (const n of this.on) { all += much[n]; s += much[n] * Math.log(WEATHER[n].expose[i]); } return Math.exp(s / all); });
    // how hard it comes down: it swells, slackens and now and then almost stops
    const t = this.t, s = this.slow(t / 34, this.seed) * .65 + this.slow(t / 13, this.seed + 50) * .35, swell = .16 + .84 * smooth((s - .16) / .62), hard = mix(swell, .72 + .28 * swell, Math.max(this.mean('heavy') / Math.max(F, .01), .6 * this.grip)), gust = this.slow(t / 5, this.seed + 99) * this.slow(t / 17, this.seed + 7); now.much = hard; now.gust = gust;
    const f = now.fall = {}; for (const k of ['rain', 'snow', 'dust', 'drip']) { let x = 0; for (const n of this.on) x += much[n] * (WEATHER[n].fall[k] || 0); f[k] = k === 'drip' ? x : (k === 'dust' ? x : F ? x / F * wet : 0) * hard; }
    now.kind[0] = now.kind[0] * (.35 + .65 * hard); now.kind[3] *= .55 + .45 * hard; // what falls takes light away, by as much as this sky has to do with it: never all at once when the last flake is down
    const thick = Math.max(f.snow, f.rain * .6); now.haze[3] *= mix(1, .78 + .34 * thick, wet);
    // passing clouds take some of the sun
    const veil = (.80 + .20 * smooth(this.slow(t / 21, this.seed + 31) * 1.6)); for (const f of ['sunOut', 'sunIn']) now[f] = now[f].map(v => v * veil); now.wind = now.wind.map(v => v * (.75 + .6 * gust)); now.blow = null; now.ground = this.ground; now.storm = ((much.storm || 0) + (much.rain || 0) * (1 - this.grip)) * wet * hard; // the game's rain is only rain; it has storms for the rest
    now.frost = this.frost; now.steam = this.steam;
    // the end of every day has a colour of its own, and mist of its own in the valley
    const h = this.seed + t / 190, i = Math.floor(h), e = smooth(h - i), n = DUSK.length, sun = Math.min(1, now.sunOut[0] / 9) * (1 - now.kind[3]), low = this.slow(t / 80, this.seed + 17), v = this.mean('viewGain', 0) + this.mean('viewGain', 1); now.dusk = DUSK[i % n].map((x, j) => mix(x, DUSK[(i + 1) % n][j], e) * (.06 + .94 * sun) * (.30 + .60 * low) * v * .62);
    let hills = 0, moon = 0, all = 0; for (const n of this.on) { all += much[n]; hills += much[n] * (HILLS[WEATHER[n].pic] || 0); moon += much[n] * (MOON[n] || 0); } this.moon = moon / Math.max(1e-6, all - F * all) * (1 - gone);
    this.closed = 1 - Math.min(1, now.sunIn[0] / 5 + now.kind[3]); // how closed the sky is, whatever the hour: what the windows look upon has to know
    now.mist = [this.mean('mist'), (.50 + .45 * this.slow(t / 65, this.seed + 63)) * (.9 + .45 * now.kind[2]), (.20 + .80 * sun) * (.45 + .55 * low), hills / all]; // how thick, how high, how coloured the evening is, and whether hills must be added
    // of the pictures and the film stocks two can be shown at a time
    const pics = {}; for (const n of this.on) pics[WEATHER[n].pic] = (pics[WEATHER[n].pic] || 0) + much[n]; this.pics = this.two(pics); this.stocks = this.two(much); this.gains = this.pics.slice(0, 2).map(p => { const of = this.on.filter(n => WEATHER[n].pic === p); return [this.means('skyGain', of), this.means('viewGain', of)]; });
    this.light(); if (this.loom) this.brood(this.loom); if (this.fury) this.gale(this.fury); now.wild = Math.max(this.fury, this.loom * .55);
    const p = [...now.sky, ...now.sunOut, ...now.sunIn, ...now.skyIn, ...now.ground, ...now.haze], q = this.seen; if (!q) this.seen = p; else { let d = 0; p.forEach((v, i) => { d = Math.max(d, Math.abs(v - q[i]) / (Math.max(v, q[i]) + .12)); }); this.changed = d; }
  }
  // It is in the air. The sun goes out, the light turns the colour of a bruise, the wind gets up, and far away it lightens. All of that may still come to nothing
  brood(m) {
    const n = this.now, t = this.t, up = this.slow(t / 2.6, this.seed + 71), dim = (v, k, c = [1, 1, 1]) => v.map((x, i) => x * (1 - k * m) * mix(1, c[i], m)), sick = this.white ? [.96, 1, 1.05] : [.86, 1.05, .84]; n.gust = mix(n.gust, .25 + .75 * up, m * .8); const w = (.55 + .75 * up) * m; n.wind = [mix(n.wind[0], 2.7, w), mix(n.wind[1], -1.4, w), Math.max(n.wind[2], mix(n.wind[2], 2.2, w))];
    const deep = this.white ? 0 : 1; /* before a tornado the sky goes nearly black */ n.sunOut = dim(n.sunOut, .96); n.sunIn = dim(n.sunIn, .96); n.sky = dim(n.sky, .46 + .20 * deep, sick); n.skyIn = dim(n.skyIn, .55 + .10 * deep, sick); n.view = dim(n.view, .52 + .20 * deep, sick); n.over = dim(n.over, .45 + .27 * deep, sick); n.dusk = dim(n.dusk, .7); n.lamp = n.lamp.map(v => v * (1 - (.16 + .16 * this.slow(t * 1.1, this.seed + 23)) * m)); /* the flames duck when something leans on the house */ n.haze = [...dim(n.haze.slice(0, 3), .45 + .27 * deep, sick), mix(n.haze[3], .55, .5 * m)]; n.expose = n.expose.map(v => v * (1 - .10 * m)); n.kind = n.kind.slice();
    if (this.white) n.fall.snow = Math.max(n.fall.snow, .35 * m * m * up); else { const wet = Math.min(1, n.fall.rain * 3); n.fall.dust = Math.max(n.fall.dust, .55 * m * m * (1 - .8 * wet) * (.4 + .6 * up)); n.kind[3] = Math.max(n.kind[3], .38 * m * m * (1 - wet)); n.storm = Math.max(n.storm, m > .5 ? m * .75 : 0); }
  }
  // and what a tornado makes of both: the air is full of dirt or snow, the rain comes sideways, and it thunders
  gale(f) {
    const n = this.now, t = this.t, white = this.white, up = .55 + .45 * this.slow(t / 1.3, this.seed + 5), w0 = n.wind.slice(), dim = (v, k) => v.map(x => x * (1 - k * f)); n.gust = mix(n.gust, up, f); n.wind = n.wind.map((v, i) => mix(v, [4.6, -2.0, 3.6][i] * (.70 + .50 * up), f));
    const veer = (this.slow(t / 1.9, this.seed + 13) - .5) * 1.3, hard = (white ? 8.6 : 12.5) * (.62 + .55 * up), dark = white ? 0 : f; // it comes round the house in turns, now from the left and now more from the front
    n.blow = [mix(w0[0], hard * Math.cos(veer - .28), f), mix(w0[1], hard * Math.sin(veer - .28), f), mix(w0[2], white ? 4.6 : 6.4, f)];
    const been = this.loom && !white ? this.loom : 0, k = (a, b) => 1 - (1 - a * f) * (1 - (b - a) / (1 - a) * dark * (1 - .75 * been)), low = (v, a, b) => { const s = 1 - k(a, b); return v.map((x, i) => x * s * mix(1, [.94, 1, .86][i], dark)); };
    n.sunOut = dim(n.sunOut, .97); n.sunIn = dim(n.sunIn, .97); n.sky = low(n.sky, .40, .80); n.skyIn = low(n.skyIn, .46, .74); n.view = low(n.view, .42, .93); n.dusk = low(n.dusk, .20, .93); n.over = low(n.over, .20, .86); n.haze = [...low(n.haze.slice(0, 3), .10, .86), mix(n.haze[3], .80, f * .75)]; n.kind = n.kind.slice(); const wet = n.fall.rain > .02;
    n.lamp = n.lamp.map(v => v * (1 - (.14 + .38 * this.slow(t * 1.5, this.seed + 41) + .15 * this.slow(t * .45, this.seed + 11)) * f)); // now and then they are all but out
    if (white) { n.fall.snow = Math.max(n.fall.snow, 1.6 * f); n.kind[2] = Math.max(n.kind[2], .6 * f); } else { n.fall.dust = Math.max(n.fall.dust, (wet ? .8 : 1.5) * f); n.kind[3] = Math.max(n.kind[3], (wet ? .5 : .9) * f); n.storm = Math.max(n.storm, f > .4 ? f : 0); if (wet) { n.fall.rain = Math.max(n.fall.rain, 1.6 * f); n.kind[0] = Math.max(n.kind[0], f); } }
  }
  // What the hour makes of the weather.
  light() {
    const {now} = this, h = this.hour - Math.floor(this.hour), n = HOURS.length; let i = n - 1; while (HOURS[i][0] > h) i--; const p = HOURS[i], q = HOURS[(i + 1) % n], f = smooth((h - p[0]) / ((q[0] || 1) - p[0])), at = j => Array.isArray(p[j]) ? p[j].map((v, c) => mix(v, q[j][c], f)) : mix(p[j], q[j], f);
    const sun = at(1), sky = at(2), lamp = at(4), night = at(8), full = at(10), dark = smooth(night), moon = this.moon, white = this.ground[1], up = smooth((night - .55) / .45) * moon, times = (x, y) => x.map((v, c) => v * y[c]), to = (x, y, k) => x.map((v, c) => mix(v, y[c], k)), some = .55 + .45 * moon;
    now.sunOut = now.sunOut.map((v, c) => v * sun[c] + [.26, .37, .64][c] * up); now.sunIn = now.sunIn.map((v, c) => v * sun[c] * full + [3.6, 5.7, 10][c] * up);
    now.sky = to(times(now.sky, sky), [.040, .062, .125].map(v => v * some * (1 + .5 * white)), dark); now.skyIn = to(times(now.skyIn, sky).map(v => v * full), [.34, .56, 1.05].map(v => v * some * (1 + .4 * white)), dark);
    now.haze = [...to(times(now.haze.slice(0, 3), sky), [.020, .031, .058].map(v => v * (some + now.kind[2])), dark), now.haze[3]]; now.glow = to(times(now.glow, sky), [.012, .013, .018], dark);
    now.lamp = to(now.lamp.map(v => v * lamp), [6.9, 3.9, 1.7], dark); now.expose = now.expose.map((v, c) => Math.exp(mix(Math.log(v) + at(5 + c) * Math.LN2 * (1 - .55 * dark), Math.log([2.15, .95][c]), dark)));
    const early = h < .3 ? 1 - smooth((h - .19) / .11) : h > .93 ? smooth((h - .93) / .07) : 0; now.dusk = now.dusk.map((v, c) => mix(v, v * [1, .92, 1.15][c], early) * at(7)); now.mist[1] *= 1 + .35 * early; now.night = night; now.early = early; now.stars = night * moon; now.over = sky;
    // Out of the window there is no sunset at noon, and under a closed sky no colour to speak of
    const late = Math.min(1, at(7)), day = (1 - Math.min(1, late / .9)) * (1 - dark), L = Math.max(...now.dusk), v = at(3), V = (v[0] + v[1] + v[2]) / 3; now.late = late; now.grey = this.closed * (1 - dark) * (.80 - .50 * late); now.dusk = now.dusk.map((x, c) => mix(x, L * [.95, .98, 1][c], day)); now.view = v.map((x, c) => mix(x, V * 1.3 * [.96, 1, 1.05][c], now.grey)); now.tint = at(9); now.camp = this.camp;
  }
  noticed() { this.seen = null; this.mix(); this.changed = 0; }
}

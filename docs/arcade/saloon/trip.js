// What a company has been through. The journal in the machine knows how things stand and keeps the last eight events; whoever is
// to tell the whole story afterwards has to write along. This does, from the first day to the last, and keeps it in the browser:
// the machine can be switched off on the way, and it goes on from where it was saved.
const KEEP = 'saloon-trip', DAYS = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
const MILES = [0, 102, 83, 119, 250, 86, 190, 102, 57, 125, 144, 57, 182, 114, 160, 55, 125, 100]; // from one place to the next
const SNAKE = 12, FINISH = 17, CROSS = 13, ENDING = 20, RIVERS = [1, 2, 8, 12]; // places and pages of the game
const CROSSED = 15, SWAMPED = 16, RAPIDS = 18; // what its journal writes, one higher than the game counts
// the date so many days earlier
const before = (month, day, n) => { while (n >= day) { n -= day; month = (month + 11) % 12; day = DAYS[month]; } return [month, day - n]; };

// The journal, spelled out
export function read(j) {
  const raw = j?.fate?.raw; if (!raw || raw.length < 193) return null; const two = i => raw[i] | raw[i + 1] << 8, name = i => { let s = ''; for (let k = 0; k < 7 && raw[32 + i * 7 + k]; k++) s += String.fromCharCode(raw[32 + i * 7 + k]); return s.trim(); };
  return {page: j.fate.mode, edition: raw[190], names: [0, 1, 2, 3, 4].map(name), health: [...raw.slice(67, 72)], dead: [...raw.slice(77, 82)], job: raw[82], month: raw[83], day: raw[84], elapsed: two(22), miles: two(24), left: two(26), target: raw[87], dollars: two(20), kills: two(30), stock: [0, 1, 2, 3, 4, 5, 6, 7].map(i => two(4 + i * 2)), visited: (two(0) | (two(2) & 3) << 16) >>> 0, events: [0, 1, 2, 3, 4, 5, 6, 7].map(i => [raw[177 + i], two(161 + i * 2)])};
}
export const home = r => !!r && r.page === ENDING && r.target === FINISH && !r.left && r.health.some(h => h > 0);

export class Trip {
  constructor() { this.r = null; try { const r = JSON.parse(localStorage.getItem(KEEP)); if (r && Array.isArray(r.names) && Array.isArray(r.stops) && Array.isArray(r.lost) && Array.isArray(r.rivers)) this.r = r; } catch {} this.key = ''; this.purse = null; }
  keep() { try { localStorage.setItem(KEEP, JSON.stringify(this.r)); } catch {} }
  // now: the journal, spelled out. True if something was added
  step(now) {
    let r = this.r; const same = r && r.edition === now.edition && r.names.join() === now.names.join() && !(now.elapsed === 0 && r.elapsed > 0 && !now.miles && r.miles > 0);
    if (!same) { r = this.r = {edition: now.edition, names: now.names, elapsed: now.elapsed, miles: now.miles, stops: [], lost: [], rivers: [], raft: false, won: false}; this.seen = null; }
    if (now.page === CROSS) this.purse = [now.dollars, now.stock[3]]; // what they had before they paid somebody to take them over
    const key = [now.elapsed, now.miles, now.visited, now.health.map(h => +(h > 0)).join(''), now.events[0], now.events[1]].join(); if (key === this.key) return false; this.key = key; const was = JSON.stringify([r.stops, r.lost, r.rivers, r.raft]);
    if (now.elapsed < r.elapsed) { for (const k of ['stops', 'lost', 'rivers']) r[k] = r[k].filter(x => x.on <= now.elapsed); r.raft = r.raft && now.miles >= r.miles; r.won = false; this.seen = null; } // it was taken up again where it had been saved
    r.elapsed = now.elapsed; r.miles = now.miles; const at = on => { const [month, day] = before(now.month, now.day, Math.max(0, now.elapsed - on)); return {on, month, day}; };
    // places. One that nobody saw them come to was passed about when one passes it
    let far = 0; for (let i = 0; i <= FINISH; i++) { far += MILES[i]; if (now.visited >>> i & 1 && !r.stops.some(s => s.site === i)) { const live = this.seen && !(this.seen.visited >>> i & 1), on = live || i === FINISH ? now.elapsed : i ? Math.min(now.elapsed, Math.round(now.elapsed * far / Math.max(now.miles, far, 1))) : 0; r.stops.push({site: i, ...at(on)}); } } r.stops.sort((a, b) => a.site - b.site);
    const last = r.stops.at(-1)?.site ?? 0;
    for (let i = 0; i < 5; i++) if (now.health[i] === 0 && !r.lost.some(l => l.who === i)) r.lost.push({who: i, cause: now.dead[i], ...at(now.elapsed), site: last, sure: !!this.seen});
    // rivers, as they are written down
    const fresh = this.seen ? now.events.findIndex((e, i) => e.join() === this.seen.events[0].join() && now.events[i + 1]?.join() === this.seen.events[1].join()) : 8; for (const [code, miles] of now.events.slice(0, fresh < 0 ? 8 : fresh).reverse()) {
      if (code === RAPIDS) r.raft = true; if (code !== CROSSED && code !== SWAMPED) continue; const site = this.seen && RIVERS.includes(last) ? last : this.river(miles); if (r.rivers.some(q => q.site === site)) continue;
      const paid = this.seen && this.purse ? site === SNAKE ? now.stock[3] < this.purse[1] : now.dollars < this.purse[0] : false; r.rivers.push({site, how: paid ? site === SNAKE ? 'guide' : 'ferry' : 'own', swamped: code === SWAMPED, on: now.elapsed}); }
    this.seen = now; if (JSON.stringify([r.stops, r.lost, r.rivers, r.raft]) !== was) this.keep(); return true;
  }
  river(miles) { let far = 0, best = 1, near = 1e9; for (let i = 0; i <= FINISH; i++) { far += MILES[i]; const d = Math.abs(far - miles); if (RIVERS.includes(i) && d < near) { near = d; best = i; } } return best; }
  // the whole story, for whoever is to write it down
  told(now) { const r = this.r; return {at: Date.now(), job: now.job, names: now.names, health: now.health, dead: now.dead, month: now.month, day: now.day, elapsed: now.elapsed, miles: now.miles, dollars: now.dollars, kills: now.kills, stock: now.stock, raft: r.raft, stops: r.stops.map(({site, on, month, day}) => ({site, on, month, day})), lost: r.lost.map(({who, cause, on, month, day, site}) => ({who, cause, on, month, day, site})), rivers: r.rivers.map(({site, how, swamped}) => ({site, how, swamped}))}; }
}

// One that never took place, to look at what happens at the end of it (?try=oregon)
export function invent(living = 5, dollars = 400) {
  const R = Math.random, names = ['ADA', 'JONAH', 'NELL', 'EMMET', 'IDA'], bridger = R() < .5, walla = R() < .5, stops = [], long = 128 + Math.floor(R() * 40), all = 2040; let far = 0; for (let i = 0; i <= FINISH; i++) { far += MILES[i]; if (i === 8 && bridger || i === 9 && !bridger || i === 15 && !walla) continue; const on = Math.round(long * far / all), [month, day] = before(8, 14, long - on); stops.push({site: i, on, month, day}); }
  const who = [1, 2, 3, 4, 0].sort(() => R() - .5).slice(0, 5 - living), lost = who.map(w => { const s = stops[3 + Math.floor(R() * (stops.length - 5))]; return {who: w, cause: [1, 2, 3, 4, 6, 7, 8, 10][Math.floor(R() * 8)], on: s.on + 2, month: s.month, day: Math.min(28, s.day + 1), site: s.site}; }).sort((a, b) => a.on - b.on), alive = i => !who.includes(i);
  return {at: Date.now(), job: Math.floor(R() * 3), names, health: names.map((_, i) => alive(i) ? 60 + Math.floor(R() * 40) : 0), dead: names.map((_, i) => lost.find(l => l.who === i)?.cause || 0), month: 8, day: 14, elapsed: long, miles: all, dollars, kills: Math.floor(R() * 9), stock: [5, 180, 60, 6, 1, 1, 0, 1], raft: R() < .5, stops, lost, rivers: stops.filter(s => RIVERS.includes(s.site)).map(s => ({site: s.site, how: R() < .4 ? 'own' : s.site === SNAKE ? 'guide' : 'ferry', swamped: R() < .2}))};
}

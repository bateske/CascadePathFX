// What is going to happen on the trail, before it does.
//
// The game draws all of its luck from one number of sixteen bits. Whoever knows that number, the hour and what lies in the
// wagon knows tomorrow, and the day after: this does to a copy what the game is about to do to itself (roll, dawn, day and
// travel in src/CascadePathFX.cpp), one evening after the other. Only people cannot be reckoned. Where they have a choice
// that costs another roll or a day of rest, the road forks, and from there on everything is only as likely as its branch.
//
// The rules in here are the game's rules. If those change, these must: tools/saloon/fate.mjs plays the real game and tells.
export const FAIR = 0, HOT = 1, RAIN = 2, STORM = 3, SNOW = 4, COLD = 5;
export const TORNADO = 8, BLIZZARD = 10;
const OX = 0, FOOD = 1, SHOTS = 2, COATS = 3, MEDS = 4, WHEEL = 5;
const ILL = 0, BROKEN = 1, THEFT = 2, LOST_OX = 3, FIRE = 4, BERRIES = 5, STUCK = 6, GRAVE = 7, WATER = 9, NEIGHBOR = 11;
const LARAMIE = 5, ROCK = 6, GREEN = 8, BRIDGER = 9, SNAKE = 12, BLUES = 14, WALLA = 15, DALLES = 16, FINISH = 17;
const MONTH = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31], CAP = [20, 2000, 9999, 255, 99, 3, 3, 3];
const MILES = [0, 102, 83, 119, 250, 86, 190, 102, 57, 125, 144, 57, 182, 114, 160, 55, 125, 100], KIND = [0, 1, 1, 0, 2, 0, 2, 3, 1, 0, 2, 0, 1, 0, 3, 0, 3, 2]; // post, river, vista, choice
const fit = (n, lo, hi) => n < lo ? lo : n > hi ? hi : n;

// Journal bytes and the few numbers beside it (player.js) become a wagon that can be driven on by itself.
export function wagon({raw, seed, hour, stretch, word}) {
  const two = i => raw[i] | raw[i + 1] << 8;
  return {seed, hour, stretch, word, stock: Array.from({length: 8}, (_, i) => two(4 + i * 2)), miles: two(24), left: two(26), health: [...raw.slice(67, 72)], sick: [...raw.slice(72, 77)], job: raw[82], month: raw[83], day: raw[84], pace: raw[85], diet: raw[86], target: raw[87], sky: raw[88], grave: two(151)};
}
const copy = w => ({...w, stock: w.stock.slice(), health: w.health.slice(), sick: w.sick.slice()});
export const roll = (w, n) => { let s = w.seed; s ^= s << 7 & 65535; s ^= s >> 9; s ^= s << 8 & 65535; w.seed = s; return s % n; };
const alive = w => w.health.reduce((n, h) => n + (h > 0), 0);
const lose = (w, k, n) => { w.stock[k] = fit(w.stock[k] - n, 0, CAP[k]); };
const pick = w => { let v = roll(w, 5); for (let i = 5; i-- && !w.health[v];) v = (v + 1) % 5; return v; };

// a night: false if somebody does not see the morning
function day(w, sleep) {
  if (++w.day > MONTH[w.month]) { w.month = (w.month + 1) % 12; w.day = 1; }
  const high = w.target >= ROCK && w.target <= BRIDGER || w.target === BLUES || w.target === DALLES, cold = w.month < 2 || w.month >= 10 || high && (w.month < 4 || w.month >= 9), r = roll(w, 100);
  w.sky = cold ? (r < 47 ? SNOW : COLD) : r < 9 ? STORM : r < 27 ? RAIN : r < 51 && w.month >= 5 && w.month <= 7 ? HOT : FAIR;
  const n = alive(w), food = n * (3 - w.diet), hungry = w.stock[FOOD] < food; lose(w, FOOD, food);
  const stress = (sleep ? 0 : w.pace) + w.diet + (w.sky === HOT) + (cold ? (w.stock[COATS] < n * 2 ? 3 : 1) : 0) + (hungry ? 6 : 0);
  for (let v = 0; v < 5; v++) if (w.health[v]) {
    let damage = (sleep ? -11 : -1) + stress + (w.sick[v] ? 5 : 0); if (hungry && damage < 5) damage = 5;
    if (damage >= w.health[v]) { w.health[v] = 0; return false; }
    w.health[v] = fit(w.health[v] - damage, 1, 100); if (w.sick[v] && roll(w, 100) < (sleep ? 35 : 4)) w.sick[v] = 0;
  }
  return true;
}
// a morning
function dawn(w) { let speed = (w.target <= LARAMIE ? 18 : 12) + fit(w.stock[OX], 0, 10) - 6 + w.pace * 4 + roll(w, 7) - 3; if (w.sky === STORM || w.sky === SNOW) speed -= 6; if (!w.stock[OX]) speed = 2; w.stretch = fit(speed, 1, 99); }
// an evening. What it brings: a trouble by its number, -1 for none, -2 for a landmark, -3 for a grave to dig
export function evening(w) {
  if (!w.stretch) dawn(w); const miles = Math.min(w.stretch, w.left); w.left -= miles; w.miles += miles; w.hour = w.stretch = 0;
  if (!day(w, false)) { if (w.left) return -3; roll(w, 5); return -2; } if (!w.left) { roll(w, 5); return -2; }
  const v = pick(w), c = roll(w, 100), t = w.target;
  if (w.grave > w.miles - miles && w.grave <= w.miles) return GRAVE;
  if (!w.sick[v] && roll(w, 100) < 3 + w.diet * 2 + w.pace + (w.stock[COATS] < alive(w) ? 5 : 0) + (t === SNAKE ? 3 : 0)) { w.sick[v] = 1 + roll(w, 7); w.victim = v; return ILL; }
  if (c < 4) { w.part = WHEEL + roll(w, 3); return BROKEN; } if (c < 6) return THEFT; if (c < 8 && w.stock[OX]) return LOST_OX; if (c < 9) return FIRE; if (c < 11) return BERRIES;
  if (c < 15 && (t === GREEN || t === BRIDGER || t === DALLES || t === WALLA)) return STUCK; if (c < 18 && w.sky === STORM && t < LARAMIE) return TORNADO; if (c < 19 && w.sky === SNOW) return BLIZZARD; if (c < 19 && w.sky === HOT) return WATER; if (c === 20 && w.stock[FOOD] >= 50) return NEIGHBOR;
  return -1;
}
// The two answers to a trouble: what each does to the wagon. Null where nobody can say what comes after it.
const rest = (w, n) => { while (n--) if (!day(w, true)) break; return w; };
const ANSWERS = {
  [ILL]: [w => { if (!w.stock[MEDS]) return w; lose(w, MEDS, 1); w.sick[w.victim] = 0; return w; }, w => w],
  [BROKEN]: [w => { if (!w.stock[w.part]) return rest(w, w.job === 1 ? 1 : 3); lose(w, w.part, 1); return w; }, w => rest(w, w.job === 1 ? 1 : 3)],
  [THEFT]: [w => w.stock[SHOTS] >= 3 ? null : (lose(w, FOOD, 75), w), w => (lose(w, FOOD, 75), w)],
  [LOST_OX]: [w => rest(w, 2), w => (lose(w, OX, 1), w)],
  [FIRE]: [w => (lose(w, FOOD, 40), lose(w, COATS, 1), w)], [BERRIES]: [w => (lose(w, FOOD, -25), w)], [STUCK]: [w => rest(w, 3)], [GRAVE]: [w => w],
  [TORNADO]: [w => rest(w, 2), w => (lose(w, FOOD, 50), lose(w, COATS, 2), w)], [BLIZZARD]: [w => rest(w, 3), w => (lose(w, OX, 1), lose(w, MEDS, 1), w)],
  [WATER]: [w => rest(w, 1), w => (w.sick[pick(w)] = 1, w)], [NEIGHBOR]: [w => (lose(w, FOOD, 50), lose(w, MEDS, -1), w), w => w],
};
// beyond a landmark the road goes on, if nothing has to be chosen or crossed there
const onward = w => { if (w.target >= FINISH || KIND[w.target] === 1 || KIND[w.target] === 3 || !w.stock[OX] && !w.target) return null; w.target++; w.left = MILES[w.target]; return w; };

// The next evenings, the first one being tonight's: how likely every sky is over the day that follows, and how likely each trouble.
//   w: a wagon. trouble: what they are being asked about right now, or -1
export function foresee(w, many = 16, trouble = -1) {
  const out = Array.from({length: many}, () => ({sky: new Float64Array(6), note: new Float64Array(12), sure: 0}));
  const go = (w, i, p) => {
    while (w && i < many && alive(w)) {
      const n = evening(w), o = out[i++]; o.sky[w.sky] += p; o.sure += p; if (n >= 0) o.note[n] += p;
      if (n === -2) { w = onward(w); p *= .6; } else if (n >= 0) return fork(w, n, i, p);
    }
  };
  const fork = (w, n, i, p) => { const ways = ANSWERS[n]; if (p < .04) return; for (const f of ways) { const x = f(copy(w)); if (x) go(x, i, p / ways.length); } };
  w = copy(w); if (trouble >= 0) fork(w, trouble, 0, 1); else if (!w.left) go(onward(w), 0, 1); else go(w, 0, 1);
  return out;
}

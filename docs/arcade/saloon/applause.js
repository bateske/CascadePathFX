// Those behind whoever stands at the machine have watched the whole trip. One wagon with one person in it gets a few slow pairs of hands,
// out of respect; if all five are home all five of them clap, whistle and stamp as five people can. There is nobody else in here.
// Nobody claps like anybody else: each has a pace, a force and a pair of hands of his own, gets going, tires and stops when he likes.
const R = (a = 1, b = 0) => b + Math.random() * (a - b);
//               how long, how many of the five clap, voices, whistles, boots
const HOW = [null, {long: 3.6, near: 2, cry: [[0, 1.8]], whistle: 0, boots: 0, slow: 1}, {long: 4.2, near: 3, cry: [[2, 1.0]], whistle: 0, boots: 0, slow: .5}, {long: 4.8, near: 4, cry: [[2, .5], [1, 2.2]], whistle: 0, boots: 0, slow: .2}, {long: 5.4, near: 5, cry: [[3, .5], [1, 2.4]], whistle: 1, boots: 0, slow: .1}, {long: 6.4, near: 5, cry: [[3, .3], [1, 1.9], [3, 3.6]], whistle: 1, boots: 1, slow: 0}];
// how each of them does it, by where he sits: seconds from clap to clap, how hard, how steadily
const WAYS = [[.40, .62, .03], [.31, .52, .05], [.27, .40, .09], [.35, .56, .04], [.46, .66, .06]];

// one pair of hands: gets going, keeps its own time, slows down and stops
function hands(sound, who, {from, long, slow}) {
  const [pace, force, loose] = WAYS[who]; let t = from, n = 0; const end = from + long, own = pace * R(1.06, .95) * (1 + .5 * slow); while (t < end) { const k = (t - from) / long, tired = Math.max(0, (k - .65) / .35); sound.clap(who, force * Math.min(1, .5 + n * .2) * (1 - .55 * tired) * R(1.1, .8), t); t += own * (1 + .45 * tired) * R(1 + loose, 1 - loose); n++; }
}
// The house for so many who came through (1 to 5)
export async function applaud(sound, living) {
  const h = HOW[Math.max(1, Math.min(5, living))]; if (!sound.on || !sound.folk) return; const {folk} = sound, who = [0, 1, 2, 3, 4].sort(() => Math.random() - .5); (sound.told ||= []).push(['house', living]);
  // the voices, as they are used to from these five, one after the other
  h.cry.forEach(([how, at], i) => sound.please(who[i % 5], how, at * R(1.12, .9) + .25, true)); for (let i = 0; i < h.whistle; i++) whistle(sound, who[3], 1.3 + R(.4));
  for (let b = 0; b < h.boots; b++) { const p = R(.46, .40); for (let k = 0; k < 5; k++) stamp(sound, folk.seats[who[4]], 2.6 + k * p + R(.015), k % 2); }
  if (!folk.palms) { for (let i = 0; i < h.near * 6; i++) sound.applaud(who[i % h.near], .4 + i * R(.32, .16)); return; }
  for (let i = 0; i < h.near; i++) hands(sound, who[i], {from: .25 + i * R(.36, .20) * (1 + h.slow), long: h.long * (i ? R(.95, .60) : 1) - i * .2, slow: h.slow}); // one begins, the others fall in, and they do not end together
}
// two fingers in the mouth
function whistle(sound, who, at) {
  if (!sound.on) return; const c = sound.ctx, t = c.currentTime + at, o = c.createOscillator(), g = c.createGain(), q = c.createBiquadFilter(), n = c.createBufferSource(), v = R(.050, .032), k = R(1.08, .92), wolf = Math.random() < .5; n.buffer = sound.white; n.loop = true; q.type = 'bandpass'; q.Q.value = 9; const f = (x, y) => { o.frequency.linearRampToValueAtTime(x * k, t + y); q.frequency.linearRampToValueAtTime(x * k, t + y); }, a = (x, y) => g.gain.linearRampToValueAtTime(x * v, t + y);
  o.frequency.setValueAtTime(1350 * k, t); q.frequency.setValueAtTime(1350 * k, t); g.gain.setValueAtTime(0, t); let end; if (wolf) { a(1, .05); f(2650, .22); a(.9, .22); a(0, .27); a(0, .36); f(1450, .37); a(1, .42); f(2450, .58); f(1250, .98); a(.6, .90); a(0, 1.02); end = 1.05; } else { a(1, .04); f(2300, .10); f(2250, .55); a(.9, .5); f(1900, .72); a(0, .74); end = .78; }
  const hiss = c.createGain(); hiss.gain.value = .5; o.connect(g); n.connect(q); q.connect(hiss); hiss.connect(g); g.connect(sound.folk.seats[who]); o.start(t); n.start(t, R(2)); o.stop(t + end); n.stop(t + end); (sound.told ||= []).push([who, 'whistle']);
}
const stamp = (sound, to, at, second) => { sound.tone(second ? 78 : 88, .30, .11, {at, bend: .6, a: .003, to}); sound.hiss(.10, .03, {at, f: 420, Q: .7, a: .001, to}); };

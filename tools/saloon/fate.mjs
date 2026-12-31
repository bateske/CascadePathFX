// Does the saloon really know what will happen? Four companies set out in the real game, and every evening of theirs is
// told beforehand: the sky, the trouble, the miles, who is how well, and the number that all of it is rolled from.
//   node tools/saloon/fate.mjs [seconds=60] [companies=4]
// Run it after any change to the game's rules (they are written down again in docs/arcade/saloon/oracle.js), and after
// every build of it: it also looks into build/CascadePathFX-FX.elf whether player.js reads at the right places.
import {readFileSync, existsSync} from 'node:fs';
import {lab, ROOT} from './lab.mjs';
import {roll} from '../../docs/arcade/saloon/oracle.js';
const seconds = +process.argv[2] || 60, many = +process.argv[3] || 4, nap = t => new Promise(r => setTimeout(r, t)); let wrong = 0;

// the names in the game's build, and where the linker has put them
const elf = `${ROOT}/build/CascadePathFX-FX.elf`; if (existsSync(elf)) {
  const b = readFileSync(elf), two = p => b.readUInt16LE(p), four = p => b.readUInt32LE(p), at = {}; const heads = Array.from({length: two(48)}, (_, i) => four(32) + i * two(46)).map(p => ({type: four(p + 4), at: four(p + 16), size: four(p + 20), link: four(p + 24)})), table = heads.find(h => h.type === 2), names = heads[table.link];
  for (let p = table.at; p < table.at + table.size; p += 16) { const n = names.at + four(p), m = b.toString('latin1', n, b.indexOf(0, n)).match(/^_ZN4gameL\d+([a-z]+)E$/); if (m) at[m[1]] = four(p + 4); }
  const said = readFileSync(`${ROOT}/docs/arcade/player.js`, 'utf8').match(/const BESIDE = \{([^}]+)\}/)[1]; const right = Object.fromEntries([...said.matchAll(/(\w+): (-?\d+)/g)].map(([, k]) => [k, at[k] - at.j])); const same = [...said.matchAll(/(\w+): (-?\d+)/g)].every(([, k, v]) => right[k] === +v);
  console.log(same ? 'the numbers lie where player.js looks for them' : 'player.js looks in the wrong places. BESIDE should be ' + JSON.stringify(right)); if (!same) wrong++;
} else console.log('no build of the game here, so its table of names was not looked at');

// one company: it taps A all the way, and now and then rests
async function company(n) {
  const l = await lab({size: [640, 480], log: false}), sum = {evenings: 0, right: 0, skies: {}, notes: {}, bad: [], ahead: [0, 0, 0, 0, 0, 0], of: [0, 0, 0, 0, 0, 0]};
  try {
    await l.go('docs/index.html?flat'); await l.until('document.body.classList.contains("ready")', 40000); await l.eval(`document.getElementById('start').click()`); await nap(1500 + n * 370);
    await l.eval(`(async () => { const O = await import('./arcade/saloon/oracle.js'); const T = window.told = {log: [], ahead: []}; let last = null, guess = null, seen = -1, late = 0; /* the last guess before the evening counts, for until then the player may choose; and an evening takes the game a moment, so it is read when it is over */
      const look = () => { requestAnimationFrame(look); const j = cabinet.sky(), f = j?.fate; if (!f) return; const w = O.wagon(f), rolling = f.mode === 10 && f.word < 2 && j.left !== 0;
        if (guess && j.elapsed === guess.elapsed + 1 && late < 3) { late++; return; } if (guess && j.elapsed === guess.elapsed + 1 && f.mode === 10) { T.log.push({day: j.elapsed, sky: w.sky, note: f.word === 2 ? f.note : f.word === 3 ? -2 : -1, was: guess, seed: w.seed, miles: w.miles, health: w.health.join(), food: w.stock[1]}); guess = null; }
        else if (guess && j.elapsed !== guess.elapsed) guess = null;
        if (!guess || j.elapsed === guess.elapsed) late = 0; if (rolling && w.left) { const c = O.wagon(f), n = O.evening(c); guess = {elapsed: j.elapsed, sky: c.sky, note: n, seed: c.seed, miles: c.miles, health: c.health.join(), food: c.stock[1]}; if (T.ahead.at(-1)?.[0] !== j.elapsed) T.ahead.push([j.elapsed, O.foresee(w, 7).map(o => [[...o.sky].map(v => +v.toFixed(3)), o.sure])]); } }; look(); })()`);
    const press = async (k, code, v, hold = 60) => { await l.send('Input.dispatchKeyEvent', {type: 'keyDown', key: k, code, windowsVirtualKeyCode: v}); await nap(hold); await l.send('Input.dispatchKeyEvent', {type: 'keyUp', key: k, code, windowsVirtualKeyCode: v}); };
    const end = Date.now() + seconds * 1000; while (Date.now() < end) { const f = await l.eval(`(f => f && {mode: f.mode, word: f.word})(cabinet.sky()?.fate)`); if (f && f.mode === 10 && f.word === 0) await press('z', 'KeyZ', 90, 700); else if (f && f.mode === 15 && Math.random() < .5) await press('x', 'KeyX', 88); else if (f && [7, 8, 6, 5, 21, 22, 24, 25].includes(f.mode)) await press('x', 'KeyX', 88); else await press('z', 'KeyZ', 90); await nap(40); }
    const {log, ahead} = await l.eval('told'); const skies = Object.fromEntries(log.map(e => [e.day, e.sky])); for (const e of log) { sum.evenings++; const w = e.was, next = {seed: w.seed}; roll(next, 7); /* seen a tick late, the morning has been rolled as well */ const ok = w.sky === e.sky && (w.seed === e.seed || next.seed === e.seed) && w.miles === e.miles && w.health === e.health && w.food === e.food && (w.note === e.note || w.note === -3 || e.note < 0 && w.note < 0); if (ok) sum.right++; else sum.bad.push(JSON.stringify(e)); sum.skies[e.sky] = (sum.skies[e.sky] || 0) + 1; if (e.note >= 0) sum.notes[e.note] = (sum.notes[e.note] || 0) + 1; }
    for (const [d, o] of ahead) o.forEach(([sky, sure], i) => { if (i < 6 && skies[d + i + 1] !== undefined && sure) { sum.of[i]++; sum.ahead[i] += sky[skies[d + i + 1]] / sure; } });
    if (l.said.some(s => /EXCEPTION/.test(s))) sum.bad.push(l.said.find(s => /EXCEPTION/.test(s)).slice(0, 600));
  } catch (e) { sum.bad.push(e.message.slice(0, 400)); } await l.close(); return sum;
}
const all = await Promise.all(Array.from({length: many}, (_, i) => company(i))), add = k => all.reduce((s, x) => s + x[k], 0), join = k => all.reduce((o, x) => { for (const n in x[k]) o[n] = (o[n] || 0) + x[k][n]; return o; }, {});
for (const x of all) for (const b of x.bad.slice(0, 3)) console.log('WRONG', b.slice(0, 700)); const n = add('evenings'), right = add('right'); wrong += n - right;
console.log(`${right} of ${n} evenings came as they were told`, 'skies', JSON.stringify(join('skies')), 'troubles', JSON.stringify(join('notes'))); console.log('the sky so many evenings ahead was right in', [0, 1, 2, 3, 4, 5].map(i => { const of = all.reduce((s, x) => s + x.of[i], 0), hit = all.reduce((s, x) => s + x.ahead[i], 0); return `${i + 1}: ${(100 * hit / of).toFixed(0)}%`; }).join(', '));
console.log(!wrong && n > 10 * many ? 'the saloon knows' : 'IT DOES NOT KNOW'); process.exit(!wrong && n > 10 * many ? 0 : 1);

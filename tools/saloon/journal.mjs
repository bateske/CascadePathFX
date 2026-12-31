// Does the saloon still find the game's journal? Sets out on a trip in the real emulator and compares.
//   node tools/saloon/journal.mjs
// Run it after a change to struct Journal: the page reads the weather out of it (docs/arcade/player.js).
import {lab} from './lab.mjs';
const nap = t => new Promise(r => setTimeout(r, t)), l = await lab({size: [1280, 720], log: false}); let good = false;
try {
  await l.go('docs/index.html?at=inside&weather=clear&quality=1'); await l.until('!!window.saloon && document.body.classList.contains("ready")', 30000);
  await l.eval(`document.getElementById('start').click()`); await nap(2500);
  // the title has a tune, and the piano wants to know how far it is
  await l.until('window.saloon.encore.band?.song === 0', 20000); const tune = () => l.eval('cabinet.music(saloon.encore.band.sizes)'), a = await tune(); await nap(600); const b = await tune(), size = await l.eval('saloon.encore.band.sizes[0]'), on = (b.at - a.at + size) % size / 8000; const plays = a.song === 0 && b.song === 0 && on > .4 && on < .9; console.log('the title tune went on by', on.toFixed(2), 's in 0.6 s', plays ? '' : 'WRONG');
  const press = async () => { for (const type of ['keyDown', 'keyUp']) { await l.send('Input.dispatchKeyEvent', {type, key: 'z', code: 'KeyZ', windowsVirtualKeyCode: 90}); await nap(90); } };
  const log = []; for (let i = 0; i < 24; i++) { await press(); await nap(900); const s = await l.eval(`(j => j && {...j, fate: undefined, saloon: Object.entries(saloon.day.much).sort((a, b) => b[1] - a[1])[0][0], on: saloon.trail.on, ahead: saloon.trail.said.slice(0, 4)})(cabinet.sky())`); const t = JSON.stringify(s); if (t !== log.at(-1)) { log.push(t); console.log(t); } if (process.argv[2]) await l.shot(`${process.argv[2]}${i}.jpg`); }
  const last = JSON.parse(log.at(-1) || 'null'); good = plays && !!last && last.elapsed > 2 && last.miles > 20 && last.on;
  console.log('reading it takes', await l.eval(`(() => { const t = performance.now(); for (let i = 0; i < 1000; i++) cabinet.sky(); return ((performance.now() - t)).toFixed(1); })()`), 'us');
} catch (e) { console.log(e.message.slice(0, 500)); }
console.log([...new Set(l.said)].filter(s => /EXCEPTION|TypeError|ReferenceError/.test(s)).slice(0, 4).join('\n').slice(0, 900)); console.log(good ? 'found' : 'NOT FOUND'); await l.close(); process.exit(good ? 0 : 1);

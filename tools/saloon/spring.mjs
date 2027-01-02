// Is it spring in the saloon when the company sets out? Walks in out of the snow and watches the sky, once at leisure and
// once as fast as the keys go down.
//   node tools/saloon/spring.mjs [folder for pictures] [more of the address, such as lean=small] [one case, such as snow-0]
import {lab} from './lab.mjs';
const nap = t => new Promise(r => setTimeout(r, t)), [dir, more = '', only = ''] = process.argv.slice(2), sum = (m, ...n) => n.reduce((s, k) => s + m[k], 0); let good = true;
const cases = [['snow', 48], ['bright', 48], ['snow', 12], ['snow', 0], ['bright', 0], ['dust', 0]].filter(c => !only || c.join('-') === only), walk = async ([sky, idle]) => {
  const out = [], tell = (...x) => out.push(x.join(' '));
  const l = await lab({size: [1280, 720], log: false}), name = `${sky}, ${idle} s in the room`;
  try {
    await l.go(`docs/index.html?weather=${sky}&time=morning&quality=1&${more}`); await l.until('!!window.saloon && document.body.classList.contains("ready")', 60000); await nap(1500);
    const look = () => l.eval(`(({day: d, trail: t, now: n, S}, j) => ({walk: +n.walk.toFixed(2), page: j?.fate?.mode, days: j?.elapsed, game: j?.sky, hour: j?.fate?.hour, on: t.on, grip: +d.grip.toFixed(2), hurry: d.hurry, pack: +d.pack.toFixed(2), frost: +d.frost.toFixed(2), falls: +d.now.fall.snow.toFixed(2), pics: d.pics[0] + (S.skies[d.pics[0]]?.here ? '' : ' MISSING'), much: Object.fromEntries(Object.entries(d.much).map(([k, v]) => [k, +v.toFixed(2)]))}))(saloon, cabinet.sky())`);
    const say = s => `${JSON.stringify({...s, much: Object.fromEntries(Object.entries(s.much).filter(x => x[1]))})}`, press = async () => { for (const type of ['keyDown', 'keyUp']) { await l.send('Input.dispatchKeyEvent', {type, key: 'z', code: 'KeyZ', windowsVirtualKeyCode: 90}); await nap(60); } };
    tell('--', name); tell('street ', say(await look())); await l.eval(`document.getElementById('start').click()`); await l.until('saloon.now.walk >= 1', 60000); tell('inside ', say(await look())); if (dir) await l.shot(`${dir}/${sky}-${idle}-in.jpg`);
    for (let t = 0; t < idle; t += 12) { await nap(12000); tell('waiting', say(await look())); }
    let s, first, t0 = Date.now(); while (Date.now() - t0 < 60000) { s = await look(); if (s.page === 10) { first ||= (tell('set out', say(s)), true); if (s.days > 0) break; } await press(); await nap(s.page === 10 ? 100 : 250); if (s.page === 10 && s.hour > 110) { tell('evening', say(s)); } }
    tell('day one', say(s)); if (dir) await l.shot(`${dir}/${sky}-${idle}-out.jpg`);
    const ok = s.days === 1 && s.on && sum(s.much, 'snow', 'bright', sky) < .05 && s.pack < .02 && s.falls < .01 && !/MISSING/.test(s.pics); good &&= ok; tell(ok ? 'spring' : 'NOT SPRING');
  } catch (e) { good = false; tell(name, e.message.slice(0, 400)); }
  const bad = l.said.filter(s => /EXCEPTION|TypeError|ReferenceError/.test(s)); if (bad.length) { good = false; tell(bad[0].slice(0, 500)); } await l.close(); console.log(out.join('\n'));
};
await Promise.all([0, 1, 2].map(async () => { while (cases.length) await walk(cases.shift()); })); // three browsers at once
process.exit(good ? 0 : 1);

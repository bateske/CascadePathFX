// How evenly the page runs: node tools/saloon/pace.mjs ["weather=rain" ...] [--size 1920x1080] [--ratio 1] [--strip out.jpg]
// First visit every time (nothing cached): seconds until the saloon stands, then every frame from
// the click on the doors until the game has been on for two seconds.
import {lab} from './lab.mjs';
const args = process.argv.slice(2), opt = n => { const i = args.indexOf('--' + n); if (i < 0) return; return args.splice(i, 2)[1]; };
const size = (opt('size') || '1920x1080').split('x').map(Number), ratio = +(opt('ratio') || 1), strip = opt('strip'), extra = (opt('flags') || '').split(' ').filter(Boolean);
for (const q of args.length ? args : ['weather=rain']) {
  const l = await lab({size, ratio, log: false, flags: extra});
  try {
    const t0 = Date.now(); await l.go('docs/index.html?noroad&' + q); await l.until('document.documentElement.classList.contains("shown") || !document.documentElement.classList.contains("deep")', 60000); const up = (Date.now() - t0) / 1000;
    await l.until('document.body.classList.contains("ready")', 20000).catch(() => {}); await new Promise(r => setTimeout(r, 1500));
    const run = l.eval(`new Promise(done => { const g = [], long = []; let last = performance.now(), t0 = last; document.getElementById('start').click(); (function f(t) { const n = performance.now(); g.push(+(n - last).toFixed(1)); if (n - last > 34) long.push([Math.round(n - t0), Math.round(n - last), +(window.saloon?.now.walk ?? 0).toFixed(2)]); last = n; if (n - t0 < 7500) requestAnimationFrame(f); else { g.shift(); const s = [...g].sort((a, b) => a - b); done({frames: g.length, fps: +(1000 * g.length / g.reduce((a, b) => a + b)).toFixed(1), median: s[s.length >> 1], p99: s[Math.floor(s.length * .99)], worst: s.at(-1), long, step: window.saloon?.step, there: document.documentElement.classList.contains('there')}); } })(); })`);
    if (strip) for (let i = 0; i < 9; i++) { await new Promise(r => setTimeout(r, 330)); await l.shot(strip.replace(/(\.\w+)$/, `-${i}$1`)); }
    console.log(q, size.join('x') + '@' + ratio, 'up in', up.toFixed(1) + ' s', JSON.stringify(await run));
  } catch (e) { console.log(q, e.message.slice(0, 800)); }
  for (const s of new Set(l.said)) if (/EXCEPTION|painted|GL_/.test(s)) console.log('|', s.slice(0, 300)); await l.close();
}

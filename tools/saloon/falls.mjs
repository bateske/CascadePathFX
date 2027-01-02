// What the page does on a phone that has no room for it: node tools/saloon/falls.mjs
// The graphics card goes away while it loads and while somebody looks, a visit ends without a goodbye, twice, and one goes well.
import {lab} from './lab.mjs';
import {IPHONE} from './weigh.mjs';
const nap = t => new Promise(r => setTimeout(r, t)), HERE = 'docs/index.html?at=inside&weather=clear&time=evening&hold&why', LOSE = `(c => c.getContext('webgl2').getExtension('WEBGL_lose_context').loseContext())([...document.querySelectorAll('canvas')].find(c => { try { return c.width > 1 && c.getContext('webgl2')?.getExtension('WEBGL_lose_context'); } catch {} }))`;
const size = l => l.eval(`(t => (t.match(/the (\\w+) saloon/g) || []).pop()?.split(' ')[1] || '?')(document.querySelector('body > pre')?.textContent.split('-- visit').pop() || '')`), health = l => l.eval(`JSON.parse(localStorage.getItem('saloon-health'))`), painted = l => l.eval(`!document.documentElement.classList.contains('deep')`), open = l => l.until('!!window.saloon && document.body.classList.contains("ready")', 40000);
const left = (size, more = {}) => `if (!sessionStorage.left) { sessionStorage.left = 1; localStorage.setItem('saloon-health', JSON.stringify({v: 2, at: Date.now() - 2000, on: true, stage: 'mirrors', size: ${size}, fell: 0, not: 99, since: 0, well: false, ...${JSON.stringify(more)}})); }`;
const TESTS = {
  'the card goes away while it loads': async l => { await l.go(HERE); await l.until(`/mirrors|weather|first pictures/.test(JSON.parse(localStorage.getItem('saloon-health'))?.stage)`, 30000); const was = (await health(l)).stage; await l.eval(`void setTimeout(() => ${LOSE}, 0)`); await nap(1500); await open(l); return [`lost at "${was}", then ${await size(l)}`, await size(l) === 'tiny' && !await painted(l)]; },
  'the card goes away while somebody looks': async l => { await l.go(HERE); await open(l); await nap(1000); await l.eval(`void setTimeout(() => ${LOSE}, 0)`); await nap(1500); await open(l); return [`then ${await size(l)}`, await size(l) === 'tiny']; },
  'no goodbye from the small one': async (l, before) => { await before(left(2)); await l.go(HERE); await open(l); const t = await l.eval(`document.querySelector('body > pre').textContent`); return [`then ${await size(l)}, ${t.match(/the last one ended at: [^,]*/)?.[0]}`, await size(l) === 'least' && /ended at: mirrors/.test(t)]; },
  'no goodbye from the tiny one': async (l, before) => { await before(left(0)); await l.go(HERE); await nap(2500); return [`painted: ${await painted(l)}`, await painted(l)]; },
  'it goes well': async l => { await l.go(HERE); await open(l); await nap(52000); const well = (await health(l)).well; await l.go(HERE); await open(l); return [`well: ${well}, then ${await size(l)}`, well && await size(l) === 'small']; },
};
let bad = false; const few = process.argv.slice(2);
await Promise.all(Object.entries(TESTS).filter(([n]) => !few.length || few.some(f => n.includes(f))).map(async ([name, f]) => {
  const l = await lab({size: [390, 664], ratio: 3, log: false}); let said, ok = false;
  try { await l.send('Emulation.setUserAgentOverride', {userAgent: IPHONE, platform: 'iPhone'}); await l.resize(390, 664, 3, true); await l.send('Emulation.setTouchEmulationEnabled', {enabled: true, maxTouchPoints: 5}); [said, ok] = await f(l, source => l.send('Page.addScriptToEvaluateOnNewDocument', {source})); } catch (e) { said = e.message.slice(0, 300) + ' ' + l.said.slice(-3).join(' | ').slice(0, 300); } finally { await l.close(); }
  if (!ok) bad = true; console.log(`${ok ? 'ok ' : 'BAD'} ${name}: ${said}`);
}));
process.exit(bad ? 1 : 0);

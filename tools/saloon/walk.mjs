// How evenly the company on the loading screen walks: node tools/saloon/walk.mjs [--phone] [--lines 30] [--mbit 20] [--twice] [--flags "--force_low_power_gpu"]
// It looks at every picture the worker of road.js draws, and says between which of them the screen stood still, for how
// long, and what the saloon was doing just then. --twice: the second visit counts, when everything is in the house.
import {cpus} from 'node:os';
import {pathToFileURL} from 'node:url';
import {lab} from './lab.mjs';
import {IPHONE} from './weigh.mjs';
// in the worker: when each picture was drawn, and what was on it
const EAR = `const ear = new BroadcastChannel('walk'), raf = self.requestAnimationFrame.bind(self), D = OffscreenCanvasRenderingContext2D.prototype, paint = D.drawImage; let now = null, lot = []; D.drawImage = function (s, sx, sy, sw, sh, dx, ...r) { now = [dx - sx, sy]; return paint.call(this, s, sx, sy, sw, sh, dx, ...r); }; self.requestAnimationFrame = f => raf(n => { f(n); lot.push([performance.timeOrigin + performance.now(), ...(now || [null, null])]); now = null; if (lot.length > 11) ear.postMessage(lot.splice(0)); }); const post = self.postMessage.bind(self); self.postMessage = (...a) => { ear.postMessage(lot.splice(0)); post(...a); };`;
const PAGE = `(() => { const W = window.Worker; window.walked = []; window.stages = []; new BroadcastChannel('walk').onmessage = e => walked.push(...e.data); window.Worker = function (u, ...a) { return String(u).startsWith('blob:') ? new W(URL.createObjectURL(new Blob([${JSON.stringify(EAR)} + 'importScripts(' + JSON.stringify(String(u)) + ')'], {type: 'text/javascript'})), ...a) : new W(u, ...a); };
  const at = () => performance.timeOrigin + performance.now(), set = Storage.prototype.setItem; let was = ''; Storage.prototype.setItem = function (k, v) { if (k === 'saloon-health') { const s = JSON.parse(v).stage; if (s !== was) { stages.push([at(), was = s]); performance.mark('at ' + s); } } return set.call(this, k, v); };
  let road; Object.defineProperty(window, 'road', {configurable: true, get: () => road, set(r) { const part = r.part; r.part = (n, s) => { performance.mark('at ' + n + ' ' + Math.round(s * 100)); stages.push([at(), n + ' ' + Math.round(s * 100) + ' %']); part(n, s); }; r.gone.then(() => stages.push([at(), 'gone'])); road = r; }}); })()`;

// Whatever else the computer does holds up the wagon as well. How busy it is, in per cent, and a moment's wait until it is not
export async function busy(ms = 700) { const sum = () => cpus().reduce((n, {times: t}) => [n[0] + t.idle, n[1] + t.idle + t.user + t.sys + t.irq + t.nice], [0, 0]), a = sum(); await new Promise(r => setTimeout(r, ms)); const b = sum(); return Math.round(100 - 100 * (b[0] - a[0]) / (b[1] - a[1])); }
export async function quiet(least = 12, patience = 15000) { const end = Date.now() + patience; for (;;) { const n = await busy(); if (n <= least || Date.now() > end) return n; } }
// before: a script that runs in the page ahead of everything else
export async function walk({phone, mbit, twice, flags = [], query = '', trace, before, root} = {}) {
  const l = await lab({size: phone ? [390, 664] : [1600, 900], ratio: phone ? 3 : 1, flags, log: false, ...(root ? {root} : {})});
  try {
    if (phone) { await l.send('Emulation.setUserAgentOverride', {userAgent: IPHONE, platform: 'iPhone'}); await l.resize(390, 664, 3, true); await l.send('Emulation.setTouchEmulationEnabled', {enabled: true, maxTouchPoints: 5}); }
    if (mbit) { await l.send('Network.enable'); await l.send('Network.emulateNetworkConditions', {offline: false, latency: 30, downloadThroughput: mbit * 125000, uploadThroughput: 250000}); }
    await l.send('Page.addScriptToEvaluateOnNewDocument', {source: PAGE}); if (before) await l.send('Page.addScriptToEvaluateOnNewDocument', {source: before}); const open = async () => { await l.go('docs/index.html?' + query); await l.until('!!window.stages?.some(s => s[1] === "gone")', 100000); };
    await l.go('docs/social.png'); await new Promise(r => setTimeout(r, 1200)); /* a browser that has only just started is busy with itself */ for (let i = 0; i < +(twice || 0); i++) { await open(); await new Promise(r => setTimeout(r, 1500)); } if (trace) await trace(l, open); else await open(); await new Promise(r => setTimeout(r, 300));
    return {walked: await l.eval('walked'), stages: await l.eval('stages'), said: l.said};
  } finally { await l.close(); }
}
// the pictures as somebody sees them: how long each one stood, and where it jumped. While they rest at the wheel nothing moves anyway, so that counts for itself
const REST = (64 + 41) * 43;
export function judge({walked, stages}) {
  const from = walked[0][0], end = walked.at(-1)[0], stops = [], calm = [], when = t => stages.filter(s => s[0] <= t).slice(-1)[0]?.[1] || 'start', steps = []; let was = walked[0], jumps = 0;
  let pose = null; for (let i = 1; i < walked.length; i++) { const gap = walked[i][0] - walked[i - 1][0]; if (walked[i - 1][1] !== null) pose = walked[i - 1]; if (gap > 34 && pose) (pose[2] === REST || pose[1] < -143 ? calm : stops).push([(walked[i - 1][0] - from) / 1000, gap, when(walked[i - 1][0]), when(walked[i][0])]); const [t, x, f] = walked[i]; if (x === null) continue; if (x !== was[1] || f !== was[2]) { if (was[1] !== null) { steps.push(t - was[0]); if (Math.abs(x - was[1]) > 1 && Math.abs(x - was[1]) < 50) jumps++; } was = walked[i]; } }
  const s = steps.slice().sort((a, b) => a - b), last = walked.filter(w => w[1] !== null).at(-1); return {calm, long: (end - from) / 1000, stops, still: stops.reduce((n, x) => n + x[1] - 17, 0) / 1000, worst: Math.max(0, ...stops.map(x => x[1])), jumps, step: [.05, .5, .95].map(q => Math.round(s[Math.floor(q * (s.length - 1))])), last};
}
if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const A = process.argv.slice(2), opt = (n, flag) => { const i = A.indexOf('--' + n); return i < 0 ? null : flag ? true : A[i + 1]; }, others = await quiet(), r = await walk({phone: opt('phone', true), mbit: +opt('mbit') || 0, twice: opt('twice', true), flags: (opt('flags') || '').split(' ').filter(Boolean), query: opt('query') || ''}), j = judge(r);
  console.log(`${j.long.toFixed(1)} s on the road; halted ${j.stops.length} times on the way, ${j.still.toFixed(2)} s in all, ${Math.round(j.worst)} ms at the longest; ${j.jumps} jumps; a step stands ${j.step.join(' / ')} ms (5, 50, 95 %); last seen at ${j.last[1]}; while they rested anyway ${j.calm.length} halts, ${Math.round(Math.max(0, ...j.calm.map(x => x[1])))} ms at the longest${others > 12 ? `\nThe computer was ${others} % busy with something else: measure again before you believe this` : ''}`);
  for (const [t, gap, a, b] of j.stops.sort((x, y) => y[1] - x[1]).slice(0, +(opt('lines') || 14)).sort((x, y) => x[0] - y[0])) console.log(`  ${t.toFixed(2).padStart(6)} s ${String(Math.round(gap)).padStart(5)} ms  ${a}${a === b ? '' : ' … ' + b}`); for (const s of r.said.filter(t => /EXCEPTION/.test(t)).slice(0, 3)) console.log('  |', s.slice(0, 200));
  process.exit(0);
}

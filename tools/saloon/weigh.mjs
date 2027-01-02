// What the saloon weighs on a phone, and when: node tools/saloon/weigh.mjs ["weather=rain" ...] [--size 390x844] [--ratio 3] [--desktop] [--limit 128] [--who 20] [--shots name] [--open] [--flags "--force_low_power_gpu"]
// Every texture, buffer, unpacked picture and canvas is counted as it comes and goes, beside the loading bar. Browsers do not
// give memory back at once, so there is a second sum in which everything that is let go stays another 300 ms: that one is what
// throws a page out of a phone. With --limit it fails when what stays at the end is more than so many MiB. --open also takes the
// notebook in hand, has a postcard come and sets fire to the poster, and says what the saloon weighs during each.
import {lab} from './lab.mjs';
import {pathToFileURL} from 'node:url';

const PROBE = `(() => {
  const L = top.__scale ||= {log: [], live: new Map(), gpu: 0, pics: 0, canvases: [], n: 0}, now = () => top.performance.now();
  const bar = () => { try { return +(top.document.getElementById('road')?.getAttribute('aria-valuenow') ?? (top.document.documentElement.classList.contains('shown') ? 101 : 0)); } catch { return 0; } };
  const who = () => { const s = (new Error().stack || '').split('\\n').slice(2).filter(l => !/vendor|__probe|<anonymous>/.test(l)); const m = s.map(l => l.match(/(\\w+\\.js)[^:]*:(\\d+)/)).filter(Boolean)[0]; return m ? m[1] + ':' + m[2] : /Ardens/.test(new Error().stack) ? 'emulator' : '?'; };
  const add = (key, kind, bytes, note) => { const was = L.live.get(key), more = bytes - (was?.bytes || 0); if (bytes > 0) { const e = {kind, bytes, who: was?.who || who(), note: was && more <= 0 ? was.note : was && /cube/.test(was.note) ? was.note : note}; L.live.set(key, e); if (more) L.log.push([now(), bar(), kind, more, e.who, e.note]); } else if (was) { L.live.delete(key); L.log.push([now(), bar(), was.kind, -was.bytes, was.who, was.note]); } }; Error.stackTraceLimit = 40;
  const SIZE = {}; const G = WebGL2RenderingContext, g = G.prototype, put = (n, ...names) => { for (const x of names) if (g[x] !== undefined) SIZE[g[x]] = n; };
  put(1, 'R8', 'RED', 'ALPHA', 'LUMINANCE', 'R8UI', 'STENCIL_INDEX8'); put(2, 'RG8', 'RG', 'R16F', 'RGB565', 'DEPTH_COMPONENT16', 'RGBA4', 'RGB5_A1'); put(4, 'RGBA8', 'RGBA', 'RGB8', 'RGB', 'SRGB8_ALPHA8', 'SRGB8', 'R11F_G11F_B10F', 'RGB9_E5', 'RGB10_A2', 'RG16F', 'R32F', 'R32UI', 'DEPTH_COMPONENT24', 'DEPTH_COMPONENT32F', 'DEPTH24_STENCIL8', 'DEPTH_COMPONENT', 'DEPTH_STENCIL'); put(8, 'RGBA16F', 'RGB16F', 'RG32F', 'RGBA16UI', 'DEPTH32F_STENCIL8'); put(16, 'RGBA32F', 'RGB32F', 'RGBA32UI', 'RGBA32I');
  const typed = (f, type) => SIZE[f] > 3 && type === g.HALF_FLOAT && f === g.RGBA ? 8 : SIZE[f] || 4;
  const state = gl => gl.__probe ||= {unit: 0, tex: {}, buf: {}, rb: null, id: ++L.n}, spot = (gl, t) => { const s = state(gl); return s.unit + ':' + (t >= g.TEXTURE_CUBE_MAP_POSITIVE_X && t <= g.TEXTURE_CUBE_MAP_NEGATIVE_Z ? g.TEXTURE_CUBE_MAP : t); };
  const wrap = (name, f) => { const old = g[name]; if (!old) return; g[name] = function __probe(...a) { const r = old.apply(this, a); try { f(this, a, r); } catch (e) { L.error = String(e); } return r; }; };
  wrap('activeTexture', (gl, [u]) => { state(gl).unit = u; }); wrap('bindTexture', (gl, [t, x]) => { state(gl).tex[spot(gl, t)] = x; }); wrap('bindRenderbuffer', (gl, [, x]) => { state(gl).rb = x; }); wrap('bindBuffer', (gl, [t, x]) => { state(gl).buf[t] = x; });
  const at = (gl, t) => state(gl).tex[spot(gl, t)], chain = (w, h, d, n, deep) => { let s = 0; for (let i = 0; i < n; i++) s += Math.max(1, w >> i) * Math.max(1, h >> i) * (deep ? Math.max(1, d >> i) : d); return s; };
  wrap('texStorage2D', (gl, [t, n, f, w, h]) => { const x = at(gl, t); add(x, 'gpu', chain(w, h, t === g.TEXTURE_CUBE_MAP ? 6 : 1, n) * typed(f), w + 'x' + h + (t === g.TEXTURE_CUBE_MAP ? ' cube' : '')); });
  wrap('texStorage3D', (gl, [t, n, f, w, h, d]) => add(at(gl, t), 'gpu', chain(w, h, d, n, t === g.TEXTURE_3D) * typed(f), w + 'x' + h + 'x' + d));
  const image = (gl, t, l, f, w, h, d, type) => { const x = at(gl, t); if (!x) return; const p = x.__parts ||= {}; p[t + ':' + l] = w * h * d * typed(f, type); x.__first = p; add(x, 'gpu', Object.values(p).reduce((a, b) => a + b, 0), w + 'x' + h + (d > 1 ? 'x' + d : '') + (t >= g.TEXTURE_CUBE_MAP_POSITIVE_X && t <= g.TEXTURE_CUBE_MAP_NEGATIVE_Z ? ' cube' : '')); };
  wrap('texImage2D', (gl, a) => { if (a.length > 6) image(gl, a[0], a[1], a[2], a[3], a[4], 1, a[7]); else { const s = a[5]; image(gl, a[0], a[1], a[2], s.videoWidth || s.naturalWidth || s.width, s.videoHeight || s.naturalHeight || s.height, 1, a[4]); } });
  wrap('texImage3D', (gl, a) => image(gl, a[0], a[1], a[2], a[3], a[4], a[5], a[8]));
  wrap('generateMipmap', (gl, [t]) => { const x = at(gl, t); if (!x?.__first || x.__mips) return; x.__mips = true; const e = L.live.get(x); if (e && Object.keys(x.__first).every(k => k.endsWith(':0'))) add(x, 'gpu', e.bytes * 4 / 3, e.note); });
  wrap('renderbufferStorage', (gl, [, f, w, h]) => add(state(gl).rb, 'gpu', w * h * (SIZE[f] || 4), w + 'x' + h)); wrap('renderbufferStorageMultisample', (gl, [, n, f, w, h]) => add(state(gl).rb, 'gpu', w * h * (SIZE[f] || 4) * Math.max(1, n), w + 'x' + h + ' x' + n));
  wrap('bufferData', (gl, [t, d]) => add(state(gl).buf[t], 'buffers', typeof d === 'number' ? d : d?.byteLength || 0, 'buffer'));
  for (const n of ['deleteTexture', 'deleteRenderbuffer', 'deleteBuffer']) wrap(n, (gl, [x]) => { if (x) add(x, '', 0); });
  const cib = window.createImageBitmap; window.createImageBitmap = async function (...a) { const from = who(), b = await cib.apply(this, a); add(b, 'pictures', b.width * b.height * 4, b.width + 'x' + b.height); const e = L.live.get(b); if (e) { e.who = from; L.log.at(-1)[4] = from; } return b; };
  const close = ImageBitmap.prototype.close; ImageBitmap.prototype.close = function () { add(this, '', 0); return close.call(this); };
  const make = Document.prototype.createElement; Document.prototype.createElement = function (n, ...o) { const e = make.call(this, n, ...o); if (/^canvas$/i.test(n)) L.canvases.push([new WeakRef(e), who()]); return e; };
  L.canvas = () => { const all = [...document.querySelectorAll('canvas')].map(c => ['page #' + c.id, c.width, c.height]); for (const f of document.querySelectorAll('iframe')) try { for (const c of f.contentDocument.querySelectorAll('canvas')) all.push(['emulator', c.width, c.height]); } catch {} for (const [r, w] of L.canvases) { const c = r.deref(); if (c && !c.isConnected) all.push([w, c.width, c.height]); } return all.filter(c => c[1] * c[2] > 1e4); };
})();`;

export const IPHONE = 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_7 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/26.0 Mobile/15E148 Safari/604.1';
const M = 2 ** 20, mib = b => (b / M).toFixed(1).padStart(7);
export async function weigh(query = '', {size = [390, 844], ratio = 3, desktop = false, flags = [], before, after, settle = 3500} = {}) {
  const l = await lab({size, ratio, log: false, flags}); let beat;
  try {
    if (!desktop) { await l.send('Emulation.setUserAgentOverride', {userAgent: IPHONE, platform: 'iPhone'}); await l.resize(...size, ratio, true); await l.send('Emulation.setTouchEmulationEnabled', {enabled: true, maxTouchPoints: 5}); }
    await l.send('Page.addScriptToEvaluateOnNewDocument', {source: PROBE}); await before?.(l);
    const heap = []; let busy = false; beat = setInterval(async () => { if (busy) return; busy = true; try { const h = await l.send('Runtime.getHeapUsage'), at = await l.eval('[performance.now(), +(document.getElementById("road")?.getAttribute("aria-valuenow") ?? 101)]'); heap.push([...at, h.usedSize + (h.backingStorageSize || 0)]); } catch {} busy = false; }, 150);
    await l.go('docs/index.html?' + query); await l.until('!!window.saloon || !document.documentElement.classList.contains("deep")', 60000); await new Promise(r => setTimeout(r, settle)); await after?.(l); clearInterval(beat);
    const d = await l.eval('({log: __scale.log, error: __scale.error, canvas: __scale.canvas(), live: [...__scale.live.values()], deep: document.documentElement.classList.contains("deep"), step: window.saloon?.step, at: performance.now(), pre: document.querySelector("body > pre")?.textContent})');
    return {...d, heap, said: [...new Set(l.said)].filter(s => /EXCEPTION|rror|GL_|painted|Without it/i.test(s) && !/favicon|X3595|X4000/.test(s))};
  } finally { clearInterval(beat); await l.close(); }
}

// The sums over time: what is there, and what is there if everything let go stays another moment
export function sums(log, lag = 300) {
  const ev = []; for (const [t, bar, , bytes] of log) { ev.push([t, bar, bytes, 0]); ev.push([bytes < 0 ? t + lag : t, bar, 0, bytes]); } ev.sort((a, b) => a[0] - b[0]);
  let a = 0, b = 0; const at = new Map(), top = {now: 0, late: 0, bar: 0, t: 0}; for (const [t, bar, x, y] of ev) { a += x; b += y; const m = at.get(bar) || {now: 0, late: 0, t}; m.now = Math.max(m.now, a); m.late = Math.max(m.late, b); at.set(bar, m); if (b > top.late) Object.assign(top, {late: b, bar, t}); top.now = Math.max(top.now, a); } return {at, top, rest: a};
}

const OPEN = [ // what, how, and how it ends; how long
  ['notebook', 'void saloon.book.show()', 'void saloon.book.hide()', 5000],
  ['postcard', `import(new URL('arcade/saloon/trip.js', location.href)).then(m => void saloon.encore.cards.arrive(m.invent(5, 400)))`, 'void saloon.encore.cards.away()', 6000],
  ['fire', '(b => void b.light(saloon.eye.at.clone().set(0, -.15, 0).applyMatrix4(b.back.clone().invert())))(saloon.play.burn)', 'void saloon.play.burn.forget()', 4000],
];

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const args = process.argv.slice(2), opt = (n, flag) => { const i = args.indexOf('--' + n); if (i < 0) return; return flag ? !!args.splice(i, 1) : args.splice(i, 2)[1]; };
  const size = (opt('size') || '390x844').split('x').map(Number), ratio = +(opt('ratio') || 3), desktop = opt('desktop', true), open = opt('open', true), limit = +(opt('limit') || 0), many = +(opt('who') || 16), shots = opt('shots'), flags = (opt('flags') || '').split(' ').filter(Boolean); let bad = false;
  await Promise.all((args.length ? args : ['weather=clear&time=evening']).map(async (q, i) => {
    const out = [], say = s => out.push(s);
    try {
      const d = await weigh(q, {size, ratio, desktop, flags, after: async l => { if (shots) await l.shot(`${shots}-${i}.png`); if (open) for (const [what, js, off, t] of OPEN) { const weight = `[...__scale.live.values()].reduce((s, e) => s + e.bytes, 0)`; await l.eval(js); let most = 0; for (let n = 0; n < t / 250; n++) { await new Promise(r => setTimeout(r, 250)); most = Math.max(most, await l.eval(weight)); } if (shots) await l.shot(`${shots}-${i}-${what}.png`); await l.eval(off); await new Promise(r => setTimeout(r, 1500)); say(`  ${what.padEnd(9)} ${mib(most)} MiB at most, ${mib(await l.eval(weight))} afterwards`); } }}), {at, top, rest} = sums(d.log), kinds = {}; for (const e of d.live) kinds[e.kind] = (kinds[e.kind] || 0) + e.bytes; const canvas = d.canvas.reduce((s, c) => s + c[1] * c[2] * 4, 0), churn = d.log.reduce((s, e) => s + Math.max(0, e[3]), 0);
      say(`\n${q} ${size.join('x')}@${ratio}  ${d.deep ? 'saloon, step ' + d.step : 'PAINTED'}, ${(d.at / 1000).toFixed(1)} s`);
      say(`  stays ${mib(rest)} MiB (${Object.entries(kinds).map(([k, v]) => k + mib(v)).join(', ')}), canvases ${mib(canvas)} | peak ${mib(top.now)}, and ${mib(top.late)} if nothing is given back at once, at ${top.bar} % | passed through ${mib(churn)}`);
      const heap = new Map(); for (const [, b, h] of d.heap) heap.set(b, Math.max(heap.get(b) || 0, h)); say('  bar    at s    peak   late   script'); for (const [b, m] of [...at].sort((a, b) => a[0] - b[0])) say(`  ${String(b).padStart(3)} ${(m.t / 1000).toFixed(2).padStart(7)} ${mib(m.now)}${mib(m.late)} ${heap.has(b) ? mib(heap.get(b)) : ''}`);
      const by = new Map(); for (const e of d.live) { const k = `${e.who} ${e.note}`, w = by.get(k) || [0, 0]; w[0] += e.bytes; w[1]++; by.set(k, w); } say('  what stays:'); for (const [k, [b, n]] of [...by].sort((a, b) => b[1][0] - a[1][0]).slice(0, many)) say(`  ${mib(b)}  ${String(n).padStart(3)} × ${k}`);
      const gone = new Map(); for (const e of d.log) if (e[3] > 0) { const k = `${e[2]} ${e[4]} ${e[5]}`, w = gone.get(k) || [0, 0]; w[0] += e[3]; w[1]++; gone.set(k, w); } say('  what passed through:'); for (const [k, [b, n]] of [...gone].sort((a, b) => b[1][0] - a[1][0]).slice(0, many)) say(`  ${mib(b)}  ${String(n).padStart(3)} × ${k}`);
      say('  canvases: ' + d.canvas.map(c => `${c[0]} ${c[1]}x${c[2]}`).join(', ')); for (const s of d.said.slice(0, 5)) say('  | ' + s.slice(0, 300)); if (d.error) say('  probe: ' + d.error); if (!d.deep || limit && rest / M > limit) { bad = true; say(`  TOO HEAVY${d.deep ? `: more than ${limit} MiB` : ', or broken'}`); }
    } catch (e) { bad = true; say(q + ' ' + e.message.slice(0, 600)); }
    console.log(out.join('\n'));
  }));
  process.exit(bad ? 1 : 0);
}

// A headless Chrome with a real graphics card, a small web server and nothing else.
import http from 'node:http';
import {spawn} from 'node:child_process';
import {createReadStream, existsSync, mkdirSync, mkdtempSync, rmSync, statSync, writeFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import path from 'node:path';
import {fileURLToPath} from 'node:url';

export const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../..');
const TYPES = {html: 'text/html', js: 'text/javascript', mjs: 'text/javascript', css: 'text/css', wasm: 'application/wasm', png: 'image/png', webp: 'image/webp', json: 'application/json', woff: 'font/woff'};
const CHROME = [process.env.BROWSER_PATH, 'C:/Program Files/Google/Chrome/Application/chrome.exe', '/usr/bin/google-chrome', '/usr/bin/chromium', '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'].find(f => f && existsSync(f));

export async function lab({root = ROOT, size = [1600, 900], ratio = 1, flags = [], log = true, save} = {}) {
  const server = http.createServer((q, s) => {
    const url = new URL(q.url, 'http://x');
    if (q.method === 'POST' && save) { const parts = []; q.on('data', d => parts.push(d)); q.on('end', () => { save(decodeURIComponent(url.pathname.slice(1)), Buffer.concat(parts)); s.end('ok'); }); return; }
    let f = path.join(root, decodeURIComponent(url.pathname)); if (existsSync(f) && statSync(f).isDirectory()) f = path.join(f, 'index.html');
    if (!f.startsWith(root) || !existsSync(f)) { s.writeHead(404); return s.end(); }
    s.writeHead(200, {'Content-Type': TYPES[f.split('.').pop()] || 'application/octet-stream', 'Content-Length': statSync(f).size, 'Cache-Control': 'no-store'}); createReadStream(f).pipe(s);
  });
  await new Promise(r => server.listen(0, '127.0.0.1', r));
  const home = `http://127.0.0.1:${server.address().port}/`, profile = mkdtempSync(path.join(tmpdir(), 'saloon-lab-'));
  const child = spawn(CHROME, ['--headless=new', '--remote-debugging-port=0', '--user-data-dir=' + profile, '--no-first-run', '--no-default-browser-check', '--mute-audio', '--hide-scrollbars', '--force-color-profile=srgb', '--ignore-gpu-blocklist', '--enable-gpu', '--disable-background-timer-throttling', '--disable-renderer-backgrounding', `--window-size=${size}`, ...flags, 'about:blank'], {stdio: ['ignore', 'ignore', 'pipe']});
  const address = await new Promise((r, no) => { let t = ''; child.stderr.on('data', d => { t += d; const m = t.match(/DevTools listening on (ws:\S+)/); if (m) r(m[1]); }); setTimeout(() => no(new Error('no browser\n' + t)), 20000); });
  const ws = new WebSocket(address), wait = new Map(); await new Promise((r, no) => { ws.onopen = r; ws.onerror = no; });
  let id = 0, session, ear; const said = [];
  const send = (method, params = {}) => new Promise((r, no) => { wait.set(++id, [r, no, method]); ws.send(JSON.stringify({id, method, params, ...(session ? {sessionId: session} : {})})); });
  let loaded = () => {};
  ws.onmessage = e => {
    const m = JSON.parse(e.data); if (m.id) { const [r, no, what] = wait.get(m.id); wait.delete(m.id); return m.error ? no(new Error(what + ' ' + m.error.message)) : r(m.result); }
    ear?.(m.method, m.params);
    let t; if (m.method === 'Runtime.consoleAPICalled') t = m.params.args.map(a => a.value ?? a.description).join(' '); if (m.method === 'Runtime.exceptionThrown') t = 'EXCEPTION ' + (m.params.exceptionDetails.exception?.description || m.params.exceptionDetails.text); if (m.method === 'Log.entryAdded') t = m.params.entry.text + ' ' + (m.params.entry.url || '');
    if (t) { said.push(t); if (log) console.log('  |', t.slice(0, 1800)); } if (m.method === 'Page.loadEventFired') loaded();
  };
  const {targetInfos} = await send('Target.getTargets'); session = (await send('Target.attachToTarget', {targetId: targetInfos.find(t => t.type === 'page').targetId, flatten: true})).sessionId;
  for (const d of ['Page', 'Runtime', 'Log']) await send(d + '.enable');
  const resize = (w, h, r = 1, mobile = false) => send('Emulation.setDeviceMetricsOverride', {width: w, height: h, deviceScaleFactor: r, mobile});
  await resize(...size, ratio);
  await send('Emulation.setFocusEmulationEnabled', {enabled: true}); // or the page thinks somebody works elsewhere, and holds back
  return {
    home, said, send, resize, listen(f) { ear = f; },
    async go(url) { const there = new Promise(r => { loaded = r; }); await send('Page.navigate', {url: home + url}); await there; },
    async eval(js) { const r = await send('Runtime.evaluate', {expression: `(async()=>(${js}))()`, awaitPromise: true, returnByValue: true}); if (r.exceptionDetails) throw new Error(r.exceptionDetails.exception?.description || r.exceptionDetails.text); return r.result.value; },
    async until(js, ms = 60000) { const end = Date.now() + ms; while (!await this.eval(js)) { if (said.some(t => /^EXCEPTION|has already been declared|SyntaxError/.test(t))) throw new Error('the page broke'); if (Date.now() > end) throw new Error('waited in vain for ' + js); await new Promise(r => setTimeout(r, 60)); } },
    async shot(file) { mkdirSync(path.dirname(path.resolve(file)), {recursive: true}); writeFileSync(file, Buffer.from((await send('Page.captureScreenshot', {format: file.endsWith('png') ? 'png' : 'jpeg', ...(file.endsWith('png') ? {} : {quality: 92})})).data, 'base64')); },
    async close() { try { session = undefined; await Promise.race([send('Browser.close'), new Promise(r => setTimeout(r, 2000))]); } catch {} await Promise.race([new Promise(r => child.exitCode === null ? child.on('exit', r) : r()), new Promise(r => setTimeout(r, 3000))]); child.kill(); server.close(); server.closeAllConnections?.(); try { rmSync(profile, {recursive: true, force: true, maxRetries: 4}); } catch {} },
  };
}

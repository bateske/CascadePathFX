// Open the browser arcade in a real browser, press its buttons and take pictures.
//
//   node tools/tests/arcade.mjs --size 1440x900 "ready; shot splash.png; click #start; wait 4000; shot play.png"
//   node tools/tests/arcade.mjs --size 375x812@3 --touch "ready; tap #start; wait 3000; hold #buttonA 500; shot a.png"
//   node tools/tests/arcade.mjs --browser firefox --size 1280x720 "ready; click #start; wait 3000; shot f.png"
//
// Steps, separated by semicolons:
//   ready              wait until the cartridge is loaded          wait MS
//   click SEL          press the middle of an element and let go   tap SEL    the same
//   down SEL / up SEL  press / let go. With --touch every element  hold SEL MS
//                      has a finger of its own, so several can be down at once
//   drag SEL DX DY MS  press, move by a share of its size, keep it there, let go
//   pull SEL DX DY     press and move, but do not let go. Pull again to go on from there
//   key CODE [MS]      press a key: ArrowUp, KeyZ, Enter...        keydown CODE / keyup CODE
//   size WxH           change the window (not in Firefox)          reload
//   shot FILE          the page as a PNG                           screen FILE   only the game, 512x256
//   eval JS            print the result (no semicolons in it)      log           what the console said
//   eval @FILE         the same with a script from a file          expect JS     fail unless it is true
//
// It serves docs/ itself and gives every run a fresh profile.
//   --touch, --reduced      fingers instead of a mouse, a visitor who wants less motion
//   --profile DIR           keep the saves from run to run
//   --root DIR, --url URL   serve another folder, or open a page that is already live
//   --missing NAME          answer 404 for one file
//   --stall NAME            begin to send one file and never finish
//   --slow KBPS             a bad line
//   --zip                   compress the cartridge, as GitHub Pages does
//   --flag X                hand X to Chrome or Edge, such as --flag --disable-3d-apis
import http from 'node:http';
import {spawn} from 'node:child_process';
import {createReadStream, existsSync, mkdtempSync, mkdirSync, readFileSync, rmSync, statSync, writeFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import path from 'node:path';
import {gzipSync} from 'node:zlib';
import {fileURLToPath} from 'node:url';

const args = process.argv.slice(2), opt = {browser: 'chrome', size: '1280x800', root: null, url: null, profile: null, missing: null, stall: null, slow: 0, flag: [], touch: false, reduced: false, zip: false};
let steps = '';
while (args.length) {
  const a = args.shift();
  if (a === '--touch' || a === '--reduced' || a === '--zip') opt[a.slice(2)] = true;
  else if (a === '--flag') opt.flag.push(args.shift());
  else if (a.startsWith('--')) opt[a.slice(2)] = args.shift();
  else steps += (steps ? ';' : '') + a;
}
const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.resolve(opt.root || path.join(here, '../../docs'));
const sleep = ms => new Promise(r => setTimeout(r, ms));
const TYPES = {html: 'text/html', js: 'text/javascript', css: 'text/css', wasm: 'application/wasm', png: 'image/png', webp: 'image/webp',
  gif: 'image/gif', svg: 'image/svg+xml', ttf: 'font/ttf', woff: 'font/woff', json: 'application/json'};
const server = http.createServer((q, s) => {
  let f = path.join(root, decodeURIComponent(new URL(q.url, 'http://x').pathname));
  if (existsSync(f) && statSync(f).isDirectory()) f = path.join(f, 'index.html');
  if (!f.startsWith(root) || !existsSync(f) || path.basename(f) === opt.missing) { s.writeHead(404); return s.end(); }
  if (opt.zip && f.endsWith('.arduboy')) {
    const all = gzipSync(readFileSync(f), {level: 1});
    s.writeHead(200, {'Content-Type': 'application/octet-stream', 'Content-Length': all.length, 'Content-Encoding': 'gzip', 'Cache-Control': 'no-store'});
    return (async () => {
      for (let i = 0; i < all.length && !s.destroyed; i += 65536) { s.write(all.subarray(i, i+65536)); if (opt.slow) await sleep(65536/opt.slow); }
      s.end();
    })().catch(() => s.destroy());
  }
  s.writeHead(200, {'Content-Type': TYPES[f.split('.').pop()] || 'application/octet-stream', 'Content-Length': statSync(f).size, 'Cache-Control': 'no-store'});
  if (path.basename(f) === opt.stall) return s.write(Buffer.alloc(1000));
  if (!opt.slow) return createReadStream(f).pipe(s);
  (async () => {
    for await (const part of createReadStream(f, {highWaterMark: 16384})) { if (s.destroyed) return; s.write(part); await sleep(16384/opt.slow); }
    s.end();
  })().catch(() => s.destroy());
});
// Saves belong to an address, so a kept profile needs the same port every time.
await new Promise((r, no) => server.on('error', no).listen(opt.profile ? 18480 : 0, '127.0.0.1', r));
const home = opt.url || `http://127.0.0.1:${server.address().port}/`;
const places = {
  chrome: ['C:/Program Files/Google/Chrome/Application/chrome.exe', '/usr/bin/google-chrome', '/usr/bin/chromium', '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'],
  edge: ['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', 'C:/Program Files/Microsoft/Edge/Application/msedge.exe', '/usr/bin/microsoft-edge'],
  firefox: ['C:/Program Files/Mozilla Firefox/firefox.exe', '/usr/bin/firefox', '/Applications/Firefox.app/Contents/MacOS/firefox'],
};
const exe = process.env.BROWSER_PATH || places[opt.browser].find(existsSync);
if (!exe) throw new Error('no ' + opt.browser + ' here. Set BROWSER_PATH.');
const profile = opt.profile ? path.resolve(opt.profile) : mkdtempSync(path.join(tmpdir(), 'saloon-'));
mkdirSync(profile, {recursive: true});
let [, W, H, R] = opt.size.match(/^(\d+)x(\d+)(?:@([\d.]+))?$/);
[W, H, R] = [+W, +H, +(R || 1)];
const fox = opt.browser === 'firefox', said = [];
const child = spawn(exe, fox
  ? ['--headless', '--no-remote', '--profile', profile, '--remote-debugging-port', '0', '--width', W, '--height', H]
  : ['--headless=new', '--remote-debugging-port=0', '--user-data-dir=' + profile, '--no-first-run', '--no-default-browser-check', '--mute-audio',
     '--hide-scrollbars', '--force-color-profile=srgb', `--window-size=${W},${H}`, ...opt.flag, 'about:blank'], {stdio: ['ignore', 'ignore', 'pipe'], env: {...process.env, MOZ_HEADLESS_WIDTH: W, MOZ_HEADLESS_HEIGHT: H}});
const address = await new Promise((r, no) => {
  let text = '';
  child.stderr.on('data', d => { text += d; const m = text.match(/(?:DevTools|BiDi) listening on (ws:\S+)/); if (m) r(m[1]); });
  child.on('exit', c => no(new Error('browser left with ' + c + '\n' + text)));
  setTimeout(() => no(new Error('browser did not answer\n' + text)), 30000);
});
const ws = new WebSocket(fox ? address + '/session' : address), waiting = new Map(), heard = [];
await new Promise((r, no) => { ws.onopen = r; ws.onerror = no; });
let id = 0;
ws.onmessage = e => {
  const m = JSON.parse(e.data);
  if (m.id && waiting.has(m.id)) {
    const [r, no, what] = waiting.get(m.id);
    waiting.delete(m.id);
    (m.error ? no(new Error(what + ': ' + (m.message || JSON.stringify(m.error)))) : r(m.result));
  } else for (const f of heard) f(m);
};
let session;
const send = (method, params = {}) => new Promise((r, no) => {
  waiting.set(++id, [r, no, method]);
  ws.send(JSON.stringify({id, method, params, ...(session ? {sessionId: session} : {})}));
});

// ---- the two dialects: DevTools for Chrome and Edge, WebDriver BiDi for Firefox
let page, started = false;
if (fox) {
  await send('session.new', {capabilities: {}});
  await send('session.subscribe', {events: ['log.entryAdded']});
  heard.push(m => { if (m.method === 'log.entryAdded') said.push(`${m.params.level}: ${m.params.text}`); });
  const context = (await send('browsingContext.getTree')).contexts[0].context;
  const act = (type, actions, who = type, parameters) => send('input.performActions', {context, actions: [{type, id: who, ...(parameters ? {parameters} : {}), actions}]});
  const KEYS = {ArrowUp: '\uE013', ArrowDown: '\uE015', ArrowLeft: '\uE012', ArrowRight: '\uE014', Enter: '\uE006', Space: ' ', Escape: '\uE00C', Tab: '\uE004'};
  const value = c => KEYS[c] || c.replace(/^Key|^Digit/, '').toLowerCase(), finger = {pointerType: opt.touch ? 'touch' : 'mouse'};
  page = {
    // Changing the size later would need system access, which a test has no business having.
    resize: async () => { if (started) throw new Error('Firefox keeps the size it was started with'); started = true; },
    go: url => send('browsingContext.navigate', {context, url, wait: 'complete'}),
    async eval(js) {
      const r = await send('script.evaluate', {expression: `(async()=>JSON.stringify(await (${js})))()`, target: {context}, awaitPromise: true, userActivation: false});
      if (r.type === 'exception') throw new Error(r.exceptionDetails.text);
      return r.result.value === undefined ? undefined : JSON.parse(r.result.value);
    },
    press: (x, y, who) => act('pointer', [{type: 'pointerMove', x: Math.round(x), y: Math.round(y)}, {type: 'pointerDown', button: 0}], opt.touch ? who : 'mouse', finger),
    move: (x, y, who) => act('pointer', [{type: 'pointerMove', x: Math.round(x), y: Math.round(y)}], opt.touch ? who : 'mouse', finger),
    release: who => act('pointer', [{type: 'pointerUp', button: 0}], opt.touch ? who : 'mouse', finger),
    key: (code, down) => act('key', [{type: down ? 'keyDown' : 'keyUp', value: value(code)}]),
    shot: async clip => Buffer.from((await send('browsingContext.captureScreenshot', {context, ...(clip ? {clip: {type: 'box', ...clip}} : {})})).data, 'base64'),
  };
} else {
  const {targetInfos} = await send('Target.getTargets');
  session = (await send('Target.attachToTarget', {targetId: targetInfos.find(t => t.type === 'page').targetId, flatten: true})).sessionId;
  heard.push(m => {
    if (m.method === 'Runtime.consoleAPICalled') said.push(`${m.params.type}: ${m.params.args.map(a => a.value ?? a.description).join(' ')}`);
    if (m.method === 'Runtime.exceptionThrown') said.push('exception: ' + (m.params.exceptionDetails.exception?.description || m.params.exceptionDetails.text));
    if (m.method === 'Log.entryAdded') said.push(`${m.params.entry.level}: ${m.params.entry.text} ${m.params.entry.url || ''}`);
  });
  for (const d of ['Page', 'Runtime', 'Log']) await send(d + '.enable');
  if (opt.reduced) await send('Emulation.setEmulatedMedia', {features: [{name: 'prefers-reduced-motion', value: 'reduce'}]});
  if (opt.touch) await send('Emulation.setTouchEmulationEnabled', {enabled: true, maxTouchPoints: 5});
  let at = [0, 0], count = 0;
  const fingers = new Map();
  const mouse = (type, x, y) => send('Input.dispatchMouseEvent', {type, x, y, button: 'left', buttons: type === 'mouseReleased' ? 0 : 1, clickCount: 1});
  const touch = (type, points) => send('Input.dispatchTouchEvent', {type, touchPoints: points});
  const TEXT = {Enter: '\r', Space: ' '}; // Without its text a key does not press the button in focus.
  const VK = {ArrowLeft: 37, ArrowUp: 38, ArrowRight: 39, ArrowDown: 40, Enter: 13, Space: 32, Escape: 27, Tab: 9};
  page = {
    resize: () => send('Emulation.setDeviceMetricsOverride', {width: W, height: H, deviceScaleFactor: R, mobile: opt.touch}),
    go: async url => { const there = new Promise(r => heard.push(m => m.method === 'Page.loadEventFired' && r())); await send('Page.navigate', {url}); await there; },
    async eval(js) {
      const r = await send('Runtime.evaluate', {expression: `(async()=>(${js}))()`, awaitPromise: true, returnByValue: true});
      if (r.exceptionDetails) throw new Error(r.exceptionDetails.exception?.description || r.exceptionDetails.text);
      return r.result.value;
    },
    press: async (x, y, who) => {
      if (!opt.touch) { at = [x, y]; await mouse('mouseMoved', x, y); return mouse('mousePressed', x, y); }
      fingers.set(who, {x, y, id: count++});
      return touch('touchStart', [...fingers.values()]);
    },
    move: async (x, y, who) => {
      if (!opt.touch) { at = [x, y]; return mouse('mouseMoved', x, y); }
      Object.assign(fingers.get(who), {x, y});
      return touch('touchMove', [...fingers.values()]);
    },
    release: async who => {
      if (!opt.touch) return mouse('mouseReleased', ...at);
      const gone = fingers.get(who);
      fingers.delete(who);
      return touch('touchEnd', fingers.size ? [gone] : []); // Names the finger that leaves.
    },
    key: (code, down) => send('Input.dispatchKeyEvent', {type: !down ? 'keyUp' : TEXT[code] ? 'keyDown' : 'rawKeyDown', code,
      key: code === 'Space' ? ' ' : code.replace(/^Key/, '').toLowerCase().replace(/^(arrow|enter|escape|tab)/, () => code), ...(down && TEXT[code] ? {text: TEXT[code]} : {}),
      windowsVirtualKeyCode: VK[code] || code.charCodeAt(code.length-1)}),
    shot: async clip => Buffer.from((await send('Page.captureScreenshot', {format: 'png', ...(clip ? {clip: {...clip, scale: 1}} : {})})).data, 'base64'),
  };
}
const box = async s => {
  const r = await page.eval(`(()=>{const e=document.querySelector(${JSON.stringify(s)});if(!e)return null;const b=e.getBoundingClientRect();return {x:b.x,y:b.y,width:b.width,height:b.height}})()`);
  if (!r) throw new Error('nothing matches ' + s);
  return r;
};
const middle = async s => { const b = await box(s); return [b.x + b.width/2, b.y + b.height/2]; };
const save = (f, data) => { mkdirSync(path.dirname(path.resolve(f)), {recursive: true}); writeFileSync(f, data); console.log('wrote', f); };
const pulled = new Set();
let bad = 0;
try {
  await page.resize();
  await page.go(home);
  for (const step of steps.split(';').map(s => s.trim()).filter(Boolean)) {
    const [what, ...rest] = step.split(/\s+/), [a, b, c, d] = rest;
    if (what === 'ready') {
      const until = Date.now() + 60000;
      while (!await page.eval(`document.body.classList.contains('ready')||document.body.classList.contains('failed')`)) {
        if (Date.now() > until) throw new Error('never got ready');
        await sleep(100);
      }
    } else if (what === 'wait') await sleep(+a);
    else if (what === 'click' || what === 'tap') { await page.press(...await middle(a), a); await sleep(60); await page.release(a); }
    else if (what === 'down') await page.press(...await middle(a), a);
    else if (what === 'up') { await page.release(a); pulled.delete(a); }
    else if (what === 'hold') { await page.press(...await middle(a), a); await sleep(+b); await page.release(a); }
    else if (what === 'drag' || what === 'pull') {
      const r = await box(a), [x, y] = await middle(a);
      if (!pulled.has(a)) await page.press(x, y, a);
      await page.move(x + b*r.width, y + c*r.height, a);
      if (what === 'pull') pulled.add(a);
      else { await sleep(+(d || 300)); await page.release(a); }
    } else if (what === 'key') { await page.key(a, true); await sleep(+(b || 60)); await page.key(a, false); }
    else if (what === 'keydown') await page.key(a, true);
    else if (what === 'keyup') await page.key(a, false);
    else if (what === 'size') { [W, H] = a.split('x').map(Number); await page.resize(); }
    else if (what === 'reload') await page.go(home);
    else if (what === 'shot') save(a, await page.shot());
    else if (what === 'screen') save(a, await page.shot(await box('#player')));
    else if (what === 'eval') console.log(JSON.stringify(await page.eval(a[0] === '@' ? readFileSync(a.slice(1), 'utf8') : rest.join(' '))));
    else if (what === 'expect') {
      const good = await page.eval(rest.join(' '));
      if (!good) bad = 1;
      console.log(good ? 'ok   ' : 'WRONG', rest.join(' '));
    }
    else if (what === 'log') console.log(said.length ? said.join('\n') : 'console: nothing');
    else throw new Error('what is ' + what + '?');
  }
} catch (e) {
  bad = 1;
  console.error('FAILED', e.message, said.length ? '\n' + said.join('\n') : '');
}
try { await Promise.race([fox ? send('browser.close') : (session = undefined, send('Browser.close')), sleep(3000)]); } catch {}
await Promise.race([new Promise(r => child.exitCode === null ? child.on('exit', r) : r()), sleep(4000)]);
child.kill();
server.close();
if (!opt.profile) try { rmSync(profile, {recursive: true, force: true, maxRetries: 5}); } catch {}
process.exit(bad);

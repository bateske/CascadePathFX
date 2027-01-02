// The saloon as a film set. This draws; saloon.js still owns the doors, the keys and the game, and
// if anything here cannot work, the painted saloon is still standing behind it.
import * as T from './vendor/three.js';
import {Stage, Eye, prime, patient, SOURCES as STAGE} from './stage.js';
import {trial, TRIAL, rate, thin, saving, Mood} from './pace.js';
import {Film, SOURCES as FILM, LEAN} from './film.js';
import {Sky, SOURCES as WEATHERS, STORM} from './weather.js';
import {Day, today, WEATHER, PICTURE} from './days.js';
import {Trail} from './trail.js';
import {Weeds, SOURCES as WEEDS} from './weed.js';
import {Sound} from './sound.js';
import {Touch} from './touch.js';
import {Dust, SOURCES as DUST} from './dust.js';
import {sources as burns} from './burn.js';
import {Glove} from './glove.js';
import {Encore} from './encore.js';
import {Jubilee} from './jubilee.js';
import {sources as tips} from './tips.js';
import {sources as sheets} from './sheets.js';
import {sources as cards} from './cards.js';
import {Notebook, sources as notebook} from './notebook.js';
import {Puffs, sources as puffing} from './puff.js';
import {Room} from './room.js';
import {sources as brewing, large as tracing} from './mug.js';
import {Beer, sources as pouring} from './beer.js';
import {Stupor, ENOUGH} from './stupor.js';
import {Ember} from './ember.js';
import {SIZES, TOP, ALIVE, begun, wish, size, lean, small, less, leave} from './phones.js';
import {thrifty} from './larder.js';

const root = document.documentElement, body = document.body, id = n => document.getElementById(n), Q = new URLSearchParams(location.search), V = (x, y, z) => new T.Vector3(x, y, z);
const calm = matchMedia('(prefers-reduced-motion: reduce)'), touch = matchMedia('(hover: none) and (pointer: coarse)');
const mix = (a, b, k) => a + (b - a) * k, sat = x => Math.max(0, Math.min(1, x)), ease = x => { x = sat(x); return x * x * x * (x * (x * 6 - 15) + 10); };
let renderer = null;
const giveUp = why => { if (dead) return; console.info('The painted saloon it is:', why); dead = true; note('painted: ' + why); if (lean && /away|slow|stood still/.test(why)) worse(); alive(false); if (root.classList.contains('down')) { if (body.classList.contains('playing')) window.cabinet.night(); window.cabinet.morning(); } root.classList.remove('deep', 'shown', 'down', 'closeup', 'reading', 'looking', 'there'); body.style.cursor = ''; film?.remove(); if (renderer) setTimeout(() => { renderer.dispose(); if (!renderer.getContext().isContextLost()) renderer.forceContextLoss(); }); /* the card gets its room back */ window.cabinet.notebook = null; window.cabinet.through(null); id('guide').classList.remove('bound'); told('room', 1); told('warm', 1); road?.gone.then(() => road.lift()); document.getElementById('glove')?.remove(); body.classList.remove('gloved'); ears?.mute(true); window.cabinet.room(body.classList.contains('playing') ? 1 : 0); };
let dead = false, film = id('film'), ears = null; const road = window.road, told = (what, share) => road?.part(what, share);
// Phones and tablets are quick, but a page that takes too much room is thrown out by them without a word. They get a lean saloon, in a size they can bear (phones.js)
const phone = window.phone;
// and if a visit ends without a goodbye while somebody is looking, the next one takes less: one size down, in the end the painted saloon.
// Before everything heavy the page writes down what it is about to do. So the next visit knows where the last one came to its end, and ?why says it
let health = begun, stage = '', up = 0, fell = wish < 0 ? health.fell : 0; if (lean) thrifty(small(size));
const alive = on => { if (wish < 0) try { localStorage.setItem(ALIVE, JSON.stringify(leave(health, Date.now(), on, stage))); } catch {} }, worse = () => { if (wish < 0) { health = less(health, Date.now()); fell = health.fell; } };
// All its scripts fit together, so the page need not fetch them anew (index.html). With ?why it writes down what the saloon does
window.begun = true; try { sessionStorage.removeItem('saloon-fresh'); } catch {}
const note = what => window.why?.(what);
note(`-- visit: ${phone ? 'phone' : 'computer'}${lean ? ', the ' + size.name + ' saloon' : ''}, fell ${fell}${health.ended ? `, the last one ended at: ${health.ended}` : ''}, ${innerWidth}x${innerHeight}@${devicePixelRatio}`);
const reach = what => { stage = what; if (lean) alive(!dead && !document.hidden); note(what); };
if (root.classList.contains('deep')) { const here = () => alive(!dead && !document.hidden); here(); setInterval(() => { if (dead || document.hidden) return; if (up) up += 5; here(); }, 5000); document.addEventListener('visibilitychange', here); addEventListener('pagehide', () => alive(false)); addEventListener('pageshow', here); }

// What each step costs less. Scale is how much of the picture is truly drawn; the rest is gathered over time.
const STEPS = [
  {tier: 5, scale: 1, most: 8.4e6}, {tier: 5, scale: .8, most: 8.4e6}, {tier: 4, scale: .8, most: 8.4e6}, {tier: 4, scale: .67, most: 6e6}, {tier: 3, scale: .75, most: 3.8e6}, {tier: 3, scale: .62, most: 3.8e6},
  {tier: 2, scale: .67, most: 2.4e6}, {tier: 2, scale: .55, most: 2.1e6}, {tier: 1, scale: .6, most: 1.5e6}, {tier: 1, scale: .5, most: 1.1e6}, {tier: 0, scale: .5, most: .8e6},
  {tier: 0, scale: .4, most: .8e6}, {tier: 0, scale: .3, most: .8e6}, // the slowest cards keep the size of the picture: a new one would stop them for a moment
];

// A phone keeps one size of picture through all its steps: new ones for every change would need room for both. Only what is truly drawn changes. It gathers
// nothing over time (film.js), so it draws every point itself as long as it can
if (lean) for (const [n, scale] of [[7, 1], [8, 1], [9, 1], [10, .85], [11, .7], [12, .55]]) Object.assign(STEPS[n], {scale, most: size.most * (fell ? .8 : 1)});

// What a step costs on a card that needs 2.75 ms for the test drawing: so much for the room itself, so much for a million points that are drawn, and
// four for a million that are shown. Taken from an Intel UHD 770; an RTX 4080, fifty times as fast, keeps to it within a tenth. GOAL leaves a frame of a sixtieth four thousandths to spare.
// A phone's picture goes through far less, but every one of its points is looked at twice at the edges.
const ROOMS = lean ? [.8, .8, .8] : [5.2, 5.5, 7, 8.8, 14, 16], POINTS = lean ? [21, 21, 21] : [16, 18.3, 21, 23, 25, 26], SHOWN = lean ? 2 : 4, GOAL = 12.4;
const costs = (n, score, k = 1, of = STEPS[n]) => { const r = Math.min(devicePixelRatio || 1, 2.5), {tier, scale, most} = of, out = Math.min(innerWidth * r * innerHeight * r, most) / 1e6; return .7 + score / 2.75 * (ROOMS[tier] + POINTS[tier] * out * (scale * k) ** 2 + SHOWN * out); };
const suits = (score, best) => { for (let n = best; n < STEPS.length - 1; n++) if (costs(n, score) <= GOAL) return n; return STEPS.length - 2; };

// What the solved wind in the street costs on that same card, by how fine it is (gale.js). It gets what the picture leaves over, never the other way round
const WINDS = [0, 34, 52, 120];

async function open() {
  if (fell > 1) return giveUp('the last two visits ended too soon');
  const day = new Day(today(Q.get('weather')), {hold: Q.has('hold'), time: Q.get('time')});
  let R; try { R = new T.WebGLRenderer({canvas: film, antialias: false, alpha: false, depth: false, stencil: false, powerPreference: 'high-performance', failIfMajorPerformanceCaveat: !Q.has('force')}); renderer = R; } catch { return giveUp('no WebGL 2'); }
  const gl = R.getContext(), info = gl.getExtension('WEBGL_debug_renderer_info'), card = info ? gl.getParameter(info.UNMASKED_RENDERER_WEBGL) : gl.getParameter(gl.RENDERER);
  if (!gl.getExtension('EXT_color_buffer_float') || !gl.getExtension('OES_texture_float_linear') && !gl.getExtension('EXT_color_buffer_half_float') || gl.getParameter(gl.MAX_COLOR_ATTACHMENTS) < 4) return giveUp('no float pictures');
  if (/swiftshader|llvmpipe|software|basic render/i.test(card) && !Q.has('force')) return giveUp(card);
  patient(R, lean ? 300 : 1500, note); if (road) road.late = () => giveUp('it stood still at: ' + stage);
  R.autoClear = false; R.outputColorSpace = T.LinearSRGBColorSpace; R.debug.checkShaderErrors = Q.has('debug'); film.addEventListener('webglcontextlost', e => { e.preventDefault(); if (dead) return;
    // a phone has taken its room back. While nobody plays yet, the page begins again with a smaller saloon, as long as there is one
    note('the card went away at: ' + stage); if (phone && wish < 0 && health.size > 0 && !body.classList.contains('playing') && !Q.has('force') && !Q.has('quality')) { worse(); note('once more, smaller'); dead = true; alive(false); location.reload(); return; } giveUp('the card went away'); });
  note(`${card}, pictures to ${gl.getParameter(gl.MAX_TEXTURE_SIZE)}, timer ${!!gl.getExtension('EXT_disjoint_timer_query_webgl2')}`);

  // ---- where to begin: what was right last time, or a guess from the card's name
  const KEY = lean ? 'saloon-step-lean-2' : 'saloon-step', fixed = Q.has('quality') ? Math.max(0, Math.min(STEPS.length - 1, STEPS.findIndex(s => s.tier === +Q.get('quality')))) : -1;
  const best = !lean ? 0 : fell ? 9 : size.best; // the finest step a phone may have
  const guess = lean ? best + 1 : /RTX|RX (6|7|9)\d\d\d|M\d (Pro|Max|Ultra)|Arc/i.test(card) ? 0 : /GTX 1[06]|GTX 9|RX \d|Apple M|Apple GPU|Radeon Pro/i.test(card) ? 3 : /Iris|Adreno.*7|Vega|Radeon/i.test(card) ? 5 : touch.matches ? 6 : 6;
  // the card's name is only asked if the test drawing says nothing. What was right last time counts as long as the card is still as quick as it was then: on battery it may not be
  if (fixed < 0 && !lean) await prime(R, [TRIAL]); // so that the card does not stand still for it; a phone draws it at once
  const score = fixed < 0 ? trial(R, T) : 0, mood = new Mood(what => note(what)), top = () => Math.min(STEPS.length - 1, best + (mood.low ? 2 : 0)); let step = score ? suits(score, best) : guess, known = false, trim = 1, slow = thin();
  try { const k = JSON.parse(localStorage.getItem(KEY)); if (k?.card === card && k.score && score < k.score * 1.4 && score > k.score / 1.8) { step = Math.min(STEPS.length - 2, k.step); known = !k.untried; } } catch {} step = Math.max(best, step); if (fixed >= 0) step = fixed;
  note(`test drawing ${score.toFixed(3)} ms, so step ${step}${known ? ' as last time' : ''}; line ${rate()?.toFixed(0) ?? '?'} Mbit${slow ? ', slow' : ''}${saving ? ', saving' : ''}`);

  const plain = lean ? 0 : Q.has('wind') ? Math.max(0, Math.min(3, +Q.get('wind') || 0)) : fixed >= 0 ? Math.max(0, STEPS[fixed].tier - 2) : -1; let grade = 0, calmest = 3; // how fine the wind is; plain: as somebody has asked for it
  try { calmest = JSON.parse(localStorage.getItem(KEY))?.wind ?? 3; } catch {}
  const breeze = spare => { if (plain >= 0) return plain; let n = score ? calmest : 0; while (n && score / 2.75 * WINDS[n] > spare) n--; return n; }, windy = breeze(GOAL - costs(step, score)) > 0;
  const beside = !!gl.getExtension('KHR_parallel_shader_compile'), shaders = [...STAGE, ...(lean ? LEAN : FILM), ...WEATHERS, ...WEEDS, ...(windy ? STORM : []), ...DUST, ...burns(), ...tips(), ...sheets(), ...cards(), ...notebook(), ...puffing(), ...(lean ? [] : [...brewing(), ...pouring()])], primed = lean ? (async () => { for (let i = 0; i < shaders.length && !dead; i += 8) await prime(R, shaders.slice(i, i + 8)); })() /* a few at a time: every one of them takes room while it is made */ : (async () => { const all = []; for (let i = 0; i < shaders.length && !dead; i += 8) { all.push(prime(R, shaders.slice(i, i + 8))); await new Promise(r => setTimeout(r, 16)); } await Promise.all(all); })() /* they are made side by side, but handed over in portions: all at once they would hold up the picture for a fifth of a second */, malt = () => prime(R, [...tracing(), ...(lean ? [...brewing(), ...pouring()] : [])]), brewed = lean ? null : primed.then(malt); let malted = false; brewed?.then(() => { malted = true; }, () => {}); // the mug takes the driver longer than all the others together, and nobody gets a beer before Oregon: the doors do not wait for it
  const S = new Stage(R, {tier: STEPS[step].tier, beside, lean: size, thin: slow, onstep: k => told('room', k), reach});
  S.hush = () => road?.still?.();
  S.first = () => S.lampsAt(day.now.lamp, V(0, 0, 0));
  await S.load(day); reach('shaders'); await primed; told('room', 1); if (dead) return; reach('weather');
  const F = new Film(R, S, day), A = new Sky(R, S, F, day), eye = new Eye(); if (lean) for (const _ of A.before()) { await S.breathe(); if (dead) return; } F.bits = A.scene; A.calm = calm.matches;

  day.ready = n => { const p = WEATHER[n].pic; S.want(p); return !!S.skies[p]?.here; };

  const trail = new Trail(day, +Q.get('blend') || undefined); // the sky over the wagon, and what it is going to be. ?blend=1 is as hard as the game has it, 4 is slow

  // ---- the picture on the game's screen
  let playing = false, seen = 0; const canvasTex = new T.CanvasTexture(document.createElement('canvas')); canvasTex.flipY = false; canvasTex.minFilter = T.LinearMipmapLinearFilter; canvasTex.magFilter = T.NearestFilter; canvasTex.generateMipmaps = true; canvasTex.colorSpace = T.NoColorSpace; canvasTex.premultiplyAlpha = false;
  window.cabinet.frame = canvas => { if (dead) return; if (canvasTex.image !== canvas) { canvasTex.image = canvas; canvasTex.dispose(); } canvasTex.needsUpdate = true; R.initTexture(canvasTex); S.screenU.uGame.value = F.print.uniforms.uGame.value = canvasTex; seen++; };

  // ---- the camera: two places to stand, and the way between
  let W = 0, H = 0, view = null; const SCREEN = S.book.screen;
  const m4 = new T.Matrix4(), rot = new T.Matrix4();
  function stand(W_ = W) { // half height, half width and shift at one metre, for both places. W_: if the picture were so wide
    const a = innerWidth / innerHeight, low = innerHeight < 520 && a > 1.2, out = {z: 10.2, y: 1.72}, din = 2.05;
    const high = Math.max(2.76, 1.76 / a); out.half = high / 5.4; out.mid = high - .12; out.shift = (out.mid - out.y) / 5.4; // from the boards of the walk to the top of the sign
    if (W_ === W) S.pose('sign', m4.copy(S.nodes.sign.home).scale(V(1, 1, 1).multiplyScalar(Math.min(1, high * a * .97 / 2.74))));
    const h = low ? .43 : Math.max(.655, .55 / a), room = {z: din, y: 1.45, half: h / din, mid: low ? 1.185 : a < 1 ? Math.max(1.292, .92 + .45 * h) : 1.292}; room.shift = (room.mid - room.y) / din;
    let hx = Math.max(.215, .418 / a), full = {z: 1.25, y: 1.38, mid: SCREEN.y - (touch.matches && a < 1.2 ? hx * .30 : 0)}; if (touch.matches && a < 1.2) hx = Math.max(.41 / a, .36); full.half = hx / full.z; full.shift = (full.mid - full.y) / full.z;
    // a whole number of the display's dots for every dot of the game, where that costs little
    let even = 0; for (const v of [room, full]) { const w = SCREEN.w / (2 * v.half * v.z * a) * W_, n = Math.max(1, Math.round(w / 128)) * 128; if (Math.abs(n / w - 1) < (n > w ? .05 : .09)) { v.half *= w / n; even++; } const px = 2 * v.half * v.z / H, top = (v.mid + v.half * v.z - (SCREEN.y + SCREEN.h / 2)) / px; v.shift += (Math.round(top) - top) * px / v.z; }
    return {out, room, full, even: even > 1};
  }
  const held = Q.has('walk') ? +Q.get('walk') : null, now = {walk: 0, open: 0, full: 0, busy: 0, used: false, z: 10.2, y: 1.55, half: .34, shift: 0, sway: 0};
  const r = V(1, 0, 0), u = V(0, 1, 0), b = V(0, 0, 1), at = V(0, 0, 0), AXIS = V(0, 1, 0);
  // a look about, with the right button held: a glance, not a turn of the head. Let go, and the eyes are back where they were
  const look = {x: 0, y: 0, tx: 0, ty: 0, vx: 0, vy: 0, on: null, px: 0, py: 0, WIDE: .060, HIGH: .032};
  let stupor = null; // what the beer does to whoever has had it
  function glance(dt) { if (look.on === null) look.tx = look.ty = 0; const w = look.on === null ? 19 : 15, n = Math.max(1, Math.ceil(dt * 90)), h = dt / n; for (let i = 0; i < n; i++) for (const [a, v, t] of [['x', 'vx', 'tx'], ['y', 'vy', 'ty']]) { look[v] += ((look[t] - look[a]) * w * w - look[v] * 2 * w) * h; look[a] += look[v] * h; } if (Math.abs(look.vx) + Math.abs(look.vy) > .002) mouse.moved = true; else if (!look.tx && !look.ty && Math.abs(look.x) + Math.abs(look.y) < 2e-4) look.x = look.y = 0; }
  // The way in: up to a good pace within the first step, held, and laid down again in the last. No creeping up on it
  const RAMP = .2, haste = w => ease(Math.min(w, 1 - w) / RAMP), way = w => { const V = 1 / (1 - RAMP), up = x => V * RAMP * (x * x * x - x * x * x * x / 2); return w < RAMP ? up(sat(w / RAMP)) : w > 1 - RAMP ? 1 - up(sat((1 - w) / RAMP)) : V * (w - RAMP / 2); }, STRIDES = 8;
  function tread(z) { // the feet: every one that comes down is heard
    if (warming || held !== null || !playing || now.cut || now.walk <= 0 || now.trod === null) return; const n = Math.floor(now.pace + 1e-3); now.pace = Math.max(now.pace, .45 + (view.out.z - z) / (view.out.z - view.room.z) * STRIDES); /* the first is half as long, and at the end the other foot comes up beside it */ const m = Math.floor(now.pace + 1e-3), on = z - .30, street = on > 5.7 ? 1 : on > 4.8 ? .45 : 0;
    if (m > n) sound.foot_(day, street, m % 2 ? 1 : -1, .60 + .40 * haste(now.walk), speed > 1); if (now.walk >= 1) { sound.foot_(day, street, m % 2 ? -1 : 1, .42); now.trod = null; }
  }
  function camera(time, dt) {
    const {out, room, full} = view, w = sat(now.walk), k = way(w), f = ease(now.full), end = {z: mix(room.z, full.z, f), y: mix(room.y, full.y, f), half: mix(room.half, full.half, f), mid: mix(room.mid, full.mid, f), shift: mix(room.shift, full.shift, f)};
    const z = mix(out.z, end.z, k), p = sat((w - .30) / .7), kk = ease(p); // the frame changes on the way in, not before
    // the camera breathes: a very slow pan from side to side, and nothing that answers to the mouse
    const loose = calm.matches || held !== null ? 0 : 1 - ease(w * 2.4), home_ = calm.matches || held !== null ? 0 : ease((now.walk - .8) / .2) * (1 - f) * (1 - ease(now.busy)), /* whoever has taken hold of the machine stands still */ foot = calm.matches || held !== null ? 0 : haste(w), beat_ = now.pace % 1, /* the head is lowest just after a heel has struck, and highest over the straight leg */ rise = foot * (-.020 * Math.cos(2 * Math.PI * (now.pace - .07)) - .008 * Math.exp(-beat_ * 10) * Math.sin(beat_ * 22)), rock = foot * Math.sin(Math.PI * (now.pace + .5)), slow = Math.sin(time * 2 * Math.PI / 34), slow2 = Math.sin(time * 2 * Math.PI / 30 + 1);
    at.set(slow * .20 * loose + slow2 * .030 * home_ + rock * .024, mix(out.y, end.y, k) + Math.sin(time * .31) * .006 * loose + rise, z);
    { const f = calm.matches || held !== null ? 0 : day.fury * ease((5.2 - z) / 1.2) * (.45 + .55 * Math.sin(time * 1.9) * Math.sin(time * .83)); /* the floor trembles */ if (f) { at.x += .0026 * f * (Math.sin(time * 43) + .6 * Math.sin(time * 67 + 1)); at.y += .0022 * f * (Math.sin(time * 51 + 2) + .6 * Math.sin(time * 79)); } }
    const dz = 10.2 - 4.8, half = mix(out.half, end.half, kk), shift = mix(out.shift - (at.y - out.y) / dz, end.shift - (at.y - end.y) / end.z, kk), a = W / H, pin = sat((1.25 - a) / .25) /* an upright window is hardly wider than the door: there the door stays in the middle, and only what lies before and behind it moves */, lean = -at.x / mix(dz, end.z, kk) * mix(mix(.55, 1, pin), 1, kk), yaw = -slow * .021 * loose * (1 - pin) - look.x, tilt = look.y, cy = Math.cos(yaw), sy = Math.sin(yaw), ct = Math.cos(tilt), st = Math.sin(tilt); r.set(cy, 0, -sy); u.set(sy * st, ct, cy * st); b.set(sy * ct, -st, cy * ct); if (foot) { const c = Math.cos(rock * .0042), s = Math.sin(rock * .0042); m4.makeBasis(r, u, b); const e = m4.elements; r.set(e[0] * c + e[4] * s, e[1] * c + e[5] * s, e[2] * c + e[6] * s); u.set(e[4] * c - e[0] * s, e[5] * c - e[1] * s, e[6] * c - e[2] * s); } // and the shoulders go with it
    // whoever has had a few carries their head elsewhere. It is a head on a body: first it is moved, then it is turned, then it is laid to one side
    if (stupor) { const h = stupor.head; if (h.roll || h.x || h.y || h.pitch || h.yaw) { at.x += h.x; at.y += h.y; at.z += h.z; E3.set(h.pitch, h.yaw, h.roll, 'YXZ'); rot.makeRotationFromEuler(E3); E3.order = 'XYZ'; const m = m4.makeBasis(r, u, b).multiply(rot); m.extractBasis(r, u, b); } }
    eye.set(at, r, u, b, half, half * a, shift, z < 1.5 ? .04 : .06, 60); eye.lens.elements[8] = lean / (half * a) ; eye.vp.multiplyMatrices(eye.lens, eye.view); eye.ray[2].addScaledVector(r, lean); if (now.cut) { eye.was.copy(eye.vp); F.keep = 0; now.cut = false; }
    return z;
  }

  // ---- the doors have weight: a push, a swing, and springs that bring them home
  const doors = [{a: 0, v: 0, n: 'doorL', s: 1}, {a: 0, v: 0, n: 'doorR', s: -1}]; let hover = false; id('start').addEventListener('pointerenter', () => { hover = true; }); id('start').addEventListener('pointerleave', () => { hover = false; });
  // whoever puts a hand to the doors opens them: the hand and the wood move as one
  let shove = null, creaked = false; id('start').addEventListener('click', e => { if (!dead && e.detail && !shove && now.walk === 0 && !calm.matches && !body.classList.contains('failed')) shove = {t: 0, p: 0, d: e.clientX < innerWidth / 2 ? 0 : 1}; });
  function swing(dt, time, z) {
    if (!creaked && !warming && held === null && z > 4.1 && (shove?.p > .02 || now.walk > 0 && z < 7.6)) { creaked = true; window.cabinet.doors?.(); } // they are heard when they are pushed, not when somebody decides to go in
    let moved = false; for (const d of doors) { const i = d === doors[0] ? 0 : 1, hand = shove && z > 4.1 ? sat((shove.p - (i === shove.d ? 0 : .14)) / .86) : 0, push = now.walk > 0 && z < 7.6 && z > 4.1, gust = now.walk > 0 || calm.matches ? 0 : (Math.max(0, Math.sin(time * .53 + d.s * .4) * Math.sin(time * .217)) ** 3 * .16 + .012 * Math.sin(time * 1.7 + d.s)) * (day.now.wind[2] * .6 + .5), goal = hand ? mix(.20, 1.70 + .05 * d.s, hand) : push ? 1.72 + .05 * d.s : hover && now.walk === 0 ? .30 : gust, k = hand ? 90 : push ? 26 : 20, c = hand ? 15 : push ? 7.4 : hover ? 6 : 2.1;
      for (let i = 0; i < 4; i++) { const h = dt / 4; d.v += ((goal - d.a) * k - d.v * c) * h; d.a += d.v * h; } if (Math.abs(d.v) > .002) moved = true;
      S.pose(d.n, m4.makeTranslation(d.s * -.64, 0, 4.744).multiply(rot.makeRotationY(d.a * d.s))); } return moved;
  }
  // ---- lanterns hang: the wind leans on two of them, a hand may push any
  const lamps = [0, 1, 2, 3, 4, 5].map(i => ({n: 'lamp' + i, out: i < 2, x: 0, z: 0, vx: 0, vz: 0, k: i < 2 ? 11.5 : 15}));
  function hang(dt, time) {
    const w = day.now.wind, g = day.now.gust; for (const l of lamps) { const i = +l.n[4], p = calm.matches ? 0 : l.out ? (.35 + 1.5 * g) * (.7 + .5 * Math.sin(time * 2.1 + i * 1.7)) : (day.fury * .34 + day.loom * .03) * (.4 + .6 * Math.sin(time * 1.3 + i * 2.1)), /* a real storm finds its way under the doors */ fx = p * w[0] * .34, fz = p * w[1] * .40 + (l.out ? 0 : 0);
      l.vx += (fx - l.x * l.k - l.vx * .55) * dt; l.vz += (fz - l.z * l.k - l.vz * .55) * dt; l.x += l.vx * dt; l.z += l.vz * dt; if (Math.abs(l.x) + Math.abs(l.z) + Math.abs(l.vx) + Math.abs(l.vz) < 1e-5) continue;
      S.pose(l.n, m4.makeRotationFromEuler(E3.set(-l.z, 0, l.x)).premultiply(rot.makeTranslation(...S.nodes[l.n].home.elements.slice(12, 15))).multiply(TURN[i])); const e = S.nodes[l.n].m.elements, q = S.nodes[l.n].globe.k * -.665, v = S.lamps[i < 2 ? i : i + 1]; v.x = e[12] + e[4] * q; v.y = e[13] + e[5] * q; v.z = e[14] + e[6] * q; } }
  const swung = lamps.filter(l => !l.out);
  const E3 = new T.Euler(), TURN = lamps.map(l => new T.Matrix4().extractRotation(S.nodes[l.n].home));
  // ---- stick, buttons and bell follow what saloon.js says is pressed
  const lever = {x: 0, y: 0, vx: 0, vy: 0}, keys = {a: 0, b: 0, bell: 0, ring: 0};
  function hands(dt, time) {
    const st = id('stick').style, tx = +st.getPropertyValue('--x') || 0, ty = +st.getPropertyValue('--y') || 0; for (let i = 0; i < 3; i++) { const h = dt / 3; lever.vx += ((tx - lever.x) * 900 - lever.vx * 42) * h; lever.vy += ((ty - lever.y) * 900 - lever.vy * 42) * h; lever.x += lever.vx * h; lever.y += lever.vy * h; }
    if (now.walk >= 1 && (tx || ty || ['buttonA', 'buttonB', 'pause'].some(k => id(k).classList.contains('held')))) now.used = true; now.held = !!(tx || ty) || ['buttonA', 'buttonB'].some(k => id(k).classList.contains('held')); if (now.used) now.busy = Math.min(1, now.busy + dt / 5);
    const n = S.nodes; if (n.stick) S.pose('stick', m4.copy(n.stick.home).multiply(rot.makeRotationFromEuler(E3.set(lever.y * .33, 0, -lever.x * .33))));
    for (const [k, el] of [['a', 'buttonA'], ['b', 'buttonB'], ['bell', 'pause']]) { const on = id(el).classList.contains('held') ? 1 : 0; if (k === 'bell' && on && keys.bell < .3) keys.ring = 1; keys[k] += (on - keys[k]) * Math.min(1, dt * (on ? 45 : 22)); }
    keys.ring *= Math.exp(-dt * 3.2); S.pose('a', m4.copy(n.a.home).multiply(rot.makeTranslation(0, -.0085 * keys.a, 0))); S.pose('b', m4.copy(n.b.home).multiply(rot.makeTranslation(0, -.0085 * keys.b, 0))); S.pose('bell', m4.copy(n.bell.home).multiply(rot.makeRotationZ(.02 * keys.ring * Math.sin(time * 70)))); return keys.ring > .02 || Math.abs(lever.vx) + Math.abs(lever.vy) > .01;
  }

  // ---- what can be touched lies where it is seen
  const p4 = new T.Vector4(), spot = (x, y, z) => { p4.set(x, y, z, 1).applyMatrix4(eye.vp); return [(p4.x / p4.w * .5 + .5) * innerWidth, (.5 - p4.y / p4.w * .5) * innerHeight]; }; let laid = '';
  function lay(force) {
    const key = [now.walk, now.full, W, H, at.x.toFixed(3), at.y.toFixed(3), look.x.toFixed(4), look.y.toFixed(4), stupor?.head.roll.toFixed(4), stupor?.head.yaw.toFixed(4), stupor?.head.pitch.toFixed(4)].join(); if (key === laid && !force) return; laid = key; const box = (el, [x0, y0], [x1, y1]) => { const s = el.style; s.setProperty('--px', x0 + 'px'); s.setProperty('--py', y0 + 'px'); s.setProperty('--pw', x1 - x0 + 'px'); s.setProperty('--ph', y1 - y0 + 'px'); };
    if (now.walk === 0) box(id('start'), spot(-.64, 2.07, 4.8), spot(.64, .70, 4.8));
    if (now.walk >= 1) { const c = S.book.places, round = (el, [x, y, z], rr) => box(el, spot(x - rr, y + rr * .9, z), spot(x + rr, y - rr * .9, z)); round(id('stick'), [c.stick[0], c.stick[1] + .025, c.stick[2]], .125); round(id('pause'), c.bell, .068); round(id('buttonA'), c.a, .078); round(id('buttonB'), c.b, .078); box(document.querySelector('.screen'), spot(SCREEN.x - SCREEN.w / 2, SCREEN.y + SCREEN.h / 2, SCREEN.z), spot(SCREEN.x + SCREEN.w / 2, SCREEN.y - SCREEN.h / 2, SCREEN.z)); }
  }

  // ---- as fine as this machine can draw it at a good pace
  const clock = gl.getExtension('EXT_disjoint_timer_query_webgl2'), asked = [], gpu = [], gaps = [], work = []; let query = null, settle = 0, spent = 0, calmFor = 0, tookSteps = 0, drops = 0, probe = 0, late = 0; const dot = new Uint8Array(4); const marks = Q.has('marks') ? {} : null;
  function resize() { const ratio = Math.min(devicePixelRatio || 1, 2.5), s = STEPS[step], w0 = innerWidth * ratio, h0 = innerHeight * ratio, fit = Math.min(1, Math.sqrt(s.most / (w0 * h0))); W = Math.max(2, Math.round(w0 * fit)); H = Math.max(2, Math.round(h0 * fit)); if (lean) for (let d = 1, w = W; d < w * .28; d++) { /* a phone has few dots, and where the game gets two here and three there, it shimmers: the nearest width that deals them out evenly */ if (stand(W).even) break; const x = w + (d & 1 ? d + 1 >> 1 : -d >> 1); if (x <= w0 && x * x * h0 / w0 < s.most * 1.25 && stand(x).even) { W = x; H = Math.round(h0 * x / w0); break; } } if (R.domElement.width !== W || R.domElement.height !== H) R.setSize(W, H, false); F.size(W, H, s.scale * trim); view = stand(); A.pix.value = 2 * (view.room.half) / H; F.keep = 0; laid = ''; clearTimeout(resize.later); if (grade) resize.later = setTimeout(() => { if (!dead) A.setGale(grade, street()); }, 500); }
  const wideAt = z => (view.out.z - z) * view.out.half * W / H; // and as much of it at a depth
  const street = () => view.out.half * 5.4 * W / H + .5; // half of the street that is to be seen
  function blow(n, why) { grade = n; A.setGale(n, street()); settle = spent = 0; gpu.length = gaps.length = 0; note(`wind ${n}${A.gale ? ', ' + A.gale.n.join(' x ') : ''} ${why}`); }
  // between two steps there is a finer way: a little less is truly drawn, and nothing else changes. Nobody sees it
  function cut(k, why) { trim = k; F.size(W, H, STEPS[step].scale * trim); settle = spent = 0; gpu.length = gaps.length = work.length = 0; note(`${Math.round(k * 100)} % of step ${step} ${why}`); }
  function choose(n, why) { step = n; trim = 1; const t = STEPS[n].tier; S.setTier(t); F.setTier(t); A.setTier(t); play.burn.setTier(t); play.beer?.setTier(t); if (t > 3 && !saving && !S.thin && !S.live) S.finer(); /* behind the loading screen or not at all */ resize(); settle = spent = 0; gpu.length = gaps.length = 0; root.dataset.quality = t; note(`step ${n} ${why || ''}`); try { if (fixed < 0) localStorage.setItem(KEY, JSON.stringify({card, step, score, wind: calmest})); } catch {} waiting = null; if (why && Q.has('debug')) console.log(`quality ${t} (${step}) ${why}`); }
  // A better picture never comes while somebody looks: it waits until the page is out of sight, or for the next visit, which tries it behind the loading
  // screen before it is believed. A phone only does the latter, for a page that has just been put away is the first to be thrown out
  let waiting = null; const better = (n, k, why) => { if (waiting && waiting.n === n && waiting.k === k) return; waiting = {n, k}; note(`step ${n}${k < 1 ? ` at ${Math.round(k * 100)} %` : ''} would do, ${why}: not while somebody looks`); try { if (n < step) localStorage.setItem(KEY, JSON.stringify({card, step: n, score, wind: calmest, untried: true})); } catch {} };
  document.addEventListener('visibilitychange', () => { const w = waiting; if (!w || !document.hidden || lean || dead || warming) return; waiting = null; if (w.n === step) cut(w.k, 'up, unseen'); else choose(w.n, 'up, unseen'); });
  // Whether a phone may have the next size: not because it has lasted, but because one of its pictures leaves time enough for one of those
  const ahead_ = wish < 0 && lean && phone && health.size < TOP ? SIZES[health.size + 1] : null; let tried = 0;
  const roomy = c => { const then = c * costs(0, 2.75, 1, {tier: STEPS[ahead_.best].tier, scale: STEPS[ahead_.best].scale, most: ahead_.most}) / costs(step, 2.75, trim), well = step <= top() && trim === 1 && then <= GOAL + 1.6; if (well !== health.well) { health.well = well; alive(true); } note(`a picture takes ${c.toFixed(1)} ms, in the ${ahead_.name} saloon it would be ${then.toFixed(1)}: ${well ? 'next time, then' : 'it stays as it is'}`); };
  function govern(gap) {
    settle++; if (fixed >= 0 || document.hidden) return; if (mood.gap > 17) { settle = spent = 0; gpu.length = gaps.length = work.length = 0; return; } /* it is we who hold back */ if (step < top()) { choose(top(), 'to spare the battery'); return; } if (settle > 12 && (gap < 250 || document.hasFocus())) { gaps.push(Math.min(gap, 1000)); spent += gap; } if (gaps.length < 40 && !(gaps.length > 7 && spent > 2500)) return; spent = 0; // very slow frames count too, but not those of a page nobody looks at
    const mid = a => a.slice().sort((x, y) => x - y)[a.length >> 1], g = mid(gaps), c = gpu.length > 4 ? mid(gpu) : 0, j = work.length ? mid(work) : 0; gaps.length = work.length = 0; if (clock) gpu.splice(0, gpu.length - 8); else gpu.length = 0; note(`frame ${g.toFixed(1)} ms${c ? `, card ${c.toFixed(1)}` : ''}, script ${j.toFixed(1)}`);
    // Safari has no clock for the card, and a phone that saves its battery shows thirty pictures a second however little is in them. So before
    // anything changes, six pictures are waited for: that says what one costs
    const ask = ahead_ && up > 45 && performance.now() - tried > 3e4; if (!clock && !c && (g > 20.5 || ask || g < 17.2 && (step > top() || trim < 1) && calmFor >= 9 + drops * 6)) { probe = 6; return; }
    if (ask && c) { tried = performance.now(); roomy(c); }
    const heavy = c ? c > 14.5 || clock && g > 21 && c > 9 : g > 20.5; // nothing the card is spared would help a processor that cannot keep up. An even thirty is better than an uneven forty: for a minute, then it is tried again
    if (g > 21 && j > 11 && (!c || c < 9)) { if (g > 90) { if (++late > 2) giveUp('too slow'); return; } mood.steady = performance.now() + 60000; note('the processor is the slow one: thirty a second'); return; }
    if (heavy && grade && plain < 0 && z_ > 4.75) { calmest = grade - 1; blow(calmest, `down, ${(c || g).toFixed(1)} ms`); try { localStorage.setItem(KEY, JSON.stringify({card, step, score, wind: calmest})); } catch {} calmFor = 0; return; }
    if (heavy) { drops++; const here = costs(step, 2.75, trim), then = (n, k) => c * costs(n, 2.75, k) / here; if (c) for (let k = trim - .04; k > .75; k -= .04) if (then(step, k) <= GOAL) { cut(Math.round(k * 25) / 25, `down, ${c.toFixed(1)} ms`); calmFor = 0; return; } let far = (c || g) > 34 ? 3 : (c || g) > 24 ? 2 : 1; if (c) for (far = 1; step + far < STEPS.length - 1 && then(step + far) > GOAL; ) far++; if (step >= STEPS.length - 1) { late = g > (lean ? 110 : 70) ? late + 1 : 0; if (late > 2) giveUp('too slow'); return; } /* one bad moment is not enough */ choose(Math.min(STEPS.length - 1, step + far), `down, ${(c || g).toFixed(1)} ms`); calmFor = 0; return; }
    // what the next better picture would cost here, going by what this one does
    const dearer = c ? c * (trim < 1 ? costs(step, 2.75) / costs(step, 2.75, trim) : step > 0 ? costs(step - 1, 2.75) / costs(step, 2.75) : 1) : 0;
    if (c ? dearer < GOAL - .8 && g < 17.6 : g < 17.2) { if (!mood.hot && (now.walk <= 0 || now.walk >= 1) && ++calmFor > (c ? 2 : 9) + drops * 6 && (trim < 1 || step > top())) { if (trim < 1) better(step, Math.min(1, Math.round(trim * Math.min(1.16, Math.sqrt(GOAL / (c || GOAL / 1.3))) * 25) / 25), `${(c || g).toFixed(1)} ms`); else { let n = step - 1; if (c) while (n > top() && c * costs(n - 1, 2.75) / costs(step, 2.75) < GOAL - .8) n--; better(n, 1, `${(c || g).toFixed(1)} ms`); } calmFor = 0; } } else calmFor = 0;
  }
  function timed(draw) {
    if (!clock && probe > 0 && !warming) { const wait = () => gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, dot); wait(); const t0 = performance.now(); draw(); wait(); probe--; if (settle > 12) gpu.push(performance.now() - t0); return; }
    if (clock && !query && !marks) { query = gl.createQuery(); gl.beginQuery(clock.TIME_ELAPSED_EXT, query); draw(); gl.endQuery(clock.TIME_ELAPSED_EXT); asked.push(query); query = null; } else draw();
    while (asked.length && gl.getQueryParameter(asked[0], gl.QUERY_RESULT_AVAILABLE)) { const q = asked.shift(), ns = gl.getQueryParameter(q, gl.QUERY_RESULT); if (!gl.getParameter(clock.GPU_DISJOINT_EXT) && settle > 12) gpu.push(ns / 1e6); gl.deleteQuery(q); } if (asked.length > 12) gl.deleteQuery(asked.shift());
  }
  let mq = null; const mark = name => { if (!marks || !clock) return; if (mq) { gl.endQuery(clock.TIME_ELAPSED_EXT); asked2.push([mq.name, mq.q]); mq = null; } if (name) { mq = {name, q: gl.createQuery()}; gl.beginQuery(clock.TIME_ELAPSED_EXT, mq.q); } }, asked2 = [];
  const sum = () => { while (asked2.length && gl.getQueryParameter(asked2[0][1], gl.QUERY_RESULT_AVAILABLE)) { const [n, q] = asked2.shift(); (marks[n] ||= []).push(gl.getQueryParameter(q, gl.QUERY_RESULT) / 1e6); if (marks[n].length > 60) marks[n].shift(); gl.deleteQuery(q); } };

  // ---- one frame
  let last = 0, time = 0, expose = day.now.expose[0], focus = Q.get('at') === 'inside' ? 2.05 : 5.3, wasIn = null, speed = 1; now.pace = 0; if (Q.get('at') === 'inside') { now.walk = 1; expose = day.now.expose[1]; }
  // ---- what the eye rests on. Whatever was last touched has it: a candle that is taken up or carried on, a poster that catches fire, the
  // piano. A hand on the machine, be it only on its bare boards, and the eye is back there and stays, whatever else may be burning
  const gaze = {on: 'machine', was: {}, off: false, touched: false, far: 0, care: 0}, POSTER = S.nodes.poster.home.elements[14];
  // a lens ring in a good hand: it starts gently, runs, and comes to rest without going past. Reckoned in 1/m, for that is how sharpness goes
  class Pull { constructor(at) { this.at = at; this.v = 0; } to(goal, w, dt) { const s = 1 / this.at, g = 1 / Math.max(.05, goal), e = Math.exp(-w * dt), d = s - g, k = (this.v + w * d) * dt; this.v = (this.v - w * k) * e; return this.at = 1 / Math.max(.01, g + (d + k) * e); } set(at) { this.at = at; this.v = 0; } }
  const ofMachine = p => Math.abs(p.x) < .64 && p.z > -.78 && p.z < .95 && p.y > .04;
  const HERE = 2, ring = new Pull(HERE), lens = new Pull(focus), heed = new Pull(1);
  function attend(dt, z, cut) {
    const g = gaze, w = g.was, fire = play.burn.burning, c = play.candle, carried = !!c.held?.on, x = c.held?.nx ?? c.held?.x, y = c.held?.ny ?? c.held?.y, moved = carried && w.carried && Math.hypot(x - w.x, y - w.y) > 3, playing_ = encore.idle < (w.idle ?? 99), piano = encore.idle < 3.5 && z < 2.5;
    if (fire && !w.fire) { g.on = 'fire'; g.off = false; } if (carried && (!w.carried || moved)) g.on = 'candle'; if (playing_ && piano) g.on = 'piano';
    if (g.touched || now.held || now.full > .02 || id('pause').classList.contains('held')) { g.on = 'machine'; g.off = true; g.touched = false; }
    if (g.on === 'candle' && !carried || g.on === 'fire' && !fire || g.on === 'piano' && !piano) g.on = fire && !g.off ? 'fire' : 'machine';
    w.fire = fire; w.idle = encore.idle; if (!w.carried || moved || !carried) { w.x = x; w.y = y; } w.carried = carried;
    const goal = g.on === 'fire' ? Math.max(0, -.15 - POSTER) : g.on === 'candle' ? Math.max(0, -.4 - play.wick.z) : g.on === 'piano' ? 1.05 : 0; if (cut) { ring.set(HERE + goal); heed.set(g.on === 'piano' ? 2 : 1); }
    g.far = ring.to(HERE + goal, 4.6, dt) - HERE; g.care = 2 - 2 / heed.to(g.on === 'piano' ? 2 : 1, 3.6, dt); // from 0 to 1
  }
  let journal = null, z_ = 10.2, warming = false, beat = 1 / 60, screenOn = 0, waited = 0, job = null, turn = 0;
  // what the room mirrors is taken again when the light has changed, a little in every frame
  function mirrors(inside) { if (job) { if (job.next().done) job = null; } else if (day.changed > .04) { day.noticed(); turn ^= 1; job = S.capturing(inside || turn ? 'in' : 'out'); } }
  function frame(stamp) {
    if (dead) return; requestAnimationFrame(frame); const gap = stamp - last; if (gap < mood.gap - 3) return; if (mood.steady && stamp > mood.steady) mood.steady = 0; last = stamp; const dt = Math.min(.05, Math.max(.001, gap / 1000)); time += dt; if (gap > 0) govern(gap); if (dead) return; const t0 = performance.now(), asking = probe; tick(dt, Math.min(.15, gap / 1000)); if (!asking) work.push(performance.now() - t0);
  }
  function tick(dt, real = dt) {
    if (!warming) { ember.step(dt, !playing && now.walk <= 0 && held === null && !stupor.out); if (ember.lit && playing) window.cabinet.lend(ember.tend.bind(ember)); if (white >= 0) { if (white < .030) { if (!white) sound.crack(); white += Math.max(dt, .001); } else { white = -1; A.flash = 0; A.bolt = null; S.U.uBolt.value.z = 0; root.classList.add('gone'); stupor.faint(); } } }
    beat = dt; if (window.cabinet.audio?.state === 'running') now.open = Math.min(1, now.open + dt / 3.2); // a page may not make a sound before somebody has pressed something: from then on the world comes in, as slowly as one walks
    const go = body.classList.contains('playing'); if (go && !playing) { playing = true; if (now.walk >= 1) root.classList.add('there'); if (calm.matches) { window.cabinet.doors?.(); now.walk = 1; now.cut = true; expose = day.now.expose[1]; root.classList.add('there'); laid = ''; } } if (!go && playing && body.classList.contains('failed')) playing = false;
    if (shove) { shove.t += dt; shove.p = ease((shove.t - .13) / .62); if (z_ < 4.1 || shove.t > 9) shove = null; }
    if (playing && !seen && waited < 1.2) waited += dt; // the cartridge goes in before anybody sets off
    else if (playing && now.walk < 1) { const was = now.walk; now.walk = Math.min(1, now.walk + real / 5.2 * speed); if (was < 1 && now.walk >= 1) { root.classList.add('there'); laid = ''; } } if (held !== null) now.walk = held;
    const big = body.classList.contains('expanded') && playing ? 1 : 0; now.full = calm.matches ? big : Math.max(0, Math.min(1, now.full + Math.sign(big - now.full) * dt / .8)); if (Math.abs(big - now.full) < 1e-3) now.full = big;
    glance(dt); if (!warming) giddy(dt); const cut = now.cut, was = eye.at.z, z = z_ = camera(time, dt), inside = z < 4.75; tread(z); const shut = now.walk > 0 && z < 3 && !warming; if (!shut || Math.abs(doors[0].v) > .01) { if (swing(dt, time, z)) { if (!shut) S.shadowsOld = true; } } hands(dt, time);
    const self = {x: at.x, z, vx: 0, vz: cut ? 0 : (z - was) / dt}, weed = warming ? null : weeds.step(dt, day.now, {wide: wideAt, body: self, thin: A.pix.value, coming: now.walk <= 0 && held === null || Q.has('weed'), calm: calm.matches, away: z < 3.4}); if (weed) (S.due ||= {}).out = true; // it has a shadow, and that rolls along
    S.shadows(warming); wasIn = inside;
    // eyes need a moment for the dark, a lens one for the distance
    attend(dt, z, cut);
    const ex = day.now.expose, want = mix(ex[0], ex[1], ease((6.4 - z) / 2.6)); S.side.in.uLift.value = mix(Math.max(1, .62 * ex[1] / ex[0]), 1, ease((7.2 - z) / 3.4)); expose *= Math.exp((Math.log(want) - Math.log(expose)) * Math.min(1, dt * 3.2)); const fz = now.walk > .16 ? mix(mix(mix(mix(mix(z - .08 + gaze.far, .74, ease(S.paper?.k || 0)), play.boy.dist, ease(play.boy.k)), encore.sheets?.dist || .6, ease(encore.sheets?.k || 0)), encore.cards?.dist || .4, ease(encore.cards?.k || 0)), beer?.dist || .3, beer ? ease(beer.k) * (1 - ease(beer.m * 1.4)) : 0) : 5.35, fr = mix(fz, book.dist, ease(book.k * 1.4)); if (now.walk > .16 && now.walk < 1) lens.at = Math.max(.3, lens.at + z - was); if (cut) lens.set(fr); focus = lens.to(fr, now.walk >= 1 || book.k ? 12 : 4.6, dt);
    // on the way in the machine is one thing to the lens: from the edge of its shelf to its back it lies within what is sharp, or its outline would be cut where the blur begins
    { const near_ = ease((5.9 - z) / 1.9), whole = now.walk < 1 ? 1 - ease(book.k * 1.4) : 0, far = mix(1.1, mix(.5, .6, ease(now.walk)), near_), before = mix(1.3, .95, ease(now.walk)); F.focus.value.set(focus, Math.max(far, (z + .85 - focus) * whole), Math.max(before, (focus - z + .50) * whole), H / 1080 * mix(mix(.5, 5, ease((8.5 - z) / 3)), mix(3, 1.6, ease(now.walk)) * (1 - .55 * gaze.care), near_)); }
    A.pix.value = 2 * eye.half / H;
    // fire is what the gas makes of it; the light in the room follows its heat
    const blown = .10 + .42 * A.gas.wild, warmth = h => 1 - blown + blown * h, heat = warmth(A.gas.heat) + .006 * Math.sin(time * 17.3 + 1.3), each = n => warmth(A.gas.heatOf(n)), l = day.now.lamp; screenOn += ((seen > 2 ? 1 : 0) - screenOn) * Math.min(1, dt * 4); const g = screenOn; S.lampsAt(l, V(2.6 * g, 2.35 * g, 1.85 * g), heat, each); S.U.uFireC.value.set(1, 1, 1).multiplyScalar(.95 / Math.max(expose, .2)); S.held.value.y = 1.15 / Math.max(expose, .2); F.print.uniforms.uRoomC.value.set(...day.now.glow).multiplyScalar(2.2); S.screenU.uScreenC.value.set(1.20, 1.00, .70).multiplyScalar(g * .62 / Math.max(expose, .2)); F.print.uniforms.uScreenC.value.set(1.35, .735, .25).multiplyScalar(2.9 / Math.max(expose, .2)); F.print.uniforms.uShow.value.x = screenOn * ease((5.2 - z) / 1.6); hang(dt, time); if (!warming) { feel(); closeup(); play.storm = calm.matches || z > 4 ? 0 : day.fury; puffs.step(dt, play.storm); play.step(dt, time); encore.step(dt, time, z); if (playing && now.walk >= .5) feast.step(dt, journal = window.cabinet.sky?.()); cellar(dt); book.step(dt, time, mouse.x / innerWidth * 2 - 1, mouse.y / innerHeight * 2 - 1, 1.02 / Math.max(expose, .2)); hear(z); wear(dt, time, z); }
    timed(() => { mark('sim'); S.U.uTime.value = time; if (!warming) { day.step(dt); if (playing && now.walk >= .5 || trail.show) { trail.enter(now.used || gaze.touched); trail.step(dt, journal); } } A.calm = calm.matches; if (white >= 0) A.flash = calm.matches ? .6 : 34; S.dress(day, A.flash); F.dress(day); S.dt = dt; if (!warming) mirrors(inside); gleam(dt); S.gleam(Math.min(1, dt * 9)); A.step(dt, {doors: doors.map(d => ({a: d.a, v: d.v})), body: weed && Math.abs(self.vz) < .1 ? {x: weed.p.x, z: weed.p.z, vx: weed.v.x, vz: weed.v.z} : self, inside: inside && now.walk > .75, panes: now.walk > .3}); S.flush(); S.show(inside && z < 4 ? ['in', 'pane'] : ['in', 'out', 'pane']); S.front.visible = z > 4.8; for (const m of S.group.glass) m.visible = m.out ? !inside : true; S.fire.visible = S.candle.level > .02; F.roll(eye, {expose, shutter: calm.matches || held !== null ? 0 : sat(Math.abs(z - was) / dt * .5) * .5, time, mark}); mark(); }); if (marks) sum(); S.remember(); lay();
  }
  // ---- what one hears: the machine from afar, faint and dull, and the street through a wall once inside
  const sound = ears = new Sound(() => window.cabinet.audio), dust = new Dust(S), weeds = new Weeds(S, sound), puffs = new Puffs(S, F, sound); const ember = new Ember(); A.onbolt = k => { const far = stupor.out ? null : ember.bolt(); if (far === null) sound.thunder(Math.min(1.2, k * .5)); else if (far) { A.bolt.a = 2.9 - far * .35; A.next = 7 + Math.random() * 4; sound.thunder(1.75 - far * .22, far); } else white = 0; };
  let white = -1, spot_ = ''; for (const e of ['pointerdown', 'keydown', 'wheel', 'touchstart']) addEventListener(e, () => ember.stir(), {passive: true, capture: true}); addEventListener('pointermove', e => { const s = e.screenX + ' ' + e.screenY; if (s !== spot_) { spot_ = s; ember.stir(); } }, {passive: true, capture: true}); // some browsers say that the pointer has moved when only the page has
  let hall = null; if (!Q.has('dry')) window.cabinet.through(ctx => hall = new Room(ctx)); // the game comes out of its box, and the room answers (?dry: straight out of the console, to compare)
  function hear(z) {
    if (stupor?.phase === 'night' && !(stupor.woken && stupor.t > stupor.cut2)) z = 2.05; // they are lying in there still
    const come = sat((10.2 - z) / 4.9), door = ease((5.35 - z) / 1.15), near = sat((4.2 - z) / 2.1), ajar = Math.min(1, Math.max(doors[0].a, doors[1].a) / 1.6) * (1 - door);
    const quiet = window.cabinet.muted || document.hidden, open = ease(now.open); window.cabinet.room((quiet ? 0 : open) * mix(.46 + .16 * come * come + .10 * ajar, .66 + .34 * near, door), mix(1500 + 1500 * come + 1800 * ajar, mix(7500, 20000, near), door)); hall?.stand(door * near, ease(now.full)); sound.mute(quiet, open); sound.step(beat, z, day);
  }
  document.addEventListener('visibilitychange', () => { if (dead || !document.hidden) return; sound.mute(true); stupor.hush(); }); // no frame is drawn any more that could say so
  // ---- once in a while, and only in fair weather, the sun finds a way to the machine: it takes a quarter of a
  // minute to come, stays a moment and goes as slowly. It shows what lies on the glass.
  const beam = {t: -(50 + Math.random() * 40), k: Q.has('gleam') ? 1 : 0};
  function gleam(dt) {
    if (!Q.has('gleam')) { if (playing && now.walk >= 1 && !calm.matches && !document.hidden) beam.t += dt; if (beam.t > 0 && beam.k === 0 && day.now.sunIn[0] < 5) beam.t = -15; const t = beam.t; beam.k = t <= 0 ? 0 : ease(t / 17) * (1 - ease((t - 22) / 18)); if (t > 41) { beam.t = -(280 + Math.random() * 220) * (dust.left < .7 ? 2 : 1); beam.k = 0; } }
    const k = beam.k * ease((day.now.sunIn[0] - 1.5) / 5); F.print.uniforms.uGleam.value.set(k, -.10 + .16 * sat(beam.t / 40), .02 - .05 * sat(beam.t / 40), 0); F.air.uniforms.uClear.value = .42 * k;
  }
  // ---- five beers, and what comes of them (stupor.js)
  stupor = new Stupor({sound, calm, box: () => hall?.in, onfall() {
    clear(); root.classList.add('down'); window.cabinet.fall(); if (!day.hold && (stupor.brief || !day.stays && !Q.has('weather'))) { day.next = stupor.brief ? 'after' : day.choose(); day.ready(day.next); }
  }, onsleep() {
    window.cabinet.night(); feast.forget(); beer?.clear(); play.home(); encore.tips.list = []; encore.tips.wait = []; playing = false; shove = null; creaked = false; speed = 1; Object.assign(now, {walk: 0, full: 0, used: false, busy: 0, pace: 0, trod: 0, cut: true}); root.classList.remove('there'); laid = '';
    // they have slept until some morning or other, and the sky has not waited
    if (!day.hold) { trail.out(); gaze.touched = false; dawn_(); } expose = day.now.expose[0]; wasIn = null; S.shadowsOld = true;
  }, onrest() { if (day.next) dawn_(); return !day.next || !!day.hold; }, onwake() { root.classList.remove('down', 'gone'); window.cabinet.morning(); }});
  function dawn_() { const late = stupor.brief && day.next && !day.ready(day.next); if (late) return; /* that sky is still on its way, and it is dark as long as that takes */ if (!day.stays) day.hour = Math.floor(day.hour) + 1.13 + Math.random() * .30; if (day.next && day.ready(day.next)) { day.from = day.to = day.next; day.k = 1; day.led = false; day.asked = null; day.grip = 0; day.coming = null; day.left = 60 + Math.random() * 60; day.lay(day.next); } day.next = null; expose = day.now.expose[0]; S.shadowsOld = true; }
  function giddy(dt) {
    const had = beer?.had || 0, free = !!beer && beer.on && beer.k === 0 && !beer.slide && !beer.pour.on && now.walk >= 1 && now.full < .02 && !book.out && !encore.cards?.held && !encore.sheets?.out && !feast.road && !id('guide').open && !document.hidden; if (beer) beer.enough = had > ENOUGH - .06; const was = stupor.phase; stupor.step(dt, had, free);
    if (was === 'night' && stupor.phase === 'rise') { now.cut = true; root.classList.remove('gone'); if (!stupor.brief) for (const d of doors) { d.a = .55 + Math.random() * .3; d.v = 1.5; } } /* they have hardly stopped swinging */
    const d = Math.max(0, stupor.lush - .04), z = F.daze.uniforms, quiet = calm.matches ? .4 : 1; z.uDaze.value.set(d ? .0010 * d + .0085 * d ** 2.2 : 0, .030 * d ** 1.7 * (.65 + .35 * Math.sin(time * .61)) * quiet, calm.matches ? 0 : .0052 * d ** 1.5, 0); z.uDark.value = stupor.dark; if (stupor.lush > .1) mouse.moved = true;
  }
  addEventListener('keydown', () => stupor.hurry()); addEventListener('pointerdown', () => stupor.hurry());
  // ---- a hand in the room
  const play = new Touch(S, eye, sound, spot), encore = new Encore(S, eye, play, sound, () => now.walk >= 1 && !warming && !stupor.out && !document.hidden && !id('guide').open), book = new Notebook(S, eye, sound, id('guide')), feast = new Jubilee({encore, hands: play, sound, trail, free: () => now.walk >= 1 && !warming && !stupor.out && !document.hidden && !id('guide').open}), own = e => !e.target.closest?.('button, a, dialog, input, #stick'), mouse = {x: -1, y: -1, on: false, over: null, moved: false}, wiping = new Map();
  // the beer is ready before anybody comes in: to build its mug while somebody plays would stop everything
  let beer = null, keg = null; let tapped = false; const cellar = dt => { if (!beer && !tapped && !warming && feast.t >= 0 && feast.living === 5) { tapped = true; brew().catch(e => console.info('No beer:', e?.message)); } /* on a phone it is brewed when it has been earned */ if (beer) { beer.mx = play.mx || 0; beer.my = play.my || 0; beer.step(dt, now.full > .02 || book.out); } }, brew = async () => { if (!keg) await (brewed || malt()); if (dead || beer) return; const b = keg || new Beer(R, S, F, eye, sound, spot); b.hands = play; b.more = () => now.walk >= 1 && !feast.road && !stupor.out; b.setTier(STEPS[step].tier); beer = play.beer = feast.beer = b; };
  const wipe = (e, fresh) => { const h = play.find(e.clientX, e.clientY); if (h?.kind !== 'screen') { dust.at = null; return; } const off = dust.wipe(h.u, h.v, fresh); if (off > .02 || Math.random() < .2) sound.wipe(Math.min(1, .25 + off)); };
  addEventListener('pointerdown', e => {
    mouse.x = e.clientX; mouse.y = e.clientY; play.finger = e.pointerType === 'touch'; if (dead || e.button !== 0 || !own(e) || warming || stupor.out) return;
    if (now.walk === 0 && !playing) { const h = play.lantern(e.clientX, e.clientY, lamps.filter(l => l.out)); if (h) knock(h); else if (play.pane('street')) { sound.tap(); A.water.jolt(); } return; } if (now.walk < 1) return;
    const h = now.full > .5 && !encore.cards?.held ? play.find(e.clientX, e.clientY) : play.down(e.clientX, e.clientY, e.pointerId); if (h?.kind === 'screen') { gaze.touched = true; wiping.set(e.pointerId, true); wipe(e, true); } else if (!h) { const l = play.lantern(e.clientX, e.clientY, lamps.filter(l => !l.out)); if (now.full < .5) { if (l) knock(l); else { const s = S.strike(play.o, play.d); puffs.touch(s); if (s && ofMachine(s.at)) gaze.touched = true; } } }
  });
  addEventListener('pointerdown', e => { if (now.walk >= 1 && e.target.closest?.('#stick, #buttonA, #buttonB, #pause, .screen')) gaze.touched = true; }, true);
  // two quick clicks on the picture bring it up to the eyes, and one click anywhere leads back. Who drags is wiping. With a finger it is the picture there as well: beside it lie the thumbs, and they miss now and then
  const tap = {id: null, t: -1e9, x: 0, y: 0, since: 0}, big = () => body.classList.contains('expanded'), upright = () => innerWidth < innerHeight /* there the game is as wide as the window already, and the thumbs need the rest */, clutter = () => play.poster.out || play.boy.out || beer?.out || beer?.held || encore.sheets?.out || encore.cards?.held || encore.cards?.up || book.out || id('guide').open;
  addEventListener('pointerdown', e => { if (e.button !== 0) return; tap.id = null; if (dead || warming || stupor.out || now.walk < 1 || !own(e) || clutter()) return; const t = performance.now(), glass = play.find(e.clientX, e.clientY)?.kind === 'screen'; if (big() ? t - tap.since > 450 && (glass || e.pointerType !== 'touch') : glass) Object.assign(tap, {id: e.pointerId, px: e.clientX, py: e.clientY, far: 0, big: big()}); else tap.t = -1e9; }, true);
  addEventListener('pointermove', e => { if (e.pointerId === tap.id) tap.far = Math.max(tap.far, Math.hypot(e.clientX - tap.px, e.clientY - tap.py)); });
  addEventListener('pointercancel', () => { tap.id = null; });
  addEventListener('pointerup', e => { if (e.pointerId !== tap.id) return; tap.id = null; const loose = e.pointerType === 'touch' ? 2 : 1, t = performance.now(); if (tap.far > 9 * loose || tap.big !== big()) { tap.t = -1e9; return; } if (tap.big) window.cabinet.closer(false); else if (!upright() && t - tap.t < 420 && Math.hypot(e.clientX - tap.x, e.clientY - tap.y) < 20 * loose) { tap.t = -1e9; tap.since = t; window.cabinet.closer(true); } else Object.assign(tap, {t, x: e.clientX, y: e.clientY}); });
  // off the road the thumbs' room gives way to a glass or a card that lies in it
  addEventListener('pointerdown', e => { if (e.pointerType !== 'touch' || dead || warming || stupor.out || now.walk < 1 || now.full > .02 || feast.road || !e.target.closest?.('#stick, #buttonA, #buttonB') || !play.brought(e.clientX, e.clientY)) return; e.stopPropagation(); e.preventDefault(); gaze.touched = false; play.finger = true; play.down(e.clientX, e.clientY, e.pointerId); }, true);
  // the right button turns the head
  const free = e => !e.target.closest?.('a, dialog, input'), front = () => { look.on = null; mouse.moved = true; root.classList.remove('looking'); };
  addEventListener('pointerdown', e => { if (e.button !== 2 || e.pointerType === 'touch' || dead || warming || stupor.out || !free(e) || now.full > .02) return; e.stopPropagation(); look.on = e.pointerId; look.px = e.clientX; look.py = e.clientY; root.classList.add('looking'); try { root.setPointerCapture(e.pointerId); } catch {} }, true);
  addEventListener('pointermove', e => { if (look.on !== e.pointerId) return; if (!(e.buttons & 2)) { front(); return; } const k = .42 * 2 * eye.half / innerHeight, give = (v, d, m) => { const n = v + d; return Math.max(-m, Math.min(m, Math.sign(d) === Math.sign(v) ? v + d * (1 - (v / m) ** 2 * .8) : n)); }; look.tx = give(look.tx, (e.clientX - look.px) * k, look.WIDE); look.ty = give(look.ty, -(e.clientY - look.py) * k, look.HIGH); look.px = e.clientX; look.py = e.clientY; }, true);
  for (const t of ['pointerup', 'pointercancel', 'blur']) addEventListener(t, e => { if (t === 'blur' || e.pointerId === look.on && e.button !== 0) front(); }, true);
  addEventListener('blur', () => { wiping.clear(); for (const id of [...play.play.keys()]) play.up(id); }); // whoever lets go elsewhere has let go
  addEventListener('contextmenu', e => { if (!dead && free(e)) e.preventDefault(); });
  // outside, a click on anything but the glass leads in
  addEventListener('click', e => { if (dead || warming || playing || stupor.out && root.classList.contains('down') || now.walk > 0 || e.button !== 0 || !own(e) || !body.classList.contains('ready')) return; if (play.lantern(e.clientX, e.clientY, lamps.filter(l => l.out)) || !play.pane('street')) id('start').click(); }); play.ontap = () => A.water.jolt();
  addEventListener('pointermove', e => { mouse.x = e.clientX; mouse.y = e.clientY; mouse.moved = true; mouse.on = e.pointerType !== 'touch' && own(e); if (dead) return; if (wiping.has(e.pointerId)) wipe(e); else play.move(e.clientX, e.clientY, e.pointerId); });
  for (const t of ['pointerup', 'pointercancel']) addEventListener(t, e => { wiping.delete(e.pointerId); play.up(e.pointerId); });
  const knock = h => { const d = play.d, k = (h.l.out ? 1.5 : 1.9) * (.6 + .6 * sat((h.at.y) / (.85 * h.k) * -1 + 1)); h.l.vx += d.x * k + (Math.random() - .5) * .5; h.l.vz += d.z * k * .8; sound.clank(.8); };
  const stow = () => { if (play.boy.out) play.boy.out = false; }; // the small machine stays in the hand while somebody plays: it shows the game as well
  const back = () => { if (play.poster.out) { play.poster.out = false; sound.paper(.8); } }; addEventListener('keydown', e => { back(); if (e.key === 'Escape') { stow(); beer?.close(); } if (encore.sheets?.out && /^(Escape|Enter|Arrow.*|[abzx])$/i.test(e.key)) encore.sheets.close(); else if (encore.cards?.held && /^(Escape|Enter|Arrow.*|[abzx])$/i.test(e.key)) encore.cards.close(); }); id('full').addEventListener('click', back); // whoever wants to play on gets the poster out of the way
  // held up close: the sign says how to get back
  const near = {on: false, paper: false}, clear = () => { back(); stow(); encore.sheets?.close(); encore.cards?.close(); beer?.close(); }; id('home').addEventListener('click', () => { clear(); id('home').blur(); });
  function closeup() { const s = encore.sheets, c = encore.cards; if (c?.held && c.up?.mode === 'in') { back(); stow(); beer?.close(); if (s?.out) s.close(); } /* the mail goes before everything else */ const paper = play.poster.out || !!s?.held || !!c?.held, on = paper || play.boy.out || !!beer?.out; if (on !== near.on) root.classList.toggle('closeup', near.on = on); if ((beer?.out || paper) !== near.paper) root.classList.toggle('reading', near.paper = beer?.out || paper); }
  // what lies under the pointer, looked up once a frame at most
  function feel() {
    if (look.on !== null) { mouse.over = null; return; } if (book.out) { mouse.over = touch.matches ? null : book.hover(mouse.x, mouse.y); return; } if (book.k > 0) mouse.moved = true;
    if (!mouse.moved) return; mouse.moved = false; const inside = now.walk >= 1; let h = null; if (mouse.on && now.walk === 0 && !playing) { h = play.lantern(mouse.x, mouse.y, lamps.filter(l => l.out)); if (h) h.kind = 'lantern'; else h = play.pane('street'); } else if (mouse.on && inside) { h = play.find(mouse.x, mouse.y); if (now.full > .5 && h?.kind !== 'screen' && !encore.cards?.held) h = null; if (!h && now.full < .5) { h = play.lantern(mouse.x, mouse.y, lamps.filter(l => !l.out)); if (h) h.kind = 'lantern'; } }
    if (h?.i !== undefined && !touch.matches) (h.kind === 'card' ? encore.cards : encore.sheets).thumb(h.i); play.mx = mouse.x / innerWidth * 2 - 1; play.my = mouse.y / innerHeight * 2 - 1; mouse.over = h; body.style.cursor = h && h.kind !== 'screen' ? 'pointer' : '';
  }
  // ---- the glove is lit by the place where the mouse is
  const glove = new Glove();
  function wear(dt, time, z) {
    if (!glove.show) return; const n = day.now, e = n.expose[0], k = ease((5.6 - z) / 1.4), blend = (out, inn) => out.map((v, i) => mix(v, inn[i], k));
    glove.step(dt, time, {over: now.walk > 0 && now.walk < 1 && !book.out ? null : mouse.over?.kind, shove: shove && shove.t < .95 ? Math.max(.001, shove.p) : null, veil: look.on !== null, near: ease((9.5 - z) / 6), soft: STEPS[step].tier > 3 ? 18 : STEPS[step].tier > 1 ? 9 : 5,
      key: blend(n.sunOut.map((v, i) => v * e * .36 + n.lamp[i] * e * .11 + n.sky[i] * e * .20 + .1), [2.3, 1.40, .72]), fill: blend(n.sky.map((v, i) => v * e * .30 + [.12, .10, .085][i]), [.36, .20, .11]), rim: blend(n.lamp.map(v => v * e * .12 + .1), [1.5, .72, .22])});
  }
  S.first(); choose(step); addEventListener('resize', () => { if (!dead) resize(); }); addEventListener('orientationchange', () => { if (!dead) resize(); });
  // press anything on the way in to get there sooner
  const hurry = () => { if (playing && now.walk > .05 && now.walk < 1) speed = 2.6; }; addEventListener('keydown', hurry); addEventListener('pointerdown', hurry);
  // ---- behind the black page everything that will ever be wanted is fetched, built and used once, so that nothing waits afterwards.
  // Between any two pieces the wagon gets its turn.
  const next = () => new Promise(r => { const t = setTimeout(r, 400); requestAnimationFrame(() => { clearTimeout(t); r(); }); }), settled = p => Promise.resolve(p).catch(e => console.info('Without it, then:', e?.message));
  // whatever is hidden until its hour comes is drawn once as well, and so are the mug and the sight of somebody who has had too much
  function everything() {
    const dark = F.daze.uniforms.uDark, all = [], card = encore.cards?.proof(); weeds.meet(true); S.shadowsOld = true; for (const s of [S.scene, S.late]) s.traverse(m => { if (m.isMesh && !m.visible) { const g = m.geometry, n = g.instanceCount; all.push([m, n]); m.visible = true; if (n === 0) g.instanceCount = 1; } });
    dark.value = .001; (beer || keg)?.mug.proof(F, eye, !!beer); return () => { for (const [m, n] of all) { m.visible = false; if (n === 0) m.geometry.instanceCount = 0; } if (lean) for (const m of [...S.snow.map(([m]) => m), ...S.machine.gold]) if (!m.visible) m.geometry.dispose(); /* a phone has no room for snow that does not lie. It is there again with the first picture that shows it */ weeds.meet(false); card?.(); dark.value = 0; };
  }
  const sky = async p => { await S.want(p); if (!S.thin) await S.widen(p); for (const k of ['sky', 'view', 'wide']) { await next(); if (S.skies[p]?.[k]) R.initTexture(S.skies[p][k]); } };
  // What a slow line has left behind comes when the game is there, one thing after the other, and only while nobody would feel it
  async function follow() {
    if (!slow || dead) return; await settled(machine); if (dead) return; S.thin = false; const calmly = async () => { while (!dead && (document.hidden || now.walk > 0 && now.walk < 1 || mood.hot)) await new Promise(r => setTimeout(r, 400)); };
    const jobs = saving ? [] : lean ? [['notebook', () => book.stock()], ['postcards', () => encore.cards.stock(true)]] : [['notebook', () => book.load()], ...Object.keys(PICTURE).map(p => ['sky ' + p, () => sky(p)]), ['postcards', () => encore.cards.stock()]];
    for (const [what, job] of jobs) { await calmly(); if (dead) return; await settled(job()); note(what + ' came later'); }
  }
  // The first time the mug itself comes after the doors have opened, drawn once while nobody would feel it. All that belongs to it is there by then
  async function ripen() {
    if (lean || beer) return; await settled(brewed); while (!dead && (document.hidden || now.walk > 0 && now.walk < 1 || mood.hot)) await new Promise(r => setTimeout(r, 200)); if (dead || beer) return;
    await settled(brew()); if (!beer) return; await next(); if (!beer.on) beer.mug.proof(F, eye); note('the beer came later');
  }
  // until the card has done all it was given and the screen runs evenly again
  async function eased() {
    if (!road?.on) return; const s = gl.fenceSync(gl.SYNC_GPU_COMMANDS_COMPLETE, 0); gl.flush(); let good = 0; for (const t0 = performance.now(), was = [t0]; good < 6 && was[0] - t0 < 12000 && !dead && !document.hidden;) { await next(); const t = performance.now(); good = t - was[0] < 45 && (!s || gl.getSyncParameter(s, gl.SYNC_STATUS) === gl.SIGNALED) ? good + 1 : 0; was[0] = t; } if (s) gl.deleteSync(s);
  }
  async function warm() {
    encore.tips.lamps = swung; let got = 0; slow = thin(); note(`line ${rate()?.toFixed(0) ?? '?'} Mbit${slow ? ', slow' : ''}`); if (!slow && S.thin) { S.thin = false; if (STEPS[step].tier > 3) S.finer(); } /* the large files have come by now, and they say it better than the small ones did */
    // On a slow line only what the first picture needs is waited for. If it turns out to be slow later than that, the rest is let go when everything else is done
    const load = encore.load(), needed = [load, S.winter(), glove.ready, sky(day.first.pic), (async () => { for (const n in WEATHER) { R.initTexture(F.stock(n)); await next(); } })()], done = Promise.all(needed.map(settled)), patience = (async () => { await done; await settled(machine); while (!dead && !thin()) await new Promise(r => setTimeout(r, 500)); await new Promise(r => setTimeout(r, 2500)); })();
    const fetched = [...needed, ...(slow ? [] : [load.then(() => encore.cards.stock(lean)), lean ? book.stock() : book.load(true), S.fining, ...(lean ? [] : Object.keys(PICTURE).map(sky))].map(p => Promise.race([settled(p), patience])))];
    const looks = [[0], [.30], [.52], [.75], [1], [1, 'snow'], [0, 'snow'], [1, 'fire'], [1, 'all']], all = fetched.length + looks.length + 3, count = () => told('warm', Math.min(.98, ++got / all));
    // The company has rested since the mirrors were drawn. If something is still on the road it goes on, and rests again when the card is about to be kept busy
    const come = Promise.all(fetched.map(p => settled(p).then(count))).then(() => 1); if (!await Promise.race([come, new Promise(r => setTimeout(r, 3500))])) { await eased(); road?.go?.(); } await come; await road?.still?.();
    if (!lean) try { keg = new Beer(R, S, F, eye, sound, spot); } catch (e) { console.info('No beer:', e?.message); } await next(); if (malted) await settled(brew()); // whoever has been here before has it in the cupboard
    const {ground, pack} = day, look = async (w, extra) => { now.walk = w; now.cut = true; A.meet = true; if (extra === 'snow') { day.ground = [.5, 1, 0]; day.pack = 1; } const shown = extra === 'all' ? everything() : null; tick(1 / 60); shown?.(); await next(); if (lean) await S.breathe(); if (extra === 'fire') for (const _ of play.burn.meeting()) { tick(1 / 60); await next(); } day.ground = ground; day.pack = pack; A.meet = false; count(); };
    if (held === null) for (const [w, extra] of looks) if (!dead) await look(w, extra);
    // how fine this machine can draw it at a good pace: asked now, in the two places where one stands, and not while somebody plays
    const px = new Uint8Array(4), cost = async () => { if (clock && !marks) { /* the card's own clock knows it better than waiting for it does */ gpu.length = 0; settle = 99; for (let i = 0; i < 30 && gpu.length < 9 && !dead; i++) { tick(1 / 60); await next(); } settle = 0; const c = gpu.splice(0).slice(2).sort((x, y) => x - y); if (c.length > 4) return c[c.length >> 1]; } const t = []; for (let i = 0; i < 9 && !dead; i++) { const t0 = performance.now(); tick(1 / 60); gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.UNSIGNED_BYTE, px); if (i > 2) t.push(performance.now() - t0); await next(); } return t.sort((x, y) => x - y)[t.length >> 1]; };
    for (const w of held === null && !known ? [1, 0] : []) { now.walk = w; now.cut = true; let better = false; for (let i = 0; i < 6 && fixed < 0 && !dead; i++) { const ms = await cost(); /* there is more in it than its name says: then it is better to find that out here than in the middle of the game */ if (w && step > best && (better || !i) && ms * costs(step - 1, 2.75) / costs(step, 2.75) < GOAL) { better = true; choose(step - 1, `at the door, ${ms.toFixed(1)} ms`); await settled(S.fining); continue; } if (ms < 14 || step >= STEPS.length - 2) break; better = false; choose(Math.min(STEPS.length - 2, step + (ms > 34 ? 3 : ms > 22 ? 2 : 1)), `at the door, ${ms.toFixed(1)} ms`); await settled(S.fining); } count(); }
    // what is left over goes into the wind
    { now.walk = 0; now.cut = true; const spare = plain < 0 && !known ? GOAL - await cost() : GOAL - costs(step, score); let n = breeze(spare); if (n && !windy) await prime(R, STORM); /* nobody had thought that there would be a wind */ if (n && !dead) { blow(n, 'at the door'); if (plain < 0) for (; n && !dead && await cost() > GOAL + 1.4; ) blow(--n, 'too much'); A.meet = true; tick(1 / 60); A.meet = false; } }
    if (slow) road?.part('game', 1); /* the street may be looked at while the cartridge is still on its way: below the doors it says how far */ else { const m = settled(machine).then(() => 1); if (!await Promise.race([m, next()])) { await eased(); road?.go?.(); } await m; } // it is the heaviest thing on the road, and nothing here has waited for it
  }
  // the sounds need no more than the emulator's voice, so they are made while its cartridge is still on the road. A browser that has none is not waited for
  let heard = 0; const until = async f => { const t0 = performance.now(); while (performance.now() - t0 < 60000 && !f() && !body.classList.contains('failed')) await next(); }, machine = Promise.all([until(() => window.cabinet.audio || heard && performance.now() - heard > 4000).then(() => Promise.race([sound.ready(), new Promise(r => setTimeout(r, 15000))])).then(() => note(window.cabinet.audio ? 'the sound is ready' : 'no sound here')), until(() => { if (seen && !heard) heard = performance.now(); return seen > 2; }).then(() => note('the game runs'))]).then(async () => { for (let i = 0; i < 90 && encore.band; i++) { window.cabinet.music(encore.band.sizes); if (i % 6 === 5) await next(); } }); // and where the machine keeps its tunes is looked up now
  warming = true; const from = now.walk; S.both = true; reach('first pictures'); await warm(); S.both = false; if (dead) return; now.walk = from; now.cut = true; expose = day.now.expose[from ? 1 : 0]; wasIn = null; F.keep = 0; S.shadowsOld = true; if (Q.get('try') === 'oregon') feast.wish = [+Q.get('left') || 5, Q.has('purse') ? +Q.get('purse') : 400]; else if (Q.has('try')) trail.rehearse(Q.get('try')); for (const d of doors) d.a = d.v = 0; for (let i = 0; i < 3; i++) tick(1 / 60);
  await eased(); road?.go?.(); if (dead) return; root.classList.add('shown'); told('warm', 1); if (road) await road.gone; if (dead) return; gpu.length = gaps.length = 0; settle = 0; warming = false; lay(true); requestAnimationFrame(t => { last = t; requestAnimationFrame(frame); }); 
  // The browser has never drawn this page without the black before it, and the card may still be busy with our shaders: both would show as a
  // halt just when the curtain goes up. So the page is drawn beneath it first, and it goes up when forty frames in a row have come in time
  road?.near(); for (let good = 0, t0 = performance.now(), was = t0; good < (lean ? 20 : 40) && was - t0 < (lean ? 2500 : 6000) && !dead;) { await next(); const t = performance.now(); good = t - was < 45 ? good + 1 : 0; was = t; } S.open(day.first.pic); road?.lift(); follow(); ripen(); settle = lean ? -60 : 0; gaps.length = 0; up = 1; reach(`curtain up, step ${step}, ${W}x${H}`);
  book.clear = clear; window.cabinet.notebook = book;
  window.saloon = {weeds, feast, stupor, get beer() { return beer; }, get hall() { return hall; }, gaze, encore, book, look, S, F, A, R, eye, now, doors, day, trail, WEATHER, lamps, play, sound, dust, puffs, mouse, glove, spot, marks, tick, pass: dt => { time += dt; tick(dt); }, get step() { return step; }, get gpu() { return gpu.slice(-8); }, choose, card, view: () => view, ms: () => Object.fromEntries(Object.entries(marks || {}).map(([k, v]) => [k, +(v.reduce((x, y) => x + y, 0) / v.length).toFixed(3)]))};
}
if (root.classList.contains('deep')) open().catch(e => { console.error(e); giveUp(e.message); });

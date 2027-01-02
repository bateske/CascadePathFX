// The mail from Oregon. Some while after a wagon has come through, a card blows in at the door: it tumbles as a stiff thing
// tumbles, planes, wobbles, and stands before the eyes with its picture. A click turns it over, and there is the whole trip in a
// borrowed quill. A click beside it, and it goes to the others, which lean above the keys to the left of the music. A click there
// spreads them all out in the hand. Each has been bought where it was drawn and was carried from there to the end of the road.
import * as T from './vendor/three.js';
import {get, store} from './larder.js';
import {ROOMLIGHT, light, solid, AIRY, put} from './props.js';
import {lean} from './phones.js';
import {write, dice} from './postcard.js';

const V = (x = 0, y = 0, z = 0) => new T.Vector3(x, y, z), M = () => new T.Matrix4(), Q = () => new T.Quaternion(), E = (x, y, z) => new T.Euler(x, y, z), sat = x => Math.max(0, Math.min(1, x)), ease = x => { x = sat(x); return x * x * (3 - 2 * x); }, mix = (a, b, k) => a + (b - a) * k;
const W = .14, H = .09, THICK = .00045, LEAN = .22, KEEP = 'saloon-cards', MOST = 60, PLACES = [0, 3, 4, 5, 6, 7, 10, 12, 16, 17], LAYER = .0008; // metres; how many are kept; how far apart they are in the hand
const FLY = 4.2, HERE = 1.6; // the way in, and from when on it is in the way of the room

const VERTEX = `precision highp float; in vec4 aP; in float aA; uniform mat4 modelMatrix, uVP, uWas, uMoved; uniform vec3 uEye; uniform vec4 uBend, uBent; uniform float uNear; out vec3 vP, vN; out vec2 vU; out float vSide; out vec4 vNow, vOld;
const vec2 S = vec2(${W}, ${H});
vec3 plate(vec2 p, float up, vec4 b, out vec3 n) { n = normalize(vec3(-2. * b.x * p.x - b.z * p.y, -2. * b.y * p.y - b.z * p.x, 1.)); return vec3(p, b.x * (p.x * p.x - S.x * S.x / 12.) + b.y * (p.y * p.y - S.y * S.y / 12.) + b.z * p.x * p.y) + n * up; }
void main() { vec2 h = S * .5, p = aP.xy * S, o = vec2(0.); float r = uBend.w; // a face, a round corner or an edge
  if (aP.w > 1.5) { o = vec2(abs(aP.x) > .4999 ? sign(aP.x) : 0., abs(aP.y) > .4999 ? sign(aP.y) : 0.); if (o.x != 0. && o.y != 0.) o = abs(aA) > .5 ? vec2(o.x, 0.) : vec2(0., o.y); if (o.x != 0.) p.y = clamp(p.y, r - h.y, h.y - r); else p.x = clamp(p.x, r - h.x, h.x - r); }
  else if (aP.w > .5) { o = vec2(cos(aA), sin(aA)); p = sign(aP.xy) * (h - r) + o * r; }
  vec3 n, m; vec3 q = plate(p, aP.z * ${(THICK / 2).toFixed(6)}, uBend, n), l = plate(p, aP.z * ${(THICK / 2).toFixed(6)}, uBent, m); vec4 w = modelMatrix * vec4(q, 1.); vP = w.xyz; vN = mat3(modelMatrix) * (aP.w > .5 ? vec3(o, 0.) : n * aP.z); vU = p / S + .5; vSide = aP.w > .5 ? 0. : aP.z; vNow = gl_Position = uVP * w; vOld = uWas * (uMoved * vec4(l, 1.));
  vec4 near = uVP * vec4(vP + normalize(uEye - vP) * uNear, 1.); gl_Position.z = near.z / near.w * gl_Position.w; }`;
// those below the uppermost of a stack at rest, all in one: of them one sees the edges, and a margin here and there
const STACK = `precision highp float; in vec3 position, normal; in vec2 uv; in vec4 aAge, aOver; uniform mat4 uAt, uVP, uWas; out vec3 vP, vN; out vec2 vU; out float vSide; out vec4 vNow, vOld; flat out vec4 vAge, vOver; void main() { vec4 w = uAt * vec4(position, 1.); vP = w.xyz; vN = mat3(uAt) * normal; vU = uv; vSide = normal.z > .5 ? 1. : 0.; vAge = aAge; vOver = aOver; vNow = gl_Position = uVP * w; vOld = uWas * w; }`;
const stock = many => `${ROOMLIGHT} in vec3 vP, vN; in vec2 vU; in float vSide; in vec4 vNow, vOld; uniform vec4 uTone; ${many ? `flat in vec4 vAge, vOver;
#define uAge vAge
` : 'uniform sampler2D uFront, uBack, uSmall; uniform vec4 uAge, uCell, uOver[4]; uniform vec3 uShow;'} // age, which one, light in the hand, corner; where on the small sheet; who lies over it; how much of the large picture has come, how much of the writing
const vec2 C = vec2(14., 9.);
float shade(vec2 u, vec4 o) { if (o.w <= 0.) return 0.; vec2 q = (u - .5) * C - o.xy; float c = cos(o.z), s = sin(o.z); q = abs(vec2(c * q.x + s * q.y, c * q.y - s * q.x)) - C * .5; return .50 * exp(-length(max(q, 0.)) / o.w); } // in centimetres
void main() {
  vec2 u = vU, m = (u - .5) * C; float worn = uAge.x, own = uAge.y * 17.3, side = vSide; vec2 s = m + own;
  vec2 c = abs(m) - C * .5 + uAge.w; float out_ = length(max(c, 0.)) + min(max(c.x, c.y), 0.) - uAge.w, rag = vnoise(s * 6.); ${lean ? 'if (abs(side) > .5) { float e = out_ + worn * .022 * rag; hem = clamp(.5 - e / fwidth(e), 0., 1.); if (hem <= 0.) discard; }' : 'if (abs(side) > .5 && out_ + worn * .022 * rag > 0.) discard;'}
  vec3 n = normalize(vN), v = normalize(uEye - vP), g = n; float rim = max(0., -out_);
  // Card: it came off the same pile everywhere. What was carried for months has gone darker, and most so where hands were
  vec2 z = s + (vec2(fbm(s * 2.3), fbm(s * 2.3 + 31.)) - .47) * 1.1; float cloud = fbm(z * .42), fine = vnoise(s * vec2(61., 17.)) * .5 + vnoise(s * vec2(15., 71.)) * .5, fox = smoothstep(.79, .93, vnoise(z * 1.1 + 7.)) * .5 + smoothstep(.83, .95, vnoise(z * 2.7 + 3.)) * .5; // nothing on it has a straight side
  vec3 paper = vec3(.840, .775, .640) * (.975 + .05 * fine); paper *= mix(vec3(1.), vec3(.835, .755, .620), worn * (.78 + .44 * cloud)); paper *= 1. - (.04 + .13 * worn) * exp(-rim * mix(5., 2.4, worn)) * (.5 + cloud); paper = mix(paper, paper * vec3(.74, .58, .40), fox * (.12 + .34 * worn));
  float hand = 0.; { vec2 a = side * vec2(5.1 - 1.3 * fract(own * 1.7), -1.9 - 1.1 * fract(own * 2.9)); a.x = fract(own) > .5 ? a.x : -a.x; vec2 q = (m - a) * mat2(.94, -.34, .34, .94) / vec2(.78, 1.05); float r = length(q); hand = smoothstep(1., .35, r) * (.55 + .45 * sin(r * 30. + 3. * vnoise(q * 3.) + q.y * 6.)) * worn; } // somebody's thumb
  paper *= 1. - .13 * hand; paper *= 1. - .09 * worn * smoothstep(.74, .90, vnoise(z * 19.) * .6 + vnoise(s * 47.) * .4); // dust of the road
  float where_ = own * 3.1, cx = fract(where_) > .5 ? 1. : -1., cy = fract(where_ * 1.7) > .4 ? 1. : -1., d = dot(vec2(cx, cy) * .7071, m) - dot(vec2(.7071), C * .5) + .75 + .5 * fract(where_ * 2.3) + .05 * sin(m.x * 2.3 + own) + .02 * (vnoise(s * 5.) - .5), fold = exp(-d * d * 700.) * (.45 + .75 * vnoise(s * 2.6)) * smoothstep(.30, .85, worn); paper *= 1. - .16 * fold; // a corner that has once been bent
  vec3 al = paper; ${many ? `if (side > .5) { vec2 k = abs(m) - C * .5 + .44; al *= 1. - .6 * smoothstep(.02, .0, abs(max(k.x, k.y - .0))); } else al *= .80;` : `if (abs(side) > .5) {
    vec2 q = vec2(side > 0. ? u.x : 1. - u.x, 1. - u.y); vec3 a = texture(uSmall, uCell.xy + q * uCell.zw).rgb, f = texture(uFront, q).rgb, b = texture(uBack, q).rgb; vec3 ink = side > 0. ? mix(a, f, uShow.x) : mix(vec3(1.), b, uShow.y);
    ink = pow(ink, vec3(1.9)); float rub = worn * (.04 + .13 * smoothstep(.50, .80, fbm(z * 1.6 + 3.) * .75 + vnoise(s * 21.) * .25) + .25 * exp(-rim * 9.) + .5 * fold); al = paper * mix(ink, vec3(1.), rub); } else al *= mix(.86, .74, worn);`} // the ink has come off where it rubbed on something
  vec3 X = normalize(cross(vec3(0., 1., .001), g)), Y = cross(g, X); n = normalize(n + (X * (vnoise(s * 14.) - .5) + Y * (vnoise(s * 14. + 40.) - .5)) * .035 + (X * cx + Y * cy) * side * fold * .22 * sign(d));
  vec3 L = mix(lightAt(vP, n, .04), textureLod(uEnv, n, 5.).rgb * uEnvGain * uTone.x + uLampC * uTone.y * (max(0., dot(n, normalize(vec3(-.42, .72, .55)))) * .82 + .18), uAge.z); L = mix(L, vec3(lum(L)) * vec3(1.14, 1.0, .80), .42 * uAge.z) * mix(1., 1.50, uAge.z); float over = 0.; // whoever looks at a card for a while sees its colours by lamplight too
  ${many ? 'over = side > .5 ? shade(u, vOver) : 0.; L *= mix(.72, 1., smoothstep(-4.4, -2., m.y));' : 'if (side > 0.) for (int i = 0; i < 4; i++) over = max(over, shade(u, uOver[i]));'}
  finish(al * L * (1. - over) * uTone.z, n, .62, .16, vNow, vOld); }`;
const FRAGMENT = stock(false), STACKED = stock(true), PAPER = {side: T.DoubleSide, alphaToCoverage: lean}; // on a phone the worn edge is smoothed by how much of a point it covers
// the shade they throw on the wood behind them
const SHADE_VERTEX = `precision highp float; in vec3 position; uniform mat4 modelMatrix, uVP; out vec2 at; void main() { at = position.xy * 2.; vec4 w = uVP * modelMatrix * vec4(position.xy * vec2(${(W * 1.16).toFixed(4)}, ${(H * 1.14).toFixed(4)}) + vec2(.0025, -.003), -.0009, 1.); w.z -= .00001 * w.w; gl_Position = w; }`;
const SHADE_FRAGMENT = `precision highp float; layout(location = 0) out vec4 o0; in vec2 at; uniform float uDark; void main() { vec2 d = smoothstep(vec2(1.), vec2(.80), abs(at)); o0 = vec4(0., 0., 0., .42 * d.x * d.y * uDark); }`;
export const sources = () => [[VERTEX, FRAGMENT], [STACK, STACKED], [SHADE_VERTEX, SHADE_FRAGMENT]];

// one card: two faces that can bend, four round corners, and the edge between
function plate() {
  const P = [], A = [], idx = [], nx = 14, ny = 9; for (const side of [1, -1]) { const o = P.length / 4; for (let j = 0; j <= ny; j++) for (let i = 0; i <= nx; i++) { P.push(i / nx - .5, j / ny - .5, side, 0); A.push(0); if (i && j) { const k = o + j * (nx + 1) + i, a = k - nx - 2; side > 0 ? idx.push(a, a + 1, k - 1, k - 1, a + 1, k) : idx.push(a, k - 1, a + 1, a + 1, k - 1, k); } } }
  const ring = []; const edge = (x0, y0, x1, y1, n, up) => { for (let i = 0; i <= n; i++) ring.push([mix(x0, x1, i / n), mix(y0, y1, i / n), 2, up]); }, corner = (x, y, a) => { for (let i = 0; i <= 5; i++) ring.push([x, y, 1, a + i / 5 * Math.PI / 2]); }; edge(-.5, -.5, .5, -.5, nx, 0); corner(.5, -.5, -Math.PI / 2); edge(.5, -.5, .5, .5, ny, 1); corner(.5, .5, 0); edge(.5, .5, -.5, .5, nx, 0); corner(-.5, .5, Math.PI / 2); edge(-.5, .5, -.5, -.5, ny, 1); corner(-.5, -.5, Math.PI);
  const o = P.length / 4; ring.forEach(([x, y, kind, a], i) => { for (const side of [1, -1]) { P.push(x, y, side, kind); A.push(a); } const k = o + 2 * i, n = o + 2 * ((i + 1) % ring.length); idx.push(k, k + 1, n, n, k + 1, n + 1); }); const g = new T.BufferGeometry(); g.setAttribute('aP', new T.BufferAttribute(new Float32Array(P), 4)); g.setAttribute('aA', new T.BufferAttribute(new Float32Array(A), 1)); g.setIndex(idx); return g;
}

// What has been kept, or handed over, is looked through before anything is done with it
const whole = (x, a, b, or = a) => Number.isFinite(+x) && x !== null && x !== '' ? Math.max(a, Math.min(b, Math.round(+x))) : or, rows = x => Array.isArray(x) ? x.filter(q => q && typeof q === 'object').slice(0, 20) : [];
function sift(r) {
  if (!r || typeof r !== 'object') return null; const five = (x, f) => [0, 1, 2, 3, 4].map(i => f(Array.isArray(x) ? x[i] : undefined)), date = q => ({on: whole(q.on, 0, 2000), ...(Number.isFinite(q.month) && Number.isFinite(q.day) ? {month: whole(q.month, 0, 11), day: whole(q.day, 1, 31)} : {})});
  return {at: whole(r.at, 0, 9e15), seed: whole(r.seed, 1, 4294967295, 1), place: PLACES.includes(r.place) ? r.place : 17, wear: Number.isFinite(r.wear) ? sat(r.wear) : 0, job: whole(r.job, 0, 2), names: five(r.names, s => String(s ?? '').replace(/[^A-Za-z' -]/g, '').slice(0, 8)), health: five(r.health, h => whole(h, 0, 255, 0)), dead: five(r.dead, d => whole(d, 0, 10)), month: whole(r.month, 0, 11, 8), day: whole(r.day, 1, 31, 14), elapsed: whole(r.elapsed, 0, 2000), miles: whole(r.miles, 0, 9999), dollars: whole(r.dollars, 0, 65535), kills: whole(r.kills, 0, 65535), stock: Array.isArray(r.stock) ? r.stock.slice(0, 8).map(n => whole(n, 0, 65535)) : [], raft: !!r.raft,
    stops: rows(r.stops).map(q => ({site: whole(q.site, 0, 17), ...date(q)})), lost: rows(r.lost).slice(0, 5).map(q => ({who: whole(q.who, 0, 4), cause: whole(q.cause, 0, 10), ...date(q), site: whole(q.site, 0, 17)})), rivers: rows(r.rivers).slice(0, 5).map(q => ({site: whole(q.site, 0, 17), how: ['ferry', 'guide'].includes(q.how) ? q.how : 'own', swamped: !!q.swamped}))};
}
const blank = () => { const t = new T.DataTexture(new Uint8Array([255, 255, 255, 255]), 1, 1); t.needsUpdate = true; return t; };

export class Cards {
  constructor(S, eye, sound, tips) {
    this.S = S; this.eye = eye; this.sound = sound; this.tips = tips; this.all = []; this.wait = []; this.up = null; this.k = 0; this.dist = .4; this.rx = this.ry = 0; this.still = matchMedia('(prefers-reduced-motion: reduce)'); this.fan = {on: false, k: 0, pick: -1, plan: null, tone: 0}; this.busy = () => false; this.awake = true; this.large = new Map(); this.none = blank();
    this.nest = tips.piano.clone().multiply(M().makeTranslation(-.425, .879 * 1.1 + H / 2 * Math.cos(LEAN) + .0052, .3945 + H / 2 * Math.sin(LEAN) + .0012)).multiply(M().makeRotationX(-LEAN)); this.unnest = this.nest.clone().invert(); this.F = this.nest.clone(); this.shape = plate();
    // for whoever throws coins about: here is something for them to bounce off, if they have room for a second pile
    this.body = {to: this.unnest, from: this.nest, out: [3, 5], lo: V(-W / 2, -H / 2, -.03), hi: V(W / 2, H / 2, .005), many: () => this.fan.k || !this.lying.length ? 0 : this.lying.length};
    this.own = light(S); this.tone = {value: new T.Vector4(.9, .33, 1, 0)}; this.below = put(S, S.scene, new T.BufferGeometry(), solid(STACK, STACKED, {...this.own, uAt: {value: this.nest}, uTone: this.tone}, PAPER)); this.below.visible = false; { const p = new T.PlaneGeometry(1, 1); p.deleteAttribute('uv'); p.deleteAttribute('normal'); this.shade = put(S, S.late, p, solid(SHADE_VERTEX, SHADE_FRAGMENT, {...this.own, uDark: {value: 1}}, AIRY), 0); this.shade.visible = false; this.shade.matrix.copy(this.nest); this.shade.matrixWorld.copy(this.nest); }
    let old = []; try { old = JSON.parse(localStorage.getItem(KEEP)) || []; } catch {} this.book = (Array.isArray(old) ? old : []).map(sift).filter(Boolean).slice(-MOST);
    this.ready = (this.book.length ? this.fetch() : Promise.resolve()).then(() => { for (const r of this.book) this.make(r); this.awake = true; }).catch(() => {});
  }
  get out() { const a = this.up; return this.fan.on || !!a && (a.mode !== 'in' || a.t > HERE); }
  get held() { return this.out; }
  get lying() { return this.all.filter(a => a !== this.up && a.mode !== 'back' || a.mode === 'hand'); }
  // the small pictures and the letters; the large ones come one by one, when they are wanted
  fetch() { return this.coming ||= Promise.all([this.picture('cards/small.webp').then(t => { this.small = t; for (const a of this.all) a.own.uSmall.value = t; }), get('cards/hand.json', 'json').then(h => { this.letters = h; }), document.fonts.load('40px "Cascade Wood"').catch(() => {})]).catch(e => { this.coming = null; throw e; }); }
  // everything the mail will ever need is in the house before anybody comes in. The large pictures stay packed until one is wanted
  stock(lean) { return Promise.all([lean ? store('cards/small.webp', 'cards/hand.json') : this.fetch(), store(...PLACES.map(p => `cards/${p}.webp`))]); }
  async picture(name) { const t = new T.Texture(await createImageBitmap(await get(name, 'blob'), {premultiplyAlpha: 'none', colorSpaceConversion: 'none'})); t.flipY = false; t.anisotropy = 8; t.minFilter = T.LinearMipmapLinearFilter; t.generateMipmaps = true; t.needsUpdate = true; this.S.renderer.initTexture(t); t.source.data.close?.(); /* the card has it now */ return t; }
  // the large picture of a place. No more than three of them are kept at hand, and on a phone one
  front(place) { let p = this.large.get(place); if (p) { this.large.delete(place); this.large.set(place, p); return p; } p = {tex: null}; p.come = this.picture(`cards/${place}.webp`).then(t => { p.tex = t; }, () => { this.large.delete(place); }); this.large.set(place, p); for (const [k, q] of this.large) if (this.large.size > (this.S.frugal ? 1 : 3) && q.tex && k !== this.up?.r.place && k !== place) { this.large.delete(k); for (const a of this.all) if (a.r.place === k) { a.own.uFront.value = this.none; a.own.uShow.value.x = 0; } q.tex.dispose(); q.tex.source.data.close?.(); } return p; }
  make(r) {
    const R = dice(r.seed + 11), n = PLACES.indexOf(r.place), age = .10 + .90 * r.wear, own = {uFront: {value: this.none}, uBack: {value: this.none}, uSmall: {value: this.small || this.none}, uAge: {value: new T.Vector4(age, 1 + R() * 40, 0, 0)}, uCell: {value: new T.Vector4(n % 2 / 2, (n / 2 | 0) / 5, .5, .2)}, uOver: {value: [0, 0, 0, 0].map(() => new T.Vector4(0, 0, 0, 0))}, uShow: {value: V(0, 0, 0)}, uTone: {value: new T.Vector4(.9, .33, 1, 0)}, uBend: {value: new T.Vector4(0, 0, 0, 0)}, uBent: {value: new T.Vector4(0, 0, 0, 0)}, uMoved: {value: M()}, uNear: {value: 0}}; own.uAge.value.w = .05 + .13 * age; own.uBend.value.w = own.uBent.value.w = own.uAge.value.w / 100;
    const w = (R() * 2 - 1) * .030, a = {r, own, skew: [(R() * 2 - 1) * .0036, Math.abs(w) * W * .5, w], loose: [(R() * 2 - 1) * .035, (R() * 2 - 1) * .05, (R() * 2 - 1) * .045], x: 0, y: 0, z: 0, w: 0, lift: 0, turn: 0, turned: 0, mode: '', t: 0, s: 0, pan: 0, c: V(), q: Q(), mesh: put(this.S, this.S.scene, this.shape, solid(VERTEX, FRAGMENT, {...this.own, ...own}, PAPER))}; a.mesh.visible = false; this.all.push(a); return a;
  }
  home(a, i = this.all.indexOf(a)) { const [x, y, w] = a.skew; return this.nest.clone().multiply(M().makeTranslation(x, y, i * THICK)).multiply(M().makeRotationZ(w)); }

  // ---- the mail has come
  arrive(trip) {
    const r = sift({...trip, seed: (Math.random() * 4294967295 >>> 0) || 1}); if (!r) return; if (!r.at) r.at = Date.now(); const R = dice(r.seed ^ 0x9e3779b9), seen = [...new Set([...r.stops.map(s => s.site), 17])].filter(s => PLACES.includes(s)), have = p => this.book.filter(b => b.place === p).length, least = Math.min(...seen.map(have)), few = seen.filter(p => have(p) === least);
    r.place = few[Math.floor(R() * few.length)]; const stop = r.stops.find(s => s.site === r.place); r.wear = r.place === 17 ? 0 : sat((r.elapsed - (stop?.on ?? r.elapsed)) / 150); this.book.push(r); this.book = this.book.slice(-MOST); this.keep(); this.wait.push({r, in: .4}); this.awake = true; this.fetch().catch(() => {}); this.front(r.place);
  }
  keep() { try { localStorage.setItem(KEEP, JSON.stringify(this.book)); } catch {} }
  show(r) { while (this.all.length >= MOST) this.drop(this.all[0]); const a = this.make(r); a.fine = !!this.front(r.place).tex; this.up = a; a.mode = 'in'; a.t = 0; a.fresh = true; a.heard = 0; this.pen(a); this.say('gust'); }
  // one that nobody sees, for the page to draw while it loads: Windows finishes a shader when it is first drawn with, and that stopped the first card in the air
  proof() { const a = this.make(sift({seed: 1, place: 17})); a.mesh.matrix.copy(this.nest); this.pen(a, !this.S.frugal); this.scribble(400); return () => { this.quill = null; this.all.splice(this.all.indexOf(a), 1); a.mesh.removeFromParent(); this.proved = a.mesh.material; /* as long as somebody has it, its shader is not thrown away */ }; }
  drop(a) { this.all.splice(this.all.indexOf(a), 1); a.mesh.removeFromParent(); a.mesh.material.dispose(); }
  // The writing is done while nobody looks at that side yet, a word or two in every picture
  pen(a, large = true) { if (large) this.front(a.r.place); if (this.quill?.a === a) return; if (this.quill) { this.quill.a.own.uShow.value.y = 0; this.quill.a.own.uBack.value = this.none; } const c = this.sheet ||= document.createElement('canvas'); if (!this.back) { this.back = new T.CanvasTexture(c); this.back.flipY = false; this.back.anisotropy = 8; } this.quill = {a, go: null, done: false}; }
  scribble(ms) { const q = this.quill; if (!q || q.done || !this.letters) return; const end = performance.now() + ms; try { q.go ||= write(this.sheet, this.letters, q.a.r, this.S.frugal ? .43 : 1); do if (q.go.next().done) { q.done = true; this.back.needsUpdate = true; this.S.renderer.initTexture(this.back); q.a.own.uBack.value = this.back; q.a.own.uShow.value.y = 1; } while (!q.done && performance.now() < end); } catch { q.done = true; } }
  say(what) { const s = this.sound; if (!s) return; if (s.card) return s.card(what); if (what === 'flip') s.paper?.(.35); else if (what === 'down') { s.sheet?.('off'); s.knock?.(.05, 520); } else if (what === 'spread') { s.paper?.(.6); s.knock?.(.03, 700, .1); } else if (what === 'pick') s.knock?.(.022, 900); else s.sheet?.(what); }

  // ---- where things are
  // before the eyes: far enough off to be seen whole. Who holds a narrow window up reads the writing from closer by, first the message and further to the right the address
  view(a, mx, my) {
    const v = this.eye, back = V().setFromMatrixColumn(v.look, 2), up = V().setFromMatrixColumn(v.look, 1), right = V().setFromMatrixColumn(v.look, 0), full = Math.max(H / (v.half * 2 * .84), W / (v.wide * 2 * .93), .15), part = Math.max(H / (v.half * 2 * .84), W * .63 / (v.wide * 2 * .97), .15), over = ease((a.turn % (2 * Math.PI)) / Math.PI > 1 ? 2 - (a.turn % (2 * Math.PI)) / Math.PI : (a.turn % (2 * Math.PI)) / Math.PI), dist = mix(full, part, over), pan = over * sat((full - part) / full * 3) * mix(.026, -.030, ease((mx - .05) / .55)) * 1.0;
    a.dist = dist; return {at: v.at.clone().addScaledVector(back, -dist).addScaledVector(up, (v.shift || 0) * dist).addScaledVector(right, v.ray[2].dot(right) * dist + a.pan), turn: Q().setFromRotationMatrix(M().makeBasis(right, up, back)).multiply(Q().setFromEuler(E(this.rx, this.ry, -.010))), pan, dist, right, up, back};
  }
  // How to lay them out: in rows, as loosely as there is room for, and rather over one another than too small
  plan() {
    const v = this.eye, n = this.all.length, key = [n, v.half.toFixed(4), v.wide.toFixed(4)].join(); if (this.fan.plan?.key === key) return this.fan.plan; const wide = v.wide * 2 * .90, high = v.half * 2 * .76, sx = Math.max(.50, 1.09 - Math.max(0, n - 6) * .020), sy = Math.max(.66, 1.13 - Math.max(0, n - 6) * .014); let best = null;
    for (let rows = 1; rows <= Math.min(n, 14); rows++) { const cols = Math.ceil(n / rows), brick = rows > 1 && n > cols ? .28 : 0, w = Math.min(wide / (1 + sx * (cols - 1 + brick)), high / (H / W) / (1 + sy * (rows - 1))); if (!best || w > best.w * 1.04) best = {rows, cols, w, brick}; }
    const dist = Math.max(.36, W / best.w), at = []; for (let i = 0; i < n; i++) { const row = i / best.cols | 0, col = i % best.cols, here = Math.min(best.cols, n - row * best.cols), [a, b, c] = this.all[i].loose; at.push([((col - (here - 1) / 2) * sx + (here === best.cols ? (row % 2 - .5) * best.brick : 0) + a) * W, (((best.rows - 1) / 2 - row) * sy + b) * H - .012 * ((col - (here - 1) / 2) / Math.max(1, best.cols)) ** 2 * W * 10, c - .05 * (col - (here - 1) / 2) / Math.max(1, best.cols), i * LAYER]); }
    return this.fan.plan = {key, dist, at, reach: Math.max(...at.map(p => Math.abs(p[0])))};
  }
  // out over the piano's edge first, then in an arc to the hand
  frame(K) {
    const v = this.eye, p = this.plan(), back = V().setFromMatrixColumn(v.look, 2), up = V().setFromMatrixColumn(v.look, 1), right = V().setFromMatrixColumn(v.look, 0), far = p.dist + LAYER * this.all.length + .10 * this.fan.low, base = v.at.clone().addScaledVector(back, -far).addScaledVector(up, (v.shift || 0) * far + v.half * .02 * far).addScaledVector(right, v.ray[2].dot(right) * far), look = Q().setFromRotationMatrix(M().makeBasis(right, up, back)), p0 = V(), q0 = Q(), u = ease((K - .08) / .72), g = 1 - u; this.nest.decompose(p0, q0, V());
    const c = base.multiplyScalar(u * u).addScaledVector(p0, g * g).addScaledVector(V(1.50, 1.62, .20), 2 * u * g); c.y += .05 * ease(K / .10) * (1 - ease((K - .2) / .4)); return this.F.compose(c, q0.slerp(look, u), V(1, 1, 1));
  }
  // how far one has to be pushed up, in its own layer, before nothing lies over it any more
  free(i) { const at = this.plan().at, [x, y] = at[i]; let up = 0; for (let j = i + 1; j < at.length; j++) { if (at[j] && Math.abs(at[j][0] - x) < W * 1.06 && at[j][1] > y - H * 1.12 && at[j][1] < y + H * 1.12) up = Math.max(up, at[j][1] + H * 1.12 - y); } return up; }

  // ---- hands
  find(box) { if (this.fan.k || !this.all.length) return null; const n = this.lying.length; return n ? box(this.unnest, V(-W / 2 - .004, -H / 2 - .002, -.002), V(W / 2 + .004, H / 2 + .003, n * THICK + .008)) : null; }
  // on: the card before the eyes is under this point; i: which of those in the hand is
  under(x, y) {
    const X = x / innerWidth * 2 - 1, Y = 1 - y / innerHeight * 2, a = this.up; if (a) return {kind: 'card', t: .1, on: this.inside(a.mesh.matrix, X, Y)}; const f = this.fan; if (!f.on || f.k < .5) return {kind: 'card', t: .1}; const at = this.plan().at;
    for (let i = this.all.length - 1; i >= 0; i--) { const [px, py, w, z] = at[i], up = i === f.pick ? this.all[i].lift : 0; if (this.inside(this.F.clone().multiply(M().makeTranslation(px, py + up / 2, z)).multiply(M().makeRotationZ(w)), X, Y, up / 2)) return {kind: 'card', t: .1, i}; } return {kind: 'card', t: .1};
  }
  inside(m, X, Y, more = 0) { const vp = this.eye.vp, c = [[-1, -1], [1, -1], [1, 1], [-1, 1]].map(([a, b]) => V(a * W / 2, b * (H / 2 + more), 0).applyMatrix4(m).applyMatrix4(vp)); let s = 0; for (let i = 0; i < 4; i++) { const p = c[i], q = c[(i + 1) % 4]; s += Math.sign((q.x - p.x) * (Y - p.y) - (q.y - p.y) * (X - p.x)); } return Math.abs(s) === 4; }
  thumb(i) { const f = this.fan; if (i === undefined || i === f.pick || this.up || !f.on) return; f.pick = i; this.awake = true; this.front(this.all[i].r.place); this.say('pick'); }
  // A click: on the stack, and it comes to hand; on one of them, and it comes closer; on that one, and it turns over; beside it, and back it goes
  touch(h, finger) {
    const f = this.fan, a = this.up; this.awake = true; if (a) { if (a.mode === 'in' && a.t < HERE || a.mode === 'back') return; if (h?.on) { a.turned += Math.PI; a.spin = 0; this.scribble(400); this.say('flip'); return; } return this.away(); }
    if (f.on) { if (h?.i === undefined) return this.close(); if (f.k < .75) return; if (finger && h.i !== f.pick) return this.thumb(h.i); this.thumb(h.i); return this.take(this.all[h.i]); }
    if (!this.all.length || f.k) return; if (this.all.length === 1) return this.take(this.all[0]); f.on = true; f.pick = this.all.length - 1; f.low = 0; this.say('spread');
  }
  // it is picked up when its large picture is there, and not before. A line that is too slow for that leaves it the small one for as long as it is held
  take(a, now) {
    const p = this.front(a.r.place), fan = this.fan.on; if (!p.tex && !now) { if (this.asked === a) return; this.asked = a; Promise.race([p.come, new Promise(r => setTimeout(r, 2500))]).then(() => { if (this.asked !== a) return; this.asked = null; if (!this.up && this.fan.on === fan && this.all.includes(a)) this.take(a, true); }); return; }
    this.asked = null; a.fine = !!p.tex; this.up = a; this.awake = true; a.t = 0; a.turn = a.turned = 0; a.pan = 0; this.pen(a); this.say('off'); if (this.fan.on) { a.mode = 'hand'; a.s = 0; a.to = 1; a.free = this.free(this.all.indexOf(a)); } else { a.mode = 'out'; a.a0 = a.c.clone(); a.q0 = a.q.clone(); } }
  // somebody has reached for something else while it was hardly inside: the wind takes it out again, and it comes back when there is a hand for it
  later() { const a = this.up; if (a?.mode === 'in' && a.t < HERE) a.off = true; }
  away() { const a = this.up; if (!a) return; if (a.mode === 'in' && a.t < HERE) return; if (a.mode === 'hand') { if (a.to) this.say('off'); a.to = 0; return; } if (a.mode === 'back') return; a.mode = 'back'; a.t = 0; a.a0 = a.c.clone(); a.q0 = a.q.clone(); a.from = a.turn; a.heard = 0; this.say('off'); }
  close() { const f = this.fan; this.awake = true; if (this.up) this.away(); if (!f.on) return; f.on = false; f.pick = -1; this.say('off'); }

  // ---- in the air
  // in at the door over the right shoulder, round by the piano, over the machine and down before the eyes. A card is no sheet: it goes over and over about its long side, then the air gets under it
  way(a, w, dt) {
    const t = a.t, c = a.c, q = a.q, b = a.own.uBend.value; b.x = b.y = b.z = 0;
    if (this.still.matches) { const u = ease(t / .5); c.copy(w.at).addScaledVector(w.up, -.02 * (1 - u)); q.copy(w.turn); if (!a.heard && t > .2) { a.heard = 9; this.say('flutter'); } a.k = 1; return; }
    const u = sat(t / FLY), P = [V(.42, 1.88, 3.9), V(.66, 1.98, 2.30), V(.80, 1.70, .75), V(1.22, 1.46, -.55), V(1.62, 1.78, -1.50), V(1.42, 1.92, -.70), V(.62, 1.72, .62), V(-.10, 1.56, 1.16), w.at], n = P.length - 1, x = mix(u, 1 - (1 - u) ** 2.1, .78) * n, i = Math.min(n - 1, Math.floor(x)), f = x - i, at = k => P[Math.max(0, Math.min(n, k))]; for (const k of ['x', 'y', 'z']) { const p = at(i - 1)[k], r = at(i)[k], s = at(i + 1)[k], o = at(i + 2)[k]; c[k] = .5 * (2 * r + (s - p) * f + (2 * p - 5 * r + 4 * s - o) * f * f + (3 * r - p - 3 * s + o) * f ** 3); }
    const near = ease((u - .72) / .28), loose = 1 - near, over = 2 * Math.PI * 4 * (1 - (1 - sat(u / .62)) ** 1.7), stall = .42 * Math.sin(2 * over) * (u < .62 ? 1 : 0), glide = ease((u - .40) / .22) * loose; c.y += (Math.sin(t * 5.3) * .030 * glide + Math.abs(Math.sin(over)) * .025) * loose;
    q.setFromEuler(E(-.6, .5, .3)).slerp(w.turn, ease(u * 1.5)); const late = Math.max(0, t - FLY * .80), ring = Math.exp(-late * 3.6) * (late > 0 ? ease(late / .12) : 0); // it stops, and trembles for a moment
    q.multiply(Q().setFromEuler(E(-(2 * Math.PI * 4 - over) - stall + Math.sin(t * 5.3 + .8) * .42 * glide + ring * .20 * Math.sin(late * 17), Math.sin(t * 3.7 + .6) * .50 * glide + (1 - glide) * loose * Math.sin(t * 2.2) * .35 + ring * .12 * Math.sin(late * 13 + 1), Math.sin(t * 3.1 + 1) * .38 * loose + ring * .05 * Math.sin(late * 15)))); c.addScaledVector(w.back, ring * -.012 * Math.cos(late * 14));
    b.x = loose * (.35 * Math.sin(t * 29) + .5 * Math.sin(2 * over)) + ring * .9 * Math.sin(late * 34); b.z = loose * .5 * Math.sin(t * 23 + 1); a.k = 1; const beat = [.12, .30, .52, .80]; if (a.heard < 4 && u > beat[a.heard]) this.say(a.heard++ === 3 ? 'snap' : 'flutter');
  }
  // from the piano to the eyes, when there is only this one
  come(a, w) { const L = this.still.matches ? .35 : 1.05, u = sat(a.t / L), g = 1 - (1 - u) ** 2.1, v = 1 - g, c = a.c, p = a.a0; if (this.still.matches) { c.lerpVectors(p, w.at, 1).addScaledVector(w.up, -.02 * (1 - g)); a.q.copy(w.turn); a.k = 1; } else { c.set(0, 0, 0).addScaledVector(p, v * v * v).addScaledVector(V(p.x * .8 + .2, 1.55, -1.35), 3 * v * v * g).addScaledVector(V(.70, w.at.y - .04, w.at.z - .5), 3 * v * g * g).addScaledVector(w.at, g * g * g); c.y += .045 * ease(a.t / .14) * (1 - ease((a.t - .22) / .45)); a.q.copy(a.q0).slerp(w.turn, ease((u - .05) * 1.2)); a.k = ease(u * 1.2); } if (u >= 1) a.mode = 'held'; }
  // and to the others: thrown as one throws a card, flat and turning, away from the eyes first and then round the machine, down behind the edge of the lid and back against the wood
  go(a, w, dt) {
    const calm = this.still.matches, L = calm ? .7 : 1.35, m = this.home(a), b = V(), q1 = Q(); m.decompose(b, q1, V()); const off = V(0, 0, 1).applyQuaternion(q1), land = b.clone().addScaledVector(off, .055).add(V(0, .045, 0)), u = sat(a.t / L), g = mix(u, ease(u), .55), v = 1 - g, p = a.a0, after = Math.max(0, a.t - L), lean = ease(after / .16), drop = ease((after - .06) / .14); a.c.set(0, 0, 0).addScaledVector(p, v * v * v).addScaledVector(V(.02, p.y + .06, .75), 3 * v * v * g).addScaledVector(V(1.78, 1.72, -.10), 3 * v * g * g).addScaledVector(land, g * g * g);
    if (after > 0) a.c.copy(b).addScaledVector(off, .055 * (1 - lean)).add(V(0, .045 * (1 - drop), 0)); a.turn = a.from * (1 - ease(u * 1.6)); a.q.copy(a.q0).multiply(Q().setFromEuler(E(0, a.turn - a.from, 0))).slerp(q1, ease(u * 1.1)); if (!calm) a.q.multiply(Q().setFromEuler(E(-.5 * Math.sin(Math.PI * u), 0, -2 * Math.PI * ease(u / .96)))); a.q.multiply(Q().setFromEuler(E((1 - lean) * .20 * ease(u * 2), 0, 0)));
    const e = a.own.uBend.value; e.x = calm ? 0 : .7 * Math.sin(Math.PI * u) * Math.sin(a.t * 16); a.k = 1 - ease(u); if (!a.heard && drop > .5) { a.heard = 1; this.say('down'); } if (after > .34) { a.mode = ''; e.x = 0; a.turn = a.turned = 0; this.up = null; this.lay = true; }
  }
  // out from among the others and back again, always by the same way: up in its own layer until it is clear of them, then straight off before it goes anywhere else
  pull(a, w, dt) {
    const i = this.all.indexOf(a), [x, y, r, z] = this.plan().at[i], calm = this.still.matches; a.s = sat(a.s + (a.to ? dt : -dt) / (calm ? .3 : .72)); if (!a.to && a.turn > .06) a.s = Math.max(a.s, .64); /* first with its picture to the front, then in between the others */ const slide = a.free > 0 ? .32 : .08, s1 = ease(a.s / slide), s2 = sat((a.s - slide) / (1 - slide)), g = mix(s2, ease(s2), .7), F = this.F, eye = this.eye.at, seen = p => { p.sub(eye); const d = -p.dot(w.back); return [p.dot(w.right) / d, p.dot(w.up) / d, d]; }, from = seen(V(x, y + mix(a.lift, a.free, s1), z).applyMatrix4(F)), to = seen(w.at.clone()), d = mix(from[2], to[2], 1 - (1 - g) ** 1.7), e = ease((g - .22) / .78); a.c.copy(eye).addScaledVector(w.back, -d).addScaledVector(w.right, mix(from[0], to[0], e) * d).addScaledVector(w.up, mix(from[1], to[1], e) * d); // it stays where it is seen until it is well off the others
    a.q.setFromRotationMatrix(F).multiply(Q().setFromEuler(E(0, 0, r))).slerp(w.turn, e); if (!a.to) a.turned = 0; a.k = 1; if (!a.to && a.s <= 0) { a.mode = ''; a.turn = a.turned = 0; this.up = null; this.say('pick'); }
  }

  // Nothing moves and nothing is worked out as long as nobody touches it
  step(dt, time, mx = 0, my = 0) {
    if (this.up?.off && this.up.t <= 0) { const {r} = this.up; this.drop(this.up); this.up = null; this.wait.unshift({r, in: .9}); }
    for (const e of this.wait) e.in -= dt; if (this.wait[0]?.in <= 0 && !this.up && !this.fan.k && this.small && this.letters && !this.busy()) { const p = this.front(this.wait[0].r.place); if (p.tex || (this.wait[0].late = (this.wait[0].late || 0) + dt) > 6) this.show(this.wait.shift().r); }
    const on = this.fan.on || !!this.up && (this.up.mode !== 'in' || this.up.t > FLY * .62) && this.up.mode !== 'back'; this.k += ((on ? 1 : 0) - this.k) * Math.min(1, dt * (on ? 3.2 : 4)); if (this.k < .001) this.k = 0; if (!this.awake || !this.all.length) return;
    const f = this.fan, calm = this.still.matches, a = this.up, i0 = this.all.indexOf(a); this.scribble(2.2); this.rx += (my * .30 - this.rx) * Math.min(1, dt * 7); this.ry += (mx * .42 - this.ry) * Math.min(1, dt * 7);
    if (!f.on && a?.mode === 'hand') a.to = 0; f.k = calm ? +(f.on || a?.mode === 'hand') : sat(f.k + (f.on || a?.mode === 'hand' ? dt / .95 : -dt / .85)); f.low = (f.low || 0) + ((a?.mode === 'hand' && a.to ? 1 : 0) - (f.low || 0)) * Math.min(1, dt * 6); if (Math.abs(f.low) < 1e-3) f.low = 0;
    for (const c of this.all) { c.own.uMoved.value.copy(c.mesh.matrixWorld); c.own.uBent.value.copy(c.own.uBend.value); } const K = f.k, late = K ? .42 + .15 * sat((this.plan().reach - .20) / .18) : 0, e = ease((K - late) / (1 - late)), /* a wide spread opens only when it is past the corner of the machine */ lit = ease(K * 1.2); if (K) this.frame(K); else this.F.copy(this.nest); const at = K ? this.plan().at : null, k9 = 1 - Math.exp(-dt * 14); let moving = !!a || K > 0 && K < 1 || f.on || this.lay;
    // those that lie: each keeps to its own layer, whatever happens
    this.all.forEach((c, i) => {
      if (c === a) return; let [x, y, w] = c.skew, z = i * THICK; const hot = K && i === f.pick && !a ? 1 : 0; c.lift += ((hot ? .14 * H : 0) - c.lift) * k9; if (Math.abs(c.lift) < 1e-5) c.lift = 0; if (K) { const p = at[i]; x = mix(x, p[0], e); y = mix(y, p[1] + c.lift, e); w = mix(w, p[2], e); z = mix(z, p[3], e); } c.x = x; c.y = y; c.z = z; c.w = w; const m = this.F.clone().multiply(M().makeTranslation(x, y, z)).multiply(M().makeRotationZ(w)); c.mesh.matrix.copy(m); c.mesh.matrixWorld.copy(m); m.decompose(c.c, c.q, V()); const T_ = c.own.uTone.value, dim = K && !hot ? mix(1, a ? .55 : .86, e) : 1; T_.z += (dim - T_.z) * (K ? k9 : 1); c.own.uAge.value.z = lit; c.k = lit;
    });
    if (a) {
      a.t += dt; { const d = a.turned - a.turn; if (d) { const step = dt * (calm ? 14 : Math.min(9.5, 2.2 + Math.abs(d) * 9)); a.turn += Math.abs(d) <= step ? d : Math.sign(d) * step; } if (a.turn >= 2 * Math.PI && a.turn === a.turned) a.turn = a.turned = 0; }
      const w = this.view(a, mx, my); a.pan += (w.pan - a.pan) * Math.min(1, dt * 6); if (a.mode === 'in') { if (a.off) a.t = Math.max(0, a.t - dt * 3.4); /* on top of what has been added */ this.way(a, w, dt); if (a.t > FLY + 1.2) a.mode = 'held'; } else if (a.mode === 'out') this.come(a, w); else if (a.mode === 'back') this.go(a, w, dt); else if (a.mode === 'hand') this.pull(a, w, dt); else if (a.mode === 'held') { a.c.copy(w.at); a.q.copy(w.turn); a.k = 1; }
      if (a.mode === 'held' || a.mode === 'hand' || a.mode === 'in') { const h = Math.sin(a.turn), bent = a.own.uBend.value; if (a.turn) { a.c.addScaledVector(w.back, -.055 * Math.abs(h)); a.q.multiply(Q().setFromEuler(E(0, a.turn, .05 * h))); } if (a.mode !== 'in') { bent.x = .10 + .7 * Math.abs(h) * (a.turned > a.turn ? 1 : -.4); bent.y = 0; bent.z = 0; } }
      const m = M().compose(a.c, a.q, V(1, 1, 1)); a.mesh.matrix.copy(m); a.mesh.matrixWorld.copy(m); a.own.uAge.value.z = a.k ?? 1; a.own.uTone.value.z = 1; if (a.fresh) { a.fresh = false; a.own.uMoved.value.copy(m); a.own.uBent.value.copy(a.own.uBend.value); } this.dist = a.mode === 'hand' ? mix(this.plan().dist, a.dist, ease(a.s * 1.3)) : a.dist; for (const o of a.own.uOver.value) o.w = 0;
    } else if (K) this.dist = this.plan().dist;
    for (const c of this.all) { const p = this.large.get(c.r.place), s = c.own.uShow.value; if (p?.tex && (c === a && c.fine || c.own.uFront.value === p.tex)) { c.own.uFront.value = p.tex; s.x = 1; } }
    this.shadows(K); this.dress(K, a); this.awake = moving || this.wait.length > 0 || !!this.quill && !this.quill.done || this.settle(K, a);
  }
  // one more picture after everything has come to rest, so that it is known to stand still
  settle(K, a) { if (K || a) { this.rested = 0; return true; } return (this.rested = (this.rested || 0) + 1) < 3; }
  // who lies over whom, and so takes some of its light
  shadows(K) { const n = this.all.length; for (let i = 0; i < n; i++) { const c = this.all[i], o = c.own.uOver.value; if (c === this.up) continue; let k = 0; if (K) { const near = []; for (let j = i + 1; j < n; j++) { const d = this.all[j]; if (d === this.up && (d.mode !== 'hand' || d.s > .3)) continue; const dx = d.x - c.x, dy = d.y - c.y; if (Math.abs(dx) < W * 1.12 && Math.abs(dy) < H * 1.15) near.push([Math.abs(dx) / W + Math.abs(dy) / H, dx, dy, d]); } near.sort((a, b) => a[0] - b[0]); const s = Math.sin(c.w), q = Math.cos(c.w); for (const [, dx, dy, d] of near.slice(0, 4)) o[k++].set((dx * q + dy * s) * 100, (dy * q - dx * s) * 100, d.w - c.w, .10 + Math.min(.5, (d.z - c.z) * 100 * 1.3)); } for (; k < 4; k++) o[k].w = 0; } }
  // at rest there is a block with a card on it; in the hand everybody is there in person
  dress(K, a) {
    const low = this.all.filter(c => c !== a || a.mode === 'hand'), rest = !K; for (const c of this.all) c.mesh.visible = K > 0 || c === a || c === low.at(-1); this.below.visible = rest && low.length > 1; const s = this.shade; s.visible = low.length > 0 && K < .1; s.material.uniforms.uDark.value = 1 - ease(K * 10); if (rest && this.built !== low.length + '/' + this.all.length) { this.built = low.length + '/' + this.all.length; this.build(low.slice(0, -1)); } this.lay = false;
  }
  build(low) {
    const P = [], N = [], U = [], A = [], O = [], idx = [], up = this.all, box = [[-1, -1], [1, -1], [1, 1], [-1, 1]]; for (const c of low) { const i = up.indexOf(c), [x, y, w] = c.skew, s = Math.sin(w), q = Math.cos(w), next = up[i + 1], g = c.own.uAge.value, at = (a, b, z) => [x + (a * q - b * s), y + (a * s + b * q), i * THICK + z], v = (p, n, u) => { P.push(...p); N.push(...n); U.push(...u); A.push(g.x, g.y, 0, g.w); if (next) { const dx = next.skew[0] - x, dy = next.skew[1] - y; O.push((dx * q + dy * s) * 100, (dy * q - dx * s) * 100, next.skew[2] - w, .12); } else O.push(0, 0, 0, 0); };
      let o = P.length / 3; for (const [a, b] of box) v(at(a * W / 2, b * H / 2, THICK / 2), [0, 0, 1], [a / 2 + .5, b / 2 + .5]); idx.push(o, o + 1, o + 2, o, o + 2, o + 3); const r = g.w / 100; box.forEach(([a, b], k) => { const [e, f] = box[(k + 1) % 4], nx = (a + e) / 2, ny = (b + f) / 2, cut = 1 - r / (nx ? H / 2 : W / 2); o = P.length / 3; for (const [px, py] of [[a, b], [e, f]]) for (const z of [-1, 1]) v(at((nx || px * cut) * W / 2, (ny || py * cut) * H / 2, z * THICK / 2), [nx * q - ny * s, nx * s + ny * q, 0], [(nx || px * cut) / 2 + .5, (ny || py * cut) / 2 + .5]); idx.push(o, o + 2, o + 1, o + 1, o + 2, o + 3); }); }
    this.below.geometry.dispose(); const g = this.below.geometry = new T.BufferGeometry(); if (!P.length) return; for (const [k, d, n] of [['position', P, 3], ['normal', N, 3], ['uv', U, 2], ['aAge', A, 4], ['aOver', O, 4]]) g.setAttribute(k, new T.BufferAttribute(new Float32Array(d), n)); g.setIndex(idx);
  }
}

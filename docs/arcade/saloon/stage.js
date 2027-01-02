// The building: unpack it, light it with the baked paths, and draw it.
import * as T from './vendor/three.js';
import {MeshoptDecoder} from './vendor/meshopt.js';
import {unpack, skins} from './geometry.js';
import {Paper} from './paper.js';
import {FULL, COMMON, VERTEX, FRAGMENT, OPEN, SHEET} from './glsl.js';
import {ferns} from './frost.js';
import * as G from './pieces.js';
import {PICTURE} from './days.js';
import {PANE} from './glass.js';
import {Blocks, cut} from './blocks.js';
import {get, ahead} from './larder.js';

const V3 = T.Vector3, V4 = T.Vector4, M4 = T.Matrix4;
export const ROOM = [new V3(-2.72, 0, -7.25), new V3(3.15, 3.35, 4.62)], FACE = 4.8;
const PROBE = {in: new V3(.35, 1.55, 1.55), out: new V3(0, 1.75, 7.2)};
export async function picture(name) {
  const t = new T.Texture(await createImageBitmap(await get(name, 'blob'), {premultiplyAlpha: 'none', colorSpaceConversion: 'none'}));
  t.flipY = false; t.generateMipmaps = false; t.minFilter = t.magFilter = T.LinearFilter; t.colorSpace = T.NoColorSpace; t.needsUpdate = true; return t;
}

// one triangle that covers everything
const tri = new T.BufferGeometry(); tri.setAttribute('position', new T.BufferAttribute(new Float32Array([-1, -1, 0, 3, -1, 0, -1, 3, 0]), 3));
const still = new T.Camera(), cover = new T.Mesh(tri), alone = new T.Scene(); cover.frustumCulled = false; alone.add(cover); alone.matrixWorldAutoUpdate = false;
export const shader = (fragmentShader, uniforms, o = {}) => new T.RawShaderMaterial({glslVersion: T.GLSL3, vertexShader: FULL, fragmentShader, uniforms, depthTest: false, depthWrite: false, blending: T.NoBlending, ...o});
export function pass(renderer, material, target, layer = 0, mip = 0) { const v = target?.viewport, w = target?.width, h = target?.height; if (mip) v.set(0, 0, w >> mip, h >> mip); /* three would paint the small ones at full size, and keep a corner */ cover.material = material; renderer.setRenderTarget(target, layer, mip); renderer.render(alone, still); if (mip) v.set(0, 0, w, h); }
// Hand many programs to the driver in one go: it compiles them side by side, and whoever asks for the
// same text later gets the finished one. List: fragment text, or [vertex, fragment, defines].
// The saloon also waits for it before it draws with any of them, or the card would stand still until the driver is done, and with it everything else on the screen
export function prime(renderer, list) {
  const s = new T.Scene(); for (const q of list) { const [vertexShader, fragmentShader, defines = {}] = Array.isArray(q) ? q : [FULL, q]; s.add(new T.Mesh(tri, new T.RawShaderMaterial({glslVersion: T.GLSL3, vertexShader, fragmentShader, defines, uniforms: {}}))); }
  return renderer.compileAsync(s, still);
}
// three asks the driver every ten milliseconds whether it is done, and would ask for ever. Some never say so, and the load would stand still. So a
// driver is given something tiny first and has to say that it is done when it is. From one that does not, or keeps quiet for too long, the programs
// are demanded one after the other: that holds up the page a little, but it always comes to an end.
export function patient(R, asks, note = () => {}) {
  const gl = R.getContext(), nap = t => new Promise(r => setTimeout(r, t)), DONE = gl.getExtension('KHR_parallel_shader_compile')?.COMPLETION_STATUS_KHR; let deaf = false;
  if (DONE) { const p = gl.createProgram(), parts = [[gl.VERTEX_SHADER, 'void main() { gl_Position = vec4(0); }'], [gl.FRAGMENT_SHADER, 'void main() { gl_FragColor = vec4(1); }']].map(([t, s]) => { const x = gl.createShader(t); gl.shaderSource(x, s); gl.compileShader(x); gl.attachShader(p, x); return x; }); gl.linkProgram(p); deaf = gl.getProgramParameter(p, gl.LINK_STATUS) && !gl.getProgramParameter(p, DONE); gl.deleteProgram(p); for (const x of parts) gl.deleteShader(x); if (deaf) note('the driver does not say when a shader is done'); }
  const program = m => R.properties.get(m).currentProgram;
  R.compileAsync = async (scene, camera, into = null) => {
    const left = new Set(R.compile(scene, camera, into)); gl.flush(); let asked = 0;
    while (!gl.isContextLost()) {
      const n = left.size; if (!deaf || !DONE) for (const m of left) { const p = program(m); if (!p || p.isReady()) left.delete(m); } if (!left.size) break; asked = left.size < n ? 0 : asked + 1;
      if (!deaf && asked > asks) { deaf = true; note(`the driver keeps quiet about ${left.size} of its shaders`); } if (!deaf) { await nap(10); continue; }
      for (const m of left) { const p = program(m); if (p) gl.getProgramParameter(p.program, gl.LINK_STATUS); await nap(4); } break;
    }
    return scene;
  };
}
// one pixel of 128 bits for all that is known of a point, and its depth
export function sealed(w, h, depth) { const t = target(w, h, {type: T.UnsignedIntType, format: T.RGBAIntegerFormat, internalFormat: 'RGBA32UI', minFilter: T.NearestFilter, magFilter: T.NearestFilter, depthBuffer: true}); t.depthTexture = depth; return t; }
// the same for a phone: ten bits for a colour. many: so many points of an edge for one of the picture
export function open(w, h, depth, many = 0) { const t = target(w, h, {type: 'UNSIGNED_INT_2_10_10_10_REV', internalFormat: 'RGB10_A2', depthBuffer: true, samples: many}); t.depthTexture = depth; return t; }
export const target = (w, h, o = {}) => new T.WebGLRenderTarget(w, h, {type: T.HalfFloatType, format: T.RGBAFormat, minFilter: T.LinearFilter, magFilter: T.LinearFilter, depthBuffer: false, generateMipmaps: false, ...o});

export class Eye { // a camera that remembers where it was
  constructor() { this.at = new V3(); this.look = new M4(); this.view = new M4(); this.lens = new M4(); this.vp = new M4(); this.was = new M4(); this.jittered = new M4(); this.ray = [new V3(), new V3(), new V3()]; this.fresh = true; }
  // frame: half height and half width at one metre, and how far the lens is shifted up
  set(at, right, up, back, half, wide, shift = 0, near = .05, far = 60) {
    this.was.copy(this.vp); this.at.copy(at); this.half = half; this.wide = wide; this.shift = shift; this.near = near; this.far = far;
    this.look.makeBasis(right, up, back).setPosition(at); this.view.copy(this.look).invert();
    this.lens.makePerspective(-wide * near, wide * near, (shift + half) * near, (shift - half) * near, near, far);
    this.vp.multiplyMatrices(this.lens, this.view); if (this.fresh) { this.was.copy(this.vp); this.fresh = false; }
    this.ray[0].copy(right).multiplyScalar(wide); this.ray[1].copy(up).multiplyScalar(half); this.ray[2].copy(up).multiplyScalar(shift).sub(back); return this;
  }
}

function lightView(dir, low, high) {
  const M = new M4().lookAt(dir, new V3(), new V3(0, 1, 0)), I = M.clone().invert(), a = new V3(1e9, 1e9, 1e9), b = a.clone().negate(), p = new V3();
  for (let i = 0; i < 8; i++) { p.set(i & 1 ? high.x : low.x, i & 2 ? high.y : low.y, i & 4 ? high.z : low.z).applyMatrix4(I); a.min(p); b.max(p); }
  const d = b.z - a.z + .2, P = new M4().makeOrthographic(a.x, b.x, b.y, a.y, -b.z - .1, -a.z + .1);
  return {m: P.multiply(I), size: new V4(0, d, 1, 1), dir: dir.clone(), k: new T.Vector2(1 / (b.x - a.x), 1 / (b.y - a.y))};
}

const SIFT = `${COMMON} in vec2 uv; out vec4 o; uniform samplerCube t; uniform vec3 f, u; uniform float rough, size, full; void main() { vec2 a = uv * 2. - 1.; vec3 r = cross(u, -f), n = normalize(f + r * a.x + u * a.y), T = normalize(cross(abs(n.y) < .9 ? vec3(0, 1, 0) : vec3(1, 0, 0), n)), B = cross(n, T); if (rough < .04) { o = vec4(min(textureLod(t, n, log2(size / full)).rgb, vec3(60)), 1); return; } vec3 s = vec3(0); float w = 0., al = rough * rough, tu = ign(gl_FragCoord.xy, 0.); const int N = 96; for (int i = 0; i < N; i++) { float x = (float(i) + .5) / float(N), ph = 2.39996 * float(i) + tu * .4, ct = sqrt((1. - x) / (1. + (al * al - 1.) * x)), st = sqrt(1. - ct * ct); vec3 h = T * cos(ph) * st + B * sin(ph) * st + n * ct, l = reflect(-n, h); float nl = dot(n, l); if (nl > 0.) { float pdf = ggx(ct, al * al) * .25, lod = .5 * log2(6. * size * size / (12.566 * float(N) * pdf + 1e-4)) ; s += min(textureLod(t, l, max(lod, 0.)).rgb, vec3(24)) * nl; w += nl; } } o = vec4(s / w, 1); }`;
// one step of a reflection seeping into another, texel for texel
const SEEP = `precision highp float; precision highp samplerCube; in vec2 uv; layout(location = 0) out vec4 o; uniform samplerCube t; uniform vec3 f, u; uniform float size, full, k; void main() { vec2 a = uv * 2. - 1.; o = vec4(textureLod(t, f + cross(u, -f) * a.x + u * a.y, log2(full / size)).rgb, k); }`;
// a face of a reflection: the colours out of the packed picture, and how far away everything is
const FACE_OF = `precision highp float; precision highp sampler2D; layout(location = 0) out vec4 o; ${OPEN} uniform sampler2D d; void main() { ivec2 p = ivec2(gl_FragCoord.xy); o = vec4(colourOf(texelFetch(t, p, 0)), 1); gl_FragDepth = texelFetch(d, p, 0).r; }`;
// the small ones, by name, so that they can be made with all the others before anybody asks for them
const SHARPEN = `${COMMON} in vec2 uv; out vec4 o; uniform sampler2D t; void main() { vec3 c = texelFetch(t, ivec2(gl_FragCoord.xy), 0).rgb; o = vec4(sqrt(mix(c / 12.92, pow((c + .055) / 1.055, vec3(2.4)), step(.04045, c))), 1); }`;
const PACK = `${COMMON} in vec2 uv; out vec4 o; uniform sampler2D t; void main() { ivec2 p = ivec2(gl_FragCoord.xy), s = textureSize(t, 0) / 2; o = vec4(texelFetch(t, p, 0).r, texelFetch(t, p + ivec2(s.x, 0), 0).r, texelFetch(t, p + ivec2(0, s.y), 0).r, texelFetch(t, p + s, 0).r); }`;
// Both at once for a phone, which has five bytes for a point and not eight: slope, roughness and how bright it is, or its tint and its height (see whole in glsl.js).
// many: so many dots of the files, each way, for one of these
const SPLIT = `${COMMON} in vec2 uv; out vec4 o; uniform sampler2D c, d; uniform float many, tint; void main() { ivec2 s = textureSize(d, 0) / 2; vec3 l = vec3(0); vec4 r = vec4(0); for (int i = 0; i < 16; i++) { ivec2 p = ivec2((gl_FragCoord.xy - .5 + (vec2(i & 3, i >> 2) + .5) / 4.) * many); vec3 x = texelFetch(c, p, 0).rgb; l += mix(x / 12.92, pow((x + .055) / 1.055, vec3(2.4)), step(.04045, x)); r += vec4(texelFetch(d, p, 0).r, texelFetch(d, p + ivec2(s.x, 0), 0).r, texelFetch(d, p + ivec2(0, s.y), 0).r, texelFetch(d, p + s, 0).r); } l = sqrt(l / 16.); r /= 16.; float y = dot(l, vec3(.25, .5, .25)); o = tint > .5 ? vec4(vec2(l.r - l.b, l.g - .5 * (l.r + l.b)) * .5 + .502, r.w, 1) : vec4(r.xyz, y); }`;
const NOTHING = `precision highp float; out vec4 o; void main() { o = vec4(0); if (o.x == 0.) discard; }`;
const MIXED = `${COMMON} in vec2 uv; out vec4 o; uniform sampler2D a; uniform float k; void main() { vec3 x = textureLod(a, uv, 0.).rgb; o = vec4(x * x * k, 1); }`;
const WAYS = `${COMMON} in vec2 uv; out vec4 o; uniform sampler2D a; void main() { o = textureLod(a, uv, 0.); }`;
const GLOWING = `${COMMON} layout(location = 0) out vec4 o; uniform sampler2D uGame, was; uniform float k; void main() { o = vec4(mix(texelFetch(was, ivec2(0), 0).r, textureLod(uGame, vec2(.5), 12.).g, k)); }`;
export const SOURCES = [SIFT, SEEP, FACE_OF, SHARPEN, PACK, SPLIT, NOTHING, MIXED, WAYS, GLOWING, ...[[G.GLOBE_VERTEX, G.GLOBE_FRAGMENT], [G.PANE_VERTEX, G.ALLEY_FRAGMENT], [G.PANE_VERTEX, G.STREET_FRAGMENT], [G.BOTTLE_VERTEX, G.BOTTLE_FRAGMENT], [G.SCREEN_VERTEX, G.SCREEN_FRAGMENT], [G.BOY_VERTEX, G.BOY_FRAGMENT], [G.BOY_VERTEX, G.LED_FRAGMENT], [G.SKY_VERTEX, G.SKY_FRAGMENT], [G.DARK_VERTEX, G.DARK_FRAGMENT], [G.SHADOW_VERTEX, G.SHADOW_FRAGMENT], [G.FLAME_VERTEX, G.FLAME_FRAGMENT], [G.CASE_VERTEX, G.CASE_WALLS], [G.CASE_VERTEX, G.CASE_FACE]]];

// How high the snow stands over what it lies on, for every point of it: a roll of snow is known by the rows it was made of
// (tools/saloon/outside.mjs), the drifts by their size, and on a lantern it is as thick as a finger
function depths(c) {
  const {P, U, index: I, size, low} = c, n = P.length / 4, k = size / 65535, y = i => P[i * 4 + 1] * k + low[1], out = new Float32Array(n), up = new Int32Array(n).map((_, i) => i), top = i => { while (up[i] !== i) i = up[i] = up[up[i]]; return i; }; if (/^lamp/.test(c.node)) return out.fill(.036);
  const seen = new Map(); for (let i = 0; i < n; i++) { const q = P[i * 4] + ',' + P[i * 4 + 1] + ',' + P[i * 4 + 2], j = seen.get(q); if (j === undefined) seen.set(q, i); else up[top(i)] = top(j); } for (let t = 0; t < I.length; t += 3) { const a = top(I[t]); up[top(I[t + 1])] = a; up[top(I[t + 2])] = a; }
  const box = new Map(); for (let i = 0; i < n; i++) { const r = top(i), b = box.get(r) || [1e9, -1e9, 1e9, -1e9]; for (const [j, a] of [[0, 0], [2, 2]]) { const v = P[i * 4 + a] * k; b[j] = Math.min(b[j], v); b[j + 1] = Math.max(b[j + 1], v); } box.set(r, b); }
  const rows = new Map(), row = i => top(i) + ':' + Math.round(U[i * 2] / 4), wide = i => { const b = box.get(top(i)); return b[1] - b[0] > 8 && b[3] - b[2] > 3; }; for (let i = 0; i < n; i++) { const r = row(i), v = rows.get(r); if (v === undefined || y(i) < v) rows.set(r, y(i)); } for (let i = 0; i < n; i++) out[i] = wide(i) ? y(i) : Math.min(.13, y(i) - rows.get(row(i))); return out;
}

export class Stage {
  constructor(renderer, {tier = 3, beside = false, lean = false, thin = false, onstep = () => {}, reach = () => {}} = {}) { this.reach = reach; /* says what comes next, before it begins */ this.thin = thin; /* the line is slow: what is not needed at once comes later, while the room already stands */ this.frugal = lean; /* a phone: it is quick enough for much, but has no room for it. Which sizes it gets stands in phones.js */ this.renderer = renderer; this.tier = tier; this.beside = beside; this.onstep = onstep; this.moving = {}; this.grand = !lean && (tier > 2 || tier > 0 && innerWidth > innerHeight * 2); /* the land in 4K: for a good card, and for any window that shows much of it */ this.aniso = renderer.capabilities.getMaxAnisotropy(); }

  async load(day) {
    const R = this.renderer, weather = day.now; this.skies = {}; let done = 0; const todo = 11, step = x => { this.onstep(++done / todo); return x; };
    this.reach('pictures'); const late = [get('scene.bin', 'arrayBuffer').then(step), get('light/light.json', 'json').then(step), get('light/corners.bin', 'arrayBuffer').then(step)], book = this.book = step(await get('scene.json', 'json')), mats = book.materials, id = n => mats.findIndex(m => m.name === n);
    const maps = {}; const wanted = ['in-sky', 'in-sun', 'in-lamp', 'in-screen', 'in-candle', 'out-sky', 'out-sun', 'out-lamp', 'in-sky-w', 'in-sun-w', 'in-lamp-w', 'out-sky-w', 'out-sun-w', 'out-lamp-w'];
    const kind = c => ({SNOWMAT: id('snow'), MIRRORMAT: id('mirror'), PLAINLY: `(vM == ${id('mirror')} || vM == ${id('red')} || vM == ${id('greenball')} || vM == ${id('soot')} || vM == ${id('foil')})`, WAXMAT: id('wax'), BARMAT: id('bartop'), FRONTMAT: id('mahogany'), SCUFF: book.layers.indexOf('scuff') + '.', BARE: book.layers.indexOf('timber') + '.', ...(c.kind === 'V' ? {CORNER: 1} : {}), ...(c.atlas === 'in' ? {INSIDE: 1} : {}), ...(c.node === 'white' || c.node === 'black' ? {KEYS: 1} : {}), ...(c.node === 'poster' ? {PAPER: 1} : {}), ...(c.node === 'boy' ? {HELD: 1, BOARDMAT: id('board'), ALUMAT: id('alu'), STICKERMAT: id('sticker')} : {}), ...(c.when === 'wood' ? {WOOD: 1} : c.when === 'gold' ? {NUGGET: 1} : {}), ...(c.when === 'snow' ? {PACKED: 1} : c.when === 'dry' ? {SNOWY: '.30 * min(uDeepSnow, 1.)'} : {})}), sorts = new Map(), white = new Map(), green = this.beside && !day.first.ground[1]; for (const c of book.chunks) if (!c.name.startsWith('shade')) { const d = kind(c); (green && c.when === 'snow' ? white : sorts).set(JSON.stringify(d), [VERTEX, FRAGMENT, d]); } this.white = {kinds: [...white.values()], meshes: []}; const primed = prime(R, [...sorts.values()]);
    const lean = this.frugal, cuts = lean ? null : picture('tex/carve.webp'), copper = lean ? null : picture('tex/board.webp'), pics = Promise.all([...(this.frugal ? [] : wanted.map(async n => { maps[n] = await picture(`light/${n}.webp`); })), this.want(day.first.pic)]).then(step);
    this.fine = this.tier > 3 && !this.thin; const scans = this.fine ? this.scans(book.layers, 'tex/', 1024, step) : lean ? pics.then(() => this.split(book.layers, 'tex/', lean.scan, step)) : this.scans(book.layers, 'tex/half/', 512, step);
    if (lean) ahead('tex/carve.webp', 'tex/board.webp', ...book.layers.flatMap(n => [`tex/${n}.webp`, `tex/${n}-d.webp`]), ...wanted.map(n => `light/${n}.webp`));
    ahead('glove.bin'); if (!this.thin) ahead('yeehaw.mp3', ...lean ? [] : Object.keys(PICTURE).flatMap(p => p === day.first.pic ? [] : [`tex/sky-${p}.webp`, `tex/view-${p}.webp`, ...(this.grand ? [`tex/wide-${p}.webp`] : [])]));
    for (const p of [pics, scans, copper, cuts, ...late]) p?.catch(() => {}); const [raw, light, spots] = await Promise.all(late), {chunks, shapes} = await unpack(book, raw); step(); this.light = light; const first = lean ? await scans : null, hang = t => { if (lean) { R.initTexture(t); t.image.close?.(); } return t; }, board = await (copper || picture('tex/board.webp')); board.generateMipmaps = true; board.minFilter = T.LinearMipmapLinearFilter; board.anisotropy = 8; hang(board); const carve = await (cuts || picture('tex/carve.webp')); carve.generateMipmaps = true; carve.minFilter = T.LinearMipmapLinearFilter; carve.anisotropy = 8; hang(carve);
    await pics; [this.colour, this.detail] = first || await scans; await this.breathe();

    // ---- numbers every shader shares
    const table = new Float32Array(mats.length * 16); mats.forEach((m, i) => table.set([m.layer, m.metal, m.rough[0], m.rough[1], ...m.tint, m.bump, m.coat, m.coatRough, m.glow, m.age || 0, ...(m.scuff || [0, 0, 0, 0])], i * 16));
    const tab = new T.DataTexture(table, 4, mats.length, T.RGBAFormat, T.FloatType); tab.needsUpdate = true;
    const blank = new T.DataTexture(new Uint8Array([128, 128, 0, 0]), 1, 1); blank.needsUpdate = true;
    this.base = book.flames.map(f => f.w ?? (f.candle ? .16 : f.out ? 1 : 2.3)); const lamps = book.flames.map(f => new V4(...f.at, f.w ?? (f.candle ? .16 : f.out ? 1 : 2.3))), zero = new V4();
    this.sun = {in: lightView(new V3(...light.sun.in), new V3(-5.3, -.05, -7.4), new V3(5.3, 3.2, 4.9)), out: lightView(new V3(...light.sun.out), new V3(-5.8, -.2, 4.5), new V3(5.8, 5.9, 7.4))};
    this.half = false;
    this.held = {value: new T.Vector2(0, .5)}; const U = this.U = {uVP: {value: new M4()}, uWas: {value: new M4()}, uEye: {value: new V3()}, uNight: {value: new V4()}, uJit: {value: new V4()}, uTable: {value: tab}, uColour: {value: this.colour.texture}, uDetail: {value: this.detail.texture}, uSplit: {value: +!!this.frugal}, uRipple: {value: blank}, uFlash: {value: new V3(1, 1, 1)}, uLampC: {value: new V3()}, uTime: {value: 0}, uSky: {value: null}, uSkyB: {value: null}, uWide: {value: null}, uWideB: {value: null}, uPan: {value: new V4(1, 0, 0, 0)}, uSkyC: {value: new V3()}, uSkyD: {value: new V3()}, uTurn: {value: new V3()}, uView: {value: null}, uViewB: {value: null}, uViewC: {value: new V3()}, uViewD: {value: new V3()}, uZoom: {value: new V4()}, uZoomB: {value: new V4()}, uHazeC: {value: new V3()}, uBolt: {value: new V4()}, uWater: {value: null}, uFerns: {value: this.ice()}, uIce: {value: new T.Vector2()}, uMist: {value: null}, uMistK: {value: new V4()}, uDusk: {value: new V3()}, uMarch: {value: 0}, uPath: {value: 20}, uGas: {value: null}, uFireC: {value: new V3(1, 1, 1)}, uDeepSnow: {value: 0}, uStool: {value: new V4(0, 0, 0, 0)}, uKeys: {value: null}, uKey: {value: null}, uGold: {value: new V4()}, uHaze: {value: new V4(...weather.haze)}, uKind: {value: new V4(...weather.kind)}, uRay: {value: [new V3(), new V3(), new V3()]}, uRoomA: {value: ROOM[0]}, uRoomB: {value: ROOM[1]}, uEnvGain: {value: 1}, uTaps: {value: 12}, uDeep: {value: 0}, uPlain: {value: 0}, uLit: {value: null}};
    const glow = o => target(1, 1, {format: T.RedFormat, minFilter: T.NearestFilter, magFilter: T.NearestFilter}); this.lit = [glow(), glow()]; U.uLit.value = this.lit[0].texture;
    const side = {};
    for (const s of ['in', 'out']) side[s] = {uLift: {value: 1}, uEnv: {value: null}, uProbe: {value: PROBE[s]}, uShadow: {value: null}, uSun: {value: this.sun[s]}, uSunC: {value: new V3()}, uLamp: {value: s === 'in' ? [lamps[2], lamps[3], lamps[4], lamps[5]] : [lamps[0], lamps[1], zero, zero]}, uWeather: {value: new V4()}, uGain: {value: Array.from({length: 5}, () => new V3())}};
    this.side = side; this.lamps = lamps; this.keys = new T.DataTexture(new Float32Array(64 * 2 * 4), 64, 2, T.RGBAFormat, T.FloatType); this.keys.needsUpdate = true; U.uKeys.value = this.keys;
    this.reach('light maps'); await this.bake(maps); this.dress(day, 0); step(); this.reach('building');

    Object.assign(U, {uCarry: {value: new V4()}, uBlaze: {value: new V4()}, uBlazeC: {value: new V3()}, uSoot: {value: 0}}); this.line = new T.DataTexture(new Float32Array(SHEET[0] * SHEET[1] * 4), ...SHEET, T.RGBAFormat, T.FloatType); this.line.minFilter = this.line.magFilter = T.NearestFilter; this.line.needsUpdate = true;

    // ---- meshes
    const scene = this.scene = new T.Scene(), casts = this.casts = {in: new T.Scene(), out: new T.Scene()}; for (const s of [scene, casts.in, casts.out]) s.matrixWorldAutoUpdate = false;
    this.skin = []; this.group = {in: [], out: [], pane: [], glass: [], late: []}; this.snow = []; this.dry = []; this.machine = {wood: [], gold: []}; this.nodes = {};
    for (const [n, m] of Object.entries(book.nodes)) this.nodes[n] = {home: new M4().fromArray(m), m: new M4().fromArray(m), was: {value: new M4().fromArray(m)}, meshes: []};
    const fixed = {value: new M4()}, soft = {uLight: {value: new M4()}}; this.soft = soft; 
    const geometry = c => { const g = new T.BufferGeometry(); g.setIndex(new T.BufferAttribute(c.index, 1)); g.setAttribute('aP', new T.BufferAttribute(c.P, 4)); g.setAttribute('aN', new T.BufferAttribute(c.N, 2, true)); g.setAttribute('aU', new T.BufferAttribute(c.U, 2, true)); if (c.L) g.setAttribute('aL', new T.BufferAttribute(c.L, 2, true)); if (c.when === 'snow') g.setAttribute('aD', new T.BufferAttribute(depths(c), 1)); return g; };
    const box = c => ({value: new V4(...c.low, c.size / 65535)});
    const put = (g, material, node, list, to = scene) => { const m = new T.Mesh(g, material); m.frustumCulled = false; m.matrixAutoUpdate = false; if (node) { m.matrix.copy(node.m); m.matrixWorld.copy(node.m); node.meshes.push(m); } to.add(m); list?.push(m); return m; };
    this.blocks = new Blocks(R, book.front);
    for (const c of chunks) {
      const whole = ['poster', 'white', 'black'].includes(c.node), cuts = whole ? null : cut(c); /* what bends or is pushed down is always drawn */
      const g = geometry(c), at = c.atlas, node = this.nodes[c.node], uBox = box(c), corner = c.kind === 'V';
      const cast = new T.RawShaderMaterial({glslVersion: T.GLSL3, vertexShader: G.SHADOW_VERTEX, fragmentShader: G.SHADOW_FRAGMENT, side: T.DoubleSide, uniforms: {...soft, uBox, uDeepSnow: U.uDeepSnow}, ...(c.when === 'snow' ? {defines: {PACKED: 1}} : {})});
      for (const s of ['in', 'out']) if (at === s || s === 'in') { const m = put(g, cast, node, null, casts[s]); if (this[c.when]) this[c.when].push([m, c.when === 'snow' ? .06 : .5]); else if (c.when) this.machine[c.when].push(m); }
      if (at === 'in') this.skin.push({P: c.P, I: c.index, low: c.low, k: 65535 / c.size, node, when: c.when});
      const own = {uBox, uMoved: node ? node.was : fixed, ...(c.when === 'wood' || c.when === 'gold' ? {uCarve: {value: carve}} : {}), ...(c.node === 'boy' ? {uHeld: this.held, uBoard: {value: board}, uBoardK: {value: new T.Vector2(book.touch.boy.w * 2, book.touch.boy.h)}} : {})};
      if (corner) { const q = light.corners[c.name], n = q.kinds, d = new Uint8Array(c.verts * n * 4); MeshoptDecoder.decodeVertexBuffer(d, c.verts, n * 4, new Uint8Array(spots, ...q.at)); const b = new T.InterleavedBuffer(d, n * 4); for (let i = 0; i < n; i++) g.setAttribute('aC' + i, new T.InterleavedBufferAttribute(b, 4, i * 4, true)); own.uPeak = {value: Array.from({length: 5}, (_, i) => q.peaks[i] || 0)}; }
      if (c.node === 'white' || c.node === 'black') own.uKey = {value: new T.Vector2(book.keys.pitch, c.node === 'black' ? .5 : 0)};
      const material = new T.RawShaderMaterial({glslVersion: T.GLSL3, vertexShader: VERTEX, fragmentShader: FRAGMENT, side: T.DoubleSide, blending: T.NoBlending, uniforms: {...U, ...side[at], ...own, ...(corner ? {} : this.maps[at])}, defines: kind(c)});
      if (c.node === 'poster') { this.paper = new Paper(node.home); this.paper.dress(g, uBox); material.uniforms.uMoved = {value: node.home.clone()}; material.uniforms.uLine = {value: this.line}; material.uniforms.uPaper = this.paperU = {value: new V4(0, .9, .33, 0)}; }
      const kin = c.when === 'wood' || c.when === 'gold', m = put(g, material, node, c.when && !kin ? null : this.group[at]); if (cuts) this.blocks.add(m, cuts, at === 'in'); m.renderOrder = kin || c.node === 'boy' ? -3 : at === 'out' ? -2 : -1; if (kin) this.machine[c.when].push(m); else if (c.when) this[c.when].push([m, .06, true]); if (green && c.when === 'snow') { scene.remove(m); this.white.meshes.push(m); }
    }
    this.shell(casts.in, soft); this.shell(scene, {uLight: U.uVP}, true);
    this.pieces(book, shapes, geometry, box, put, U, side, day);
    this.probes = {}; this.setTier(this.tier); this.first?.(); step();
    await Promise.all([primed, R.compileAsync(scene, still), R.compileAsync(this.late, still), R.compileAsync(this.front, still), R.compileAsync(casts.in, still), R.compileAsync(casts.out, still), prime(R, SOURCES)]); step();
    await this.hush?.(); // the first time the room itself is drawn. What is moving on the screen should rest by then
    this.reach('mirrors'); this.shadows(true); if (this.frugal) { for (const s of ['in', 'out', 'in']) { let n = 0; for (const _ of this.capturing(s, true)) if (++n % 3 === 0) await this.breathe(); await this.breathe(); } this.tidy(); } else { this.capture('in'); this.capture('out'); this.capture('in'); } step(); // twice, so that the room sees itself
    return this;
  }
  // A phone does one heavy thing after the other. This waits until the card has done what it was given: only then is what was let go really gone,
  // and a card that is handed a thousand pictures at once is taken away from the page
  async gap() { this.renderer.getContext().flush(); await new Promise(r => setTimeout(r, 8)); } // elsewhere a moment between two large pictures is enough, so that the screen gets its turn
  async breathe() {
    if (!this.frugal) return; const gl = this.renderer.getContext(), done = gl.fenceSync(gl.SYNC_GPU_COMMANDS_COMPLETE, 0); gl.flush(); if (!done) return; const t0 = performance.now();
    do await new Promise(r => setTimeout(r, 2)); while (!gl.isContextLost() && gl.getSyncParameter(done, gl.SYNC_STATUS) !== gl.SIGNALED && performance.now() - t0 < 1500); gl.deleteSync(done);
  }
  // the crystals are drawn on a page of their own, and a phone throws that away when the card has them
  ice() { const n = this.frugal?.ferns || (this.tier > 1 ? 1024 : 512), t = ferns(n); if (this.frugal) { t.format = T.RedFormat; /* ice is only ever asked how thick it is */ this.renderer.initTexture(t); t.image.width = t.image.height = 1; } return t; }

  // The same for a phone, one after the other. Its files are 256 wide
  async split(layers, dir, size, step) {
    ahead(...layers.flatMap(n => [`${dir}${n}.webp`, `${dir}${n}-d.webp`])); const R = this.renderer, stack = n => new T.WebGLArrayRenderTarget(n, n, layers.length, {type: T.UnsignedByteType, format: T.RGBAFormat, minFilter: T.LinearMipmapLinearFilter, magFilter: T.LinearFilter, wrapS: T.RepeatWrapping, wrapT: T.RepeatWrapping, anisotropy: Math.min(this.aniso, 4), generateMipmaps: false, depthBuffer: false}), a = stack(size / 2), b = stack(size), m = shader(SPLIT, {c: {value: null}, d: {value: null}, many: {value: 1}, tint: {value: 0}}), u = m.uniforms; await prime(R, [SPLIT]);
    for (const [i, n] of layers.entries()) { const c = u.c.value = await picture(`${dir}${n}.webp`), d = u.d.value = await picture(`${dir}${n}-d.webp`); if (i === layers.length - 1) a.texture.generateMipmaps = b.texture.generateMipmaps = true; for (const [to, tint] of [[a, 1], [b, 0]]) { u.tint.value = tint; u.many.value = 256 / to.width; pass(R, m, to, i); } for (const t of [c, d]) { t.dispose(); t.image.close?.(); } if (i % 3 === 2) await this.breathe(); }
    R.setRenderTarget(null); m.dispose(); step(); return [a, b];
  }
  // Scanned pictures go into two stacks: colours, and slope + roughness + height.
  // Unpacked they are large, so only a few of them lie about at a time
  async scans(layers, dir, size, step = x => x, gently = false) {
    ahead(...layers.flatMap(n => [`${dir}${n}.webp`, `${dir}${n}-d.webp`])); let free = gently ? 2 : 8; const queue = [], enter = () => free > 0 ? void free-- : new Promise(r => queue.push(r)), leave = () => { const next = queue.shift(); if (next) next(); else free++; };
    const R = this.renderer, stack = () => { const t = new T.WebGLArrayRenderTarget(size, size, layers.length, {type: T.UnsignedByteType, format: T.RGBAFormat, minFilter: T.LinearMipmapLinearFilter, magFilter: T.LinearFilter, wrapS: T.RepeatWrapping, wrapT: T.RepeatWrapping, anisotropy: Math.min(this.aniso, this.tier > 3 ? 16 : this.tier > 1 ? 8 : 4), generateMipmaps: false, depthBuffer: false}); return t; }, a = stack(), b = stack();
    const one = shader(SHARPEN, {t: {value: null}});
    const two = shader(PACK, {t: {value: null}}), made = prime(R, [SHARPEN, PACK, NOTHING]);
    let left = layers.length * 2, turn = Promise.resolve(); // gently: one in a frame, or the picture halts
    const put = async (name, i, to, how) => { await enter(); try { const t = await picture(dir + name + '.webp'); await made; await (turn = turn.then(() => gently ? new Promise(requestAnimationFrame) : this.gap())); how.uniforms.t.value = t; if (!--left) a.texture.generateMipmaps = b.texture.generateMipmaps = true; pass(R, how, to, i); t.dispose(); t.image.close?.(); } finally { leave(); } };
    await Promise.all(layers.flatMap((n, i) => [put(n, i, a, one), put(n + '-d', i, b, two)]));
    pass(R, shader(NOTHING, {}), a, 0); R.setRenderTarget(null); await (gently ? new Promise(requestAnimationFrame) : this.gap()); pass(R, shader(NOTHING, {}), b, 0);
    R.setRenderTarget(null); step(); return [a, b];
  }
  // When the machine turns out to be a better one, the fine scans replace the coarse ones, and the land in 4K comes: but only behind the loading
  // screen. Once somebody is here nothing in the room gets sharper before their eyes. What came too late is there for the next visit.
  finer() { return this.fining ||= this.fine ? Promise.resolve() : this.replace(); }
  async replace() { this.fine = true; try { const [a, b] = await this.scans(this.book.layers, 'tex/', 1024, undefined, true); if (this.live) { a.dispose(); b.dispose(); return; } this.colour.dispose(); this.detail.dispose(); this.colour = a; this.detail = b; this.U.uColour.value = a.texture; this.U.uDetail.value = b.texture; } catch (e) { this.fine = false; this.fining = null; } }
  // somebody is here: what the land looks like now it keeps for this visit
  open(pic) { this.live = true; if (!this.skies[pic]?.wide) this.grand = false; }
  // Every kind of light keeps a layer of its own, so that the sun can go in and the candle out.
  // A phone unpacks one map after the other: all fourteen together would take a quarter of a gigabyte for a moment
  async bake(maps) {
    const at = async n => maps[n] || picture(`light/${n}.webp`), gone = async t => { if (this.frugal) { t.dispose(); t.image.close?.(); await this.breathe(); } else await this.gap(); }, R = this.renderer, size = this.frugal ? Math.min(this.light.map, this.frugal.light) : this.light.map >> (this.tier < 2 ? 1 : 0), u = {a: {value: null}, k: {value: 1}};
    const one = shader(MIXED, u), way = shader(WAYS, u); this.maps = {}; await prime(R, [MIXED, WAYS]);
    for (const s of ['in', 'out']) {
      const kinds = s === 'in' ? ['sky', 'sun', 'lamp', 'screen', 'candle'] : ['sky', 'sun', 'lamp'], o = {minFilter: T.LinearFilter, magFilter: T.LinearFilter, depthBuffer: false, generateMipmaps: false}, L = new T.WebGLArrayRenderTarget(size, size, kinds.length, {type: T.UnsignedInt101111Type, format: T.RGBFormat, ...o}), W = new T.WebGLArrayRenderTarget(size / 2, size / 2, 3, {type: T.UnsignedByteType, format: T.RGBAFormat, ...o});
      for (const [i, k] of kinds.entries()) { const a = u.a.value = await at(`${s}-${k}`); u.k.value = this.light.peaks[`${s}-${k}`]; pass(R, one, L, i); await gone(a); if (i < 3) { const b = u.a.value = await at(`${s}-${k}-w`); pass(R, way, W, i); await gone(b); } } this.maps[s] = {uLight: {value: L.texture}, uWay: {value: W.texture}};
    }
    R.setRenderTarget(null); for (const t of Object.values(maps)) { t.dispose(); t.image.close?.(); }
  }

  // The pictures of a sky are fetched before they are needed.
  want(pic) { let after = Promise.resolve(); const turn = f => k => this.frugal ? after = after.then(() => f(k)) : f(k); return this.skies[pic]?.wait || (this.skies[pic] = {wait: Promise.all((this.grand && !this.thin ? ['sky', 'view', 'wide'] : ['sky', 'view']).map(turn(async k => { const t = await picture(`tex/${k}-${pic}.webp`); t.generateMipmaps = true; t.minFilter = T.LinearMipmapLinearFilter; t.needsUpdate = true; if (k !== 'view') t.wrapS = T.RepeatWrapping; t.onUpdate = () => t.image.close?.(); /* the card has it now */ this.skies[pic][k] = t; if (this.frugal) this.renderer.initTexture(t); }))).then(() => { this.skies[pic].here = true; }).catch(e => { delete this.skies[pic]; if (!this.scene) throw e; })}).wait; }
  // the land in 4K for a sky that is there already
  async widen(pic) { const s = this.skies[pic]; if (!this.grand || this.live || !s?.here || s.wide) return; const t = await picture(`tex/wide-${pic}.webp`); if (this.live) { t.image.close?.(); return; } t.generateMipmaps = true; t.minFilter = T.LinearMipmapLinearFilter; t.wrapS = T.RepeatWrapping; t.onUpdate = () => t.image.close?.(); await new Promise(requestAnimationFrame); this.renderer.initTexture(t); s.wide = t; }
  // Put today's weather on: what it is, what it is turning into, and how far that has come.
  dress(day, flash) {
    const U = this.U, {now} = day, [[ga, va], [gb, vb]] = day.gains; let [na, nb, s] = day.pics; const there = n => this.skies[n]?.here, first = there(na) ? na : there(nb) ? nb : day.first.pic, A = this.skies[first], B = there(nb) ? this.skies[nb] : A, same = A === B, pa = PICTURE[first], pb = PICTURE[there(nb) ? nb : first];
    U.uSky.value = A.sky; U.uSkyB.value = B.sky; U.uWide.value = A.wide || A.sky; U.uWideB.value = B.wide || B.sky; U.uPan.value.z = this.grand && A.wide && B.wide ? 1 : 0; U.uView.value = A.view; U.uViewB.value = B.view; U.uTurn.value.set(pa.turn, pb.turn, same ? 0 : s); const by = (x, h) => x.map((v, i) => v * h[i]); U.uSkyC.value.set(...by(ga, now.over)); U.uSkyD.value.set(...by(gb, now.over)); U.uViewC.value.set(...by(va, now.view)); U.uViewD.value.set(...by(vb, now.view)); U.uNight.value.set(now.night, now.stars, now.camp, 0); U.uZoom.value.set(...pa.look, now.storm); U.uZoomB.value.set(...pb.look, now.late);
    const cover = same ? 0 : .34 * Math.sin(Math.PI * s); U.uHaze.value.set(...now.haze); U.uHaze.value.w = Math.min(.95, now.haze[3] + cover); U.uHazeC.value.set(...now.haze); U.uKind.value.set(...now.kind); U.uKind.value.z = Math.min(1, now.kind[2] + cover); U.uIce.value.set(now.frost, now.steam); U.uMistK.value.set(now.mist[0], now.mist[2], now.mist[3], now.grey); U.uDusk.value.set(...now.dusk);
    U.uFlash.value.set(1 + flash * 2.2, 1 + flash * 2.5, 1 + flash * 3.1); const g = this.side, deep = day.pack; U.uDeepSnow.value = deep; for (const [m, at] of this.snow || []) m.visible = deep > at; for (const [m, at] of this.dry || []) m.visible = deep < .97 && (at < .5 || deep < .5);
    for (const [k, sky, sun, f] of [['in', now.skyIn, now.sunIn, .22 + .6 * now.wild], ['out', now.sky, now.sunOut, 1]]) { const w = g[k], more = k === 'in' ? flash * now.wild : 0; /* when it is right overhead the windows throw it across the whole room */ w.uSunC.value.set(...sun); this.sun[k].size.w = sun[0] > .02 ? 1 : 0; w.uGain.value[0].set(sky[0] * (1 + flash * 2.2 * f) + more * 2.0, sky[1] * (1 + flash * 2.5 * f) + more * 2.6, sky[2] * (1 + flash * 3.1 * f) + more * 3.6); w.uGain.value[1].set(...sun); } g.out.uWeather.value.set(...day.ground, g.out.uWeather.value.w);
  }

  // What a ray meets first of all there is in the room: where, which way it looks and what it is made of. Every triangle is
  // asked, which takes a few thousandths of a second: this is for a finger, not for every frame
  strike(o, d) {
    let best = 40, of = null, tri = 0; const O = new V3(), D = new V3(), back = new M4(); for (const c of this.skin) {
      if (c.when === 'gold' && !this.gilded || c.when === 'wood' && this.gilded || c.when === 'snow') continue; O.copy(o); D.copy(d); if (c.node) { back.copy(c.node.m).invert(); O.applyMatrix4(back); D.transformDirection(back); } const {P, I, k} = c, ox = (O.x - c.low[0]) * k, oy = (O.y - c.low[1]) * k, oz = (O.z - c.low[2]) * k, dx = D.x * k, dy = D.y * k, dz = D.z * k;
      for (let i = 0; i < I.length; i += 3) { const a = I[i] * 4, b = I[i + 1] * 4, e = I[i + 2] * 4, ax = P[a], ay = P[a + 1], az = P[a + 2], ux = P[b] - ax, uy = P[b + 1] - ay, uz = P[b + 2] - az, vx = P[e] - ax, vy = P[e + 1] - ay, vz = P[e + 2] - az, px = dy * vz - dz * vy, py = dz * vx - dx * vz, pz = dx * vy - dy * vx, det = ux * px + uy * py + uz * pz; if (det > -1e-3 && det < 1e-3) continue;
        const sx = ox - ax, sy = oy - ay, sz = oz - az, u = (sx * px + sy * py + sz * pz) / det; if (u < 0 || u > 1) continue; const qx = sy * uz - sz * uy, qy = sz * ux - sx * uz, qz = sx * uy - sy * ux, v = (dx * qx + dy * qy + dz * qz) / det; if (v < 0 || u + v > 1) continue; const t = (vx * qx + vy * qy + vz * qz) / det; if (t > .02 && t < best) { best = t; of = c; tri = i; } } }
    if (!of) return null; const {P, I} = of, at = i => new V3(P[I[tri + i] * 4], P[I[tri + i] * 4 + 1], P[I[tri + i] * 4 + 2]), a = at(0), n = at(1).sub(a).cross(at(2).sub(a)).normalize(); if (of.node) n.transformDirection(of.node.m); if (n.dot(d) > 0) n.negate(); return {at: d.clone().multiplyScalar(best).add(o), n, mat: P[I[tri] * 4 + 3] & 63, gold: of.when === 'gold', far: best};
  }

  // A dark skin behind the boards, so that no crack lets the sun in.
  shell(scene, soft, seen) {
    const pos = [], idx = []; for (const [o, a, b] of skins(this.book, seen ? {up: 6.0, out: 5.4, porch: true} : {})) { const k = pos.length / 3; for (const [s, t] of [[0, 0], [1, 0], [1, 1], [0, 1]]) for (let j = 0; j < 3; j++) pos.push(o[j] + a[j] * s + b[j] * t); idx.push(k, k + 1, k + 2, k, k + 2, k + 3); }
    const g = new T.BufferGeometry(); g.setAttribute('aP', new T.BufferAttribute(new Float32Array(pos.flatMap((v, i) => i % 3 === 2 ? [v, 0] : [v])), 4)); g.setIndex(idx);
    const m = new T.Mesh(g, new T.RawShaderMaterial({glslVersion: T.GLSL3, vertexShader: seen ? G.DARK_VERTEX : G.SHADOW_VERTEX, fragmentShader: seen ? G.DARK_FRAGMENT : G.SHADOW_FRAGMENT, side: T.DoubleSide, uniforms: {...soft, uBox: {value: new V4(0, 0, 0, 1)}}})); m.frustumCulled = false; m.matrixAutoUpdate = false; scene.add(m);
  }

  pieces(book, shapes, geometry, box, put, U, side, day) {
    const make = (vertexShader, fragmentShader, uniforms, o = {}) => new T.RawShaderMaterial({glslVersion: T.GLSL3, vertexShader, fragmentShader, uniforms, side: T.DoubleSide, blending: T.NoBlending, ...o});
    // panes
    const final = new V3(0, 1.45, 2.05), w = book.windows[0], mid = new V3(w.x, w.y + w.h / 2, w.z).sub(final).normalize(), right = new V3().crossVectors(mid, new V3(0, 1, 0)).normalize(), up = new V3().crossVectors(right, mid);
    for (const kind of ['street', 'alley']) {
      const P = [], Q = [], S = [], I = []; book.panes.filter(p => p.kind === kind).forEach((p, i) => { const a = new V3(...p.corner), r = new V3(...p.right), u = new V3(...p.up), rl = r.length(), ul = u.length(); for (const [s, t] of [[0, 0], [1, 0], [1, 1], [0, 1]]) { P.push(...a.clone().addScaledVector(r, s).addScaledVector(u, t).toArray()); Q.push(p.from[0] + s * rl, p.from[1] + t * ul, p.size[0] + 10 * (i >> 1), p.size[1] + 10 * i); S.push(s, t, s * rl / PANE[0] + i * .37, t * ul / PANE[1]); } I.push(i * 4, i * 4 + 1, i * 4 + 2, i * 4, i * 4 + 2, i * 4 + 3); });
      const g = new T.BufferGeometry(); g.setAttribute('aP', new T.BufferAttribute(new Float32Array(P), 3)); g.setAttribute('aW', new T.BufferAttribute(new Float32Array(Q), 4)); g.setAttribute('aS', new T.BufferAttribute(new Float32Array(S), 4)); g.setIndex(I);
      if (kind === 'street') { this.front = new T.Scene(); this.front.matrixWorldAutoUpdate = false; this.seen = {value: null}; this.haze = {value: null}; this.hazy = {value: 0}; put(g, make(G.PANE_VERTEX, G.STREET_FRAGMENT, {...U, tBehind: this.seen, tHaze: this.haze, uHazy: this.hazy}, {depthWrite: false}), null, null, this.front); continue; } // drawn last of all: see film.js
      put(g, make(G.PANE_VERTEX, G.ALLEY_FRAGMENT, {...U, uLift: side.in.uLift, uEnv: side.in.uEnv, uProbe: side.in.uProbe, uLook: {value: [right, up, mid]}}), null, this.group.pane);
    }
    // bottles, a few shapes drawn many times. The cork, the label and how full: in metres above the shelf.
    const FORM = [[.2805, .045, .125, .185], [.3345, .055, .150, .225], [.2072, .030, .092, .125], [.2042, .032, .102, .135], [9, 0, 0, .032]];
    this.FORM = FORM; this.crowd = [];
    shapes.forEach((c, i) => {
      if (i >= FORM.length) return; const all = book.bottles.filter(b => b.shape === i), M = new T.InstancedInterleavedBuffer(new Float32Array(all.flatMap(b => [...b.m, 0, 1, 0, 0])), 20),  g = new T.InstancedBufferGeometry(), src = geometry(c); g.index = src.index; for (const k of ['aP', 'aN']) g.setAttribute(k, src.attributes[k]);
      M.setUsage(T.DynamicDrawUsage); ['iA', 'iB', 'iC', 'iD', 'iW'].forEach((k, j) => g.setAttribute(k, new T.InterleavedBufferAttribute(M, 4, j * 4))); this.crowd[i] = {all, M, dirty: false}; g.setAttribute('iT', new T.InstancedBufferAttribute(new Float32Array(all.flatMap(b => { const x = b.m[12] * 91.7 + b.m[14] * 57.3; b.lot = x - Math.floor(x); return [b.tone, b.lot]; })), 2)); g.instanceCount = all.length;
      put(g, make(G.BOTTLE_VERTEX, G.BOTTLE_FRAGMENT, {...U, ...side.in, uBox: box(c), uForm: {value: new V4(...FORM[i])}}), null, this.group.in);
      { const x = all.map(b => b.m[12]), y = all.map(b => b.m[13]), z = all.map(b => b.m[14]), r = .6; if (all.length) this.blocks.whole(this.group.in.at(-1), [Math.min(...x) - r, Math.min(...y) - .1, Math.min(...z) - r, Math.max(...x) + r, Math.max(...y) + .5, Math.max(...z) + r], true); } // with room for whoever moves one
    });
    // the game
    this.game = new T.DataTexture(new Uint8Array(4), 1, 1); this.game.needsUpdate = true; const s = book.screen;
    this.screenU = {uTube: {value: new V4(s.x, s.y, s.z, s.round)}, uPic: {value: new V4(s.w / 2, s.h / 2, s.a, s.b)}, uBow: {value: new V3(...s.bow, s.r)}, uGame: {value: this.game}, uScreenC: {value: new V3()}, uDust: {value: this.game}, uMotes: {value: this.game}};
    put(tri.clone(), make(G.SCREEN_VERTEX, G.SCREEN_FRAGMENT, {...U, uEnv: side.in.uEnv, uProbe: side.in.uProbe, ...this.screenU}), null, this.group.in).geometry = new T.PlaneGeometry(2, 2, 40, 24);
    if (book.touch?.boy) { const {screen: [x, y, z, a, b], led: [lx, ly, lz, q]} = book.touch.boy, node = this.nodes.boy, g = new T.BufferGeometry(), P = [], L = []; for (const [cx, cy, cz, w, h, k] of [[x, y, z, a, b, 0], [lx, ly, lz, q, q, 1]]) for (const [u, v] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) { P.push(cx + u * w, cy + v * h, cz + .0002); L.push(u, v, k); } g.setAttribute('position', new T.BufferAttribute(new Float32Array(P), 3)); g.setAttribute('look', new T.BufferAttribute(new Float32Array(L), 3)); g.setIndex(new T.BufferAttribute(new Uint16Array([0, 1, 2, 0, 2, 3]), 1)); const spot = g.clone(); spot.setIndex(new T.BufferAttribute(new Uint16Array([4, 5, 6, 4, 6, 7]), 1)); this.led = {value: new V3()}; this.spot = [spot, node];
      put(g, make(G.BOY_VERTEX, G.BOY_FRAGMENT, {...U, uGame: this.screenU.uGame, uScreenC: this.screenU.uScreenC, uMoved: node.was, uHeld: this.held}), node, this.group.in); }
    this.glow = shader(GLOWING, {uGame: this.screenU.uGame, was: {value: null}, k: {value: 1}});
    this.skyMesh = put(tri, make(G.SKY_VERTEX, G.SKY_FRAGMENT, {...U}, {depthWrite: false}), null, null); this.skyMesh.renderOrder = 9;
    // what is seen through: lamp glass and fire. Drawn later, over the finished room.
    this.late = new T.Scene(); this.late.matrixWorldAutoUpdate = false; const blend = {depthWrite: false, transparent: true, blending: T.CustomBlending, blendSrc: T.OneFactor, blendDst: T.OneMinusSrcAlphaFactor}, globe = shapes.find(x => x.name === 'globe'), gg = geometry(globe);
    book.glass.forEach((q, i) => { const node = this.nodes[q.node], m = put(gg, make(G.GLOBE_VERTEX, G.GLOBE_FRAGMENT, {...U, uLift: side[q.out ? 'out' : 'in'].uLift, uEnv: side[q.out ? 'out' : 'in'].uEnv, uBox: box(globe), uBack: {value: new M4()}, uTile: {value: new T.Vector2(0, 1)}, uSide: {value: new V4(...[[1, 0], [0, -1], [0, 1], [-1, 0], [.6, .8], [-.8, .6]][i % 6], i % 2 ? -1 : 1, q.out ? 1 : 1.1)}}, {...blend, side: T.FrontSide}), null, this.group.glass, this.late); m.out = !!q.out; m.renderOrder = 2; m.k = q.k; node.globe = m; this.hang(node); });
    { const c = shapes.find(x => x.name === 'case'), node = this.nodes.boy; this.behind = {value: null}; // the handheld's clear case: its walls, then which face is the nearest, then that face
      if (c) { const g = geometry(c), u = {...U, uLift: side.in.uLift, uEnv: side.in.uEnv, uProbe: side.in.uProbe, uBox: box(c), uHeld: this.held, tBehind: this.behind}; [[G.CASE_WALLS, {side: T.DoubleSide}], [G.CASE_FACE, {side: T.FrontSide, colorWrite: false, depthWrite: true, polygonOffset: true, polygonOffsetFactor: 1, polygonOffsetUnits: 2}], [G.CASE_FACE, {side: T.FrontSide}]].forEach(([f, how], i) => { put(g, make(G.CASE_VERTEX, f, u, {...blend, ...how}), node, null, this.late).renderOrder = 1 + i * .1; }); } }
    // the candle
    if (this.spot) put(this.spot[0], make(G.BOY_VERTEX, G.LED_FRAGMENT, {...U, uLed: this.led, uMoved: this.spot[1].was}, blend), this.spot[1], null, this.late).renderOrder = 1.05; // under the cover
    const fire = new T.InstancedBufferGeometry(), quad = new T.PlaneGeometry(2, 2), c = this.candle = {i: book.flames.findIndex(f => f.candle), level: 1}, f = book.flames[c.i]; fire.index = quad.index; fire.setAttribute('position', quad.attributes.position); fire.setAttribute('iP', new T.InstancedBufferAttribute(new Float32Array([f.at[0], f.at[1] - f.size * .35, f.at[2], f.size]), 4)); fire.setAttribute('iK', new T.InstancedBufferAttribute(new Float32Array([.74, .8]), 2)); fire.instanceCount = 1;
    this.fire = put(fire, make(G.FLAME_VERTEX, G.FLAME_FRAGMENT, {...U, uLift: side.in.uLift, uLean: this.lean = {value: new V3(0, 1, 0)}}, blend), null, null, this.late); this.fire.renderOrder = 1;
  }
  // the candle's flame goes where the candle goes
  carry(x, y, z) { const f = this.lamps[this.candle.i], a = this.fire.geometry.attributes.iP; f.x = x; f.y = y; f.z = z; a.setXYZ(0, x, y - a.getW(0) * .35, z); a.needsUpdate = true; }
  // a lantern's glass goes where the lantern goes
  hang(node) { const g = node.globe, m = g.matrix.copy(node.m).scale(new V3(g.k, g.k, g.k)); g.matrixWorld.copy(m); g.material.uniforms.uBack.value.copy(m).invert(); }
  // one bottle: where it stands, which way its drink's surface points (in its own measure), and how rough that is
  stand(b, m, up, rough) { const c = this.crowd[b.shape], i = b.i ??= c.all.indexOf(b), a = c.M.array, o = i * 20; for (let k = 0; k < 16; k++) a[o + k] = m.elements[k]; a[o + 16] = up.x; a[o + 17] = up.y; a[o + 18] = up.z; a[o + 19] = rough; c.dirty = true; }

  setTier(t) { this.U.uMarch.value = [0, 0, 6, 8, 11, 14][t];
    this.tier = t; const taps = [4, 6, 8, 12, 16, 24][t], res = this.frugal ? this.frugal.shadow : [1024, 1024, 1536, 2048, 3072, 4096][t];
    this.U.uTaps.value = taps; this.U.uDeep.value = +(t > 3); this.U.uPath.value = [8, 10, 14, 18, 24, 32][t];
    if (this.shadowRes !== res) { this.shadowRes = res; for (const s of ['in', 'out']) { this[`map-${s}`]?.dispose(); if (this.frugal) this.sun[s].size.x = 1 / (res * Math.min(this.sun[s].k.x, this.sun[s].k.y)); const r = this[`map-${s}`] = new T.WebGLRenderTarget(res, res, {type: T.UnsignedByteType, format: T.RedFormat, minFilter: T.NearestFilter, magFilter: T.NearestFilter, generateMipmaps: false}); r.depthTexture = new T.DepthTexture(res, res, this.frugal ? T.UnsignedShortType : T.FloatType); r.depthTexture.minFilter = r.depthTexture.magFilter = T.NearestFilter; this.side[s].uShadow.value = r.depthTexture; } this.shadowsOld = true; }
  }
  // Drawn again when something has moved, and not at all while there is no sun to throw them
  shadows(all) { const due = this.due ||= {}; if (this.shadowsOld) due.in = due.out = true; this.shadowsOld = false; for (const s of ['in', 'out']) { if (!all && (!due[s] || this.sun[s].size.w < .5)) continue; due[s] = false; this.soft.uLight.value.copy(this.sun[s].m); this.renderer.setRenderTarget(this[`map-${s}`]); this.renderer.clear(); this.renderer.render(this.casts[s], still); } }

  // How bright the game is just now. The room follows it a little later, as eyes do.
  gleam(k) { const g = this.glow.uniforms, l = this.lit; g.was.value = l[0].texture; g.k.value = k; pass(this.renderer, this.glow, l[1]); l.reverse(); this.U.uLit.value = l[0].texture; }

  // Move a door or a button. Everything keeps the place it had, so that it can blur.
  pose(name, m) { const n = this.nodes[name]; n.m.copy(m); for (const q of n.meshes) { q.matrix.copy(m); q.matrixWorld.copy(m); } if (n.globe) this.hang(n); }
  remember() { for (const n of Object.values(this.nodes)) n.was.value.copy(n.m); }

  // a mirror (one by one) sees the sky as it is, a camera sees it unrolled
  aim(eye, vp) { const U = this.U; this.blocks.look(eye); U.uPan.value.x = Math.min(1, 2 / eye.wide); U.uPan.value.y = eye.half === 1 && eye.wide === 1 ? 0 : 1; U.uVP.value.copy(vp); U.uWas.value.copy(eye.was); U.uEye.value.copy(eye.at); for (let i = 0; i < 3; i++) U.uRay.value[i].copy(eye.ray[i]); }
  flush() { for (const c of this.crowd) if (c?.dirty) { c.M.needsUpdate = true; c.dirty = false; } }
  // where no snow lies, what belongs to it is made ready after the page stands
  winter() { const {kinds, meshes} = this.white; if (!meshes.length) return; this.white.meshes = []; return prime(this.renderer, kinds).then(() => { this.scene.add(...meshes); }); }
  // The boards of the machine, or the lump of gold, or for the few seconds in which one turns into the other both of them
  turned() {
    const x = this.U.uGold.value.x, now = x <= 0 ? (this.both ? 1 : 0) : x < 8 ? 1 : 2; /* both: while the page is warming up the gold is drawn once, unseen, so that it is ready when its hour comes */ if (this.turn_ === now) return; this.turn_ = now; this.gilded = now === 2; this.shadowsOld = true;
    for (const [k, on] of [['wood', now < 2], ['gold', now > 0]]) for (const m of this.machine[k]) { m.visible = on; m.userData.burnt = !on; }
  }
  show(what) { this.turned(); for (const [k, list] of Object.entries(this.group)) if (k !== 'glass') for (const m of list) m.visible = what.includes(k) && !m.userData.burnt; }
  // each: how hot the fire of every lantern burns, if they do not all burn alike
  lampsAt(c, screen, heat = 1, each = null) {
    this.U.uLampC.value.set(...c); this.U.uBlazeC.value.set(c[0] * 1.12, c[1] * .84, c[2] * .52); const k = this.candle?.level ?? 1, home = 1 - (this.candle?.away ?? 0); this.lamps.forEach((l, i) => { const n = i < 2 ? i : i < 7 ? i - 1 : i - 2; l.w = this.base[i] * (i === 2 ? k : each && i !== 7 ? each(n) : heat); }); /* the flames stand in this order: two lamps of the street, the candle, four of the room, the one over the sign, two in the corners */ for (const s of ['in', 'out']) { const g = this.side[s].uGain.value; g[2].set(...c).multiplyScalar(heat); g[3].copy(screen); g[4].set(...c).multiplyScalar(k * home); } if (this.candle) { const f = this.lamps[this.candle.i]; this.U.uCarry.value.set(f.x, f.y, f.z, home < 1 ? f.w * (1 - home) : 0); }
  }

  // What a mirror in the middle of the room, or of the street, would see.
  capture(which) { for (const _ of this.capturing(which, true)); }
  *capturing(which, now) {
    const R = this.renderer, N = this.frugal ? Math.max(128, this.frugal.mirror) : this.tier > 2 ? 512 : 256, U = this.U; if (this.booth?.N !== N) { const b = this.booth; if (b) { b.raw.dispose(); b.flat.dispose(); b.far.dispose(); } const far = new T.DepthTexture(N, N, T.FloatType); far.minFilter = far.magFilter = T.NearestFilter; this.booth = {N, far, flat: this.frugal ? open(N, N, far) : sealed(N, N, far), raw: new T.WebGLCubeRenderTarget(N, {...this.frugal ? {type: T.UnsignedInt101111Type, format: T.RGBFormat} : {type: T.HalfFloatType}, generateMipmaps: false, minFilter: T.LinearMipmapLinearFilter, depthBuffer: true})}; } /* kept for the next time */ const {raw, flat, far} = this.booth; raw.texture.generateMipmaps = false;
    const F = [[[1, 0, 0], [0, -1, 0]], [[-1, 0, 0], [0, -1, 0]], [[0, 1, 0], [0, 0, 1]], [[0, -1, 0], [0, 0, -1]], [[0, 0, 1], [0, -1, 0]], [[0, 0, -1], [0, -1, 0]]], eye = new Eye(), jit = new V4();
    if (!this.dark) { this.dark = new T.WebGLCubeRenderTarget(1, {type: T.HalfFloatType}); } for (const s of ['in', 'out']) if (!this.side[s].uEnv.value) this.side[s].uEnv.value = this.dark.texture;
    const face = this.face ||= shader(FACE_OF, {t: {value: null}, d: {value: null}}, {depthTest: true, depthWrite: true, depthFunc: T.AlwaysDepth});
    const blind = this.side[which].uEnv.value === this.dark.texture ? 1 : 0;
    for (let i = 0; i < 6; i++) {
      const [f, u] = F[i], back = new V3(...f).negate(), up = new V3(...u), lift = this.side.in.uLift.value, fire = U.uFireC.value.clone(); jit.copy(U.uJit.value); U.uJit.value.set(0, 0, 0, jit.w); this.side.in.uLift.value = 1; U.uFireC.value.set(9, 9, 9); for (const s of ['in', 'out']) this.side[s].uWeather.value.w = blind; this.show(which === 'in' ? ['in', 'pane', 'out'] : ['out', 'in']); for (const m of this.group.glass) m.visible = true;
      eye.set(PROBE[which], new V3().crossVectors(up, back), up, back, 1, 1, 0, .05, 80); this.aim(eye, eye.vp); R.setRenderTarget(flat); R.setClearColor(0, 1); R.clear(); R.render(this.scene, still); face.uniforms.t.value = flat.texture; face.uniforms.d.value = far; pass(R, face, raw, i); if (i === 5) raw.texture.generateMipmaps = true; R.render(this.late, still); U.uJit.value.copy(jit); this.side.in.uLift.value = lift; U.uFireC.value.copy(fire); for (const s of ['in', 'out']) this.side[s].uWeather.value.w = 0; R.setRenderTarget(null); yield;
    }
    const P = this.frugal?.mirror || 256, LODS = Math.log2(P) + 1, spare = this.spare ||= {}, deep = this.frugal ? {type: T.UnsignedInt101111Type, format: T.RGBFormat} : {type: T.HalfFloatType}, out = spare[which] || new T.WebGLCubeRenderTarget(P, {...deep, minFilter: T.LinearMipmapLinearFilter, magFilter: T.LinearFilter, generateMipmaps: false, depthBuffer: false}); out.texture.mipmaps = Array.from({length: LODS}, () => ({}));
    const sift = this.sift ||= shader(SIFT, {t: {value: null}, f: {value: new V3()}, u: {value: new V3()}, rough: {value: 0}, size: {value: N}, full: {value: P}}), x = sift.uniforms;
    for (let l = 0; l < LODS; l++) { for (let i = 0; i < 6; i++) { x.t.value = raw.texture; x.size.value = N; x.f.value.set(...F[i][0]); x.u.value.set(...F[i][1]); x.rough.value = l ? Math.min(1, ((Math.min(l, 6) + .2) / 5.6) ** 2) : 0; pass(R, sift, out, i, l); if (l < 3 && i % 2) yield; } yield; }
    R.setRenderTarget(null); spare[which] = out; this.shadowsOld = true;
    // the new picture seeps into the one that is shown; nothing in a mirror ever changes at a stroke
    let M = this.probes[which]; if (!M) { M = this.probes[which] = new T.WebGLCubeRenderTarget(P, {...deep, minFilter: T.LinearMipmapLinearFilter, magFilter: T.LinearFilter, generateMipmaps: false, depthBuffer: false}); M.texture.mipmaps = Array.from({length: LODS}, () => ({})); now = true; }
    const seep = this.seep ||= shader(SEEP, {t: {value: null}, f: {value: new V3()}, u: {value: new V3()}, size: {value: P}, full: {value: P}, k: {value: 1}}, {transparent: true, blending: T.CustomBlending, blendSrc: T.SrcAlphaFactor, blendDst: T.OneMinusSrcAlphaFactor, blendSrcAlpha: T.OneFactor, blendDstAlpha: T.ZeroFactor}), y = seep.uniforms, mixed = [0, 0, 0, 0, 0, 0]; let k = now ? 1 : 0, n = 0;
    do {
      if (!now) k = Math.min(1, k + (this.dt || 1 / 60) / 1.6);
      for (let i = 0; i < 6; i++) { if (!now && k < 1 && i % 3 !== n % 3) continue; const s = mixed[i]; if (s >= 1) continue; y.k.value = (k - s) / (1 - s); mixed[i] = k; y.t.value = out.texture; y.f.value.set(...F[i][0]); y.u.value.set(...F[i][1]); for (let l = 0; l < LODS; l++) { y.size.value = P >> l; pass(R, seep, M, i, l); } }
      n++; R.setRenderTarget(null); if (!now) yield;
    } while (k < 1);
    this.side[which].uEnv.value = M.texture; if (this.frugal && !now) this.tidy();
  }
  // what a mirror was made with takes four times the room of the mirror. A phone builds it anew for the next one, which comes with the next weather
  tidy() { const b = this.booth; if (b) { b.raw.dispose(); b.flat.dispose(); b.far.dispose(); } for (const x of Object.values(this.spare || {})) x.dispose(); this.booth = null; this.spare = {}; }
}

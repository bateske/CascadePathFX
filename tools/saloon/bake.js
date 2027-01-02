// Follow light through the building. Every texel of the light maps, and every corner of the small
// pieces, sends out paths that bounce five times. One picture per kind of light: the sky, the
// sun once it has bounced, the lamps, the game's screen, and the candle, which can be blown out. The page mixes them as the weather
// and the game demand, because light adds up.
import * as THREE from 'three';
import {MeshBVH, MeshBVHUniformStruct, BVHShaderGLSL, SAH} from 'three-mesh-bvh';
import {unpack, skins} from '../../docs/arcade/saloon/geometry.js';

const Q = new URLSearchParams(location.search), SPP = +Q.get('spp') || 128, MAP = +Q.get('map') || 1024, LOAD = Math.max(.1, Math.min(1, +Q.get('load') || .9));
const base = '../../docs/arcade/saloon/', book = await (await fetch(base + 'scene.json')).json(), raw = await (await fetch(base + 'scene.bin')).arrayBuffer();
const {chunks} = await unpack(book, raw);
const mats = book.materials, V3 = THREE.Vector3;
const node = c => new THREE.Matrix4().fromArray(book.nodes[c.node] || new THREE.Matrix4().elements);

function world(c) {
  const M = node(c), R = new THREE.Matrix3().getNormalMatrix(M), n = c.verts, P = new Float32Array(n * 3), N = new Float32Array(n * 3), p = new V3(), k = c.size / 65535;
  for (let i = 0; i < n; i++) {
    p.set(c.P[i * 4] * k + c.low[0], c.P[i * 4 + 1] * k + c.low[1], c.P[i * 4 + 2] * k + c.low[2]).applyMatrix4(M).toArray(P, i * 3);
    let x = c.N[i * 2] / 32767, y = c.N[i * 2 + 1] / 32767; const z = 1 - Math.abs(x) - Math.abs(y); if (z < 0) [x, y] = [(1 - Math.abs(y)) * (x < 0 ? -1 : 1), (1 - Math.abs(x)) * (y < 0 ? -1 : 1)];
    p.set(x, y, z).normalize().applyMatrix3(R).normalize().toArray(N, i * 3);
  }
  // The fall of the piano is seen from both sides, but from each in one place only: the back of it lies against a board while
  // it stands open, where no light comes. So that side gets the light it has when it is shut (touch.js turns it this far).
  // For everything else it stands open: only what is lit moves, not what throws shadows.
  const stands = {P, N}; if (c.node === 'fall' && c.kind === 'L') { stands.P = P.slice(); stands.N = N.slice(); const shut = M.clone().multiply(new THREE.Matrix4().makeRotationX(Math.PI / 2 + .20)).multiply(M.clone().invert()), S = new THREE.Matrix3().getNormalMatrix(shut), front = new V3(0, Math.sin(.16), Math.cos(.16)).transformDirection(M); for (let i = 0; i < n; i++) if (p.fromArray(N, i * 3).dot(front) < -.5) { p.applyMatrix3(S).normalize().toArray(N, i * 3); p.fromArray(P, i * 3).applyMatrix4(shut).toArray(P, i * 3); } }
  return {P, N, stands};
}
const made = chunks.map(c => ({c, ...world(c)}));

const strip = (a, w) => { const n = a.length / w, H = Math.ceil(n / 2048), d = new Float32Array(2048 * H * 4); for (let i = 0; i < n; i++) for (let j = 0; j < w; j++) d[i * 4 + j] = a[i * w + j]; const t = new THREE.DataTexture(d, 2048, H, THREE.RGBAFormat, THREE.FloatType); t.needsUpdate = true; return t; };
// ---- everything light can hit, plus a dark skin behind the boards so that no crack lets the day in
// Loose things (the stool, the poster) throw no baked shadow, or it would stay behind when they are moved.
// The boards of the machine and the lump of gold they turn into (nugget.mjs) are never there at the same time.
function solidWorld(loose, gold) {
const pos = [], nor = [], col = [], idx = [];
for (const {c, stands: {P, N}} of made) {
  if (c.when && c.when !== (gold ? 'gold' : 'wood') || c.loose && !loose) continue;
  const k = pos.length / 3; for (let i = 0; i < P.length; i++) { pos.push(P[i]); nor.push(N[i]); }
  for (let i = 0; i < c.verts; i++) { const w = c.P[i * 4 + 3], m = mats[w & 63], t = (w >> 10) / 31; for (let j = 0; j < 3; j++) col.push(Math.min(.82, m.mean[j] * t)); }
  for (const i of c.index) idx.push(i + k);
}
const quad = (o, a, b) => { const k = pos.length / 3, n = new V3(...a).cross(new V3(...b)).normalize(); for (const [s, t] of [[0, 0], [1, 0], [1, 1], [0, 1]]) { for (let j = 0; j < 3; j++) pos.push(o[j] + a[j] * s + b[j] * t); nor.push(n.x, n.y, n.z); col.push(.05, .04, .03); } idx.push(k, k + 1, k + 2, k, k + 2, k + 3); };
for (const q of skins(book)) quad(...q);
const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(pos), 3)); g.setIndex(idx);
return {bvh: new MeshBVH(g, {strategy: SAH, maxLeafSize: 4}), nrm: strip(nor, 3), alb: strip(col, 3), n: idx.length / 3};
}
const fixedWorld = solidWorld(false), wholeWorld = solidWorld(true), goldWorld = chunks.some(c => c.when === 'gold') ? solidWorld(false, true) : null;

const renderer = new THREE.WebGLRenderer({antialias: false}); renderer.setSize(16, 16); renderer.autoClear = false;
const gl = renderer.getContext(); gl.getExtension('EXT_color_buffer_float'); gl.getExtension('EXT_float_blend');
console.log(gl.getParameter(gl.getExtension('WEBGL_debug_renderer_info').UNMASKED_RENDERER_WEBGL), fixedWorld.n, 'triangles');
const cam = new THREE.Camera(), scene = new THREE.Scene(), full = new THREE.Mesh(new THREE.PlaneGeometry(2, 2)); full.frustumCulled = false;
const rt = (w, h, count = 1, type = THREE.FloatType) => new THREE.WebGLRenderTarget(w, h, {count, type, format: THREE.RGBAFormat, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter, depthBuffer: false});
const pass = (material, target) => { full.material = material; scene.clear(); scene.add(full); renderer.setRenderTarget(target); renderer.render(scene, cam); };

// ---- where the texels lie
const lay = new THREE.RawShaderMaterial({glslVersion: THREE.GLSL3, side: THREE.DoubleSide, depthTest: false, uniforms: {jog: {value: new THREE.Vector2()}},
  vertexShader: `precision highp float; in vec3 position, normal; in vec2 uv; uniform vec2 jog; out vec3 P, N; void main() { P = position; N = normal; gl_Position = vec4(uv * 2. - 1. + jog, 0, 1); }`,
  fragmentShader: `precision highp float; in vec3 P, N; layout(location = 0) out vec4 a; layout(location = 1) out vec4 b; void main() { a = vec4(P, 1); b = vec4(normalize(N), 1); }`});
function spread(atlas) {
  const t = rt(MAP, MAP, 2); renderer.setRenderTarget(t); renderer.setClearColor(0, 0); renderer.clear();
  scene.clear(); for (const {c, P, N} of made) if (c.kind === 'L' && c.atlas === atlas) { const q = new THREE.BufferGeometry(); q.setAttribute('position', new THREE.BufferAttribute(P, 3)); q.setAttribute('normal', new THREE.BufferAttribute(N, 3)); q.setAttribute('uv', new THREE.BufferAttribute(c.L, 2, true)); q.setIndex(new THREE.BufferAttribute(c.index, 1)); const m = new THREE.Mesh(q, lay); m.frustumCulled = false; scene.add(m); }
  for (const [x, y] of [[-1, -1], [1, -1], [1, 1], [-1, 1], [0, -1], [0, 1], [-1, 0], [1, 0], [-.5, -.5], [.5, .5], [0, 0]]) { lay.uniforms.jog.value.set(x / MAP, y / MAP); renderer.setRenderTarget(t); renderer.render(scene, cam); }
  return {a: t.textures[0], b: t.textures[1], w: MAP, h: MAP};
}
function corners(list) {
  const n = list.reduce((s, m) => s + m.c.verts, 0), H = Math.ceil(n / 1024), a = new Float32Array(1024 * H * 4), b = new Float32Array(1024 * H * 4); let k = 0;
  for (const {c, P, N} of list) for (let i = 0; i < c.verts; i++, k++) { for (let j = 0; j < 3; j++) { a[k * 4 + j] = P[i * 3 + j]; b[k * 4 + j] = N[i * 3 + j]; } a[k * 4 + 3] = b[k * 4 + 3] = 1; }
  const tex = d => { const t = new THREE.DataTexture(d, 1024, H, THREE.RGBAFormat, THREE.FloatType); t.needsUpdate = true; return t; };
  return {a: tex(a), b: tex(b), w: 1024, h: H, n};
}

const lamps = book.flames.map(f => new THREE.Vector4(...f.at, f.w ?? (f.candle ? .16 : f.out ? 1 : 2.3)));
const doors = [...book.windows.map(w => [new V3(w.x - .13, w.y, w.z - w.w / 2), new V3(0, 0, w.w), new V3(0, w.h, 0), new V3(1, 0, 0)]), ...book.front.map(w => [new V3(w.x - w.w / 2, w.y, 4.98), new V3(w.w, 0, 0), new V3(0, w.h, 0), new V3(0, 0, -1)]), [new V3(-.65, .02, 4.98), new V3(1.3, 0, 0), new V3(0, 2.6, 0), new V3(0, 0, -1)]];
export const SUN = {in: new V3(-.86, .48, .17).normalize(), out: new V3(.50, .56, .66).normalize()};
const trace = new THREE.RawShaderMaterial({glslVersion: THREE.GLSL3, depthTest: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor, blendSrcAlpha: THREE.OneFactor, blendDstAlpha: THREE.OneFactor,
  uniforms: {bvh: {value: new MeshBVHUniformStruct()}, nrm: {value: null}, alb: {value: null}, tp: {value: null}, tn: {value: null}, seed: {value: 0}, kind: {value: 0}, wide: {value: .05}, inside: {value: 0}, sun: {value: SUN.in}, lamps: {value: lamps}, dA: {value: doors.map(d => d[0])}, dB: {value: doors.map(d => d[1])}, dC: {value: doors.map(d => d[2])}, dN: {value: doors.map(d => d[3])}, scr: {value: new THREE.Vector4(book.screen.y, book.screen.z + .004, book.screen.w, book.screen.h)}},
  vertexShader: `precision highp float; in vec3 position; void main() { gl_Position = vec4(position.xy, 0, 1); }`,
  fragmentShader: `precision highp float; precision highp int; precision highp isampler2D; precision highp usampler2D; precision highp sampler2D;
  ${BVHShaderGLSL.common_functions}\n${BVHShaderGLSL.bvh_struct_definitions}\n${BVHShaderGLSL.bvh_ray_functions}
  uniform BVH bvh; uniform sampler2D nrm, alb, tp, tn; uniform uint seed; uniform int kind, inside; uniform float wide; uniform vec3 sun; uniform vec4 lamps[${lamps.length}]; uniform vec3 dA[${doors.length}], dB[${doors.length}], dC[${doors.length}], dN[${doors.length}]; uniform vec4 scr;
  layout(location = 0) out vec4 light; layout(location = 1) out vec4 way;
  uvec4 st; vec4 rnd() { st = st * 1664525u + 1013904223u; st.x += st.y * st.w; st.y += st.z * st.x; st.z += st.x * st.y; st.w += st.y * st.z; st ^= st >> 16u; st.x += st.y * st.w; st.y += st.z * st.x; st.z += st.x * st.y; st.w += st.y * st.z; return vec4(st) * (1. / 4294967296.); }
  vec4 grab(sampler2D t, uint i) { return texelFetch(t, ivec2(i % 2048u, i / 2048u), 0); }
  bool clear(vec3 o, vec3 d, float far) { uvec4 f; vec3 n, b; float s, t = 0.; return !bvhIntersectFirstHit(bvh, o, d, f, n, b, s, t) || t > far - .003; }
  vec3 round_(vec3 n, vec2 r) { float a = 6.2831853 * r.x, z = sqrt(1. - r.y), q = sqrt(r.y); vec3 u = normalize(abs(n.y) < .9 ? cross(n, vec3(0, 1, 0)) : cross(n, vec3(1, 0, 0))), w = cross(n, u); return normalize(n * z + (u * cos(a) + w * sin(a)) * q); }
  // light that arrives straight from the source, over pi. d says from where.
  float direct(vec3 p, vec3 n, out vec3 d) {
    vec4 r = rnd(); d = n;
    if (kind == 1) { d = normalize(sun + (r.xyz - .5) * .02); float c = dot(n, d); return c > 0. && clear(p, d, 1e9) ? c / 3.14159 : 0.; }
    if (kind == 2) { int i = int(r.w * ${lamps.length}.); i = min(i, ${lamps.length - 1}); vec3 q = lamps[i].xyz + (r.xyz - .5) * vec3(.6, 1., .6) * wide - p; float l = length(q); d = q / l; float c = dot(n, d); if (c <= 0. || l < .05) return 0.; return clear(p, d, l - .02) ? min(${lamps.length}. * lamps[i].w * c / (l * l) / 3.14159, 40.) : 0.; }
    vec3 q, m; float area;
    if (kind == 3) { q = vec3((r.x - .5) * scr.z, scr.x + (r.y - .5) * scr.w, scr.y); m = vec3(0, 0, 1); area = scr.z * scr.w; }
    else { if (inside == 0) return 0.; int i = min(int(r.w * ${doors.length}.), ${doors.length - 1}); q = dA[i] + dB[i] * r.x + dC[i] * r.y; m = dN[i]; area = length(dB[i]) * length(dC[i]) * ${doors.length}.; }
    q -= p; float l = length(q); d = q / l; float c = dot(n, d), e = -dot(m, d); if (c <= 0. || e <= 0.) return 0.;
    return clear(p, d, l) ? min(c * e * area / max(l * l, .01) / 3.14159, 12.) : 0.;
  }
  void main() {
    ivec2 px = ivec2(gl_FragCoord.xy); vec4 a = texelFetch(tp, px, 0); if (a.w < .5) { light = way = vec4(0); return; }
    st = uvec4(uint(px.x), uint(px.y), seed, uint(px.x * 7 + px.y * 13)); rnd(); rnd();
    vec3 n = normalize(texelFetch(tn, px, 0).xyz), p = a.xyz + n * .0025, sum = vec3(0), dir = vec3(0), th = vec3(1), d, first = n; float s = direct(p, n, d);
    if (kind != 1) { sum += s; dir += d * s; } // the page draws the first sunlight itself, with sharp edges
    for (int i = 0; i < 5; i++) {
      vec4 r = rnd(); d = round_(n, r.xy); if (i == 0) first = d; uvec4 f; vec3 fn, bc; float side, t = 0.;
      if (!bvhIntersectFirstHit(bvh, p, d, f, fn, bc, side, t)) { if (kind == 0 && inside == 0) { vec3 l = th * (d.y > 0. ? 1. : .13); sum += l; dir += first * dot(l, vec3(.3, .6, .1)); } break; }
      vec3 m = normalize(bc.x * grab(nrm, f.x).xyz + bc.y * grab(nrm, f.y).xyz + bc.z * grab(nrm, f.z).xyz), c = bc.x * grab(alb, f.x).rgb + bc.y * grab(alb, f.y).rgb + bc.z * grab(alb, f.z).rgb;
      if (dot(m, d) > 0.) break; // the back of a board: no light there
      p += d * t; p += m * .0025; n = m; th *= c; vec3 q; float e = direct(p, n, q); vec3 l = th * e; sum += l; dir += first * dot(l, vec3(.3, .6, .1));
      float keep = min(.95, max(th.r, max(th.g, th.b)) * 1.6); if (i > 1) { if (r.z > keep) break; th /= keep; }
    }
    if (any(isnan(sum)) || any(isinf(sum))) sum = dir = vec3(0);
    light = vec4(sum, 1); way = vec4(dir, 1);
  }`});
const stand = w => { const u = trace.uniforms; u.bvh.value.updateFrom(w.bvh); u.nrm.value = w.nrm; u.alb.value = w.alb; }; stand(fixedWorld);

const KINDS = ['sky', 'sun', 'lamp', 'screen', 'candle'], CANDLE = book.flames.findIndex(f => f.candle), lampsOnly = lamps.map((l, i) => i === CANDLE ? new THREE.Vector4(l.x, l.y, l.z, 0) : l), candleOnly = lamps.map(() => lamps[CANDLE]);
// Somebody may be using this computer: the work is cut into strips of about ten milliseconds, so that the desktop gets
// a turn between them, and after every fifty the card rests for as long as LOAD asks for.
let strips = 8, worked = 0, rested = 0;
async function light(where, kind, inside, spp) {
  const t = rt(where.w, where.h, 2), u = trace.uniforms; renderer.setRenderTarget(t); renderer.setClearColor(0, 0); renderer.clear();
  u.tp.value = where.a; u.tn.value = where.b; u.kind.value = kind === 4 ? 2 : kind; u.lamps.value = kind === 4 ? candleOnly : lampsOnly; u.wide.value = kind === 4 ? .05 : .26; u.inside.value = inside ? 1 : 0; u.sun.value = inside ? SUN.in : SUN.out;
  const px = new Float32Array(4), done = () => renderer.readRenderTargetPixels(t, 0, 0, 1, 1, px); done(); t.scissorTest = true; let since = performance.now(), n = 0, batch = 1;
  for (let i = 0; i < spp; i++) { u.seed.value = i * 7919 + 17; const cut = strips; for (let k = 0; k < cut; k++) { const y = Math.floor(where.h * k / cut); t.scissor.set(0, y, where.w, Math.floor(where.h * (k + 1) / cut) - y); pass(trace, t);
    if (++n >= batch) { done(); const spent = performance.now() - since, one = spent / n; batch = Math.max(1, Math.min(400, Math.round(50 / one))); strips = Math.max(1, Math.min(64, Math.round(cut * one / 10))); await new Promise(r => setTimeout(r, LOAD < 1 ? Math.max(4, spent * (1 / LOAD - 1)) : 0)); worked += spent; rested += performance.now() - since - spent; since = performance.now(); n = 0; } } }
  done(); t.scissorTest = false;
  const read = i => { const d = new Float32Array(where.w * where.h * 4); renderer.readRenderTargetPixels(t, 0, 0, where.w, where.h, d, undefined, i); return d; };
  const out = [read(0), read(1)]; t.dispose(); return out;
}

// ---- smooth what little noise is left, but never across the edge of a board, then grow the edges
const smooth = new THREE.RawShaderMaterial({glslVersion: THREE.GLSL3, depthTest: false, uniforms: {a: {value: null}, b: {value: null}, tp: {value: null}, tn: {value: null}, step_: {value: 1}, grow: {value: 0}},
  vertexShader: trace.vertexShader, fragmentShader: `precision highp float; precision highp sampler2D; uniform sampler2D a, b, tp, tn; uniform int step_, grow; layout(location = 0) out vec4 x; layout(location = 1) out vec4 y;
  void main() { ivec2 c = ivec2(gl_FragCoord.xy), s = textureSize(a, 0); vec4 p = texelFetch(tp, c, 0), n = texelFetch(tn, c, 0), v = texelFetch(a, c, 0); vec4 sx = vec4(0), sy = vec4(0);
    if (grow == 1) { if (v.w > .5) { x = v; y = texelFetch(b, c, 0); return; } for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { ivec2 q = c + ivec2(i, j); if (any(lessThan(q, ivec2(0))) || any(greaterThanEqual(q, s))) continue; vec4 e = texelFetch(a, q, 0); if (e.w > .5) { sx += e; sy += texelFetch(b, q, 0); } } x = sx.w > 0. ? sx / sx.w : vec4(0); y = sx.w > 0. ? sy / sx.w : vec4(0); return; }
    if (p.w < .5) { x = y = vec4(0); return; } float l = dot(v.rgb, vec3(.33)), w = 0.; const float k[3] = float[3](.375, .25, .0625);
    for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) { ivec2 q = c + ivec2(i, j) * step_; if (any(lessThan(q, ivec2(0))) || any(greaterThanEqual(q, s))) continue; vec4 e = texelFetch(tp, q, 0); if (e.w < .5) continue; vec4 f = texelFetch(a, q, 0); float m = dot(f.rgb, vec3(.33)), g = k[abs(i)] * k[abs(j)] * exp(-abs(l - m) / (.22 * (l + m) + .0008) - length(e.xyz - p.xyz) * 9.) * pow(max(0., dot(texelFetch(tn, q, 0).xyz, n.xyz)), 24.); sx += f * g; sy += texelFetch(b, q, 0) * g; w += g; }
    x = vec4(sx.rgb / w, 1); y = vec4(sy.rgb / w, 1); }`});
function finish(where, [a, b]) {
  const tex = d => { const t = new THREE.DataTexture(d, where.w, where.h, THREE.RGBAFormat, THREE.FloatType); t.needsUpdate = true; return t; };
  for (const d of [a, b]) for (let i = 0; i < d.length; i += 4) { const w = d[i + 3]; if (w) { d[i] /= w; d[i + 1] /= w; d[i + 2] /= w; d[i + 3] = 1; } }
  let x = rt(where.w, where.h, 2), y = rt(where.w, where.h, 2); const u = smooth.uniforms; u.tp.value = where.a; u.tn.value = where.b; u.a.value = tex(a); u.b.value = tex(b);
  const go = (s, grow) => { u.step_.value = s; u.grow.value = grow; pass(smooth, x); [x, y] = [y, x]; u.a.value = y.textures[0]; u.b.value = y.textures[1]; };
  for (const s of [1, 2, 4]) go(s, 0); for (let i = 0; i < 6; i++) go(1, 1);
  const read = i => { const d = new Float32Array(where.w * where.h * 4); renderer.readRenderTargetPixels(y, 0, 0, where.w, where.h, d, undefined, i); return d; }, r = [read(0), read(1)]; x.dispose(); y.dispose(); return r;
}

const post = (name, body) => fetch('/' + name, {method: 'POST', body});
async function picture(name, w, h, f, q) { const c = new OffscreenCanvas(w, h), x = c.getContext('2d'), im = x.createImageData(w, h); for (let i = 0; i < w * h; i++) { const [r, g_, b] = f(i); im.data[i * 4] = r; im.data[i * 4 + 1] = g_; im.data[i * 4 + 2] = b; im.data[i * 4 + 3] = 255; } x.putImageData(im, 0, 0); await post(name, await c.convertToBlob({type: 'image/webp', quality: q})); }
const top = d => { const l = []; for (let i = 0; i < d.length; i += 4) if (d[i + 3] > 0 && (i / 4) % 7 === 0) l.push(Math.max(d[i], d[i + 1], d[i + 2])); l.sort((a, b) => a - b); return Math.max(.001, l[Math.floor(l.length * .9985)] * 1.15); };
const book2 = {map: MAP, spp: SPP, sun: {in: SUN.in.toArray(), out: SUN.out.toArray()}, peaks: {}, corners: {}}, dither = () => Math.random() - .5;
for (const atlas of Q.get('only') ? [] : ['in', 'out']) {
  const where = spread(atlas), inside = atlas === 'in';
  for (let k = 0; k < (inside ? 5 : 3); k++) {
    const t0 = performance.now(), [a, b] = finish(where, await light(where, k, inside, SPP)), peak = top(a), name = `${atlas}-${KINDS[k]}`; book2.peaks[name] = peak;
    // square roots spend the eight bits where the eye looks, in the dark
    await picture(`${name}.webp`, MAP, MAP, i => [0, 1, 2].map(j => Math.sqrt(Math.min(1, a[i * 4 + j] / peak)) * 255 + dither()), .84);
    const H = MAP / 2; if (k < 3) await picture(`${name}-w.webp`, H, H, i => { const x = i % H * 2, y = Math.floor(i / H) * 2; let s = [0, 0, 0], l = 0; for (const o of [0, 1, MAP, MAP + 1]) { const q = (y * MAP + x + o) * 4; for (let j = 0; j < 3; j++) s[j] += b[q + j]; l += a[q] * .3 + a[q + 1] * .6 + a[q + 2] * .1; } return s.map(v => (l > 1e-7 ? Math.max(-1, Math.min(1, v / l)) : 0) * 127 + 128); }, .84);
    console.log(name, 'peak', peak.toFixed(3), ((performance.now() - t0) / 1000).toFixed(1) + ' s,', 'at work ' + (worked / (worked + rested) * 100).toFixed(0) + ' % of the time');
  }
}
{ // the small pieces: five colours for every corner, as square roots
  const list = made.filter(m => m.c.kind === 'V'), out = {};
  for (const [inside, loose, gold] of [[true, false], [false, false], [true, true], ...(goldWorld ? [[true, false, true]] : [])]) {
    stand(gold ? goldWorld : loose ? wholeWorld : fixedWorld); const some = list.filter(m => (m.c.atlas === 'in') === inside && !!m.c.loose === loose && (m.c.when === 'gold') === !!gold), where = corners(some), got = []; for (let k = 0; k < (inside ? 5 : 3); k++) got.push((await light(where, k, inside, Math.max(128, SPP * 2)))[0]);
    // corners that lie in one place and look one way are one corner: the middle of a button is where fifty of them meet
    { const one = new Map(); let i = 0; for (const {c, P, N} of some) for (let j = 0; j < c.verts; j++, i++) { const key = c.name + [0, 1, 2].map(q => Math.round(P[j * 3 + q] * 2e4) + ',' + Math.round(N[j * 3 + q] * 12)).join(); (one.get(key) || one.set(key, []).get(key)).push(i); } for (const l of one.values()) if (l.length > 1) for (const d of got) for (let q = 0; q < 4; q++) { let sum = 0; for (const i of l) sum += d[i * 4 + q]; for (const i of l) d[i * 4 + q] = sum; } }
    // on small round things every corner's own grain would show as spokes, so near ones that look the same way share theirs
    { const REACH = {a: .020, b: .020, bell: .020, stick: .022, seat: .065, mug: .030, poster: .05, stool: .04, soft: .03, loud: .03}; let at = 0; for (const {c, P, N} of some) { const n = c.verts, R = REACH[c.node]; if (R) { const old = got.map(d => d.slice(at * 4, (at + n) * 4)); for (let i = 0; i < n; i++) { const sum = got.map(() => [0, 0, 0, 0]); for (let j = 0; j < n; j++) { const x = P[i * 3] - P[j * 3], y = P[i * 3 + 1] - P[j * 3 + 1], z = P[i * 3 + 2] - P[j * 3 + 2], d = (x * x + y * y + z * z) / (R * R); if (d > 1) continue; const f = N[i * 3] * N[j * 3] + N[i * 3 + 1] * N[j * 3 + 1] + N[i * 3 + 2] * N[j * 3 + 2]; if (f < .5) continue; const w = (1 - d) ** 2 * f ** 6; old.forEach((o, q) => { for (let e = 0; e < 4; e++) sum[q][e] += w * o[j * 4 + e]; }); } got.forEach((d, q) => { for (let e = 0; e < 4; e++) d[(at + i) * 4 + e] = sum[q][e]; }); } } at += n; } }
    let k = 0; for (const {c} of some) { const peaks = got.map(d => { const l = []; for (let i = k; i < k + c.verts; i++) l.push(Math.max(d[i * 4], d[i * 4 + 1], d[i * 4 + 2]) / d[i * 4 + 3]); l.sort((a, b) => a - b); return Math.max(.001, l[Math.floor(l.length * .996)] * 1.1); }); const u = new Uint8Array(c.verts * got.length * 4); for (let i = 0; i < c.verts; i++, k++) got.forEach((d, j) => { for (let q = 0; q < 3; q++) u[(i * got.length + j) * 4 + q] = Math.sqrt(Math.min(1, d[k * 4 + q] / d[k * 4 + 3] / peaks[j])) * 255 + .5; }); out[c.name] = u; book2.corners[c.name] = {peaks, kinds: got.length}; }
  }
  for (const [name, u] of Object.entries(out)) await post('corner:' + encodeURIComponent(name), u);
}
await post('light.json', JSON.stringify(book2));
window.done = true;

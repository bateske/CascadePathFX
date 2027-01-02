// The wind in the street, solved in the round, and everything it carries. Only for machines with room to spare: the others
// keep the rules in weather.js, and nothing else in the saloon knows the difference.
//
// The air is a box of cells from the wall to behind the visitor, each with a velocity and with what floats in it. It is
// carried along by itself (MacCormack, so that small eddies live), driven by the wind of the day and may not pile up
// anywhere. The house stands in it as it is: its front is drawn once from the street, and where there is wood there is no wind.
// Below the size of a cell a field of eddies goes on, each only turning, weaker by the third root of its size (Kolmogorov).
//
// Rain, snow and sand have mass. Air pulls at them with the square of how fast it passes, so that each would fall just as
// fast as its kind does in still air, and what is too heavy to follow an eddy is thrown out of it. Nobody tells the snow to
// gather in veils on the side of an eddy where the air goes down: it does so by itself, as it does over a field in Minnesota
// (Li, C. et al. 2021, J. Fluid Mech. 912, A49; Li, J. et al. 2021, J. Fluid Mech. 928). Drops fall by Atlas et al. 1973 (9.65 - 10.3 exp(-0.6 D)).
// Sand hops, and hops where gusts reach down to it: in snakes a hand wide and a metre apart (Baas and Sherman 2005).
import * as T from './vendor/three.js';
import {COMMON, FULL} from './glsl.js';
import {shader, pass, target} from './stage.js';

// cells: how wide one is, in metres. rounds: how often the pressure is evened out. many: rain, snow and sand, as squares
export const GRADES = [null, {cell: .13, rounds: 12, many: [84, 136, 128]}, {cell: .09, rounds: 16, many: [104, 192, 176]}, {cell: .06, rounds: 22, many: [128, 256, 240]}];
const BACK = 4.68, DEEP = 5.76, HIGH = 6.4;

export const VOLUME = `uniform vec4 uCells; uniform vec4 uAt; // cells along x, y, z and tiles in a row; the corner of the box and the width of a cell
vec4 vol(sampler2D t, vec3 p) { vec3 g = (p - uAt.xyz) / uAt.w; g.xy = clamp(g.xy, vec2(.5), uCells.xy - .5); float z = clamp(g.z - .5, 0., uCells.z - 1.), a = floor(z), b = min(a + 1., uCells.z - 1.); vec2 s = 1. / vec2(textureSize(t, 0));
  return mix(textureLod(t, (vec2(mod(a, uCells.w), floor(a / uCells.w)) * uCells.xy + g.xy) * s, 0.), textureLod(t, (vec2(mod(b, uCells.w), floor(b / uCells.w)) * uCells.xy + g.xy) * s, 0.), z - a); }`;
const CELL = `${COMMON}${VOLUME} layout(location = 0) out vec4 o; uniform sampler2D tSolid; ivec3 N; int K;
ivec2 tile(ivec3 c) { return ivec2(c.z % K, c.z / K) * N.xy + c.xy; }
bool here(out ivec3 c) { N = ivec3(uCells.xyz); K = int(uCells.w); ivec2 q = ivec2(gl_FragCoord.xy), k = q / N.xy; c = ivec3(q - k * N.xy, k.y * K + k.x); return c.z < N.z; }
vec3 place(ivec3 c) { return uAt.xyz + (vec3(c) + .5) * uAt.w; }
bool within(ivec3 c) { return all(greaterThanEqual(c, ivec3(0))) && all(lessThan(c, N)); }
bool wood(ivec3 c) { return c.y < 0 || c.z < 0 || within(c) && texelFetch(tSolid, tile(c), 0).r > .5; }`;

// the front of the house as a height over the wall, from the depth that was drawn, and which cells it fills
const FRONT = `${COMMON} in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D t; uniform vec2 uSpan; void main() { o = vec4(uSpan.x - uSpan.y * textureLod(t, uv, 0.).r); }`;
const SOLID = `${CELL} uniform sampler2D tFront; uniform vec4 uFront; void main() { ivec3 c; if (!here(c)) { o = vec4(1); return; } vec3 p = place(c); float s = 0.; for (int i = 0; i < 16; i++) { vec2 q = p.xy + (vec2(i & 3, i >> 2) - 1.5) * .25 * uAt.w; s += step(p.z, textureLod(tFront, (q - uFront.xy) * uFront.zw, 0.).r); } o = vec4(step(7.5, s)); }`;

// one step along the wind, and back again to see how much was lost on the way
const CARRY = `${CELL} uniform sampler2D t; uniform float dt; void main() { ivec3 c; o = vec4(0); if (!here(c) || wood(c)) return; vec3 p = place(c), v = texelFetch(t, tile(c), 0).xyz; v = vol(t, p - v * dt * .5).xyz; o = vol(t, p - v * dt); }`;
export const EDDIES = `uniform highp sampler3D tEddy; vec3 eddy(vec3 p) { return (textureLod(tEddy, p, 0.).xyz - .5) * 6.; }`;
// uWind: along x, along z, how rough. uRun: how far it has blown so far. uLift: how much sand, snow and spray it picks up
const DRIVE = `${CELL}${EDDIES} uniform sampler2D t, tNew; uniform float dt, uTime; uniform vec4 uWind, uRun, uLift; uniform vec4 uBody, uBodyV;
float snake(vec2 p, vec2 w) { vec2 a = w / max(length(w), .01), q = vec2(dot(p, a), dot(p, vec2(-a.y, a.x))); q.y += .30 * sin(q.x * .8 + uTime * .5) + .12 * sin(q.x * 2.1 - uTime * .9); float run = q.x - length(uRun.xy) * 1.15; return smoothstep(.56, .86, vnoise(vec2(run * .55, q.y * 2.3)) * .72 + vnoise(vec2(run * 1.7 + 31., q.y * 5.1)) * .34); }
void main() {
  ivec3 c; o = vec4(0); if (!here(c) || wood(c)) return; vec3 p = place(c); vec4 was = texelFetch(t, tile(c), 0), s = texelFetch(tNew, tile(c), 0);
  vec4 back = vol(tNew, p + was.xyz * dt), fine = s + .5 * (was - back), lo = vec4(1e3), hi = vec4(-1e3); ivec3 b = ivec3(floor((p - was.xyz * dt - uAt.xyz) / uAt.w - .5)); for (int i = 0; i < 8; i++) { vec4 e = texelFetch(t, tile(clamp(b + ivec3(i & 1, (i >> 1) & 1, i >> 2), ivec3(0), N - 1)), 0); lo = min(lo, e); hi = max(hi, e); } s = clamp(fine, lo, hi);
  // the wind of the day: slower near the ground, with eddies as large as a house and as large as a door that it brings along
  vec3 at = p - vec3(uRun.x, uRun.z, uRun.y); float low = log((p.y + .03) / .03) / 4.62; vec3 mean = vec3(uWind.x, 0., uWind.y) * low, big = eddy(at / 13.) + .62 * eddy(at.zxy / 5.2 + .37); big.y *= .75 * sat(p.y * 1.4); vec3 w = mean + big * uWind.z * .40 * (.35 + .65 * low);
  vec3 top = uAt.xyz + uCells.xyz * uAt.w; float edge = min(min(p.x - uAt.x, top.x - p.x), min(top.z - p.z, top.y - p.y)); s.xyz = mix(s.xyz, w, 1. - exp(-dt * mix(.32, 7., smoothstep(.7, .1, edge))));
  // whoever stands there pushes the air aside
  vec3 e = p - uBody.xyz; s.xyz = mix(s.xyz, uBodyV.xyz, .6 * exp(-dot(e.xz, e.xz) * 11.) * step(p.y, 1.8) * uBody.w);
  // gusts that come down to the ground lick up what lies there; it sinks again, and thins out
  float over = length(s.xz), lane = snake(p.xz, uWind.xy); s.xz *= 1. + dt * 1.6 * (lane - .3) * exp(-p.y * 5.); float pull = sat((over * (.55 + .9 * lane) - uLift.y) * 1.3), foot = exp(-p.y / .10);
  s.w += dt * uLift.x * pull * pull * foot * (2.2 + 7. * lane); s.w *= exp(-dt * (uLift.z + .25 * smoothstep(1.2, 3.5, p.y))); float roll = noise3(at.xzy * vec3(.55, .8, .9)), come = uLift.x * exp(-p.y / (.40 + 1.25 * uLift.w)) * roll * roll * (1.2 + 1.5 * uLift.w); s.w = mix(s.w, come, (1. - exp(-dt * 5.)) * smoothstep(.6, .1, min(min(p.x - uAt.x, top.x - p.x), top.z - p.z))); // what the wind has picked up further down the street comes in banks
  o = vec4(clamp(s.xyz, -22., 22.), clamp(s.w, 0., 4.)); }`;
const SPREAD = `${CELL} uniform sampler2D t; vec3 v(ivec3 c, vec3 m) { return wood(c) ? vec3(0) : within(c) ? texelFetch(t, tile(c), 0).xyz : m; }
void main() { ivec3 c; o = vec4(0); if (!here(c) || wood(c)) return; const ivec2 e = ivec2(1, 0); vec3 m = texelFetch(t, tile(c), 0).xyz; o = vec4(.5 * (v(c + e.xyy, m).x - v(c - e.xyy, m).x + v(c + e.yxy, m).y - v(c - e.yxy, m).y + v(c + e.yyx, m).z - v(c - e.yyx, m).z)); }`;
// outside the box the pressure is that of the open air; wood hands it back
const EVEN = `${CELL} uniform sampler2D t, d; uniform float uFar; float g(ivec3 c, ivec3 e, float m) { if (wood(c + e)) return m; ivec3 b = c + (uFar > .5 ? 2 * e : e); return wood(b) ? (uFar > .5 && within(c + e) ? texelFetch(t, tile(c + e), 0).r : m) : within(b) ? texelFetch(t, tile(b), 0).r : 0.; } // first what lies next to each other, then two cells apart: that is what FREE takes the slope from
void main() { ivec3 c; o = vec4(0); if (!here(c) || wood(c)) return; const ivec2 e = ivec2(1, 0); float m = texelFetch(t, tile(c), 0).r; o = vec4((g(c, e.xyy, m) + g(c, -e.xyy, m) + g(c, e.yxy, m) + g(c, -e.yxy, m) + g(c, e.yyx, m) + g(c, -e.yyx, m) - texelFetch(d, tile(c), 0).r * (uFar > .5 ? 4. : 1.)) / 6.); }`;
const FREE = `${CELL} uniform sampler2D t, d; float g(ivec3 c, float m) { return wood(c) ? m : within(c) ? texelFetch(d, tile(c), 0).r : 0.; }
void main() { ivec3 c; o = vec4(0); if (!here(c) || wood(c)) return; const ivec2 e = ivec2(1, 0); float m = texelFetch(d, tile(c), 0).r; o = texelFetch(t, tile(c), 0); o.xyz -= .5 * vec3(g(c + e.xyy, m) - g(c - e.xyy, m), g(c + e.yxy, m) - g(c - e.yxy, m), g(c + e.yyx, m) - g(c - e.yyx, m)); }`;

// ---- what it carries. A: where, and for how long already. B: how fast, and what is left of a splash or of a flake that has settled
export const LOT = `float lot(int i, float k) { return h21(vec2(float(i % 1024) + k * 17.31, float(i / 1024) + k * 5.77)); }
float width(float s) { return min(.7 - .62 * log(1. - s * .985), 4.2); } // of a drop, in millimetres: many small ones, few large
float pace(int kind, float s) { return kind == 0 ? 9.65 - 10.3 * exp(-.6 * width(s)) : kind == 1 ? .30 + .55 * s : s < .4 ? 1.1 + 1.4 * s : .10 + .16 * s; } /* how fast it falls where nothing blows */`;
const MOVE = `${COMMON}${VOLUME}${EDDIES}${LOT} layout(location = 0) out vec4 A; layout(location = 1) out vec4 B; uniform sampler2D tA, tB, tAir, tFront; uniform vec4 uFront, uRun, uWind; uniform float dt, uTime, uFresh, uRough, uGrip;
vec3 top; float wall(vec2 p) { return textureLod(tFront, (p - uFront.xy) * uFront.zw, 0.).r; }
vec3 air(vec3 p, float rough) { vec3 at = p - vec3(uRun.x, uRun.z, uRun.y) * .8; return vol(tAir, p).xyz + (eddy(at / 1.15) + .72 * eddy(at.yzx / .43 + .19)) * rough; }
void born(int id, float r, bool all) { vec4 q = vec4(h22(gl_FragCoord.xy + r * 91.7), h22(gl_FragCoord.yx + r * 53.3 + 7.)); float s = lot(id, 1.), v = pace(KIND, s); vec3 lo = uAt.xyz + vec3(.02), size = top - lo - .02; lo.z = 4.90; size.z = top.z - 4.92;
#if KIND == 2
  bool hops = s < .4; A = vec4(lo.x + q.x * size.x, hops ? .012 : .03 + q.y * q.y * 3.6, lo.z + q.z * size.z, all ? q.w * 6. : 0.); B = vec4(uWind.x * .5, 0., uWind.y * .5, hops ? 1. : 0.);
#else
  A = vec4(lo.x + q.x * size.x, all ? q.y * size.y : top.y - q.y * v * dt, lo.z + q.z * size.z, all ? 9. : 0.); B = vec4(uWind.x * .7, -v, uWind.y * .7, 0.);
#endif
}
void main() {
  A = B = vec4(0); ivec2 q = ivec2(gl_FragCoord.xy); int id = q.y * textureSize(tA, 0).x + q.x; bool done = false; top = uAt.xyz + uCells.xyz * uAt.w; if (uFresh > .5) { born(id, 1., true); return; }
  A = texelFetch(tA, q, 0); B = texelFetch(tB, q, 0); float s = lot(id, 1.), v = pace(KIND, s), r = fract(uTime * .731) + 1.; A.w += dt;
#if KIND != 2
  if (B.w > 0.) { B.w -= dt; if (B.w <= 0.) born(id, r, false); return; }
#else
  if (B.w > 0.) { vec3 u = vol(tAir, vec3(A.x, .10, A.z)).xyz; vec4 h = vol(tAir, vec3(A.x, .05, A.z)); float gust = length(u.xz) * (.45 + 1.1 * sat(h.w * 1.6)); B.w += dt; if (gust > uGrip && h21(gl_FragCoord.xy + r * 37.) < dt * 9. * (gust - uGrip + .1)) { B = vec4(u * .4, 0.); B.y = .5 + 1.5 * lot(id, r); A.w = 0.; } else if (B.w > 5. + 4. * s) born(id, r, false); return; }
#endif
  const int SUB = KIND == 0 ? 3 : 1; float h = dt / float(SUB); for (int i = 0; i < SUB; i++) if (!done) { // done, not return: some drivers give up on a loop that is left in the middle
    vec3 u = air(A.xyz, uRough);
#if KIND == 1
    float f = uTime * (2.2 + 3.4 * lot(id, 2.)) + s * 40.; u += (.10 + .13 * lot(id, 3.)) * vec3(cos(f), .35 * sin(f * 1.7), sin(f)); // a flake is no ball: it rocks and circles as it comes
#endif
    float k = 9.81 * length(u - B.xyz) / (v * v); B.xyz = (B.xyz + h * (k * u - vec3(0., 9.81, 0.))) / (1. + h * k); vec3 was = A.xyz; A.xyz += B.xyz * h;
    bool ground = A.y < .008, wood = A.z < wall(A.xy) + .004;
    if (ground || wood) {
#if KIND == 0
      bool up = ground || A.z > wall(A.xy + vec2(0., .05)) + .01; done = true; if (!up) born(id, r, false); else { if (ground) A.y = .008; else for (int j = 0; j < 4; j++) A.y += A.z < wall(A.xy) + .004 ? .012 : 0.; B.w = .07 + .07 * s; } // it bursts where it has struck
#elif KIND == 1
      A.xyz = was; B = vec4(0., 0., 0., .5 + .7 * s); done = true; // it lies there for a moment, and then it is snow like the rest
#else
      if (ground) { A.y = .010; if (s >= .4) B.y = abs(B.y) + .05; else { float keep = length(vol(tAir, vec3(A.x, .10, A.z)).xz); if (keep < uGrip * .8 || h21(gl_FragCoord.xy + r * 11.) < .25) { B = vec4(0., 0., 0., .01); done = true; } else { B.xyz *= vec3(.72, -.45, .72); B.y += .35 + 1.0 * lot(id, r + 3.); } } } else { A.xyz = was; B.z = abs(B.z) * .4 + .05; B.xy *= .8; }
#endif
    }
  }
  if (done) return; if (A.z < 4.74 || A.y > top.y + .3) { born(id, r, false); return; } float wide = top.x - uAt.x, far = top.z - 4.90; if (A.x < uAt.x) A.x += wide; else if (A.x > top.x) A.x -= wide; if (A.z > top.z) A.z -= far;
#if KIND == 2
  if (s >= .4 && A.w > 6. + 5. * s) born(id, r, false);
#endif
}`;

export const SOURCES = [FRONT, SOLID, CARRY, DRIVE, SPREAD, EVEN, FREE, ...[0, 1, 2].map(KIND => [FULL, MOVE, {KIND}])];

// Eddies that only turn and never spring or drain: waves of a vector field, and of that the curl. It repeats without a seam
let eddies = null;
function stir(n = 32) {
  if (eddies) return eddies; let seed = 7; const R = () => (seed = (seed * 16807) % 2147483647) / 2147483647, waves = [], d = new Float32Array(n ** 3 * 3), C = new Float32Array(n), out = new Uint8Array(n ** 3 * 4); while (waves.length < 26) { const k = [0, 0, 0].map(() => Math.round(R() * 10 - 5)), l = Math.hypot(...k); if (l < 2.6 || l > 5) continue; const a = [R() - .5, R() - .5, R() - .5], w = [k[1] * a[2] - k[2] * a[1], k[2] * a[0] - k[0] * a[2], k[0] * a[1] - k[1] * a[0]].map(x => x / l ** 1.4); waves.push([k, w, R() * 6.2832]); }
  for (let i = 0; i < n; i++) C[i] = 0; for (const [k, w, f] of waves) { const S = Float32Array.from({length: n}, (_, i) => Math.sin(6.2831853 * i / n + f)); /* the phase of any cell is a whole number of steps */ for (let z = 0, i = 0; z < n; z++) for (let y = 0; y < n; y++) for (let x = 0; x < n; x++, i += 3) { const v = S[(((k[0] * x + k[1] * y + k[2] * z) % n) + n) % n]; d[i] += w[0] * v; d[i + 1] += w[1] * v; d[i + 2] += w[2] * v; } }
  let sum = 0; for (const v of d) sum += v * v; const k = 1 / Math.sqrt(sum / d.length); for (let i = 0; i < n ** 3; i++) for (let c = 0; c < 3; c++) out[i * 4 + c] = Math.max(0, Math.min(255, Math.round((d[i * 3 + c] * k / 6 + .5) * 255)));
  const t = eddies = new T.Data3DTexture(out, n, n, n); t.format = T.RGBAFormat; t.type = T.UnsignedByteType; t.minFilter = t.magFilter = T.LinearFilter; t.wrapS = t.wrapT = t.wrapR = T.RepeatWrapping; t.unpackAlignment = 1; t.needsUpdate = true; return t;
}

export class Gale {
  constructor(renderer, stage, grade, half = 5.6) {
    const R = this.R = renderer, G = GRADES[grade], h = G.cell, up = (v, m = 1) => Math.ceil(v / h / m) * m; this.S = stage; this.grade = grade; this.rounds = G.rounds; this.t = 0; this.due = 0; this.k = 0; this.wet = null; this.near = .4;
    const nx = Math.min(320, up(half * 2, 4)), ny = up(HIGH), nz = up(DEEP), row = Math.max(1, Math.min(nz, Math.round(Math.sqrt(nz * ny / nx)), Math.floor(R.capabilities.maxTextureSize / nx))), W = nx * row, H = ny * Math.ceil(nz / row); this.cells = nx * ny * nz; this.n = [nx, ny, nz];
    const cells = this.uCells = {value: new T.Vector4(nx, ny, nz, row)}, at = this.uAt = {value: new T.Vector4(-nx * h / 2, 0, BACK, h)}, tex = () => ({value: null}), near = {minFilter: T.NearestFilter, magFilter: T.NearestFilter}, one = {format: T.RedFormat, ...near};
    this.air = [target(W, H), target(W, H), target(W, H)]; this.push = [target(W, H, one), target(W, H, one)]; this.loss = target(W, H, one); this.solid = target(W, H, {...one, type: T.UnsignedByteType}); this.wind = {value: this.air[0].texture};
    const fw = 1024, fh = Math.round(fw * ny / nx); this.front = target(fw, fh, {...one, type: T.FloatType}); this.uFront = {value: new T.Vector4(at.value.x, 0, 1 / (nx * h), 1 / (ny * h))}; this.view = new T.WebGLRenderTarget(fw, fh, {type: T.UnsignedByteType, format: T.RedFormat, minFilter: T.NearestFilter, magFilter: T.NearestFilter}); this.view.depthTexture = new T.DepthTexture(fw, fh, T.FloatType); this.view.depthTexture.minFilter = this.view.depthTexture.magFilter = T.NearestFilter;
    const all = {uCells: cells, uAt: at, tSolid: {value: this.solid.texture}}, u = this.u = {dt: {value: 1 / 60}, uTime: {value: 0}, uWind: {value: new T.Vector4()}, uRun: {value: new T.Vector4()}, tEddy: {value: stir()}, uFront: this.uFront, tFront: {value: this.front.texture}};
    this.m = {front: shader(FRONT, {t: {value: this.view.depthTexture}, uSpan: {value: new T.Vector2(7.4, 3.2)}}), solid: shader(SOLID, {...all, ...u}), carry: shader(CARRY, {...all, t: tex(), dt: u.dt}), drive: shader(DRIVE, {...all, ...u, t: tex(), tNew: tex(), uLift: {value: new T.Vector4()}, uBody: {value: new T.Vector4()}, uBodyV: {value: new T.Vector4()}}), spread: shader(SPREAD, {...all, t: tex()}), even: shader(EVEN, {...all, t: tex(), d: tex(), uFar: {value: 0}}), free: shader(FREE, {...all, t: tex(), d: tex()})};
    this.lots = G.many.map((n, KIND) => { const t = () => target(n, n, {count: 2, type: T.FloatType, ...near}); const m = shader(MOVE, {...all, ...u, dt: {value: 0}, tA: tex(), tB: tex(), tAir: this.wind, uFresh: {value: 1}, uRough: {value: 0}, uGrip: {value: .7}}); m.defines = {KIND}; return {n, most: n * n, at: null, make: t, m, A: {value: null}, B: {value: null}}; });
    R.setClearColor(0, 0); for (const x of [...this.air, ...this.push]) { R.setRenderTarget(x); R.clear(); }
  }
  dispose() { for (const x of [...this.air, ...this.push, this.loss, this.solid, this.front, this.view]) x.dispose(); this.view.depthTexture.dispose(); for (const l of this.lots) { l.at?.forEach(x => x.dispose()); l.m.dispose(); } for (const n in this.m) this.m[n].dispose(); }
  // the front of the house, as it stands there now: with snow on it or without
  look() {
    const S = this.S, white = S.snow?.some(([m]) => m.visible) ? 1 + Math.floor(S.U.uDeepSnow.value * 3) : 0; if (this.wet === white) return; this.wet = white; const {R} = this, [nx, ny] = this.n, h = this.uAt.value.w, M = new T.Matrix4().makeOrthographic(-nx * h / 2, nx * h / 2, ny * h, 0, 0, 3.2).multiply(new T.Matrix4().makeTranslation(0, 0, -7.4)), gone = S.casts.out.children.filter(m => m.visible && m.behind);
    for (const m of gone) m.visible = false; S.soft.uLight.value.copy(M); R.setRenderTarget(this.view); R.clear(); R.render(S.casts.out, new T.Camera()); for (const m of gone) m.visible = true; pass(R, this.m.front, this.front); pass(R, this.m.solid, this.solid);
  }
  blow(dt) {
    const {R, m, air, push, u} = this; u.dt.value = dt; m.carry.uniforms.t.value = air[0].texture; pass(R, m.carry, air[1]); m.drive.uniforms.t.value = air[0].texture; m.drive.uniforms.tNew.value = air[1].texture; pass(R, m.drive, air[2]);
    m.spread.uniforms.t.value = air[2].texture; pass(R, m.spread, this.loss); m.even.uniforms.d.value = this.loss.texture; for (let i = 0; i < this.rounds; i++) { m.even.uniforms.uFar.value = +(i >= this.rounds * this.near); m.even.uniforms.t.value = push[0].texture; pass(R, m.even, push[1]); push.reverse(); }
    m.free.uniforms.t.value = air[2].texture; m.free.uniforms.d.value = push[0].texture; pass(R, m.free, air[1]); [air[0], air[1]] = [air[1], air[0]]; this.wind.value = air[0].texture;
  }
  // now: the weather (days.js). body: whoever walks through it
  step(dt, now, body) {
    this.look(); const {u, m} = this, [wx, wz, rough] = now.blow || now.wind, f = now.fall, d = m.drive.uniforms, white = now.ground[1], wet = Math.min(1, now.ground[0]); this.t += dt; u.uTime.value = this.t; u.uWind.value.set(wx, wz, rough, 0);
    const r = u.uRun.value; r.x += wx * dt; r.y += wz * dt; r.z += rough * .22 * dt; // eddies come with the wind as they are, and change slowly on the way (Taylor)
    const sand = Math.min(1.5, f.dust ** .55), flakes = Math.min(1.5, f.snow) * white, spray = Math.min(1.5, f.rain) * wet; d.uLift.value.set(sand + .55 * flakes + .30 * spray, sand > .02 ? .55 : .75, sand > flakes ? .20 : .34, Math.min(1, sand)); d.uBody.value.set(body.x, .9, body.z - .15, Math.min(1, Math.hypot(body.vx, body.vz))); d.uBodyV.value.set(body.vx, 0, body.vz, 0);
    this.due += dt; if (this.due > 1 / 75) { this.blow(Math.min(this.due, 1 / 24)); this.due = 0; } // sixty times a second is enough for the air. What it carries moves in every picture
    this.k = Math.min(1, this.k + dt / .8); this.carry(dt, [f.rain, f.snow, f.dust], rough);
  }
  carry(dt, much, rough) {
    const {R} = this; this.lots.forEach((l, i) => { if (much[i] <= .002) { l.idle = true; return; } if (!l.at) { l.at = [l.make(), l.make()]; l.idle = true; } const m = l.m.uniforms; if (l.idle) { m.uFresh.value = 1; l.idle = false; } m.dt.value = dt; m.uRough.value = rough * [.16, .17, .24][i]; m.tA.value = l.at[0].textures[0]; m.tB.value = l.at[0].textures[1]; pass(R, l.m, l.at[1]); l.at.reverse(); m.uFresh.value = 0; l.A.value = l.at[0].textures[0]; l.B.value = l.at[0].textures[1]; });
  }
  // the wind has been up for a while before anybody comes
  settle(now, seconds = 2.5) { const n = Math.round(seconds * 30); for (let i = 0; i < n; i++) this.step(1 / 30, now, {x: 0, z: 10.2, vx: 0, vz: 0}); this.k = 1; }
}

// A mug of beer, seen the way light goes: into the glass, bent; through its wall into beer, foam or air; out on the other side, bent again;
// and on into the room. Every point of the picture that the mug covers follows its own ray, so the ten flat sides, the thick bottom and
// the beer itself are the lenses they are, and what stands behind stands on its head in them.
//
// The beer is what was brewed in a wagon town: deep amber, no filter, no fog either. Bubbles come up from the same few scratches in the
// same threads, growing on their way; others sit on the wall. The head is a volume of small bubbles in several depths, and what it leaves
// on the glass is made of the same. Outside the glass is cold: rime that melts, breath between the drops, and drops that run.
import * as T from './vendor/three.js';
import {COMMON, SEAL} from './glsl.js';
import {ROOMLIGHT, light, AIRY, put} from './props.js';
import {TUBE} from './pieces.js';
import {shader, pass, target} from './stage.js';
import {ferns} from './frost.js';
import {Water} from './glass.js';
import {Brew, RI, FLOOR, TALL, WIDE, WA, WH} from './brew.js';

// a box, sides facing out
const crate = (w, h, d) => { const p = [], i = []; for (const a of [0, 1, 2]) for (const s of [-1, 1]) { const b = (a + 1) % 3, c = (a + 2) % 3, n = p.length / 3; for (const [u, v] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) { const q = [0, 0, 0]; q[a] = s * [w, h, d][a] / 2; q[b] = u * s * [w, h, d][b] / 2; q[c] = v * [w, h, d][c] / 2; p.push(...q); } i.push(n, n + 1, n + 2, n, n + 2, n + 3); } const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(new Float32Array(p), 3)); g.setIndex(i); return g; };
const LESS = 3, RO = .0462, /* 3: nearer or as near, as the library counts them */ f = x => x.toFixed(5);
// bubbles packed side by side, in a square that can be laid next to itself. r: small ones, how high they stand, g: large ones among them, b: the walls between, a: lumps
const FROTH = `${COMMON} in vec2 uv; layout(location = 0) out vec4 o;
vec2 rnd(vec2 i, float n, float s) { return h22(mod(i, n) + s); }
vec3 pack(vec2 p, float n, float s) { p *= n; vec2 i = floor(p), f = p - i; float a = 9., b = 9.; vec2 id = i; for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 g = vec2(x, y), q = g + .5 + (rnd(i + g, n, s) - .5) * .82 - f; float w = .30 * h21(mod(i + g, n) + s + 7.), d = length(q) - w; if (d < a) { b = a; a = d; id = mod(i + g, n); } else if (d < b) b = d; } return vec3(a, b - a, h21(id + s + 3.)); }
float lump(vec2 p, float n, float s) { p *= n; vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h21(mod(i, n) + s), h21(mod(i + vec2(1, 0), n) + s), f.x), mix(h21(mod(i + vec2(0, 1), n) + s), h21(mod(i + 1., n) + s), f.x), f.y); }
void main() { vec3 a = pack(uv, 46., 1.), b = pack(uv + .013 * sin(uv.yx * 25.13), 17., 2.), c = pack(uv, 84., 5.); float s = sqrt(sat(1. - sq(sat(a.x + .30) * 1.35))), t = sqrt(sat(1. - sq(sat(c.x + .30) * 1.35))), big = step(.56, b.z) * sqrt(sat(1. - sq(sat(b.x + .32) * 1.3)));
  o = vec4(mix(s, t, step(.5, lump(uv, 9., 4.))), big, 1. - smoothstep(.02, .16, b.y), .5 * lump(uv, 5., 1.) + .3 * lump(uv, 11., 2.) + .2 * lump(uv, 23., 3.)); }`;

const VERTEX = `precision highp float; in vec3 position; uniform mat4 uVP, uMug; uniform float uHull; out vec3 vL; void main() { vL = position * uHull + vec3(.021, .080, 0.); gl_Position = uVP * uMug * vec4(vL, 1.); }`;
const FRAGMENT = ROOMLIGHT.replace(SEAL, '').replace(/void finish.*\n/, ''); // only its light is wanted here

const TRACE = `
#define RI ${f(RI)}
#define RO ${f(RO)}
#define AP .04420
#define FL ${f(FLOOR)}
#define HT ${f(TALL)}
#define WIDE ${f(WIDE)}
const int AIR = 0, GLASS = 1, BEER = 2;
uniform mat4 uVP, uWas, uMug, uMugWas; uniform vec3 uE, uUp, uFwd, uGameC, uRay[3]; uniform vec4 uBeer, uSkin, uSpin, uMouth; uniform vec2 uIn; uniform int uSteps, uDeep, uHops, uShells; uniform sampler2D uBack, uSoft, uLow, uBrew, uLace, uDrops, uFerns, uFroth;
in vec3 vL; vec4 oColour; vec2 oMove; layout(location = 0) out highp uvec4 sealed; // colour and movement in one, as in glsl.js: with two pictures at once Windows would build this shader a second time, and that takes it four seconds
// uMouth: how near to the mouth it is, how far below the eye the beer stands then, and how far off the glass is (from there it is clear, not a mirror). uBeer: middle height of the beer, how lively it is, how thick the head, whether the eye is in the mug. uSkin: rime, breath, dirt, crystal. uSpin: how far the beer has turned, time, a frame in seconds, bubbles that were shaken in
float smin_(float a, float b, float k) { float h = max(k - abs(a - b), 0.) / k; return min(a, b) - h * h * k * .25; }
float smax_(float a, float b, float k) { return -smin_(-a, -b, k); }
// the outside, as if it were full of glass: ten flat sides with round heads, a foot, a hollow under it, and the handle
float outer(vec3 p) {
  float r = length(p.xz), s = .62831853, a = atan(p.z, p.x), k = (fract(a / s) - .5) * s; vec2 q = r * vec2(cos(k), sin(k)); float arch = p.y > .1090 ? length(vec2(q.y, p.y - .1090)) - .0124 : p.y < .0190 ? length(vec2(q.y, p.y - .0190)) - .0124 : abs(q.y) - .0124;
  float d = smax_(r - RO, q.x - mix(RO + .0020, AP, smoothstep(.0013, -.0016, arch)), .0010); d = smax_(d, abs(p.y - HT * .5) - HT * .5, .0036); d = smax_(d, .0640 - length(p - vec3(0., -.0602 - .0140 * uMouth.x, 0.)), .0020);
  vec2 h = abs(vec2(p.x - .0600, p.y - .0800)) - vec2(.0265, .0395) + .0215; float ring = length(max(h, 0.)) + min(max(h.x, h.y), 0.) - .0215, z = p.z; vec2 e = abs(vec2(ring, z)) - vec2(.0036, .0046); float g = length(max(e, 0.)) + min(max(e.x, e.y), 0.) - .0040; return smin_(d, max(g, RI + .003 - r), .0060); }
float hole(vec3 p) { vec2 q = vec2(length(p.xz) - RI, FL - p.y) + .0070; return min(max(q.x, q.y), 0.) + length(max(q, 0.)) - .0070; }
float glass(vec3 p) { return smax_(outer(p), -hole(p), .0040); }
#define SLOPE(F, p, e) normalize(vec3(1, -1, -1) * F(p + vec3(e, -e, -e)) + vec3(-1, -1, 1) * F(p + vec3(-e, -e, e)) + vec3(-1, 1, -1) * F(p + vec3(-e, e, -e)) + vec3(1, 1, 1) * F(p + vec3(e, e, e)))
vec3 holeSlope(vec3 p) { float r = max(length(p.xz), 1e-5); vec2 q = vec2(r - RI, FL - p.y) + .0070, g = q.x > 0. && q.y > 0. ? normalize(q) : q.x > q.y ? vec2(1, 0) : vec2(0, 1); return vec3(p.xz / r * g.x, -g.y).xzy; }
// the beer: x height, y head
vec4 brew(vec2 p) { return textureLod(uBrew, p / WIDE + .5, 0.); }
vec2 level(vec2 p) { vec4 b = brew(p); return vec2(uBeer.x + b.x / 16., b.y / 16.); }
// how high over the beer. Whoever looks out of the mug has its surface before them, level as the world is level, however the mug may be held
float dry(vec3 p, float x) { return uBeer.w > .5 ? dot(p - uE, uUp) - uMouth.y : p.y - x; }
vec4 smooth_(vec2 p) { vec2 n = vec2(44.), u = (p / WIDE + .5) * n - .5, i = floor(u), t = u - i, a = t * t, b = a * t, w0 = (1. - 3. * t + 3. * a - b) / 6., w1 = (4. - 6. * a + 3. * b) / 6., w3 = b / 6., w2 = 1. - w0 - w1 - w3, s = w0 + w1, g = (i - .5 + w1 / s) / n, h = (i + 1.5 + w3 / (1. - s)) / n; return mix(mix(textureLod(uBrew, h, 0.), textureLod(uBrew, vec2(g.x, h.y), 0.), s.x), mix(textureLod(uBrew, vec2(h.x, g.y), 0.), textureLod(uBrew, g, 0.), s.x), s.y); }
// the head stands higher in the middle and clings to the wall
float topOf(vec2 p) { vec2 l = level(p); float r2 = dot(p, p) / (RI * RI), k = sat(l.y / .012); return l.x + l.y + k * (.0042 * (1. - r2) + .0012 * smoothstep(.80, 1., r2)); }
vec3 topSlope(vec2 p, float lumps) { float e = .0016; vec4 a = smooth_(p + vec2(e, 0.)), b = smooth_(p - vec2(e, 0.)), c = smooth_(p + vec2(0., e)), d = smooth_(p - vec2(0., e)); vec2 g = vec2(a.x + a.y - b.x - b.y, c.x + c.y - d.x - d.y) / 16. / (2. * e); float k = sat(level(p).y / .012); g -= k * p * 2. * .0042 / (RI * RI); return normalize(vec3(-g.x, 1., -g.y)); }

// ---- the room behind
vec3 world(vec3 p) { return (uMug * vec4(p, 1.)).xyz; } vec3 way(vec3 d) { return mat3(uMug) * d; }
vec3 around(vec3 p, vec3 d, float lod) { return textureLod(uEnv, inRoom(p, d), lod).rgb * uEnvGain; }
vec3 game(vec3 p, vec3 d, float lod) { if (d.z > -.02 || p.z < uTube.z) return vec3(0); float m = meet(p, d); if (m < 0.) return vec3(0); vec2 q = p.xy + d.xy * m - uTube.xy; if (opening(q) > .0) return vec3(0); vec2 w = raster(q) / (2. * uPic.xy) + .5; if (any(lessThan(w, vec2(-.03))) || any(greaterThan(w, vec2(1.03)))) return vec3(0); float g = lod < .6 && uBeer.w > .5 ? lit(w, vec2(128., 64.) * m * 2. * length(uRay[1]) / uIn.y / (2. * uPic.xy)) : textureLod(uGame, vec2(w.x, 1. - w.y), max(lod, 1.2)).g * .80; return uGameC * g; }
vec3 behind(vec3 p, vec3 d, float lod) {
  float k = dot(d, uFwd), z0 = dot(p - uEye, uFwd), s = 1.7, on = 0.; vec2 u = vec2(.5); if (k > .05) { for (int i = 0; i < 3; i++) { vec4 c = uVP * vec4(p + d * s, 1.); u = c.xy / c.w * .5 + .5; float z = textureLod(uLow, clamp(u, .002, .998), 0.).x; s = clamp((z - z0) / k, .15, 12.); } vec4 c = uVP * vec4(p + d * s, 1.); u = c.xy / c.w * .5 + .5; vec2 e = min(u, 1. - u); on = smoothstep(-.002, .045, min(e.x, e.y)) * smoothstep(.05, .25, k); }
  vec3 a = around(p, d, 1. + lod * .7); if (on > 0.) { vec3 b = lod < .5 && uBeer.w > .5 ? textureLod(uBack, u, 0.).rgb : lod < 1.2 ? mix(textureLod(uBack, u, 0.).rgb, textureLod(uSoft, u, 0.).rgb, sat(lod)) : textureLod(uSoft, u, lod - 1.2).rgb; a = mix(a, b / max(uLift, .01), on); } return a + game(p, d, lod); }

// ---- foam. at: metres on the surface it is looked at from, n: that surface, dense: 1 is a head, less is what is left of one. above: metres over the beer
vec4 foam(vec3 n, vec3 v, vec2 at, vec3 X, vec3 Y, float dense, float above, vec3 E, float px) {
  float a = 0., l0 = max(0., log2(px * 1024. / .034)), l1 = max(0., l0 - 1.22); vec3 c = vec3(0); vec2 lean = -vec2(dot(v, X), dot(v, Y)) / max(.25, abs(dot(v, n))); float coarse = smoothstep(.0085, .0005, above) * .75 + .25 * smoothstep(.55, .2, dense);
  for (int i = 0; i < uDeep; i++) {
    float z = float(i) * .00062, hx, hy; vec2 u = (at + lean * z) / .034 + float(i) * vec2(.37, .61), u1 = u * .43 + .3, e = vec2(1.6 / 1024. * exp2(l0), 0.); vec4 q = textureLod(uFroth, u, l0), w = textureLod(uFroth, u1, l1); float h = mix(q.r, max(w.r * .92, q.g), coarse), here = dense * (1.12 - .42 * w.a) + z * 120. * step(.95, dense);
    // what is thick is full; what has thinned out is a net, and then only threads and single bubbles
    float k = mix(smoothstep(.0, .055, here * 1.42 - .56 * w.a - .20 * (1. - w.r) - .30 * (1. - q.r)) * mix(1., .62 + .38 * max(q.r, w.b), smoothstep(.5, .2, here)), smoothstep(.10, .45, h * .55 + here), smoothstep(.50, .90, here)) * smoothstep(.02, .10, here); if (k <= .003) continue;
    hx = mix(textureLod(uFroth, u + e.xy, l0).r - q.r, textureLod(uFroth, u1 + e.xy, l1).r - w.r, coarse); hy = mix(textureLod(uFroth, u + e.yx, l0).r - q.r, textureLod(uFroth, u1 + e.yx, l1).r - w.r, coarse); vec3 m = normalize(n - (X * hx + Y * hy) * mix(1.5, 2.4, coarse));
    float cave = mix(mix(.80, .58, coarse), 1., sat(h * 1.25)) * (.90 + .20 * textureLod(uFroth, at / .11, 2.).a) * exp(-z * 260.), turn = .74 + .26 * dot(m, n) + .20 * dot(m, uUp); vec3 body = vec3(.930, .848, .705) * E * 1.42 / (1. + .34 * lum(E)) * cave * turn; float wet = pow(sat(dot(reflect(-v, m), uUp) * .5 + .5), 24.) * .32 * smoothstep(2., .3, l0); body += E * wet; float o = k * mix(.55, .96, sat(here * 1.4)); c += (1. - a) * o * body; a += (1. - a) * o; if (a > .985) break; }
  return vec4(c, a); }

// ---- bubbles: threads of them on six cylinders, one in the other, that lean as the beer does
struct Bub { vec3 c; float a, up; };
void bead(vec2 q, float r, float px, inout Bub b, vec3 E, vec3 through) { float R_ = max(r, px * .75), d = length(q) / R_; if (d >= 1.) return; float fade = sq(r / R_), rim = smoothstep(.50, .97, d), up = q.y / R_; vec3 c = mix(through * 1.3 + E * .04, E * (.12 + 1.5 * pow(sat(.5 + .5 * up), 3.)) * vec3(1., .74, .42) + through * .35, rim); c += E * 1.8 * smoothstep(.34, .0, length(q / R_ - vec2(-.30, .42))) + E * vec3(1., .72, .36) * .7 * smoothstep(.4, .0, length(q / R_ - vec2(.32, -.46))); float a = mix(.16, 1., rim) * fade * smoothstep(1., .90, d); b.c += (1. - b.a) * a * c; b.a += (1. - b.a) * a; }
void thread(vec3 p, vec3 o, float r, float seed, float px, inout Bub b, vec3 E, vec3 through) {
  float a = atan(p.z, p.x) + uSpin.x * (.4 + .6 * r / RI), n = floor(6.2831853 * r / .0030), u = a / 6.2831853 * n, i = floor(u), h = h21(vec2(mod(i, n), seed)); if (h > uBeer.y) return; vec3 k = h31(mod(i, n) * 7.3 + seed * 31.7); float y0 = FL + (h < uBeer.y * .72 ? 0. : k.x * k.x * .075), y = o.y - y0; if (y < 0.) return;
  float T0 = mix(.11, .42, k.y), v0 = mix(.0085, .021, k.z), tau = log(1. + 17. * y) / (17. * v0), g_ = uSpin.y / T0 - tau / T0 + k.x, f_ = fract(g_) - .5, w_ = h21(vec2(floor(g_), i + seed * 17.)), v = v0 * (1. + 17. * y), dy = (f_ - (w_ - .5) * .55) * T0 * v, rb = mix(.00013, .00034, k.z) * (1. + 9.5 * y) * mix(.62, 1.5, w_ * w_), dx = ((u - i - .5) / n * 6.2831853 * r) - (k.y - .5) * .0011 - (w_ - .5) * .0016 * sat(y / .03) - .00022 * sin(uSpin.y * 9. * v0 / .015 + y * 260. + w_ * 6.); vec2 q = vec2(dx, -dy); if (abs(q.y) > max(rb, px) * 1.2) return; float was = b.a; bead(q, rb, px, b, E, through); if (b.a > was) b.up = v; }
// those that sit on the glass and wait
void cling(vec3 p, float px, inout Bub b, vec3 E, vec3 through) { vec2 g = vec2(atan(p.z, p.x) * RI, p.y) / .0024, i = floor(g); float n = floor(6.2831853 * RI / .0024); vec2 j = vec2(mod(i.x, n), i.y); vec3 k = h31(j.x * 13.7 + j.y * 101.3); if (k.x > .42 + .3 * uSpin.w) return; float life = fract(k.y + uSpin.y * mix(.010, .05, k.z)), r = mix(.00012, .00050, k.z * k.z) * sqrt(life); bead((g - i - .5 - (h22(j) - .5) * .5) * .0024, r, px, b, E, through); }

// ---- the outside is cold
float cells(vec2 m, float s, float keep, inout vec2 slope) { vec2 g = m / s, i = floor(g), d = g - i - .5 - (h22(i + s * 9e3) - .5) * .55; float r = mix(.14, .40, h21(i + 5.)) * step(h21(i + 9.), keep), l = length(d); if (l > r) return 0.; slope += d / r * .95; return smoothstep(r, r * .8, l); }
struct Skin { vec3 n; float fog, white, drop, soot; vec3 of; };
Skin skin(vec3 p, vec3 n, float px) {
  float a = fract(atan(p.z, p.x) / 6.2831853); vec2 m = vec2(a * 6.2831853 * RO, p.y); bool grip = length(p.xz) > RO + .003, foot = !grip && p.y < .0048 && abs(n.y) > .6; /* underneath there is no round about: whatever is laid there by the angle runs into one point */ if (foot) m = p.xz + .31; if (grip) { m = vec2(p.z + .5 + length(p.xy - vec2(.0560, .080)), atan(p.y - .080, p.x - .0560) * .024); a = 0.; } vec3 X = grip ? vec3(0, 0, 1) : foot ? vec3(1, 0, 0) : normalize(vec3(-p.z, 0., p.x)), Y = foot ? vec3(0, 0, 1) : grip ? normalize(vec3(.080 - p.y, p.x - .0560, 0.)) : vec3(0, 1, 0); float body = smoothstep(.004, .0, length(p.xz) - RO), low = p.y - (uBeer.x + level(normalize(p.xz + 1e-6) * RI * .9).y * .6), cold = mix(.22, 1., smoothstep(.016, -.008, low)) * mix(.35, 1., body); vec2 s = vec2(0);
  float fine = seen(px / .0012), l = max(0., log2(px * 1024. / .055)); vec4 fe = textureLod(uFerns, m / .055, l); float grow = fbm(m * 95. + 3.), reach = uSkin.x * (1.18 - p.y / HT * .62) * cold + .42 * (grow - .47) * step(.02, uSkin.x) + .22 * uSkin.x * smoothstep(.118, .140, p.y), k = smoothstep(.40, .92, reach + fe.r * .55 * uSkin.x) * smoothstep(0., .15, uSkin.x);
  float e = 1.5 / 1024.; vec2 fs = vec2(textureLod(uFerns, m / .055 + vec2(e, 0), l).r - fe.r, textureLod(uFerns, m / .055 + vec2(0, e), l).r - fe.r); s += fs * 2.2 * k;
  // breath, and what has run together in it
  float dew = uSkin.y * cold; vec4 w = grip || foot ? vec4(0) : textureLod(uDrops, vec2(a, p.y / .184), max(0., log2(px * 1024. / .29))); float clear = sat(w.a * 1.6 + w.b); vec2 t = vec2(0); float small = cells(m + .0031, .0050, dew * .42, t); if (small < .02) small = cells(m, .0026, dew * .74, t); if (small < .02) small = cells(m + .0007, .0013, dew * .90, t); small *= (1. - k) * fine * (1. - clear); s += t * .85 * fine * (1. - clear) * (1. - k); s += w.rg * 1.15 * w.b * (1. - k * .6);
  Skin o; o.soot = 0.; o.of = vec3(0); float fog = dew * (.30 + .34 * grow) * (1. - clear) * (1. - small); o.fog = sat(k * .92 + fog); o.white = k * (.13 + .62 * fe.r) + fog * .035; o.drop = max(w.b, small);
  // old glass was pressed, not cut: it is a little uneven, and whoever pays little gets the one that has been wiped with a sleeve
  vec2 un = vec2(vnoise(m * 130.) - vnoise(m * 130. + vec2(.7, 0.)), vnoise(m * 130. + 40.) - vnoise(m * 130. + vec2(40., 40.7))); s += un * mix(.028, .012, uSkin.w) * (1. - .88 * uMouth.x); float g = uSkin.z; if (g > .01) {
    // what has settled on it since anybody last washed it: dust all over, grime where a rag does not reach, the hands of those before, and it has run where it was wet
    float cloud = fbm(m * vec2(38., 22.) + 9.), wipe = vnoise(vec2(m.x * 24. + m.y * 60., m.y * 700. + m.x * 160.)), nook = smoothstep(.02, .22, 1. - outer(p + n * .0026) / .0026) + smoothstep(.013, .003, p.y) * .6 + smoothstep(.0045, .0, abs(p.y - HT + .008)) * .35, run = smoothstep(.52, .80, vnoise(vec2(m.x * 260. + fbm(m * 60.) * 3., m.y * 9. + 4.))) * smoothstep(.02, .10, p.y), tide = smoothstep(.0013, .0, abs(p.y - .062 - .0018 * sin(a * 25.) - .001 * cloud)) + smoothstep(.0010, .0, abs(p.y - .091 - .0012 * sin(a * 37.)));
    float touch_ = 0., ridge = 0.; for (int j = 0; j < 5; j++) { vec2 at = vec2(j < 4 ? .036 + .006 * sin(float(j) * 1.3 + .3) : .118, j < 4 ? .040 + .0195 * float(j) : .078), f = (m - at) / (j < 4 ? .0088 : .0108); float tw = j < 4 ? 1.42 + .08 * float(j) : .5; f = vec2(f.x * cos(tw) - f.y * sin(tw), f.x * sin(tw) + f.y * cos(tw)); float l_ = length(f * vec2(1., .70)), on = smoothstep(1., .72, l_ + .25 * (cloud - .5)); if (on > touch_) { touch_ = on; ridge = mix(.55, .5 + .5 * sin(length(f * vec2(1., .8) + vec2(.10, .62)) * 78. + 5. * cloud), seen(px / .00022)); } } touch_ *= grip ? 0. : 1.;
    float big = fbm(m * vec2(17., 13.) + 21.), dust = .045 + .82 * smoothstep(.40, .70, big * .62 + cloud * .38) * (.45 + .55 * wipe) + .16 * smoothstep(.050, .008, p.y + .02 * (cloud - .5)); dust *= .78 + .44 * vnoise(m * 1500.); dust = mix(dust, .03 + .34 * smoothstep(.35, .75, ridge) * smoothstep(.30, .62, cloud + .1), touch_ * .85) * (1. - .75 * run); float grime = sat(nook * (.55 + .8 * cloud) + .55 * tide * smoothstep(.35, .6, cloud) + .16 * run); float wet = 1. - .85 * max(o.drop, clear); dust *= g * wet; grime *= g * mix(wet, 1., .5);
    o.soot = sat(dust + grime * (1. - dust)); o.of = mix(vec3(.50, .425, .32), vec3(.060, .036, .018), sat(grime / max(dust + grime, .001) * 1.15)); o.fog = sat(o.fog + dust * .9 + grime * .5); float cut = vnoise(vec2(m.x * 900. + m.y * 420., m.y * 40. - m.x * 70.)); s += vec2(.05, .02) * smoothstep(.86, .95, cut) * g; }
  float off = 1. - .82 * uMouth.z; o.fog *= off; o.white *= off; s *= 1. - .6 * uMouth.z; o.n = normalize(n - X * s.x - Y * s.y); return o; }

vec2 ringHit(vec3 o, vec3 d, float r) { float a = dot(d.xz, d.xz), b = dot(o.xz, d.xz), c = dot(o.xz, o.xz) - r * r, h = b * b - a * c; if (h < 0.) return vec2(1e3, -1e3); h = sqrt(h); return vec2(-b - h, -b + h) / a; }

// What a ray may meet: 1 the glass from outside (or from where the beer has been), 2 the head from above, 3 the outside of the glass from within, 4 the inner wall from the glass, 5 the same from the beer, 6 the beer's surface from below
void main() {
  bool inside = uBeer.w > .5, open_ = false; float px0 = 2. * length(uRay[1]) / uIn.y, ior = mix(mix(1.50, 1.56, uSkin.w), 1.17, uMouth.z), hit = -1., blur = 0., gone = 0., rise = 0.; vec3 o = uE, d = normalize(vL - uE), T = vec3(1), C = vec3(0), first = vec3(0), mid = world(vec3(0., .09, 0.)), E0 = lightAt(mid, normalize(vec3(0, .35, 0) - way(d)), .55), Eup = lightAt(mid + vec3(0, .05, 0), vec3(0, 1, 0), .4),  amberE = E0 * vec3(.46, .152, .020) / (1. + .35 * lum(E0)), lo = vec3(-.0500, -.001, -.0500), hi = vec3(.0925, .162, .0500); vec2 swim = .021 * vec2(cos(uSpin.x), sin(uSpin.x)); int where = AIR;
  for (int i = 0; i < uHops; i++) {
    int what = 0; float t = 0., stop = 1e3; vec2 c = ringHit(o, d, RI);
    // how far may it go before it is somewhere else for certain
    if (where == AIR) { vec3 a = (lo - o) / d, b = (hi - o) / d, m = min(a, b), n_ = max(a, b); t = max(max(m.x, m.y), max(m.z, 0.)); stop = min(n_.x, min(n_.y, n_.z)); if (t > stop) stop = -1.; }
    else if (where == GLASS) { stop = c.x > 0. ? c.x : 1e3; if (stop < 1e2 && (o.y + d.y * stop < FL || o.y + d.y * stop > HT)) stop = 1e3; if (d.y > 0. && o.y < FL) { float f = (FL - o.y) / d.y; vec3 p = o + d * f; if (length(p.xz) < RI) stop = min(stop, f); } }
    else { stop = c.y; if (d.y < 0.) stop = min(stop, (FL - o.y) / d.y); stop = max(stop, 0.); }
    // and does it meet something on the way
    float step_ = stop * .1; bool over = false; for (int k = 0; k < uSteps; k++) {
      if (t > stop) break; vec3 p = o + d * t;
      if (where == AIR) { float g = glass(p), r = length(p.xz), s = 1.; if (r < RI + .004 && p.y > FL - .001) s = inside ? max(r - RI, dot(p - uE, uUp) - uMouth.y) : max(r - RI, (p.y - topOf(p.xz)) * .62); else if (p.y > HT - .004) s = max(r - RI, .0005); if (min(g, s) < .00008 + px0 * (gone + t) * .3) { what = g < s ? 1 : 2; break; } t += min(g, s); }
      else if (where == GLASS) { float g = -outer(p); if (g < .00006 && k > 0) { what = 3; break; } t += max(g, 0.) * 1.02 + .00002; }
      else { bool up = inside ? dry(p, 0.) > 0. : p.y > level(p.xz).x; if (up) { what = 6; over = true; step_ *= .5; t -= step_; } else if (over) { step_ *= .5; t += step_; } else t += step_; if (step_ < .0001) break; } }
    if (what == 0) { if (where == AIR) { if (i == 0 && !inside) discard; open_ = true; break; } what = where == GLASS ? 4 : 5; t = clamp(stop, 0., .2); }
    if (where == BEER) {
      // through the beer: bubbles on the way, and what it does to light. No filter: a little of the light stays in it, and where it was shaken a cloud of the finest bubbles does
      vec2 sh = uUp.xz / max(uUp.y, .35); vec3 q = o - vec3(sh.x, 0., sh.y) * (o.y - .06), e = vec3(d.x - sh.x * d.y, d.y, d.z - sh.y * d.y), dark = vec3(10., 31., 78.); Bub b = Bub(vec3(0), 0., 0.);
      for (int k = 0; k < (inside ? 0 : uShells); k++) { int j = k * 2 < uShells ? k : uShells - 1 - k; float r = RI * (j == 0 ? .955 : j == 1 ? .85 : j == 2 ? .70 : j == 3 ? .53 : j == 4 ? .34 : .16); vec2 h = ringHit(q, e, r); float s = k * 2 < uShells ? h.x : h.y; if (h.x > 1e2 || s <= 0. || s >= t || b.a > .97) continue; vec3 dim = exp(-s * dark); Bub f = Bub(vec3(0), 0., 0.); thread(q + e * s, o + d * s, r, float(j) + 1., px0 * (gone + s), f, E0, amberE * .30); b.c += (1. - b.a) * f.c * dim; b.a += (1. - b.a) * f.a; if (f.up > 0. && b.up == 0. && f.a > .3) b.up = f.up; }
      C += T * b.c; T *= 1. - b.a; if (b.up > 0. && rise == 0.) rise = b.up;
      vec3 pass_ = exp(-t * dark); float haze = 1. - exp(-t * 7.5), cloud = uSpin.w * smoothstep(.055, .0, uBeer.x - (o.y + d.y * t * .5)) * .55 * (1. - exp(-t * 40.)); float mid_ = o.y + d.y * t * .5, lamp = .40 + .50 * smoothstep(.034, .0, uBeer.x - mid_) + .60 * smoothstep(.040, .0, mid_ - FL); if (inside) lamp = .62 + 1.1 * exp(dry(o + d * t * .5, 0.) * 70.); /* the head throws light back into it, and the thick bottom gathers some */ C += T * (amberE * lamp * haze * sqrt(pass_) + E0 * vec3(.80, .52, .20) * cloud * .55); T *= pass_ * (1. - .30 * haze) * (1. - .5 * cloud); blur += 6.2 * (1. - exp(-t * 22.)) + cloud * 2.; /* and what stands behind it is only light by now */ }
    if (where == GLASS) T *= exp(-min(t, stop) * mix(vec3(2.2, 1.2, 1.9), vec3(11., 5.5, 9.5), uSkin.z) * (1. - .85 * uSkin.w));
    o += d * t; gone += t; if (hit < 0.) { hit = gone; first = o; } float px = max(px0 * gone, uMouth.x * .0011 * smoothstep(.25, .0, gone)); // what is that close no eye gets sharp
    // what is there
    vec3 n; if (what == 4 || what == 5) { for (int k = 0; k < 2; k++) { n = holeSlope(o); float s = hole(o), v = dot(n, d); o -= d * s / (abs(v) < .2 ? .2 * (v < 0. ? -1. : 1.) : v); } n = holeSlope(o); } else if (inside && (what == 2 || what == 6)) n = normalize(uUp + .09 * vec3(vnoise(o.xy * 170. + uSpin.y * 2.) - .5, 0., vnoise(o.yx * 150. - uSpin.y * 1.7) - .5)); else if (what == 2 || what == 6) n = topSlope(o.xz, 1.); else n = SLOPE(glass, o, .00035);
    vec3 N = what == 3 || what == 5 || what == 6 ? -n : n; if (dot(N, d) > -.02) N = normalize(N - d * (dot(N, d) + .04)); /* N: towards where the ray comes from */ float side = what == 3 || what == 6 ? -1. : 1.; n = N * side; /* n: out of the glass, up from the beer */
    vec2 l = level(o.xz); float top = l.x + l.y, in_ = hole(o), alpha = atan(o.z, o.x); vec3 X = normalize(vec3(-o.z, 0., o.x) + vec3(1e-6, 0., 0.)), Y = abs(N.y) > .7 ? normalize(vec3(o.x, 0., o.z) + vec3(1e-6)) : vec3(0, 1, 0);
        // foam: how much of it, how high over the beer, and in what light
    float dense = 0., above = .02, thick = 0.; vec2 at = vec2(alpha * RI, o.y), lace = vec2(0); bool sole = abs(n.y) > .5 && in_ > -.0015 && o.y < FL + .008; if (sole) { at = o.xz + .1; X = vec3(1, 0, 0); Y = vec3(0, 0, 1); } /* the bottom has no round about */ bool above_ = dry(o, l.x) > 0.; vec3 Ef = mix(E0, Eup, .4);
    if (what == 2 && !inside) { dense = sat(l.y / .0035); above = l.y; at = o.xz + swim; X = vec3(1, 0, 0); Y = vec3(0, 0, 1); Ef = mix(E0, Eup, .75) * (.86 + .28 * textureLod(uFroth, o.xz / .06, 3.).a); thick = step(.004, l.y); }
    if (what == 6 && !inside) { dense = sat(l.y / .003); above = .0004; at = o.xz + swim; X = vec3(1, 0, 0); Y = vec3(0, 0, 1); Ef = mix(E0, Eup, .3) * vec3(1., .70, .36); thick = step(.003, l.y); }
    if ((what == 4 && above_) || (what == 1 && in_ < .0012 && o.y > FL - .001)) { float round_ = alpha / 6.2831853; lace = textureLod(uLace, vec2(round_, max(o.y, FL + .002) / HT), 0.).rg; if (sole) { vec2 all = vec2(0); for (int j = 0; j < 6; j++) all += textureLod(uLace, vec2(float(j) / 6. + .04, (FL + .003) / HT), 0.).rg / 6.; lace = mix(all, lace, smoothstep(.86, 1.02, length(o.xz) / RI)); lace.x *= smoothstep(.40, .62, fbm(o.xz * 120. + 7.) + .20 * smoothstep(.020, .036, length(o.xz)) - .06); /* it lies there in islands */ } dense = lace.x * (.96 - .30 * uMouth.x); }
    if (inside && what == 2) { vec3 A = normalize(cross(uUp, vec3(0, 1, 0)) + vec3(1e-5, 0, 0)), B = cross(A, uUp); at = vec2(dot(o, A), dot(o, B)) + swim * .3; X = A; Y = B; float rim = -in_ + .0022 * (fbm(at * 210.) - .5) * 2.; dense = max(smoothstep(.0068, .0008, rim), .80 * smoothstep(.57, .70, fbm(at * 85. + 3.)) * smoothstep(.0, .4, uBeer.z / .02)); above = .003; Ef = mix(E0, Eup, .75); } // what is left of the head swims along the wall
    if (what == 4 && !inside && o.y > l.x && o.y < top) { above = o.y - l.x; float there = smoothstep(-.0002, .0016, above + (textureLod(uFroth, at / .05, 2.).a - .5) * .0022); dense = max(there * sat(l.y / .002), dense * step(.5, there)); thick = step(.9, there) * step(.003, l.y); Ef = mix(E0, Eup, .30 * smoothstep(0., .02, above)) * mix(vec3(1., .78, .48), vec3(1), smoothstep(0., .0075, above)); }
    if (dense > .02) { vec4 q = foam(N, -d, at, X, Y, dense, above, Ef, px); q *= mix(1., smoothstep(.03, .10, gone) * .85, uMouth.x); C += T * q.rgb; T *= 1. - q.a; if (thick > .5) { C += T * Ef * vec3(.86, .74, .54) * .8; T = vec3(0); break; } }
    if (what == 5 || (what == 4 && !above_)) { Bub b = Bub(vec3(0), 0., 0.); cling(o, px, b, E0, amberE * .33); C += T * b.c; T *= 1. - b.a; }
    // the skin of the glass
    Skin s = Skin(n, 0., 0., 0., 0., vec3(0)); if ((what == 1 || what == 3) && in_ > .0022) { s = skin(o, n, px); }
    else if (lace.y > 0.) { s.n = normalize(n + X * (vnoise(vec2(alpha * 26., o.y * 420.)) - .5) * .10 * lace.y * (1. - .72 * uMouth.x) * step(abs(N.y), .5)); T *= mix(vec3(1), vec3(.96, .84, .62), lace.y * .30 * step(abs(N.y), .5)); blur += uSkin.z * .5; }
    vec3 P = world(o), V = -way(d), M = way(s.n * side); if (s.white > .002) { vec3 E = lightAt(P, M, what == 3 ? .8 : .55); C += T * E * s.white * vec3(.90, .94, 1.); T *= 1. - s.white * .62; } if (s.soot > .002) { C += T * lightAt(P, M, .75) * s.of * s.soot; T *= 1. - s.soot * mix(.86, .66, uMouth.x); }
    bool wall = what == 4 && !above_, front = what == 1 || what == 2 || (what == 4 && !wall); if (what == 5) wall = true; blur += s.fog * 2.9;
    if (front) { float f0 = what == 2 ? .02 : mix(.042, .062, uSkin.w), F = f0 + (1. - f0) * pow(1. - sat(dot(M, V)), 5.); F *= 1. - .62 * uMouth.z; C += T * gleamAt(P, M, V, vec3(f0), what == 1 ? mix(.045, .55, sat(s.fog * .8)) : .06) * (what == 4 ? .6 : 1. - .25 * s.fog) * (1. - .72 * uMouth.z); T *= 1. - F * (1. - .5 * s.fog); if (s.drop > .1) { float up = dot(s.n - n, uUp); C += T * s.drop * (Eup * .55 * smoothstep(.45, .85, up) + (E0 * .5 + amberE) * .34 * smoothstep(-.05, -.75, up)); T *= 1. - .34 * s.drop * smoothstep(.05, .5, up); } }
    // and on, bent
    float eta = what == 1 ? 1. / ior : what == 2 ? 1. / 1.34 : what == 3 ? ior : what == 4 ? (wall ? ior / 1.34 : ior) : what == 5 ? 1.34 / ior : 1.34; vec3 e = refract(d, s.n * side, eta); bool back = dot(e, e) < .5; if (back) e = reflect(d, s.n * side); d = e; float off = .0003 + (what == 1 || what == 3 ? px * .5 : 0.); o += N * (back ? off : -off); if (!back) where = what == 1 ? GLASS : what == 2 ? BEER : what == 3 ? AIR : what == 4 ? (wall ? BEER : AIR) : what == 5 ? GLASS : AIR;
    if (max(T.r, max(T.g, T.b)) < .004) break;
  }
  if (max(T.r, T.g) > .004) C += T * (open_ ? behind(world(o), way(d), blur) : around(world(o), way(d), 2.5 + blur));
  oColour = vec4(max(C, 0.) * uLift, 1.);
  // at the mouth the lens looks through it and not at it: it is taken for something as far away as what one looks at
  { vec4 now = uVP * uMug * vec4(first, 1.), was = uWas * uMugWas * vec4(first - uUp * rise * uSpin.z, 1.); oMove = (now.xy / now.w - uJit.xy - was.xy / was.w) * .5; vec3 q = world(first) - uEye; float far = mix(dot(q, uFwd), 1.78, smoothstep(.25, .85, uMouth.x)); vec4 c = uVP * vec4(uEye + uFwd * far, 1.); gl_FragDepth = c.z / c.w * .5 + .5; if (inside) oMove = vec2(0); }
  sealed = uvec4(packHalf2x16(min(oColour.rg, vec2(6e4))), packHalf2x16(vec2(min(oColour.b, 6e4), 0.)), packHalf2x16(oMove), 1u);
}`;
const UNSEAL = `precision highp float; layout(location = 0) out vec4 o0; layout(location = 1) out vec4 o1; uniform highp usampler2D t; void main() { uvec4 a = texelFetch(t, ivec2(gl_FragCoord.xy), 0); if (a.w == 0u) discard; o0 = vec4(unpackHalf2x16(a.x), unpackHalf2x16(a.y).x, 1.); o1 = vec4(unpackHalf2x16(a.z), 0., 0.); }`;
const MUG = FRAGMENT + TUBE.replace('float lit(vec2 w)', 'float lit(vec2 w, vec2 d)').replace('d = max(fwidth(q), vec2(1e-4)), ', '') + TRACE;
// what it does to the bar it stands on: a shade where it touches, and light that has been through the beer
const FOOT_V = `precision highp float; in vec3 position; uniform mat4 uVP; uniform vec4 uAt; out vec2 at; void main() { at = position.xy; vec4 w = uVP * vec4(uAt.xyz + vec3(position.x, .0006, -position.y) * uAt.w, 1.); w.z -= .00004 * w.w; gl_Position = w; }`;
const FOOT = `${COMMON} layout(location = 0) out vec4 o0; layout(location = 1) out vec4 still; in vec2 at; uniform vec4 uFoot; uniform vec3 uLampC; void main() { float r = length(at); float shade = .80 * smoothstep(.56, .30, r) + .28 * smoothstep(1., .35, r); vec2 q = (at - vec2(.34, .12)) * vec2(1., 1.5); float l = exp(-dot(q, q) * 7.) * smoothstep(.36, .46, r), rim = smoothstep(.05, .0, abs(length(at - vec2(.22, .08)) - .44)) * smoothstep(0., .5, at.x); vec3 c = uLampC * vec3(1., .42, .07) * (l * .055 + rim * .05) * uFoot.y; float wet = smoothstep(.035, .0, abs(r - .47)) * uFoot.z; o0 = vec4(c * uFoot.x + wet * uLampC * .006 * uFoot.x, shade * uFoot.x); still = vec4(0); }`;
export const sources = () => [FROTH, UNSEAL, [VERTEX, MUG], [FOOT_V, FOOT]];

export class Mug {
  constructor(R, S) {
    this.R = R; this.S = S; this.on = false; this.brew = new Brew(); this.m = new T.Matrix4(); this.was = new T.Matrix4(); this.back = new T.Matrix4(); this.scene = new T.Scene(); this.core = new T.Scene(); this.over = new T.Scene(); /* what lies under it, the mug, and what falls into it */ for (const s of [this.scene, this.core, this.over]) s.matrixWorldAutoUpdate = false; this.open = shader(UNSEAL, {t: {value: null}}); this.time = 0;
    this.froth = target(1024, 1024, {type: T.UnsignedByteType, wrapS: T.RepeatWrapping, wrapT: T.RepeatWrapping, minFilter: T.LinearMipmapLinearFilter, generateMipmaps: true, anisotropy: 8}); pass(R, shader(FROTH, {}), this.froth); this.dew = new Water(R, 420);
    const n = this.brew.N, tex = (d, w, h, type, o) => { const t = new T.DataTexture(d, w, h, T.RGBAFormat, type); t.minFilter = t.magFilter = T.LinearFilter; Object.assign(t, o); t.needsUpdate = true; return t; }; this.top = tex(this.brew.pic, n, n, T.HalfFloatType, {}); this.film = tex(this.brew.lace, WA, WH, T.UnsignedByteType, {wrapS: T.RepeatWrapping});
    const v = x => ({value: x}), V4 = T.Vector4, V3 = T.Vector3, L = light(S); this.u = {...L, ...S.screenU, uRay: S.U.uRay, uMug: v(this.m), uMugWas: v(this.was), uE: v(new V3()), uUp: v(new V3(0, 1, 0)), uFwd: v(new V3()), uGameC: v(new V3()), uBeer: v(new V4()), uSkin: v(new V4()), uSpin: v(new V4()), uMouth: v(new V4(0, -1, 0, 0)), uIn: v(new T.Vector2(1, 1)), uSteps: v(44), uDeep: v(4), uHops: v(9), uShells: v(12), uHull: v(1), uBack: v(null), uSoft: v(null), uLow: v(null), uBrew: v(this.top), uLace: v(this.film), uDrops: this.dew.out, uFerns: S.U.uFerns, uFroth: v(this.froth.texture)};
    const make = o => new T.RawShaderMaterial({glslVersion: T.GLSL3, vertexShader: VERTEX, fragmentShader: MUG, uniforms: this.u, side: T.BackSide, blending: T.NoBlending, ...o}); this.body = put(S, this.core, crate(.146, .172, .102), make({}), 2); this.wide = put(S, this.core, this.body.geometry, make({depthFunc: T.AlwaysDepth}), 3); this.wide.visible = false;
    this.foot = {uAt: v(new V4(0, 0, 0, .11)), uFoot: v(new V4(0, 1, 0, 0)), uVP: S.U.uVP, uLampC: S.U.uLampC}; this.shade = put(S, this.scene, new T.PlaneGeometry(2, 2), new T.RawShaderMaterial({glslVersion: T.GLSL3, vertexShader: FOOT_V, fragmentShader: FOOT, uniforms: this.foot, ...AIRY}), 1);
  }
  // drawn once, where nobody sees it, so that nothing waits for it later
  proof(F, eye) { const at = eye.at; this.m.makeTranslation(at.x, at.y - 9, at.z); this.was.copy(this.m); this.soak(); const all = [...this.scene.children, ...this.over.children], seen = all.map(m => m.visible); for (const m of all) { m.visible = true; if (m.geometry.instanceCount === 0) m.geometry.instanceCount = 1; } this.draw(F, eye, true); all.forEach((m, i) => { m.visible = seen[i]; }); this.dew.step(1 / 60, 0); }
  setTier(t) { this.u.uSteps.value = [22, 26, 32, 40, 48, 56][t]; this.u.uDeep.value = [2, 2, 3, 4, 5, 6][t]; this.u.uHops.value = [6, 6, 7, 8, 9, 10][t]; this.u.uShells.value = [4, 4, 8, 10, 12, 12][t]; }
  // m: where it is. inside: the eye looks out of it
  pose(m) { this.m.copy(m); }
  soak() { this.brew.paint(); this.top.needsUpdate = this.film.needsUpdate = true; }
  bounds(eye, W, H) { const p = new T.Vector4(); let a = 1, b = 1, c = -1, d = -1; for (let i = 0; i < 8; i++) { p.set(i & 1 ? .095 : -.055, i & 2 ? .165 : -.01, i & 4 ? .055 : -.055, 1).applyMatrix4(this.m).applyMatrix4(eye.vp); const x = p.x / p.w, y = p.y / p.w; a = Math.min(a, x); b = Math.min(b, y); c = Math.max(c, x); d = Math.max(d, y); } const mx = (c - a) * .8, my = (d - b) * .8, X = Math.max(0, Math.floor((a - mx + 1) / 2 * W)), Y = Math.max(0, Math.floor((b - my + 1) / 2 * H)); return [X, Y, Math.max(1, Math.min(W, Math.ceil((c + mx + 1) / 2 * W)) - X), Math.max(1, Math.min(H, Math.ceil((d + my + 1) / 2 * H)) - Y)]; }
  // over the finished room, before the lens
  draw(F, eye, proof) {
    // what is behind it, sharp and out of focus. As long as it only stands there, what is left from the last picture will do for most of it
    const {R, u, S} = this, inside = u.uBeer.value.w > .5, far = !this.near && this.soft && !proof, M = F.M; if (far) { const b = this.bounds(eye, M.width, M.height); M.scissorTest = true; M.scissor.set(...b); } F.copy.uniforms.t.value = F.L.texture; pass(R, F.copy, M); if (far) { M.scissorTest = false; M.scissor.set(0, 0, M.width, M.height); } this.turn = (this.turn || 0) + 1;
    const q = F.shrink.uniforms, step = (from, to) => { q.t.value = from.texture; q.px.value.set(1 / from.width, 1 / from.height); q.first.value = 0; pass(R, F.shrink, to); }; if (!far) { step(F.M, F.chain[0]); step(F.chain[0], F.chain[1]); } if (!this.soft || this.soft.width !== F.chain[1].width || this.soft.height !== F.chain[1].height) { this.soft?.dispose(); this.soft = target(F.chain[1].width, F.chain[1].height, {minFilter: T.LinearMipmapLinearFilter, generateMipmaps: true}); } if (!far || this.turn % 8 === 0) { F.copy.uniforms.t.value = F.chain[1].texture; pass(R, F.copy, this.soft); }
    u.uBack.value = F.M.texture; u.uSoft.value = this.soft.texture; u.uLow.value = F.lowT.texture; u.uIn.value.set(F.w, F.h); u.uFwd.value.setFromMatrixColumn(eye.look, 2).negate(); this.back.copy(this.m).invert(); u.uE.value.copy(eye.at).applyMatrix4(this.back); u.uUp.value.set(0, 1, 0).transformDirection(this.back); u.uHull.value = inside ? 6 : 1; this.body.visible = !inside || !!proof; this.wide.visible = inside || !!proof; this.shade.visible = this.foot.uFoot.value.x > .01 && eye.at.y > this.foot.uAt.value.y || !!proof;
    this.body.material.depthFunc = u.uMouth.value.x > .01 ? T.AlwaysDepth : LESS; R.setRenderTarget(F.Z); R.render(this.scene, F.empty);
    // the pixels of the scene have been opened by now, and what they were packed in is free until the next picture
    const P = F.P, Z = F.Z, some = far ? this.bounds(eye, P.width, P.height) : null; if (some) for (const t of [P, Z]) { t.scissorTest = true; t.scissor.set(...some); } R.setRenderTarget(P); R.setClearColor(0, 0); R.clear(true, false, false); R.render(this.core, F.empty); this.open.uniforms.t.value = P.texture; pass(R, this.open, Z); if (some) for (const t of [P, Z]) { t.scissorTest = false; t.scissor.set(0, 0, t.width, t.height); }
    R.setRenderTarget(Z); R.render(this.over, F.empty); pass(R, F.low, F.lowT); this.was.copy(this.m);
  }
}

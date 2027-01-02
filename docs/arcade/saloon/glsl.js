// The physics that every shader shares, then the one material the whole building is made of.
export const FULL = `precision highp float; in vec3 position; out vec2 uv; void main() { uv = position.xy * .5 + .5; gl_Position = vec4(position.xy, 0., 1.); }`;

import {lean} from './phones.js';
export const COMMON = `
precision highp float; precision highp int; precision highp sampler2D; precision highp sampler2DArray; precision highp sampler3D; precision highp samplerCube;
#define PI 3.14159265
#define sat(x) clamp(x, 0., 1.)
float sq(float x) { return x * x; }
float lum(vec3 c) { return dot(c, vec3(.2126, .7152, .0722)); }
float ign(vec2 p, float f) { p += 5.588238 * mod(f, 64.); return fract(52.9829189 * fract(dot(p, vec2(.06711056, .00583715)))); }
float h11(float p) { p = fract(p * .1031); p *= p + 33.33; p *= p + p; return fract(p); }
float h21(vec2 p) { vec3 q = fract(p.xyx * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec2 h22(vec2 p) { vec3 q = fract(p.xyx * vec3(.1031, .1030, .0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
vec3 h31(float p) { vec3 q = fract(vec3(p) * vec3(.1031, .1030, .0973)); q += dot(q, q.yzx + 33.33); return fract((q.xxy + q.yzz) * q.zyx); }
float vnoise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float s = 0., a = .5; for (int i = 0; i < 4; i++) { s += a * vnoise(p); p = p * 2.03 + 17.1; a *= .5; } return s; }
float seen(float w) { return 1. - smoothstep(.30, 1.05, w); } // how much of a pattern is left when w of its cells share one pixel
vec2 fbmw(vec2 p, float w) { float s = 0., a = .5, lost = 0.; for (int i = 0; i < 4; i++) { float k = seen(w); s += a * mix(.5, vnoise(p), k); lost += sq(a * (1. - k) * .21); p = p * 2.03 + 17.1; a *= .5; w *= 2.03; } return vec2(s, lost); } // the same clouds, without what is too fine to draw; and how much that was
float noise3(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f); vec2 k = vec2(37., 17.) ; float a = vnoise(p.xy + i.z * k), b = vnoise(p.xy + (i.z + 1.) * k); return mix(a, b, f.z); }
vec2 oct(vec3 n) { n /= abs(n.x) + abs(n.y) + abs(n.z); return n.z >= 0. ? n.xy : (1. - abs(n.yx)) * vec2(n.x < 0. ? -1. : 1., n.y < 0. ? -1. : 1.); }
vec3 unoct(vec2 e) { vec3 n = vec3(e, 1. - abs(e.x) - abs(e.y)); if (n.z < 0.) n.xy = (1. - abs(n.yx)) * vec2(n.x < 0. ? -1. : 1., n.y < 0. ? -1. : 1.); return normalize(n); }
vec2 vogel(int i, int n, float r) { float a = 2.39996323 * float(i) + r * 6.2831853; return sqrt((float(i) + .5) / float(n)) * vec2(cos(a), sin(a)); }
vec3 unlog(vec3 c) { return exp2(c * 14. - 8.) - .0039; }
vec2 equi(vec3 d, float turn) { return vec2(atan(d.x, -d.z) / 6.2831853 + .5 + turn, .5 - asin(clamp(d.y, -1., 1.)) / PI); }
float ggx(float nh, float a) { float d = (nh * a - nh) * nh + 1.; return a / (PI * d * d); }
float smith(float nv, float nl, float a) { return .5 / (nl * sqrt(nv * nv * (1. - a) + a) + nv * sqrt(nl * nl * (1. - a) + a) + 1e-5); }
vec3 envBrdf(vec3 f0, float r, float nv) { vec4 c = r * vec4(-1, -.0275, -.572, .022) + vec4(1, .0425, 1.04, -.04); float a = min(c.x * c.x, exp2(-9.28 * nv)) * c.x + c.y; vec2 ab = vec2(-1.04, 1.04) * a + c.zw; return f0 * ab.x + ab.y; }
`;

// Soft sunlight: look for what stands in the way first, then blur by how far away it is.
export const SHADOW = `
struct Sun { mat4 m; vec4 size; vec3 dir; vec2 k; }; // size: metres in one point of the map, on a phone; metres of depth, softness, on. k: map widths per metre
// A phone keeps no earlier picture that would even out a handful of guesses, and its map is coarse. So it weighs the sixteen points round it, always the same way: no grain, no steps
float smooth_(sampler2D map, vec2 u, float z) {
  vec2 n = vec2(textureSize(map, 0)), p = u * n - .5, i = floor(p), f = p - i, g = 1. - f; vec2 w[4] = vec2[4](g * g * g / 6., (4. - 6. * f * f + 3. * f * f * f) / 6., (4. - 6. * g * g + 3. * g * g * g) / 6., f * f * f / 6.); float lit = 0.;
  for (int y = 0; y < 4; y++) for (int x = 0; x < 4; x++) lit += w[x].x * w[y].y * step(z, texelFetch(map, clamp(ivec2(i) + ivec2(x, y) - 1, ivec2(0), ivec2(n) - 1), 0).r); return lit;
}
float sunlit(sampler2D map, Sun s, vec3 p, vec3 n, float turn, int taps) {
  if (s.size.w < .5) return 0.;
  if (s.size.x > 0. && taps > 1) { vec4 q = s.m * vec4(p + n * s.size.x * 1.1, 1.); vec3 c = q.xyz * .5 + .5; if (any(lessThan(c, vec3(.001))) || any(greaterThan(c, vec3(.999)))) return 1.; return smooth_(map, c.xy, c.z - .010 / s.size.y); }
  vec4 q = s.m * vec4(p + n * .012, 1.); vec3 c = q.xyz * .5 + .5; if (any(lessThan(c, vec3(.001))) || any(greaterThan(c, vec3(.999)))) return 1.;
  float bias = .006 / s.size.y, sum = 0., k = 0., reach = .035 * s.size.z; int look = taps > 8 ? 8 : 4;
  for (int i = 0; i < look; i++) { float d = textureLod(map, c.xy + vogel(i, look, turn) * reach * s.k, 0.).r; if (d < c.z - bias) { sum += d; k++; } }
  if (k < .5) return 1.;
  float r = clamp((c.z - sum / k) * s.size.y * .0085 * s.size.z, .0035, .10), lit = 0.;
  for (int i = 0; i < taps; i++) lit += step(c.z - bias, textureLod(map, c.xy + vogel(i, taps, turn + .37) * r * s.k, 0.).r);
  return lit / float(taps);
}
float sunray(sampler2D map, Sun s, vec3 p) { if (s.size.w < .5) return 0.; vec4 q = s.m * vec4(p, 1.); vec3 c = q.xyz * .5 + .5; return any(lessThan(c, vec3(0))) || any(greaterThan(c, vec3(1))) ? 1. : step(c.z, textureLod(map, c.xy, 0.).r); }
`;

// Everything the film needs to know of a point fits one pixel of 128 bits: colour, slope, roughness, shine
// and movement. (Three pictures at once would be simpler, but Windows then builds every shader a second time.)
// A phone asks for none of that: it only wants the colour, and whether it is a pane, in a quarter of the room. The colour is squeezed to between nought and one as the
// eye would do it, so that the mean of a few points at an edge looks like the mean, even where one of them is a lamp. back() undoes it. hem: how much of a point what is cut out by a shader covers (cards.js).
export const SEAL = lean ? `vec4 o0, o1, o2; float hem = 1.; layout(location = 0) out vec4 sealed; void seal() { vec3 c = clamp(o0.rgb, 0., 6e4); sealed = vec4(sqrt(c / (c + .5)), o1.w < 0. ? 0. : hem); }` : `vec4 o0, o1, o2; layout(location = 0) out highp uvec4 sealed;
void seal() { uint r = uint(clamp(o1.z, 0., 1.) * 255. + .5), s = o1.w < 0. ? 0u : 1u + uint(sqrt(clamp(o1.w, 0., 1.)) * 254. + .5); vec3 c = min(o0.rgb, vec3(6e4)); sealed = uvec4(packHalf2x16(c.rg), packHalf2x16(vec2(c.b, 0)) & 0xffffu | r << 16 | s << 24, packSnorm2x16(o1.xy), packHalf2x16(o2.xy)); }`;
export const BACK = lean ? `vec3 back(vec3 c) { c *= c; return .5 * c / max(1. - c, .001); }` : `vec3 back(vec3 c) { return c; }`;
export const OPEN = lean ? `uniform highp sampler2D t; ${BACK} vec3 colourOf(vec4 a) { return back(a.rgb); }` : `uniform highp usampler2D t; vec3 colourOf(uvec4 a) { return vec3(unpackHalf2x16(a.x), unpackHalf2x16(a.y).x); }`;

// Lying snow. aD: how much of it there is at this point when all of it is there (stage.js)
export const LYING = `#ifdef PACKED
in float aD; float lie(vec2 q) { vec2 i = floor(q), f = fract(q); f = f * f * (3. - 2. * f); vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1, 0), vec2(127.1, 311.7)), dot(i + vec2(0, 1), vec2(127.1, 311.7)), dot(i + 1., vec2(127.1, 311.7)))) * 43758.5453); return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y); }
#endif
`, PACKING = `#ifdef PACKED
  float own = 1. - (1. - uDeepSnow) * (1.06 + 1.1 * lie(p.xz * 2.7 + p.y * 3.)); if (uDeepSnow > 1.) own = 1. + (uDeepSnow - 1.) * (.6 + .8 * lie(p.xz * 1.9 + 7.)); own = max(own, -.12); p.y -= (1. - own) * aD; // the first of it lies in patches, and so does the last
`;
export const VERTEX = `
precision highp float; precision highp int;
in vec4 aP; in vec2 aN, aU;
#ifdef CORNER
in vec4 aC0, aC1, aC2;
#ifdef INSIDE
in vec4 aC3, aC4; uniform highp sampler2D uLit;
#endif
uniform vec3 uGain[5]; uniform float uPeak[5]; out vec3 vLight;
#else
in vec2 aL; out vec2 vL;
#endif
uniform vec4 uBox; uniform mat4 modelMatrix, uVP, uWas, uMoved;
#ifdef KEYS
uniform highp sampler2D uKeys; uniform vec2 uKey; out vec4 vKey; // how bright, and where on the key: across, along, up
#endif
#if defined(SNOWY) || defined(PACKED)
uniform float uDeepSnow;
#endif
${LYING}#ifdef PAPER
in vec4 aO; out float vPart; // where it was a frame ago; which piece of it
#endif
#ifdef HELD
out vec3 vL;
#endif
out vec3 vP, vN; out vec2 vU; out vec4 vNow, vOld; flat out int vM; out vec2 vTint; // tint, wear
vec3 unoct(vec2 e) { vec3 n = vec3(e, 1. - abs(e.x) - abs(e.y)); if (n.z < 0.) n.xy = (1. - abs(n.yx)) * vec2(n.x < 0. ? -1. : 1., n.y < 0. ? -1. : 1.); return normalize(n); }
void main() {
  vec4 p = vec4(aP.xyz * uBox.w + uBox.xyz, 1.), p0 = p; vec3 n0 = unoct(aN);
#ifdef KEYS
  { float i = floor(p.x / uKey.x - uKey.y); vec3 k = texelFetch(uKeys, ivec2(clamp(int(i), 0, 63), int(uKey.y * 2.)), 0).rgb; vKey = vec4(k.z, fract(p.x / uKey.x - uKey.y), p.z, p.y); p0.y -= sin(k.y) * p.z; p.yz = vec2(p.y - sin(k.x) * p.z, p.z); n0 = normalize(n0 + vec3(0., 0., k.x * n0.y)); }
#endif
#ifdef SNOWY
  p.y -= SNOWY; p0 = p; // it is buried
#endif
${PACKING}  n0 = normalize(n0 * vec3(max(own, .05), 1., max(own, .05))); p0 = p;
#endif
#ifdef PAPER
  p0.xyz = aO.xyz; vPart = aO.w;
#endif
#ifdef HELD
  vL = p.xyz;
#endif
  vec4 w = modelMatrix * p;
  vP = w.xyz; vN = mat3(modelMatrix) * n0; vU = aU * 16.;
  int k = int(aP.w + .5); vTint = vec2(float(k >> 10) / 31., float((k >> 6) & 15) / 15.); vM = k & 63;
#ifdef CORNER
  vLight = aC0.rgb * aC0.rgb * uPeak[0] * uGain[0] + aC1.rgb * aC1.rgb * uPeak[1] * uGain[1] + aC2.rgb * aC2.rgb * uPeak[2] * uGain[2];
#ifdef INSIDE
  vLight += aC3.rgb * aC3.rgb * uPeak[3] * uGain[3] * texelFetch(uLit, ivec2(0), 0).r + aC4.rgb * aC4.rgb * uPeak[4] * uGain[4];
#endif
#else
  vL = aL;
#endif
  gl_Position = uVP * w; vNow = gl_Position; vOld = uWas * (uMoved * p0);
}`;

// The burning line of the poster (burn.js): when it arrives, how long the black skin hangs on after it, which piece this is.
export const SHEET = [41, 55], LINE_AT = `vec3 lineAt(vec2 st) { vec2 p = clamp(st, 0., 1.) * vec2(${SHEET[0] - 1}., ${SHEET[1] - 1}.), i = min(floor(p), vec2(${SHEET[0] - 2}., ${SHEET[1] - 2}.)), f = p - i; ivec2 a = ivec2(i); return mix(mix(texelFetch(uLine, a, 0).rgb, texelFetch(uLine, a + ivec2(1, 0), 0).rgb, f.x), mix(texelFetch(uLine, a + ivec2(0, 1), 0).rgb, texelFetch(uLine, a + 1, 0).rgb, f.x), f.y); }`;

// The light by which one looks at what one holds: a tall window behind the left shoulder. This is how it mirrors in a gloss.
export const PANES = `const vec3 HELDBY = vec3(-.5015, .6219, .6018), DAY = vec3(1.03, 1.12, 1.16); // daylight, so that grey is grey in a room full of lamps
float panes(vec3 r) { float d = dot(r, HELDBY); vec3 X = normalize(vec3(HELDBY.z, 0., -HELDBY.x)), Y = cross(HELDBY, X); vec2 q = vec2(dot(r, X), dot(r, Y)) / max(d, .05), f = min(fwidth(q), vec2(.6)) + .025; vec2 a = smoothstep(vec2(.36, .52) + f, vec2(.36, .52) - f, abs(q)) * smoothstep(vec2(.02) - f * .5, vec2(.02) + f, abs(q)); return d > .05 ? a.x * a.y : 0.; }
`;
export const FRAGMENT = `${COMMON}${SHADOW}
in vec3 vP, vN; in vec2 vU; in vec4 vNow, vOld; flat in int vM; in vec2 vTint;
#ifdef CORNER
in vec3 vLight;
#else
in vec2 vL; uniform sampler2DArray uLight, uWay; uniform vec3 uGain[5];
#endif
uniform sampler2DArray uColour, uDetail; uniform sampler2D uTable, uShadow, uRipple; uniform samplerCube uEnv; uniform float uSplit;
// The scans of a phone share their room out as the eye does: how bright a point is lies beside its slope in uDetail, and only its tint and its
// height in uColour, half as wide. d: what uDetail has there, c: what uColour has
vec3 whole(vec4 d, vec4 c) { if (uSplit < .5) return c.rgb; vec2 k = c.xy - .502; float t = d.a - k.y; return max(vec3(t + k.x, d.a + k.y, t - k.x), 0.); }
vec3 scan(vec3 p, vec2 x, vec2 y) { return whole(uSplit < .5 ? vec4(0) : textureGrad(uDetail, p, x, y), textureGrad(uColour, p, x, y)); }
uniform Sun uSun; uniform vec3 uSunC, uEye; uniform vec4 uLamp[4]; uniform vec3 uLampC; uniform vec4 uJit; // jitter xy, frame, time
uniform vec3 uRoomA, uRoomB, uProbe; uniform vec4 uWeather; // wet, snow, dust, capture
#ifdef PAPER
uniform vec4 uPaper; // how far from the wall, light of the room, light of the lamps, how long it has been burning
in float vPart; uniform vec3 uFireC; uniform highp sampler2D uLine; ${LINE_AT}
#endif
#ifdef KEYS
in vec4 vKey; uniform vec3 uFireC;
#elif defined(INSIDE) && !defined(PAPER)
uniform vec3 uFireC;
#endif
#ifdef INSIDE
uniform vec4 uGold; // how far round the screen the machine has turned to gold
#endif
#ifdef HELD
uniform vec2 uHeld; // how far it is from where it stood, and how bright the light is that falls on it in the hand
in vec3 vL; uniform sampler2D uBoard; uniform vec2 uBoardK;
${PANES}#endif
uniform float uEnvGain, uDeep, uLift, uPlain; uniform vec4 uStool; uniform int uTaps; uniform sampler2D uLit;
${SEAL}
#ifdef INSIDE
// Light that is carried about: the bake knows nothing of it. What stands in its way are the three large things of the room.
uniform vec4 uCarry, uBlaze; uniform vec3 uBlazeC; uniform float uSoot;
float past(vec3 p, vec3 q, vec3 lo, vec3 hi) { vec3 d = q - p, a = (lo - p) / d, b = (hi - p) / d, m = min(a, b), M = max(a, b); return exp(-max(0., min(min(M.x, M.y), min(M.z, 1.)) - max(max(m.x, m.y), max(m.z, 0.))) * length(d) * 24.); }
float open_(vec3 q) { return past(vP, q, vec3(-.49, 0., -.70), vec3(.49, 1.95, .02)) * past(vP, q, vec3(1.24, 0., -2.90), vec3(2.82, 1.44, -2.50)) * past(vP, q, vec3(-2.32, 0., -4.6), vec3(-1.80, 1.04, .88)); }
float handed(vec4 l, vec3 n, float wide, float open) { vec3 d = l.xyz - vP; float d2 = dot(d, d); return l.w * (max(0., dot(n, d) / sqrt(d2 + 1e-6)) * open / (d2 + wide) + .10 / (d2 + .8)) / PI; }
#endif

#ifdef NUGGET
// Every cut of the chisel has left a long hollow that leans its own way, and where two of them meet stands a ridge:
// how the metal leans here, and how near the ridge is
vec4 blow(vec3 p, float who, float hard) {
  vec3 b = floor(p - .5), to = vec3(0); float all = 0., most = 0.;
  for (int i = 0; i < 8; i++) { vec3 c = b + vec3(i & 1, i >> 1 & 1, i >> 2), h = h31(dot(c, vec3(1., 57., 113.)) + who), q = c + .2 + .6 * h - p; float w = exp(-hard * dot(q, q)); to += w * (q * .75 + (fract(h * 7.31) - .5) * .55); all += w; most = max(most, w); }
  return vec4(to / all, most / all);
}
#endif
// how far round the screen this is, as the gold sees it when it comes
float round_(vec3 p) { return length((p - vec3(0., 1.34, .06)) * vec3(1., .8, .8)) + .13 * (fbm(p.xy * 7. + p.z * 5.) - .5); }
#if defined(WOOD) || defined(NUGGET)
#ifdef WOOD
#define DEEP r
#else
#define DEEP b /* gold does not splinter */
#endif
// What has been cut into it (tools/saloon/carve.py): the deck, seen from above
uniform sampler2D uCarve; const vec3 DOWN = vec3(0., -.53995, .84170), OVER = vec3(0., .84170, .53995);
vec2 carved(vec3 p, vec3 dx, vec3 dy, out vec3 to) {
  vec3 q = p - vec3(0., 1., .035); float s = dot(q, DOWN), h = dot(q, OVER); bool deck = abs(h) < .022 && abs(q.x) < .468 && s > .0125 && s < .312; to = vec3(0);
  if (!deck) return vec2(0);
  vec3 Y = DOWN; const vec2 S = 1. / vec2(2048., 688.), k = 2170. * S; vec2 u = vec2(q.x + .47, s) * k, ux = vec2(dx.x, dot(dx, Y)) * k, uy = vec2(dy.x, dot(dy, Y)) * k, e = max(S, .7 * max(abs(ux), abs(uy)));
  float l = textureGrad(uCarve, u - vec2(e.x, 0.), ux, uy).DEEP, r = textureGrad(uCarve, u + vec2(e.x, 0.), ux, uy).DEEP, a = textureGrad(uCarve, u - vec2(0., e.y), ux, uy).DEEP, b = textureGrad(uCarve, u + vec2(0., e.y), ux, uy).DEEP;
  to = (vec3(1., 0., 0.) * (r - l) / e.x * k.x + Y * (b - a) / e.y * k.y) * .5 * .0019; vec3 c = textureGrad(uCarve, u, ux, uy).rgb; return vec2(c.DEEP, c.g); }
#endif
vec3 envAt(vec3 p, vec3 r, float rough) {
#ifdef INSIDE
  vec3 a = (uRoomB - p) / r, b = (uRoomA - p) / r, m = max(a, b); float t = min(m.x, min(m.y, m.z)); r = p + r * max(t, .01) - uProbe;
#endif
  return textureLod(uEnv, r, sqrt(rough) * 5.6 - .2).rgb * uEnvGain;
}
vec3 lobe(vec3 n, vec3 v, vec3 l, vec3 f0, float a, float nl) { vec3 h = normalize(v + l); float nv = abs(dot(n, v)) + 1e-4; return (f0 + (1. - f0) * pow(1. - sat(dot(v, h)), 5.)) * ggx(sat(dot(n, h)), a * a) * smith(nv, nl, a * a) * nl; }
void main() {
  vec4 m0 = texelFetch(uTable, ivec2(0, vM), 0), m1 = texelFetch(uTable, ivec2(1, vM), 0), m2 = texelFetch(uTable, ivec2(2, vM), 0);
  vec3 g = normalize(vN), v = uEye - vP; float far = length(v); v /= far;
  vec3 dx = dFdx(vP), dy = dFdy(vP), face = cross(dx, dy); if (dot(face, v) * dot(face, g) < 0.) g = -g; vec2 ux = dFdx(vU), uy = dFdy(vU); float turn = ign(gl_FragCoord.xy, uJit.z), det = ux.x * uy.y - ux.y * uy.x, sg = det < 0. ? -1. : 1.;
  vec3 T = (dx * uy.y - dy * ux.y) * sg, B = (dy * ux.x - dx * uy.x) * sg; T = normalize(T - g * dot(T, g) + 1e-7); B = normalize(B - g * dot(B, g) - T * dot(B, T) + 1e-7);
  vec2 uv = vU; float layer = m0.x;
  if (uDeep > .5 && far < 7. && layer < 12.5) { // the grain has depth: walk down into it until the ray meets wood
    vec3 e = vec3(dot(v, T), dot(v, B), dot(v, g)); vec2 st = -e.xy / max(e.z, .22) * .0045 * m1.w * length(ux) / max(length(dx), 1e-6) / 7.; float h = 1., was = 1., d = 0.;
    for (int i = 0; i < 7; i++) { d = textureGrad(uDetail, vec3(uv, layer), ux, uy).a; if (d >= h) break; was = h - d; h -= 1. / 7.; uv += st; }
    float over = d - h; if (over > 0.) uv -= st * over / (over + was + 1e-4);
  }
  vec4 tex = textureGrad(uDetail, vec3(uv, layer), ux, uy), hue = textureGrad(uColour, vec3(uv, layer), ux, uy); vec3 al = whole(tex, hue); if (uSplit > .5) tex.a = hue.z; al = al * al * m1.rgb * vTint.x;
#ifdef PAPER
  if (!gl_FrontFacing) { vec3 k = scan(vec3(uv, layer), ux * 40., uy * 40.); al = mix(al, k * k * m1.rgb * vTint.x * 1.25, .88); } // nobody prints on the back; the ink comes through a little
#endif
#ifdef PAPER
  if (abs(vPart - floor(vPart + .5)) > .002) discard; // torn apart
  float ember = 0., burnt = 0.;
  if (uPaper.w > 0.) { // white, brown, black, gone; and a glowing line between the last two
    vec3 k = lineAt(vec2(vU.x - .02, .98 - vU.y) / .96); float rag = (fbm(vU * vec2(31., 41.)) - .47) * 1.05 + (vnoise(vU * vec2(170., 226.)) - .5) * .16, a = uPaper.w - k.x + rag, left = k.y - a; if (left < 0.) discard;
    float tan_ = smoothstep(-1.5, -.25, a), brown = smoothstep(-.62, -.06, a), black = burnt = smoothstep(-.13, .05, a), pulse = vnoise(vU * vec2(60., 80.) + uJit.w * vec2(.9, 1.7));
    al *= mix(vec3(1), vec3(.86, .66, .40), tan_); al *= mix(vec3(1), vec3(.42, .22, .10), brown); al = mix(al, vec3(.011, .0095, .009) * (.6 + .9 * vnoise(vU * 240.)), black);
    ember = exp(-sq((a - .055) / .055)) * 1.5 + black * (pow(pulse, 4.) * 1.5 * exp(-max(a, 0.) * 1.5) + smoothstep(.10, .0, left) * .85 * (.4 + pulse)); }
#endif
  vec2 nx = (tex.xy * 2. - 1.) * m1.w; float rough = clamp(tex.z * m0.z + m0.w, .045, 1.), metal = m0.y, coat = m2.x, coatR = m2.y, glow = m2.z, porous = 1.;
#ifdef HELD
  if (vM == BOARDMAT) { vec2 q = vec2(vL.x / uBoardK.x + .5, 1. - vL.y / uBoardK.y), e = vec2(.0011, .0007); vec3 k = texture(uBoard, q).rgb; float bare = k.g; // copper under the paint, and bare where something was to be soldered on
    al *= mix(vec3(.70, .72, .75), vec3(1.06, 1.04, 1.01), k.r) * (1. + vec3(.62, .60, .54) * k.b); al = mix(al, vec3(.86, .74, .50), bare); metal = mix(metal, .95, bare); rough = mix(rough, .34, bare); coat *= 1. - bare;
    nx += (vec2(texture(uBoard, q + vec2(e.x, 0)).r - texture(uBoard, q - vec2(e.x, 0)).r, texture(uBoard, q - vec2(0, e.y)).r - texture(uBoard, q + vec2(0, e.y)).r)) * -.34; }
  if (vM == ALUMAT) { float s = vnoise(vec2(vL.x * 160., (vL.y + vL.z) * 21000.)) - .5; nx.y += s * .10; rough += s * .10; al *= 1. + s * .10; } // the marks of the brush
  if (vM == STICKERMAT) { float s = sin((vL.x + vL.y * .8) * 3560.), f = fwidth((vL.x + vL.y * .8) * 3560.); al *= 1. + .55 * s * smoothstep(3., 1., f); }
#endif
#ifdef PAPER
  nx += burnt * .9 * (vec2(vnoise(vU * vec2(52., 70.)), vnoise(vU * vec2(52., 70.) + 31.)) - .5); rough = mix(rough, .8, burnt);
#endif
#ifdef INSIDE
  if (uSoot > 0. && vP.z < -2.865 && vP.z > -2.915) { float y = vP.y - 1.74, w = .17 + .16 * sat(y) + .05 * vnoise(vP.xy * 5.), s = smoothstep(w, w * .25, abs(vP.x - 1.80 - .05 * sin(y * 4.))) * smoothstep(-.06, .22, y) * smoothstep(1.7, .5, y) * (.55 + .35 * vnoise(vP.xy * vec2(9., 4.) + 7.) + .35 * vnoise(vP.xy * vec2(23., 11.))); al *= 1. - .80 * sat(s * uSoot); coat *= 1. - .7 * sat(s * uSoot); } // what the smoke left on the boards
#endif
  vec3 gn = g;
  vec4 m3 = texelFetch(uTable, ivec2(3, vM), 0);
  if (m3.x > 0.) { // years of use: scratches and dents anywhere, bare wood where edges were knocked and rubbed
    bool paint = m3.x > 1.; float s = paint ? m3.x - 1. : m3.x, near = sat(1.4 - length(ux) * 90.), w = vTint.y * s; vec4 k = textureGrad(uDetail, vec3(vU * 1.63 + .37, SCUFF), ux * 1.63, uy * 1.63);
    nx += (k.xy * 2. - 1.) * s * (paint ? .55 : .40) * (1. + w); vec2 qa = fbmw(vU * vec2(11., 34.), max(length(ux * vec2(11., 34.)), length(uy * vec2(11., 34.)))), qb = fbmw(vU * vec2(47., 90.) + 9., max(length(ux * vec2(47., 90.)), length(uy * vec2(47., 90.)))); float q = qa.x * .75 + qb.x * .25, much = paint ? 1.55 : 1.9, bare = w * 1.30 + (q - .47) * much + (tex.a - .5) * .2, soft = 1.5 * much * sqrt(qa.y * .5625 + qb.y * .0625) + .6 * min(fwidth(bare), .4); // specks finer than a pixel become a tint, or they would blink
    vec3 raw = scan(vec3(vU.yx * vec2(1.3, 1.1) * vec2(-1., 1.), BARE), uy.yx, ux.yx); raw = m3.yzw * vTint.x * clamp(lum(raw * raw) / .125, .22, 2.2); float chip = paint ? smoothstep(.56 - soft, .62 + soft, bare) : smoothstep(.30, 1.15, bare) * .72 * step(.01, w), mark = sat(k.z * 1.5) * s * near;
    if (paint) { float rim = chip * (1. - chip) * 4.; al *= 1. - .45 * rim; nx *= 1. + .5 * chip; } al = mix(al, raw, chip); al = mix(al, raw * .9, mark * (paint ? .60 : .42)); al *= 1. - .30 * k.w * s; coat *= (1. - chip * (paint ? 1. : .75)) * (1. - .7 * mark); rough = mix(rough, paint ? .68 : rough * .85 + .10, chip); metal *= 1. - chip * float(paint);
  }
  if (m2.w > 0.) { // tarnish and fingers, in no pattern
    float q = fbm(vP.zy * vec2(2.3, 9.) + vP.x * 7. + 5.), k = fbm(vP.zx * vec2(19., 31.) + vP.y * 33.), s = smoothstep(.50, .74, q * .75 + k * .30); rough = clamp(rough + m2.w * (.10 * s + .05 * (k - .4)), .03, 1.); al *= mix(vec3(1.), vec3(.74, .60, .46), m2.w * s * (metal > .5 ? .55 : .35)); nx += m2.w * .012 * seen(max(length(dx), length(dy)) * 220.) * (vec2(vnoise(vP.zy * 210.), vnoise(vP.zx * 230.)) - .5);
  }
#ifdef INSIDE
  if (vM == BARMAT) { // elbows rubbed the varnish off along the edge, and every glass that was ever put down left its ring
    float fine = max(length(dx), length(dy)), ring = 0., rub = smoothstep(.55, .84, smoothstep(-2.10, -1.74, vP.x) * .34 + vnoise(vec2(vP.z * 2.1 + 48., 3.)) * .40 + fbm(vP.zx * vec2(4.6, 13.)) * .62 - .18), spill = smoothstep(.60, .74, fbm(vP.zx * vec2(5., 7.) + 40.)) * .5;
    if (g.y > .5) for (int i = 0; i < 3; i++) { float s = 4.4 + 1.3 * float(i); vec2 c = vP.zx * s + float(i) * 31.7, id = floor(c), f = c - id - .5; float a = h21(id + 3.), b = h21(id + 17.), k = h21(id + 29.); if (k < .38) continue; f -= (vec2(a, b) - .5) * .5; float l = length(f) / s, w = .0016 + fine; ring = max(ring, smoothstep(w * 1.8, w * .4, abs(l - .029 - .011 * a)) * min(1., .0030 / w) * (.35 + .65 * k) * smoothstep(.25, .60, vnoise(f * 9. + id * 5.))); }
    al = mix(al, vec3(.36, .185, .088) * (.55 + .75 * tex.a), rub * .80); al *= 1. - .58 * ring; al *= 1. - .45 * spill * (1. - .5 * rub); rough = mix(rough, .62, rub * .8); coat *= (1. - .85 * rub) * (1. - .7 * ring) * (1. - .5 * spill);
  } else if (vM == FRONTMAT && vP.x > -1.92 && vP.y < 1. && g.x > .3) { // and below, boots
    float low = smoothstep(.66, .20, vP.y), a = fbmw(vec2(vP.z * 7. + vP.y * 5., vP.y * 46. - vP.z * 6.), max(length(dx), length(dy)) * 46.).x, kick = smoothstep(.50, .66, a * .8 + low * .30) * low, grime = smoothstep(.34, .06, vP.y) * (.5 + .5 * fbm(vP.zy * 9.)); al = mix(al, vec3(.27, .125, .058) * (.6 + .6 * tex.a), kick * .9); al *= 1. - .55 * grime; coat *= (1. - .8 * kick) * (1. - .8 * grime); rough = mix(rough, .7, max(kick, grime) * .7);
  }
#endif
#ifndef INSIDE
  float wet = uWeather.x, up = g.y, sheen = 0.;
  if (wet > 0.) { // rain darkens wood, stands in the hollows and runs down the wall
    float run = 0., pool = 0.;
    if (up > .8) { float low = fbm(vP.xz * vec2(2.6, .9) + 3.7) - .16 * tex.a; pool = smoothstep(.36, .50, low) * wet; vec2 rip = texture(uRipple, vP.xz * .5).xy; nx = mix(nx * .6, vec2(0), pool); gn = normalize(g + vec3(rip.x, 0., rip.y) * mix(.12, .85, pool)); rough = mix(rough * .42, .035, pool); }
    else { float col = floor(vP.x * 95.), id = h11(col + floor(vP.z * 9.) * 3.); float y = vP.y * (1.6 + id) + uJit.w * (.35 + id * .7) + id * 19.; run = smoothstep(.62, .95, vnoise(vec2(col * 7.3, y * 2.6))) * step(.45, id); rough = mix(rough, .16, .55 * wet + .4 * run); nx *= 1. - .35 * run; sheen = run; }
    al *= mix(1., mix(.42, .30, pool), wet * (1. - metal) * (1. - .4 * run)); coat = max(coat, wet * (.45 + .55 * max(pool, run))); coatR = mix(coatR, up > .8 ? mix(.16, .03, pool) : .12, wet);
  }
  if (uWeather.y > 0. && vM != SNOWMAT) { float a = fbm(vP.xz * 9. + vP.y * 5.), s = smoothstep(.42, .62, smoothstep(.30, .92, g.y) * .8 + (tex.a - .5) * .35 + a * .45 - .12) * step(.12, g.y); float cloud = fbm(vP.xy * 7.) * .62, fine = seen(max(length(dx), length(dy)) * 160.), speck = mix(smoothstep(.28, .55, cloud) * .16, smoothstep(.79, .85, vnoise(vP.xy * 160. + vP.z * 90.) * .55 + cloud) * .45, fine); s = max(s, speck * step(.3, g.z)) * uWeather.y; al = mix(al, vec3(.74, .79, .88), s); rough = mix(rough, .85, s); metal *= 1. - s; coat *= 1. - s; nx *= 1. - .6 * s; glow = max(glow, .4 * s); }
  if (uWeather.z > 0.) { float a = fbm(vP.xz * 5. + vP.y * 3.) * smoothstep(-.1, .7, g.y + .25); a = sat(a * 1.3 + .10) * uWeather.z; al = mix(al, vec3(.34, .20, .10), a * .75); rough = mix(rough, .9, a); coat *= 1. - a; }
#endif
#ifdef INSIDE
  float turning = 0., gilt = 0., deep = 0.;
#ifdef NUGGET
  { float d = uGold.x < 8. ? round_(vP) : 0.; if (uGold.x < d) discard; turning = smoothstep(.10, 0., uGold.x - d) * step(uGold.x, 8.);
    float px = max(length(dx), length(dy)), raw = sat(vU.x - 1.), cut = sat(1. - vU.x), cleft = 1. - sat(vU.y), fine = seen(px * 190.), big = seen(px * 24.), mid = seen(px * 60.), wear = fbm(vP.xy * 5. + vP.z * 3.) * .6 + fbm(vP.zy * 17. + vP.x * 9.) * .4;
    vec4 a = blow(vP * vec3(15., 8.5, 8.5), 3., 11.); vec3 q = vP * mix(9., 24., raw) + a.xyz * .3; float e = .30; vec3 soft = vec3(vnoise(q.yz + q.x) - vnoise(q.yz + q.x + e), vnoise(q.zx + q.y) - vnoise(q.zx + q.y + e), vnoise(q.xy + q.z) - vnoise(q.xy + q.z + e)) / e, sand = vec3(vnoise(vP.xy * 330. + vP.z * 200.), vnoise(vP.yz * 330. + vP.x * 200.), vnoise(vP.zx * 330. + vP.y * 90.)) - .5;
    vec3 lean = a.xyz * .34 * big * cut + soft * mix(.055, .10, raw) * mid + sand * mix(.022, .060, raw) * fine; lean -= g * dot(lean, g); gn = normalize(g + lean); nx = vec2(0); deep = smoothstep(.10, .75, cleft);
    al = mix(vec3(1., .68, .245), vec3(1., .50, .11), max(deep * .85, .30 * fbm(vP.xz * 11. + vP.y * 7.))); metal = 1.; rough = .15 + .15 * wear * wear + .08 * raw + .22 * deep; coat = 0.; glow = 0.; gilt = 1.; }
#else
#ifdef WOOD
  if (uGold.x > 0. && uGold.x > round_(vP)) discard; // here it has turned already
#endif
  if (uGold.x > 0. && abs(vP.x) < .585 && vP.y > .004 && vP.y < 2.06 && vP.z > -.765 && vP.z < .47 && !PLAINLY) {
    float d = round_(vP), w = smoothstep(0., .020, uGold.x - d), wear = fbm(vP.xy * 5. + vP.z * 3.) * .6 + fbm(vP.zy * 17. + vP.x * 9.) * .4; turning = smoothstep(.075, 0., abs(uGold.x - d - .012)) * step(uGold.x, 8.);
    float grain = lum(al) / (lum(al) + .16); al = mix(al, vec3(1., .67, .235) * (.86 + .22 * grain), w); metal = mix(metal, .97, w); rough = mix(rough, .13 + .20 * wear * wear + .08 * (1. - grain), w); coat *= 1. - w; nx *= 1. - .42 * w; gilt = w;
  }
#endif
#endif
  vec3 n = normalize(T * nx.x - B * nx.y + gn * sqrt(max(.05, 1. - dot(nx, nx))));
#if defined(WOOD) || defined(NUGGET)
  float sunk = 0.; { vec3 to; vec2 k = carved(vP, dx, dy, to); if (k.x + k.y > .004) { n = normalize(n + to); sunk = smoothstep(.04, .55, k.x);
#ifdef WOOD
    al = mix(al, vec3(.62, .42, .235) * (.62 + .5 * tex.a), k.y * .62 * (1. - sunk)); al = mix(al, min(al, vec3(.30, .17, .09)) * vec3(.13, .10, .085), sunk * .94); coat *= 1. - max(sunk, k.y); rough = mix(rough, .82, max(sunk, k.y * .7)); /* years of thumbs have filled it, and the rim is bare */
#endif
  } }
#endif
  if (dot(n, v) < .02) n = normalize(n + v * (.03 - dot(n, v)));
  { vec3 da = dFdx(n), db = dFdy(n), dc = dFdx(gn), de = dFdy(gn); float w = min(.5 * max(dot(da, da) + dot(db, db), dot(dc, dc) + dot(de, de)), .18); rough = sqrt(sqrt(sq(rough * rough) + w)); coatR = sqrt(sqrt(sq(coatR * coatR) + w)); } // an edge rounder than a pixel shines wider, not in sparks
  if (uPlain > .5) { al = vec3(.5); metal = coat = 0.; rough = 1.; n = g; }
  // what the baked paths brought here
#ifdef CORNER
  vec3 E = vLight * mix(1., .55 + .45 * sat(dot(n, g)), .8);
#else
  vec3 E = vec3(0);
  for (int i = 0; i < 3; i++) { vec3 w = texture(uWay, vec3(vL, i)).xyz * 2.0078 - 1.; float a = max(0., dot(w, g)); E += texture(uLight, vec3(vL, i)).rgb * uGain[i] * clamp(1. + 1.35 * (dot(w, n) - a) / (.30 + a), .15, 2.4); } // sky, sun, lamps
#ifdef INSIDE
  E += texture(uLight, vec3(vL, 3)).rgb * uGain[3] * texelFetch(uLit, ivec2(0), 0).r + texture(uLight, vec3(vL, 4)).rgb * uGain[4];
#endif
#endif
#ifdef INSIDE
  { vec3 q = vP - uLamp[0].xyz; E *= mix(1., .50 + .42 * exp(-dot(q, q) * .9) * min(1., uLamp[0].w * 6.), smoothstep(-.1, -1.9, vP.z) * 1.); if (vP.y < .06 && uStool.w > 0.) { float d = length(vP.xz - uStool.xz); E *= 1. - uStool.w * exp(-uStool.y * 2.2) * .62 * smoothstep(.44 + uStool.y * .4, .04, d); } } // the room falls away behind the game, but for the candle
#endif
#ifdef INSIDE
  float blaze = 0.; if (uCarry.w > 0.) E += uLampC * handed(uCarry, n, .0008, open_(uCarry.xyz)); if (uBlaze.w > 0.) { blaze = open_(uBlaze.xyz); E += uBlazeC * handed(uBlaze, n, .11, blaze); }
#endif
#ifdef PAPER
  { float w = dot(n, normalize(vec3(-.42, .72, .55))); E = mix(E, textureLod(uEnv, n, 5.).rgb * uEnvGain * uPaper.y + uLampC * uPaper.z * (max(0., w * .82 + .18) + .20 * max(0., -w)), uPaper.x); } // off the wall it takes the light of the room, bend by bend
#endif
#ifdef HELD
  if (uHeld.x > 0.) { float w = dot(n, normalize(vec3(-.50, .62, .60))); E = mix(E, textureLod(uEnv, n, 5.).rgb * uEnvGain * .18 + DAY * uHeld.y * (.25 + .75 * max(0., w * .85 + .15)), uHeld.x); }
#endif
#ifndef INSIDE
  if (uWeather.x > 0.) { vec3 q = vec3(0., 5.5, 7.) - vP; float d2 = dot(q, q); E += uLampC * uWeather.x * sat(dot(n, q) / sqrt(d2)) / d2 * (.12 + .5 * smoothstep(2.7, 3.1, vP.y)) * exp(-vP.x * vP.x * .16); } // the lamp over the sign, turned up in the rain
#endif
#if defined(WOOD) || defined(NUGGET)
  E *= 1. - .55 * sunk;
#endif
  E = max(E, vec3(0)); vec3 dif = al * (1. - metal), f0 = mix(vec3(.04), al, metal), c = dif * E;
  float nv = sat(dot(n, v)), a = rough * rough; vec3 spec = vec3(0); float sl = dot(n, uSun.dir), lit = 0.;
  if (uTaps > 0 && max(sl, dot(g, uSun.dir)) > -.25 * glow && uSun.size.w > .5) lit = sunlit(uShadow, uSun, vP, g, turn, uTaps);
  float base = 1. - coat * .04; vec3 cn = normalize(mix(gn, n, .35));
  if (lit > 0.) { float facing = sat(dot(g, uSun.dir) * 6.); c += dif * uSunC * lit * (max(0., mix(sl, sl * .6 + .4, glow * .7)) * mix(facing, 1., glow)) / PI; if (sl > 0.) spec += lobe(n, v, uSun.dir, f0, a, sl) * uSunC * lit * facing; float cl = dot(cn, uSun.dir); if (coat > 0. && cl > 0.) spec += lobe(cn, v, uSun.dir, vec3(.04), sq(max(coatR, .07)), cl) * coat * uSunC * lit * facing; }
  // lamps: the bake has their light and their shadows, here they leave their highlight
  float seen = lum(E);
  for (int i = 0; i < 4; i++) { vec3 l = uLamp[i].xyz - vP; float d2 = dot(l, l); l /= sqrt(d2); float nl = dot(n, l); if (nl <= 0. || uLamp[i].w <= 0.) continue; float in_ = uLamp[i].w * nl / d2 / PI, vis = sat(seen / (in_ * lum(uLampC) * .8 + 1e-4)); vis *= vis; if (m2.w > .95) vis = max(vis, .5); float w = a + .02 / sqrt(d2); spec += min(lobe(n, v, l, f0, min(w, 1.), nl) * uLamp[i].w / d2 * vis, vec3(6)) * uLampC; if (coat > 0.) spec += min(lobe(cn, v, l, vec3(.04), sq(max(coatR, .08)) + .008, sat(dot(cn, l))) * coat * uLamp[i].w / d2 * vis, vec3(6)) * uLampC;
#ifndef INSIDE
    if (uWeather.x > 0. && g.y < .8) { vec3 k = normalize(vec3(l.x, l.y * .35, l.z)); spec += min(lobe(cn, v, k, vec3(.05), .20, sat(dot(cn, k))) * uWeather.x * (.35 + 2.2 * sheen) * uLamp[i].w / d2, vec3(2)) * uLampC * min(vis * 2., 1.); } // lamplight drawn out down a wet wall
#endif
  }
#ifdef INSIDE
  if (blaze > .01) { vec3 l = uBlaze.xyz - vP; float d2 = dot(l, l); l /= sqrt(d2); float nl = dot(n, l), cl = dot(cn, l), w = .10 / sqrt(d2); d2 += .06; if (nl > 0.) spec += min(lobe(n, v, l, f0, min(a + w, 1.), nl) * uBlaze.w / d2 * blaze, vec3(5)) * uBlazeC; if (coat > 0. && cl > 0.) spec += min(lobe(cn, v, l, vec3(.04), min(sq(max(coatR, .08)) + w, 1.), cl) * coat * uBlaze.w / d2 * blaze, vec3(5)) * uBlazeC; }
#endif
  // reflections of the room, made as dark as the place they are seen in
  vec3 r = reflect(-v, n), cr = reflect(-v, cn); vec3 envL = textureLod(uEnv, n, 6.).rgb * uEnvGain; float dim = clamp((seen + .002) / (lum(envL) + .002), 0., 1.6), hor = sat(1. + dot(r, g)); hor *= hor;
  if (uWeather.w < .5) {
#ifdef NUGGET
    { vec3 room = mix(envAt(vP, r, min(1., rough + .22)), envAt(vP, r, rough), .55); float k = lum(room) / (lum(textureLod(uEnv, vec3(0., .2, 1.), 8.).rgb) * uEnvGain + 1e-4); spec += room * clamp(pow(k, .7), .14, 1.8) * envBrdf(f0, rough, nv) * mix(.10, 1., sat(dim * 1.15)) * hor * 1.9; } // so large a mirror shows how dark it is down there
#else
    spec += envAt(vP, r, rough) * envBrdf(f0, rough, nv) * base * mix(1., dim, (.35 + .6 * rough) * (1. - .8 * metal)) * hor * (1. + .7 * metal);
#endif
#if defined(INSIDE) && defined(CORNER)
    if (vM == MIRRORMAT) { float k = lum(spec); spec = mix(spec, vec3(k) * vec3(1.35, .92, .58), .75) * .62 / (1. + 13. * k); } // forty years of cigars: it still knows where the door is, but the name in front of it comes first
#endif
    if (m2.w > .95) { float y = r.y, z = vP.z * .35; spec *= mix(.30, 1.25, smoothstep(-.35, .35, y)); vec3 lampy = f0 * uLampC * dim * .11; float fy = min(fwidth(y), .5); spec += lampy * (smoothstep(.055 + fy, .0, abs(y - .70)) * 2.6 * .055 / (.055 + fy) + smoothstep(.16 + fy, .03, abs(y - .36)) * .38 * .16 / (.16 + fy) + smoothstep(.03 + fy, .0, abs(y + .22)) * .55 * .03 / (.03 + fy)) * (.75 + .5 * vnoise(vec2(z * 9., 3.))); } // rows of lamps and windows drawn out along a polished rail
    if (coat > 0.) spec += envAt(vP, cr, coatR) * envBrdf(vec3(.04), coatR, sat(dot(cn, v))) * coat * mix(1., dim, .75);
#ifdef HELD
    if (uHeld.x > 0.) spec = spec * (1. - .72 * metal * uHeld.x) + uHeld.x * uHeld.y * DAY * (panes(cr) * coat * (.04 + .96 * pow(1. - nv, 5.)) * 13. + f0 * metal * (.30 + .22 * r.y + .20 * sin(r.y * 11. + r.x * 7. + vL.y * 90.) + 1.1 * pow(sat(dot(r, HELDBY)), mix(40., 3., rough))));
#endif
  }
  else spec = envL * f0 * dim;
#ifdef INSIDE
  if (gilt > 0.) spec = mix(spec, lum(spec) * vec3(1.62, .89, .17), .62 * gilt) * mix(1., .16, deep); // orange light on gold is red, and looks like paint: it keeps more of its own colour than it should
#endif
  if (glow > 0.) { // wax near its flame, snow in the light
    vec3 warm = vec3(1., .42, .13); float t = vM == WAXMAT ? exp(-max(0., uLamp[0].y - .024 - vP.y) * 26.) : 0.; c += glow * (t * warm * uLampC * uLamp[0].w * 6.5 * (.5 + .5 * nv) + dif * E * .25);
    if (vM == SNOWMAT) { float fine = 420. * exp2(-ceil(max(0., log2(max(length(dx), length(dy)) * 500.)))), s = step(.9965, h21(floor(vP.xz * fine) + floor(vP.y * fine))) * pow(sat(dot(r, normalize(uSun.dir + (h31(floor(vP.x * fine) + 91. * floor(vP.z * fine)) - .5) * .8))), 40.); c += s * lit * uSunC * 1.5; }
  }
#ifdef PAPER
  c += vec3(1., .20, .022) * uFireC * ember * 1.6;
#endif
#ifdef INSIDE
  c += turning * vec3(1., .52, .14) * uFireC * 1.5;
#endif
#ifdef KEYS
  if (vKey.x > .001) { float k = vKey.x, x = abs(vKey.y - .5) * 2.; c += uFireC * k * (sqrt(al) * vec3(1., .50, .15) * .95 + vec3(1., .42, .09) * .35 * smoothstep(.35, 1., x)) * (.40 + .60 * smoothstep(.02, .14, vKey.z)); } // the right one, at the right moment: as if there were a candle inside
#endif
  o0 = vec4((c * base + spec) * uLift, 1);
  bool top = coat > .12; vec3 sn = top ? cn : n; float sr = top ? coatR : rough, sw = lum(envBrdf(top ? vec3(.04) : f0, sr, sat(dot(sn, v)))) * (top ? coat : 1.);
#ifdef NUGGET
  hor = 0.; // ten thousand small mirrors: what each of them would find on the screen is only a speck
#endif
  o1 = vec4(oct(sn), sr, sw * hor);
  o2 = vec4((vNow.xy / vNow.w - uJit.xy) - vOld.xy / vOld.w, 0., 0.) * .5; seal();
}`;

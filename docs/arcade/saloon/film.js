// The camera's side of it: contact shadows, reflections, air, a picture gathered over many frames,
// and then a lens with a stop, a shutter and a film stock.
import * as T from './vendor/three.js';
import {COMMON, SHADOW, OPEN} from './glsl.js';
import {VOLUME} from './gale.js';
import {shader, pass, target, sealed, open, ROOM} from './stage.js';
import {WEATHER} from './days.js';
import {TUBE} from './pieces.js';

const V2 = T.Vector2, V3 = T.Vector3, V4 = T.Vector4;
// Everything is measured along the camera's rays: a point is the eye plus a ray times its depth.
const RAYS = `uniform vec3 uRay[3], uEye; uniform vec4 uJit; vec3 rayAt(vec2 uv) { vec2 a = uv * 2. - 1. - uJit.xy; return uRay[0] * a.x + uRay[1] * a.y + uRay[2]; }`;

// The packed picture, taken apart: colour and distance, slope and shine, movement.
const APART = `${COMMON}${OPEN} layout(location = 0) out vec4 o0; layout(location = 1) out vec4 o1; layout(location = 2) out vec2 o2; uniform sampler2D tDepth; uniform vec2 uClip;
void main() { ivec2 p = ivec2(gl_FragCoord.xy); uvec4 a = texelFetch(t, p, 0); float d = texelFetch(tDepth, p, 0).r; uint s = a.y >> 24; o0 = vec4(colourOf(a), uClip.x * uClip.y / (uClip.y - d * (uClip.y - uClip.x))); o1 = vec4(unpackSnorm2x16(a.z), float((a.y >> 16) & 255u) / 255., s == 0u ? -1. : sq(float(s - 1u) / 254.)); o2 = unpackHalf2x16(a.w); }`;

const LOW = `${COMMON} in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D tDepth, tNormal; uniform vec2 uClip;
void main() { ivec2 p = ivec2(gl_FragCoord.xy) * 2; p += ivec2(int(gl_FragCoord.x + gl_FragCoord.y) & 1, int(gl_FragCoord.y) & 1); p = min(p, textureSize(tDepth, 0) - 1); float d = texelFetch(tDepth, p, 0).r; vec4 n = texelFetch(tNormal, p, 0); o = vec4(uClip.x * uClip.y / (uClip.y - d * (uClip.y - uClip.x)), n.xyz); }`;

const AO = `${COMMON}${RAYS} in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D tLow; uniform vec2 uPx; uniform float uReach; uniform int SLICES, STEPS;
void main() {
  vec4 c = texelFetch(tLow, ivec2(gl_FragCoord.xy), 0); if (c.x > 40.) { o = vec4(1); return; }
  vec3 ray = rayAt(uv), P = ray * c.x * .998, V = -normalize(ray), N = unoct(c.yz), X = normalize(uRay[0]), Y = normalize(uRay[1]); float turn = ign(gl_FragCoord.xy, uJit.z), turn2 = ign(gl_FragCoord.yx + 17., uJit.z), vis = 0., px = clamp(uReach / (c.x * length(uRay[1])) * .5 / uPx.y, 4., 90.);
  for (int s = 0; s < SLICES; s++) {
    float a = (float(s) + turn) * PI / float(SLICES); vec2 w = vec2(cos(a), sin(a)); vec3 D = X * w.x + Y * w.y, O = D - V * dot(D, V), A = normalize(cross(D, V)), Q = N - A * dot(N, A); float ql = length(Q) + 1e-5, cn = clamp(dot(Q, V) / ql, -1., 1.), n = sign(dot(O, Q)) * acos(cn);
    vec2 h = vec2(cos(n + PI * .5), cos(n - PI * .5));
    for (int i = 0; i < STEPS; i++) { float r = (float(i) + turn2) / float(STEPS); vec2 off = w * vec2(uPx.x, uPx.y) * max(r * r * px, 1.2 + float(i)); for (int k = 0; k < 2; k++) { vec2 q = uv + (k == 0 ? off : -off); vec3 S = rayAt(q) * textureLod(tLow, q, 0.).x - P; float l = length(S), e = dot(S / l, V), f = sat(1.4 - l / uReach * 1.4); if (k == 0) h.x = max(h.x, mix(h.x, e, f)); else h.y = max(h.y, mix(h.y, e, f)); } }
    float h1 = acos(clamp(h.x, -1., 1.)), h2 = -acos(clamp(h.y, -1., 1.)); h1 = n + min(h1 - n, PI * .5); h2 = n + max(h2 - n, -PI * .5);
    vis += ql * .25 * (cn + 2. * h1 * sin(n) - cos(2. * h1 - n) + cn + 2. * h2 * sin(n) - cos(2. * h2 - n));
  }
  o = vec4(sat(vis / float(SLICES)));
}`;

const SSR = `${COMMON}${RAYS} in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D tLow, tNormal, tColour; uniform mat4 uVP0; uniform vec2 uPx; uniform int MARCH;
void main() {
  vec4 c = texelFetch(tLow, ivec2(gl_FragCoord.xy), 0); float w = textureLod(tNormal, uv, 0.).w; o = vec4(0); if (c.x > 30. || c.w > .62 || w < .012) return;
  vec3 ray = rayAt(uv), P = uEye + ray * c.x, V = normalize(ray), N = unoct(c.yz); float a = c.w * c.w, r1 = ign(gl_FragCoord.xy, uJit.z), r2 = ign(gl_FragCoord.yx + 31., uJit.z + 7.);
  vec3 T1 = normalize(cross(abs(N.y) < .9 ? vec3(0, 1, 0) : vec3(1, 0, 0), N)), B = cross(N, T1); float ct = sqrt((1. - r1 * .8) / (1. + (a * a - 1.) * r1 * .8)), st = sqrt(1. - ct * ct); vec3 H = normalize(N * ct + (T1 * cos(6.2832 * r2) + B * sin(6.2832 * r2)) * st), R = reflect(V, H); if (dot(R, N) < .02) return;
  float far = 5.; vec3 F = normalize(cross(uRay[1], uRay[0])); F = dot(F, uRay[2]) < 0. ? -F : F; float df = dot(R, F); if (df < 0.) far = min(far, (c.x - .12) / -df);
  vec4 A0 = uVP0 * vec4(P + N * .006 * c.x, 1), A1 = uVP0 * vec4(P + R * far, 1); vec2 s0 = A0.xy / A0.w, s1 = A1.xy / A1.w; vec2 ds = s1 - s0; vec2 lim = (sign(ds) - s0) / (ds + 1e-6); float cut = min(1., min(lim.x, lim.y)); float k0 = 1. / A0.w, k1 = 1. / A1.w;
  float t = 0., was = 0., hit = -1.; for (int i = 1; i <= MARCH; i++) { float f = (float(i) - r1 * .9) / float(MARCH); t = cut * f * f; vec2 q = (s0 + ds * t) * .5 + .5; float z = 1. / mix(k0, k1, t), s = textureLod(tLow, q, 0.).x, gap = z - s; if (gap > .003 * z && gap < .10 + .05 * z) { hit = t; break; } was = t; }
  if (hit < 0.) return; float lo = was, hi = hit; for (int i = 0; i < 5; i++) { float m = (lo + hi) * .5; vec2 q = (s0 + ds * m) * .5 + .5; if (1. / mix(k0, k1, m) - textureLod(tLow, q, 0.).x > .002) hi = m; else lo = m; }
  vec2 q = (s0 + ds * hi) * .5 + .5; vec4 e = textureLod(tLow, q, 0.); if (dot(unoct(e.yz), R) > .15) return;
  vec2 b = smoothstep(vec2(0), vec2(.08), q) * smoothstep(vec2(0), vec2(.08), 1. - q); vec3 l = textureLod(tColour, q, 0.).rgb; o = vec4(l / (1. + lum(l)), 1.) * (b.x * b.y * smoothstep(.62, .35, c.w) * (1. - .6 * hi / cut));
}`;

// One ray for a point and picture is a guess. The guesses of its neighbours and of the last pictures are kept
// and averaged, darkened first (above) so that a single one which struck a flame cannot leave a spark.
const SETTLE = `${COMMON} in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D t, tOld, tMove, tLow, tNormal; uniform float uKeep;
void main() {
  ivec2 p = ivec2(gl_FragCoord.xy), hi = textureSize(tLow, 0) - 1; vec4 c = texelFetch(tLow, p, 0), s = vec4(0), m = vec4(0), m2 = vec4(0); if (c.x > 30.) { o = vec4(0); return; }
  vec3 N = unoct(c.yz); float w = 0., tight = mix(1.6, .30, smoothstep(.02, .22, textureLod(tNormal, uv, 0.).z));
  for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { ivec2 q = clamp(p + ivec2(i, j), ivec2(0), hi); vec4 e = texelFetch(tLow, q, 0), a = texelFetch(t, q, 0); float k = exp(-tight * float(i * i + j * j)) * exp(-60. * abs(e.x - c.x) / c.x) * pow(sat(dot(unoct(e.yz), N)), 24.); s += a * k; w += k; m += a; m2 += a * a; }
  s /= w; m /= 9.; vec4 sd = sqrt(max(m2 / 9. - m * m, 0.)) * 2.2 + .006; vec2 u = uv - textureLod(tMove, uv, 0.).xy; vec4 h = clamp(textureLod(tOld, u, 0.), min(m, s) - sd, max(m, s) + sd);
  o = mix(s, h, uKeep * step(max(abs(u.x - .5), abs(u.y - .5)), .5));
}`;

// The air. Sun comes in through the shadow map, lamplight is summed exactly along the ray.
const AIR = `${COMMON}${RAYS}${SHADOW}${VOLUME} uniform sampler2D tVeil; uniform float uVeil; in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D tLow, uShadowIn, uShadowOut, tWind; uniform Sun uSunIn, uSunOut; uniform vec3 uSunInC, uSunOutC, uSkyAir, uLampC, uGlow, uFlash; uniform vec4 uLamps[6], uAir, uAir2; uniform vec4 uField; uniform float uTime, uClear, uCalm; uniform int MARCH;
float phase(float c, float g) { return (1. - g * g) / (12.566 * pow(1. + g * g - 2. * g * c, 1.5)); }
float halo(vec3 d, float far, vec3 l) { l -= uEye; float b = dot(l, d), h = sqrt(max(dot(l, l) - b * b, 1e-4)) ; return (atan((far - b) / h) + atan(b / h)) / h; }
void main() {
  float z = texelFetch(tLow, ivec2(gl_FragCoord.xy), 0).x; vec3 ray = rayAt(uv); float len = length(ray), far = min(z * len, 22.); vec3 d = ray / len; ivec2 nine = ivec2(gl_FragCoord.xy) % 3; float turn = uCalm > .5 ? (float(int[9](0, 5, 7, 3, 8, 1, 6, 2, 4)[nine.x + nine.y * 3]) + .5) / 9. /* on a phone: any nine neighbours look into nine depths, and JOIN takes them together */ : ign(gl_FragCoord.xy, uJit.z), T = 1.; vec3 S = vec3(0);
  float pi_ = mix(phase(dot(d, uSunIn.dir), .55), phase(dot(d, uSunIn.dir), -.2), .35), po = mix(phase(dot(d, uSunOut.dir), .6), phase(dot(d, uSunOut.dir), -.25), .4), dt = far / float(MARCH);
  for (int i = 0; i < MARCH; i++) {
    float s = (float(i) + turn) * dt; vec3 p = uEye + d * s; bool in_ = p.z < 4.7 && p.x > -2.73 && p.x < 3.16; float den, lit = 0.; vec3 amb;
    vec2 f = (p.xz - uField.xy) * uField.zw; vec4 w = textureLod(tWind, f, 0.); float puff = w.z * step(max(abs(f.x - .5), abs(f.y - .5)), .5) * exp(-max(p.y - .25, 0.) * uAir2.w);
    float n = noise3(p * vec3(1.6, 2.2, 1.6) + vec3(uTime * .05 - w.x * .6, -uTime * .03, uTime * .04 - w.y * .6)); 
    if (in_) { den = uAir.x * (.35 + 1.3 * n) + puff * uAir2.x; amb = uGlow; if (uSunIn.size.w > .5) lit = sunray(uShadowIn, uSunIn, p) * mix(1., uClear, smoothstep(1.05, .60, abs(p.x)) * smoothstep(-.15, .10, p.z) * smoothstep(2.6, 2.0, p.z) * smoothstep(.70, 1.0, p.y)); S += T * den * dt * (uSunInC * lit * pi_ * 12. + amb); }
    else { float n2 = noise3(p * vec3(.55, .9, .55) + vec3(uAir2.z, 0., uTime * .06)); den = uAir.y * (.3 + 1.4 * n2 * n2 * 1.6) * exp(-max(p.y, 0.) * uAir.z) + (uVeil > 0. ? vol(tVeil, p).w * uVeil * (.40 + 1.2 * noise3(p * vec3(4.6, 6.2, 5.4) - vec3(uAir2.z * 3.4, uTime * .15, 0.))) * step(p.z, uAt.z + uCells.z * uAt.w) * step(abs(p.x), -uAt.x) : puff * uAir2.x); amb = uSkyAir * uFlash; if (uSunOut.size.w > .5) lit = sunray(uShadowOut, uSunOut, p); S += T * den * dt * (uSunOutC * lit * po + amb); }
    T *= exp(-den * dt);
  }
  for (int i = 0; i < 6; i++) { float w = uLamps[i].w; if (w <= 0.) continue; bool out_ = uLamps[i].z > 4.7; float den = out_ ? uAir.y * .6 + .010 : uAir.x + .0015; S += uLampC * w * den * min(halo(d, far, uLamps[i].xyz), 40.) * .075 * uAir.w; }
  o = vec4(S, T);
}`;

const JOIN = `${COMMON}${RAYS} in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D tColour, tNormal, tLow, tAO, tSSR, tAir; uniform samplerCube uEnvIn, uEnvOut; uniform vec3 uRoomA, uRoomB, uProbeIn; uniform vec2 uClip; uniform vec3 uUse;
void main() {
  ivec2 p = ivec2(gl_FragCoord.xy); vec4 c = texelFetch(tColour, p, 0), n = texelFetch(tNormal, p, 0); float z = abs(c.a);
  vec2 q = gl_FragCoord.xy * .5 - .5; ivec2 b = ivec2(floor(q)), s = textureSize(tLow, 0) - 1; vec2 f = q - vec2(b); vec4 S = vec4(0), A = vec4(0); float ao = 0., W = 0.;
  for (int i = 0; i < 4; i++) { ivec2 e = ivec2(i & 1, i >> 1), t = clamp(b + e, ivec2(0), s); float w = (e.x == 1 ? f.x : 1. - f.x) * (e.y == 1 ? f.y : 1. - f.y) + .02; w *= 1. / (.001 + abs(texelFetch(tLow, t, 0).x - z) / z); W += w; if (uUse.x > .5) ao += w * texelFetch(tAO, t, 0).r; if (uUse.y > .5) S += w * texelFetch(tSSR, t, 0); if (uUse.z > .5 && uUse.z < 1.5) A += w * texelFetch(tAir, t, 0); }
  if (uUse.z > 1.5) { float V = 0.; for (int i = 0; i < 9; i++) { ivec2 t = clamp(p / 2 + ivec2(i % 3, i / 3) - 1, ivec2(0), s); float w = 1. / (.03 + abs(texelFetch(tLow, t, 0).x - z) / z); V += w; A += w * texelFetch(tAir, t, 0); } A *= W / V; }
  ao = uUse.x > .5 ? ao / W : 1.; S /= W; S.rgb /= max(1. - lum(S.rgb) / max(S.a, .01), .10); A = uUse.z > .5 ? A / W : vec4(0, 0, 0, 1); vec3 col = c.rgb;
  if (n.w >= 0.) {
    if (S.a > .004) { vec3 ray = rayAt(uv), P = uEye + ray * z, N = unoct(n.xy), R = reflect(normalize(ray), N), l; float lod = sqrt(n.z) * 5.6 - .2; if (P.z < 4.65) { vec3 a = (uRoomB - P) / R, e = (uRoomA - P) / R, m = max(a, e); l = textureLod(uEnvIn, P + R * max(min(m.x, min(m.y, m.z)), .01) - uProbeIn, lod).rgb; } else l = textureLod(uEnvOut, R, lod).rgb; col = max(col + n.w * (S.rgb - l * S.a * .8), col * .15); }
    col *= mix(1., ao, .85);
  }
  o = vec4(col * A.a + A.rgb, 1.);
}`;

// A phone draws every point of a picture itself and keeps nothing of the last one: it has few pictures a second and few points, and what was kept hung
// behind everything that moved. So nothing in it may rely on many pictures either (uJit.z stands still), and the steps of an edge are smoothed within the one
// picture: where it runs, how far this point is from either end of its step, and so how much of the other side belongs in it.
const EDGE = `${COMMON} in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D tNow; uniform vec2 uIn;
float at(vec2 u) { float y = lum(textureLod(tNow, u, 0.).rgb); return sqrt(y / (y + .45)); }
void main() {
  vec2 px = 1. / uIn; vec3 c = textureLod(tNow, uv, 0.).rgb; float m = at(uv), n = at(uv + vec2(0, px.y)), s = at(uv - vec2(0, px.y)), e = at(uv + vec2(px.x, 0)), w = at(uv - vec2(px.x, 0)), hi = max(m, max(max(n, s), max(e, w))), lo = min(m, min(min(n, s), min(e, w))), range = hi - lo;
  if (range < max(.035, hi * .10)) { o = vec4(c, 1); return; }
  float ne = at(uv + px), sw = at(uv - px), nw = at(uv + vec2(-px.x, px.y)), se = at(uv + vec2(px.x, -px.y)); bool flat_ = abs(ne + nw - 2. * n) + 2. * abs(n + s - 2. * m) + abs(se + sw - 2. * s) >= abs(ne + se - 2. * e) + 2. * abs(e + w - 2. * m) + abs(nw + sw - 2. * w);
  float a = flat_ ? n : e, b = flat_ ? s : w, ga = abs(a - m), gb = abs(b - m), step_ = flat_ ? px.y : px.x; bool up = ga >= gb; if (!up) step_ = -step_; float mid = .5 * (m + (up ? a : b)), steep = .25 * max(ga, gb);
  vec2 u = uv, along = flat_ ? vec2(px.x, 0) : vec2(0, px.y); if (flat_) u.y += step_ * .5; else u.x += step_ * .5; vec2 p = u - along, q = u + along; float dp = at(p) - mid, dq = at(q) - mid; bool ep = abs(dp) >= steep, eq = abs(dq) >= steep;
  for (int i = 0; i < 9 && !(ep && eq); i++) { float k = i < 4 ? 1. : i < 7 ? 2. : 5.; if (!ep) { p -= along * k; dp = at(p) - mid; ep = abs(dp) >= steep; } if (!eq) { q += along * k; dq = at(q) - mid; eq = abs(dq) >= steep; } }
  float lp = flat_ ? uv.x - p.x : uv.y - p.y, lq = flat_ ? q.x - uv.x : q.y - uv.y, near = min(lp, lq); bool right = ((lp < lq ? dp : dq) < 0.) != (m < mid); float off = right ? .5 - near / (lp + lq) : 0., sub = sat(abs((2. * (n + s + e + w) + ne + nw + se + sw) / 12. - m) / range); sub = smoothstep(0., 1., sub); off = max(off, sub * sub * .60);
  vec2 v = uv; if (flat_) v.y += off * step_; else v.x += off * step_; o = vec4(textureLod(tNow, v, 0.).rgb, 1);
}`;

// Many jittered frames make one fine one.
const TAA = `${COMMON} in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D tNow, tWas, tMove, tDepth; uniform vec2 uIn, uOut, uShake; uniform float uKeep;
vec3 to(vec3 c) { c /= 1. + lum(c) * uExp; return vec3(.25 * c.r + .5 * c.g + .25 * c.b, .5 * c.r - .5 * c.b, -.25 * c.r + .5 * c.g - .25 * c.b); } vec3 from(vec3 c) { float t = c.x - c.z; vec3 r = vec3(t + c.y, c.x + c.z, t - c.y); return max(r, 0.) / max(1. - lum(max(r, 0.)) * uExp, .02); }
vec3 past(vec2 u) { vec2 p = u * uOut, c = floor(p - .5) + .5, f = p - c, w0 = f * (-.5 + f * (1. - .5 * f)), w1 = 1. + f * f * (-2.5 + 1.5 * f), w2 = f * (.5 + f * (2. - 1.5 * f)), w3 = f * f * (-.5 + .5 * f), w = w1 + w2; vec2 a = (c - 1.) / uOut, b = (c + w2 / w) / uOut, e = (c + 2.) / uOut; vec4 s = vec4(to(textureLod(tWas, vec2(b.x, a.y), 0.).rgb), 1.) * w.x * w0.y + vec4(to(textureLod(tWas, vec2(a.x, b.y), 0.).rgb), 1.) * w0.x * w.y + vec4(to(textureLod(tWas, b, 0.).rgb), 1.) * w.x * w.y + vec4(to(textureLod(tWas, vec2(e.x, b.y), 0.).rgb), 1.) * w3.x * w.y + vec4(to(textureLod(tWas, vec2(b.x, e.y), 0.).rgb), 1.) * w.x * w3.y; return s.rgb / s.a; }
void main() {
  vec2 p = uv * uIn + uShake; ivec2 c = ivec2(floor(p)), hi = ivec2(uIn) - 1; vec3 a = vec3(0), m = vec3(0), m2 = vec3(0), lo = vec3(9), up = vec3(-9); float w = 0., near = 1., best = 0.; ivec2 nearest = c;
  for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { ivec2 q = clamp(c + ivec2(i, j), ivec2(0), hi); vec3 s = to(texelFetch(tNow, q, 0).rgb); vec2 e = vec2(q) + .5 - p; float k = exp(-dot(e, e) * uSharp); a += s * k; w += k; best = max(best, k); m += s; m2 += s * s; if (i == 0 || j == 0) { lo = min(lo, s); up = max(up, s); } float d = texelFetch(tDepth, q, 0).r; if (d < near) { near = d; nearest = q; } }
  a /= w; m /= 9.; vec3 sd = sqrt(max(m2 / 9. - m * m, 0.)); vec2 v = texelFetch(tMove, nearest, 0).xy, u = uv - v; float speed = length(v * uOut); vec3 h = past(u); float g = mix(mix(2.3, 1.35, sat(speed * 3.)), .9, sat(speed * .2)); // where nothing moves, a point that only some of the pictures catch is still there in the others
  vec3 e = sd * g + .002; h = m + (h - m) / max(1., max(abs(h.x - m.x) / e.x, max(abs(h.y - m.y) / e.y, abs(h.z - m.z) / e.z)));
  float keep = uKeep * step(max(abs(u.x - .5), abs(u.y - .5)), .5), al = mix(1., mix(mix(.034, .055, sat(speed * 4.)), .13, sat(speed * .12)) * clamp(best * 1.3, .12, 1.3), keep); o = vec4(from(mix(h, a, al)), 1.);
}`.replaceAll('uExp', '.45').replaceAll('uSharp', '1.9');

const SHRINK = `${COMMON} in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D t; uniform vec2 px; uniform float first; vec3 g(vec2 a) { vec3 c = textureLod(t, uv + a * px, 0.).rgb; return first > .5 ? c / (1. + lum(c) * .10) : c; }
void main() { o = vec4(g(vec2(0)) * .125 + (g(vec2(-1, -1)) + g(vec2(1, -1)) + g(vec2(-1, 1)) + g(vec2(1, 1))) * .125 + (g(vec2(-2, 0)) + g(vec2(2, 0)) + g(vec2(0, -2)) + g(vec2(0, 2))) * .0625 + (g(vec2(-2, -2)) + g(vec2(2, -2)) + g(vec2(-2, 2)) + g(vec2(2, 2))) * .03125, 1); }`;
const GROW = `${COMMON} in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D t, u; uniform vec2 px; uniform float k; vec3 g(vec2 a) { return textureLod(t, uv + a * px, 0.).rgb; }
void main() { vec3 s = g(vec2(0)) * 4. + (g(vec2(-1, 0)) + g(vec2(1, 0)) + g(vec2(0, -1)) + g(vec2(0, 1))) * 2. + g(vec2(-1, -1)) + g(vec2(1, -1)) + g(vec2(-1, 1)) + g(vec2(1, 1)); o = vec4(mix(textureLod(u, uv, 0.).rgb, s / 16., k), 1); }`;

// Depth of field: a disc of the size the lens would draw, never taking from what stands in front. What is sharp stays
// sharp up to its very edge, however soft the wall behind it: only what is nearer than it may spill over it.
const COC = `float coc(float z) { float d = z - uFocus.x; return (d > 0. ? max(d - uFocus.y, 0.) : -max(-d - uFocus.z, 0.)) / z * uFocus.w; }`;
const BLUR = `${COMMON} in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D t, tLow; uniform vec4 uFocus; uniform vec2 px; uniform float uFrame; uniform int TAPS; ${COC}
void main() { float z = textureLod(tLow, uv, 0.).x, c = clamp(coc(z), -14., 14.), turn = ign(gl_FragCoord.xy, uFrame); vec3 s = vec3(0); float w = 0., R = 0.; for (int i = 0; i < 9; i++) R = max(R, -clamp(coc(textureLod(tLow, uv + vogel(i, 9, .1) * 14. * px, 0.).x), -14., 14.)); R = max(R, abs(c)); if (R < .5) { o = vec4(textureLod(t, uv, 0.).rgb, 0.); return; }
  float near_ = 0.; for (int i = 0; i < TAPS; i++) { vec2 q = vogel(i, TAPS, turn * .25) * R; float l = length(q); vec2 e = uv + q * px; float sc = clamp(coc(textureLod(tLow, e, 0.).x), -14., 14.); float k = sc < 0. ? smoothstep(-1., 1., -sc - l + 1.) : smoothstep(-1., 1., min(sc, max(abs(c), .0)) - l + 1.); vec3 g = min(textureLod(t, e, 0.).rgb, vec3(30)); if (sc < -.5) near_ += k; k *= 1. + lum(g) * .25; s += g * k; w += k; }
  o = vec4(w > 0. ? s / w : textureLod(t, uv, 0.).rgb, sat(max(abs(c), min(R, near_ / float(TAPS) * 2. * R)) - .35)); }`;

const PRINT = `${COMMON} in vec2 uv; layout(location = 0) out vec4 o; uniform highp sampler2D tDepth; uniform vec2 uClip; uniform sampler2D tColour, tBlur, tBloom, tFlare, tMove, tLow, tAir, uDust, uMotes; uniform sampler3D uLut, uLutB; uniform samplerCube uEnvIn; uniform float uStock; uniform vec3 uRoomA, uRoomB, uProbeIn, uLampC, uRoomC; uniform vec4 uLamps[6]; uniform vec2 uOut, uIn; uniform vec4 uLens, uShow, uFx, uGleam; uniform vec2 uDim; uniform vec3 uLean; uniform vec3 uRay[3], uEye, uTint, uSunInC, uScreenC; uniform float uExpose, uTime, uFrame; // lens: bloom, flare, fringe, vignette. show: game light, grain, shutter, sharpen
vec3 film(vec3 c) { c = mat3(.59719, .07600, .02840, .35458, .90834, .13383, .04823, .01566, .83777) * c; c = (c * (c + .0245786) - .000090537) / (c * (.983729 * c + .4329510) + .238081); return sat(mat3(1.60475, -.10208, -.00327, -.53108, 1.10813, -.07276, -.07367, -.00605, 1.07602) * c); }
vec3 plain(vec3 c) { return mix(c / 12.92, pow((c + .055) / 1.055, vec3(2.4)), step(.04045, c)); }
vec3 srgb(vec3 c) { return mix(c * 12.92, 1.055 * pow(max(c, 0.), vec3(1. / 2.4)) - .055, step(.0031308, c)); }
vec3 at(vec2 u) { vec3 c = textureLod(tColour, u, 0.).rgb; if (uFx.x > .5) { vec4 b = textureLod(tBlur, u, 0.); c = mix(c, b.rgb, sat(b.a * 1.2)); } return c; }
vec3 shot(vec2 u) {
  if (uShow.z > 0.) { vec2 v = textureLod(tMove, u, 0.).xy * uShow.z; float l = length(v * uOut); if (l > 1.5) { v *= min(1., 60. / l); float t = ign(gl_FragCoord.xy, uFrame) - .5; vec3 s = vec3(0); for (int i = 0; i < 9; i++) s += min(at(u + v * ((float(i) + t) / 8. - .5)), vec3(40)); return s / 9.; } }
  vec3 c = at(u); if (uShow.w > 0.) { vec2 p = 1. / uOut; vec3 a = textureLod(tColour, u + vec2(p.x, 0), 0.).rgb, b = textureLod(tColour, u - vec2(p.x, 0), 0.).rgb, d = textureLod(tColour, u + vec2(0, p.y), 0.).rgb, e = textureLod(tColour, u - vec2(0, p.y), 0.).rgb, lo = min(min(a, b), min(d, e)), hi = max(max(a, b), max(d, e)); float k = uShow.w * (uFx.x > .5 ? 1. - sat(textureLod(tBlur, u, 0.).a) : 1.); c = clamp(c + (c - (a + b + d + e) * .25) * k, min(lo, c) * .92, max(hi, c) * 1.08); } return c; }
${TUBE}
// The machine's glass, worked out for every dot of the display: the game on the phosphor, the room in the pane,
// the dust upon it, and the air before it. a: how much of it is to be seen here.
// The game itself stays apart until the picture is developed. Film washes a strong light out to cream and leaves a
// weak one its full orange, so a dimmed dot came out richer, which the eye takes for bright. A real dot of this kind is dimmed
// by being lit for less of the time, and the eye takes the mean of what arrives: less light of the very same colour.
// spark: what a dot adds that is lit all the time. on: for how much of the time it is.
vec3 spark = vec3(0); float on = 0.;
// What a lit dot spills on the phosphor and in the glass round it: the game out of focus, without the steps of its small copies.
float soft(vec2 u, int l) { vec2 n = vec2(textureSize(uGame, l)), q = u * n - .5, i = floor(q), f = q - i, a = f * f, b = a * f, w0 = (1. - 3. * f + 3. * a - b) / 6., w1 = (4. - 6. * a + 3. * b) / 6., w3 = b / 6., w2 = 1. - w0 - w1 - w3, s = w0 + w1, p = (i - .5 + w1 / s) / n, k = (i + 1.5 + w3 / (1. - s)) / n;
  return mix(mix(textureLod(uGame, k, float(l)).g, textureLod(uGame, vec2(p.x, k.y), float(l)).g, s.x), mix(textureLod(uGame, vec2(k.x, p.y), float(l)).g, textureLod(uGame, p, float(l)).g, s.x), s.y); }
vec4 tube() {
  vec2 a = uv * 2. - 1.; vec3 ray = uRay[0] * a.x + uRay[1] * a.y + uRay[2]; float s = meet(uEye, ray); vec3 P = uEye + ray * s; vec2 p = P.xy - uTube.xy; float rim = opening(p); vec2 w = raster(p) / (2. * uPic.xy) + .5; float g = pow(lit(w), 2.5);
  if (s < 0. || rim > 0.) return vec4(0); vec2 t = .5 / vec2(textureSize(tLow, 0)); float free = 0.; for (int i = 0; i < 4; i++) { vec2 u = uv + vec2(i & 1, i >> 1) * 2. * t - t; free += step(s - .035, min(textureLod(tLow, u, 0.).x, uClip.x * uClip.y / (uClip.y - textureLod(tDepth, mix(uv, u, .5), 0.).r * (uClip.y - uClip.x)))) * .25; } if (free <= 0.) return vec4(0);
  vec3 v = normalize(ray), n = bulge(p); n = normalize(n + vec3((vec2(vnoise(p * vec2(17., 19.)), vnoise(p * vec2(15., 21.) + 31.)) - .5) * .010, 0.)); vec2 at_ = p / (2. * uPic.zw) + .5;
  vec2 m = textureLod(uMotes, at_, max(0., log2(fwidth(at_.x) * float(textureSize(uMotes, 0).x)))).rg; float left = textureLod(uDust, at_, 0.).r * 2., cover = sat(m.r * left);
  // the room in the glass; where a cloth went over it the shine is a little dull
  vec3 r = reflect(v, n), A = (uRoomB - P) / r, B = (uRoomA - P) / r, M = max(A, B); float fr = .042 + .958 * pow(1. - sat(-dot(v, n)), 5.), dull = m.g; vec3 shine = textureLod(uEnvIn, P + r * max(min(M.x, min(M.y, M.z)), .01) - uProbeIn, .4 + 2.2 * dull).rgb * fr * .6, E = uRoomC * .8, lamp = vec3(0);
  for (int i = 2; i < 6; i++) { vec3 l = uLamps[i].xyz - P; float d2 = dot(l, l); l /= sqrt(d2); float h = sat(dot(n, normalize(l - v))); lamp += uLampC * uLamps[i].w / d2 * sat(dot(n, l)) * (ggx(h, .0007 + .003 / d2) * .010 + (.05 * dull + cover) * ggx(h, .05) * .010); E += uLampC * uLamps[i].w / d2 * sat(l.z) * .30; }
  // now and then the sun finds a way in and lies on the glass for a moment
  vec3 sun = vec3(0); if (uGleam.x > 0.) { float q = p.x - uGleam.y + (p.y + .1) * .62, bar = abs(fract(q / .118 + .5) - .5) * .118, row = abs(fract((p.y - uGleam.z) / .150 + .5) - .5) * .150; sun = uSunInC * uGleam.x * .62 * smoothstep(.245, .150, abs(q)) * (.35 + .65 * smoothstep(.000, .026, bar)) * (.45 + .55 * smoothstep(.000, .030, row)); }
  float halo = .26 * soft(vec2(w.x, 1. - w.y), 1) + .36 * soft(vec2(w.x, 1. - w.y), 2) + .38 * soft(vec2(w.x, 1. - w.y), 3), near = textureLod(uGame, vec2(w.x, 1. - w.y), 3.6).g, wide = textureLod(uGame, vec2(w.x, 1. - w.y), 5.6).g, in_ = smoothstep(.018, -.012, max(abs(w.x - .5) - .5, abs(w.y - .5) - .5));
  float edge = smoothstep(0., -.030, rim), lip = .35 + .65 * smoothstep(0., -.006, rim); vec3 beam = uScreenC * uShow.x, c = beam * ((.056 * halo + .010 * wide) * in_ + .0025 * wide); spark = beam * (.90 + .10 * edge) * (1. - fr) * (1. - cover) * lip; on = g; c += (E + sun * .15) * vec3(.36, .37, .33) * .13 / PI * (.45 + .55 * edge); // grey phosphor behind dark glass
  c = c * (1. - fr) + shine + lamp; vec3 grey = vec3(.56, .50, .42) * ((E + sun * 1.1) / PI + beam * (.030 * near + .018 * wide)); c = mix(c, grey, cover); c *= lip;
  // the air between, smoothed, for it has not been gathered over time here
  vec4 air = vec4(0); for (int i = 0; i < 9; i++) air += textureLod(tAir, uv + vogel(i, 9, ign(gl_FragCoord.xy, uFrame)) * 22. * t, 0.); air /= 9.; if (uFx.y > .5) { c = c * air.a + air.rgb; spark *= air.a; } return vec4(c, free * smoothstep(-.0004, -.0016, rim));
}
vec3 develop(vec3 c) { c = srgb(film(c)); float n = float(textureSize(uLut, 0).x); vec3 k = (c * (n - 1.) + .5) / n; c = textureLod(uLut, k, 0.).rgb; if (uStock > 0.) c = mix(c, textureLod(uLutB, k, 0.).rgb, uStock); return c; }
void main() {
  vec2 q = uv - .5; float r2 = dot(q, q); vec3 c; if (uLens.z > 0. && r2 > .05) { vec2 e = q * (r2 - .05) * uLens.z; c = vec3(shot(uv + e).r, shot(uv).g, shot(uv - e).b); } else c = shot(uv);
  float game = 0.; if (uShow.x > 0.) { vec4 k = tube(); game = k.a * uShow.x; c = mix(c, k.rgb, game); spark *= game * (1. - uLens.x * (1. - .35 * game)); }
  vec3 bl = textureLod(tBloom, uv, 0.).rgb; c = mix(c, bl, uLens.x * (1. - .35 * game));
  if (uLens.y > 0.) { vec3 f = vec3(0); vec2 g = -q; for (int i = 0; i < 4; i++) { float k = .35 + .42 * float(i); vec2 u = .5 + g * k; float w = smoothstep(.55, .1, length(u - .5)); vec3 s = vec3(textureLod(tFlare, u + g * .012, 0.).r, textureLod(tFlare, u, 0.).g, textureLod(tFlare, u - g * .012, 0.).b); f += max(s - 1.4 / uExpose, 0.) * w * (i == 1 ? vec3(.5, .8, 1.) : i == 2 ? vec3(1., .6, .35) : vec3(.8, .9, .6)); } c += f * uLens.y; }
  vec3 much = uExpose * uTint * mix(1., pow(sat(1. - r2 * 1.15), 2.), uLens.w), dark = develop(c * much);
  if (on * game > .002) { vec3 a = plain(dark), b = plain(develop((c + spark) * much)), d = b - a; d = max(mix(vec3(lum(d)), d, mix(1., pow(max(on, .2), -1. / 3.), uDim.y)), 0.); dark = srgb(a + d * (1. + (1. - on) * uLean) * pow(on, uDim.x)); } // as colourful as a full one and never more; a dark yellow would look like olives, so it leans to the red a little
  c = dark;
  float gr = h21(gl_FragCoord.xy * .731 + fract(uTime * 7.31) * 91.7) + h21(gl_FragCoord.yx * .917 + fract(uTime * 5.17) * 57.3) - 1.; float y = lum(c); c += gr * uShow.y * (1. - .7 * game) * (.35 + y) * (1.2 - y);
  o = vec4(c + (h21(gl_FragCoord.xy + fract(uTime) * 61.) - .5) / 255., 1);
}`;

// A film stock for every weather: how shadows and lights lean, how much colour is left.
export function lut({shadow = [0, 0, 0], light = [1, 1, 1], gamma = 1, colour = 1, toe = 0, punch = .28}, n = 32) {
  const d = new Uint8Array(n * n * n * 4); let k = 0;
  for (let b = 0; b < n; b++) for (let g = 0; g < n; g++) for (let r = 0; r < n; r++) {
    let c = [r, g, b].map(v => v / (n - 1)); const l = c[0] * .3 + c[1] * .59 + c[2] * .11, s = (1 - l) ** 2.2;
    c = c.map((v, i) => { v = l + (v - l) * (colour + .12 * (1 - Math.abs(2 * l - 1))); v = v ** gamma; v = Math.max(0, v + punch * v * (1 - v) * (v - .36) * 2.2); v = v * (1 + (light[i] - 1) * l) + shadow[i] * s * l ** .35; return toe + v * (1 - toe); });
    for (let i = 0; i < 3; i++) d[k++] = Math.max(0, Math.min(255, Math.round(c[i] * 255))); d[k++] = 255;
  }
  const t = new T.Data3DTexture(d, n, n, n); t.format = T.RGBAFormat; t.type = T.UnsignedByteType; t.minFilter = t.magFilter = T.LinearFilter; t.unpackAlignment = 1; t.needsUpdate = true; return t;
}

const COPY = `precision highp float; in vec2 uv; precision highp sampler2D; layout(location = 0) out vec4 o; uniform sampler2D t; void main() { o = textureLod(t, uv, 0.); }`;
// Through the eyes of somebody who has had some: two of everything that never quite meet, soft edges, a picture that breathes, and in the end the dark.
// uDaze: how soft (part of the height), how far apart the two are, how far it bends. uDark: how dark it is
const DAZE = `precision highp float; in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D t; uniform vec4 uDaze; uniform vec2 uOut; uniform float uTime, uDark;
vec3 soft(vec2 u, float r, float lod) { vec3 s = vec3(0); for (int i = 0; i < 12; i++) { float a = float(i) * 2.39996, d = sqrt((float(i) + .5) / 12.); vec3 c = textureLod(t, u + r * d * vec2(cos(a) * uOut.y / uOut.x, sin(a)), lod).rgb; s += c * c; } return s / 12.; }
void main() {
  vec2 u = uv + uDaze.z * vec2(sin(uv.y * 5.1 + uTime * .83) + .5 * sin(uv.y * 9.7 - uTime * 1.31), sin(uv.x * 4.3 + uTime * .71)) , m = u - .5; u = .5 + m * (1. - uDaze.z * 3.); float edge = dot(m, m), r = uDaze.x * (.75 + 1.3 * edge), lod = max(0., log2(r * uOut.y * .42 + 1e-6)); vec2 g = uDaze.y * vec2(uOut.y / uOut.x, .16) * vec2(1., sin(uTime * .37));
  vec3 c = soft(u + g * .5, r, lod); if (uDaze.y > .0004) c = mix(c, soft(u - g * .5, r, lod), .46); c = sqrt(max(c, 0.));
  o = vec4(c * (1. - uDark), 1.); }`;
export const SOURCES = [DAZE, COPY, APART, LOW, AO, SSR, SETTLE, AIR, JOIN, TAA, SHRINK, GROW, BLUR, PRINT], LEAN = [DAZE, COPY, LOW, AIR, JOIN, EDGE, SHRINK, GROW, PRINT]; // what a phone never draws it need not make
const HALTON = Array.from({length: 32}, (_, i) => [2, 3].map(b => { let f = 1, r = 0, n = i + 1; while (n) { f /= b; r += f * (n % b); n = Math.floor(n / b); } return r - .5; }));

export class Film {
  constructor(renderer, stage, day) {
    const weather = day.now; this.stocks = {};
    this.R = renderer; this.S = stage; this.n = 0; this.keep = 0; const U = stage.U, s = stage.side, u = this.u = {uRay: U.uRay, uEye: U.uEye, uJit: U.uJit, uClip: {value: new V2()}, uPx: {value: new V2()}};
    const tex = () => ({value: null}); this.t = {tDepth: tex(), tNormal: tex(), tColour: tex(), tMove: tex(), tLow: tex(), tAO: tex(), tSSR: tex(), tAir: tex(), tWind: tex()};
    this.apart = shader(APART, {t: tex(), tDepth: this.t.tDepth, uClip: u.uClip}); this.low = shader(LOW, {...u, ...this.t}); this.ao = shader(AO, {...u, ...this.t, uReach: {value: .32}, SLICES: {value: 2}, STEPS: {value: 4}}); this.ssr = shader(SSR, {...u, ...this.t, uVP0: {value: new T.Matrix4()}, MARCH: {value: 28}}); this.settle = shader(SETTLE, {t: tex(), tOld: tex(), tMove: this.t.tMove, tLow: this.t.tLow, tNormal: this.t.tNormal, uKeep: {value: 0}});
    this.air = shader(AIR, {...u, ...this.t, uShadowIn: s.in.uShadow, uShadowOut: s.out.uShadow, uSunIn: s.in.uSun, uSunOut: s.out.uSun, uSunInC: s.in.uSunC, uSunOutC: s.out.uSunC, uSkyAir: U.uHazeC, uLampC: U.uLampC, uGlow: {value: new V3()}, uFlash: U.uFlash, uLamps: {value: stage.lamps}, uAir: {value: new V4()}, uAir2: {value: new V4()}, uField: {value: new V4(0, 0, 1, 1)}, uTime: U.uTime, uClear: {value: 0}, uCalm: {value: +!!this.S.frugal}, tVeil: tex(), uVeil: {value: 0}, uCells: {value: new V4(1, 1, 1, 1)}, uAt: {value: new V4(0, 0, 0, 1)}, MARCH: {value: 20}});
    this.join = shader(JOIN, {...u, ...this.t, uEnvIn: s.in.uEnv, uEnvOut: s.out.uEnv, uRoomA: {value: ROOM[0]}, uRoomB: {value: ROOM[1]}, uProbeIn: s.in.uProbe, uUse: {value: new V3()}});
    this.taa = shader(TAA, {tNow: tex(), tWas: tex(), tMove: this.t.tMove, tDepth: this.t.tDepth, uIn: {value: new V2()}, uOut: {value: new V2()}, uShake: {value: new V2()}, uKeep: {value: 0}});
    this.edge = shader(EDGE, {tNow: this.taa.uniforms.tNow, uIn: this.taa.uniforms.uIn}); this.shrink = shader(SHRINK, {t: tex(), px: {value: new V2()}, first: {value: 0}}); this.grow = shader(GROW, {t: tex(), u: tex(), px: {value: new V2()}, k: {value: .5}});
    this.focus = {value: new V4(5, 1, 1, 0)}; this.blur = shader(BLUR, {t: tex(), tLow: this.t.tLow, uFocus: this.focus, px: {value: new V2()}, uFrame: {value: 0}, TAPS: {value: 32}});
    this.print = shader(PRINT, {tColour: tex(), tBlur: tex(), tBloom: tex(), tFlare: tex(), tMove: this.t.tMove, tLow: this.t.tLow, tDepth: this.t.tDepth, uClip: u.uClip, uTube: stage.screenU.uTube, uPic: stage.screenU.uPic, uBow: stage.screenU.uBow, uMotes: stage.screenU.uMotes, uScreenC: {value: new V3()}, uDim: {value: new V2(.88, .55)}, uLean: {value: new V3(.115, -.05, -.015)}, uSunInC: s.in.uSunC, uGleam: {value: new V4()}, tAir: this.t.tAir, uGame: stage.screenU.uGame, uLut: tex(), uLutB: tex(), uStock: {value: 0}, uDust: stage.screenU.uDust, uEnvIn: s.in.uEnv, uRoomA: {value: ROOM[0]}, uRoomB: {value: ROOM[1]}, uProbeIn: s.in.uProbe, uLamps: {value: stage.lamps}, uLampC: U.uLampC, uRoomC: {value: new V3()}, uOut: {value: new V2()}, uIn: {value: new V2()}, uLens: {value: new V4()}, uShow: {value: new V4(1, .035, 0, .35)}, uFx: {value: new V4()}, uRay: U.uRay, uEye: U.uEye, uTint: {value: new V3(1, 1, 1)}, uExpose: {value: 1}, uTime: U.uTime, uFrame: {value: 0}});
    this.daze = shader(DAZE, {t: tex(), uDaze: {value: new V4()}, uDark: {value: 0}, uOut: {value: new V2()}, uTime: U.uTime}); this.dress(day); this.empty = new T.Camera(); this.copy = shader(COPY, {t: tex()});
  }
  stock(name) { return this.stocks[name] ||= lut(WEATHER[name].stock, this.S.frugal ? 16 : 32); }
  // the air, the lens and the film stock follow the weather
  dress(day) { const n = day.now, a = this.air.uniforms, p = this.print.uniforms; a.uGlow.value.set(...n.glow); a.uAir.value.set(...n.air); a.uAir2.value.set(...n.air2); a.uAir2.value.z = this.blown = (this.blown || 0) + (this.S.dt || 0) * n.air2[1]; /* how far the haze has drifted */ p.uLens.value.set(...n.lens); p.uTint.value.set(...n.tint); p.uLut.value = this.stock(day.stocks[0]); p.uLutB.value = this.stock(day.stocks[1]); p.uStock.value = day.stocks[2]; }
  setTier(t) {
    const whole = !this.S.frugal; this.tier = t; this.use = {ao: whole && t > 1, ssr: whole && t > 1, air: t > 0, blur: whole && t > 2, shutter: whole && t > 1, taa: whole}; // nothing of a phone's picture is found by rays in it, and nothing is kept
    const set = (m, d) => { for (const k in d) m.uniforms[k].value = d[k]; };
    set(this.ao, {SLICES: t > 4 ? 3 : 2, STEPS: [2, 2, 3, 4, 4, 6][t]}); set(this.ssr, {MARCH: [8, 8, 16, 24, 32, 48][t]}); set(this.air, {MARCH: [4, 5, 8, 14, 22, 36][t]}); set(this.blur, {TAPS: [8, 8, 16, 24, 40, 56][t]});
    this.join.uniforms.uUse.value.set(+this.use.ao, +this.use.ssr, this.use.air ? whole ? 1 : 2 : 0); this.print.uniforms.uFx.value.set(+this.use.blur, +this.use.air, 0, 0);
  }
  size(W, H, scale) {
    const w = Math.max(64, Math.round(W * scale)), h = Math.max(64, Math.round(H * scale)), lean = this.S.frugal, {use} = this, sort = lean ? `${use.ao}${use.ssr}${use.air}` : ''; if (this.W === W && this.H === H && this.w === w && this.h === h && this.sort === sort) return; const out = this.W !== W || this.H !== H;
    const light = lean ? {type: T.UnsignedInt101111Type, format: T.RGBFormat} : {}; // a phone keeps light in half the room wherever nothing is gathered in it: nobody asks these pictures for more than three colours
    Object.assign(this, {W, H, w, h, sort}); for (const k of ['Z', 'P', 'G', 'L', 'lowT', 'aoT', 'ssrT', 'airT']) this[k]?.dispose(); for (const t of this.calm || []) t.dispose(); this.depth?.dispose();
    this.depth = new T.DepthTexture(w, h, T.UnsignedIntType); this.depth.minFilter = this.depth.magFilter = T.NearestFilter;
    if (lean) { this.P = null; this.G = open(w, h, this.depth); } else { this.P = sealed(w, h, this.depth); this.apart.uniforms.t.value = this.P.texture; this.G = target(w, h, {count: 3}); this.G.textures[2].format = T.RGFormat; for (const i of [1, 2]) this.G.textures[i].minFilter = this.G.textures[i].magFilter = T.NearestFilter; }
    this.L = target(w, h, {...light, depthBuffer: true}); this.L.depthTexture = this.depth; const Z = this.Z = lean ? this.L : target(w, h, {depthBuffer: true, count: 2}); if (!lean) { Z.textures = [this.L.texture, this.G.textures[2]]; Z.depthTexture = this.depth; } /* the picture and its movement, for what is drawn into it late. A phone does not ask how anything moved */ for (const t of new Set([this.P, this.G, this.L, Z])) if (t) this.R.initRenderTarget(t); const a = Math.ceil(w / 2), b = Math.ceil(h / 2), part = (on, o) => lean && !on ? target(1, 1, o) : target(a, b, o); // and has none for what it does not draw
    this.lowT = target(a, b, {type: T.FloatType, format: lean ? T.RedFormat : T.RGBAFormat, minFilter: T.NearestFilter, magFilter: T.NearestFilter}); this.aoT = part(use.ao, {type: T.UnsignedByteType, format: T.RedFormat}); this.ssrT = part(use.ssr); this.calm = [part(use.ssr), part(use.ssr)]; this.held = 0; this.airT = part(use.air);
    if (out) { for (const t of [...(this.hist || []), ...(this.chain || []), ...(this.up || []), this.blurT, this.M]) t?.dispose(); this.M = target(W, H, light); this.hist = lean ? [] : [target(W, H), target(W, H)]; this.chain = []; this.up = []; let x = W, y = H; for (let i = 0; i < 7 && Math.min(x, y) > 6; i++) { x = Math.ceil(x / 2); y = Math.ceil(y / 2); this.chain.push(target(x, y, light)); this.up.push(target(x, y, light)); } this.blurT = this.S.frugal ? target(1, 1) : target(Math.ceil(W / 2), Math.ceil(H / 2)); /* no phone blurs what is out of focus */ this.keep = 0; }
    const v = this.t; v.tDepth.value = this.depth; v.tColour.value = this.S.behind.value = this.G.textures[0]; v.tNormal.value = this.G.textures[lean ? 0 : 1]; v.tMove.value = lean ? null : this.G.textures[2]; v.tLow.value = this.lowT.texture; v.tAO.value = this.aoT.texture; v.tSSR.value = this.ssrT.texture; v.tAir.value = this.airT.texture; this.u.uPx.value.set(1 / a, 1 / b);
  }
  // what the beer is drawn into first. On a phone there is none until there is a beer
  get packed() { return this.P ||= sealed(this.w, this.h, this.depth); }
  // one picture
  roll(eye, {expose, shutter = 0, time, mark = () => {}}) {
    const {R, S, w, h, W, H, use} = this, U = S.U, n = this.n++, j = HALTON[n % (this.w < this.W ? 32 : 16)], jx = use.taa ? j[0] * 2 / w : 0, jy = use.taa ? j[1] * 2 / h : 0;
    U.uJit.value.set(jx, jy, use.taa ? n % 64 : 0, time); this.u.uClip.value.set(eye.near, eye.far); const vp = eye.jittered.copy(eye.lens); vp.elements[8] -= jx; vp.elements[9] -= jy; vp.multiply(eye.view);
    S.aim(eye, vp); R.setRenderTarget(use.taa ? this.P : this.G); R.setClearColor(0, 1); R.clear(); R.render(S.scene, this.empty); mark('scene'); if (use.taa) pass(R, this.apart, this.G);
    pass(R, this.low, this.lowT); if (use.ao) { pass(R, this.ao, this.aoT); mark('ao'); } if (use.ssr) { this.ssr.uniforms.uVP0.value.copy(eye.vp); pass(R, this.ssr, this.ssrT); const [x, y] = this.calm, e = this.settle.uniforms; e.t.value = this.ssrT.texture; e.tOld.value = y.texture; e.uKeep.value = this.keep && this.held ? .92 : 0; this.held = 1; pass(R, this.settle, x); this.t.tSSR.value = x.texture; this.calm = [y, x]; mark('ssr'); } else this.held = 0; if (use.air) { pass(R, this.air, this.airT); mark('air'); }
    pass(R, this.join, this.L); R.setRenderTarget(this.L); R.render(S.late, this.empty);
    if (S.front.visible) { this.copy.uniforms.t.value = this.L.texture; pass(R, this.copy, this.M); S.seen.value = this.M.texture; S.haze.value = this.airT.texture; S.hazy.value = +use.air; R.setRenderTarget(this.L); R.render(S.front, this.empty); } mark('join'); // the windows to the street show the finished picture of the room
    if (this.glass?.on) { this.glass.draw(this, eye); mark('glass'); }
    const [a, b] = this.hist, t = this.taa.uniforms; t.tNow.value = this.L.texture; t.uIn.value.set(w, h); if (use.taa) { t.tWas.value = b.texture; t.uOut.value.set(W, H); t.uShake.value.set(j[0], j[1]); t.uKeep.value = this.keep; this.keep = 1; pass(R, this.taa, a); this.hist = [b, a]; } else pass(R, this.edge, this.M); mark('taa');
    let a0 = use.taa ? a : this.M; if (this.bits) { if (use.taa) { this.copy.uniforms.t.value = a.texture; pass(R, this.copy, this.M); } for (const m of this.bits.children) m.material.uniforms.uVP.value = eye.vp; R.setRenderTarget(this.M); R.render(this.bits, this.empty); a0 = this.M; mark('bits'); }
    const c = this.chain, q = this.shrink.uniforms; c.forEach((to, i) => { const from = i ? c[i - 1] : a0; q.t.value = from.texture; q.px.value.set(1 / from.width, 1 / from.height); q.first.value = i ? 0 : 1; pass(R, this.shrink, to); });
    if (use.blur) { const x = this.blur.uniforms; x.t.value = c[0].texture; x.px.value.set(2 / W, 2 / H); x.uFrame.value = n % 64; pass(R, this.blur, this.blurT); }
    const g = this.grow.uniforms; let big = c.at(-1); for (let i = c.length - 2; i >= 0; i--) { g.t.value = big.texture; g.u.value = c[i].texture; g.px.value.set(1 / big.width, 1 / big.height); g.k.value = i ? .62 : .75; pass(R, this.grow, this.up[i]); big = this.up[i]; } mark('lens');
    const p = this.print.uniforms; p.tColour.value = a0.texture; p.tBlur.value = this.blurT.texture; p.tBloom.value = big.texture; p.tFlare.value = this.up[Math.min(2, this.up.length - 2)].texture; p.uOut.value.set(W, H); p.uIn.value.set(w, h); p.uExpose.value = expose; p.uShow.value.z = use.shutter ? shutter : 0; p.uFrame.value = use.taa ? n % 64 : 0; const z = this.daze.uniforms, hazy = z.uDaze.value.x > 1e-4 || z.uDark.value > 0; if (hazy && (!this.seen || this.seen.width !== W || this.seen.height !== H)) { this.seen?.dispose(); this.seen = target(W, H, {type: T.UnsignedByteType, minFilter: T.LinearMipmapLinearFilter, generateMipmaps: true}); } if (!hazy && this.seen && S.frugal) { this.seen.dispose(); this.seen = null; } pass(R, this.print, hazy ? this.seen : null); if (hazy) { z.t.value = this.seen.texture; z.uOut.value.set(W, H); pass(R, this.daze, null); } mark('print');
  }
}

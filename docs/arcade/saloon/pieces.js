// The things that are not made of boards: window panes, bottles, lamp glass, flames, the game's
// picture, the sky, and the shadows of everything.
import {COMMON, SEAL, BACK, PANES, LYING, PACKING} from './glsl.js';
import {BOX, SAMPLE} from './fire.js';
import {FROST} from './frost.js';
import {MIST} from './mist.js';

const OUT = SEAL;
const MOVE = `vec2 moved(vec4 now, vec4 old, vec2 jit) { return (now.xy / now.w - jit - old.xy / old.w) * .5; }`;

export const SHADOW_VERTEX = `precision highp float; in vec4 aP; uniform vec4 uBox; uniform mat4 modelMatrix, uLight;
#ifdef PACKED
uniform float uDeepSnow;
#endif
${LYING}void main() { vec4 p = vec4(aP.xyz * uBox.w + uBox.xyz, 1.);
${PACKING}#endif
  gl_Position = uLight * modelMatrix * p; gl_Position.z = max(gl_Position.z, -1.); }`;
export const SHADOW_FRAGMENT = `precision mediump float; out vec4 o; void main() { o = vec4(1); }`;

export const DARK_VERTEX = `precision highp float; in vec4 aP; uniform mat4 uLight; void main() { gl_Position = uLight * vec4(aP.xyz, 1.); }`;
export const DARK_FRAGMENT = `precision highp float; ${OUT} void main() { o0 = vec4(.0015, .0012, .001, 1); o1 = vec4(0, 0, 1, -1); o2 = vec4(0); seal(); }`;

// two skies, and how far the one has turned into the other
// At night there is no colour in a photograph of an evening, and there are stars where it is clear.
const STARS = `uniform vec4 uNight; vec3 dark(vec3 c, vec3 d, float high) { if (uNight.x <= 0.) return c; c = mix(c, lum(c) * vec3(.62, .92, 1.75), uNight.x * .90); if (uNight.y > 0. && high > 0.) { vec3 i = floor(d), f = fract(d) - .5; float h = h21(i.xy + i.z * 37.7), s = h21(i.yx * 1.7 + i.z * 11.3); vec3 p = f - (vec3(h21(i.xy + 3.1), h21(i.xy + 7.7), h21(i.xy + 5.3)) - .5) * .7; c += vec3(.80, .92, 1.15) * smoothstep(.80, 1., h) * exp(-dot(p, p) * 420.) * (.03 + .24 * s * s * s) * uNight.y * high; } return c; }`;
const SKIES = `${STARS}uniform sampler2D uSky, uSkyB; uniform vec3 uSkyC, uSkyD, uTurn; vec3 skyAt(vec3 d, float lod) { vec3 c = unlog(textureLod(uSky, equi(d, uTurn.x), lod).rgb) * uSkyC; if (uTurn.z > 0.) c = mix(c, unlog(textureLod(uSkyB, equi(d, uTurn.y), lod).rgb) * uSkyD, uTurn.z); return dark(c, d * 60., smoothstep(.0, .25, d.y)); }`;
export const SKY_VERTEX = `precision highp float; in vec3 position; out vec2 at; void main() { at = position.xy; gl_Position = vec4(position.xy, 1., 1.); }`;
export const SKY_FRAGMENT = `${COMMON}${OUT}${SKIES} in vec2 at; uniform vec3 uRay[3], uFlash; uniform vec4 uHaze; uniform mat4 uWas; uniform vec4 uJit;
uniform sampler2D uWide, uWideB; uniform vec4 uPan; const vec2 BAND = vec2(40. / 180., 75. / 180.), WIDE = vec2(11. / 14., 2. / 14.); // uPan: how much of the way round is seen, whether it is unrolled, whether the large pictures are here
vec3 wide(sampler2D t, sampler2D low, vec3 d, float turn) { vec2 q = equi(d, turn), k = fwidth(vec2(atan(d.x, -d.z) / 6.2831853, q.y)); float y = (q.y - BAND.x) / BAND.y, in_ = uPan.z * smoothstep(0., .05, y) * smoothstep(1., .95, y); vec3 c = textureLod(low, q, 0.).rgb; return in_ > 0. ? mix(c, textureLod(t, vec2(q.x, y), max(0., log2(max(k.y, 1e-6) * 2048.))).rgb * WIDE.x + WIDE.y, in_) : c; }
// The land beside the house is far away, so it need not follow the flat picture of the camera, which draws the edges of a
// very wide window out to many times their size. It is unrolled like a painted panorama: a step to the side, a step round
vec3 round_(vec3 d) { if (uPan.y < .5) return d; float a = atan(uRay[2].x, -uRay[2].z), s = sin(a), c = cos(a); vec3 e = vec3(c * d.x + s * d.z, d.y, -s * d.x + c * d.z); e /= max(-e.z, .02); float b = e.x * uPan.x + a; return normalize(vec3(sin(b), e.y * uPan.x + (1. - uPan.x) * .06, -cos(b))); }
void main() { vec3 flat_ = normalize(uRay[0] * at.x + uRay[1] * at.y + uRay[2]), d = round_(flat_); vec3 c = unlog(wide(uWide, uSky, d, uTurn.x)) * uSkyC; if (uTurn.z > 0.) c = mix(c, unlog(wide(uWideB, uSkyB, d, uTurn.y)) * uSkyD, uTurn.z); c = dark(c, d * 60., smoothstep(.0, .25, d.y)) * uFlash; c = mix(c, uHaze.rgb * uFlash, uHaze.w * exp(-max(d.y, 0.) * 3.)); o0 = vec4(c, 1); o1 = vec4(0, 0, 1, -1); vec4 w = uWas * vec4(flat_ * 1e3, 0.); o2 = vec4((at - uJit.xy - w.xy / w.w) * .5, 0, 0); seal(); }`;

// ---- panes. What stands behind the bar's windows is a photograph of the weather; what runs down them is not.
export const PANE_VERTEX = `precision highp float; in vec3 aP; in vec4 aW, aS; uniform mat4 uVP, uWas; out vec3 vP; out vec4 vW, vNow, vOld, vS; void main() { vP = aP; vW = aW; vS = aS; gl_Position = uVP * vec4(aP, 1); vNow = gl_Position; vOld = uWas * vec4(aP, 1); }`;
// slope, whether there is water, and where some ran not long ago
const DROPS = `uniform sampler2D uWater; vec4 drops(vec2 p) { return texture(uWater, p); }`;
export const ALLEY_FRAGMENT = `${COMMON}${OUT}${MOVE}${DROPS}${FROST}${STARS} in vec3 vP; in vec4 vW, vNow, vOld, vS;
uniform sampler2D uView, uViewB; uniform samplerCube uEnv; uniform vec3 uLook[3], uEye, uViewC, uViewD, uTurn, uFlash, uHazeC, uRoomA, uRoomB, uProbe; uniform vec4 uJit, uKind, uZoom, uZoomB, uBolt; uniform float uEnvGain; // rain, snow, fog, dust
${MIST}
vec2 look(vec4 z, vec2 a) { vec2 u = z.xy + a * vec2(.75, -1.) * z.z; return vec2(abs(mod(u.x + 1., 2.) - 1.), clamp(u.y, .002, .998)); }
vec3 view(vec2 a, float lod) { vec3 c = unlog(textureLod(uView, look(uZoom, a), lod).rgb) * uViewC; if (uTurn.z > 0.) c = mix(c, unlog(textureLod(uViewB, look(uZoomB, a), lod).rgb) * uViewD, uTurn.z); return c; }
void main() {
  vec3 v = normalize(vP - uEye); vec2 a = vec2(dot(v, uLook[0]), dot(v, uLook[1])) / max(dot(v, uLook[2]), .05); float t = uJit.w;
  float win = floor(vW.z * .1 + .01), sash = floor(vW.w * .1 + .01); vec2 g = vW.xy, whole = vW.zw - 10. * vec2(win, sash), wob = vec2(fbm(g * vec2(5., 2.2) + win * 9.) - .47, fbm(g * vec2(3., 6.) + 40. + win * 5.) - .47); vec2 b = a + wob * .012; float lod = .6; float cols = whole.x > 2. ? 4. : 3.; vec4 ice = frost(g, whole, cols, win + 1., 2.4); lod += 3.2 * ice.x; b += ice.zw * .05;
  vec4 d = drops(vS.zw); float mild = breath(g, whole, cols, win + 1., d) * (1. - ice.x); lod += 3.4 * mild; b -= d.xy * d.z * .20; lod = mix(lod + 1.3 * uKind.x, .4, max(d.z, d.w)); // a drop shows the world the wrong way up
  vec3 c = view(b, lod);
  float low = smoothstep(.25, -.25, b.y);
  { float y = b.y - .015, band = exp(-y * y * (y > 0. ? 34. : 160.)), streak = .55 + .9 * fbm(vec2(b.x * 5. + t * .006, b.y * 34.)); c *= 1. / (.80 + lum(c) * 1.05); // warm where the sun went, then pale, then the blue of the coming night
      vec3 hue = uDusk / max(max(uDusk.r, uDusk.g), max(uDusk.b, .001)), high = mix(vec3(.90, .97, 1.10), mix(vec3(.80, .92, 1.16), vec3(.52, .66, 1.02), smoothstep(.10, .42, y)), max(uZoomB.w, uNight.x)), warm = mix(hue * 1.15 + .08, vec3(1.10, .98, .80), smoothstep(.03, .17, y + .05 * (streak - 1.))); c = mix(c, (lum(c) * .72 + c * .28) * mix(warm, high, smoothstep(.10, .30, y + .06 * (streak - 1.))) * 1.12, uMistK.y * .82);
      c += uDusk * band * streak * (.30 + .75 * exp(-sq(b.x - .12) * 3.)); // the last light, never the same colour twice
    if (uMistK.z > 0.) { float far = .030 + .075 * (fbm(vec2(b.x * 5., 3.)) - .33), near = -.004 + .070 * (fbm(vec2(b.x * 13., 9.)) - .25) + .010 * abs(vnoise(vec2(b.x * 210., 1.)) - .4), e = .0035; vec3 k = c; c = mix(c, k * .50 + uHazeC * .05, smoothstep(e, -e, b.y - far) * uMistK.z); c = mix(c, k * .20 + uHazeC * .03, smoothstep(e * .5, -e * .5, b.y - near) * uMistK.z); } // hills, where the picture has none
    if (uMarch > 0) { vec4 m = mist(uEye, normalize(v + (uLook[0] * wob.x + uLook[1] * wob.y) * .012), uLook[0], uLook[2], uHazeC * .15 + uDusk * .14, uHazeC * .46 + uDusk * 1.25, t); c = c * m.a + m.rgb; } }
  c = dark(c, vec3(b * 95., 3.), smoothstep(.10, .24, b.y) * (1. - ice.x) * step(lod, 2.6)); // stars above the hills
  if (uNight.z > 0.) { vec2 k = (b - vec2(.085, -.012)) * vec2(1., 1.25); float r = dot(k, k); c += vec3(1., .42, .10) * uNight.z * (2.2 * exp(-r * 90000.) + .16 * exp(-r * 2600.)); } // and one fire down there, while the company rests
  if (uKind.z > 0.) { float f = fbm(vec2(b.x * 3. + t * .03, b.y * 5. - t * .008)) * .9 + .25; c = mix(c, uHazeC * .42, sat(uKind.z * f * (.35 + .55 * low))); }
  if (uKind.w > 0.) { float f = fbm(vec2(b.x * 4. + t * .55, b.y * 9. + sin(t * .3))) + .5 * fbm(vec2(b.x * 14. + t * 1.4, b.y * 24.)); c = mix(c, uHazeC * .40, sat(uKind.w * (f - .22) * (.55 + .7 * low))); }
  if (uZoom.w > 0.) { vec3 c0 = c; // the storm breaks, far off, where the sun went down
    vec2 k = (b - vec2(.012, -.030)) * vec2(13., 21.); float cloud = fbm(vec2(b.x * 26. + t * .012, b.y * 95.)), low_ = smoothstep(-.085, -.05, b.y); c *= mix(.62, 1.25, cloud) * vec3(.80, .92, 1.08);
    c += (vec3(1., .40, .10) * exp(-dot(k, k) * .55) * (.35 + 1.5 * cloud * cloud) + vec3(1., .74, .36) * 1.5 * exp(-dot(k, k) * 5.)) * low_ * vec3(.50, .42, .36) * uZoomB.w; c = mix(c, uHazeC * .45, .16 + .2 * low); c = mix(c0, c, uZoom.w);
    if (uBolt.z > 0.) { float y = b.y * 7., x = b.x - uBolt.x, w = (fbm(vec2(y * 1.3, uBolt.y)) - .47) * .30 + (vnoise(vec2(y * 6., uBolt.y + 9.)) - .5) * .035, k2 = abs(x - w), up = smoothstep(-.10, -.04, b.y); c += uBolt.z * up * (vec3(5.5, 6.2, 8.5) * smoothstep(.0045, .0008, k2) + vec3(.35, .42, .75) * exp(-k2 * 26.)); } }
  c *= uFlash;
  // old glass: dirt in the corners, frost when it is cold, and the room in it
  vec2 e2 = min(vS.xy, 1. - vS.xy) * vec2(1.3, .85); float e = min(e2.x, e2.y), dirt = smoothstep(.20, 0., e + .10 * fbm(g * 22.)) * .5 + .10 * fbm(g * 9.); c = mix(c, lum(c) * vec3(.42, .36, .28), dirt * .75); if (mild > 0.) c = mix(c, view(b, 6.) * vec3(.62, .64, .66) + (uViewC * vec3(.30, .33, .36) + uHazeC * .055) * uFlash, mild * .84);
  if (ice.x > 0.) c = mix(c, view(b, 5.5) * .40 + uViewC * vec3(.86, .94, 1.06) * (.18 + 3.0 * ice.y * ice.y + .6 * ice.y + 1.6 * (ice.z + ice.w)), ice.x * .96);
  c = mix(c, lum(c) * vec3(.95, 1., 1.07), uMistK.w); // a closed sky has no colour of its own
  vec3 n = normalize(vec3(1., wob.y * .10, -wob.x * .10)); if (d.z > 0.) n = normalize(n + vec3(0, d.y, -d.x) * .75 * d.z);
  vec3 r = reflect(v, n), A = (uRoomB - vP) / r, B = (uRoomA - vP) / r, m = max(A, B); float k = min(m.x, min(m.y, m.z)), fr = .04 + .96 * pow(1. - sat(-dot(v, n)), 5.); c *= 1. - d.z * .42 * smoothstep(.25, .95, length(d.xy)) * (.5 + .5 * d.y); vec3 q = vP + r * max(k, .01) - uProbe;
  o0 = vec4(c * (1. - fr) + textureLod(uEnv, q, .8).rgb * uEnvGain * fr, 1); o1 = vec4(oct(n), .05, -1); o2 = vec4(moved(vNow, vOld, uJit.xy), 0, 0); seal();
}`;
// The two windows to the street are looked through: tBehind is the picture as it stands without them. Everything that is
// on the glass only moves the point on the pane where one looks through, so nothing beside the window gets into it.
export const STREET_FRAGMENT = `${COMMON}${DROPS}${FROST}${SKIES} layout(location = 0) out vec4 o0; in vec3 vP; in vec4 vW, vNow, vOld, vS;
uniform sampler2D tBehind, tHaze; uniform float uHazy; uniform mat4 uVP; uniform vec3 uEye, uFlash; uniform vec4 uJit, uKind, uHaze; uniform int uPath; const vec2 PANE = vec2(1.28, .645);
vec3 through(vec2 m) { m = clamp(vS.xy + m / PANE, vec2(.004, .008), vec2(.996, .992)) - vS.xy; vec4 q = uVP * vec4(vP + vec3(m * PANE, 0.), 1.); return textureLod(tBehind, q.xy / q.w * .5 + .5, 0.).rgb; }
void main() {
  vec3 v = normalize(vP - uEye); float win = floor(vW.z * .1 + .01), sash = floor(vW.w * .1 + .01); vec2 g = vW.xy, whole = vW.zw - 10. * vec2(win, sash), wave = vec2(fbm(g * vec2(4., 2.) + win * 7.) - .47, fbm(g * vec2(2., 5.) + 30. + sash * 3.) - .47); vec3 n = normalize(vec3(wave * .09, 1.));
  vec4 d = drops(vS.zw); n = normalize(n - vec3(d.xy * .62, 0) * d.z); float mild = breath(g, whole, 2., win + 5., d); vec4 ice = frost(g, whole, 2., win + 5., 1.); mild *= 1. - ice.x;
  // old glass bends a little, a drop turns the room upside down, ice breaks it up; breath and ice blur it
  vec2 off = wave * .030 - d.xy * d.z * .34 + ice.zw * .16; float wide = (.050 * mild + .085 * ice.x + .012 * uKind.w) * (1. - .9 * max(d.z, d.w)), px = length(fwidth(vP.xy)); vec3 c;
  if (wide < px) c = through(off); else { vec3 s = vec3(0); float W = 0., turn = ign(gl_FragCoord.xy, uJit.z); int N = uPath; for (int i = 0; i < N; i++) { vec3 e = through(off + vogel(i, N, turn) * wide); float w = 1. / (1. + .5 * lum(e)); s += e * w; W += w; } c = s / W; }
  // what hangs in the street hangs before the glass: it is taken off the picture of the room, and laid over the pane when that is done
  vec4 air = uHazy > .5 ? textureLod(tHaze, vNow.xy / vNow.w * .5 + .5, 0.) : vec4(0, 0, 0, 1); air.a = max(air.a, .02); c = max(c - air.rgb, 0.) / air.a;
  c *= vec3(.95, .975, .95); c *= 1. - d.z * .40 * smoothstep(.25, .95, length(d.xy)) * (.5 + .5 * d.y);
  vec2 e2 = min(vS.xy, 1. - vS.xy) * vec2(1.3, .9); float e = min(e2.x, e2.y), dirt = smoothstep(.13, 0., e + .10 * fbm(g * 20.)) * .55 + .09 * fbm(g * 8.); c = mix(c, uSkyC * vec3(.09, .075, .055) + lum(c) * .3, dirt * .6);
  c = mix(c, c * .72 + uSkyC * vec3(.075, .085, .095), mild * .80); c = mix(c, c * .30 + uSkyC * vec3(.30, .34, .40) * (.38 + .95 * ice.y + 1.2 * (ice.z + ice.w)), ice.x * .92); if (uKind.w > 0.) c = mix(c, uSkyC * vec3(.22, .13, .06), .28 * (.5 + fbm(g * 5.)));
  // and the street lies on it, faint where one looks straight in
  vec3 r = reflect(v, n), sky = skyAt(r, 1.2); sky = mix(sky, uHaze.rgb, uHaze.w * exp(-max(r.y, 0.) * 3.)) * uFlash; float fr = (.075 + .925 * pow(1. - sat(-dot(v, n)), 5.)) * (1. - .8 * ice.x) * (1. - .5 * mild);
  o0 = vec4((c * (1. - fr) + sky * fr) * air.a + air.rgb, 1);
}`;

// ---- bottles: thick glass, drink inside, the room bent through both
export const BOTTLE_VERTEX = `precision highp float; in vec4 aP; in vec2 aN; in vec4 iA, iB, iC, iD, iW; in vec2 iT; uniform vec4 uBox; uniform mat4 uVP, uWas; out vec3 vP, vN, vO; out vec4 vNow, vOld; flat out float vT, vS; flat out vec4 vW;
vec3 unoct(vec2 e) { vec3 n = vec3(e, 1. - abs(e.x) - abs(e.y)); if (n.z < 0.) n.xy = (1. - abs(n.yx)) * vec2(n.x < 0. ? -1. : 1., n.y < 0. ? -1. : 1.); return normalize(n); }
void main() { mat4 M = mat4(iA, iB, iC, iD); vO = aP.xyz * uBox.w + uBox.xyz; vec4 w = M * vec4(vO, 1); vP = w.xyz; vN = mat3(M) * unoct(aN); vT = iT.x; vS = iT.y; vW = iW; gl_Position = uVP * w; vNow = gl_Position; vOld = uWas * w; }`;
export const BOTTLE_FRAGMENT = `${COMMON}${OUT}${MOVE} in vec3 vP, vN, vO; in vec4 vNow, vOld; flat in float vT, vS; flat in vec4 vW;
uniform samplerCube uEnv; uniform vec3 uEye, uRoomA, uRoomB, uProbe, uLampC; uniform vec4 uLamp[4], uJit, uForm; uniform float uEnvGain, uLift;
vec3 env(vec3 r, float lod) { vec3 a = (uRoomB - vP) / r, b = (uRoomA - vP) / r, m = max(a, b); return textureLod(uEnv, vP + r * max(min(m.x, min(m.y, m.z)), .01) - uProbe, lod).rgb * uEnvGain; }
void main() {
  vec3 v = normalize(uEye - vP), n = normalize(vN); if (dot(n, v) < 0.) n = normalize(n - 1.02 * dot(n, v) * v); float nv = sat(dot(n, v)), y = vO.y, an = atan(vO.z, vO.x), py = fwidth(y), wide; { vec3 da = dFdx(n), db = dFdy(n); wide = min(.5 * (dot(da, da) + dot(db, db)), .18); } /* a glint thinner than a pixel is spread over it, or it would sparkle */ int t = int(vT + .5); float R = length(vO.xz);
  vec3 lampE = vec3(0), hi = vec3(0); for (int i = 0; i < 4; i++) { vec3 l = uLamp[i].xyz - vP; float d2 = dot(l, l); l /= sqrt(d2); float nl = dot(n, l), e = uLamp[i].w / d2; lampE += uLampC * e * (.35 + .65 * sat(nl)) * .5; if (nl > 0.) { float h = sat(dot(n, normalize(v + l))); hi += uLampC * e * ggx(h, .0012 + .002 / d2 + wide) * .012 * nl; } }
  vec3 amb = textureLod(uEnv, n, 6.).rgb * uEnvGain * .7; vec3 E = amb + lampE / PI, c; float rough = .05, spec;
  bool cork = y > uForm.x, label = !cork && y > uForm.y && y < uForm.z && t != 4 && vS < .40 && abs(an - 1.2 * (vS - .4)) < 1.25;
  if (cork) { c = vec3(.30, .17, .08) * (.6 + .7 * vnoise(vO.xy * 700.)) * E; rough = .8; spec = .01; if (t == 1 || t == 5) c = (vS > .5 ? vec3(.24, .02, .015) : vec3(.05, .04, .03)) * E + hi * .4; }
  else if (label) { vec2 q = vec2(an * R, y); float edge = min(min(y - uForm.y, uForm.z - y), (1.25 - abs(an - 1.2 * (vS - .4))) * R), ink = smoothstep(.0008, .0004, abs(edge - .0042)) + .7 * smoothstep(.0006, .0003, abs(edge - .0062)), mid = (y - uForm.y) / (uForm.z - uForm.y); float art = smoothstep(.3, .2, length(vec2((an - 1.2 * (vS - .4)) * .55, mid - .5))) * (.5 + .5 * sin(length(vec2(an * 1.4, mid * 3.)) * 40. + vS * 9.)); vec3 paper = mix(vec3(.62, .47, .27), vec3(.40, .26, .12), fbm(q * 90.) * .9 + .4 * smoothstep(.006, 0., edge)); paper = mix(paper, vS > .4 ? vec3(.17, .03, .02) : vec3(.05, .055, .04), sat(ink + art * .55) * .8); c = paper * E; rough = .7; spec = .02; }
  else {
    float full = uForm.w * (.45 + .55 * vS), top = full - dot(vO.xz, vW.xz) / max(vW.y, .35) + vW.w * .0032 * (sin(an * 2. + uJit.w * 23.) + .6 * sin(an * 5. - uJit.w * 31.)); top = clamp(top, .004, uForm.x - .01); bool wet = y < top; /* the drink keeps level while the bottle does not */ vec3 drink = t == 0 || t == 4 ? vec3(.97, .70, .24) : t == 1 ? vec3(.93, .95, .92) : t == 5 ? vec3(.88, .36, .10) : vec3(.93, .78, .34), glass = t == 2 ? vec3(.26, .52, .17) : t == 3 ? vec3(.46, .17, .045) : vec3(.90, .95, .92);
    vec3 r = reflect(-v, n), f = refract(-v, n, wet ? 1. / 1.34 : 1. / 1.08); f = normalize(f - n * (wet ? .30 : .04) * dot(f, n)); float path = wet ? (.25 + 1.5 * nv) * R / .036 : 0.;
    vec3 through = pow(glass, vec3(.5 + .8 * (1. - nv))) * pow(drink, vec3(path)); float ln = smoothstep(.0022 + py, .0008, abs(y - top)) * .0022 / (.0022 + py); // the ring where the drink meets the glass
    // a full bottle is a lens: the light it gathers stands in it as a bright band beside a dark one, never as an even glow
    float s = dot(n, normalize(vec3(v.z, 0, -v.x))), core = exp(-pow((s - .20 - .10 * sin(vS * 40.)) / .25, 2.)) + .34 * exp(-pow((s + .50) / .13, 2.)), low = 1. - sat(y / max(top, .01)), swirl = mix(.62, 1.30, fbm(vec2(an * 1.7 + vS * 31., y * 30. + vS * 7.))), foot = smoothstep(.012, .004, y);
    core *= swirl * (.55 + .85 * low * low + .25 * smoothstep(.12, 0., low)); core = mix(core, .55 + .6 * abs(s), foot); vec3 deep = pow(drink, vec3(1.3 + 2.7 * sat(1. - core)));
    vec3 fx = dFdx(f), fy = dFdy(f), rx = dFdx(r), ry = dFdy(r); float fl = .5 * log2(max(dot(fx, fx), dot(fy, fy)) + 1e-9) + 6.6, rl = .5 * log2(max(dot(rx, rx), dot(ry, ry)) + 1e-9) + 6.6; c = env(f, max(wet ? 2.6 : 1.6, min(fl, 5.))) * through * (wet ? .80 : t == 4 ? .95 : .40) + (wet ? pow(glass, vec3(1.5)) * deep * (t == 1 ? .30 : 1.) * (lampE * .46 + amb * .20) * (.05 + 1.25 * core) : glass * (lampE * .022 + amb * .018)) * (1. + 1.8 * ln); c *= 1. - .45 * smoothstep(.0075, .002, abs(y - top + .004)) * float(wet) * (1. - ln);
    if (t == 4) { float lip = smoothstep(.0040, .0008, abs(y - .0645)); c += (lampE * .10 + amb * .35) * (lip * 1.6 + .22 * smoothstep(.55, .15, nv) + .5 * foot); } float fr = .045 + .955 * pow(1. - nv, 5.); c = c * (1. - fr) * mix(.55, 1., smoothstep(0., .45, nv)) + env(r, max(.7, min(rl, 5.))) * fr + hi; rough = sqrt(sqrt(sq(rough * rough) + wide)); spec = fr;
  }
  o0 = vec4(c * uLift, 1); o1 = vec4(oct(n), rough, spec); o2 = vec4(moved(vNow, vOld, uJit.xy), 0, 0); seal();
}`;

// ---- the glass round a lamp's flame
export const GLOBE_VERTEX = `precision highp float; in vec4 aP; in vec2 aN; uniform vec4 uBox; uniform mat4 modelMatrix, uVP; out vec3 vP, vN; out float vY;
vec3 unoct(vec2 e) { vec3 n = vec3(e, 1. - abs(e.x) - abs(e.y)); if (n.z < 0.) n.xy = (1. - abs(n.yx)) * vec2(n.x < 0. ? -1. : 1., n.y < 0. ? -1. : 1.); return normalize(n); }
void main() { vec4 p = vec4(aP.xyz * uBox.w + uBox.xyz, 1); vY = aP.y / 65535.; vec4 w = modelMatrix * p; vP = w.xyz; vN = mat3(modelMatrix) * unoct(aN); gl_Position = uVP * w; }`;
export const GLOBE_FRAGMENT = `${COMMON}${BOX}${SAMPLE} layout(location = 0) out vec4 o0; in vec3 vP, vN; in float vY; uniform samplerCube uEnv; uniform sampler2D uGas; uniform vec3 uEye, uLampC, uFireC; uniform float uEnvGain, uLift; uniform int uPath; uniform mat4 uBack; uniform vec4 uSide, uJit; uniform vec2 uTile;
void main() {
  TILE = uTile; vec3 v = normalize(uEye - vP), n = normalize(vN); if (dot(n, v) < 0.) n = -n; float nv = sat(dot(n, v)), fr = .04 + .96 * pow(1. - nv, 5.); vec3 c = textureLod(uEnv, reflect(-v, n), 1.).rgb * uEnvGain * fr;
  // walk through the fire
  vec3 e = (uBack * vec4(uEye, 1)).xyz, d = normalize((uBack * vec4(vP, 1)).xyz - e), a = (FIRE_AT - FIRE_HALF - e) / d, b = (FIRE_AT + FIRE_HALF - e) / d, lo = min(a, b), hi = max(a, b); float t0 = max(max(lo.x, lo.y), lo.z), t1 = min(min(hi.x, hi.y), hi.z), T = 1., near = 9.; vec3 S = vec3(0);
  { vec3 m = FIRE_AT - e; float k = dot(m, d); near = length(e + d * k - (FIRE_AT - vec3(0., .05, 0.))); }
  if (t1 > t0) { float dt = (t1 - t0) / float(uPath), s = t0 + dt * ign(gl_FragCoord.xy, uJit.z); for (int i = 0; i < uPath; i++, s += dt) { vec3 p = (e + d * s - FIRE_AT) / FIRE_HALF; p.xz = mat2(uSide.x, uSide.y, -uSide.y, uSide.x) * p.xz; p.x *= uSide.z; p = p * .5 + .5; float h = gas(uGas, p).w, k = smoothstep(.10, .62, h);
    vec3 hot = mix(vec3(1., .16, .012), mix(vec3(1., .44, .07), vec3(1., .80, .42), smoothstep(.62, 1.0, h)), smoothstep(.16, .60, h)); hot = mix(hot, vec3(.10, .24, 1.) * .5, smoothstep(.10, .02, p.y) * .85); float den = k * 15.; S += T * hot * den * dt * (.6 + 3.4 * h * h); T *= exp(-den * dt * .22); } }
  c += S * uFireC * uSide.w * vec3(1.25, .98, .80);
  float soot = smoothstep(.55, 1., vY) * .42 + .06 * fbm(vP.xy * 60.), haze = .05 + .30 * pow(1. - nv, 2.); c += uFireC * vec3(1., .46, .13) * uSide.w * (haze * .30 * exp(-near * 5.) + .055 * exp(-near * near * 46.)); c *= 1. - soot * .55;
  o0 = vec4(c * uLift, sat(fr + soot * .5 + haze * .12 + (1. - T) * .35)); }`;

// ---- the handheld's case: clear plastic, seen by what it mirrors and, where it turns away, by its own thickness
export const CASE_VERTEX = `precision highp float; in vec4 aP; in vec2 aN; uniform vec4 uBox; uniform mat4 modelMatrix, uVP; out vec3 vP, vN, vL;
vec3 unoct(vec2 e) { vec3 n = vec3(e, 1. - abs(e.x) - abs(e.y)); if (n.z < 0.) n.xy = (1. - abs(n.yx)) * vec2(n.x < 0. ? -1. : 1., n.y < 0. ? -1. : 1.); return normalize(n); }
void main() { vL = aP.xyz * uBox.w + uBox.xyz; vec4 w = modelMatrix * vec4(vL, 1); vP = w.xyz; vN = mat3(modelMatrix) * unoct(aN); gl_Position = uVP * w; }`;
// Clear polycarbonate is seen by what it does to the light: it mirrors the window, it bends what lies behind it, red a
// little less than blue, and every wall of it is a bright line beside a dark one. First come all its walls, one behind the
// other, then the face that is nearest.
const plastic = walls => `${COMMON}${PANES}${BACK} layout(location = 0) out vec4 o0; in vec3 vP, vN, vL; uniform samplerCube uEnv; uniform sampler2D tBehind; uniform mat4 modelMatrix, uVP; uniform vec3 uEye, uRoomA, uRoomB, uProbe; uniform float uEnvGain, uLift; uniform vec2 uHeld;
void main() { vec3 v = normalize(uEye - vP), n = normalize(vN); if (!gl_FrontFacing) n = -n; float nv = sat(dot(n, v)), fr = .051 + .949 * pow(1. - nv, 5.), by = uHeld.x * uHeld.y, bend_ = sat(length(fwidth(n))); vec3 r = reflect(-v, n), a = (uRoomB - vP) / r, b = (uRoomA - vP) / r, m = max(a, b), q = vP + r * max(min(m.x, min(m.y, m.z)), .01) - uProbe, soft = textureLod(uEnv, n, 5.).rgb * uEnvGain;
  ${walls ? `float rim = pow(1. - nv, 2.4); vec3 c = (soft * .8 + by * DAY * (.20 + .8 * sat(dot(n, HELDBY)))) * rim * 1.5 + by * DAY * panes(r) * fr * 3.; o0 = vec4(c * uLift, .42 * rim * mix(.5, 1., uHeld.x));` : `vec3 t = refract(-v, n, 1. / 1.585), z = modelMatrix[2].xyz; float deep = clamp((vL.z - .0062) / max(-dot(t, z), .25), 0., .011); vec2 here = gl_FragCoord.xy / vec2(textureSize(tBehind, 0)); vec4 at = uVP * vec4(vP + t * deep, 1.); vec2 off = at.xy / at.w * .5 + .5 - here;
  off *= smoothstep(.04, .30, nv); float k = smoothstep(.0004, .003, length(off)); vec3 bent = back(vec3(textureLod(tBehind, here + off * .965, 0.).r, textureLod(tBehind, here + off, 0.).g, textureLod(tBehind, here + off * 1.035, 0.).b));
  vec3 s = textureLod(uEnv, q, .6 + 3. * bend_).rgb * uEnvGain * fr + soft * (.02 + .10 * pow(1. - nv, 2.)); s += by * DAY * (panes(r) * fr * 13. + .010 + .030 * pow(sat(dot(r, HELDBY)), 3.) + .10 * pow(1. - nv, 2.5)); s *= mix(.45, 1., uHeld.x); o0 = vec4(bent * .96 * k * (1. - fr) + s * uLift, mix(sat(.03 + fr * .8), 1., k));`} }`;
export const CASE_WALLS = plastic(true), CASE_FACE = plastic(false);

// ---- fire
export const FLAME_VERTEX = `precision highp float; in vec3 position; in vec4 iP; in vec2 iK; uniform mat4 uVP; uniform vec3 uEye, uLean; out vec2 at; uniform float uLift; flat out vec2 kind; void main() { vec3 f = normalize(vec3(uEye.xz - iP.xz, 0.).xzy * vec3(1, 0, 1)), r = vec3(f.z, 0, -f.x); at = position.xy; kind = iK; if (iP.z < 4.7) kind.y *= uLift; kind.y *= uLean.y; float up = at.y * .5 + .5; vec3 p = iP.xyz + (r * at.x * .62 * min(1., uLean.y + .15) + vec3(uLean.x * up * up, (at.y * .5 + .12) * uLean.y - .10 * (1. - uLean.y), uLean.z * up * up)) * iP.w * 1.7 + f * .004; gl_Position = uVP * vec4(p, 1); }`;
export const FLAME_FRAGMENT = `${COMMON} layout(location = 0) out vec4 o0; in vec2 at; flat in vec2 kind; uniform float uTime; uniform vec3 uLampC;
void main() { float t = uTime * 1.6 + kind.x * 17., y = at.y * .5 + .5; vec2 q = at; q.x += (vnoise(vec2(t * 1.3, y * 1.4 - t * 1.9)) - .5) * .34 * y * y + .06 * sin(t * 2.1) * y; float grow = .84 + .10 * vnoise(vec2(t * 1.9, 3.)); y /= grow;
  float w = .46 * pow(sat(y * 1.55), .55) * pow(sat(1. - y), .78) * 1.35, body = smoothstep(w, w * .25, abs(q.x)) * step(0., y) * step(y, 1.), core = smoothstep(w * .75, 0., abs(q.x)) * smoothstep(.05, .32, y) * smoothstep(1., .45, y), blue = smoothstep(.22, .0, y) * smoothstep(w * 1.05, w * .5, abs(q.x));
  vec3 c = vec3(1., .40, .085) * body * 9. + vec3(1., .78, .36) * core * 34. + vec3(.12, .26, 1.) * blue * 1.6; c *= smoothstep(0., .12, y); c += vec3(1., .5, .16) * .32 * exp(-dot(at * vec2(1.7, 1.3), at * vec2(1.7, 1.3)) * 2.6) * smoothstep(1., .6, length(at)); o0 = vec4(c * uLampC * kind.y, 0.); }`;

// ---- the picture tube: a pane cut from a great ball of glass, with the game glowing on the inside of it.
// uTube: its middle, and how round it is. uPic: half the picture, half the opening. uBow: how the picture's lines bend on it.
export const TUBE = `uniform vec4 uTube, uPic; uniform vec3 uBow; uniform sampler2D uGame;
vec2 raster(vec2 p) { return p * (1. + p.yx * p.yx * uBow.xy); }
float opening(vec2 p) { vec2 q = abs(raster(p)) - uPic.zw + uBow.z; return length(max(q, 0.)) + min(max(q.x, q.y), 0.) - uBow.z; }
vec3 bulge(vec2 p) { return normalize(vec3(p / uTube.w, 1.)); }
// where a ray meets the glass, in lengths of the ray
float meet(vec3 e, vec3 d) { vec3 o = e - uTube.xyz; float k = 2. * uTube.w, a = dot(d.xy, d.xy), b = 2. * dot(o.xy, d.xy) + k * d.z, c = dot(o.xy, o.xy) + k * o.z, h = b * b - 4. * a * c; return h < 0. ? -1. : 2. * c / (-b + sqrt(h)); }
// One dot of the game is a square of light with a thin black line round it, exact for whatever a pixel covers.
float lit(vec2 w) {
  vec2 n = vec2(128., 64.), q = vec2(w.x, 1. - w.y) * n, d = max(fwidth(q), vec2(1e-4)), i = floor(q), f = q - i, e = min(f, 1. - f), s = vec2(f.x > .5 ? 1. : -1., f.y > .5 ? 1. : -1.); const float H = .078;
  if (any(lessThan(w, vec2(0))) || any(greaterThan(w, vec2(1)))) return 0.;
  vec2 me = sat((min(vec2(1. - H), e + d * .5) - max(vec2(H), e - d * .5)) / d), he = sat((-H - e + d * .5) / d);
  float c = textureLod(uGame, (i + .5) / n, 0.).g * me.x * me.y; vec2 j = i + s, in_ = step(vec2(0), j) * step(j + .5, n);
  if (he.x > 0.) c += textureLod(uGame, (vec2(j.x, i.y) + .5) / n, 0.).g * he.x * me.y * in_.x; if (he.y > 0.) c += textureLod(uGame, (vec2(i.x, j.y) + .5) / n, 0.).g * me.x * he.y * in_.y; if (he.x * he.y > 0.) c += textureLod(uGame, (j + .5) / n, 0.).g * he.x * he.y * in_.x * in_.y;
  float far = max(d.x, d.y); return far < .55 ? c : mix(c, textureLod(uGame, vec2(w.x, 1. - w.y), log2(max(far * 4., 1.))).g * sq(1. - 2. * H), smoothstep(.55, .95, far));
}`;
// ---- the small machine at the end of the bar: the same game, two inches wide, and one coloured light. at.z: which of the two.
export const BOY_VERTEX = `precision highp float; in vec3 position; in vec3 look; uniform mat4 modelMatrix, uVP, uWas, uMoved; out vec3 at; out vec3 vN; out vec4 vNow, vOld; void main() { at = look; vec4 p = vec4(position, 1); vN = mat3(modelMatrix) * vec3(0, 0, 1); gl_Position = uVP * modelMatrix * p; vNow = gl_Position; vOld = uWas * uMoved * p; }`;
export const BOY_FRAGMENT = `${COMMON}${OUT}${MOVE} in vec3 at; in vec3 vN; in vec4 vNow, vOld; uniform sampler2D uGame; uniform vec3 uScreenC, uLed; uniform vec4 uJit; uniform vec2 uHeld;
void main() { vec3 c; { vec2 w = at.xy * vec2(.53, .56) + .5, d = fwidth(w) * vec2(128., 64.); float g = all(greaterThan(w, vec2(0))) && all(lessThan(w, vec2(1))) ? textureLod(uGame, vec2(w.x, 1. - w.y), log2(max(max(d.x, d.y), 1.))).g : 0.; c = mix(uScreenC * .85, vec3(1.5, 1.5, 1.42) * uHeld.y, uHeld.x) * g + .0012; }
  o0 = vec4(c, 1); o1 = vec4(oct(normalize(vN)), .3, -1); o2 = vec4(moved(vNow, vOld, uJit.xy), 0, 0); seal(); }`;
// its one coloured light: a point under a clear lens, what the lens gathers of it, and a little on the board around
export const LED_FRAGMENT = `${COMMON} layout(location = 0) out vec4 o0; in vec3 at; uniform vec3 uLed; void main() { float d = length(at.xy); if (d > 1.) discard; float m = max(uLed.r, max(uLed.g, uLed.b)); o0 = vec4((uLed + m * .35) * 2.2 * exp(-d * d * 190.) + uLed * (.42 * smoothstep(.20, .15, d) + .16 * sq(1. - d)), 0.); }`;
export const SCREEN_VERTEX = `precision highp float; in vec3 position; uniform vec4 uTube, uPic; uniform mat4 uVP, uWas; out vec2 at; out vec4 vNow, vOld; void main() { at = position.xy * (uPic.zw + .010); vec4 p = vec4(uTube.xy + at, uTube.z - dot(at, at) / (2. * uTube.w), 1); gl_Position = uVP * p; vNow = gl_Position; vOld = uWas * p; }`;
export const SCREEN_FRAGMENT = `${COMMON}${OUT}${MOVE}${TUBE} in vec2 at; in vec4 vNow, vOld; uniform samplerCube uEnv; uniform vec3 uScreenC, uEye, uRoomA, uRoomB, uProbe; uniform vec4 uJit; uniform float uEnvGain;
void main() { vec2 w = raster(at) / (2. * uPic.xy) + .5; float g = all(greaterThan(w, vec2(0))) && all(lessThan(w, vec2(1))) ? texture(uGame, vec2(w.x, 1. - w.y)).g : 0.; vec3 n = bulge(at), P = vec3(uTube.xy + at, uTube.z - dot(at, at) / (2. * uTube.w)), v = normalize(P - uEye), r = reflect(v, n), a = (uRoomB - P) / r, b = (uRoomA - P) / r, m = max(a, b);
  float fr = .042 + .958 * pow(1. - sat(-dot(v, n)), 5.); vec3 room = textureLod(uEnv, P + r * max(min(m.x, min(m.y, m.z)), .01) - uProbe, 1.).rgb * uEnvGain * fr * .6; o0 = vec4(uScreenC * g + .0010 + room, 1); o1 = vec4(oct(n), .05, -1); o2 = vec4(moved(vNow, vOld, uJit.xy), 0, 0); seal(); }`;

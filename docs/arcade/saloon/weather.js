// Everything in the weather that moves by itself (days.js says what weather): wind that is really solved, waves
// on the wet boards, rain, snow, sand, and the dust of the room.
import * as T from './vendor/three.js';
import {COMMON, SHADOW} from './glsl.js';
import {lean} from './phones.js';
import {shader, pass, target} from './stage.js';
import {Fire, SOURCES as FIRE} from './fire.js';
import {Water, SOURCES as GLASS} from './glass.js';
import {Mist, SOURCES as MIST} from './mist.js';
import {Gale, LOT, SOURCES as GALE} from './gale.js';

// ---- wind: the plane from the street to the back of the room, walls and all
const FIELD = {x: -5, z: -3.6, w: 10, h: 12.8, nx: 120, nz: 152};
const WORLD = `uniform vec4 uField; vec2 where(vec2 uv) { return uField.xy + uv / uField.zw; } bool wall(vec2 p) { vec2 a = abs(p); return (p.y > 4.56 && p.y < 4.86 && a.x > .64) || (p.y < 4.6 && a.x > 3.12) || (a.x < .52 && p.y > -.8 && p.y < .42) || (p.x > .7 && p.y < -2.9) || (p.x < -2.0 && p.x > -2.55 && p.y < .9); }`;
const FLOW = `${COMMON}${WORLD} in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D t; uniform float dt, uTime; uniform vec4 uWind, uDoor[2], uBody; uniform vec2 uBodyV, uRun; // uRun: how far the wind has carried things so far
void main() {
  vec2 p = where(uv); vec4 c = textureLod(t, uv, 0.); vec2 b = uv - c.xy * dt * uField.zw; vec4 s = textureLod(t, b, 0.); if (wall(p)) { o = vec4(0, 0, s.z * .98, 0); return; }
  if (p.y > 4.8) { vec2 w = uWind.xy * (.55 + .9 * vnoise(p * .35 + vec2(-uRun.x, uTime * .21))) + (vec2(vnoise(p * 1.1 + uTime * .5), vnoise(p * 1.1 + 40. - uTime * .4)) - .5) * uWind.z * 1.4; s.xy = mix(s.xy, w, sat(dt * 1.6)); s.z = mix(s.z, .55 + .9 * vnoise(p * .8 - vec2(uRun.y, uTime * .1)), sat(dt * .9)); }
  else { s.xy *= 1. - .5 * dt; s.z *= 1. - .16 * dt; }
  for (int i = 0; i < 2; i++) { vec2 h = uDoor[i].xy, l = vec2(cos(uDoor[i].z), -sin(abs(uDoor[i].z))) ; l.x = i == 0 ? l.x : -l.x; vec2 r = p - h; float k = clamp(dot(r, l), 0., .63), d = length(r - l * k); vec2 n = vec2(-l.y, l.x) * (i == 0 ? -1. : 1.); s.xy += n * uDoor[i].w * k * exp(-d * d * 60.) * .9; }
  vec2 e = p - uBody.xy; float d = dot(e, e); s.xy = mix(s.xy, uBodyV, .65 * exp(-d * 9.) * step(.01, length(uBodyV))); s.xy = clamp(s.xy, -6., 6.); o = vec4(s.xyz, 0);
}`;
const DIV = `${COMMON}${WORLD} in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D t; uniform vec2 px; vec2 v(vec2 a) { vec2 u = uv + a * px; return wall(where(u)) ? vec2(0) : textureLod(t, u, 0.).xy; } void main() { o = vec4(.5 * (v(vec2(1, 0)).x - v(vec2(-1, 0)).x + v(vec2(0, 1)).y - v(vec2(0, -1)).y)); }`;
const PRESS = `${COMMON}${WORLD} in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D t, d; uniform vec2 px; float g(vec2 a, float c) { vec2 u = uv + a * px; return wall(where(u)) ? c : textureLod(t, u, 0.).r; } void main() { float c = textureLod(t, uv, 0.).r; o = vec4((g(vec2(1, 0), c) + g(vec2(-1, 0), c) + g(vec2(0, 1), c) + g(vec2(0, -1), c) - textureLod(d, uv, 0.).r) * .25); }`;
const PROJ = `${COMMON}${WORLD} in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D t, d; uniform vec2 px; float g(vec2 a, float c) { vec2 u = uv + a * px; return wall(where(u)) ? c : textureLod(d, u, 0.).r; } void main() { vec4 s = textureLod(t, uv, 0.); float c = textureLod(d, uv, 0.).r; s.xy -= .5 * vec2(g(vec2(1, 0), c) - g(vec2(-1, 0), c), g(vec2(0, 1), c) - g(vec2(0, -1), c)); if (wall(where(uv))) s.xy = vec2(0); o = s; }`;

// ---- waves where drops land. Two metres of water, laid out again and again.
const WAVE = `${COMMON} in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D t; uniform vec2 px; uniform vec4 uDrop[6]; void main() { vec4 c = texture(t, uv); float n = texture(t, uv + vec2(px.x, 0)).r + texture(t, uv - vec2(px.x, 0)).r + texture(t, uv + vec2(0, px.y)).r + texture(t, uv - vec2(0, px.y)).r; float h = (2. * c.r - c.g + .24 * (n - 4. * c.r)) * .982; for (int i = 0; i < 6; i++) { vec2 e = abs(uv - uDrop[i].xy); e = min(e, 1. - e); float d = length(e) * 2.; h += uDrop[i].z * (exp(-d * d * 9000.) - .5 * exp(-d * d * 3000.)); } o = vec4(h, c.r, 0, 1); }`;
const SLOPE = `${COMMON} in vec2 uv; layout(location = 0) out vec4 o; uniform sampler2D t; uniform vec2 px; void main() { o = vec4(texture(t, uv - vec2(px.x, 0)).r - texture(t, uv + vec2(px.x, 0)).r, texture(t, uv - vec2(0, px.y)).r - texture(t, uv + vec2(0, px.y)).r, 0, 1); }`;

// ---- things that fall and float. One rule each, worked out on the card from the number of the piece. SOLVED: where it is comes from gale.js, and so does how fast it goes.
const BITS = `${COMMON}${SHADOW} in vec3 position;
#ifdef SOLVED
${LOT} vec4 iR; uniform sampler2D tA, tB; uniform float uShown, uSpare;
#else
in vec4 iR;
#endif
 uniform mat4 uVP; uniform vec3 uRay[3], uEye, uHazeC, uLampC, uSunC, uFlash; uniform vec4 uLamps[6], uFocus, uField; uniform float uTime, uPix; uniform sampler2D uShadow, tWind; uniform Sun uSun; uniform vec4 uWin[3]; uniform float uGlass; out vec2 at; out vec4 tint; out float deep; flat out float sort;
#define wrap(x, a, b) (a + mod(x - (a), (b) - (a)))
vec3 lamps(vec3 p, float a, float b) { vec3 s = vec3(0); for (int i = 0; i < 6; i++) { bool o = uLamps[i].z > 4.7; vec3 l = uLamps[i].xyz - p; s += (o ? a : b) * uLamps[i].w / (dot(l, l) + .02); } return s * uLampC; }
void main() {
#ifdef SOLVED
  int id = gl_InstanceID, row = textureSize(tA, 0).x; vec4 A = texelFetch(tA, ivec2(id % row, id / row), 0), B = texelFetch(tB, ivec2(id % row, id / row), 0); float own = lot(id, 1.), fast = length(B.xyz); iR = vec4(lot(id, 5.), lot(id, 6.), lot(id, 7.), own);
#endif
  vec3 X = normalize(uRay[0]), Y = normalize(uRay[1]), F = normalize(cross(Y, X)), p, c = vec3(0); float r = .001, a = 1., t = uTime; vec2 q = position.xy; vec3 along = Y; float stretch = 0.; at = q; sort = iR.w;
#ifdef SOLVED
  p = A.xyz; if (fast > .02) along = B.xyz / fast;
#if KIND == 0
  float wide = width(own); stretch = fast * .0066; r = .00042 + .00026 * wide; c = uHazeC * 2.1 * uFlash + lamps(p, .26, .03); a = B.w > 0. ? 0. : (.11 + .055 * wide) * smoothstep(1., 4.2, distance(p, uEye));
#elif KIND == 1
  float big = own * own; big *= big; stretch = .0012 + min(fast, 5.) * .0042; r = .0011 + .0010 * own + .0052 * big; c = uHazeC * 2.1 + lamps(p, .32, .05); a = .92 * smoothstep(.2, 2.2, distance(p, uEye)) * sat(A.w * 2.5) * (B.w > 0. ? smoothstep(0., .45, B.w) : 1.);
#elif KIND == 2
  bool hops = own < .4; stretch = fast * .0050; r = hops ? .0007 + .0011 * iR.x : .0007 + .0008 * iR.x * iR.x; float lit = sunlit(uShadow, uSun, p, vec3(0), 0., 1); c = uHazeC * .8 + uSunC * lit * .10 + lamps(p, .14, .02); a = (hops ? B.w > 0. ? .06 : .55 : .34 * sat(A.w * 1.2) * sat((6. + 5. * own - A.w) * .8)) * smoothstep(.3, 2.5, distance(p, uEye));
#elif KIND == 4
  if (B.w <= 0. || iR.x > uSpare) { gl_Position = vec4(2, 2, 2, 1); return; } float k = 1. - B.w / (.07 + .07 * own); r = .006 + .0052 * width(own); p.y += r * .75; sort = k; a = .34 * (1. - k); c = uHazeC * 1.3 * uFlash + lamps(p, .26, .03);
#endif
  a *= uShown;
#elif KIND == 0
  float v = 7.6 + 2.2 * iR.w; vec3 w = normalize(vec3(-.10 + .05 * iR.x, -1., .02)); p = vec3(iR.x * 12. - 6., 6. - mod(iR.y * 6.4 + t * v, 6.4), 4.95 + iR.z * 5.0); p.x += (p.y - 2.) * .10; along = -w; stretch = v * .0066; r = .0009; c = uHazeC * 2.1 * uFlash + lamps(p, .26, .03); a = .25 * smoothstep(1., 4.2, distance(p, uEye)); if (p.y < .02) a = 0.;
#elif KIND == 1
  float v = .55 + .75 * iR.w; p = vec3(iR.x * 11. - 5.5, 5.9 - mod(iR.y * 6.1 + t * v, 6.1), 4.9 + iR.z * 5.2); vec4 w = textureLod(tWind, (p.xz - uField.xy) * uField.zw, 0.); p.x = wrap(p.x + t * .30 + .16 * sin(t * (.7 + iR.w) + iR.x * 40.) + w.x * .35, -5.5, 5.5); p.z = wrap(p.z - t * .05 + .12 * cos(t * (.8 + iR.x) + iR.w * 30.) + w.y * .22, 4.88, 10.1); r = .0022 + .0046 * iR.w * iR.w; stretch = .0025; c = uHazeC * 2.1 + lamps(p, .32, .05); a = .92 * smoothstep(.2, 2.2, distance(p, uEye));
#elif KIND == 2
  float v = 2.4 + 3.4 * iR.w; p = vec3(wrap(iR.x * 11. + t * v, -5.5, 5.5), 0., 4.9 + iR.z * 5.2); p.y = pow(iR.y, 2.) * 3.6 + .02 + .12 * sin(t * 3. * iR.w + iR.x * 50.) + .05 * sin(t * 7. + iR.z * 90.); along = X; stretch = v * .0045; r = .0008 + .0012 * iR.w * iR.y; float lit = sunlit(uShadow, uSun, p, vec3(0), 0., 1); c = uHazeC * .8 + uSunC * lit * .10 + lamps(p, .14, .02); a = .38 * smoothstep(.3, 2.5, distance(p, uEye));
#elif KIND == 3
  p = vec3(-3. + 6. * iR.x, .35 + 2.7 * iR.y, -4.2 + 6.4 * iR.z); p += .22 * vec3(sin(t * .11 + iR.w * 40.), sin(t * .083 + iR.x * 50.), cos(t * .097 + iR.y * 60.)) + .03 * vec3(sin(t * .7 + iR.y * 90.), cos(t * .53 + iR.z * 80.), sin(t * .61 + iR.w * 70.)); vec4 w = textureLod(tWind, (p.xz - uField.xy) * uField.zw, 0.); p.xz += w.xy * .25; float lit = sunlit(uShadow, uSun, p, vec3(0), 0., 1); r = .0005 + .0009 * iR.w * iR.w; float ca = dot(normalize(p - uEye), uSun.dir); c = uSunC * lit * (.10 + .9 * pow(sat(ca * .5 + .5), 6.)) * .45 + lamps(p, .0, .10) + .01; a = .38 * smoothstep(.5, 1.3, distance(p, uEye));
#elif KIND == 4
  float life = .16 + .10 * iR.w, n = t / (life * 3.) + iR.x * 9., k = fract(n) * 3.; vec2 h = h22(vec2(floor(n), iR.y * 977.)); p = vec3(h.x * 9.4 - 4.7, .010, 4.95 + h.y * h.y * 2.3); r = .010 + .016 * iR.w; p.y += r * .75; sort = k; a = step(k, 1.) * .38 * (1. - k); c = uHazeC * 1.3 * uFlash + lamps(p, .26, .03);
#elif KIND == 5
  float line = floor(iR.x * 3.), T0 = 1.1 + iR.w * 1.7, n = t / T0 + iR.y * 7., k = fract(n) * T0, y0 = line < 1. ? 2.655 : line < 2. ? 2.985 : 1.06; float x = line < 2. ? (floor(iR.z * 9.) / 9. - .45 + iR.w * .03) * (line < 1. ? 1.3 : 5.0) : (iR.z > .5 ? 1. : -1.) * (1.95 + iR.w * 1.2); float hang = sat(k / (T0 * .6)), f = max(k - T0 * .6, 0.); p = vec3(x, y0 - .004 - .006 * hang - 4.9 * f * f, line < 1. ? 5.02 : line < 2. ? 5.30 : 4.96); a = step(.012, p.y) * .8 * hang; r = .0020 * (.4 + .6 * hang); stretch = f * 9.8 * .010; c = uHazeC * 1.6 * uFlash + lamps(p, .35, .05);
#elif KIND > 5
  // what falls beyond the windows of the bar, drawn upon the glass
  vec4 W = iR.z < .6 ? uWin[0] : iR.z < .8 ? uWin[1] : uWin[2]; float n = iR.w * iR.w; p = vec3(uGlass, 0., W.x + (iR.x * 2. - 1.) * W.y);
#if KIND == 6
  float v = mix(1.7, 5.2, n); p.y = W.z + W.w - mod(iR.y * W.w + t * v, W.w); p.z += (p.y - W.z - W.w * .5) * .10; along = normalize(vec3(0., 1., .10)); stretch = v * .021; r = .0011 + .0016 * n; c = uHazeC * (1. + 1.2 * n) * uFlash; a = .16 + .20 * n;
#elif KIND == 7
  float v = mix(.16, .62, n); p.y = W.z + W.w - mod(iR.y * W.w + t * v, W.w); p.z = W.x + wrap(p.z - W.x + t * .10 * (.4 + n) + .05 * sin(t * (.5 + iR.w) + iR.x * 40.), -W.y, W.y); r = .0036 + .0085 * n; c = uHazeC * 1.5; a = .9;
#else
  float v = mix(.5, 2.2, n); p.y = W.z + W.w * iR.y + .03 * sin(t * 2. + iR.x * 30.); p.z = W.x + wrap((iR.x * 2. - 1.) * W.y + t * v, -W.y, W.y); along = vec3(0., 0., 1.); stretch = v * .016; r = .0010 + .0014 * n; c = uHazeC * .75; a = .4;
#endif
#endif
  vec3 d = p - uEye; deep = dot(d, F); if (deep < .12 || a <= 0.) { gl_Position = vec4(2, 2, 2, 1); return; }
  float pix = deep * uPix, foc = deep - uFocus.x, blur = (foc > 0. ? max(foc - uFocus.y, 0.) : max(-foc - uFocus.z, 0.)) * max(uFocus.w, 0.) * uPix * 1.1, R = max(r + blur, pix * (KIND == 3 ? 1.7 : .62)); /* a mote is a soft speck, never a single hard dot */ a *= sat(r * (r + stretch) / (R * (R + stretch)) * (blur > 0. ? 1.6 : 1.)); if (KIND == 0 || KIND == 5) a = max(a, .0) * 1.2;
  vec3 s = normalize(cross(along, normalize(d))); vec3 o;
#if KIND == 4
  o = X * q.x * R + vec3(0, 1, 0) * q.y * R;
#else
  if (stretch > 0.) { vec3 b = normalize(cross(normalize(d), s)); o = s * q.x * R + along * q.y * (R + stretch); } else o = X * q.x * R + Y * q.y * R;
#endif
  tint = vec4(c, sat(a)); gl_Position = uVP * vec4(p + o, 1);
}`;
const BIT = `${COMMON} in vec2 at; in vec4 tint; in float deep; flat in float sort; layout(location = 0) out vec4 o; uniform sampler2D tLow, tNormal; uniform vec2 uOut;
void main() { float z = textureLod(tLow, gl_FragCoord.xy / uOut, 0.).x, a = tint.a * sat((z - deep) * 60.); if (a < .002) discard; float l = length(at);
#if KIND > 5
  a = textureLod(tNormal, gl_FragCoord.xy / uOut, 0.).w < ${lean ? '.5' : '-.5'} && abs(z - deep) < .25 ? tint.a : 0.; // on the panes only
#endif
#if KIND == 0 || KIND == 5 || KIND == 6
  a *= smoothstep(1., .2, abs(at.x)) * smoothstep(1., .6, abs(at.y));
#elif KIND == 4
  float k = sort, y = at.y * .5 + .5, an = floor(at.x * 3.5 + .5) / 3.5, w = abs(at.x - an * (.4 + .6 * k)), arc = 2.6 * k * (1. - k * .9) * (1. - .35 * abs(an)); a *= max(smoothstep(.09, .02, length(vec2(at.x - an * (.35 + .65 * k), (y - arc * .9)))), .7 * smoothstep(.10, .0, w) * step(y, arc * .9) * smoothstep(.55, 0., k)) + .35 * smoothstep(.14, .0, y) * smoothstep(1., .5, abs(at.x) / (.25 + .75 * k));
#else
#if KIND == 3
  a *= sq(smoothstep(1., 0., l)) * 2.2;
#else
#if KIND == 1 && defined(SOLVED)
  { float f = atan(at.y, at.x), w = sort * 61.; l /= .90 + .06 * sin(3. * f + w) + .04 * sin(5. * f - w * 1.7); a *= smoothstep(1.05, .35, l); } // crystals that have caught in each other are not round
#endif
  a *= smoothstep(1., .72, l) * (.82 + .25 * l);
#endif
#endif
  o = vec4(tint.rgb * a, a); }`;

export const SOURCES = [FLOW, DIV, PRESS, PROJ, WAVE, SLOPE, ...FIRE, ...GLASS, ...MIST, ...Array.from({length: 9}, (_, KIND) => [BITS, BIT, {KIND}])];
export const STORM = [...GALE, ...[0, 1, 2, 4].map(KIND => [BITS, BIT, {KIND, SOLVED: 1}])]; // for the machines that can do more

export class Sky {
  constructor(renderer, stage, film, day) {
    const weather = day.now; this.R = renderer; this.S = stage; this.F = film; this.scene = new T.Scene(); this.scene.matrixWorldAutoUpdate = false; this.t = 0; this.flash = 0; this.next = 3 + Math.random() * 5;
    const {nx, nz} = FIELD, px = {value: new T.Vector2(1 / nx, 1 / nz)}, field = this.field = {value: new T.Vector4(FIELD.x, FIELD.z, 1 / FIELD.w, 1 / FIELD.h)}, tex = () => ({value: null}), U = stage.U;
    this.flow = [target(nx, nz), target(nx, nz)]; this.press = [target(nx, nz, {type: T.HalfFloatType}), target(nx, nz, {type: T.HalfFloatType})]; this.divT = target(nx, nz);
    this.m = {flow: shader(FLOW, {t: tex(), dt: {value: 0}, uTime: U.uTime, uField: field, uWind: {value: new T.Vector4(...weather.wind, 0)}, uDoor: {value: [new T.Vector4(-.64, 4.744, 0, 0), new T.Vector4(.64, 4.744, 0, 0)]}, uBody: {value: new T.Vector4()}, uBodyV: {value: new T.Vector2()}, uRun: {value: new T.Vector2()}}), div: shader(DIV, {t: tex(), px, uField: field}), press: shader(PRESS, {t: tex(), d: tex(), px, uField: field}), proj: shader(PROJ, {t: tex(), d: tex(), px, uField: field})};
    film.air.uniforms.uField.value.copy(field.value); film.t.tWind.value = this.flow[0].texture;
    { const N = this.N = 256, o = {wrapS: T.RepeatWrapping, wrapT: T.RepeatWrapping}; if (stage.frugal) o.format = T.RGFormat; /* two numbers a point, and no room for four */ this.wave = [target(N, N, o), target(N, N, o)]; this.slope = target(N, N, {...o, minFilter: T.LinearMipmapLinearFilter, generateMipmaps: true}); const p2 = {value: new T.Vector2(1 / N, 1 / N)}; this.m.wave = shader(WAVE, {t: tex(), px: p2, uDrop: {value: Array.from({length: 6}, () => new T.Vector4(0, 0, 0, 0))}}); this.m.slope = shader(SLOPE, {t: tex(), px: p2}); for (const t of [...this.wave, this.slope]) { renderer.setRenderTarget(t); renderer.setClearColor(0, 0); renderer.clear(); } U.uRipple.value = this.slope.texture; }
    const lean = stage.frugal; this.water = new Water(renderer, stage.tier > 1 ? 760 : 420, lean?.water); U.uWater.value = this.water.out.value; this.gas = new Fire(renderer, U.uGas, stage.tier, lean?.fires, !!lean); this.day = day; this.bolt = null; this.mist = new Mist(renderer, U); this.mist.start(weather);
    const quad = new T.PlaneGeometry(2, 2); this.sets = []; const add = this.add = (kind, most, side, of, lot) => { const g = new T.InstancedBufferGeometry(); g.index = quad.index; g.setAttribute('position', quad.attributes.position); if (!lot) { const d = new Float32Array(most * 4); for (let i = 0; i < d.length; i++) d[i] = Math.random(); g.setAttribute('iR', new T.InstancedBufferAttribute(d, 4)); } g.instanceCount = most; const s = stage.side[side];
      const m = new T.Mesh(g, new T.RawShaderMaterial({glslVersion: T.GLSL3, vertexShader: BITS, fragmentShader: BIT, defines: lot ? {KIND: kind, SOLVED: 1} : {KIND: kind}, side: T.DoubleSide, depthTest: false, depthWrite: false, transparent: true, blending: T.CustomBlending, blendSrc: T.OneFactor, blendDst: T.OneMinusSrcAlphaFactor, uniforms: {...(lot ? {tA: lot.A, tB: lot.B, uShown: this.shown, uSpare: {value: .3}} : {}), uVP: {value: null}, uRay: U.uRay, uEye: U.uEye, uHazeC: U.uHazeC, uLampC: U.uLampC, uSunC: s.uSunC, uFlash: U.uFlash, uLamps: {value: stage.lamps}, uWin: {value: stage.book.windows.map(w => new T.Vector4((w.x < -3 ? stage.book.windows[1] : w).z, w.w / 2, w.y, w.h))}, uGlass: {value: Math.max(...stage.book.panes.filter(p => p.kind === 'alley').map(p => p.corner[0])) + .018}, uFocus: film.focus, uField: field, uTime: U.uTime, uPix: (this.pix ||= {value: .001}), uShadow: s.uShadow, tWind: film.t.tWind, uSun: s.uSun, tLow: film.t.tLow, tNormal: film.t.tNormal, uOut: film.print.uniforms.uOut}})); m.frustumCulled = false; m.matrixAutoUpdate = false; m.most = most; m.side = side; m.of = of; m.pane = kind > 5; m.lot = lot; m.plain = !lot && (kind < 3 || kind === 4); this.scene.add(m); this.sets.push(m); return m; }; this.shown = {value: 0}; this.gale = null;
    add(0, 5400, 'out', 'rain'); add(4, 390, 'out', 'rain'); add(5, 46, 'out', 'drip'); add(1, 15000, 'out', 'snow'); add(2, 9000, 'out', 'dust'); add(6, 320, 'in', 'rain'); add(7, 1360, 'in', 'snow'); add(8, 960, 'in', 'dust'); /* half as much again as an honest day needs */ add(3, 1400, 'in', null); this.setTier(stage.tier);
    if (!lean) for (const _ of this.before());
  }
  // The wind has been blowing for a while when the doors open, the lanterns have burnt and the rain has run down the glass. That is a good
  // thousand pictures at a stroke, so on a phone the page lets the card come to rest in between
  *before() {
    if (this.gas.later) yield* this.gas.kindle(); if (this.day.now.fall.rain) for (let i = 1; i <= 1500; i++) { this.water.once(1 / 50, .9); if (i % 250 === 0) yield; }
    for (let i = 0; i < 90; i++) { this.blow(1 / 30, i / 30); if (i % 6 === 5) yield; }
  }
  setTier(t) { this.tier = t; this.k = [.12, .2, .4, .65, 1, 1][t]; this.gas?.setTier(t); for (const n in this.S.nodes) { const g = this.S.nodes[n].globe; if (g) g.material.uniforms.uTile.value.set(n[4] % this.gas.n, this.gas.n); } }
  // The wind in the round (gale.js), and how fine: 0 is without. wide: half of what is seen of the street
  setGale(grade, wide = 5.6) {
    wide = Math.max(5.6, Math.min(9.6, wide)); if ((this.gale?.grade || 0) === grade && (!grade || Math.abs(this.gale.wide - wide) < .4)) return; const air = this.F.air.uniforms;
    if (this.gale) { for (const m of this.sets.filter(m => m.lot)) { this.scene.remove(m); m.geometry.dispose(); m.material.dispose(); } this.sets = this.sets.filter(m => !m.lot); this.gale.dispose(); this.gale = null; air.tVeil = {value: null}; air.uVeil.value = 0; } if (!grade) return;
    const g = this.gale = new Gale(this.R, this.S, grade, wide); g.wide = wide; air.tVeil = g.wind; air.uCells.value.copy(g.uCells.value); air.uAt.value.copy(g.uAt.value); g.settle(this.day.now); const [rain, snow, dust] = g.lots; for (const [kind, l, of] of [[0, rain, 'rain'], [4, rain, 'rain'], [1, snow, 'snow'], [2, dust, 'dust']]) this.add(kind, l.most, 'out', of, l).solved = true;
  }
  blow(dt, time) {
    const R = this.R, m = this.m, f = this.flow, u = m.flow.uniforms; u.t.value = f[0].texture; u.dt.value = Math.min(dt, 1 / 24); u.uRun.value.x += dt * u.uWind.value.z * .6; u.uRun.value.y += dt * u.uWind.value.x * .5; if (time !== undefined) this.S.U.uTime.value = time; pass(R, m.flow, f[1]);
    m.div.uniforms.t.value = f[1].texture; pass(R, m.div, this.divT); m.press.uniforms.d.value = this.divT.texture; for (let i = 0; i < 10; i++) { m.press.uniforms.t.value = this.press[0].texture; pass(R, m.press, this.press[1]); this.press.reverse(); }
    m.proj.uniforms.t.value = f[1].texture; m.proj.uniforms.d.value = this.press[0].texture; pass(R, m.proj, f[0]);
  }
  // doors: angle and speed of each. body: where the visitor walks.
  step(dt, {doors, body, inside, panes = true}) {
    const now = this.day.now, U = this.S.U, m = this.m; this.t += dt; const u = m.flow.uniforms; u.uWind.value.set(...now.wind, 0); doors.forEach((d, i) => { u.uDoor.value[i].z = d.a; u.uDoor.value[i].w = d.v; }); u.uBody.value.set(body.x, body.z, 0, 0); u.uBodyV.value.set(body.vx, body.vz); this.blow(dt);
    const rain = now.fall.rain, drip = Math.max(now.fall.drip * Math.min(1, now.ground[0] * 1.3), Math.min(1, rain * 2));
    if (!inside && (now.ground[0] > .03 || rain > .01)) { const d = m.wave.uniforms, p = this.wave; this.due = Math.min(4, (this.due || 0) + dt * 120); /* waves keep their own pace, whatever the display's is */ const any = this.due >= 1; while (this.due >= 1) { this.due--; for (const q of d.uDrop.value) q.set(Math.random(), Math.random(), Math.random() < rain * .42 + drip * .012 ? .5 + Math.random() * .8 : 0, 0); d.t.value = p[0].texture; pass(this.R, m.wave, p[1]); p.reverse(); } if (any) { m.slope.uniforms.t.value = p[0].texture; pass(this.R, m.slope, this.slope); } }
    this.water.step(dt, rain); this.gas.step(dt, inside ? this.day.fury * .3 : Math.min(1, now.gust * now.wind[2] * .5), inside ? (this.calm ? 0 : this.day.fury * .34) : Math.max(0, Math.min(1, (now.wind[2] - .85) / 1.25)) * (this.calm ? .3 : 1), inside); if (panes && this.tier > 1) this.mist.step(dt, now);
    // far lightning, now and then, and only while it storms
    if (now.storm > .45) { this.next -= dt; if (now.wild > .3) this.next = Math.min(this.next, 8 - 5 * now.wild); if (this.next < 0) { const w = now.wild; this.next = (11 + Math.random() * 20) * (1 - w) + (1.6 + Math.random() * 4) * w; this.bolt = {t: 0, a: 1.1 + Math.random() * 1.5 + .5 * this.day.fury, s: Math.random() * 9, x: Math.random() * .9 - .5}; this.onbolt?.(this.bolt.a); } } let f = 0; if (this.bolt) { const b = this.bolt; b.t += dt; const x = b.t; f = b.a * (Math.exp(-x * 16) + .8 * Math.exp(-Math.max(0, x - .14) * 9) * (x > .14 ? 1 : 0) + .25 * Math.exp(-x * 3)) * (.8 + .2 * Math.sin(x * 90 + b.s)); U.uBolt.value.set(b.x, b.s * 37, Math.min(1, f) * (x < .42 ? 1 : 0), 0); if (x > 1.6) { this.bolt = null; U.uBolt.value.z = 0; } } this.flash = this.calm ? f * .25 : f;
    const g = this.gale; if (inside) this.F.air.uniforms.uVeil.value = 0; else if (g) { g.step(dt, now, body); this.shown.value = g.k; const f = now.fall; const wet = .040 + .045 * f.snow / (f.snow + f.rain + 1e-3), d = Math.min(1, f.dust / .30); this.F.air.uniforms.uVeil.value = g.k * (wet + (.46 - wet) * d * d * (3 - 2 * d)); } // the last of the dust goes as gently as the first of it came
    for (const m of this.sets) { const much = m.of === 'drip' ? drip : m.of ? Math.min(1.5, now.fall[m.of]) / (m.pane ? 1.6 : 1.5) : 1; m.geometry.instanceCount = Math.max(this.meet ? 1 : 0, Math.round(m.most * this.k * Math.min(1, much))); if (m.lot) m.geometry.instanceCount = Math.max(this.meet ? 1 : 0, Math.round(m.most * Math.min(1, much))); m.visible = !!this.meet && (!m.lot || !!m.lot.at) || !(m.lot && !m.lot.at) && !(m.plain && g) && m.geometry.instanceCount > 0 && (m.side === 'in' ? panes || !m.pane : !inside); }
  }
}

// What is loose in the room and was not there when its light was worked out: coins, sheets of music, a notebook.
// They take the light of the lamps and of the room's reflection as they pass through it.
import * as T from './vendor/three.js';
import {COMMON, SEAL} from './glsl.js';

export const ROOMLIGHT = `${COMMON}${SEAL}
uniform samplerCube uEnv; uniform vec3 uEye, uFireC, uLampC, uBlazeC, uRoomA, uRoomB, uProbe; uniform vec4 uBlaze, uJit, uLamp[4]; uniform float uEnvGain, uLift;
vec3 inRoom(vec3 p, vec3 r) { vec3 a = (uRoomB - p) / r, b = (uRoomA - p) / r, m = max(a, b); float t = min(m.x, min(m.y, m.z)); return p + r * max(t, .01) - uProbe; }
// how much light falls here. through: how much of it a thin thing lets out on its other side
vec3 lightAt(vec3 p, vec3 n, float through) {
  vec3 E = textureLod(uEnv, n, 5.).rgb * uEnvGain * .75; E = mix(E, lum(E) * uLampC / lum(uLampC), .55); // what comes back from the boards is as warm as they are
  for (int i = 0; i < 4; i++) { vec3 q = uLamp[i].xyz - p; float d2 = dot(q, q) + .012, f = dot(n, q) / sqrt(d2); E += uLampC * uLamp[i].w * (max(0., f) * .88 + .10 + through * max(0., -f)) / d2 / PI; }
  vec3 q = uBlaze.xyz - p; float d2 = dot(q, q) + .01; return E + uBlazeC * uBlaze.w * (max(0., dot(n, q) / sqrt(d2)) * .8 + .2) / d2 / PI;
}
vec3 gleamAt(vec3 p, vec3 n, vec3 v, vec3 f0, float rough) {
  float nv = sat(dot(n, v)), a = max(rough * rough, .002); vec3 r = reflect(-v, n), s = textureLod(uEnv, inRoom(p, r), sqrt(rough) * 5.6 - .2).rgb * uEnvGain * envBrdf(f0, rough, nv);
  for (int i = 0; i < 4; i++) { vec3 l = uLamp[i].xyz - p; float d2 = dot(l, l); l /= sqrt(d2); float nl = dot(n, l); if (nl <= 0.) continue; vec3 h = normalize(l + v); float w = min(a + .02 / sqrt(d2), 1.); s += min((f0 + (1. - f0) * pow(1. - sat(dot(v, h)), 5.)) * ggx(sat(dot(n, h)), w * w) * smith(nv + 1e-4, nl, w * w) * nl * uLamp[i].w / d2, vec3(5)) * uLampC; }
  return s;
}
void finish(vec3 c, vec3 n, float rough, float shine, vec4 now, vec4 was) { o0 = vec4(c * uLift, 1.); o1 = vec4(oct(n), rough, shine); o2 = vec4((now.xy / now.w - uJit.xy - was.xy / was.w) * .5, 0., 0.); seal(); }
`;
export const TURN = `vec3 turn(vec4 q, vec3 p) { return p + 2. * cross(q.xyz, cross(q.xyz, p) + q.w * p); }`;
// everything such a thing needs to know of the room
export const light = S => ({...S.U, uLift: S.side.in.uLift, uEnv: S.side.in.uEnv, uLamp: S.side.in.uLamp, uProbe: S.side.in.uProbe});
export const solid = (vertexShader, fragmentShader, uniforms, o = {}) => new T.RawShaderMaterial({glslVersion: T.GLSL3, vertexShader, fragmentShader, uniforms, blending: T.NoBlending, ...o});
export const AIRY = {depthWrite: false, transparent: true, side: T.DoubleSide, blending: T.CustomBlending, blendSrc: T.OneFactor, blendDst: T.OneMinusSrcAlphaFactor};
// What is painted over a target with two pictures and leaves the second as it is. A shader with two outputs would be made by the driver once more when
// it is first drawn, for it only ever expects one: half a second in which nothing else moves, and the company on the loading screen stands still
export const upper = m => { m.onBeforeRender = R => { const gl = R.getContext(); gl.drawBuffers([gl.COLOR_ATTACHMENT0, gl.NONE]); }; m.onAfterRender = R => { const gl = R.getContext(); gl.drawBuffers([gl.COLOR_ATTACHMENT0, gl.COLOR_ATTACHMENT1]); }; return m; };
export const put = (S, to, g, m, order = 0) => { const q = new T.Mesh(g, m); q.frustumCulled = false; q.matrixAutoUpdate = false; q.renderOrder = order; to.add(q); return q; };
// many of one shape: base, how many, [name, numbers each]
export function many(base, n, names) { const g = new T.InstancedBufferGeometry(), out = {}; g.index = base.index; for (const k in base.attributes) g.setAttribute(k, base.attributes[k]); for (const [k, size] of names) { const a = new T.InstancedBufferAttribute(new Float32Array(n * size), size); a.usage = T.DynamicDrawUsage; g.setAttribute(k, a); out[k] = a; } g.instanceCount = 0; return [g, out]; }

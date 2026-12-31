// Ice and breath on a window. Glass is coldest where it meets wood, which carries its warmth away, and at the
// foot of every pane, where the air it has cooled sinks down and lies upon the bar. So each pane freezes and
// mists over for itself: a line along its lower edge first, then up its sides, and its top last. The panes near
// the sill, where the cold of the whole window gathers, and those beside the wall are ahead of the others.
// The crystals are drawn once, as ferns grow: a stem that bends, and from it ribs, and from those smaller ribs,
// all at the angle at which water likes to freeze. They start at specks and scratches and point into the pane.
import * as T from './vendor/three.js';

export const FROST = `uniform sampler2D uFerns; uniform vec2 uIce; // how much ice, how much breath
float soft_(float a, float b, float k) { float h = clamp(.5 + .5 * (b - a) / k, 0., 1.); return mix(b, a, h) - k * h * (1. - h); }
// g: metres from the lower corner of a window, whole: how large it is, cols: panes side by side (two rows to a sash).
// How far, in metres, a point is from where the cold has got to, below nought behind it; and which pane it is in
vec3 cold(vec2 g, vec2 whole, float cols, float a, float s) {
  float half_ = whole.y * .5, sash = step(half_, g.y); vec2 size = vec2((whole.x - .10) / cols, (half_ - .104) * .5), f = vec2(g.x - .05, g.y - sash * half_ - .064) / size, cell = clamp(floor(f), vec2(0), vec2(cols - 1., 1.)), p = (f - cell) * size; cell.y += 2. * sash;
  float up = cell.y / 3., wall = abs((cell.x + .5) * 2. / cols - 1.), L = sat(a * mix(1.08, mix(.36, 1., a * a), up) + (.16 * (wall - .4) + .12 * (h21(cell * 7. + s) - .5)) * smoothstep(0., .3, a) * (1. - a * .6));
  float d = soft_(p.y - .008 - size.y * (.05 + .78 * pow(L, 1.15)) * smoothstep(0., .06, a), min(p.x, size.x - p.x) - .010 - size.x * .32 * smoothstep(.10, 1., L) * mix(1.25, .60, sat(p.y / size.y)), .06); d = soft_(d, size.y - p.y - .010 - size.y * .24 * smoothstep(.50, 1., L), .05);
  return vec3(d - ((fbm(g * 7. + s * 7.3 + cell * 3.1) - .47) * .13 + (fbm(g * 27. + s) - .47) * .04) * smoothstep(0., .2, a), cell); }
// How much ice, how thick, and its slope. wide: how much broader the ferns are, for a window that is only ever seen from the side
vec4 frost(vec2 g, vec2 whole, float cols, float s, float wide) {
  float a = uIce.x; if (a < .004) return vec4(0); vec3 k3 = cold(g, whole, cols, a, s); float d = k3.x; vec2 q = g * vec2(1.25 / wide, 1.25) + h22(k3.yz + s) * 3.; const float e = 1. / 700.; float t = texture(uFerns, q).r; vec2 n = vec2(texture(uFerns, q + vec2(e, 0)).r - t, texture(uFerns, q + vec2(0, e)).r - t);
  float film_ = smoothstep(.012, -.085, d), reach = smoothstep(.060, -.025, d), k = sat(film_ * (.50 + .30 * fbm(g * 41.)) + reach * t * 1.05) * smoothstep(0., .05, a); return vec4(k, t * reach, n * reach); }
// Breath upon the glass: drops too fine to see, and never so many that the country is gone. A drop that runs through it leaves a clear track.
float breath(vec2 g, vec2 whole, float cols, float s, vec4 water) {
  float a = uIce.y; if (a < .004) return 0.; return .66 * smoothstep(.030, -.075, cold(g, whole, cols, a, s + 3.).x) * (.80 + .25 * fbm(g * 60.)) * smoothstep(0., .06, a) * (1. - .92 * max(water.z, smoothstep(.12, .6, water.w))); }`;

export function ferns(size = 1024) {
  const R = Math.random, page = (w, h) => { const c = document.createElement('canvas'); c.width = w; c.height = h; const x = c.getContext('2d', {alpha: false}); x.fillStyle = '#000'; x.fillRect(0, 0, w, h); x.globalCompositeOperation = 'lighten'; return [c, x]; }, U = size / 4;
  // one fern to a sheet, standing on its lower edge
  const fern = () => {
    const [c, x] = page(U, U * 1.25), k = U / 200, lots = new Map(); x.lineCap = 'round'; const line = (a, b, d, e, w, v) => { const key = Math.round(v * 10) + ':' + Math.max(1, Math.round(w * 3)); (lots.get(key) || lots.set(key, []).get(key)).push([a, b, d, e]); };
    const grow = (px, py, a, len, w, deep, bend) => {
      const n = Math.max(3, Math.round(len / (deep ? 8 : 12))), s = len / n; for (let i = 0; i < n; i++) { const t = i / n, qx = px + Math.cos(a) * s, qy = py + Math.sin(a) * s; line(px, py, qx, qy, w * (1 - .70 * t), (deep === 0 ? 1 : deep === 1 ? .82 : .60) * (1 - .45 * t)); px = qx; py = qy; a += bend * (.6 + .8 * R()) + (R() - .5) * .05;
        if (deep < 2 && i > 0) for (const q of [-1, 1]) if (R() < .95) grow(px, py, a + q * (.86 + .22 * R()), len * (deep ? .28 : .36) * (1 - t) ** .7 * (.6 + .6 * R()) + 5, w * .62, deep + 1, bend * .4 - q * .012); }
    };
    grow(100, 246, -Math.PI / 2, 190 + 40 * R(), 3.6, 0, (R() - .5) * .09);
    for (const [key, all] of lots) { const [v, w] = key.split(':'), g = Math.round(v * 25.5); x.strokeStyle = `rgb(${g},${g},${g})`; x.lineWidth = w / 3 * k; x.beginPath(); for (const [a, b, d, e] of all) { x.moveTo(a * k, b * k); x.lineTo(d * k, e * k); } x.stroke(); } return c;
  };
  const kinds = Array.from({length: 7}, fern), [c, x] = page(size, size);
  for (let i = 0; i < 190; i++) { const px = R() * size, py = R() * size, a = (R() + R() - 1) * 1.9, k = (.42 + .75 * R() ** 1.7) * (R() < .5 ? -1 : 1), f = kinds[i % 7], h = Math.abs(k); x.globalAlpha = .45 + .55 * R(); for (let ox = -size; ox <= size; ox += size) for (let oy = -size; oy <= size; oy += size) { if (Math.abs(px + ox - size / 2) > size / 2 + U * 1.4 || Math.abs(py + oy - size / 2) > size / 2 + U * 1.4) continue; x.setTransform(Math.cos(a) * k, Math.sin(a) * k, -Math.sin(a) * h, Math.cos(a) * h, px + ox, py + oy); x.drawImage(f, -U / 2, -U * 1.25); } }
  const t = new T.CanvasTexture(c); t.wrapS = t.wrapT = T.RepeatWrapping; t.minFilter = T.LinearMipmapLinearFilter; t.generateMipmaps = true; t.colorSpace = T.NoColorSpace; t.anisotropy = 16; return t;
}

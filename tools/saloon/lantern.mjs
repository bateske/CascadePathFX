// The lantern of this house: a fat glass onion under a floppy tin hat, in a cage bent by hand.
// It hangs from the origin and is one unit high; `K` makes it as large as it is wanted.
import {THREE, v, lathe, pipe, ball, at} from './parts.mjs';
const PI = Math.PI;
export const GLASS = [[.108, -.428], [.128, -.450], [.176, -.500], [.216, -.560], [.234, -.625], [.226, -.690], [.196, -.755], [.158, -.805], [.140, -.832]];
export const FLAME = -.665; // where the middle of the fire is

export function lantern(b, node, K, o) {
  const M = at(0, 0, 0, 0, 0, 0, K), put = {...o, node, matrix: M}, add = (prof, mat, q = {}) => lathe(b, prof, {...put, mat, seg: 44, ...q});
  const hat = M.clone().multiply(at(.004, -.40, 0, .035, 0, .075)).multiply(at(0, .40, 0));
  // tank, burner and collars
  add([[0, -1.0], [.205, -1.0], [.222, -.996], [.226, -.984], [.212, -.974], [.246, -.955], [.266, -.925], [.262, -.895], [.232, -.872], [.176, -.862], [.170, -.850], [.176, -.838], [.166, -.826], [.140, -.824], [.066, -.830], [.058, -.808], [.034, -.790], [.030, -.778], [0, -.778]], 'lampbrass', {seg: 52});
  add([[.263, -.932], [.272, -.926], [.272, -.918], [.263, -.912]], 'tin', {seg: 52});
  add([[.112, -.436], [.134, -.440], [.140, -.428], [.132, -.412], [.112, -.404]], 'lampbrass');
  for (let i = 0; i < 12; i++) { const a = i * PI / 6; lathe(b, [[0, .004], [.007, .0025], [.009, 0]], {...put, mat: 'soot', matrix: M.clone().multiply(at(Math.cos(a) * .137, -.426, Math.sin(a) * .137, 0, -a, -PI / 2)), seg: 8}); }
  // the hat
  const tin = {...put, matrix: hat};
  lathe(b, [[0, -.205], [.040, -.206], [.078, -.222], [.103, -.256], [.108, -.296], [.098, -.326], [.106, -.340], [.150, -.352], [.212, -.366], [.262, -.392], [.292, -.424], [.297, -.434], [.290, -.437], [.254, -.408], [.206, -.384], [.120, -.372], [0, -.372]], {...tin, mat: 'tin', seg: 56});
  lathe(b, [[.099, -.330], [.1105, -.326], [.1125, -.311], [.108, -.298]], {...tin, mat: 'lampbrass', seg: 48});
  lathe(b, [[.0, -.166], [.018, -.168], [.030, -.182], [.030, -.196], [.022, -.206], [.034, -.212]], {...tin, mat: 'lampbrass', seg: 24});
  { const q = []; for (let i = 0; i < 40; i++) { const a = i / 40 * 2 * PI + PI / 2, r = .088 * (1 + .05 * Math.sin(a * 2 + .6)); q.push(v(Math.cos(a) * r, -.092 + Math.sin(a) * r * .98, .012 * Math.sin(a * 2))); } pipe(b, q, .0135, {...put, mat: 'iron', loop: true, seg: 12, steps: 56}); }
  // four bent wires and a belt
  for (let i = 0; i < 4; i++) {
    const a = PI / 4 + i * PI / 2, bend = [.012, -.010, .015, -.014][i], p = [[.216, -.392], [.262, -.450], [.284, -.530], [.292, -.620], [.286, -.715], [.268, -.800], [.246, -.872], [.244, -.892]].map(([r, y], j) => v(Math.cos(a + bend * Math.sin(j * 1.9) * 3) * r, y, Math.sin(a + bend * Math.sin(j * 1.9) * 3) * r));
    pipe(b, p, .0115, {...put, mat: 'iron', seg: 10, step: .02}); ball(b, .017, {...put, mat: 'lampbrass', seg: 14, rows: 10, matrix: M.clone().multiply(at(Math.cos(a) * .292, -.622, Math.sin(a) * .292))});
  }
  pipe(b, Array.from({length: 48}, (_, i) => { const a = i / 48 * 2 * PI; return v(Math.cos(a) * .287, -.622 + .006 * Math.sin(a * 3 + 1), Math.sin(a) * .287); }), .0062, {...put, mat: 'iron', loop: true, seg: 8, steps: 72});
  // the wheel that turns the wick up
  const W = M.clone().multiply(at(.075, -.846, .175, PI / 2 - .2, 0, -.38)); lathe(b, [[.006, -.06], [.006, .040]], {...put, mat: 'lampbrass', matrix: W, seg: 10});
  for (let i = 0; i < 9; i++) lathe(b, [[0, .006], [.0085, .005], [.0105, 0], [.0085, -.005], [0, -.006]], {...put, mat: 'lampbrass', matrix: W.clone().multiply(at(Math.cos(i * PI / 4.5) * .029, .046, Math.sin(i * PI / 4.5) * .029)), seg: 10}); lathe(b, [[0, .053], [.026, .052], [.030, .046], [.026, .040], [0, .039]], {...put, mat: 'lampbrass', matrix: W, seg: 20});
}

// Links from a point up to where it is nailed. They stand still while the lantern swings.
export function chain(b, x, y, z, top, r, o) {
  const l = r * 2.9, n = Math.max(1, Math.round((top - y) / l)), s = (top - y) / n;
  for (let i = 0; i < n; i++) { const g = [], a = i % 2 ? PI / 2 : 0; for (let j = 0; j < 20; j++) { const t = j / 20 * 2 * PI, e = Math.sin(t), h = Math.cos(t) * r * .78; g.push(v(x + h * Math.cos(a), y + (i + .5) * s + e * r * .8 + Math.sign(e) * Math.min(1, Math.abs(e) * 2) * (s * .5 - r * .42), z + h * Math.sin(a))); } pipe(b, g, r * .24, {...o, loop: true, seg: 8, steps: 26}); }
}

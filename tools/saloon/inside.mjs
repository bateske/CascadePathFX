// The room. The cabinet stands at the origin and faces +z, the door is at z = 4.7. On the left
// the bar, its shelves and the windows, on the right a nook with the piano and one poster. Behind the
// two windows to the street the room is wider: a stove on one side, a card table on the other.
import {gold} from './nugget.mjs';
import {THREE, v, rnd, seed, board, planks, slab, solid, lathe, pipe, ball, at, screw, line, curve, inset, letters, area, place} from './parts.mjs';
import {sash, gltf, thin, tree, OX, MAN, WOMAN, STREET} from './outside.mjs';
import {lantern, chain, FLAME} from './lantern.mjs';
import {readFileSync} from 'node:fs';
const X = v(1, 0, 0), Y = v(0, 1, 0), Z = v(0, 0, 1), PI = Math.PI, neg = a => a.clone().negate(), room = {atlas: 'in'};
export const W = 3.15, LEFT = -2.72, BACK = -7.25, FRONT = 4.6, NOOK = -2.9, NX = .75, TOP = 3.35;
export const PARLOUR = {x0: -5.15, x1: 5.15, z0: 1.55}, WINDOWS = [[-5.90, 2.1], [.72, 1.34], [3.1, 1.2, PARLOUR.x0]], SILL = 1.22, HIGH = 1.82;

function shell(b) {
  seed(21);
  const wall = {...room, wear: 0, mat: 'wall', wid: .205, along: Y, thk: .02, r: .005, gap: .004, uneven: .002, warp: .003, caps: false, lm: .8};
  planks(b, {...room, wear: 0, mat: 'floor', at: v(-W, 0, BACK), w: FRONT - BACK + .1, h: 2 * W, wid: .195, along: Z, face: Y, joint: 3.6, gap: .004, r: .005, thk: .02, uneven: .0012, warp: .002, lm: 1.1});
  const {x0, x1, z0} = PARLOUR, open = (list, from) => list.map(([z, w]) => [SILL - .02, z - w / 2 - .05 - from, SILL + HIGH + .03, z + w / 2 + .05 - from]), far = {...wall, lm: .5};
  planks(b, {...wall, at: v(LEFT, 0, BACK), w: TOP, h: z0 - BACK, face: X, holes: open(WINDOWS.slice(0, 2), BACK)});
  planks(b, {...wall, at: v(W, 0, z0), w: TOP, h: z0 - NOOK, face: neg(X)});
  planks(b, {...wall, at: v(W, 0, NOOK), w: TOP, h: W - NX, face: Z, lm: 1.2});
  planks(b, {...wall, at: v(NX, 0, NOOK), w: TOP, h: NOOK - BACK, face: neg(X), lm: .5});
  planks(b, {...wall, at: v(NX, 0, BACK), w: TOP, h: W + NX, face: Z});
  planks(b, {...wall, at: v(x0, 0, FRONT), w: TOP, h: x1 - x0, face: neg(Z), holes: [[-1, -x0 - .66, 2.66, .66 - x0], ...STREET.map(q => [q.y - .05, q.x - q.w / 2 - .03 - x0, q.y + q.h + .03, q.x + q.w / 2 + .03 - x0])], lm: .4});
  planks(b, {...far, at: v(LEFT, 0, z0), w: TOP, h: LEFT - x0, face: Z}); planks(b, {...far, at: v(x1, 0, z0), w: TOP, h: x1 - W, face: Z});
  planks(b, {...far, at: v(x0, 0, z0), w: TOP, h: FRONT - z0, face: X, holes: open(WINDOWS.slice(2), z0)}); planks(b, {...far, at: v(x1, 0, FRONT), w: TOP, h: FRONT - z0, face: neg(X)});
  for (const [x, w] of [[x0, -W - x0], [W, x1 - W]]) {
    planks(b, {...room, wear: 0, mat: 'floor', at: v(x, 0, z0), w: FRONT - z0 + .1, h: w, wid: .195, along: Z, face: Y, gap: .004, r: .005, thk: .02, uneven: .0012, warp: .002, lm: .6});
    planks(b, {...room, wear: 0, mat: 'ceiling', at: v(x + w, TOP, z0), w: FRONT - z0, h: w, wid: .24, along: Z, face: neg(Y), thk: .02, caps: false, lm: .3});
  }
  for (const x of [LEFT, W]) { board(b, {...room, mat: 'timber', len: FRONT - z0, wid: .17, thk: .20, at: v(x, TOP - .20, (FRONT + z0) / 2), along: Z, face: neg(Y), r: .012, caps: false, tint: .5, lm: .4}); board(b, {...room, mat: 'timber', len: TOP - .2, wid: .15, thk: .15, at: v(x, (TOP - .2) / 2, z0 + .075), along: Y, face: Z, closed: true, r: .012, caps: false, tint: .62, lm: .6}); }
  for (const q of STREET) { const o = {...room, wear: 0, mat: 'wainscot', lm: .5}, y = q.y + q.h / 2, zc = 4.665, d = .15; // how the two windows look from within
    for (const e of [-1, 1]) { board(b, {...o, len: q.h + .02, wid: d, thk: .02, at: v(q.x + e * q.w / 2, y, zc), along: Y, face: v(-e, 0, 0), caps: false}); board(b, {...o, len: q.h + .02, wid: .12, thk: .022, at: v(q.x + e * (q.w / 2 + .058), y, FRONT - .022), along: Y, face: neg(Z), r: .006}); }
    board(b, {...o, len: q.w, wid: d, thk: .02, at: v(q.x, q.y + q.h, zc), along: X, face: neg(Y), caps: false}); board(b, {...o, len: q.w + .30, wid: .13, thk: .026, at: v(q.x, q.y + q.h + .06, FRONT - .026), along: X, face: neg(Z), r: .006});
    board(b, {...o, len: q.w + .28, wid: .27, thk: .035, at: v(q.x, q.y + .004, 4.605), along: X, face: Y, closed: true, r: .008}); }
  planks(b, {...room, wear: 0, mat: 'ceiling', at: v(W, TOP, BACK), w: FRONT - BACK, h: 2 * W, wid: .24, along: Z, face: neg(Y), thk: .02, caps: false, lm: .4});
  for (let z = -6.3; z < 4.5; z += 1.9) board(b, {...room, mat: 'timber', len: z > z0 ? x1 - x0 : 2 * W, wid: .16, thk: .20, at: v(0, TOP - .20, z), along: X, face: neg(Y), r: .012, caps: false, tint: .5, lm: .5});
  const trim = (from, to, face, lm = .8) => { const d = to.clone().sub(from), len = d.length(), mid = from.clone().add(to).multiplyScalar(.5), o = {...room, mat: 'wainscot', len, along: d, face, caps: false, lm};
    board(b, {...o, wid: .17, thk: .022, at: mid.clone().addScaledVector(face, .022).setY(.085), r: .008}); board(b, {...o, wid: .075, thk: .030, at: mid.clone().addScaledVector(face, .030).setY(1.04), r: .010}); board(b, {...o, wid: .03, thk: .042, at: mid.clone().addScaledVector(face, .042).setY(1.088), r: .012}); };
  trim(v(LEFT, 0, z0), v(LEFT, 0, BACK), X); trim(v(-W, 0, BACK), v(NX, 0, BACK), Z); trim(v(NX, 0, NOOK), v(W, 0, NOOK), Z, 1); trim(v(W, 0, NOOK), v(W, 0, z0), neg(X), .5);
  trim(v(x0, 0, z0), v(LEFT, 0, z0), Z, .4); trim(v(W, 0, z0), v(x1, 0, z0), Z, .4); trim(v(x0, 0, FRONT), v(x0, 0, z0), X, .3); trim(v(x1, 0, z0), v(x1, 0, FRONT), neg(X), .3);
  board(b, {...room, mat: 'wainscot', len: TOP, wid: .10, thk: .10, at: v(NX + .0, TOP / 2, NOOK + .035), along: Y, face: Z, r: .008, caps: false});
  for (const [z, w, x = LEFT] of WINDOWS) sash(b, place(v(x, SILL, z), neg(Z), X).multiply(at(0, 0, .0)), {w, h: HIGH, cols: w > 2 ? 4 : 3, rows: 4, atlas: 'in', kind: 'alley', mat: 'wainscot', casing: .13, lm: 1});
}

// What is seen through the windows from the street, and in passing: company was here, and will be again.
function parlour(b) {
  seed(83);
  const {x0, x1, z0} = PARLOUR, S = {...room, wear: .6}, small = {...S, kind: 'V'}, T = (x, y, z, ...q) => at(x, y, z, ...q);
  const chair = (x, z, turn) => { const M = T(x, 0, z, 0, turn), P = (a, c, d) => v(a, c, d).applyMatrix4(M), D = (a, c, d) => v(a, c, d).transformDirection(M), o = {...small, mat: 'stain', seg: 9, step: .12};
    for (const e of [-1, 1]) { pipe(b, [P(e * .195, 0, -.19), P(e * .19, .45, -.185), P(e * .20, .80, -.215), P(e * .205, 1.06, -.26)], .018, o); lathe(b, [[0, .030], [.012, .026], [.020, .012], [.017, 0]], {...o, seg: 12, matrix: T(...P(e * .205, 1.055, -.259).toArray())}); pipe(b, [P(e * .20, 0, .19), P(e * .195, .46, .18)], .018, o); for (const y of [.14, .26]) pipe(b, [P(e * .195, y, -.188), P(e * .197, y, .187)], .010, {...o, seg: 7}); }
    for (const [y, w] of [[.60, .055], [.76, .06], [.93, .085]]) board(b, {...small, mat: 'stain', len: .385, wid: w, thk: .012, at: P(0, y, -.196 - (y - .45) * .10), along: D(1, 0, 0), face: D(0, .1, 1), closed: true, r: .005});
    for (const d of [-.188, .187]) pipe(b, [P(-.195, .19, d), P(.195, .19, d)], .010, {...o, seg: 7});
    slab(b, {...small, mat: 'straw', outline: line([-.20, -.19], [.20, -.19], [.215, .20], [-.215, .20]), thk: .028, r: .010, back: true, matrix: M.clone().multiply(T(0, .468, 0, -PI / 2, 0, PI)), tint: .8}); };
  const table = (x, z, r) => { lathe(b, [[0, .745], [r - .02, .745], [r, .738], [r, .716], [r - .02, .708], [0, .708]], {...S, mat: 'worn', disc: true, seg: 48, lm: .7, matrix: T(x, 0, z)}); lathe(b, [[.10, .708], [.055, .67], [.045, .60], [.070, .50], [.082, .42], [.050, .34], [.062, .24], [.085, .20], [.07, .12], [0, .12]], {...small, mat: 'stain', seg: 26, matrix: T(x, 0, z)});
    for (let i = 0; i < 4; i++) { const a = i * PI / 2 + .5; pipe(b, [v(x + Math.cos(a) * .05, .22, z + Math.sin(a) * .05), v(x + Math.cos(a) * .20, .19, z + Math.sin(a) * .20), v(x + Math.cos(a) * .36, .025, z + Math.sin(a) * .36)], .026, {...small, mat: 'stain', seg: 10, step: .05}); } };
  const hat = (x, y, z, mat, tint, lean) => { const M = T(x, y, z, PI / 2 - lean, 0, rnd(-.12, .12)); lathe(b, [[0, .118], [.045, .124], [.082, .116], [.094, .085], [.099, .020], [.108, .006], [.150, .002], [.182, .014], [.186, .010], [.150, -.004], [.104, -.004], [0, -.002]], {...small, mat, tint, seg: 40, matrix: M.clone().multiply(at(0, 0, 0, 0, 0, 0, v(.92, 1, 1.12)))}); lathe(b, [[.099, .012], [.1015, .014], [.0995, .034], [.097, .036]], {...small, mat: 'soot', seg: 40, matrix: M.clone().multiply(at(0, 0, 0, 0, 0, 0, v(.92, 1, 1.12)))}); };
  const peg = (x, y) => { lathe(b, [[0, .10], [.012, .098], [.016, .088], [.009, .076], [.009, 0]], {...small, mat: 'worn', seg: 12, matrix: T(x, y, z0 + .034, PI / 2 - .18)}); }, rail = (xa, xb, y) => board(b, {...S, mat: 'wainscot', len: xb - xa, wid: .10, thk: .026, at: v((xa + xb) / 2, y, z0 + .034), along: X, face: Z, r: .008, lm: .5, closed: true, tint: 1.3});
  const lamp = (name, x, y, z, r, K) => { b.nodes[name] = T(x, y, z, 0, r, 0).toArray(); lantern(b, name, K, room); b.glass.push({node: name, k: K}); b.flames.push({at: [x, y + FLAME * K, z], size: 0, w: 1.5}); chain(b, x, y - .012, z, TOP + .01, .026, {...room, mat: 'iron'}); };
  const drink = (shape, x, y, z, tone) => b.bottles.push({shape, m: T(x, y, z, 0, rnd(6)).toArray(), tone});

  { // on the left: a stove, a line of pegs, a shelf of jugs, and two chairs drawn up to the warmth
    const x = -3.17, z = 2.05, M = T(x, 0, z), iron = {...S, mat: 'iron', seg: 40, lm: .6, matrix: M};
    for (let i = 0; i < 3; i++) { const a = i * 2.1 + .3; pipe(b, [v(x + Math.cos(a) * .17, .20, z + Math.sin(a) * .17), v(x + Math.cos(a) * .25, .12, z + Math.sin(a) * .25), v(x + Math.cos(a) * .27, .012, z + Math.sin(a) * .27)], .020, {...small, mat: 'iron', seg: 9, step: .03}); }
    lathe(b, [[0, .18], [.20, .18], [.235, .20], [.235, .235], [.205, .26], [.215, .30], [.262, .42], [.285, .54], [.280, .66], [.250, .78], [.215, .86], [.205, .89], [.240, .905], [.245, .93], [.225, .95], [.12, .985], [.082, 1.00], [.080, 1.03]], iron); for (const [y, r] of [[.40, .262], [.70, .278]]) lathe(b, [[r - .010, y - .012], [r + .010, y - .008], [r + .010, y + .008], [r - .010, y + .012]], iron);
    lathe(b, [[.066, 1.00], [.066, 1.62, 1], [.072, 1.622], [.072, 1.66], [.066, 1.662, 1], [.066, 2.40, 1], [.072, 2.402], [.072, 2.44], [.066, 2.442, 1], [.066, TOP]], {...iron, seg: 26}); lathe(b, [[.066, TOP - .05], [.13, TOP - .02], [.14, TOP - .002]], {...iron, seg: 26});
    slab(b, {...small, mat: 'iron', outline: line([-.085, -.065], [.085, -.065], [.085, .065], [-.085, .065]), thk: .02, r: .006, matrix: M.clone().multiply(T(-.16, .54, .245, 0, -.55)), tint: 1.2});
    lathe(b, [[0, 1.035], [.075, 1.035], [.088, 1.05], [.092, 1.10], [.080, 1.15], [.050, 1.175], [.018, 1.182], [.016, 1.20], [0, 1.204]], {...small, mat: 'pewter', seg: 30, matrix: T(x + .155, -.085, z + .02)}); pipe(b, [v(x + .235, 1.03, z + .02), v(x + .275, 1.045, z + .02), v(x + .305, 1.09, z + .02)], .012, {...small, mat: 'pewter', seg: 9, step: .02}); // a kettle at the edge of it
    rail(-4.86, -3.74, 1.86); for (const [i, px] of [-4.70, -4.36, -4.02].entries()) { peg(px, 1.86); if (i !== 1) hat(px, 1.775, z0 + .115, i ? 'leather' : 'straw', i ? .62 : .92, .30); }
    for (let i = 0; i < 7; i++) pipe(b, Array.from({length: 22}, (_, j) => { const a = j / 22 * 2 * PI, r = .128 + .010 * Math.sin(i * 2.4 + a); return v(-4.36 + Math.cos(a) * r * .82, 1.725 + Math.sin(a) * r * 1.12, z0 + .060 + i * .006 + .004 * Math.sin(a * 2 + i)); }), .0062, {...small, mat: 'straw', loop: true, seg: 6, steps: 34, tint: .9}); // a rope
    board(b, {...S, mat: 'worn', len: 1.02, wid: .22, thk: .03, at: v(-4.12, 2.36, z0 + .13), along: X, face: Y, closed: true, r: .006, lm: .5, tint: .7}); for (const q of [-.40, .40]) slab(b, {...small, mat: 'worn', outline: [[0, 0], [.18, 0], [.17, -.025], [.02, -.17], [0, -.17]], thk: .025, r: .004, back: true, matrix: T(-4.12 + q + .012, 2.33, z0 + .022, 0, -PI / 2), tint: .7});
    for (const [q, shape, tone] of [[-.40, 1, 3], [-.24, 3, 0], [-.13, 3, 2], [.10, 0, 1], [.21, 2, 2], [.39, 1, 0]]) drink(shape, -4.12 + q, 2.36, z0 + .13 + rnd(-.02, .02), tone);
    chair(-3.88, 2.62, 1.95); chair(-3.30, 3.12, PI - .25); lamp('lamp6', -3.72, 2.86, 3.18, .9, .72);
    // something green on the sill, which needs no care
    const c = T(-2.94, STREET[0].y + .004, 4.60); lathe(b, [[0, 0], [.044, 0], [.058, .075], [.066, .078], [.066, .098], [.057, .099], [.054, .088], [0, .088]], {...small, mat: 'redletter', tint: 1.4, seg: 26, matrix: c});
    { const g = new THREE.SphereGeometry(.052, 48, 20); const p = g.attributes.position; for (let i = 0; i < p.count; i++) { const a = Math.atan2(p.getZ(i), p.getX(i)), k = 1 + .10 * Math.cos(a * 11) * Math.sin(Math.acos(Math.max(-1, Math.min(1, p.getY(i) / .052)))); p.setXYZ(i, p.getX(i) * k, p.getY(i) * 1.42, p.getZ(i) * k); } g.computeVertexNormals(); solid(b, g, {...small, mat: 'leaf', tint: .5, matrix: c.clone().multiply(at(0, .150, 0))}); }
    drink(2, -2.28, STREET[0].y + .004, 4.60, 1);
  }
  { // on the right: a round table where a game was left lying, a barrel, a glass on the wall and a pair of long horns
    const x = 4.0, z = 3.05; table(x, z, .50); chair(x - .70, z + .18, PI / 2 + .1); chair(x + .16, z - .74, .15); chair(x + .74, z + .10, -PI / 2 - .3); lamp('lamp7', x - .02, 2.80, z, 2.1, .72);
    for (let i = 0; i < 11; i++) { const a = rnd(6.28), d = i < 5 ? .33 : rnd(.05, .30), px = i < 5 ? x - .16 + i * .017 : x + Math.cos(a) * d, pz = i < 5 ? z + .30 + i * .006 : z + Math.sin(a) * d; slab(b, {...small, mat: 'ivory', outline: line([-.031, -.044], [.031, -.044], [.031, .044], [-.031, .044]), thk: .0008, r: .0002, matrix: T(px, .7465 + i * .0009, pz, -PI / 2, 0, i < 5 ? .2 - i * .12 : a), tint: 1}); }
    drink(0, x + .20, .745, z - .16, 0); drink(4, x + .06, .745, z - .20, 4); drink(4, x - .30, .745, z + .10, 4); drink(4, x + .27, .745, z + .14, 4);
    const B = T(4.72, 0, 1.98); lathe(b, [[0, .855], [.232, .855], [.236, .88], [.250, .88], [.268, .78], [.295, .60], [.302, .44], [.295, .28], [.268, .10], [.248, 0], [0, 0]], {...S, mat: 'worn', seg: 44, lm: .6, matrix: B, tint: .75}); for (const [y, r] of [[.80, .2655], [.62, .2935], [.26, .2935], [.08, .2655]]) lathe(b, [[r - .004, y - .024], [r + .004, y - .022], [r + .005, y + .022], [r - .003, y + .024]], {...small, mat: 'iron', seg: 44, matrix: B});
    drink(1, 4.66, .855, 1.94, 3); drink(4, 4.80, .855, 2.06, 4);
    // the looking glass, in a frame that was better once
    const my = 1.92, mx = 3.86, fr = {...S, mat: 'gilt', lm: .6}; slab(b, {...room, mat: 'mirror', outline: line([-.27, -.36], [.27, -.36], [.27, .36], [-.27, .36]), thk: .006, r: .001, matrix: T(mx, my, z0 + .036), lm: .4});
    slab(b, {...fr, outline: line([-.33, -.42], [.33, -.42], [.33, .42], [-.33, .42]), holes: [line([-.262, -.352], [.262, -.352], [.262, .352], [-.262, .352])], thk: .036, r: .014, matrix: T(mx, my, z0 + .060)});
    { const y = 2.66, k = place(v(mx + .02, y, z0 + .10), X, Z), P = (a, c, d) => v(a, c, d).applyMatrix4(k); slab(b, {...S, mat: 'worn', outline: line([0, 0, .13, 0, 2 * PI * 31 / 32, 31]), thk: .03, r: .008, matrix: T(mx + .02, y, z0 + .050), lm: .5, tint: .7}); lathe(b, [[0, .10], [.036, .092], [.050, .06], [.052, 0]], {...small, mat: 'leather', seg: 24, matrix: T(mx + .02, y, z0 + .05, PI / 2), tint: .6});
      for (const e of [-1, 1]) pipe(b, [P(e * .02, 0, -.01), P(e * .16, -.015, .0), P(e * .34, -.03, .035), P(e * .50, .02, .07), P(e * .60, .13, .075), P(e * .64, .25, .05)], .036, {...small, mat: 'ivory', seg: 14, step: .02, shape: t => 1.05 - .92 * t ** 1.5, tint: .62}); }
    peg(4.55, 1.86); peg(4.80, 1.86); rail(4.40, 4.95, 1.86); hat(4.55, 1.775, z0 + .115, 'soot', 2.2, .30);
    drink(1, 2.18, STREET[1].y + .004, 4.60, 3); drink(0, 2.36, STREET[1].y + .004, 4.61, 2); drink(3, 3.06, STREET[1].y + .004, 4.60, 0);
  }
}

// A framed panel with a raised field, facing +z of M. The origin is its middle.
function panel(b, M, w, h, o, deep = .022) {
  const x = X.clone().transformDirection(M), y = Y.clone().transformDirection(M), z = Z.clone().transformDirection(M), P = (a, c, d) => v(a, c, d).applyMatrix4(M);
  board(b, {...o, len: h, wid: w, thk: .01, at: P(0, 0, -deep), along: y, face: z, whole: true, caps: false, tint: .85, seg: .3});
  for (const s of [-1, 1]) { board(b, {...o, len: h, wid: .020, thk: .024, at: P(s * (w / 2 - .010), 0, .002), along: y, face: z, r: .009, caps: false, warp: 0, tint: .95}); board(b, {...o, len: w, wid: .020, thk: .024, at: P(0, s * (h / 2 - .010), .002), along: x, face: z, r: .009, caps: false, warp: 0, tint: .95}); }
  const k = .045, a = w / 2 - k, c = h / 2 - k;
  if (a > .03 && c > .03) slab(b, {...o, outline: line([-a, -c], [a, -c], [a, c], [-a, c]), r: .016, thk: deep, grain: h > w ? PI / 2 : 0, matrix: M.clone().multiply(at(0, 0, -.004)), tint: 1.05});
}

function bar(b) {
  seed(31);
  const z0 = -4.6, z1 = .9, L = z1 - z0, zc = (z0 + z1) / 2, fx = -1.75, o = {...room, mat: 'mahogany', lm: 1.1};
  // Whoever built it had more thirst than patience: four planks for a counter, none quite level, and a front
  // of whatever lengths there were. Nothing lines up, one piece of moulding is gone and one panel was kicked in.
  const nail = (p, n) => lathe(b, [[0, .0022], [.0028, .0018], [.0046, 0]], {...room, mat: 'iron', seg: 9, matrix: place(p, Math.abs(n.y) > .5 ? X : neg(Z), n).multiply(at(0, 0, 0, PI / 2))}), lengths = (cuts, a, c) => [a, ...cuts, c].slice(1).map((e, i) => [[a, ...cuts][i], e]);
  let px = -2.338; for (const [w, cuts, r] of [[.148, [-2.2], .006], [.187, [-3.3, -.62], .006], [.139, [-1.46], .006], [.182, [-2.86, -.98], .017]]) {
    for (const [a, c] of lengths(cuts, z0 - .05, z1 + .05 + rnd(-.022, .012))) { const low = rnd(.0004, .0034), cx = px + w / 2 + rnd(-.0014, .0014); board(b, {...o, mat: 'bartop', len: c - a - rnd(.003, .008), wid: w - rnd(.004, .008), thk: .050, at: v(cx, 1.105 - low, (a + c) / 2), along: v(rnd(-.0011, .0011), 0, 1), face: v(rnd(-.011, .011), 1, 0), r, closed: true, warp: .0024, whole: true, lm: 1.5, tint: rnd(.78, 1.18), seg: .3}); for (const [z, k] of [[a, 1], [c, -1]]) for (const q of [-.3, .28]) nail(v(cx + q * w, 1.1052 - low, z + k * rnd(.026, .040)), Y); }
    px += w; }
  board(b, {...room, mat: 'soot', len: L, wid: .60, thk: .02, at: v(-2.01, 1.052, zc), along: Z, face: Y, caps: false, lm: .2, wear: 0});
  for (const [x, y, w, r, cuts, gone] of [[fx + .055, 1.034, .028, .010, [-2.62, -.86]], [fx + .035, 1.008, .026, .009, [-3.4, -1.71, .12]], [fx + .018, .977, .040, .007, [-3.05, -1.98, -1.52, -.40], 2]]) lengths(cuts, z0 - .02, z1 + .02).forEach(([a, c], i) => { const h = y + rnd(-.0022, .0022), slope = rnd(-.0026, .0026); if (i === gone) { board(b, {...o, mat: 'frame', len: c - a, wid: w, thk: .01, at: v(x - .017, y, (a + c) / 2), along: Z, face: X, whole: true, tint: 1.15}); for (const z of [a + .07, c - .11]) nail(v(x - .015, y + rnd(-.006, .006), z), X); return; } board(b, {...o, len: c - a - rnd(.002, .007), wid: w, thk: .05, at: v(x + rnd(-.0016, .0016), h, (a + c) / 2), along: v(0, slope, 1), face: X, r, tint: rnd(.80, 1.12), caps: true}); });
  const n = 6, st = .105, cell = (L - st) / n;
  for (let i = 0; i <= n; i++) { const a = rnd(-.011, .011), z = z0 + st / 2 + cell * i; board(b, {...o, len: .80, wid: st + rnd(-.008, .004), thk: .03, at: v(fx + rnd(-.001, .003), .54, z), along: v(0, 1, a), face: X, r: .004, caps: false, tint: rnd(.78, 1.12)}); for (const y of [.215, .885]) for (const q of [-.026, .024]) nail(v(fx + .0032, y + rnd(-.012, .012), z + q + rnd(-.006, .006) + a * (y - .54)), X); }
  for (const [y, w, cuts] of [[.925, .09, [-2.84, -1.04]], [.17, .12, [-1.88]]]) for (const [a, c] of lengths(cuts, z0, z1)) board(b, {...o, len: c - a - rnd(.001, .005), wid: w - rnd(0, .006), thk: .03, at: v(fx + .001 + rnd(0, .003), y + rnd(-.003, .003), (a + c) / 2), along: v(0, rnd(-.0022, .0022), 1), face: X, r: .004, caps: true, tint: rnd(.80, 1.12)});
  for (let i = 0; i < n; i++) { const z = z0 + st / 2 + cell * (i + .5), M = place(v(fx, .555, z), neg(Z), X); if (i !== 3) { panel(b, M.multiply(at(rnd(-.003, .003), rnd(-.004, .004), 0, 0, 0, rnd(-.009, .009))), cell - st + .012, .662, {...o, tint: undefined}); continue; }
    // boarded up with what a crate was made of
    let y = .235; for (const [h, a] of [[.142, .012], [.128, -.017], [.155, .006], [.120, -.008], [.098, .021]]) { const len = cell - st + rnd(.03, .085), p = v(fx + .0125 + rnd(0, .003), y + h / 2, z + rnd(-.016, .016)); board(b, {...o, mat: rnd() < .6 ? 'worn' : 'frame', len, wid: h - rnd(.004, .012), thk: .014, at: p, along: v(0, a, 1), face: X, r: .003, warp: .004, closed: true, whole: true, tint: rnd(.62, 1.0)}); for (const e of [-1, 1]) for (const q of [-.27, .25]) nail(p.clone().add(v(.0006, q * h + a * e * len * .46, e * (len / 2 - rnd(.018, .030)))), X); y += h; } }
  for (const [a, c] of lengths([-2.95, -1.30], z0 - .015, z1 + .015)) board(b, {...o, mat: 'frame', len: c - a - .004, wid: .115 - rnd(0, .012), thk: .04, at: v(fx + .022 + rnd(-.002, .003), .056, (a + c) / 2), along: v(0, rnd(-.002, .002), 1), face: X, r: .010, tint: rnd(.55, .75)});
  board(b, {...o, len: .56, wid: 1.05, thk: .03, at: v(-2.03, .53, z1), along: X, face: Z, whole: true, caps: false}); panel(b, at(-2.03, .56, z1 + .018), .40, .70, o, .016);
  board(b, {...o, len: 1.0, wid: .56, thk: .03, at: v(-2.03, .53, z0), along: Y, face: neg(Z), whole: true, caps: false, lm: .4});
  // the foot rail
  const rx = fx + .185, ry = .185, brass = {...room, mat: 'rail'};
  pipe(b, [v(rx, ry, z1 + .06), v(rx, ry, zc), v(rx, ry, z0 - .06)], .0255, {...brass, seg: 28, step: .05, smooth: false});
  for (const [z, s] of [[z1 + .06, 1], [z0 - .06, -1]]) lathe(b, [[0, .038], [.012, .036], [.024, .024], [.030, .010], [.030, -.006, 1], [.024, -.008]], {...brass, matrix: at(rx, ry, z, s * PI / 2), seg: 22});
  for (const z of [.62, -.62, -1.86, -3.10, -4.34]) {
    lathe(b, [[.052, 0], [.052, .005], [.046, .010], [.026, .014], [.018, .022], [.0125, .040], [.0125, .120], [.017, .132], [.020, .146], [.020, .165]], {...brass, matrix: at(rx, 0, z), seg: 22});
    lathe(b, [[.0262, -.028], [.032, -.026], [.036, -.012], [.036, .012], [.032, .026], [.0262, .028]], {...brass, matrix: at(rx, ry, z, PI / 2), seg: 22});
    for (let i = 0; i < 3; i++) screw(b, at(rx + .039 * Math.cos(i * 2.1 + .4), .0105, z + .039 * Math.sin(i * 2.1 + .4), -PI / 2), .0045, brass);
  }
  // a tankard somebody left
  b.nodes.mug = at(-1.98, 1.105, -1.72, 0, .9).toArray(); b.loose.add('mug');
  const T = at(0, 0, 0), pew = {...room, node: 'mug', mat: 'pewter'};
  lathe(b, [[.046, 0], [.048, .004], [.046, .010], [.043, .014], [.0405, .06], [.0385, .118], [.0405, .122], [.0405, .127], [.038, .127, 1], [.036, .12], [.039, .02], [0, .016]], {...pew, matrix: T, seg: 36});
  lathe(b, [[.0425, .034], [.0445, .037], [.0425, .040]], {...pew, matrix: T, seg: 36});
  pipe(b, [v(.037, .108, 0), v(.060, .114, 0), v(.076, .098, 0), v(.074, .066, 0), v(.058, .040, 0), v(.039, .032, 0)], .0052, {...pew, matrix: T, step: .006, seg: 8});
  for (const [x, z] of [[-2.05, -3.55], [-1.93, -3.72]]) b.bottles.push({shape: 4, m: at(x, 1.105, z, 0, rnd(6)).toArray(), tone: 4});

  // the shelves behind
  const s0 = -4.52, s1 = -.30, sl = s1 - s0, sc = (s0 + s1) / 2, sh = {...room, mat: 'wainscot', lm: 1};
  for (const z of [s0, sc, s1]) { board(b, {...sh, len: 1.86, wid: .27, thk: .035, at: v(LEFT + .138, 1.98, z + .0175), along: Y, face: Z, closed: true, r: .004}); }
  const ys = [1.30, 1.72, 2.14, 2.56, 2.90];
  for (const y of ys) board(b, {...sh, len: sl, wid: .27, thk: .028, at: v(LEFT + .138, y, sc), along: Z, face: Y, closed: true, r: .005, tint: 1.15});
  board(b, {...sh, len: sl + .1, wid: .09, thk: .03, at: v(LEFT + .288, 2.945, sc), along: Z, face: X, r: .012});
  for (const y of ys.slice(0, 4)) for (let z = s0 + .10; z < s1 - .06; z += rnd(.088, .135)) {
    if (Math.abs(z - sc) < .07 || rnd() < .10) continue;
    const shape = [0, 0, 1, 1, 2, 3][Math.floor(rnd(6))], k = rnd(.92, 1.06);
    b.bottles.push({shape, m: at(LEFT + .15 + rnd(-.035, .055), y, z, 0, rnd(6.28), 0, k).toArray(), tone: [0, 0, 0, 1, 2, 2, 3, 5][Math.floor(rnd(8))]});
  }
}

function piano(b) {
  seed(41);
  const M = at(2.30, 0, -2.76, 0, -.13), own = (name, x, y, z) => { b.nodes[name] = b.shift(M.clone().multiply(at(x, y, z))).toArray(); }, o = {...room, mat: 'piano', lm: 1.3}, w = 1.50, P = (x, y, z) => v(x, y, z).applyMatrix4(M), D = a => a.clone().transformDirection(M), x = D(X), z = D(Z);
  const face = (len, wid, thk, px, py, pz, q = {}) => board(b, {...o, len, wid, thk, at: P(px, py, pz), along: x, face: z, r: .006, whole: true, ...q});
  const up = (len, wid, thk, px, py, pz, q = {}) => board(b, {...o, len, wid, thk, at: P(px, py, pz), along: Y, face: z, r: .006, whole: true, ...q});
  // the sides, with a scroll under each arm
  const cheek = [[0, 0], [.33, 0], [.33, .60], ...curve([[.33, .60], [.42, .615], [.52, .605], [.605, .625], [.632, .670], [.622, .725], [.585, .752], [.52, .760], [.455, .785], [.405, .845], [.365, .93], [.352, 1.02]], 36), [.352, 1.29], [0, 1.29]];
  for (const s of [-1, 1]) slab(b, {...o, outline: s < 0 ? cheek : cheek.map(p => [-p[0], p[1]]), thk: .055, r: .007, back: true, grain: PI / 2, matrix: M.clone().multiply(place(v(s * w / 2, 0, 0), s < 0 ? Z : neg(Z), v(s, 0, 0)))});
  const iw = w - .11;
  face(iw, .12, .03, 0, .065, .335); face(iw, .06, .03, 0, .585, .335);
  for (const s of [-1, 1]) up(.46, .09, .03, s * (iw / 2 - .045), .345, .335, {caps: false}); up(.46, .08, .03, 0, .345, .335, {caps: false});
  for (const s of [-1, 1]) panel(b, M.clone().multiply(at(s * .345, .345, .335)), .56, .46, o);
  face(iw, .30, .055, 0, .640, .47, {face: Y, along: x, r: .004, caps: false}); // the key bed
  face(iw, .064, .03, 0, .670, .618, {r: .012, warp: 0}); face(iw, .30, .02, 0, .598, .47, {face: neg(Y), caps: false, lm: .5});
  { // keys: 52 white, 36 black
    const n = 52, kw = .0236, x0 = -n * kw / 2, y = .7125; own('white', x0, y - .010, .454); own('black', x0, y - .010, .454); b.keys = {n, pitch: kw * 1.10, deep: .152 * 1.10}; const ivory = {...room, mat: 'ivory', lm: 1.7, warp: 0, whole: true, seg: 1}, down = new Set();
    for (let i = 0; i < n; i++) { const low = down.has(i) ? .004 : 0; board(b, {...ivory, node: 'white', len: .152, wid: kw - .0011, thk: .020, at: P(x0 + kw * (i + .5), y - low + rnd(-.0003, .0003), .530), along: z, face: Y, r: .0016, tint: rnd(.90, 1.05)}); }
    for (let i = 0; i < n - 1; i++) if (![2, 6].includes((i + 5) % 7)) board(b, {...room, node: 'black', mat: 'ebony', lm: 1.7, warp: 0, seg: 1, len: .096, wid: .0118, thk: .022, at: P(x0 + kw * (i + 1), y + .0115, .503), along: z, face: Y, r: .0028, tint: 1});
    for (const s of [-1, 1]) face((iw - n * kw) / 2 - .002, .050, .157, s * (n * kw / 2 + (iw - n * kw) / 4), .699, .605, {r: .008}); // low enough for the fall to lie over them
    face(iw, .010, .02, 0, .717, .457, {mat: 'crimson', caps: false});
  }
  { // the fall stands open against the board behind it, and turns down over the keys: nearly level, clear of the black ones, its lip in front of the white ones
    const high = .742, back = .16; own('fall', 0, high, .447); b.loose.add('fall'); const U = v(0, Math.cos(back), -Math.sin(back)), Q = v(0, Math.sin(back), Math.cos(back)), fold = {...o, node: 'fall', len: iw - .012, along: x, whole: true, closed: true, warp: 0, smooth: true /* a dent in it would stand out on the other side */, tint: 1.1, lm: 1.6}, on = (h, d, px = 0) => P(px, high + U.y * h + Q.y * d, .447 + U.z * h + Q.z * d), face_ = Q.clone().transformDirection(M);
    board(b, {...fold, wid: .176, thk: .015, at: on(.089, .008), face: face_, r: .006}); board(b, {...fold, wid: .0135, thk: .0365, at: on(.17025, .0325), face: face_, r: .005});
    board(b, {...fold, mat: 'lid', len: iw - .024, wid: .164, thk: .0012, at: on(.089, -.0082), face: face_.clone().negate(), r: .0006, scale: 1.5, closed: false, caps: false}); // the side that lies on top when it is shut
    for (const s of [-.28, .28]) ball(b, .0085, {...room, node: 'fall', mat: 'brass', seg: 16, rows: 10, matrix: M.clone().multiply(at(s, high + U.y * .128 + Q.y * .0125, .447 + U.z * .128 + Q.z * .0125))});
  }
  face(iw, .160, .02, 0, .776, .398, {caps: false, lm: 1}); face(iw, .054, .012, 0, .7325, .424, {face: Y, caps: false, r: .002, lm: 1}); // what the fall leaves open behind it when it is shut
  face(iw, .030, .05, 0, .862, .405, {r: .013, caps: false});
  face(iw, .055, .03, 0, .905, .352, {caps: false}); face(iw, .06, .03, 0, 1.262, .352, {caps: false});
  for (const px of [-iw / 2 + .035, -.255, .255, iw / 2 - .035]) up(.31, .07, .03, px, 1.082, .352, {caps: false});
  for (const s of [-1, 1]) panel(b, M.clone().multiply(at(s * .4575, 1.082, .352)), .335, .31, o); panel(b, M.clone().multiply(at(0, 1.082, .352)), .44, .31, o);
  const gild = {...room, mat: 'piano', tint: 1.35}; // carving on the middle panel
  for (const s of [-1, 1]) for (const [k, q] of [[1, 0], [.62, .055]]) { const p = []; for (let i = 0; i <= 26; i++) { const t = i / 26, a = t * 5.4, r = .038 * k * (1 - t * .78); p.push(v(s * (.052 + q + .028 * k - Math.cos(a) * r), 1.082 + (q ? -.022 : 0) + Math.sin(a) * r * .9 - .008, .352).applyMatrix4(M)); } pipe(b, p, .0042 * k, {...gild, step: .006, seg: 7, shape: t => 1.25 - t * .7}); }
  for (let i = 0; i < 5; i++) { const a = -PI / 2 + (i - 2) * .48; solid(b, new THREE.SphereGeometry(1, 12, 8), {...gild, matrix: M.clone().multiply(at(-Math.cos(a) * 0 + Math.sin((i - 2) * .48) * .034, 1.085 + Math.cos((i - 2) * .48) * .034, .352, 0, 0, -(i - 2) * .48, v(.0085, .025, .005)))}); }
  face(w + .03, .040, .37, 0, 1.302, .368, {r: .012}); board(b, {...o, len: w + .075, wid: .425, thk: .026, at: P(0, 1.345, .190), along: x, face: Y, closed: true, r: .010, whole: true, tint: 1.12, lm: 1.6});
  for (const s of [-1, 1]) { // legs and feet
    lathe(b, [[.034, .085], [.036, .11], [.030, .125], [.022, .14], [.030, .165], [.038, .22], [.036, .30], [.026, .40], [.021, .46], [.027, .49], [.034, .505], [.026, .525], [.024, .56], [.036, .585], [.038, .60]], {...o, matrix: M.clone().multiply(at(s * .665, 0, .555)), seg: 28});
    board(b, {...o, len: .36, wid: .085, thk: .085, at: P(s * .665, .086, .45), along: z, face: Y, r: .014, closed: true, whole: true});
    const T = M.clone().multiply(at(s * .075, .055, .335)), node = s < 0 ? 'soft' : 'loud'; own(node, s * .075, .065, .335); pipe(b, [v(0, .01, -.02), v(0, .012, .05), v(0, .004, .085)], .009, {...room, node, mat: 'rail', matrix: T, seg: 10, step: .01});
    solid(b, new THREE.SphereGeometry(1, 24, 14), {...room, node, mat: 'rail', matrix: T.clone().multiply(at(0, .001, .098, .12, 0, 0, v(.022, .0055, .030)))});
  }
  // the candle on its lid, which can be carried about
  const C = M.clone().multiply(at(.10, 1.346, .20)), brass = {...room, node: 'candle', mat: 'brass', matrix: C}; own('candle', .10, 1.346, .20); b.loose.add('candle');
  lathe(b, [[0, .003], [.050, .003], [.062, .006], [.068, .014], [.071, .015], [.070, .011], [.062, 0], [0, 0]], {...brass, seg: 36});
  lathe(b, [[.010, .003], [.013, .008], [.010, .014], [.0155, .020], [.0135, .030], [.0135, .046], [.019, .050], [.0195, .053], [.0135, .054]], {...brass, seg: 28});
  pipe(b, [v(.064, .010, 0), v(.082, .026, 0), v(.100, .024, 0), v(.104, .008, 0), v(.090, -.000, 0), v(.070, .006, 0)], .0035, {...brass, step: .005, seg: 8});
  lathe(b, [[.0125, .040], [.0127, .08], [.0122, .125], [.0126, .155], [.0118, .163], [.0090, .1625], [.0045, .1585], [0, .158]], {...room, node: 'candle', mat: 'wax', matrix: C, seg: 28, tint: 1});
  for (const [a, l] of [[.6, .055], [2.7, .034], [4.4, .075]]) pipe(b, [v(Math.cos(a) * .0117, .160, Math.sin(a) * .0117), v(Math.cos(a) * .0132, .150, Math.sin(a) * .0132), v(Math.cos(a) * .0134, .160 - l, Math.sin(a) * .0134)], .0024, {...room, node: 'candle', mat: 'wax', matrix: C, step: .006, seg: 7, shape: t => .8 + t * .6, tint: 1});
  pipe(b, [v(0, .156, 0), v(.0004, .168, 0), v(.0026, .175, .0008)], .0009, {...room, node: 'candle', mat: 'soot', matrix: C, step: .004, seg: 6});
  b.flames.push({at: v(.0015, .186, 0).applyMatrix4(C).toArray(), size: .030, candle: true});
}

function poster(b) {
  seed(51);
  const w = .45, h = .60, nx = 40, ny = 54, pos = [], uv = [], idx = [];
  const rag = (t, k) => .0035 * Math.sin(t * 31 + k) + .0025 * Math.sin(t * 73 + k * 3) + .0015 * Math.sin(t * 171 + k * 5);
  for (let j = 0; j <= ny; j++) for (let i = 0; i <= nx; i++) {
    const s = i / nx, t = j / ny; let x = (s - .5) * w, y = (t - .5) * h; const cx = Math.abs(s - .5) * 2, cy = Math.abs(t - .5) * 2;
    if (i === 0 || i === nx) x += rag(t, i) - Math.sign(x) * .004; if (j === 0 || j === ny) y += rag(s, j + 2) - Math.sign(y) * .004;
    const low = Math.max(0, .5 - t) * 2, curl = low * low * Math.pow(cx, 3) * .042 + Math.max(0, t - .5) * 2 * Math.pow(cx, 5) * .018 + low * .010;
    pos.push(x - Math.sign(x) * curl * .22, y + low * curl * .25, .004 + curl + .0022 * Math.sin(s * 9 + t * 4) + .0018 * Math.sin(t * 13)); uv.push(.02 + s * .96, 1 - (.02 + t * .96));
  }
  for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) { const a = j * (nx + 1) + i; idx.push(a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals();
  const M = at(1.80, 2.00, NOOK + .003, 0, 0, .095); b.nodes.poster = M.toArray(); b.loose.add('poster');
  solid(b, g, {...room, node: 'poster', mat: 'poster', uvs: true, tint: 1});
  lathe(b, [[0, .010], [.005, .009], [.007, .006], [.004, .003], [.0025, 0], [.0025, -.004]], {...room, mat: 'iron', matrix: M.clone().multiply(at(0, .272, .006, PI / 2)), seg: 12});
}

export const DECK = {rear: v(0, 1.0, .035), front: v(0, .83, .30)};
// The picture tube: the middle of its glass, the picture on it, how round it is, and the opening of the mask in front.
export const SCREEN = {x: 0, y: 1.340, z: .066, w: .772, h: .386, round: 1.6, a: .398, b: .216, r: .042, bow: [.30, .14]};
function tube(b) {
  const {a, b: c, r, bow, round, y, z} = SCREEN, ring = [], n = 9, seg = 16, bez = (p, q) => { for (let i = 0; i < seg; i++) ring.push([p[0] + (q[0] - p[0]) * i / seg, p[1] + (q[1] - p[1]) * i / seg]); }, corner = (x, w, t0) => { for (let i = 0; i < n; i++) { const t = t0 + PI / 2 * i / n; ring.push([x + r * Math.cos(t), w + r * Math.sin(t)]); } };
  bez([a, -c + r], [a, c - r]); corner(a - r, c - r, 0); bez([a - r, c], [-a + r, c]); corner(-a + r, c - r, PI / 2); bez([-a, c - r], [-a, -c + r]); corner(-a + r, -c + r, PI); bez([-a + r, -c], [a - r, -c]); corner(a - r, -c + r, PI * 1.5);
  // the opening is bent the way the picture is: straight lines on a ball of glass
  const inner = ring.map(([u, w]) => { let x = u, q = w; for (let i = 0; i < 8; i++) { x = u / (1 + bow[0] * q * q); q = w / (1 + bow[1] * x * x); } return [x, q]; }), glass = (x, q) => z - (x * x + q * q) / (2 * round), P = [], idx = [], m = inner.length, uv = [];
  const rows = [[1, 0, .050, 0], [.62, .10, 0, .5], [.34, .42, 0, .8], [.14, .78, 0, 1], [.045, .95, 0, 1], [0, 1, 0, 1], [-.012, 1, 0, 1]];
  for (const [far, k, , ] of rows) for (const [x, q] of inner) { const X1 = Math.max(-.419, Math.min(.419, x * 1.13)), Y1 = Math.max(-.234, Math.min(.234, q * 1.24)), px = x + (X1 - x) * far, py = q + (Y1 - q) * far, lip = glass(x, q) + (far > 0 ? .0055 : far < 0 ? -.006 : .0022); P.push(SCREEN.x + px, y + py, .0505 + (lip - .0505) * k); uv.push(px, py); }
  for (let j = 0; j + 1 < rows.length; j++) for (let i = 0; i < m; i++) { const a0 = j * m + i, a1 = j * m + (i + 1) % m; idx.push(a0, a1, a0 + m, a1, a1 + m, a0 + m); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals();
  solid(b, g, {...room, mat: 'mask', tint: 1});
}
export const onDeck = (x, t) => DECK.rear.clone().lerp(DECK.front, t).setX(x);
export const PLACES = {stick: onDeck(-.262, .56), bell: onDeck(-.080, .56), a: onDeck(.100, .67), b: onDeck(.252, .44)};
function cabinet(b) {
  seed(61); const first = b.parts.length;
  const o = {...room, lm: 2.2}, worn = {...o, mat: 'worn', whole: true}, dark = {...o, mat: 'frame', whole: true};
  const side = [[-.72, 0], [.272, 0], [.272, .79], ...curve([[.285, .825], [.262, .868], [.205, .925], [.150, .985], [.112, 1.055], [.092, 1.135], [.086, 1.22]], 22), [.086, 1.585], [-.72, 1.585]];
  for (const s of [-1, 1]) slab(b, {...o, mat: 'crimson', dents: {step: .011, much: 1.5, deep: .0045, seed: s + 5}, outline: s < 0 ? side : side.map(p => [-p[0], p[1]]), thk: .038, r: .005, back: true, grain: PI / 2, matrix: place(v(s * .503, 0, 0), s < 0 ? Z : neg(Z), v(s, 0, 0)), lm: 1.7, tint: 1});
  // the deck: planks that run towards the player
  const along = DECK.front.clone().sub(DECK.rear), up = v(0, along.z, -along.y).normalize(), len = along.length(), ws = [.137, .118, .146, .124, .131, .142, .128], sum = ws.reduce((p, q) => p + q);
  let px = -.463; for (const q of ws) { const wd = q / sum * .926; board(b, {...o, mat: 'deck', len: len + .02, wid: wd - .0022, thk: .022, at: onDeck(px + wd / 2, .5), along, face: up, r: .0035, warp: .0008, seg: .1, lm: 3.4, tint: rnd(.86, 1.10)}); px += wd; }
  board(b, {...worn, len: 1.066, wid: .078, thk: .075, at: v(0, .793, .345), along: X, face: Z, closed: true, r: .009, tint: .92});
  for (const s of [-1, 1]) { board(b, {...dark, len: .054, wid: .020, thk: .012, at: v(s * .508, .793, .3485), along: Y, face: Z, r: .002, closed: true}); board(b, {...dark, len: .054, wid: .008, thk: .012, at: v(s * .484, .793, .3470), along: Y, face: Z, r: .002, closed: true}); }
  board(b, {...worn, len: .93, wid: .026, thk: .05, at: v(0, .845, .306), along: X, face: Y, r: .006, caps: false});
  // below the lip
  for (const s of [-1, 1]) board(b, {...worn, len: .70, wid: .075, thk: .03, at: v(s * .428, .405, .285), along: Y, face: Z, caps: false, tint: .85, lm: 1.2});
  for (const [y, k] of [[.725, .06], [.10, .09]]) board(b, {...worn, len: .93, wid: k, thk: .03, at: v(0, y, .286), along: X, face: Z, caps: false, tint: .85, lm: 1.2});
  board(b, {...worn, len: .56, wid: .07, thk: .03, at: v(0, .42, .285), along: Y, face: Z, caps: false, tint: .85, lm: 1.2});
  for (const s of [-1, 1]) panel(b, at(s * .213, .42, .285), .355, .55, {...room, mat: 'worn', whole: true, lm: 1.2, tint: .8}, .02);
  board(b, {...dark, len: .97, wid: .06, thk: .03, at: v(0, .03, .295), along: X, face: Z, r: .006, lm: 1});
  // round the screen
  board(b, {...dark, len: .93, wid: .092, thk: .03, at: v(0, 1.043, .044), along: X, face: Z, caps: false, r: .005});
  board(b, {...worn, len: .944, wid: .028, thk: .07, at: v(0, 1.098, .082), along: X, face: Z, r: .008, closed: true});
  for (const s of [-1, 1]) { board(b, {...dark, len: .465, wid: .054, thk: .05, at: v(s * .4385, 1.342, .056), along: Y, face: Z, r: .005, caps: false}); for (const y of [1.163, 1.522]) screw(b, at(s * .4385, y, .056), .0080, {...room, mat: 'oldbrass'}); }
  const soot = {...o, mat: 'soot', whole: true, caps: false, warp: 0, lm: 1.4, r: .002};
  for (const s of [-1, 1]) board(b, {...soot, len: .47, wid: .05, thk: .006, at: v(s * .4095, 1.342, .024), along: Y, face: v(-s, 0, .22)});
  for (const [y, s] of [[1.112, 1], [1.574, -1]]) board(b, {...soot, len: .83, wid: .05, thk: .006, at: v(0, y, .024), along: X, face: v(0, s, .22)});
  tube(b);
  board(b, {...worn, len: 1.034, wid: .038, thk: .55, at: v(0, 1.597, .142), along: X, face: Z, r: .010, tint: 1.02});
  board(b, {...worn, len: 1.0, wid: .010, thk: .04, at: v(0, 1.573, .118), along: X, face: Z, r: .004, tint: .8});
  // the head: posts, a bow, and between them a mirror with the name on it in leaf gold
  for (const s of [-1, 1]) { board(b, {...worn, len: .236, wid: .060, thk: .30, at: v(s * .474, 1.733, .106), along: Y, face: Z, r: .006, caps: false}); board(b, {...worn, len: .084, wid: .028, thk: .32, at: v(s * .474, 1.862, .118), along: X, face: Z, r: .007, closed: true}); }
  const sag = .050, R = (.446 ** 2 + sag ** 2) / (2 * sag), t0 = Math.asin(.446 / R), HEAD = 1.850, bow = (y, q = 0) => [0, y - R, R + q, PI / 2 + t0, PI / 2 - t0, 30], rev = (y, q = 0) => [0, y - R, R + q, PI / 2 - t0, PI / 2 + t0, 30];
  slab(b, {...worn, outline: line(bow(HEAD - .002), rev(HEAD - .002, .034)), thk: .30, r: .008, matrix: at(0, 0, .102), tint: 1.05});
  const board1 = line([-.446, 1.614], [.446, 1.614], rev(HEAD)), flat = (outline, mat, z, holes = [], thk = .0008, q = {}) => slab(b, {...room, kind: 'V', mat, outline, holes, thk, r: Math.min(.0004, thk * .4), matrix: at(0, 0, z), tint: 1, sharp: .8, ...q});
  slab(b, {...dark, outline: board1, holes: [inset(board1, .013)], thk: .02, r: .004, matrix: at(0, 0, .088), tint: .7});
  flat(inset(board1, .010), 'mirror', .0760, [], .004);
  flat(inset(board1, .0185), 'foil', .0768, [inset(board1, .0225)]); flat(inset(board1, .0252), 'foil', .0768, [inset(board1, .0276)]);
  const ccw = (p, sign) => Math.sign(area(p)) === sign ? p : p.slice().reverse(), shift = (l, x, y, rot, k = 1) => { const c = Math.cos(rot), d = Math.sin(rot), f = p => p.map(([a, e]) => [x + (a * c * k - e * d), y + (a * d * k + e * c)]); return {outline: ccw(f(l.outline), 1), holes: (l.holes || []).map(h => ccw(f(h), -1))}; };
  const gold = (l, edge = .0030) => { const g = l.outline.map(p => p); if (edge) flat(inset(g, -edge).map(([x, y]) => [x + .0014, y - .0018]), 'soot', .0766, l.holes.map(h => inset(h, -Math.min(edge, .0012)).map(([x, y]) => [x + .0014, y - .0018])), .0004); flat(g, 'foil', .0779, l.holes); };
  { const word = letters('CASCADE PATH', .078, .0035), Rb = R - .096, c = HEAD - R, k = .800 / word.width; for (const l of word) { const t = l.x * k / Rb; gold(shift(l, Math.sin(t) * Rb, c + Math.cos(t) * Rb, -t, k)); } }
  const low = 1.6485, cut = (p, x, k) => gold({outline: ccw(p.map(q => [x + q[0] * k, low + q[1] * k]), 1), holes: []}, 0);
  cut(MAN, -.128, .058); cut(OX, -.072, .054); cut(OX, -.008, .054); cut(WOMAN, .150, .055); cut(WOMAN, .178, .045); cut(MAN, .201, .038);
  { const x = .078, k = .062, w = (s, q) => line([x + s * .34 * k, low + .23 * k, q * k, 0, 2 * PI * (1 - 1 / 22), 21]); gold({outline: ccw([[-.52, .40], [.52, .40], [.56, .52], [.62, 1.0], [.31, .93], [0, .91], [-.31, .93], [-.62, 1.0], [-.56, .52]].map(p => [x + p[0] * k, low + p[1] * k]), 1), holes: []}, 0); for (const s of [-1, 1]) gold({outline: ccw(w(s, .23), 1), holes: [ccw(w(s, .15), -1)]}, 0); }
  for (const s of [-1, 1]) for (const [q, h] of [[.250, .046], [.283, .064], [.316, .042]]) if (s < 0) gold({outline: ccw(tree(h).map(p => [s * q + p[0], low + p[1]]), 1), holes: []}, 0);
  for (const l of letters('FX', .056, .002)) gold(shift(l, .312 + l.x, low + .002, 0), .0022);
  flat(line([-.345, low - .0042], [.385, low - .0042], [.385, low - .0016], [-.345, low - .0016]), 'foil', .0779);
  board(b, {...dark, len: .97, wid: 1.6, thk: .02, at: v(0, .79, -.71), along: X, face: neg(Z), caps: false, lm: .3});
  for (const p of b.parts.slice(first)) if (['worn', 'frame', 'deck', 'crimson', 'oldbrass'].includes(p.mat)) p.when = 'wood'; // all of this goes when it turns to gold (nugget.mjs)
  b.carved = {side, places: PLACES, rear: DECK.rear, front: DECK.front};

  // ---- the controls, each with a node of its own
  const S = p => new THREE.Matrix4().makeBasis(X, up, along.clone().normalize()).setPosition(p), iron = {...room, mat: 'iron'};
  const base = S(PLACES.stick);
  lathe(b, [[0, .015], [.020, .015], [.024, .0125], [.029, .009], [.050, .0055], [.056, .003], [.0585, .0005], [.0585, -.003]], {...iron, matrix: base, seg: 48});
  lathe(b, [[.013, .034], [.0165, .033], [.0195, .028], [.0215, .018], [.024, .0145]], {...iron, matrix: base, seg: 32});
  for (let i = 0; i < 8; i++) { const a = i * PI / 4 + .2; lathe(b, [[0, .0032], [.0022, .0028], [.0036, 0]], {...room, mat: 'oldbrass', matrix: base.clone().multiply(at(Math.cos(a) * .046, .0060, Math.sin(a) * .046)), seg: 10}); }
  b.nodes.stick = base.clone().multiply(at(0, 0, 0, .27)).toArray();
  const st = {...room, node: 'stick'};
  lathe(b, [[.0125, .008], [.0125, .030, 1], [.0098, .031], [.0095, .060], [.0102, .078, 1], [.0135, .079], [.0135, .084]], {...st, mat: 'brass', seg: 26});
  ball(b, .0405, {...st, mat: 'red', disc: true, seg: 44, rows: 30, matrix: at(0, .118, 0), tint: 1});
  b.nodes.bell = S(PLACES.bell).toArray();
  lathe(b, [[0, .010], [.047, .010], [.0505, .008], [.0525, .004], [.0525, -.003]], {...iron, matrix: S(PLACES.bell), seg: 44});
  lathe(b, [[.0440, .0105], [.0455, .0115], [.0458, .0145], [.0446, .022], [.0410, .032], [.0340, .0415], [.0235, .0485], [.0120, .0520], [.0062, .0530], [.0050, .0555], [.0062, .0580], [.0096, .0612], [.0104, .0655], [.0085, .0700], [.0045, .0725], [0, .0732]], {...room, node: 'bell', mat: 'brass', disc: true, seg: 56, tint: 1});
  for (const k of ['a', 'b']) {
    lathe(b, [[.0478, .002], [.0480, .0115], [.0500, .0132], [.0545, .0128], [.0600, .0095], [.0630, .0040], [.0635, -.003]], {...iron, matrix: S(PLACES[k]), seg: 56});
    b.nodes[k] = S(PLACES[k]).toArray();
    lathe(b, [[0, .0292], [.020, .0288], [.034, .0272], [.0420, .0242], [.0458, .0195], [.0468, .0140], [.0468, .002]], {...room, node: k, mat: k === 'a' ? 'red' : 'greenball', disc: true, seg: 56, tint: 1});
  }
}

// The same piece, larger and somewhere else: every point it adds is moved on its way in.
function grand(b, make, k, from, to) {
  const move = p => p.map((c, i) => (c - from[i % 3]) * k + to[i % 3]), n = b.flames.length;
  b.shift = M => { const e = M.clone(), p = v().setFromMatrixPosition(e); return e.setPosition(...move(p.toArray())); };
  b.add = p => {
    let pos = move(p.pos), nor = p.nor; if (p.node) { const I = new THREE.Matrix4().fromArray(b.nodes[p.node]).invert(), q = v(), go = (a, f) => { const r = []; for (let i = 0; i < a.length; i += 3) { f(q.set(a[i], a[i + 1], a[i + 2])); r.push(q.x, q.y, q.z); } return r; }; pos = go(pos, w => w.applyMatrix4(I)); nor = go(nor, w => w.transformDirection(I)); }
    Object.getPrototypeOf(b).add.call(b, {...p, pos, nor, size: p.size && p.size.map(s => s * k), chart: p.chart && p.chart.map(c => c * k)});
  };
  make(b); delete b.add;
  for (const f of b.flames.slice(n)) { f.at = move(f.at); f.size *= k; }
}

// Two things nobody sees on a screen of ordinary width. At the near end of the bar somebody has left the small
// machine this game was made for, leaning upright on a bottle, and it plays whatever the large one plays. And far along
// the other wall hangs a clock that somebody made by hand, which is right.
function curios(b) {
  seed(71);
  { // The Arduboy FX-C this game was made for, from its maker's own model (see boy.py). `clear` is its case, which build.mjs keeps apart
    const k = 1.9, foot = v(-1.90, 1.1045, -.05), d = v(1.90, 0, 2.10).normalize(), r = v(d.z, 0, -d.x), lean = .13, F = place(foot, r, d.clone().multiplyScalar(Math.cos(lean)).addScaledVector(Y, Math.sin(lean))), o = {...room, node: 'boy', wear: 0}, {parts, boxes} = JSON.parse(readFileSync(new URL('art/boy.json', import.meta.url))), mm = k * .001, back = 1.95, M = (x, y, z, ...q) => at(x * mm, y * mm, (z + back) * mm, ...q);
    b.nodes.boy = F.toArray(); b.loose.add('boy'); b.clear = []; const LOOK = {lime: ['lime', 1], black: ['ebony', 1.1], steel: ['nickel', 1], white: ['nickel', 1.02], gold: ['foil', .9], alu: ['alu', 1], brass: ['insert', 1], screw: ['steel', 1]}, ring = (x, y, r) => Array.from({length: 28}, (_, i) => [(x + r * Math.cos(i * PI / 14)) * mm, (y + r * Math.sin(i * PI / 14)) * mm]), flat = (what, z, thk, r, p) => slab(b, {...o, kind: 'V', mat: what, outline: p.map(q => q.map(c => c * mm)), thk: thk * mm, r: r * mm, matrix: M(0, 0, z), tint: 1});
    // Thinning left the small metal parts with slanted normals on flat faces, which looks like scratches. Every corner gets the mean of the faces that meet in it at less than 35 degrees.
    const crisp = q => {
      const P = i => new THREE.Vector3(q.pos[i * 3], q.pos[i * 3 + 1], q.pos[i * 3 + 2]), out = {kind: q.kind, pos: [], nor: [], idx: []}, faces = [], round = new Map(), key = i => q.pos.slice(i * 3, i * 3 + 3).join();
      for (let i = 0; i < q.idx.length; i += 3) { const t = q.idx.slice(i, i + 3), [a, c, d] = t.map(P), n = c.sub(a).cross(d.sub(a)), size = n.length(); if (size < 1e-6) continue; const f = {t, n, u: n.clone().divideScalar(size)}; faces.push(f); for (const k of new Set(t.map(key))) round.has(k) ? round.get(k).push(f) : round.set(k, [f]); }
      for (const f of faces) for (const i of f.t) { const n = new THREE.Vector3(); for (const g of round.get(key(i))) if (g.u.dot(f.u) > .82) n.add(g.n); n.normalize().multiplyScalar(100); out.idx.push(out.idx.length); out.pos.push(q.pos[i * 3], q.pos[i * 3 + 1], q.pos[i * 3 + 2]); out.nor.push(n.x, n.y, n.z); } return out; };
    const mesh = q => { if (['steel', 'screw', 'brass', 'alu'].includes(q.kind)) q = crisp(q); const g = new THREE.BufferGeometry(), n = q.pos.length / 3; g.setAttribute('position', new THREE.Float32BufferAttribute(q.pos.map((c, i) => (c / 100 + (i % 3 === 2 ? back : 0)) * mm), 3)); g.setAttribute('normal', new THREE.Float32BufferAttribute(q.nor.map(c => c / 100), 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(Array.from({length: n * 2}, (_, i) => q.pos[(i >> 1) * 3 + (i & 1)] * mm * .01), 2)); g.setIndex(q.idx); return g; };
    for (const q of parts) if (q.kind === 'clear') b.clear.push(mesh(q)); else solid(b, mesh(q), {...o, mat: LOOK[q.kind][0], tint: LOOK[q.kind][1], matrix: at(0, 0, 0)});
    const block = (what, w, h, t, m) => { const g = new THREE.BoxGeometry(w * mm, h * mm, t * mm); solid(b, g, {...o, mat: what, tint: 1, matrix: m}); };
    slab(b, {...o, kind: 'V', mat: 'board', outline: line([22.0 * mm, 4.8 * mm, 3 * mm, -PI / 2, 0, 5], [22.0 * mm, 81.0 * mm, 3 * mm, 0, PI / 2, 5], [-22.0 * mm, 81.0 * mm, 3 * mm, PI / 2, PI, 5], [-22.0 * mm, 4.8 * mm, 3 * mm, PI, PI * 1.5, 5]), holes: [[-21.1, 5.6], [21.1, 5.6], [-21.1, 79.97], [21.1, 79.97]].map(p => ring(...p, 2.25)), thk: .84 * mm, r: .1 * mm, back: true, matrix: M(0, 0, 1.17), tint: 1}); // the case stands through it on four feet, each with a brass thread in it, and a screw from behind
    for (const [what, x0, y0, z0, x1, y1, z1] of boxes) {
      if (z0 === 130 && what === 'white') continue; // the lens of the light: it is clear, see below
      const e = x0 === -1691 && y0 === 8148 ? 11 : 0; block(what === 'black' ? 'chip' : LOOK[what][0], (x1 - x0 - 2 * e) / 100, (y1 - y0 - 2 * e) / 100, (z1 - z0 - e) / 100, M((x0 + x1) / 200, (y0 + y1) / 200, (z0 + z1 - e) / 200)); // the switch has a metal plate over it, and must not fill the same space
    }
    block('chip', 4.4, .30, .06, M(-13.45, 82.50, 2.60)); block('chip', 1.5, .42, .05, M(-13.9, 82.14, 2.60)); block('foil', .62, .30, .06, M(-13.5, 82.16, 2.62)); // the slot in that plate, and the contact that slides in it
    { // The light: a pale tray with three specks of crystal in it, each on its own gold thread, under a clear lens
      const x = -21.71, y = 69.42, dot = (what, w, px, py, z, t = .12) => block(what, w, w, t, M(x + px, y + py, z + t / 2)); block('print', 1.50, 1.56, .16, M(x, y, 1.38)); lathe(b, [[.50, 0], [.50, .10], [.58, .12], [.66, .10], [.66, 0]].map(p => p.map(c => c * mm)), {...o, kind: 'V', mat: 'nickel', seg: 30, tint: 1, matrix: M(x, y, 1.45, PI / 2)});
      for (const [px, py] of [[-.20, .12], [.20, .12], [0, -.20]]) { dot('chip', .15, px, py, 1.46); pipe(b, [v(px, py, 1.59), v(px * 1.35, py * 1.35, 1.68), v(px * 2.0, py * 2.0, 1.47)].map(p => v((x + p.x) * mm, (y + p.y) * mm, (p.z + back) * mm)), .022 * mm, {...o, kind: 'V', mat: 'foil', seg: 6, step: .12 * mm, tint: 1}); }
      const dome = new THREE.LatheGeometry([[.80, 0], [.80, .20], [.72, .27], [.60, .29], [.56, .36], [.40, .50], [.20, .57], [0, .59]].map(p => new THREE.Vector2(p[0] * mm, p[1] * mm)), 32); dome.applyMatrix4(M(x, y, 1.46, PI / 2)); b.clear.push(dome); }
    { // The name, which white ink on the board leaves open: under the clear cover, like the rest of it
      const [ax, ay] = [4.92, 38.25], turn = 26.7 * PI / 180, R = 1.98, L = 14.75, oval = (rx, ry, a, c, n) => Array.from({length: n + 1}, (_, i) => { const t = (a + (c - a) * i / n) * PI / 180; return [1.10 + rx * Math.cos(t), 1.21 + ry * Math.sin(t)]; });
      const type = [[7.35, [[0, 0], [.52, 0], [.52, .93], [1.35, .93], [1.35, 1.38], [.52, 1.38], [.52, 1.95], [1.55, 1.95], [1.55, 2.42], [0, 2.42]]], [9.15, [[0, 0], [.62, 0], [1.0, .80], [1.40, 0], [2.03, 0], [1.34, 1.24], [1.98, 2.42], [1.37, 2.42], [1.01, 1.70], [.66, 2.42], [.04, 2.42], [.68, 1.24]]], [11.35, [[0, .93], [.85, .93], [.85, 1.38], [0, 1.38]]], [12.45, [...oval(1.08, 1.25, 50, 310, 26), ...oval(.56, .77, 312, 48, 20)]]].map(([x, p]) => p.map(([u, w]) => [(x + u + w * .22) * mm, (w - 1.21) * mm]));
      slab(b, {...o, kind: 'V', mat: 'print', outline: line([L * mm, 0, R * mm, -PI / 2, PI / 2, 18], [0, 0, R * mm, PI / 2, PI * 1.5, 18]), holes: type, thk: .03 * mm, r: .006 * mm, matrix: M(ax, ay, 1.606, 0, 0, turn), tint: 1}); }
    block('ebony', 7.14, 7.14, .95, M(12.63, 14.61, 1.69, 0, 0, PI / 4)); // the brain sits askew
    // The display, after a photograph. Behind its black front the glass is clear, and yellowish at the edge. On the ledge
    // below lies the chip, on the glass itself, under a blob of black epoxy whose lower corners were never filled. The
    // ribbon leaves the glass there and folds back under it, orange where it is bare, and a black sticker holds the two together.
    block('olive', 34.7, 19.3, .72, M(0, 68.84, 1.53)); flat('olive', 1.86, .3, .02, [[-17.3, 57.2], [17.3, 57.2], [17.3, 59.2], [-17.3, 59.2]]);
    flat('epoxy', 2.50, .60, .22, [[-17.2, 59.05], [-17.25, 58.25], [-15.3, 57.35], [-13.3, 56.25], [-11.5, 55.45], [11.2, 55.45], [13.4, 56.0], [15.4, 57.2], [17.25, 58.35], [17.2, 59.0], [14.2, 59.2], [11.2, 59.0], [8.9, 58.75], [8.75, 57.05], [8.0, 57.05], [7.95, 57.0], [-7.95, 56.9], [-8.0, 56.95], [-8.65, 56.95], [-8.75, 58.6], [-12.0, 59.05], [-14.5, 59.2]]);
    flat('sticker', 2.68, .20, .05, [[-7.7, 55.42], [7.7, 55.42], [7.7, 58.3], [7.55, 58.95], [7.15, 59.35], [6.6, 59.5], [-6.6, 59.5], [-7.15, 59.35], [-7.55, 58.95], [-7.7, 58.3]]);
    flat('kapton', 1.98, .55, .20, [[-6.14, 53.80], [6.14, 53.80], [6.14, 55.7], [-6.14, 55.7]]); flat('sticker', 2.04, .12, .04, [[-5.0, 53.95], [5.35, 53.95], [5.35, 55.7], [-5.0, 55.7]]);
    const behind = d.clone().multiplyScalar(-1), put = (f, g) => foot.clone().addScaledVector(behind, f).addScaledVector(r, g); { const p = put(85.6 * mm * Math.sin(lean) + .040, .008); b.bottles.push({shape: 1, m: at(p.x, 1.105, p.z, 0, 2.2).toArray(), tone: 3}); } { const p = put(.010, .110); b.bottles.push({shape: 4, m: at(p.x, 1.105, p.z, 0, 1).toArray(), tone: 4}); }
    b.touch.boy = {w: 26.84 * mm, h: 85.6 * mm, screen: [0, 69.5 * mm, (2.89 + back) * mm, 14.7 * mm, 7.35 * mm], led: [-21.71 * mm, 69.42 * mm, (2.10 + back) * mm, 3.4 * mm]}; }
  { // A clock that somebody made one winter with a saw and a knife: a few boards, a face of pale wood with notches
    // burnt into it, two small doors, and the family, cut from a shingle, that goes by when it is touched.
    const K = 1.12, C = place(v(W - .012, 1.67, -1.13), Z, neg(X)), P = (x, y, z) => v(x * K, y * K, z * K).applyMatrix4(C), D = (x, y, z) => v(x, y, z).transformDirection(C), M = (x, y, z, ...q) => C.clone().multiply(at(x * K, y * K, z * K, ...q)), sized = p => p.map(q => q.map(c => c * K)), o = {...room, mat: 'frame', lm: 2, wear: .7}, thin_ = {...room, kind: 'V', wear: 0}, own = (name, m) => { b.nodes[name] = m.toArray(); b.loose.add(name); }, cut = (much, n) => ({step: .009 * K, much, deep: .0022 * K, seed: n}), box = (x0, y0, x1, y1) => [[x0, y0], [x1, y0], [x1, y1], [x0, y1]];
    b.nodes.clock = C.toArray(); b.touch.clock = {lo: [-.17 * K, -.27 * K, 0], hi: [.17 * K, .25 * K, .22 * K], within: PI - .16};
    const front = [[-.112, -.047], [.111, -.045], [.114, .106], [.002, .212], [-.113, .108]];
    slab(b, {...o, mat: 'wainscot', outline: sized([[-.112, -.20], [.112, -.20], [.113, .106], [0, .212], [-.113, .106]]), holes: [sized(box(-.098, -.176, .098, -.062))], thk: .016, matrix: M(0, 0, .015), tint: .9, grain: PI / 2}); // the back
    slab(b, {...o, outline: sized(front), dents: cut(1.5, 4), thk: .018, r: .004, matrix: M(0, 0, .118), grain: PI / 2, tint: 1});
    for (const q of [-1, 1]) board(b, {...o, len: .300 * K, wid: .100 * K, thk: .014, at: P(q * .113, -.050, .064), along: D(0, 1, 0), face: D(q, 0, 0), whole: true, r: .004, tint: q < 0 ? .86 : .96});
    slab(b, {...o, outline: sized(box(-.110, -.198, .110, -.042)), holes: [-1, 1].map(q => sized(box(q * .073 - .023, -.182, q * .073 + .023, -.070))), thk: .008, r: .002, matrix: M(0, 0, .092), tint: .80});
    // two boards for a roof, and neither quite as long as the other
    for (const q of [-1, 1]) { const u = v(.112, -.105, 0).normalize(), n = v(.105, .112, 0).normalize(), l = q < 0 ? .200 : .190, t = l / 2 - (q < 0 ? .012 : 0); board(b, {...o, mat: 'worn', len: l * K, wid: .172 * K, thk: .014, at: P(q * (u.x * t + n.x * .017), .212 + u.y * t + n.y * .017, .078), along: D(q * u.x, u.y + q * .012, 0), face: D(q * n.x, n.y, 0), r: .005, whole: true, warp: .002, tint: q < 0 ? .50 : .56, wear: 1}); }
    // the face: a slice of a branch, and no figures
    { const ring = Array.from({length: 40}, (_, i) => { const a = i * PI / 20, r = .0715 + .0011 * Math.sin(a * 3 + 1) + .0008 * Math.sin(a * 7); return [r * Math.cos(a), r * Math.sin(a)]; }); slab(b, {...thin_, mat: 'pine', outline: sized(ring), thk: .008, r: .003, matrix: M(0, .078, .1235, 0, 0, .3), tint: 1.02});
      for (let i = 0; i < 12; i++) { const a = i * PI / 6 + rnd(-.022, .022), big = i % 3 === 0, w = big ? .0026 : .0017, h = (big ? .0135 : .0080) * rnd(.9, 1.1); slab(b, {...thin_, mat: 'soot', outline: sized([[-w, .060 - h], [w * .7, .060 - h], [w, .060], [-w * .8, .061]]), thk: .0004, r: .0001, matrix: M(0, .078, .1239, 0, 0, -a), tint: 1.6}); } }
    own('hour', M(0, .078, .1256)); own('minute', M(0, .078, .1282));
    const hand = (node, l, w) => slab(b, {...thin_, node, mat: 'soot', outline: sized([[-w * .8, -.013], [w * .9, -.012], [w, l * .55], [w * .35, l], [-w * .4, l * .99], [-w * 1.05, l * .5]]), thk: .0016, r: .0006, back: true, tint: 1.3}); hand('hour', .036, .0033); hand('minute', .054, .0024);
    lathe(b, [[0, .0042], [.0034, .0036], [.0046, .0012], [.0046, -.002]].map(p => p.map(c => c * K)), {...thin_, node: 'minute', mat: 'worn', seg: 12, tint: .7, matrix: at(0, 0, 0, PI / 2)});
    // a round shelf that turns half outside and half within, on a bracket cut with four strokes
    slab(b, {...o, outline: sized(box(-.110, -.0505, .110, .0505)), thk: .012, r: .003, matrix: M(0, -.186, .065, -PI / 2), tint: .8}); const S = .108;
    slab(b, {...o, mat: 'worn', outline: sized(line([0, 0, S, -PI / 2, PI * 1.5 - .001, 40])), dents: cut(.8, 9), thk: .012, r: .004, matrix: M(0, -.182, .092, -PI / 2), tint: .62});
    slab(b, {...o, outline: sized([[0, 0], [.150, 0], [.146, -.012], [.090, -.030], [.040, -.072], [.014, -.080], [0, -.078]]), dents: cut(1, 6), thk: .020, r: .005, back: true, matrix: M(-.009, -.197, .016, 0, -PI / 2), tint: .85});
    // The family is lit as it stands outside, but it waits within: the page turns the shelf about by `within` before anybody looks
    const T = M(0, -.180, .092); own('parade', T); const g = {...thin_, node: 'parade', mat: 'worn'}, R = .088 * K; lathe(b, [[0, 0], [.101, 0], [.102, -.002], [.102, -.004], [0, -.004]].map(p => p.map(c => c * K)), {...g, seg: 40, tint: .7, matrix: at(0, .003 * K, 0)});
    const stand = (outline, x, holes = []) => { const a = x / R; slab(b, {...g, outline, holes, thk: .0050, r: .0012, back: true, tint: rnd(1.0, 1.25), matrix: at(R * Math.sin(a), .003 * K, R * Math.cos(a), 0, a)}); }, by = (p, k) => p.map(q => [q[0] * k, q[1] * k]);
    stand(by(OX, .052), -.040); stand(by([[-.52, .40], [.52, .40], [.56, .52], [.62, 1.0], [.31, .93], [0, .91], [-.31, .93], [-.62, 1.0], [-.56, .52]], .062), .033); for (const q of [-1, 1]) { const w = line([q * .34 * .062, .23 * .062, .23 * .062, 0, 2 * PI * 21 / 22, 21]); stand(w, .033); }
    stand(by(MAN, .056), -.094); stand(by(WOMAN, .053), .098); stand(by(WOMAN, .041), .124);
    for (const [name, q] of [['clockL', -1], ['clockR', 1]]) { own(name, M(q * .097, -.126, .0945)); slab(b, {...thin_, node: name, mat: 'wainscot', outline: sized(q < 0 ? box(.001, -.055, .047, .055) : box(-.047, -.055, -.001, .055)), thk: .005, r: .0014, back: true, tint: 1.25}); lathe(b, [[0, .0044], [.0024, .0036], [.0028, 0]].map(p => p.map(c => c * K)), {...thin_, node: name, mat: 'soot', seg: 8, tint: 1.3, matrix: at(-q * .040 * K, 0, 0, PI / 2)}); } }
}

export async function inside(b) {
  // what twenty years of hands, boots and barrels have done, piece by piece
  const aged = (much, make) => { b.wear = much; make(); delete b.wear; };
  aged(.45, () => shell(b)); aged(1, () => bar(b)); aged(.22, () => grand(b, piano, 1.10, [2.30, 0, -2.76], [2.02, 0, -2.70])); poster(b); aged(1, () => cabinet(b)); curios(b);
  { const g = await gold(b.carved); b.add({...room, node: undefined, mat: 'gold', kind: 'V', when: 'gold', tint: 1, ...g}); }
  for (const [i, [x, y, z, r, K]] of [[.42, 3.02, 2.3, .5, .72], [-1.05, 3.17, -.60, 1.2, .72], [2.0, 3.02, .30, 2, .72], [-1.50, 3.24, -5.25, .3, .72]].entries()) {
    const name = 'lamp' + (i + 2); b.nodes[name] = at(x, y, z, 0, r, 0).toArray(); lantern(b, name, K, room); b.glass.push({node: name, k: K}); b.flames.push({at: [x, y + FLAME * K, z], size: 0});
    chain(b, x, y - .012, z, TOP + .01, .026, {...room, mat: 'iron'});
  }
  b.flames.push({at: [0, 5.55, 7.0], size: 0, out: true, w: 1.5}); // a lamp over the sign, higher than anyone looks
  // the stool: legs, and a seat on a screw that can be turned higher
  const X0 = 1.42, Z0 = -1.72; b.nodes.stool = at(X0, 0, Z0, 0, .5).toArray(); b.nodes.seat = b.nodes.stool.slice(); b.loose.add('stool').add('seat');
  const [stool] = gltf('wooden_stool_01'), low = await thin(stool, .55, .004), legs = {...room, node: 'stool'}, seat = {...room, node: 'seat'};
  solid(b, low, {...legs, mat: 'stool', matrix: at(0, 0, 0, 0, 0, 0, v(1.12, 1.17, 1.12)), uvs: true, tint: 1});
  lathe(b, [[0, .578], [.06, .5775], [.12, .574], [.168, .565], [.196, .552], [.206, .537], [.205, .522], [.198, .512], [.196, .505], [0, .505]], {...seat, mat: 'leather', disc: true, seg: 56, tint: 1});
  for (let i = 0; i < 34; i++) { const a = i / 34 * PI * 2; lathe(b, [[0, .0034], [.003, .0026], [.0046, 0]], {...seat, mat: 'oldbrass', matrix: at(Math.cos(a) * .2025, .519, Math.sin(a) * .2025, 0, -a, -PI / 2), seg: 8}); }
  const thread = [[.013, .20]]; for (let i = 0; i < 27; i++) thread.push([.0165, .206 + i * .0112], [.0125, .2116 + i * .0112]); lathe(b, thread, {...seat, mat: 'iron', seg: 20});
  parlour(b);
}

// Bottles are drawn many times from a few shapes: radius and height, then the cork.
export const BOTTLES = [
  [[0, .004], [.030, .002], [.036, 0], [.0385, .004], [.039, .012], [.039, .150], [.0375, .168], [.031, .188], [.020, .202], [.0148, .214], [.0138, .262], [.0172, .264], [.0176, .276], [.0142, .279], [.0105, .280, 1], [.0105, .296], [.009, .299], [0, .299]],
  [[0, .012], [.026, .004], [.0335, 0], [.0365, .004], [.037, .012], [.037, .190], [.0345, .210], [.026, .232], [.0175, .250], [.0142, .268], [.0132, .318], [.0160, .320], [.0160, .330], [.0132, .333], [.0100, .334, 1], [.0100, .346], [.008, .348], [0, .348]],
  [[0, .004], [.038, .002], [.045, 0], [.048, .005], [.0485, .014], [.0485, .108], [.0455, .128], [.035, .146], [.021, .156], [.0155, .164], [.0150, .190], [.0205, .193], [.0210, .203], [.0160, .206], [.0125, .207, 1], [.0140, .222], [.0155, .236], [.0100, .246], [0, .248]],
  [[0, .004], [.022, .002], [.0275, 0], [.0295, .004], [.030, .010], [.030, .128], [.0275, .142], [.019, .154], [.0128, .160], [.0122, .186], [.0165, .189], [.0165, .200], [.0125, .203], [.0095, .204, 1], [.0095, .216], [0, .217]],
  [[0, .010], [.022, .009], [.0235, 0], [.0248, .001], [.0275, .066], [.0262, .0665], [.0235, .012], [0, .011]],
];

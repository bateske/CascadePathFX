// The house has seven hundred thousand triangles, and nobody ever sees more than a part of them. So whatever is large is cut into
// blocks while it is unpacked, and in every picture only those are drawn that lie before the lens. From the street the room
// is seen through the door and two windows and nowhere else: a block that does not show in one of them is left out as well.
// In the room the near ones come first, so that what they hide costs next to nothing. A slow card has half its work from this.
import {Vector4, Matrix4} from './vendor/three.js';

const EDGE = .8, SMALL = 1500, WALL = 4.66, SLACK = .04; // metres; triangles; where the front stands; how much further than its box a thing may reach

// Puts the triangles of one piece in order, block after block, and says where each block lies. Its index is written anew
export function cut(c) {
  const {P, index: I, low, size} = c, k = size / 65535, n = I.length / 3, one = n < SMALL, edge = Math.max(EDGE, size / 24), dim = one ? 1 : Math.max(1, Math.ceil(size / edge)), of = new Uint32Array(n), many = new Uint32Array(dim ** 3);
  if (!one) for (let t = 0; t < n; t++) { let b = 0; for (let a = 0; a < 3; a++) b = b * dim + Math.min(dim - 1, Math.floor((P[I[t * 3] * 4 + a] + P[I[t * 3 + 1] * 4 + a] + P[I[t * 3 + 2] * 4 + a]) / 3 / 65536 * dim)); of[t] = b; many[b]++; } else many[0] = n;
  const start = new Uint32Array(dim ** 3), name = new Int32Array(dim ** 3).fill(-1); let at = 0, blocks = 0; for (let b = 0; b < many.length; b++) if (many[b]) { name[b] = blocks++; start[b] = at; at += many[b]; }
  const box = new Float32Array(blocks * 6), first = new Uint32Array(blocks), count = new Uint32Array(blocks), out = one ? I : new I.constructor(I.length), put = start.slice(); for (let i = 0; i < blocks; i++) box.set([1e9, 1e9, 1e9, -1e9, -1e9, -1e9], i * 6);
  for (let b = 0; b < many.length; b++) if (many[b]) { first[name[b]] = start[b] * 3; count[name[b]] = many[b] * 3; }
  for (let t = 0; t < n; t++) { const b = of[t], o = name[b] * 6, to = put[b]++ * 3; for (let j = 0; j < 3; j++) { const v = I[t * 3 + j]; out[to + j] = v; for (let a = 0; a < 3; a++) { const x = P[v * 4 + a] * k + low[a]; if (x < box[o + a]) box[o + a] = x; if (x > box[o + 3 + a]) box[o + 3 + a] = x; } } }
  c.index = out; return {box, first, count, blocks};
}

export class Blocks {
  constructor(renderer, front) {
    this.many = renderer.extensions.has('WEBGL_multi_draw'); this.list = []; this.planes = Array.from({length: 5}, () => new Vector4()); this.m = new Matrix4(); this.drawn = 0;
    this.holes = [[-.66, -.1, .66, 2.67], ...front.map(w => [w.x - w.w / 2 - .02, w.y - .02, w.x + w.w / 2 + .02, w.y + w.h + .02])].map(([a, b, c, d]) => [a - SLACK, b - SLACK, c + SLACK, d + SLACK]);
  }
  // from now on this mesh is drawn block by block
  add(mesh, cuts, within) {
    const n = cuts.blocks, wide = mesh.geometry.index.array.BYTES_PER_ELEMENT; Object.assign(mesh, {isBatchedMesh: true, _multiDrawInstances: null, _colorsTexture: null, _matricesTexture: null, _indirectTexture: null, _multiDrawStarts: new Int32Array(n), _multiDrawCounts: new Int32Array(n), _multiDrawCount: 0});
    this.list.push({mesh, ...cuts, within, wide, far: new Float32Array(n), order: Array.from({length: n}, (_, i) => i)});
  }
  look(eye) {
    const e = eye.vp.elements, {x, y, z} = eye.at, away = z > WALL + .1; let drawn = 0;
    // left, right, below, above and behind, in the world
    for (const [i, a, s] of [[0, 0, 1], [1, 0, -1], [2, 1, 1], [3, 1, -1]]) this.planes[i].set(e[3] + s * e[a], e[7] + s * e[4 + a], e[11] + s * e[8 + a], e[15] + s * e[12 + a]); this.planes[4].set(e[3], e[7], e[11], e[15]);
    for (const p of this.planes) p.multiplyScalar(1 / Math.hypot(p.x, p.y, p.z));
    for (const b of this.list) {
      const {mesh, box, far, order} = b; if (!mesh.visible) continue; const M = mesh.matrixWorld.elements; let n = 0;
      for (let i = 0; i < b.blocks; i++) {
        const o = i * 6, hx = (box[o + 3] - box[o]) / 2, hy = (box[o + 4] - box[o + 1]) / 2, hz = (box[o + 5] - box[o + 2]) / 2, lx = box[o] + hx, ly = box[o + 1] + hy, lz = box[o + 2] + hz;
        const cx = M[0] * lx + M[4] * ly + M[8] * lz + M[12], cy = M[1] * lx + M[5] * ly + M[9] * lz + M[13], cz = M[2] * lx + M[6] * ly + M[10] * lz + M[14], ex = Math.abs(M[0]) * hx + Math.abs(M[4]) * hy + Math.abs(M[8]) * hz + SLACK, ey = Math.abs(M[1]) * hx + Math.abs(M[5]) * hy + Math.abs(M[9]) * hz + SLACK, ez = Math.abs(M[2]) * hx + Math.abs(M[6]) * hy + Math.abs(M[10]) * hz + SLACK;
        let out = false; for (const p of this.planes) if (p.x * cx + p.y * cy + p.z * cz + p.w < -(Math.abs(p.x) * ex + Math.abs(p.y) * ey + Math.abs(p.z) * ez)) { out = true; break; }
        if (!out && away && b.within && cz + ez < WALL) out = !this.through(x, y, z, cx, cy, cz, ex, ey, ez); if (out) continue;
        const dx = Math.max(0, Math.abs(cx - x) - ex), dy = Math.max(0, Math.abs(cy - y) - ey), dz = Math.max(0, Math.abs(cz - z) - ez); far[i] = dx * dx + dy * dy + dz * dz; order[n++] = i;
      }
      if (!away && this.many) for (let i = 1; i < n; i++) { const v = order[i], f = far[v]; let j = i - 1; while (j >= 0 && far[order[j]] > f) { order[j + 1] = order[j]; j--; } order[j + 1] = v; }
      if (b.single) { mesh.layers.mask = n ? 1 : 0; drawn += n ? b.count[0] : 0; continue; }
      let runs = 0, end = -1; const S = mesh._multiDrawStarts, C = mesh._multiDrawCounts; for (let i = 0; i < n; i++) { const v = order[i], from = b.first[v], c = b.count[v]; drawn += c; if (from === end) C[runs - 1] += c; else { S[runs] = from * b.wide; C[runs++] = c; } end = from + c; } mesh._multiDrawCount = runs;
    }
    this.drawn = drawn / 3;
  }
  // a thing that never moves apart, like all the bottles of one shape: all of it or nothing
  whole(mesh, box, within) { mesh.geometry.userData.whole = {box, within}; this.list.push({mesh, box: new Float32Array(box), blocks: 1, first: [0], count: [mesh.geometry.index.count * mesh.geometry.instanceCount], within, wide: 1, far: [0], order: [0], single: true}); }
  // Does anything of this box lie behind one of the openings, seen from here? Its shadow on the front is reckoned a little too large, never too small
  through(x, y, z, cx, cy, cz, ex, ey, ez) {
    let a = 1e9, b = 1e9, c = -1e9, d = -1e9; for (const s of [-1, 1]) { const k = (z - WALL) / (z - (cz + s * ez)); for (const t of [-1, 1]) { const u = x + (cx + t * ex - x) * k, v = y + (cy + t * ey - y) * k; if (u < a) a = u; if (u > c) c = u; if (v < b) b = v; if (v > d) d = v; } }
    for (const h of this.holes) if (a < h[2] && c > h[0] && b < h[3] && d > h[1]) return true; return false;
  }
}

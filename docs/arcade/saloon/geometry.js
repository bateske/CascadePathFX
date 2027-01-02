// Unpack scene.bin: every chunk is a few meshopt streams. See tools/saloon/build.mjs.
import {MeshoptDecoder} from './vendor/meshopt.js';

// A dark skin behind the boards, so that no crack lets the day in: a list of [corner, one side, the other side].
// It has the openings of the house: three windows on the left, two to the street, and the door. `up` and `out`: how
// high and how wide the front of it stands, for the page looks at that from outside as well. `porch`: one more under
// the boards of the porch, or the sky and the dust in it shine up between them.
export function skins(book, {up = 3.42, out = 5.19, porch = false} = {}) {
  const Q = [], quad = (...q) => Q.push(q), {x0, x1, z0, left, right} = book.corners, H = 3.42, W = 3.19, B = -7.29, F = 4.66, N = z0 - .04, L = left - .04, A = x0 - .04, C = x1 + .04, D = -.1, h = H - D;
  const wall = (x, a, c, holes) => { let z = a; for (const w of holes) { const e = w.z - w.w / 2 - .02, l = w.w + .04; quad([x, D, z], [0, 0, e - z], [0, h, 0]); quad([x, D, e], [0, 0, l], [0, w.y - D, 0]); quad([x, w.y + w.h + .02, e], [0, 0, l], [0, H - w.y - w.h - .02, 0]); z = e + l; } quad([x, D, z], [0, 0, c - z], [0, h, 0]); };
  quad([-W, H, B], [2 * W, 0, 0], [0, 0, F - B]); quad([-W, -.04, B], [2 * W, 0, 0], [0, 0, F - B]);
  for (const [x, w] of [[A, -W - A], [W, C - W]]) { quad([x, H, N], [w, 0, 0], [0, 0, F - N]); quad([x, -.04, N], [w, 0, 0], [0, 0, F - N]); }
  const on = x => book.windows.filter(w => Math.abs(w.x - x) < .01).sort((a, b) => a.z - b.z);
  wall(L, B, N, on(left)); quad([A, D, N], [L - A, 0, 0], [0, h, 0]); wall(A, N, F, on(x0));
  quad([right + .04, D, B], [0, 0, N - B], [0, h, 0]); quad([right + .04, D, N], [C - right - .04, 0, 0], [0, h, 0]); quad([C, D, N], [0, 0, F - N], [0, h, 0]);
  quad([-W, D, B], [2 * W, 0, 0], [0, h, 0]); quad([.80, D, B], [0, 0, 4.35], [0, h, 0]); quad([.80, D, -2.94], [W, 0, 0], [0, h, 0]);
  for (const s of [-1, 1]) { const w = book.front.find(f => f.x * s > 0), a = Math.abs(w.x) - w.w / 2 - .02, c = a + w.w + .04, bar = (p, q, y0, y1) => quad([s * p, y0, F], [s * (q - p), 0, 0], [0, y1 - y0, 0]); bar(.66, a, -.3, up - .3); bar(c, out, -.3, up - .3); bar(a, c, -.3, w.y - .02); bar(a, c, w.y + w.h + .02, up - .3); }
  quad([-.66, 2.67, F], [1.32, 0, 0], [0, up - 2.97, 0]); if (porch) quad([-5.7, -.04, F], [11.4, 0, 0], [0, 0, 6.8]); return Q;
}

export async function unpack(book, raw) {
  await MeshoptDecoder.ready;
  const bytes = new Uint8Array(raw);
  const stream = (n, stride, [at, size]) => { const out = new Uint8Array(n * stride); MeshoptDecoder.decodeVertexBuffer(out, n, stride, bytes.subarray(at, at + size)); return out.buffer; };
  const open = c => {
    const index = new Uint8Array(c.count * (c.verts > 65535 ? 4 : 2));
    MeshoptDecoder.decodeIndexBuffer(index, c.count, c.verts > 65535 ? 4 : 2, bytes.subarray(c.I[0], c.I[0] + c.I[1]));
    return {...c, index: c.verts > 65535 ? new Uint32Array(index.buffer) : new Uint16Array(index.buffer),
      P: new Uint16Array(stream(c.verts, 8, c.P)), N: new Int16Array(stream(c.verts, 4, c.N)), U: new Uint16Array(stream(c.verts, 4, c.U)),
      L: c.L ? new Uint16Array(stream(c.verts, 4, c.L)) : null};
  };
  return {chunks: book.chunks.map(open), shapes: book.shapes.map(open)};
}

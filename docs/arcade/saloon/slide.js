// A mug that is sent down a bar. It weighs a pound and a half and carries a pound of beer, it stands on a ring of glass, and that ring is
// all that ever holds it back: every bit of it drags against the way it is going just there, so a mug that turns runs further and in a
// bow. Whatever stands in its way is pushed, by as much as the weights of the two allow, and drags to a stop by itself.
// Seen from above: x across the bar, z along it, a the way the handle points.
export const H = 1 / 480; const G = 9.81, RING = 8, {cos, sin, hypot, abs, sqrt, max, min, PI} = Math, R = (a, b) => b + Math.random() * (a - b);
// kg, metres: the body, the handle (a smaller circle that sticks out), how hard it is to turn (radius of gyration, squared), how wide the ring under it is, how much that drags
export const GLASS = {m: 1.18, r: .0462, at: .066, hr: .0265, k2: .00125, ring: .036, mu: .128}, TIN = {m: .46, r: .0445, at: .056, hr: .021, k2: .0014, ring: .041, mu: .21};
export const thing = (kind, x, z, a) => ({...kind, x, z, a, vx: 0, vz: 0, w: 0});
export const moving = b => hypot(b.vx, b.vz) > .0025 || abs(b.w) > .04;

// a short moment of standing on its ring
function drag(b, h, wet) {
  if (!moving(b)) { b.vx = b.vz = b.w = 0; return; } let fx = 0, fz = 0, t = 0; for (let i = 0; i < RING; i++) { const q = i * 2 * PI / RING, rx = b.ring * cos(q), rz = b.ring * sin(q), ux = b.vx + b.w * rz, uz = b.vz - b.w * rx, s = hypot(ux, uz) + .006; fx -= ux / s; fz -= uz / s; t += (rz * -ux + rx * uz) / s; }
  const k = b.mu * wet * G * h / RING; b.vx += fx * k; b.vz += fz * k; b.w += t * k / b.k2; b.x += b.vx * h; b.z += b.vz * h; b.a += b.w * h;
}
const parts = b => [[b.x, b.z, b.r], [b.x + b.at * cos(b.a), b.z - b.at * sin(b.a), b.hr]];
// Two of them touch: they part as hard as they met, less what goes into the noise. Tells how hard that was
function meet(p, q) {
  let hard = 0; for (const [px, pz, pr] of parts(p)) for (const [qx, qz, qr] of parts(q)) {
    const dx = qx - px, dz = qz - pz, d = hypot(dx, dz), deep = pr + qr - d; if (deep <= 0 || d < 1e-6) continue; const nx = dx / d, nz = dz / d, cx = px + nx * pr, cz = pz + nz * pr, arm = (b, x, z) => { const rx = cx - b.x, rz = cz - b.z; return rz * x - rx * z; }, sp = b => [b.vx + b.w * (cz - b.z), b.vz - b.w * (cx - b.x)];
    const share = p.m + q.m; p.x -= nx * deep * q.m / share; p.z -= nz * deep * q.m / share; q.x += nx * deep * p.m / share; q.z += nz * deep * p.m / share;
    const push = (x, z, much) => { p.vx -= x * much / p.m; p.vz -= z * much / p.m; p.w -= arm(p, x, z) * much / p.m / p.k2; q.vx += x * much / q.m; q.vz += z * much / q.m; q.w += arm(q, x, z) * much / q.m / q.k2; }, soft = (x, z) => 1 / p.m + 1 / q.m + arm(p, x, z) ** 2 / p.m / p.k2 + arm(q, x, z) ** 2 / q.m / q.k2;
    const a = sp(p), b = sp(q), vn = (b[0] - a[0]) * nx + (b[1] - a[1]) * nz; if (vn >= 0) continue; const j = -1.32 * vn / soft(nx, nz); push(nx, nz, j); const tx = -nz, tz = nx, c = sp(p), e = sp(q), vt = (e[0] - c[0]) * tx + (e[1] - c[1]) * tz, f = max(-.16 * j, min(.16 * j, -vt / soft(tx, tz))); push(tx, tz, f); hard = max(hard, -vn);
  } return hard;
}
export function advance(g, t, dt, wet = 1) { let hard = 0; const n = max(1, Math.round(dt / H)); for (let i = 0; i < n; i++) { drag(g, dt / n, wet); if (t) { drag(t, dt / n, 1); hard = max(hard, meet(g, t)); } } return hard; }

// Whoever stands at the far end has done this for twenty years: they know how hard. Out of many throws one that comes to rest near where it is
// wanted and, if there is something to brush on the way, brushes it. seen(x, z): whether it could be looked at there. tight: what may not be touched at all
// (it takes a few hundredths of a second, so it is thought over a little at a time: for (const _ of planning(…)))
export const plan = o => { const p = planning(o); for (;;) { const r = p.next(); if (r.done) return r.value; } };
export function* planning({x, z, far, tin, tight = [], seen = () => true, wet = 1}) {
  let best = null, least = 1e9; const free = b => tight.every(o => parts(b).every(([px, pz, r]) => hypot(px - o.x, pz - o.z) > r + o.r + .006)), on = b => b.x < -1.7215 && b.x > -2.28;
  for (let i = 0; i < 260 && (i < 90 || least > .12); i++) { if (i % 6 === 5) yield;
    const g = thing(GLASS, x + R(.002, -.030), z + far, R(PI, -PI)), t = tin ? thing(TIN, tin.x, tin.z, tin.a) : null, v = sqrt(2 * GLASS.mu * wet * G * far) * R(1.16, .92), way = tin ? R(.0, .26) : R(.012, -.012); g.vx = -v * sin(way); g.vz = -v * cos(way); g.w = R(3.4, 1.2) * (Math.random() < .5 ? -1 : 1); const from = {...g}; let hit = 0, ok = true, s = 0;
    for (; s < 480 * 4 && (moving(g) || t && moving(t)); s += 8) { hit = max(hit, advance(g, t, 8 * H, wet)); if (!on(g) || !free(g) || t && (!on(t) || !free(t))) { ok = false; break; } } if (!ok) continue;
    const off = hypot((g.x - x) * (tin ? .5 : 1.4), g.z - z), went = t ? hypot(t.x - tin.x, t.z - tin.z) : 0, turned = abs(((g.a + .62) % (2 * PI) + 3 * PI) % (2 * PI) - PI), cost = off + (tin ? (hit ? abs(went - .042) * 2 : .8) + max(0, hit - .55) : 0) + .05 * max(0, turned - .7) + (seen(g.x, g.z) && (!t || seen(t.x, t.z)) ? 0 : 1); if (cost < least) { least = cost; best = {from, end: g, tin: t, went, hit, cost, long: s * H}; } }
  return best;
}

// Over the top of the machine there is only one way to go, up one side of a bow and not down the other. high(x): the wood under it. It
// is thrown just hard enough: how hard is found by throwing it
export function climb(x, far, high, wet = 1) {
  const mu = GLASS.mu * 1.25 * wet, run = v => { let p = x - far, s = 0; while (v > 0 && s < 480 * 5) { v -= G * (mu + (high(p + .004) - high(p - .004)) / .008) * H; p += v * H; s++; } return p; }; let a = .3, b = 4; for (let i = 0; i < 26; i++) { const m = (a + b) / 2; if (run(m) < x) a = m; else b = m; } return {v: b, mu};
}

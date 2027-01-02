// What a phone gets on its next visit: node tools/tests/phones.mjs
import assert from 'node:assert/strict';
import {SIZES, arrive, less, leave, small} from '../../docs/arcade/saloon/phones.js';

const DAY = 864e5, T = 1.8e12, name = k => k.fell > 1 ? 'painted' : SIZES[k.size]?.name || 'whole';
// one visit after the other. how: bye, well (stayed a while and said goodbye), cut (no goodbye), or a time to wait
function visits(phone, ...how) { let old = null, now = T; const out = []; for (const h of how) { if (typeof h === 'number') { now += h; continue; } const k = arrive(old, now, phone); out.push(name(k)); if (h === 'well') k.well = true; now += 6e4; old = JSON.parse(JSON.stringify(leave(k, now, h === 'cut', 'here'))); now += 1e3; } return out.join(' '); }

assert.equal(visits(true, 'bye', 'bye', 'bye'), 'least least least');
assert.equal(visits(true, 'well', 'well', 'well', 'well'), 'least small small small');
assert.equal(visits(true, 'cut', 'well', 'well', 'bye'), 'least tiny tiny tiny', 'what was too much is not tried again at once');
assert.equal(visits(true, 'cut', 'cut', 'bye', 'bye'), 'least tiny painted painted');
assert.equal(visits(true, 'cut', 'cut', 'bye', 8 * DAY, 'well', 'bye'), 'least tiny painted tiny tiny');
assert.equal(visits(true, 'cut', 'well', 31 * DAY, 'well', 'bye'), 'least tiny least small');
assert.equal(visits(true, 'well', 'cut', 'well', 'well'), 'least small least least');
assert.equal(visits(false, 'bye', 'well', 'bye'), 'whole whole whole');
assert.equal(visits(false, 'cut', 'cut', 'bye', 2 * DAY, 'bye'), 'whole large painted whole');
assert.equal(visits(false, 'cut', DAY / 2, 'bye'), 'whole whole', 'a computer that was switched off has not fallen');

for (const junk of [undefined, null, 5, 'x', {}, {at: T, on: true, fell: 1}, {v: 2, at: T + DAY, on: true, size: 2}, {v: 2, at: T, size: 77, on: false}, {v: 2, at: T, size: -3, on: false}]) { const k = arrive(junk, T + 1, true); assert.ok(SIZES[k.size] && k.fell === 0, JSON.stringify(junk)); }
assert.equal(arrive({v: 2, at: T, on: true, size: 1, stage: 'mirrors'}, T + 9e5, true).ended, 'mirrors');
let k = arrive(null, T, true), n = 0; while (k.fell < 2) { k = less(k, T); assert.ok(++n < 9); } assert.equal(n, 2);

for (const s of SIZES) { const to = small(s); for (const f of ['scene.bin', 'scene.json', 'light/light.json', 'tex/board.webp', 'cards/small.webp', 'notebook/1.webp']) assert.ok(to(f), f); for (const f of ['tex/half/pine.webp', 'tex/wide-1.webp', 'cards/places.json']) assert.ok(!to(f), f); }
for (let i = 1; i < SIZES.length; i++) for (const p of ['budget', 'most', 'scan', 'shadow', 'mirror', 'water', 'motes', 'ferns', 'light', 'fires']) assert.ok(SIZES[i][p] >= SIZES[i - 1][p], `${SIZES[i].name} has less ${p} than ${SIZES[i - 1].name}`);
console.log('phones: ok');

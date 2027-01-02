// How much room a phone gives a page, nobody can ask: a browser that runs out of it throws the page out without a word.
// So the saloon comes in five sizes. Every phone begins with the least. Whoever has stood in it for a while, and was
// measured to have time left for more (main.js, govern), gets the small one on the next visit, and whoever was thrown out gets one less and keeps to it for a month. The tiny one is
// only for those: an iPhone loads a page that was too much once more by itself, and the second time it has to hold.
// Not to be thrown out comes before being fine. So no phone climbs to the middle or the large one by itself: they are for
// computers that could not bear the whole, and for ?lean=middle and ?lean=large.
// What a phone draws it keeps for one picture only: gathering over several smeared as soon as one walked (film.js, setTier).
// The budgets are a quarter below what the sizes first weighed (the least one has a little more for its smooth edges, and no more than the first one an iPhone stood in), to have something in hand: nobody knows what else the phone is doing.
//   most     how many dots the picture has, in all     best   the finest step (main.js, STEPS)
//   many     how many points of every dot are looked at where something ends, so that no edge has steps
//   scan     wood, cloth and leather, edge; their tint half of it
//                                                      shadow  what the sun throws, edge, in 16 bits
//   mirror   what shines sees this much of the room    water   rain on the glass, edge      motes  dust on the screen, edge
//   light    what is baked onto the walls, edge
//   ferns    ice on the windows, edge                  fires   how many flames are solved   sky    the small skies, too
//   budget   what all of it may weigh, in MiB. tools/saloon/weigh.mjs --limit asks for it
export const SIZES = [
  {name: 'tiny', budget: 42, most: .18e6, many: 2, best: 9, scan: 64, shadow: 384, mirror: 64, water: 256, motes: 512, ferns: 256, light: 384, fires: 1, sky: true},
  {name: 'least', budget: 53, most: .38e6, many: 2, best: 9, scan: 128, shadow: 512, mirror: 128, water: 256, motes: 512, ferns: 256, light: 448, fires: 1, sky: true},
  {name: 'small', budget: 78, most: .65e6, many: 2, best: 7, scan: 256, shadow: 704, mirror: 128, water: 512, motes: 512, ferns: 512, light: 512, fires: 1, sky: true},
  {name: 'middle', budget: 93, most: .85e6, many: 2, best: 7, scan: 256, shadow: 896, mirror: 128, water: 512, motes: 1024, ferns: 512, light: 512, fires: 1, sky: true},
  {name: 'large', budget: 120, most: 1e6, many: 2, best: 7, scan: 256, shadow: 1024, mirror: 256, water: 768, motes: 1024, ferns: 1024, light: 512, fires: 2, sky: false},
];
export const TOP = 2; const FIRST = 1, LAST = SIZES.length - 1, WHOLE = SIZES.length, NONE = 99; // where phones begin and how far they get; the whole saloon is only for computers
const DAY = 864e5, WEEK = 7 * DAY, MONTH = 30 * DAY, VERSION = 3; // what an older saloon has written down says nothing about this one

// Which names lie in lite/ as well, for a size
export const small = size => name => /^(scene\.|light\/|cards\/\w+\.webp|notebook\/\d)/.test(name) || /^tex\//.test(name) && !/^tex\/(half|wide)/.test(name) && (size.sky || !/^tex\/(sky|view)-/.test(name));

// What is known of this machine when a visit begins. old: what the last visit has left behind.
//   size   which one; WHOLE is the whole saloon, which only computers get
//   fell   2: nothing of this holds, the painted saloon opens. 1: a computer, and the whole one was too much
//   not    a size that was too much, and since when
//   ended  where the last visit came to its end, if nobody said goodbye
export function arrive(old, now, phone) {
  const fresh = {v: VERSION, phone, size: phone ? FIRST : WHOLE, fell: 0, not: NONE, since: 0, ended: '', well: false}; if (old?.v !== VERSION || !(old.at <= now)) return fresh;
  const ago = now - old.at; if (!phone) { const cut = old.on && ago < 9e4, fell = cut ? Math.min(2, old.fell + 1) : ago < DAY ? old.fell : 0; return {...fresh, size: fell ? LAST : WHOLE, fell, ended: cut ? old.stage || '?' : ''}; }
  const k = {...fresh, size: Math.max(0, Math.min(TOP, old.size | 0)), fell: old.fell | 0, not: old.not ?? NONE, since: old.since || 0}; if (now - k.since > MONTH) k.not = NONE; if (k.fell && ago > WEEK) k.fell = 0;
  if (old.on) return {...less(k, now), ended: old.stage || '?'};
  if (old.well && !k.fell && k.size < TOP && k.size + 1 < k.not) k.size++; return k;
}
// It was too much: one size less, or if there is none, no more of it
export function less(k, now) { return !k.phone ? {...k, fell: Math.min(2, k.fell + 1), well: false} : k.size > 0 ? {...k, size: k.size - 1, not: k.size, since: now, well: false} : {...k, fell: 2, well: false}; }
// What is written down, every few seconds and before everything heavy. on: somebody is looking, so an end without a goodbye counts
export const leave = (k, now, on, stage) => ({v: VERSION, at: now, on, stage, size: k.size, fell: k.fell, not: k.not, since: k.since, well: k.well});

// ---- this visit. It is settled before the first shader is written, for a phone's are written differently (glsl.js, SEAL)
const Q = new URLSearchParams(typeof location === 'object' ? location.search : ''), phone = typeof window === 'object' && !!window.phone;
export const ALIVE = 'saloon-health'; let old = null; if (!Q.has('quality') && !Q.has('force')) try { old = JSON.parse(localStorage.getItem(ALIVE)); } catch {}
export const begun = arrive(old, Date.now(), phone), wish = Q.has('lean') ? Math.max(0, SIZES.findIndex(s => s.name === (Q.get('lean') || 'small'))) : -1; // ?lean=small asks for one
export const size = SIZES[wish < 0 ? begun.size : wish], lean = !!size;

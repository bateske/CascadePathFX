// Every file of the saloon comes from here. What will be wanted later is sent for early, so that the line is never idle:
// whoever asks for it then finds it on its way, or already in the house.
const here = new URL('.', import.meta.url), coming = new Map(Object.entries(window.larder || {})); // the page itself has sent for the first of them
export const file = name => new URL(name, here).href;
// A phone finds the small ones under the same names (phones.js)
let small = null; const named = n => small?.(n) ? 'lite/' + n : n; export const thrifty = f => { small = f; };
// A line that breaks for a moment is no reason to paint the saloon instead: everything is asked for three times.
const send = async (name, priority) => { for (let i = 0; ; i++) try { const r = await fetch(file(name), {priority}); if (!r.ok) throw new Error(name + ' ' + r.status); return await r.blob(); } catch (e) { if (i > 1) throw e; await new Promise(r => setTimeout(r, 250 + 900 * i)); } };
export function ahead(...names) { for (const n of names.map(named)) if (!coming.has(n)) { const p = send(n, 'low'); p.catch(() => {}); coming.set(n, p); } }
// the same, for whoever wants to know when they have come
export const store = (...names) => { ahead(...names); return Promise.all(names.map(n => coming.get(named(n)))); };
export async function get(name, how = 'blob') { name = named(name); const p = coming.get(name); coming.delete(name); const b = await (p ? p.catch(() => send(name, 'high')) : send(name, 'high')); return how === 'blob' ? b : how === 'json' ? JSON.parse(await b.text()) : b.arrayBuffer(); }

// Pictures of the building without lens or air: node tools/saloon/look.mjs out.jpg "at=in&weather=rain" [1600x900]
import {lab} from './lab.mjs';
const [, , out, ...rest] = process.argv, size = rest.at(-1)?.match(/^\d+x\d+$/) ? rest.pop().split('x').map(Number) : [1600, 900];
const l = await lab({size}); try { for (const [i, q] of rest.entries()) { await l.go('tools/saloon/look.html?' + q); await l.until('window.done', 45000); await l.shot(rest.length > 1 ? out.replace('.', `-${i}.`) : out); } } catch (e) { console.log(e.message); } await l.close();

// Cut three.js down to what the page needs: node tools/saloon/vendor.mjs
import {build} from '../../build/saloon/node_modules/esbuild/lib/main.js';
import {fileURLToPath} from 'node:url';
import {copyFileSync, readFileSync, statSync, writeFileSync} from 'node:fs';
const here = p => fileURLToPath(new URL(p, import.meta.url)), mods = here('../../build/saloon/node_modules/'), out = here('../../docs/arcade/saloon/vendor/');
await build({entryPoints: [here('three.entry.js')], outfile: out + 'three.js', bundle: true, minify: true, format: 'esm', target: 'es2022', legalComments: 'inline', nodePaths: [mods]});
copyFileSync(mods + 'meshoptimizer/meshopt_decoder.mjs', out + 'meshopt.js');
writeFileSync(out + 'LICENSE.txt', ['three', 'meshoptimizer'].map(n => `${n} ${JSON.parse(readFileSync(mods + n + '/package.json')).version}\n\n${readFileSync(mods + n + (n === 'three' ? '/LICENSE' : '/LICENSE.md'), 'utf8')}`).join('\n\n'));
console.log((statSync(out + 'three.js').size / 1e3).toFixed(0), 'kB');

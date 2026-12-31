// The one voice in this place, put where it belongs: outside, in the street, behind whoever stands at the machine.
//   node tools/saloon/yeehaw.mjs path/to/yeehaw.wav      writes docs/arcade/saloon/yeehaw.mp3 (needs ffmpeg)
// Two ears tell behind from in front by what the head and the ear's own folds do to a sound, so the voice goes through
// measured ones (the browser's HRTF panner) behind the right shoulder. Heads differ and most people have two speakers
// and no headphones, so the hint is laid on thick: the band that ears take for "behind" (1.2 kHz) is raised and the one for
// "in front" (3.6 kHz) lowered; a second, later copy comes past the other shoulder; and a part is turned over
// between left and right, which is how old surround records reached the speakers in the back.
// Outdoors nothing answers but the road at his feet and two houses across the street, once each. No hall, no bass.
import {lab, ROOT} from './lab.mjs';
import {execFileSync} from 'node:child_process';
import {mkdirSync, readFileSync, writeFileSync} from 'node:fs';
import path from 'node:path';

const from = process.argv[2]; if (!from) throw new Error('which recording?');
const RATE = 48000, raw = execFileSync('ffmpeg', ['-v', 'error', '-i', from, '-ac', '1', '-ar', RATE, '-f', 'f32le', '-']), voice = Buffer.from(raw).toString('base64');
const l = await lab({log: false, size: [400, 300]}); let out;
try {
  await l.go('tools/saloon/look.html');
  out = await l.eval(`(async () => {
    const b = Uint8Array.from(atob('${voice}'), c => c.charCodeAt(0)), s = new Float32Array(b.buffer), c = new OfflineAudioContext(2, s.length + ${RATE} * .8, ${RATE}), buf = c.createBuffer(1, s.length, ${RATE}); buf.copyToChannel(s, 0);
    const node = (type, f, q, gain = 0) => { const x = c.createBiquadFilter(); x.type = type; x.frequency.value = f; x.Q.value = q; x.gain.value = gain; return x; }, vol = v => { const g = c.createGain(); g.gain.value = v; return g; }, late = d => { const x = c.createDelay(1); x.delayTime.value = d; return x; }, chain = (...n) => { n.reduce((a, z) => (a.connect(z), z)); return n.at(-1); };
    // degrees clockwise from straight ahead, seen from above
    const ears = (deg, up = 0) => { const a = deg * Math.PI / 180; return new PannerNode(c, {panningModel: 'HRTF', distanceModel: 'linear', rolloffFactor: 0, positionX: Math.sin(a), positionY: up, positionZ: -Math.cos(a)}); };
    const src = c.createBufferSource(); src.buffer = buf; const far = chain(src, node('highpass', 300, .7), node('highpass', 260, .7), node('peaking', 1200, .8, 5.5), node('peaking', 3600, 1.1, -7), node('lowpass', 5200, .6)), air = vol(1); far.connect(air); chain(far, late(.0029), node('lowpass', 2600, .6), vol(-.42), air);
    chain(air, vol(1), ears(158), c.destination); chain(air, late(.013), vol(.46), ears(214), c.destination);
    const over = chain(air, late(.0007), node('highpass', 500, .7), vol(.26)), both = c.createChannelMerger(2); over.connect(both, 0, 0); chain(over, vol(-1)).connect(both, 0, 1); both.connect(c.destination);
    chain(air, late(.172), node('lowpass', 1900, .6), vol(.10), ears(-118), c.destination); chain(air, late(.318), node('lowpass', 1400, .6), vol(.045), ears(96), c.destination);
    src.start(.01); const r = await c.startRendering(), L = r.getChannelData(0), R = r.getChannelData(1); let top = 0; for (let i = 0; i < L.length; i++) top = Math.max(top, Math.abs(L[i]), Math.abs(R[i])); const o = new Float32Array(L.length * 2); for (let i = 0; i < L.length; i++) { o[i * 2] = L[i] / top * .8; o[i * 2 + 1] = R[i] / top * .8; }
    const u = new Uint8Array(o.buffer); let t = ''; for (let i = 0; i < u.length; i += 8192) t += String.fromCharCode(...u.subarray(i, i + 8192)); return btoa(t);
  })()`);
} finally { await l.close(); }
mkdirSync(path.join(ROOT, 'build/saloon'), {recursive: true}); const wet = path.join(ROOT, 'build/saloon/yeehaw.f32'); writeFileSync(wet, Buffer.from(out, 'base64'));
execFileSync('ffmpeg', ['-v', 'error', '-y', '-f', 'f32le', '-ar', RATE, '-ac', '2', '-i', wet, '-c:a', 'libmp3lame', '-b:a', '160k', '-joint_stereo', '0', '-map_metadata', '-1', path.join(ROOT, 'docs/arcade/saloon/yeehaw.mp3')]);
console.log(readFileSync(path.join(ROOT, 'docs/arcade/saloon/yeehaw.mp3')).length, 'bytes');

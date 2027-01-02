// Keep the emulator's canvas, keyboard listeners, and animation loop inside this frame.
(() => {
  'use strict';
  const cabinet = parent.cabinet;
  const canvas = document.getElementById('canvas');
  let cartridge, tape, gain, far, air;
  let place = [1, 20000], house = null;
  let started = false, paused = false, muted = false, failed = false;
  const pressed = new Set();
  const LOST = 'The game did not arrive. Check your connection and try again.';
  let ready = false, watch;

  // A dead line does not always say so. Half a minute without news is an answer.
  function wait() {
    clearTimeout(watch);
    watch = setTimeout(() => document.hidden ? wait() : fail(LOST), 30000);
  }

  function fail(message) {
    if (failed) return;
    failed = true;
    clearTimeout(watch);
    if (gain) gain.gain.setTargetAtTime(0, gain.context.currentTime, .012);
    cabinet.error(message);
  }

  // Match Sokol's context attributes and detect unsupported displays before
  // downloading the game. The player reuses this same context.
  if (!window.WebAssembly || !canvas.getContext('webgl2', {
    alpha: false, stencil: true, antialias: false, premultipliedAlpha: false
  })) {
    fail('The machine needs WebGL 2 and WebAssembly. Try a browser with hardware acceleration switched on.');
    return;
  }

  // Render at exactly 4x the OLED resolution. Let CSS scale those pixels
  // without reallocating the WebGL drawing buffer when the cabinet resizes.
  // Resizing a live buffer can leave WebKit with a black screen.
  // A phone has three dots for every one of these, and its canvas would take nine times
  // the room for the same picture. So in here every display has one.
  if (parent.phone) Object.defineProperty(window, 'devicePixelRatio', { get: () => 1 });
  canvas.style.width = '512px';
  canvas.style.height = '256px';
  window.addEventListener('resize', e => e.stopImmediatePropagation(), true);

  // Sokol uses its own requestAnimationFrame loop. Emscripten's pauseMainLoop
  // only controls its default loop, so hold the next frame here during pause.
  const nextFrame = window.requestAnimationFrame.bind(window);
  const heldFrames = [];
  window.requestAnimationFrame = callback => nextFrame(time => {
    if (failed) return;
    if (paused) heldFrames.push(callback);
    else {
      callback(time);
      speak();
      if (started) cabinet.frame?.(canvas); // The saloon hangs the picture in its own screen.
    }
  });

  // The emulator hands its sound to a script on this page, a twentieth of a second at a time, and whatever is not
  // there when it is asked for is silence. One slow picture emptied its queue, and nothing ever filled it again: from
  // then on it stuttered. So it never gets that script. It talks to a node that is none, everything it has said is
  // fetched after each of its frames, and a worklet plays it (speaker.js), which nothing on the page can disturb.
  const BLOCK = 128;
  const piece = new Float32Array(BLOCK), hold = new Float32Array(BLOCK * 96);
  const pull = { outputBuffer: { length: BLOCK, numberOfChannels: 1, getChannelData: () => piece } };
  let mouth, speaker, spoke = 0, quiet = 0, ended = 0;
  const plain = window.AudioContext?.prototype.createScriptProcessor;
  if (plain && window.AudioWorkletNode) {
    AudioContext.prototype.createScriptProcessor = function (...size) {
      if (mouth || !this.audioWorklet) return plain.apply(this, size);
      return mouth = { bufferSize: BLOCK, onaudioprocess: null, connect() {}, disconnect() {} };
    };
  }

  function speak() {
    if (!speaker) return;
    if (speaker.context.state !== 'running') { // Before the first press nobody listens, and nothing may pile up.
      for (let i = 0; i < 96; i++) mouth.onaudioprocess(pull);
      spoke = performance.now();
      return;
    }
    // An empty queue answers with nothing, and so does a silent game. Nothing that has something behind it was
    // silence. Nothing at the end is passed on only if it was quiet before.
    const now = performance.now(), due = Math.ceil(Math.min(.12, (now - spoke) / 1000) * speaker.context.sampleRate / BLOCK);
    let n = 0, none = 0;
    spoke = now;
    while (none < due + 2 && n + (none + 1) * BLOCK <= hold.length) {
      piece.fill(0);
      mouth.onaudioprocess(pull);
      if (!piece.some(v => v !== 0)) { none++; continue; }
      hold.fill(0, n, n += none * BLOCK);
      hold.set(piece, n);
      n += BLOCK;
      none = 0;
      ended = Math.abs(piece[BLOCK - 1]);
    }
    if (n) quiet = 0;
    else if (++quiet > 2 || ended < .001) hold.fill(0, 0, n = Math.min(due, 40) * BLOCK);
    if (n) speaker.port.postMessage(hold.slice(0, n));
  }

  function updateSound() {
    // The emulator plays softly: .10 at most. A volume that jumps is a click, so it glides.
    if (gain) gain.gain.setTargetAtTime((muted || paused || failed) ? 0 : 3, gain.context.currentTime, .012);
    const audio = Module._saudio_context;
    if (started && !paused && !muted && audio && audio.state !== 'running') {
      audio.resume().catch(() => {}); // Retry on the next input gesture.
    }
  }

  // How far away one hears it from, and through what.
  function room(level, cutoff = 20000) {
    const near = (a, b) => Math.abs(a - b) <= Math.max(a, b) * .01;
    if (far && near(level, place[0]) && near(cutoff, place[1])) return;
    place = [level, cutoff];
    if (!far) return;
    const now = far.context.currentTime;
    far.gain.setTargetAtTime(level, now, .04);
    air.frequency.setTargetAtTime(cutoff, now, .04);
  }

  // The built saloon has a wooden box and a room for the sound to come out of: a function that is given the
  // audio context and returns {in, out}. With nothing it goes straight to the ear.
  function through(make) {
    house = make;
    if (!far) return;
    gain.disconnect();
    try {
      const box = house && house(gain.context);
      if (!box) throw 0;
      gain.connect(box.in);
      box.out.connect(air);
    } catch (error) {
      if (error) console.info('No box for the sound:', error.message);
      gain.connect(air);
    }
  }

  function key(code, down) {
    if (!started || paused || failed || pressed.has(code) === down) return;
    if (down) {
      pressed.add(code);
      if (Module._saudio_context?.state !== 'running') updateSound();
    } else {
      pressed.delete(code);
    }
    window.dispatchEvent(new KeyboardEvent(down ? 'keydown' : 'keyup', {
      code, bubbles: true, cancelable: true
    }));
  }

  // The weather outside follows the weather on the trail. The emulator holds the
  // console's memory somewhere in its own, and in there the game keeps its journal
  // (struct Journal in CascadePathFX.cpp). It is known by its shape, so it is found
  // wherever the next build may put it: five names, five healths, a date, a sky.
  // Reading it changes nothing. Copies on the save chip lie above it: the lowest is live.
  const JOURNAL = 193;
  // The game's luck and its clock lie beside the journal, this many bytes from where that begins: the number that every
  // roll of the dice comes from, what the road is saying (rolling, leaving, trouble, arrived), the hour in ticks, today's
  // miles, which trouble it is, what came of it, which page is open, which film is running. The saloon reckons with them what comes next
  // (saloon/oracle.js). The linker decides where they are: node tools/saloon/fate.mjs looks them up and compares.
  const BESIDE = { seed: -508, film: -505, word: -70, hour: -69, stretch: -68, note: -65, cause: -47, mode: -46 };
  let book = 0, from = 0, upto = 4e6, astray = 0, sought = 0, low = 0, near = false, spare = 0, last = 0;
  const LOW = 1048576; // the game's own memory lies down here, and the emulator's copies of what it has saved far above

  // What lies beside the journal. As long as these say something that can be, they are what they should be.
  function beside(m, p) {
    const o = {};
    for (const k in BESIDE) o[k] = m[p + BESIDE[k]];
    o.seed |= m[p + BESIDE.seed + 1] << 8;
    return o.word < 4 && o.hour <= 145 && o.stretch < 100 && o.mode < 33 && o.seed ? o : null;
  }
  // A saved copy reads like the journal and never changes again. Only the real one has the rest of the game beside it
  function seek(m, a, b) {
    for (let p = Math.max(a, 508); p < b; p++) if (m[p + 32] > 64 && m[p + 32] < 91 && written(m, p)) { if (beside(m, p)) return p; spare ||= p; }
    return 0;
  }

  function written(m, p) {
    const day = m[p + 84];
    if (day < 1 || day > 31 || m[p + 82] > 2 || m[p + 83] > 11 || m[p + 85] > 2 || m[p + 86] > 2 || m[p + 87] > 17 || m[p + 88] > 5) return false;
    for (let i = 0; i < 5; i++) if (m[p + 67 + i] > 100 || m[p + 72 + i] > 7) return false;
    for (let i = 0; i < 35; i++) {
      const c = m[p + 32 + i];
      if (i % 7 === 6 ? c : c && c !== 32 && (c < 65 || c > 90)) return false;
    }
    return m[p + 32] > 64 && m[p + 39] > 64; // the first two have names
  }

  function journal() {
    const m = window.Module?.HEAPU8; // A new one whenever the memory has grown.
    if (!started || paused || failed || !m) return null;
    const now = performance.now();
    if (book && !written(m, book)) { astray ||= now; if (now - astray > 10000) book = 0; } // Ten seconds of nonsense: look again.
    if (!book && now < sought) return null;
    if (book && now >= sought && !beside(m, book)) { // Not the best there could be: the low ones are still looked through.
      sought = now + 100;
      book = seek(m, low, low + 262144) || book;
      low = (low + 262144) % LOW;
    }
    if (!book) {
      sought = now + 100;
      // A quarter of a megabyte at a time costs about a millisecond. Every other time it is the low ones again: a journey
      // may begin at any moment, and the long way round takes most of a minute.
      const all = m.length - JOURNAL;
      if (near = !near) { book = seek(m, low, Math.min(low + 262144, all)); low = (low + 262144) % LOW; }
      else {
        const end = Math.min(from + 262144, all);
        book = seek(m, from, end);
        from = book || end >= Math.min(upto, all) ? 0 : end;
        if (!book && !from) {
          // Twice round and nothing better: a cartridge that is laid out differently. Then there is only the journal itself.
          if (spare && spare === last) book = spare;
          last = spare; spare = 0; upto = upto > m.length ? 4e6 : upto * 2;
        }
      }
      astray = 0;
    }
    if (!book || !written(m, book)) return null;
    astray = 0;
    const word = i => m[book + i] | m[book + i + 1] << 8;
    let living = 0, health = 0, sick = 0;
    for (let i = 0; i < 5; i++) {
      const hp = m[book + 67 + i];
      if (!hp) continue;
      living++;
      health += hp / 100;
      if (m[book + 72 + i]) sick++;
    }
    const o = beside(m, book), fate = o && { ...o, raw: m.slice(book, book + 193) };
    return { fate, trip: m[book + 90], sky: m[book + 88], month: m[book + 83], day: m[book + 84], pace: m[book + 85], news: m[book + 177] <= 60 ? [m[book + 177], word(161), m[book + 178], word(163)] : null, elapsed: word(22), miles: word(24), living, health: living ? health / living : 0, sick };
  }

  // Whoever plays the saloon's piano may want to keep time with the machine. The table of
  // its tunes lies on the cartridge, known by how long they are; which one is playing, and
  // how far it has got, in two numbers of the console's memory. Again, nothing is written.
  let shelf = 0, looked = 0, ear = 0, asked = 0, tries = 0, wrong = 0, late = .05, stood = new Map();

  function music(sizes) {
    const m = window.Module?.HEAPU8;
    if (!started || paused || failed || !m) return null;
    const four = p => (m[p] | m[p + 1] << 8 | m[p + 2] << 16 | m[p + 3] << 24) >>> 0;
    const stands = p => sizes.every((size, i) => four(p + 8 * i + 4) - four(p + 8 * i) === size);
    if (shelf && four(shelf + 4) - four(shelf) !== sizes[0]) shelf = ear = 0;
    if (!shelf) { // a megabyte at a time costs about four milliseconds
      const size = sizes[0], b = size >> 8 & 255, end = Math.min(looked + 1048576, m.length - 8 * sizes.length);
      for (let p = looked; p < end; p++) {
        if (m[p + 3] || m[p + 7] || m[p] !== m[p + 4] || (m[p + 5] - m[p + 1] & 255) !== b) continue;
        if (four(p + 4) - four(p) === size && stands(p)) { shelf = p; break; }
      }
      looked = shelf || end >= m.length - 8 * sizes.length ? 0 : end;
      return null;
    }
    const which = p => { const at = four(p), to = four(p + 4), i = sizes.findIndex((_, i) => four(shelf + 8 * i + 4) === to); return i >= 0 && at >= four(shelf + 8 * i) && at <= to ? i : -1; };
    if (ear && which(ear) < 0 && ++wrong > 30) ear = wrong = 0;
    if (!ear) { // one tune at a time, and what is found has to move
      const i = asked % sizes.length, to = four(shelf + 8 * i + 4), top = Math.min(m.length, 6e6), low = m.subarray(0, top), found = new Map();
      for (let p = low.indexOf(to & 255); p >= 0; p = low.indexOf(to & 255, p + 1)) {
        if (p < 4) continue;
        if (four(p) === to && which(p - 4) === i) found.set(p - 4, four(p - 4));
      }
      for (const [p, at] of found) if (stood.has(p) && stood.get(p) !== at) ear = p;
      if (!found.size || ++tries > 20) { asked++; tries = 0; }
      stood = found;
      return null;
    }
    const song = which(ear);
    if (song < 0) return null;
    wrong = 0;
    // A journal that has not reached its first stop yet belongs to a trip that has just begun.
    // It lies close by, and may only just have been opened.
    let trip = -1;
    if (book && written(m, book)) trip = m[book + 90];
    else for (let p = ear - 2560; p < ear + 2560; p++) if (m[p + 32] > 64 && m[p + 32] < 91 && written(m, p)) { trip = m[p + 90]; break; }
    if (speaker && speaker.context.state === 'running' && performance.now() - (music.at || 0) > 1000) { music.at = performance.now(); speaker.port.postMessage('how'); }
    return { song, at: four(ear) - four(shelf + 8 * song), size: sizes[song], trip, late };
  }

  window.game = {
    journal,
    // The open page itself, for whoever has business with it: the memory, where the journal begins, and what lies beside it.
    lend(to) { if (journal()) to(window.Module.HEAPU8, book, BESIDE); },
    music,
    // The splash controls can use Web Audio while the cartridge downloads.
    get audio() { return window.Module?._saudio_context; },
    get speaker() { return speaker; },
    wake() {
      const audio = window.Module?._saudio_context;
      if (!muted && audio && audio.state !== 'running') audio.resume().catch(() => {});
    },
    start() {
      if (failed || started || !cartridge) return;
      started = true;
      updateSound();
      let ptr;
      try {
        ptr = Module._malloc(cartridge.length);
        if (!ptr) throw new Error('Out of memory');
        Module.HEAPU8.set(cartridge, ptr);
        Module.ccall('load_file', 'number', ['string', 'string', 'number', 'number'],
          ['file', 'CascadePathFX.arduboy', ptr, cartridge.length]);
      } catch (error) {
        console.error(error);
        fail('The game would not start. Try once more.');
      } finally {
        if (ptr) Module._free(ptr);
        cartridge = null;
      }
    },
    key,
    room,
    through,
    // Switched off and on again: the same cartridge, from its first page. What was saved on it stays there.
    again() {
      if (!started || failed || !tape) return;
      for (const code of pressed) key(code, false);
      started = false;
      cartridge = tape;
      book = from = astray = shelf = looked = ear = asked = tries = wrong = 0;
      stood = new Map();
      this.start();
    },
    mute(value) {
      muted = value;
      updateSound();
    },
    pause(value) {
      if (!started || paused === value) return;
      if (value) for (const code of pressed) key(code, false);
      paused = value;
      updateSound();
      if (!paused) heldFrames.splice(0).forEach(window.requestAnimationFrame);
    }
  };

  async function download() {
    const response = await fetch('CascadePathFX.arduboy?v=1.2.0', { priority: 'low' }); // the room is built first
    if (!response.ok) throw new Error('HTTP ' + response.status);
    // GitHub sends it compressed. A cartridge hardly shrinks, so the length still
    // tells how far along we are, but only a plain file has exactly that many bytes.
    const size = Number(response.headers.get('Content-Length'));
    const plain = size && !response.headers.has('Content-Encoding');
    if (!response.body) {
      clearTimeout(watch); // Nothing will be heard until it is all there.
      return new Uint8Array(await response.arrayBuffer());
    }
    const parts = [];
    const reader = response.body.getReader();
    let offset = 0;
    while (true) {
      const { done, value } = await reader.read();
      if (done) break;
      parts.push(value);
      offset += value.length;
      wait();
      if (!failed && size) cabinet.progress(Math.min(offset / size, 1) * 0.95);
    }
    if (plain && offset !== size) throw new Error('Incomplete cartridge');
    const bytes = new Uint8Array(offset);
    offset = 0;
    for (const part of parts) {
      bytes.set(part, offset);
      offset += part.length;
    }
    return bytes;
  }

  const runtime = new Promise((resolve, reject) => {
    window.Module = {
      canvas,
      onAbort: () => fail(ready ? 'The emulator stopped. Try again from your last save.' : LOST),
      // The first Sokol frame initializes WebGL, audio and the IndexedDB mount.
      onRuntimeInitialized() {
        nextFrame(() => nextFrame(resolve));
      }
    };
    const script = document.createElement('script');
    script.src = 'vendor/ArdensPlayer.js';
    script.onerror = reject;
    document.head.append(script);
  });

  canvas.addEventListener('webglcontextlost', () => fail('The display went dark. Try again from your last save.'));
  window.addEventListener('error', () => fail(ready ? 'The emulator stopped. Try again from your last save.' : 'The emulator could not run in this browser.'));
  // The vendor loader starts the WASM download outside our Promise chain.
  window.addEventListener('unhandledrejection', () => fail(LOST));
  wait();
  // Without a worklet its place is taken by a script after all, and that asks the queue in small pieces.
  const listen = runtime.then(async () => {
    const audio = Module._saudio_context;
    if (!audio || !mouth) return Module._saudio_node;
    try {
      await audio.audioWorklet.addModule('speaker.js?v=1.2.0');
      speaker = new AudioWorkletNode(audio, 'speaker', { numberOfInputs: 0, outputChannelCount: [1] });
      speaker.port.addEventListener('message', e => { if (e.data.here >= 0) late += (e.data.here - late) * .5; }); // how long a sound waits before it is heard
      speaker.port.start();
      return speaker;
    } catch (error) {
      console.info('No worklet:', error.message);
      const node = plain.call(audio, 2048, 0, 1);
      node.onaudioprocess = event => {
        const out = event.outputBuffer.getChannelData(0);
        for (let i = 0; i < out.length; i += BLOCK) { piece.fill(0); mouth.onaudioprocess(pull); out.set(piece, i); }
      };
      return node;
    }
  });

  Promise.all([download(), listen]).then(([bytes, node]) => {
    if (failed) return;
    if (bytes[0] !== 0x50 || bytes[1] !== 0x4b) throw new Error('Invalid cartridge');
    const audio = Module._saudio_context;
    if (audio) {
      // Keep the output queue draining even while muted or paused.
      gain = audio.createGain();
      gain.gain.value = 0;
      Module._saudio_node.disconnect();
      far = audio.createGain();
      air = audio.createBiquadFilter();
      air.type = 'lowpass';
      air.Q.value = .4;
      [far.gain.value, air.frequency.value] = place;
      node.connect(gain);
      air.connect(far).connect(audio.destination);
      through(house);
      updateSound();
    }
    for (const pair of [['palette', 'default'], ['autofilter', '0'], ['intscale', '0'], ['current', 'exaggerated']]) {
      Module.ccall('setparam', 'number', ['string', 'string'], pair);
    }
    canvas.style.width = '100%';
    canvas.style.height = '100%';
    cartridge = tape = bytes;
    ready = true;
    clearTimeout(watch);
    cabinet.progress(1);
    cabinet.ready(!!audio);
  }).catch(error => {
    console.error(error);
    fail(LOST);
  });
})();

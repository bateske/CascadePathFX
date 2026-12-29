// Keep the emulator's canvas, keyboard listeners, and animation loop inside this frame.
(() => {
  'use strict';
  const cabinet = parent.cabinet;
  const canvas = document.getElementById('canvas');
  let cartridge, gain;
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
    if (gain) gain.gain.value = 0;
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
    else callback(time);
  });

  function updateSound() {
    if (gain) gain.gain.value = (muted || paused || failed) ? 0 : 3; // The emulator plays softly: .10 at most.
    const audio = Module._saudio_context;
    if (started && !paused && !muted && audio && audio.state !== 'running') {
      audio.resume().catch(() => {}); // Retry on the next input gesture.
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

  window.game = {
    // The splash controls can use Web Audio while the cartridge downloads.
    get audio() { return window.Module?._saudio_context; },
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
    const response = await fetch('CascadePathFX.arduboy?v=1.1.0');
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
  Promise.all([download(), runtime]).then(([bytes]) => {
    if (failed) return;
    if (bytes[0] !== 0x50 || bytes[1] !== 0x4b) throw new Error('Invalid cartridge');
    const audio = Module._saudio_context;
    if (audio) {
      // Keep the output queue draining even while muted or paused.
      gain = audio.createGain();
      Module._saudio_node.disconnect();
      Module._saudio_node.connect(gain).connect(audio.destination);
      updateSound();
    }
    for (const pair of [['palette', 'highcontrast'], ['autofilter', '0'], ['intscale', '0']]) {
      Module.ccall('setparam', 'number', ['string', 'string'], pair);
    }
    canvas.style.width = '100%';
    canvas.style.height = '100%';
    cartridge = bytes;
    ready = true;
    clearTimeout(watch);
    cabinet.progress(1);
    cabinet.ready(!!audio);
  }).catch(error => {
    console.error(error);
    fail(LOST);
  });
})();

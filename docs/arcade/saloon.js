// The saloon owns all input. The emulator only receives the six console keys.
(() => {
  'use strict';
  const byId = id => document.getElementById(id);
  const start = byId('start');
  const credit = byId('credit');
  const body = document.body;
  const player = () => byId('player').contentWindow.game;
  const deep = () => document.documentElement.classList.contains('deep');
  let playing = false, muted = false, failed = false, on = false;

  // The noises of the building (tools/arcade/knock.py): how many, how long each,
  // then 16 kHz samples. They use the player's audio device but not its volume,
  // so the bell still rings while the game stands still.
  const CLIPS = ['enter', 'ring', 'again', 'knock'];
  const LEVEL = { enter: .18, ring: .1, again: .1, knock: .15 }; // The game itself reaches .30.
  const clips = {};
  let voice;
  fetch('arcade/sounds.bin?v=1.1.1').then(async response => {
    if (!response.ok) return;
    const raw = await response.arrayBuffer();
    const head = new DataView(raw);
    let at = 4 + 4 * CLIPS.length;
    if (head.getUint32(0, true) !== CLIPS.length) return;
    CLIPS.forEach((name, i) => {
      const length = head.getUint32(4 + 4 * i, true);
      clips[name] = new Uint8Array(raw, at, length);
      at += length;
    });
  }).catch(() => {}); // A silent door must never keep anybody out.

  function noise(name) {
    if (muted || failed || document.hidden) return;
    const audio = player()?.audio, clip = clips[name];
    if (!audio || audio.state === 'closed' || !clip) return;
    if (audio.state !== 'running') audio.resume().catch(() => {});
    voice?.stop();
    const buffer = audio.createBuffer(1, clip.length, 16000);
    const samples = buffer.getChannelData(0);
    for (let i = 0; i < clip.length; i++) samples[i] = (clip[i] - 128) / 122 * LEVEL[name];
    voice = audio.createBufferSource();
    voice.buffer = buffer;
    voice.connect(audio.destination);
    voice.start();
  }

  // In the built saloon the machine already runs when somebody looks in from the street.
  function plug() {
    if (!deep() || on || failed) return;
    on = true;
    player().room(0);
    player().mute(muted);
    player().start();
    player().pause(document.hidden);
  }

  window.cabinet = {
    wake() { try { player()?.wake?.(); } catch {} },
    get audio() { try { return player()?.audio; } catch { return undefined; } },
    get muted() { return muted; },
    doors() { noise('enter'); }, // the built saloon says when they are pushed; the painted one opens them at once
    // How loud the game is where one stands: 1 is right in front of it.
    room(level, cutoff) { try { player()?.room?.(level, cutoff); } catch {} },
    through(make) { try { player()?.through?.(make); } catch {} },
    // The weather on the trail, for the one outside the doors.
    sky() { try { return player()?.journal?.() ?? null; } catch { return null; } },
    lend(to) { try { player()?.lend?.(to); } catch {} },
    // What the machine is playing, and how far it has come with it. The one who asks knows the length of every song.
    music(sizes) { try { return player()?.music?.(sizes) ?? null; } catch { return null; } },
    // The built saloon has a piano, and says here which keys it would like: (event, down) => taken
    piano: null,
    notebook: null,
    progress(fraction) {
      if (failed) return;
      window.road?.part('game', fraction * .9);
      const percent = Math.round(fraction * 100) + '%';
      start.style.setProperty('--loaded', percent);
      start.firstElementChild.textContent = 'Hitching the oxen ' + percent;
    },
    ready(hasAudio) {
      if (failed) return;
      if (!hasAudio) {
        const sound = byId('sound');
        sound.disabled = true;
        sound.classList.add('active');
        sound.title = 'Sound unavailable in this browser';
        sound.setAttribute('aria-label', sound.title);
      }
      // Ready means that a press on the doors opens them. Until the company is over the edge it would only hurry them along.
      const ready = () => failed || body.classList.add('ready');
      if (window.road?.on) window.road.up.then(ready); else ready();
      start.firstElementChild.textContent = 'Press start';
      start.disabled = false;
      plug();
      window.road?.part('game', 1);
    },
    error(message) {
      voice?.stop();
      window.road?.end(); // Whatever is wrong has to be read.
      failed = true;
      playing = false;
      body.classList.remove('ready', 'playing');
      body.classList.add('failed');
      if (byId('guide')?.open) byId('guide').close();
      byId('splash').inert = false;
      if (byId('machine')) byId('machine').inert = true;
      credit.textContent = message;
      start.firstElementChild.textContent = 'Try again';
      start.disabled = false;
    }
  };

  document.addEventListener('DOMContentLoaded', () => {
    const guide = byId('guide');
    const sound = byId('sound');
    const full = byId('full');
    const stick = byId('stick');
    const bell = byId('pause');
    const actions = { KeyZ: byId('buttonA'), KeyX: byId('buttonB') };
    const bindings = {
      ArrowLeft: 'ArrowLeft', ArrowRight: 'ArrowRight', ArrowUp: 'ArrowUp', ArrowDown: 'ArrowDown',
      KeyA: 'KeyZ', KeyZ: 'KeyZ', KeyB: 'KeyX', KeyX: 'KeyX'
    };
    // The letter on the key counts, wherever a keyboard has it: Z is somewhere else
    // in Berlin than in Boston. Scripts without these letters go by position.
    const named = e => /^[a-z]$/i.test(e.key) ? 'Key' + e.key.toUpperCase() : e.code || e.key;
    let down = false; // Somebody has had too much, and nothing they press does anything.
    const active = () => playing && !down && !guide.open && !document.hidden;
    const press = new Map();
    const timers = new Map();
    let drag = null, home = null, struck = 0;

    // Unpack the machine before anybody opens the doors, so it stands there at once.
    if (!document.documentElement.classList.contains('deep')) document.querySelector('.cabinet').decode?.().catch(() => {});

    // A frame that comes back empty cannot say so itself.
    window.addEventListener('load', () => {
      let there = false;
      try { there = !!player(); } catch {} // The browser's own error page is off limits.
      if (!there && !failed) window.cabinet.error('The machine did not arrive. Check your connection and try again.');
    });

    function tilt(x, y) {
      stick.style.setProperty('--x', x);
      stick.style.setProperty('--y', y);
    }

    // One finger can aim while another taps A. A keyboard and a touch can
    // hold the same key without either one releasing the other's press.
    function update(source, codes) {
      if (!active()) return;
      const old = new Set([...press.values()].flat());
      if (codes.length) press.set(source, codes);
      else press.delete(source);
      const held = new Set([...press.values()].flat());
      for (const code of new Set([...old, ...held])) {
        if (old.has(code) === held.has(code)) continue;
        const down = held.has(code);
        const pending = timers.get(code);
        if (pending) clearTimeout(pending.timer);
        if (down) {
          player().key(code, true);
          timers.set(code, { time: performance.now() });
        } else {
          // Keep even a very short tap visible for at least one game tick.
          const delay = 43 - (performance.now() - pending.time);
          pending.timer = setTimeout(() => {
            player().key(code, false);
            actions[code]?.classList.remove('held');
            timers.delete(code);
          }, Math.max(0, delay));
        }
        if (down) actions[code]?.classList.add('held');
      }
      tilt(+held.has('ArrowRight') - held.has('ArrowLeft'), +held.has('ArrowDown') - held.has('ArrowUp'));
    }

    function resetInputs() {
      for (const [code, pending] of timers) {
        clearTimeout(pending.timer);
        player().key(code, false);
        actions[code]?.classList.remove('held');
      }
      timers.clear();
      press.clear();
      drag = null;
      tilt(0, 0);
    }

    function syncPause() {
      if (document.hidden) voice?.stop();
      if (!playing) {
        if (on) player().pause(document.hidden || down);
        return;
      }
      if (!active()) resetInputs();
      player().start(); // Does nothing if it runs already.
      player().pause(!active());
    }

    function ring(name) {
      if (!playing) return noise('knock');
      noise(name);
      bell.classList.add('held');
      clearTimeout(struck);
      struck = setTimeout(() => bell.classList.remove('held'), 260);
    }

    // Five beers (saloon/stupor.js): over they go, the machine is switched off and on, and they wake up outside.
    Object.assign(window.cabinet, {
      fall() {
        down = true;
        resetInputs();
        setExpanded(false);
      },
      night() {
        playing = false;
        body.classList.remove('playing');
        byId('machine').inert = true;
        document.activeElement?.blur();
        player().again();
        player().pause(true);
      },
      morning() {
        down = false;
        byId('splash').inert = false;
        syncPause();
      }
    });

    function showGuide() {
      if (down) return;
      const book = window.cabinet.notebook; // The one that lies in the room, where there is a room.
      guide.classList.toggle('bound', !!book);
      book?.show();
      byId('guideTitle').textContent = playing ? 'Paused' : 'How to play';
      byId('back').textContent = book ? 'Back to the ' + (playing ? 'game' : 'street') : playing ? 'Resume' : 'Back';
      byId('lead').hidden = playing;
      guide.showModal();
      if (book) guide.focus(); // The space bar turns a page here and does not press Close.
      guide.querySelector('.bill').scrollTop = 0;
      syncPause();
      ring('ring');
    }

    function label(button, enabled, text, key) {
      button.classList.toggle('active', enabled);
      button.title = text + ' (' + key + ')';
      button.setAttribute('aria-label', text);
    }

    function setExpanded(value) {
      if (value === body.classList.contains('expanded')) return;
      body.classList.toggle('expanded', value);
      label(full, value, value ? 'Step back' : 'Fill the view', 'F');
      noise('knock');
    }

    // The game fills the view, inside the window as it is: F, the frame in the corner, or two
    // quick clicks on the picture. There a click anywhere leads back.
    // Not in the lifelike saloon while the window stands upright: the machine fills it there already. Whoever turns the phone is led back.
    const upright = () => deep() && innerWidth < innerHeight;
    function closer(on = !body.classList.contains('expanded')) {
      if (playing && !down && !(on && upright())) setExpanded(on);
    }
    window.addEventListener('resize', () => { if (upright()) setExpanded(false); });
    full.addEventListener('click', () => closer());
    window.cabinet.closer = closer; // The room knows what has been clicked on (saloon/main.js). The painted one only has this:
    window.addEventListener('dblclick', event => {
      const r = document.querySelector('.screen').getBoundingClientRect(); // The deck lies over it, so it is the place that counts.
      const on = event.clientX > r.left && event.clientX < r.right && event.clientY > r.top && event.clientY < r.bottom;
      if (!deep() && on && !event.target.closest('a, button, dialog, #stick')) closer(true);
    });
    window.addEventListener('click', event => {
      if (!deep() && event.detail === 1 && body.classList.contains('expanded') && !event.target.closest('a, button, dialog, #stick')) closer(false);
    });

    start.addEventListener('click', () => {
      if (failed) return location.reload();
      if (playing || down) return;
      player().mute(muted);
      player().wake(); // Browsers allow sound only from inside the click itself.
      if (!deep()) player().room(1);
      playing = true;
      byId('splash').inert = true;
      byId('machine').inert = false;
      body.classList.add('playing');
      if (!deep()) noise('enter');
      // Unpacking the cartridge holds everything up for a moment. Let the doors
      // start moving first: they swing on without it.
      const boot = () => { if (!failed) player().start(); };
      if (document.hidden) boot();
      else requestAnimationFrame(() => requestAnimationFrame(boot));
    });
    // Who asked to begin inside (?at=inside) stands at the machine and sees no door to click:
    // the first click or key anywhere is the way in.
    if (new URLSearchParams(location.search).get('at') === 'inside') {
      window.addEventListener('click', event => {
        if (!playing && !down && body.classList.contains('ready') && !event.target.closest('a, button, dialog')) start.click();
      });
      window.addEventListener('keydown', event => {
        if (playing || down || event.repeat || guide.open || !body.classList.contains('ready') || event.target.closest?.('a, button')) return;
        if (['Enter', 'Space', 'KeyZ', 'KeyX'].includes(event.code) || event.code.startsWith('Arrow')) start.click();
      });
    }
    sound.addEventListener('click', () => {
      muted = !muted;
      if (playing || on) player().mute(muted);
      if (muted) voice?.stop();
      else noise('knock');
      label(sound, muted, muted ? 'Turn sound on' : 'Mute sound', 'M');
    });
    // The first touch of anything lets the street and the far machine be heard.
    for (const type of ['pointerdown', 'touchend', 'keydown']) {
      window.addEventListener(type, () => { if (on && !failed) player().wake(); }, { capture: true, passive: true });
    }
    bell.addEventListener('click', showGuide);
    // While a thumb holds the stick, or has just left it, a browser may not make a click
    // of another finger's tap. So the bell listens to the finger itself.
    bell.addEventListener('touchend', event => {
      if (!active()) return;
      event.preventDefault(); // Or the click would follow and land on the sheet.
      showGuide();
    });
    byId('help').addEventListener('click', showGuide);
    // A busy browser says 'close' a second late, so the notebook hears it from the hand.
    byId('back').addEventListener('click', () => { guide.close(); window.cabinet.notebook?.hide(); });
    guide.addEventListener('close', () => {
      if (guide.open) return; // It was opened again before the browser got round to saying so.
      window.cabinet.notebook?.hide();
      syncPause();
      if (!guide.classList.contains('bound')) ring('again');
      if (!playing) start.focus(); // Enter walks in now. It would open the sheet again.
    });
    // A click beside the sheet puts it away.
    guide.addEventListener('click', e => {
      const r = guide.getBoundingClientRect();
      if (e.target === guide && (e.clientX < r.left || e.clientX > r.right || e.clientY < r.top || e.clientY > r.bottom)) guide.close();
    });

    // Taps round the stick push it that way. A finger put on the knob takes hold
    // of it: nothing moves until it is dragged, and from where the finger landed.
    function moveStick(event) {
      if (event.pointerId !== drag) return;
      const r = stick.getBoundingClientRect();
      const x = (event.clientX-r.left)/r.width - home[0];
      const y = (event.clientY-r.top)/r.height - home[1];
      const codes = [];
      if (Math.hypot(x, y) > .10) {
        if (Math.abs(x) > Math.abs(y)*.414) codes.push(x > 0 ? 'ArrowRight' : 'ArrowLeft');
        if (Math.abs(y) > Math.abs(x)*.414) codes.push(y > 0 ? 'ArrowDown' : 'ArrowUp');
      }
      update('joystick', codes);
    }
    stick.addEventListener('pointerdown', event => {
      if (!active() || drag !== null || event.button !== 0) return;
      event.preventDefault();
      const r = stick.getBoundingClientRect();
      const x = (event.clientX-r.left)/r.width, y = (event.clientY-r.top)/r.height;
      // Where the stick is only a wide place for a thumb, it stands wherever the thumb comes down.
      const free = getComputedStyle(stick).getPropertyValue('--free').trim() === '1';
      home = free || Math.abs(x-.5) < .17 && y > .12 && y < .62 ? [x, y] : [.5, .45];
      drag = event.pointerId;
      stick.setPointerCapture(drag);
      moveStick(event);
    });
    stick.addEventListener('pointermove', moveStick);
    stick.addEventListener('lostpointercapture', event => {
      if (event.pointerId !== drag) return;
      drag = null;
      update('joystick', []);
    });
    byId('machine').addEventListener('contextmenu', e => e.preventDefault());
    for (const [code, button] of Object.entries(actions)) {
      button.addEventListener('pointerdown', event => {
        if (event.button !== 0 || !active()) return;
        event.preventDefault();
        button.setPointerCapture(event.pointerId);
        update(event.pointerId, [code]);
      });
      button.addEventListener('lostpointercapture', event => update(event.pointerId, []));
      button.addEventListener('click', event => {
        if (event.detail !== 0 || !active()) return;
        update('keyboard-' + code, [code]);
        update('keyboard-' + code, []);
      });
    }
    // Safari zooms with two fingers whatever the page says. Two thumbs are not a pinch.
    document.addEventListener('gesturestart', e => e.preventDefault());

    window.addEventListener('keydown', e => {
      if (e.ctrlKey || e.altKey || e.metaKey || window.road?.on) return;
      const name = named(e);
      if (guide.open) {
        if ((name === 'KeyP' || name === 'KeyH') && !e.repeat) guide.close();
        return;
      }
      const code = bindings[name];
      // The row under the numbers is the piano's white keys, the numbers are its black ones. What works the game comes first.
      if (playing && !code && !['KeyM', 'KeyF', 'KeyH'].includes(name) && window.cabinet.piano?.(e, true)) {
        e.preventDefault();
        return;
      }
      if (playing && code) {
        e.preventDefault();
        if (!e.repeat) update(e.code || e.key, [code]);
      } else if (!e.repeat) {
        if (name === 'KeyM') sound.click();
        if (name === 'KeyF') full.click();
        if (name === 'KeyH' || (playing && name === 'KeyP')) showGuide();
        if (name === 'Escape') setExpanded(false);
        if (!playing && (code === 'KeyZ' ||
            ((name.endsWith('Enter') || name === 'Space') && !e.target.closest('button, a')))) {
          e.preventDefault();
          start.click();
        }
      }
    });
    window.addEventListener('keyup', e => {
      const source = e.code || e.key;
      window.cabinet.piano?.(e, false);
      if (press.has(source)) update(source, []);
    });
    window.addEventListener('blur', resetInputs);
    document.addEventListener('visibilitychange', syncPause);
  });
})();

// The machine's loudspeaker. It runs beside the page, so a busy picture cannot make it stutter: what the emulator
// has computed waits here in a queue of about a twentieth of a second. If the queue ever runs dry the sound sinks
// away and comes back once there is something in hand again, instead of tearing. It plays a hair faster or slower
// than written to keep the queue as long as it should be: half a percent, which nobody can hear.
registerProcessor('speaker', class extends AudioWorkletProcessor {
  constructor() {
    super();
    const s = this.size = 32768; this.ring = new Float32Array(s); this.w = this.r = 0; // written and read since the beginning
    this.least = .050 * sampleRate; this.most = .160 * sampleRate; this.goal = this.least; this.has = 0; this.on = false; this.g = 0; this.x = this.y = 0; this.dry = 0; this.skipped = 0;
    this.port.onmessage = ({data}) => {
      if (data === 'how') return this.port.postMessage({dry: this.dry, skipped: this.skipped, goal: this.goal / sampleRate, here: (this.w - this.r) / sampleRate});
      for (const v of data) { this.y = v - this.x + .9978 * this.y; this.x = v; this.ring[this.w++ & s - 1] = this.y; } // whatever stands still makes no sound, only a click at both ends
      if (this.w - this.r > this.goal + .20 * sampleRate) { this.skip = true; }
    };
  }
  process(_, [out]) {
    const d = out[0], s = this.size - 1, q = this.ring, near = 256;
    for (let i = 0; i < d.length; i++) {
      let have = this.w - this.r;
      if (!this.on) { if (have < this.goal) { d[i] = 0; continue; } this.on = true; this.has = have; }
      this.has += (have - this.has) * .0002;
      const want = this.skip ? 0 : Math.min(1, Math.max(0, have - 3) / near); this.g += Math.max(-1 / near, Math.min(1 / 400, want - this.g));
      if (this.skip && this.g <= 0) { this.r = this.w - this.goal; this.skip = false; this.skipped++; have = this.goal; this.has = have; } // far behind: on to what is new, in the dark
      const j = Math.floor(this.r), f = this.r - j; d[i] = (q[j & s] * (1 - f) + q[j + 1 & s] * f) * this.g;
      this.r += 1 + Math.max(-1, Math.min(1, (this.has - this.goal) / this.goal)) * .005;
      if (this.w - this.r < 3) { this.on = false; this.g = 0; this.dry++; this.goal = Math.min(this.most, this.goal * 1.35); }
    }
    this.goal = Math.max(this.least, this.goal - d.length * .004); // a calm minute brings it back
    for (let c = 1; c < out.length; c++) out[c].set(d); return true;
  }
});

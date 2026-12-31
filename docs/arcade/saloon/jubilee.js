// Oregon. Whoever gets a wagon there has the sun out over the saloon before the page is read, and the house behind them on its feet:
// a little if one is left to tell of it, and all there is if all five are. Then the piano sits in with the song. If nobody was lost
// a beer comes down the bar, and a moment later the mail does. And the five of them stay in a good mood for as long as anybody is there.
import {Trip, read, home, invent} from './trip.js';
import {Duet} from './duet.js';
import {applaud} from './applause.js';

const PIANO = 2.6, BEER = 3.4, MAIL = 4.6; // seconds after they have come

export class Jubilee {
  // free: whether somebody stands at the machine and nothing is in the way of the room
  constructor({encore, hands, sound, trail, free}) { Object.assign(this, {encore, hands, sound, trail, free}); this.trip = new Trip(); this.t = -1; this.now = null; this.story = null; this.duet = null; }
  // j: what the journal says, or nothing
  get cards() { return this.encore.cards; }
  step(dt, j) {
    if (!this.duet && this.encore.band) this.duet = new Duet(this.encore.band, this.hands, this.sound);
    const now = read(j); this.road = !!now && now.page > 3 && now.page < 27 && now.page !== 20; if (now && !this.play) {
      const at_home = home(now); if (now.page < 27 && now.page > 3) this.trip.step(now);
      if (at_home && this.t < 0 && this.trip.r && !this.trip.r.won) { this.trip.r.won = true; this.trip.keep(); this.start(this.trip.told(now)); }
      if (!at_home && this.t >= 0) this.over(); // the book is closed
    }
    if (this.wish && this.free()) { this.wait = (this.wait ?? 3) - dt; if (this.wait < 0) { const w = this.wish; this.wish = null; this.rehearse(...w); } }
    this.duet?.step(dt, this.free()); if (this.t < 0) return; const was = this.t, t = this.t += dt, past = x => was < x && t >= x;
    this.merry(dt); if (past(.5)) this.cards?.fetch().catch(() => {}); /* ink and paper, before the card is wanted */ if (past(PIANO)) this.duet?.begin(.8);
    if (this.beer && was < BEER + 60 && t >= BEER && !this.poured && this.free()) { this.poured = true; if (this.living === 5) this.beer.serve(this.story.dollars); }
    if (this.cards && t >= MAIL && !this.posted && this.free() && !this.beer?.held) { this.posted = true; this.cards.arrive(this.story); }
    if (this.play && t > this.play) { this.play = 0; this.over(); }
  }
  // They have gone back to their cards, but every now and then it gets the better of somebody. None of the small noises: a shout, a laugh, a whoop,
  // and once in a while another who answers it. Never the same one twice running, and nobody while somebody has a glass at their mouth
  merry(dt) {
    if (this.t < 9 || !this.free() || (this.next = (this.next ?? 3) - dt) > 0) return; const R = Math.random, others = [0, 1, 2, 3, 4].filter(w => w !== this.who), who = this.who = others[Math.floor(R() * 4)], how = R() < .45 ? 1 : R() < .55 ? 2 : 3; this.sound.please(who, how, 0); this.next = 6 + R() * 13 + (R() < .2 ? 10 : 0);
    if (R() < .30) this.sound.please((who + 1 + Math.floor(R() * 4)) % 5, R() < .6 ? 1 : 2, .7 + R() * .8); if (R() < .35) for (let i = 0, n = 1 + Math.floor(R() * 2); i < n; i++) this.sound.knock?.(.030, 210 + R() * 60, .1 + i * .16, this.sound.folk?.seats[who]); /* a card that wins is not laid down, it is slapped */
  }
  // it is over for tonight, and nobody remembers
  forget() { if (this.t >= 0) this.over(); this.play = 0; this.wish = this.story = null; this.poured = this.posted = false; this.next = undefined; this.trail.leave(); }
  start(story) { this.story = story; this.t = 0; this.poured = this.posted = false; this.living = story.health.filter(h => h > 0).length; this.trail.arrived(); applaud(this.sound, this.living).catch(() => {}); }
  over() { this.t = -1; this.duet?.end(); this.trail.home = false; if (this.story && !this.posted && this.cards) { this.posted = true; this.cards.arrive(this.story); } }
  // Only to be looked at: ?try=oregon, with &left=1..5 for how many came through and &purse= for what they had in the end
  rehearse(living = 5, dollars = 400) { this.play = 1800; this.start(invent(Math.max(1, Math.min(5, living)), dollars)); }
}

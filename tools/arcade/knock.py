"""The noises of the building itself: two doors, a pair of boots, the bell and a knock.

    python tools/arcade/knock.py                  write docs/arcade/sounds.bin
    python tools/arcade/knock.py build/knocks     the same, and WAV files to listen to

They come from the same bench as the sounds in the game (tools/sounds.py and
tools/foley/stage.py), so nothing is recorded. The page plays them at 16 kHz,
8 bits, one voice, quietly: LEVEL in saloon.js sets how loud each may get.

sounds.bin is a list of 32-bit numbers, little end first: how many sounds, then
how many samples each has. The samples follow, 128 is silence. The order is the
order of CLIPS here and in saloon.js.
"""
import sys
import wave
from pathlib import Path

import numpy as np
from scipy import signal

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/'tools/foley'))
from stage import SR, band, creaking, join, noise, span, struck, swell, timber

RATE = 16000


def spur(r):
    """A loose rowel on a boot."""
    return join(*((at, struck(.10, [(4180, .016, 1.), (5630, .012, .8), (6900, .008, .5)], .1, r), g) for at, g in ((0, 1.), (.031, .55), (.052, .7))))


def boot(r, weight=1.):
    """Heel, then sole, on a hollow floor."""
    heel = timber(r, 1.15, 1.1)
    sole = timber(r, .85, .5)[:round(.10*SR)]+.5*band(noise(r, .10), 500, 2600)*swell(.10, .004, .016)
    return join((0, heel, weight), (.085, sole, .45*weight), (.02, spur(r), .13))


def enter(r):
    """A hand against two dry doors, and three steps in."""
    left = creaking(r, .50, 40, 118, (900, 1610, 2650))
    right = creaking(r, .44, 52, 96, (1120, 1930, 3080))
    clap = timber(r, .75, .8)
    return join((0, timber(r, .9, .6), .55), (.02, left, .62), (.06, right, .45),
                (.36, boot(r), .85), (.68, boot(r), 1.), (.55, clap, .22), (.80, clap, .14), (.99, boot(r), .75))


def ding(r, seconds):
    """A brass bell on a counter, hit from above."""
    y = struck(seconds, [(2093, .30, 1.), (2099, .24, .3), (4395, .13, .5), (5870, .07, .30), (7240, .035, .18)], .12, r)
    return y+.35*np.pad(struck(.03, [(1250, .004, 1.), (2900, .003, .6)], .3, r), (0, len(y)-round(.03*SR)))


def ring(r):
    """Stop the game."""
    return ding(r, .90)


def again(r):
    """Go on: the same bell, twice. The second blow stops the first."""
    first = ding(r, .15)
    first[-round(.012*SR):] *= np.linspace(1, 0, round(.012*SR))
    return join((0, first, .8), (.15, ding(r, .62), 1.))


def knock(r):
    """Knuckles on a pine board."""
    return join((0, timber(r, .62, .8), 1.), (.002, struck(.03, [(1480, .004, 1.)], .3, r), .3))


CLIPS = {'enter': enter, 'ring': ring, 'again': again, 'knock': knock}


def master(y):
    """32 kHz floats to 8 bits at 16 kHz, no thump below what small speakers play, no clicks."""
    y = signal.sosfilt(signal.butter(2, 130, 'high', fs=SR, output='sos'), y)
    y = signal.resample_poly(y, RATE, SR)
    loud = np.nonzero(np.abs(y) > np.abs(y).max()*.004)[0]
    y = y[:loud[-1]+1]
    y[:8] *= np.linspace(0, 1, 8)
    n = min(320, len(y)//4)
    y[-n:] *= np.linspace(1, 0, n)**2
    return np.rint(128+122*y/np.abs(y).max()).astype(np.uint8)


def main():
    made = {k: master(np.asarray(f(np.random.default_rng(1848+i)))) for i, (k, f) in enumerate(CLIPS.items())}
    out = ROOT/'docs/arcade/sounds.bin'
    head = np.array([len(made)]+[len(v) for v in made.values()], '<u4').tobytes()
    out.write_bytes(head+b''.join(v.tobytes() for v in made.values()))
    for k, v in made.items():
        print(f'{k:6} {len(v)/RATE:5.2f} s')
        if len(sys.argv) > 1:
            dest = Path(sys.argv[1])
            dest.mkdir(parents=True, exist_ok=True)
            with wave.open(str(dest/f'{k}.wav'), 'wb') as w:
                w.setparams((1, 1, RATE, 0, 'NONE', ''))
                w.writeframes(v.tobytes())
    print(out, out.stat().st_size, 'bytes')


if __name__ == '__main__':
    main()

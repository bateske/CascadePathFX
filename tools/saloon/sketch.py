"""Draw after the films, with the pen of the wanted poster.

The studio (tools/studio) still has every set standing. This has one of them lit once more, large, and then
goes over it by hand: round the edges first, a little unsteadily and lifting the pen now and then, and after
that strokes side by side wherever it was dark, close together in small things and far apart in a wide sky.

    python tools/saloon/sketch.py westbound 2 40 out.png [width]      shot 2, frame 40
    python tools/saloon/sketch.py side-prairie 0 200 out.png          a strip by its name
"""
import sys
from pathlib import Path

import cv2
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]/'studio'))
R = np.random.default_rng(1848)
STAGES = {}


def pose(name, shot, frame):
    """The lit set: 0 dark to 1 light, eight samples to every dot of the display."""
    import studio
    path = next((p for d in ('films', 'loops', 'sprites') for p in sorted((studio.FILMS.parent/d).glob('*.glsl')) if any(o.get('name') == name for _, o in studio.script(p)) or d == 'films' and name in p.stem), None)
    if path is None:
        sys.exit(f'nothing is called {name}')
    stage = STAGES.get(path) or studio.Stage(path); STAGES[path] = stage; shots = studio.script(path)
    if path.parent.name != 'films':
        shot = next(k for k, (_, o) in enumerate(shots) if o.get('name') == name)
    sec, o = shots[shot]; fps = o.get('fps', studio.FPS); w, h = map(int, o.get('size', (128, 64))); stage.load(w, h); t = frame/fps
    stage.film.draw(stage.program, RES=(w*stage.ss, h*stage.ss), FRAME=frame, T=t, U=t/sec, SEC=sec, FILM=sum(s for s, _ in shots[:shot]) + t, SHOT=shot, GAIN=o.get('gain', 1.), LIFT=o.get('lift', 0.), ARG=int(o.get('arg', 0)))
    a = stage.film.read(); return np.clip(a[..., 0], 0, 1).astype(np.float32)


def shake(n, reach, size):
    k = np.hanning(reach*2 + 3)[1:-1]; k /= np.sqrt((k**2).sum()); return np.convolve(R.normal(0, size, n + len(k) - 1), k, 'valid')[:n]


def stroke(ink, q, wide, wobble=1.2, blot=.25):
    """One stroke of the pen through these points. It trembles, and presses unevenly."""
    q = np.asarray(q, float); n = len(q)
    if n < 2:
        return
    q = q + np.stack([shake(n, 6, wobble), shake(n, 6, wobble)], -1); end = np.minimum(np.arange(n), np.arange(n)[::-1]); press = np.clip(1 + shake(n, 9, .16), .6, 1.5)*np.clip(.55 + end/5, 0, 1); p = np.round(q*16).astype(int)
    for a, b, t in zip(p, p[1:], press):
        cv2.line(ink, (int(a[0]), int(a[1])), (int(b[0]), int(b[1])), 255, max(1, int(round(wide*t))), cv2.LINE_AA, 4)
    if R.random() < blot:
        cv2.circle(ink, (int(p[0][0]), int(p[0][1])), int(wide*.62*16), 255, -1, cv2.LINE_AA, 4)


def even(p, step=7.):
    """The same line with its points as far apart as a hand moves between two trembles."""
    d = np.hypot(*np.diff(p, axis=0).T); s = np.r_[0, np.cumsum(d)]
    if s[-1] < step:
        return p[[0, -1]].astype(float)
    t = np.linspace(0, s[-1], max(2, int(s[-1]/step) + 1)); return np.stack([np.interp(t, s, p[:, i]) for i in (0, 1)], -1)


def outline(ink, dark, wide=5., least=60, wobble=1.3):
    """Round every shape, in strokes no longer than a wrist can make."""
    for c in cv2.findContours(dark.astype(np.uint8), cv2.RETR_LIST, cv2.CHAIN_APPROX_NONE)[0]:
        c = c[:, 0].astype(float)
        if len(c) < least:
            continue
        k = 5; c = np.stack([np.convolve(np.r_[c[-k:, i], c[:, i], c[:k, i]], np.ones(2*k + 1)/(2*k + 1), 'valid') for i in (0, 1)], -1); c = np.vstack([c, c[:1]]); h, w = dark.shape; at = (c[:, 0] < 4) | (c[:, 0] > w - 5) | (c[:, 1] < 4) | (c[:, 1] > h - 5) # not round the edge of the picture itself
        run, i = [], 0
        while i < len(c):
            j = i
            while j < len(c) and at[j] == at[i]:
                j += 1
            if not at[i]:
                run.append((i, j))
            i = j
        for i, j in run:
            q = even(c[i:j]); k = 0
            while k < len(q) - 1:
                n = int(R.uniform(22, 70)); a, b = max(0, k - int(R.integers(0, 3))), min(len(q), k + n + 1); stroke(ink, q[a:b], wide, wobble); k += n


def hatch(ink, area, angle, gap, wide, miss=.03, wobble=.9, loose=5.):
    """Strokes side by side over an area, some a little too long, some forgotten."""
    h, w = area.shape; c, s = np.cos(angle), np.sin(angle); far = np.hypot(h, w)/2; mid = np.array([w/2, h/2]); t = np.arange(-far, far, 6.)
    for d in np.arange(-far, far, gap):
        a = angle + R.normal(0, .025); u, v = np.array([np.cos(a), np.sin(a)]), np.array([-s, c])*(d + R.normal(0, gap*.16)); p = mid + v + t[:, None]*u; x, y = p[:, 0].astype(int), p[:, 1].astype(int); ok = (x >= 0) & (x < w) & (y >= 0) & (y < h); on = np.zeros(len(t), bool); on[ok] = area[y[ok], x[ok]]; e = np.flatnonzero(np.diff(np.r_[0, on.astype(int), 0]))
        for i, j in zip(e[::2], e[1::2]):
            if j - i < 2 or R.random() < miss:
                continue
            q = p[i:j].copy(); q[0] -= u*R.uniform(-.5, 1)*loose*.5; q[-1] += u*R.uniform(-.5, 1)*loose*.5; cuts = [0, len(q)] if len(q) < 45 or R.random() < .3 else [0, int(len(q)*R.uniform(.3, .7)), len(q)]
            for m, n in zip(cuts, cuts[1:]):
                stroke(ink, q[m:n], wide, wobble, .05)


def draw(tone, width, wide=4.6, sky=15., close=7.6, slant=-.95, invert=False, soft=2.2, vignette=.0, least=70):
    """A set gone over by hand. Returns ink, 0 none to 255 black, twice as large as it will be looked at."""
    if invert:
        tone = 1 - tone
    h = int(round(tone.shape[0]*width/tone.shape[1])); a = cv2.GaussianBlur(cv2.resize(tone, (width, h), interpolation=cv2.INTER_AREA), (0, 0), soft); dark = a < .5; n, names, st, _ = cv2.connectedComponentsWithStats((~dark).astype(np.uint8)); ink = np.zeros((h, width), np.uint8)
    d = cv2.distanceTransform(dark.astype(np.uint8), cv2.DIST_L2, 5); wide_ = 33*width/1100; broad = cv2.dilate((d > wide_).astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (int(wide_*2.3) | 1,)*2)).astype(bool) & dark; small = dark & ~broad
    hatch(ink, broad, slant, sky, wide*.72, .04); hatch(ink, broad & (d < wide_*1.4), slant, sky*.9, wide*.7, .3); hatch(ink, small, slant, close, wide*.95, .02); hatch(ink, small, slant + 1.15, close*1.5, wide*.8, .1); outline(ink, dark, wide*1.12, least); return ink


if __name__ == '__main__':
    name, shot, frame, out, *rest = sys.argv[1:]; ink = draw(pose(name, int(shot), int(frame)), int(rest[0]) if rest else 1400); cv2.imwrite(out, 255 - ink)

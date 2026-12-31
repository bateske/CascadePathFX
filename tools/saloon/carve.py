"""What people have cut into the machine while they waited for their turn: python tools/saloon/carve.py

A knife does not go round corners, so every letter is a few straight cuts, each of them gone over more than once,
deep where the blade went in and thin where it slipped out. This is the sloping deck seen from over it, the back edge
on top, and what is in it is small and stands in one row below the handles. Red is how deep, green how freshly
torn, and blue the same cuts in something that does not splinter: the machine is not always made of wood.
Writes docs/arcade/saloon/tex/carve.webp; glsl.js knows the measures (CARVE).
"""
import pathlib
import numpy as np
from PIL import Image

OUT = pathlib.Path(__file__).resolve().parents[2] / 'docs/arcade/saloon/tex/carve.webp'
W, H, K = 2048, 688, 2170  # points a metre
DECK = (.940, .315)
rng = np.random.default_rng(1848)
deep, torn, clean = (np.zeros((H, W), np.float32) for _ in range(3))


def noise(n, step):
    """A line of chance, smooth over `step` points."""
    a = rng.normal(size=n // step + 4)
    x = np.arange(n) / step
    i = x.astype(int)
    f = x - i
    f = f * f * (3 - 2 * f)
    return a[i] * (1 - f) + a[i + 1] * f


def cut(p, q, wide, much, grain, top, bottom, meant=True):
    """One pull of the knife from p to q, in points. grain: the way the wood runs."""
    p, q = np.array(p, float), np.array(q, float)
    d = q - p
    l = np.hypot(*d)
    d /= l
    n = np.array([-d[1], d[0]])
    m = int(wide * 4 + 14)
    x0, x1 = int(max(0, min(p[0], q[0]) - m)), int(min(W, max(p[0], q[0]) + m))
    y0, y1 = int(max(top, min(p[1], q[1]) - m)), int(min(bottom, max(p[1], q[1]) + m))
    if x1 <= x0 or y1 <= y0:
        return
    y, x = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    s = (x - p[0]) * d[0] + (y - p[1]) * d[1]
    t = np.clip(s / l, 0, 1)
    k = np.clip(s, 0, l).astype(int)
    size = int(l) + 8
    across = abs(d @ np.array([-grain[1], grain[0]]))  # against the grain it tears
    sway = noise(size, 34) * wide * .10
    rough = noise(size, 3) * wide * (.05 + .13 * across)
    skip = 1 + noise(size, 11) * .10
    blade = np.minimum(1, (s + wide * .8) / (wide * 1.6)) * np.clip((1.02 - t) / .24, .12, 1) ** .8  # goes in at once, comes out slowly
    side = (x - p[0]) * n[0] + (y - p[1]) * n[1] - sway[k]
    end = np.maximum(np.maximum(-s, s - l), 0)
    w = np.maximum(wide * np.clip(blade, 0, 1) + rough[k], .8)
    r = np.hypot(side, end * 1.4) / w
    lop = np.where(side > 0, .80, 1.18)  # a blade is never held upright
    v = np.clip(1 - r * lop, 0, 1) * much * np.clip(blade, 0, 1) * skip[k]
    box = np.s_[y0:y1, x0:x1]
    deep[box] = np.maximum(deep[box], v)
    pure = np.hypot((x - p[0]) * n[0] + (y - p[1]) * n[1], end * 1.4) / np.maximum(wide * np.clip(blade, 0, 1), .8)
    if meant:
        clean[box] = np.maximum(clean[box], np.clip(1 - pure, 0, 1) * much * np.clip(blade, 0, 1))
    lip = np.exp(-((r * lop - 1.12) / .26) ** 2) * (noise(size, 5)[k] > .1 - .7 * across) * np.clip(blade, 0, 1) * much
    torn[box] = np.maximum(torn[box], lip.astype(np.float32))
    for _ in range(int(l / 26 * across)):  # and splinters come away along the grain
        a = rng.uniform(0, l)
        c = p + d * a + n * rng.choice([-1, 1]) * wide * .8
        g = np.array(grain, float) * rng.choice([-1, 1])
        far = rng.uniform(.8, 3.0) * wide
        u = (x - c[0]) * g[0] + (y - c[1]) * g[1]
        o = np.abs(-(x - c[0]) * g[1] + (y - c[1]) * g[0])
        chip = np.clip(1 - o / (wide * .30 * np.clip(1 - u / far, 0, 1) + 1e-3), 0, 1) * (u > -wide * .5) * (u < far)
        deep[box] = np.maximum(deep[box], chip * much * .34)
        torn[box] = np.maximum(torn[box], chip * .8)


LETTERS = {
    'A': [(0, 0, .48, 1.05), (.44, 1.0, .97, -.04), (.17, .37, .82, .32)],
    'B': [(.05, 1.04, .02, -.05), (.02, .99, .64, .90), (.63, .93, .67, .62), (.69, .62, .04, .50), (.05, .53, .80, .40), (.79, .43, .74, .10), (.77, .10, 0, 0)],
    'P': [(.05, 1.04, .02, -.06), (.02, 1.0, .72, .90), (.71, .93, .72, .60), (.74, .60, .03, .45)],
    '<': [(1.0, .52, 0, .50), (.02, .49, .36, .88), (0, .52, .38, .12)],
}


def carve(what, x, y, size, wide, much, turn=0):
    """A letter whose foot stands at x, y (metres, y towards the reader), `size` high; `turn` in quarter turns."""
    w, top, grain, bottom = DECK[0], 0, (0, 1), int(DECK[1] * K)
    ca, sa = np.cos(turn * np.pi / 2), np.sin(turn * np.pi / 2)
    for c in what:
        at, lean, up = -.45, rng.normal() * .05, rng.normal() * .04
        for a, b, e, f in LETTERS[c]:
            def spot(u, v):
                u, v = at + u + v * lean, v + up + u * lean * .5
                if c == '<':
                    u, v = u - .05, v - .5
                    u, v = u * ca - v * sa, u * sa + v * ca
                return ((x + w / 2 + u * size) * K, top + (y - v * size) * K)
            p, q = np.array(spot(a, b)), np.array(spot(e, f))
            for i in range(3):  # gone over until it was deep enough
                j = rng.normal(size=4) * wide * K * (.0 if i == 0 else .28)
                o = (q - p) / np.hypot(*(q - p))
                slip = o * wide * K * (rng.uniform(.2, 1.6) if i else 0)
                fat = 1.3 if abs(o[0]) > .8 else 1  # seen at a slant a level cut looks thin, and has been gone over once more
                cut(p + j[:2], q + j[2:] + slip, wide * fat * K * (1 if i == 0 else rng.uniform(.35, .6)), much * (1 if i == 0 else rng.uniform(.4, .75)), grain, top, bottom)


# in front of the stick, of the bell, of the red one and of the green one (PLACES in inside.mjs)
for turn, x in ((3, -.310), (1, -.285), (0, -.256), (2, -.225)):
    carve('<', x, .2775, .0190, .0019, 1.0, turn)
carve('P', -.083, .2885, .0235, .0021, 1.0)
carve('A', .097, .2925, .0220, .0021, 1.0)
carve('B', .265, .2880, .0240, .0021, 1.0)
# slips, and things begun and given up
for _ in range(22):
    a = np.array([rng.uniform(30, 2000), rng.uniform(10, 670)])
    b = a + rng.normal(size=2) * np.array([60, 40])
    cut(a, b, rng.uniform(.7, 1.5), rng.uniform(.10, .30), (0, 1), 0, int(DECK[1] * K), False)
deep = np.clip(deep, 0, 1)
torn = np.clip(torn * (1 - deep * .6), 0, 1)
Image.fromarray((np.stack([deep, torn, np.clip(clean, 0, 1)], -1) * 255 + .5).astype(np.uint8)).save(OUT, quality=92, method=6)
print(OUT.name, OUT.stat().st_size // 1024, 'KB')

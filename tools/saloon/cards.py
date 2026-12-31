"""Ten postcards from the road to Oregon, engraved and coloured by hand.

    python tools/saloon/cards.py shoot 4 --wide 1880     the plate of one place
    python tools/saloon/cards.py cut 4                   engrave, tint and print it
    python tools/saloon/cards.py all

`shoot` models the view in the round with the studio's own library (cards.glsl) and keeps
light, material, depth and form in build/. `cut` is the engraver: lines that run over the
form, swell with the shadow and grow finer with distance, a ruled sky, outlines, grass, then
watercolour that does not quite keep to the lines, and the name of the place underneath.
"""
import argparse
import re
import sys
import time
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT/'tools/studio'))
PLATES = ROOT/'build/saloon/r16/cards'
OUT = ROOT/'docs/arcade/saloon/cards'
PLACES = [0, 3, 4, 5, 6, 7, 10, 12, 16, 17]
TALL = .5650      # height of a view against its width


WORDS = {0: ['OUTFITS', 'HARNESS', 'DRY GOODS'], 6: ['', '', '', 'W. TULLY 1843', 'ELIZA  MARSH', 'HAMISH 1846', 'O.T. 1848', 'J.R.B.']}


def lettering(card):
    """Eight lines of our own wood type for the boards and the rock."""
    from PIL import Image, ImageDraw, ImageFont
    im = Image.new('L', (1024, 1024), 0)
    f = ImageFont.truetype(str(ROOT/'tools/arcade/type/CascadeWood.ttf'), 104)
    for i, t in enumerate(WORDS.get(card, [])):
        if t:
            line = Image.new('L', (3000, 128), 0)
            ImageDraw.Draw(line).text((8, 64), t, 255, font=f, anchor='lm')
            box = line.getbbox()
            im.paste(line.crop(box).resize((960, 100)), (32, i*128+14))
    return np.asarray(im, np.float32)/255


def shoot(card, wide, fine=1024):
    from gl import Program, Target, Texture, source, gl
    lines = source(ROOT/'tools/saloon/cards.glsl')
    text = '\n'.join(t for t, _, _ in lines)
    text = text.replace('PIX=2./128.;', f'PIX=2./{fine}.;')
    prog = Program('#version 430\n'+text.replace('#define PEOPLE_MAX', f'#define CARD {card}\n#define PEOPLE_MAX', 1), lines)
    w, h = wide, round(wide*TALL)//2*2
    kinds = ('rgba32f', 'r32f', 'rgba16f', 'rgba16f')
    side = 160
    tile = Target(side, side, *kinds)
    maps = [np.zeros((h, w, n), np.float32) for n in (4, 1, 4, 4)]
    g = gl()
    words = Texture(1024, 1024, 'r32f', lettering(card), linear=True)
    words.bind(0)
    for y in range(0, h, side):
        for x in range(0, w, side):
            # rows count from below in GL
            tile.draw(prog, WORDS=0, RES=(side, side), ALL=(w, h), AT=(x, y), T=1.0, U=0., SEC=1., FILM=0., SHOT=0, GAIN=1., LIFT=0., FRAME=0)
            g.Finish()
            for m, i in zip(maps, range(4)):
                got = tile.read(i)[::-1]
                a, b = min(side, h-y), min(side, w-x)
                m[y:y+a, x:x+b] = got[:a, :b]
            time.sleep(.0015)               # leave the card some air for whoever else is using it
    maps = [m[::-1] for m in maps]
    np.savez(PLATES/f'plate{card}.npz', ink=maps[0], depth=maps[1][..., 0], norm=maps[2].astype(np.float16), way=maps[3].astype(np.float16))
    return maps


def peek(card):
    import cv2
    z = np.load(PLATES/f'plate{card}.npz')
    lit = np.clip(z['ink'][..., 0], 0, 1)
    cv2.imwrite(str(PLATES/f'raw{card}.png'), (np.sqrt(lit)*255).astype(np.uint8))



# ---- the engraver --------------------------------------------------------
SKY, CLOUD, GRASS, EARTH, STONE, FAR, LEAF, WATER, FOAM, SAIL, TIMBER, HIDE, PALE, DARKHIDE, FLESH, RED, BLUE, OCHRE, FELT, BRICK, LIME, SHAKE, FLAG, SNOW, STEEL, STEAM, ROOFRED = range(27)


def field(h, w, size, seed, octaves=3):
    """Slow noise, 0..1, for everything that a hand does unevenly."""
    import cv2
    rng = np.random.default_rng(seed)
    out, amp = np.zeros((h, w), np.float32), 1.
    for o in range(octaves):
        n = (max(2, int(h/size*2**o)+2), max(2, int(w/size*2**o)+2))
        out += amp*cv2.resize(rng.random(n, np.float32), (w, h), interpolation=cv2.INTER_CUBIC)
        amp *= .5
    lo, hi = np.percentile(out, (1, 99))
    return np.clip((out-lo)/(hi-lo), 0, 1)


def sweep(z):
    """Specks that hang in the air belong to the air."""
    import cv2
    solid = (np.rint(z['ink'][..., 2]) > CLOUD).astype(np.uint8)
    n, lab, stat, _ = cv2.connectedComponentsWithStats(solid, connectivity=8)
    small = np.nonzero(stat[:, cv2.CC_STAT_AREA] < 1500)[0]
    gone = np.isin(lab, small[small > 0])
    if gone.any():
        z['ink'][gone] = (.92, 1, SKY, 1)
        z['depth'][gone] = 1e5


def engrave(card, z):
    """The black plate, 0 paper and 1 ink, at the size it was shot."""
    import cv2
    import burin
    from scipy import ndimage as nd
    sweep(z)
    lit, alb, key = z['ink'][..., 0], z['ink'][..., 1], np.rint(z['ink'][..., 2]).astype(np.int32)
    depth, norm, way = z['depth'], z['norm'], z['way'].astype(np.float32)
    h, w = lit.shape
    k = w/1880.                                            # one step of the finished print, in samples
    lit = cv2.GaussianBlur(np.nan_to_num(lit), (0, 0), .8*k)
    label = np.rint(norm[..., 3]).astype(np.int32)
    air = key <= CLOUD
    label[air] = 0
    dark = np.clip((.955-np.clip(lit, 0, 1)**.56)/.80, 0, 1)
    d = np.where(air, 1e5, np.maximum(depth, .1))
    distance = np.clip(np.log(np.maximum(d, 6.)/6.)/np.log(200.), 0, 1)     # 0 at our feet, 1 a mile off
    sep = (5.6-2.3*distance)*k
    size = np.clip(way[..., 3], .4, 2.)
    sep = (sep*size).astype(np.float32)
    # where one thing ends and the next begins
    edge = np.zeros((h, w), bool)
    for ax in (0, 1):
        a, b = [slice(None)]*2, [slice(None)]*2
        a[ax], b[ax] = slice(0, -1), slice(1, None)
        a, b = tuple(a), tuple(b)
        ground = (label[a] % 300 == 100) & (label[b] % 300 == 100)             # grass into dust has no outline
        jump = ((label[a] != label[b]) & ~ground) | (np.abs(np.log(d[a]/d[b])) > np.where(ground, .06, .035))
        nearer = d[a] <= d[b]
        edge[a] |= jump & nearer
        edge[b] |= jump & ~nearer
    crease = np.zeros((h, w), np.float32)
    n = cv2.GaussianBlur(norm[..., :3].astype(np.float32), (0, 0), .7*k)
    n /= np.linalg.norm(n, axis=2, keepdims=True)+1e-6
    for ax in (0, 1):
        crease = np.maximum(crease, 1-np.sum(n*np.roll(n, int(2*k), ax), 2))
    deep = cv2.GaussianBlur((alb < .13).astype(np.float32), (0, 0), .6*k)*(distance < .75)*~air      # glass, holes and lettering are cut away whole
    lab = label.copy()
    lab[air] = -1
    lab[edge] = -1
    ink = np.zeros((h, w), np.float32)
    wx, wy = way[..., 0].copy(), -way[..., 1].copy()
    # a hand is never a machine: the direction wanders by a few degrees
    a = (field(h, w, 160*k, card*7+1)-.5)*.16
    wx, wy = wx*np.cos(a)-wy*np.sin(a), wx*np.sin(a)+wy*np.cos(a)
    width = (sep*np.clip(.07+.62*dark, 0, .60)*np.where(key == LEAF, .62, 1.)).astype(np.float32)
    grass = key == GRASS
    leaf = key == LEAF
    first = lab.copy()
    burin.cut(ink, wx, wy, first, dark.astype(np.float32), sep, width, .045, 2., card+1, .0, .17)
    # shadows are crossed at a slant, and the deepest once more
    for turn, low, most, sd in ((.95, .50, .52, 11), (-.95, .74, .50, 12)):
        c, s = np.cos(turn), np.sin(turn)
        ox, oy = wx*c-wy*s, wx*s+wy*c
        wd = (sep*1.06*np.clip((dark-low)/(1-low)*.85+.10, 0, most)).astype(np.float32)
        burin.cut(ink, ox, oy, lab, dark.astype(np.float32), (sep*1.06).astype(np.float32), wd, low, 2., card+sd, 0., 0.)
    burin.rule(ink, dark.astype(np.float32), air, 4.1*k, card+3, .55, 0.)
    burin.rule(ink, (np.clip(dark-.30, 0, 1)*.8).astype(np.float32), air, 4.6*k, card+4, .4, .55)
    ink = np.maximum(ink, (np.clip(deep*2-.6, 0, 1)*.93).astype(np.float32))
    # contours, heavier near us and on the side away from the sun
    dist, (iy, ix) = nd.distance_transform_edt(~edge, return_indices=True)
    shade = cv2.GaussianBlur(dark.astype(np.float32), (0, 0), 3*k)
    near = distance[iy, ix]
    weight = ((1.25-.62*near)*(.55+.9*shade)*(.8+.4*field(h, w, 60*k, card+9)))*k
    ink = np.maximum(ink, np.clip(weight-dist+.5, 0, 1)*np.clip(1.25-.55*near, 0, 1)).astype(np.float32)
    fold = np.clip((crease-.16)*5, 0, 1)*(distance < .8)*~leaf*~air*(key != GRASS)
    ink = np.maximum(ink, cv2.GaussianBlur(fold.astype(np.float32), (0, 0), .35*k)*.85)
    rng = np.random.default_rng(card*31+5)
    # leaves are written, not ruled: hooked strokes that crowd together in the shade
    ly, lx = np.nonzero(leaf & (distance < .92))
    if len(lx):
        pick = rng.integers(0, len(lx), int(len(lx)/(k*k)/15))
        lx, ly = lx[pick], ly[pick]
        keep = rng.random(len(lx)) < np.clip(dark[ly, lx]*1.25-.22, 0, 1)
        lx, ly = lx[keep], ly[keep]
        r = (6.6-3.6*distance[ly, lx])*k
        burin.leaves(ink, lx.astype(float), ly.astype(float), r.astype(float), ((1.25-.55*distance[ly, lx])*k).astype(float), card+31)
    # grass, blade by blade
    foc = float(z['foc']) if 'foc' in z else 1.75
    gy, gx = np.nonzero(way[..., 2] > .06)
    if len(gx):
        pick = rng.integers(0, len(gx), int(len(gx)/(k*k)/22))
        gx, gy = gx[pick], gy[pick]
        tall = np.clip(foc*w*.5/d[gy, gx]*(.20+.22*rng.random(len(gx))), 2.6*k, 95*k)
        keep = rng.random(len(gx)) < way[gy, gx, 2]*np.clip((7.*k/tall)**2*.55, 0, .5)
        gx, gy, tall = gx[keep], gy[keep], tall[keep]
        order = np.argsort(-d[gy, gx])
        gx, gy, tall = gx[order], gy[order], tall[order]
        burin.blades(ink, gx.astype(float), gy.astype(float), tall.astype(float), dark[gy, gx].astype(float), card+21)
    return ink


# ---- the colourist -------------------------------------------------------
# colour of the pigment on white paper, how much of it, how far the brush strays (print pixels)
PAINT = {SKY: ((150, 184, 205), .62, 9), GRASS: ((176, 172, 104), .62, 7), EARTH: ((214, 180, 128), .60, 7), STONE: ((216, 178, 134), .62, 6),
         FAR: ((158, 164, 178), .55, 6), LEAF: ((122, 142, 88), .72, 5), WATER: ((138, 172, 186), .60, 6), SAIL: ((240, 226, 196), .35, 3), TIMBER: ((168, 122, 82), .66, 3),
         HIDE: ((166, 104, 66), .72, 3), PALE: ((232, 208, 172), .5, 3), DARKHIDE: ((112, 80, 60), .75, 3), FLESH: ((228, 172, 142), .7, 2), RED: ((190, 72, 58), .8, 2),
         BLUE: ((86, 108, 146), .78, 2), OCHRE: ((206, 158, 78), .7, 2), FELT: ((128, 98, 74), .7, 2), BRICK: ((196, 112, 86), .68, 4), LIME: ((244, 236, 216), .3, 4),
         SHAKE: ((150, 142, 136), .55, 3), FLAG: ((186, 62, 54), .85, 2), STEEL: ((120, 116, 116), .5, 2), ROOFRED: ((176, 92, 74), .6, 3)}


COUNTRY = {0: {GRASS: ((166, 172, 104), .62, 7), EARTH: ((220, 188, 136), .55, 7)}, 3: {GRASS: ((186, 180, 98), .66, 7)}, 4: {STONE: ((222, 186, 138), .62, 6), GRASS: ((180, 176, 108), .60, 7)},
           5: {GRASS: ((168, 170, 100), .62, 7), LIME: ((246, 230, 200), .42, 4)}, 6: {STONE: ((206, 176, 148), .62, 6), GRASS: ((172, 174, 112), .62, 7)},
           7: {GRASS: ((186, 178, 122), .58, 7), LEAF: ((128, 146, 116), .66, 5), FAR: ((140, 150, 176), .62, 6)}, 10: {STONE: ((226, 172, 112), .62, 6), GRASS: ((166, 172, 102), .62, 7), LEAF: ((98, 128, 92), .72, 5)},
           12: {STONE: ((190, 144, 112), .60, 6), GRASS: ((192, 182, 116), .58, 7), WATER: ((118, 164, 176), .66, 6)}, 16: {STONE: ((166, 148, 136), .60, 6), LEAF: ((92, 124, 96), .74, 5), FAR: ((136, 146, 176), .60, 6), WATER: ((120, 162, 182), .64, 6)},
           17: {STONE: ((158, 142, 128), .62, 6), LEAF: ((94, 124, 90), .74, 5), GRASS: ((160, 170, 100), .62, 7), WATER: ((112, 156, 168), .66, 6)}}


def tint(card, z, extra=None):
    """Watercolour by region. Every wash strays from its outline and dries darker at the rim."""
    import cv2
    key = np.rint(z['ink'][..., 2]).astype(np.int32)
    lit = np.clip(z['ink'][..., 0], 0, 1)
    h, w = key.shape
    s = 2 if w > 2400 else 1
    key, lit = key[::s, ::s], cv2.resize(lit, (w//s, h//s), interpolation=cv2.INTER_AREA)[:key[::s].shape[0], :key[:, ::s].shape[1]]
    h, w = key.shape
    k = w/1880.
    paint = dict(PAINT); paint.update(extra or COUNTRY.get(card, {}))
    out = np.ones((h, w, 3), np.float32)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    wet = field(h, w, 260*k, card*3+2)                     # how much water was in the brush
    grain = field(h, w, 5*k, card*3+3, 2)                  # pigment settles in the tooth of the paper
    for name in np.unique(key):
        if name not in paint:
            continue
        rgb, load, stray = paint[name]
        m = (key == name).astype(np.float32)
        r = max(.8, stray*k)
        dx = (field(h, w, 70*k, card*50+name)-.5)*r*2.2
        dy = (field(h, w, 70*k, card*50+name+200)-.5)*r*2.2
        m = cv2.remap(m, (xx+dx-.25*r).astype(np.float32), (yy+dy+.15*r).astype(np.float32), cv2.INTER_LINEAR)
        soft = cv2.GaussianBlur(m, (0, 0), r*.45)
        edge = np.clip((soft-.5)*2.6+.5, 0, 1)
        broad = cv2.GaussianBlur(m, (0, 0), r*2.2)
        rim = np.clip(1.-abs(broad-.60)*4., 0, 1)*edge     # the dark line where a wash dried
        load_ = load*(.62+.55*wet)*(.90+.20*grain)
        if name == SKY:                                    # laid on wet, strong overhead and gone before the land
            top = np.clip(1.12-yy/h*2.0, 0, 1)**1.1
            load_ = load_*top*1.25
            rim = rim*.25
        if name in (GRASS, EARTH, STONE, LEAF, FAR, WATER):
            load_ = load_*(.72+.55*(1-lit)+.25*(field(h, w, 120*k, card*9+name)-.4))
        d_ = np.clip(edge*load_*(1.+.30*rim), 0, 1)[..., None]
        out *= 1-d_*(1-np.array(rgb, np.float32)/255.)
    return out


# ---- the press -----------------------------------------------------------
PAPER, BLACK = np.array([244, 236, 218], np.float32)/255, np.array([44, 34, 28], np.float32)/255
WIDE, HIGH, SIDE, TOP = 2048, 1316, 84, 80                # the card, 14 x 9 cm, and the margin round the plate
CAPTION = {0: ('Independence, Missouri', 'WHERE THE ROAD BEGINS'), 3: ('Buffalo on the Platte', 'NEAR FORT KEARNY'), 4: ('Chimney Rock', 'ON THE NORTH PLATTE'),
           5: ('Fort Laramie', 'THE FUR COMPANY\'S POST'), 6: ('Independence Rock', 'THE REGISTER OF THE DESERT'), 7: ('The South Pass', 'AND THE WIND RIVER MOUNTAINS'),
           10: ('The Soda Springs', 'ON BEAR RIVER'), 12: ('The Three Island Crossing', 'OF THE SNAKE RIVER'), 16: ('Mount Hood', 'FROM THE DALLES OF THE COLUMBIA'), 17: ('Falls of the Willamette', 'AT OREGON CITY')}


def caps(ink, text, x, y, size, anchor='m', gap=.22):
    """Small capitals of our own wood type, spaced by hand."""
    from PIL import Image, ImageDraw, ImageFont
    import cv2
    f = ImageFont.truetype(str(ROOT/'tools/arcade/type/CascadeWood.ttf'), size*4)
    w = [f.getlength(c)+size*4*gap for c in text]
    img = Image.new('L', (int(sum(w))+40, size*8), 0); d = ImageDraw.Draw(img); u = 10
    for c, v in zip(text, w):
        d.text((u, size*5.5), c, font=f, fill=255, anchor='ls'); u += v
    a = cv2.resize(np.asarray(img, np.float32)/255, (img.width//4, size*2), interpolation=cv2.INTER_AREA)
    x = int(x-(a.shape[1]/2 if anchor == 'm' else a.shape[1] if anchor == 'r' else 0)); y = int(y-size*1.375)
    ink[y:y+a.shape[0], x:x+a.shape[1]] = np.maximum(ink[y:y+a.shape[0], x:x+a.shape[1]], a)


def press(card, ink, col):
    """Picture, rule and lettering on one sheet: what the inks leave of the white."""
    import cv2
    import burin
    import pen
    w = WIDE-2*SIDE; h = round(w*ink.shape[0]/ink.shape[1])
    fit = lambda a: cv2.resize(a, (w, h), interpolation=cv2.INTER_AREA)
    black = np.zeros((HIGH, WIDE), np.float32); wash = np.ones((HIGH, WIDE, 3), np.float32)
    i = fit(ink); i = np.clip(i+.35*(i-cv2.GaussianBlur(i, (0, 0), 1.)), 0, 1)
    black[TOP:TOP+h, SIDE:SIDE+w] = i; wash[TOP:TOP+h, SIDE:SIDE+w] = fit(col)
    for g, t in ((13, 2.1), (20, .8)):
        x0, y0, x1, y1 = SIDE-g, TOP-g, SIDE+w+g, TOP+h+g
        for a, b, c, d in ((x0, y0, x1, y0), (x1, y0, x1, y1), (x1, y1, x0, y1), (x0, y1, x0, y0)):
            burin._segment(black, a, b, c, d, t, t, 1.)
    name, under = CAPTION[card]
    foot = TOP+h
    pen.draw(black, name, WIDE/2-24, foot+91, 29, hair=1.1, shade=3.2, anchor='m')
    caps(black, under, WIDE/2, foot+149, 14)
    caps(black, 'DRAWN FROM NATURE', SIDE-6, foot+44, 9, 'l', .16); caps(black, f'No. {PLACES.index(card)+1}', SIDE+w+6, foot+44, 9, 'r', .16)
    g = field(HIGH, WIDE, 3., card+77, 2)*.5+field(HIGH, WIDE, 90., card+78, 3)*.5          # the press did not bite everywhere alike
    black = np.clip(black*(1.03-.22*g), 0, 1)[..., None]
    return wash*(1-black*.95)+BLACK/PAPER*black*.95


def folder(prints):
    """All ten small, for a hand full of cards."""
    import cv2
    w, h = 640, 411
    sheet = np.ones((5*h, 2*w, 3), np.uint8)*255
    for n, c in enumerate(PLACES):
        sheet[n//2*h:n//2*h+h, n % 2*w:n % 2*w+w] = cv2.resize(prints[c], (w, h), interpolation=cv2.INTER_AREA)
    return sheet


if __name__ == '__main__':
    import cv2
    ap = argparse.ArgumentParser()
    ap.add_argument('job'); ap.add_argument('card', nargs='*', type=int); ap.add_argument('--wide', type=int, default=3760)
    a = ap.parse_args()
    PLATES.mkdir(parents=True, exist_ok=True); OUT.mkdir(parents=True, exist_ok=True)
    for c in a.card or PLACES:
        t0 = time.time()
        if a.job in ('shoot', 'all'):
            shoot(c, a.wide); peek(c); print('shot', c, round(time.time()-t0, 1), 's', flush=True)
        if a.job in ('cut', 'all'):
            z = dict(np.load(PLATES/f'plate{c}.npz'))
            rgb = (np.clip(press(c, engrave(c, z), tint(c, z)), 0, 1)[..., ::-1]*255+.5).astype(np.uint8)
            cv2.imwrite(str(PLATES/f'print{c}.png'), rgb)
            print('cut', c, round(time.time()-t0, 1), 's', flush=True)
    if a.job in ('bind', 'all'):
        prints = {c: cv2.imread(str(PLATES/f'print{c}.png')) for c in PLACES}
        for c, p in prints.items():
            f = OUT/f'{c}.webp'; cv2.imwrite(str(f), p, [cv2.IMWRITE_WEBP_QUALITY, 74]); print(f.name, f.stat().st_size//1024, 'KB')
        f = OUT/'small.webp'; cv2.imwrite(str(f), folder(prints), [cv2.IMWRITE_WEBP_QUALITY, 76]); print(f.name, f.stat().st_size//1024, 'KB')

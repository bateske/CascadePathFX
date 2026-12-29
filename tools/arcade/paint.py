"""Paint the saloon and its wooden cabinet for the browser arcade.

    python tools/arcade/paint.py proof cabinet --scale .5 --out x.png     one picture, small and quick
    python tools/arcade/paint.py proof cabinet --crop 300,900,400,300 --zoom 2 --out x.png
    python tools/arcade/paint.py print room                               write docs/arcade/room.webp
    python tools/arcade/paint.py print                                    all of them

The pictures are solid models lit by lamps, like the films. A shader decides for
every sample which of a few flat tones a surface has, so shadows and grain keep
clean edges. Nothing is dithered. Each .glsl file here starts with its pictures:

    //@ picture room size=1920,1080 arg=0 ss=3 ink=1.6 step=.25 quality=90
    //@ picture button-a size=390,420 cells=2,1 arg=1 clear=1
    //@ sign 0 size=1200,300 text=CASCADE_PATH
    //@ sign 1 size=900,300 text=DO_NOT_SHOOT|THE_MACHINE font=wood gap=.2

`arg` reaches the shader as ARG, a cell of a sheet as CELL (left to right, then
down). ss is samples per pixel each way. `ink` draws a line that many pixels wide
wherever EDGE jumps by more than `step`. clear=1 keeps the alpha.
A sign becomes a carved plate: carve(i, uv) is the distance to its letters.
"""
import argparse
import re
import sys
from pathlib import Path

import cv2
import numpy as np
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(ROOT/'tools/studio'))
import gl

SITE = ROOT/'docs/arcade'
FONTS = {'wood': HERE/'type/CascadeWood.ttf'}
FALLBACK = Path('C:/Windows/Fonts/georgiab.ttf')     # only while the wood type is being cut
INK = np.array([18, 10, 6])
TILE = 512


def script(path):
    """The //@ lines of a file: {name: options} and [sign options]."""
    pictures, signs = {}, {}
    for line in path.read_text(encoding='utf-8').splitlines():
        m = re.match(r'//@\s*(picture|sign)\s+(\S+)(.*)', line)
        if not m:
            continue
        o = {}
        for k, v in re.findall(r'(\w+)=(\S+)', m[3]):
            try:
                v = [float(x) for x in v.split(',')]
                v = v[0] if len(v) == 1 else v
            except ValueError:
                pass
            o[k] = v
        (pictures if m[1] == 'picture' else signs)[m[2]] = o
    return pictures, [signs[str(i)] for i in range(len(signs))]


def spacing(font, size, text):
    """Where each letter starts, and where the line ends. Pillow does not kern this font by itself."""
    f, x, at = ImageFont.truetype(str(font), size), 0., []
    table = TTFont(str(font))
    pairs = table['kern'].kernTables[0].kernTable if 'kern' in table else {}
    names, em = table.getBestCmap(), table['head'].unitsPerEm
    for i, c in enumerate(text):
        x += pairs.get((names.get(ord(text[i-1])), names.get(ord(c))), 0)*size/em if i else 0
        at.append(x)
        x += f.getlength(c)
    return f, at


def letters(o):
    """A sign as white type on black, as large as fits. | starts a line, _ is a space."""
    w, h = (int(x) for x in o['size'])
    font = FONTS.get(o.get('font', 'wood'))
    font = font if font and font.exists() else FALLBACK
    lines = str(o['text']).replace('_', ' ').split('|')
    gap, margin = float(o.get('gap', .22)), float(o.get('margin', .06))*h
    boxes = []
    for t in lines:
        f, at = spacing(font, 200, t)
        b = [f.getbbox(c) for c in t]
        boxes.append((at[0]+b[0][0], min(v[1] for v in b), at[-1]+b[-1][2], max(v[3] for v in b)))
    tall = [b[3]-b[1] for b in boxes]
    total = sum(tall)+gap*200*(len(lines)-1)
    k = min((h-2*margin)/total, (w-2*margin)/max(b[2]-b[0] for b in boxes))
    im = Image.new('L', (w, h))
    d, size = ImageDraw.Draw(im), max(4, round(200*k))
    y = (h-total*k)/2
    for t, b, z in zip(lines, boxes, tall):
        f, at = spacing(font, size, t)
        for c, x in zip(t, at):
            d.text(((w-(b[2]-b[0])*k)/2-b[0]*k+x, y-b[1]*k), c, 255, f)
        y += (z+gap*200)*k
    return np.asarray(im)


def plates(signs):
    """Signed distance to every sign in one texture. Negative is inside a letter, in sign heights."""
    side = 2048
    sheet, where, x, y, row = np.full((side*2, side), 9., np.float32), [], 0, 0, 0
    for o in signs:
        a = letters(o)
        h, w = a.shape
        if x+w > side:
            x, y, row = 0, y+row, 0
        on = (a > 127).astype(np.uint8)
        far = cv2.distanceTransform(1-on, cv2.DIST_L2, 5)-cv2.distanceTransform(on, cv2.DIST_L2, 5)
        # Half-covered pixels say where the edge really is.
        soft = (127.5-a.astype(np.float32))/255
        far = np.where(np.abs(far) <= 1, soft, far-np.sign(far)*.5)
        sheet[y:y+h, x:x+w] = far/h
        where.append((x/side, y/(side*2), w/side, h/(side*2)))
        x, row = x+w, max(row, h)
    return gl.Texture(side, side*2, 'r32f', sheet[..., None], linear=True), where


class Press:
    def __init__(self, path):
        self.pictures, self.signs = script(path)
        lines = gl.source(path)+gl.source(HERE/'press.glsl')
        self.program = gl.Program('#version 430\n'+'\n'.join(t for t, _, _ in lines), lines)
        self.target = gl.Target(TILE, TILE, 'rgba16f', 'r32f')
        self.plate = plates(self.signs) if self.signs else None

    def run(self, name, scale=1., crop=None, ss=None):
        """One picture as 8-bit RGBA."""
        o = self.pictures[name]
        W, H = (int(x) for x in o['size'])
        nx, ny = (int(x) for x in o.get('cells', (1, 1)))
        ss = ss or max(1, round(o.get('ss', 3)*min(1, max(scale, .5))))
        w, h = W//nx, H//ny
        cx, cy, cw, ch = crop or (0, 0, w, h)
        out = np.zeros((round(ch*scale)*ny, round(cw*scale)*nx, 4), np.uint8)
        for cell in range(nx*ny):
            pic = self.cell(o, cell, (w, h), (cx, cy, cw, ch), scale, ss)
            y, x = cell//nx*pic.shape[0], cell % nx*pic.shape[1]
            out[y:y+pic.shape[0], x:x+pic.shape[1]] = pic
        return out

    def cell(self, o, cell, size, crop, scale, ss):
        cx, cy, cw, ch = crop
        w, h = round(cw*scale), round(ch*scale)
        sw, sh = w*ss, h*ss
        ink, edge = np.empty((sh, sw, 4), np.float32), np.empty((sh, sw), np.float32)
        extra = {}
        if self.plate:
            tex, where = self.plate
            tex.bind(3)
            extra = {'PLATES': 3, **{f'PLATE[{i}]': r for i, r in enumerate(where)}}
        for y in range(0, sh, TILE):
            for x in range(0, sw, TILE):
                self.target.draw(self.program, ORIGIN=(x, y), STEP=1/(scale*ss), CORNER=(cx, cy), SIZE=size,
                                 CELL=cell, ARG=int(o.get('arg', 0)), T=0., U=0., RES=size, TILE=float(TILE), **extra)
                n, m = min(TILE, sh-y), min(TILE, sw-x)
                ink[y:y+n, x:x+m] = self.target.read(0)[:n, :m]
                edge[y:y+n, x:x+m] = self.target.read(1)[:n, :m, 0]
        a = np.clip(ink[..., 3:], 0, 1)
        rgb = np.clip(ink[..., :3], 0, 1)*255
        wide = float(o.get('ink', 0))*ss*scale
        if wide:
            jump = np.zeros((sh, sw), np.uint8)
            jump[:, 1:] |= np.abs(np.diff(edge, axis=1)) > o.get('step', .25)
            jump[1:] |= np.abs(np.diff(edge, axis=0)) > o.get('step', .25)
            k = max(1, round(wide))
            line = cv2.dilate(jump, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (k, k)))[..., None] > 0
            rgb = np.where(line, INK, rgb)
            a = np.maximum(a, line) if not o.get('clear') else np.where(line & (cv2.dilate((a > .5).astype(np.uint8)[..., 0], np.ones((k, k), np.uint8))[..., None] > 0), 1., a)
        flat = cv2.resize(np.concatenate([rgb*a, a], 2).astype(np.float32), (w, h), interpolation=cv2.INTER_AREA)
        a = flat[..., 3:]
        out = np.concatenate([flat[..., :3]/np.maximum(a, 1e-4), a*255], 2)
        return np.clip(np.rint(out), 0, 255).astype(np.uint8)


def owner(name):
    for path in sorted(HERE.glob('*.glsl')):
        if name in script(path)[0]:
            return path
    sys.exit(f'no picture called {name}')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('job', choices=['proof', 'print', 'list'])
    ap.add_argument('names', nargs='*')
    ap.add_argument('--scale', type=float, default=1.)
    ap.add_argument('--crop', help='x,y,w,h in pixels of the finished picture')
    ap.add_argument('--zoom', type=float, default=1., help='enlarge a crop by painting it larger')
    ap.add_argument('--ss', type=int)
    ap.add_argument('--back', default='96,64,96', help='colour behind a clear picture on a proof')
    ap.add_argument('--out')
    a = ap.parse_args()
    every = {n: p for p in sorted(HERE.glob('*.glsl')) for n in script(p)[0]}
    if a.job == 'list':
        return print('\n'.join(f'{n:16} {p.name}' for n, p in every.items()))
    presses = {}
    for name in a.names or every:
        path = owner(name)
        press = presses.get(path) or presses.setdefault(path, Press(path))
        crop = tuple(float(x) for x in a.crop.split(',')) if a.crop else None
        pic = press.run(name, a.scale*a.zoom, crop, a.ss)
        im, o = Image.fromarray(pic, 'RGBA'), press.pictures[name]
        if a.job == 'proof':
            back = Image.new('RGBA', im.size, tuple(int(x) for x in a.back.split(','))+(255,))
            dest = Path(a.out or ROOT/f'build/proofs/{name}.png')
            dest.parent.mkdir(parents=True, exist_ok=True)
            Image.alpha_composite(back, im).convert('RGB').save(dest)
        else:
            SITE.mkdir(parents=True, exist_ok=True)
            dest = SITE/f'{name}.webp'
            (im if o.get('clear') else im.convert('RGB')).save(dest, quality=int(o.get('quality', 90)), method=6,
                                                               lossless=bool(o.get('lossless', 0)))
        print(dest, im.size, dest.stat().st_size, 'bytes')


if __name__ == '__main__':
    main()

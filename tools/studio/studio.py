"""Shoot, proof and archive the films.

    python tools/studio/studio.py proof  westbound            contact sheet of every shot
    python tools/studio/studio.py proof  westbound --shot 2 --n 6 --scale 4
    python tools/studio/studio.py light  westbound --shot 0   lit share of each pixel, before the lab
    python tools/studio/studio.py stats  westbound            exposure and boil for each shot
    python tools/studio/studio.py play   westbound            animated preview gif
    python tools/studio/studio.py shoot  westbound            write art/films/<name>.png

A film is one GLSL file in films/. Lines starting with //@ describe its shots:

    //@ shot 4.0 sharp=.8 gain=1.2 lift=0 hold=.05 key=-.7,.7

First the length in seconds, then lab settings for develop() and the screen
direction of the backlight for one-pixel rims.

Pictures for the game itself live in loops/ and sprites/ and take the same jobs.
Each line is one strip, `arg` reaches the shader as ARG, the line number as SHOT:

    //@ loop side-04-roll frames=512 size=128,48 arg=4 fps=31.25
    //@ sprite deer-near frames=16 size=36,32 anchor=18,29 edge=1

FRAME counts frames, T is seconds, U runs 0..1 and wraps seamlessly on a loop.
A sprite is whatever has a nonzero ID. The rest is clear. edge=1 draws a white
outline round it, edge=0 a black one, leave it out for none. Pass --only NAME to
work on some of the strips in a file (any whose name contains NAME).
"""
import argparse
import json
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image

sys.path.insert(0, str(Path(__file__).parent))
sys.path.append(str(Path(__file__).parents[1]))
import gl
import lab
import reel

ROOT = Path(__file__).resolve().parents[2]
FILMS = Path(__file__).parent/'films'
ART = ROOT/'art'
FPS = 31.25


def script(path):
    """Read the //@ shot lines. Returns [(seconds, settings)]."""
    shots = []
    for line in Path(path).read_text(encoding='utf-8').splitlines():
        m = re.match(r'//@\s*shot\s+([\d.]+)(.*)', line)
        g = re.match(r'//@\s*(loop|sprite)\s+([\w-]+)(.*)', line)
        if m or g:
            opts = {}
            for k, v in re.findall(r'(\w+)=(\S+)', (m or g)[2 if m else 3]):
                v = [float(x) for x in v.split(',')]
                opts[k] = v[0] if len(v) == 1 else v
            if g:
                opts['kind'], opts['name'] = g[1], g[2]
                opts.setdefault('fps', 15.625)
                opts.setdefault('loop', g[1] == 'loop')
            shots.append((float(m[1]) if m else opts['frames']/opts['fps'], opts))
    return shots


class Stage:
    """A shader, its targets and the contact printer."""
    def __init__(self, path, width=128, height=64, ss=8):
        self.ss, self.plates = ss, {}
        self.program = gl.Program.load(path)
        self.printer = gl.Program.load(Path(__file__).parent/'lib/print.glsl')
        self.load(width, height)

    def load(self, width, height):
        """Put a plate of this size in the camera."""
        self.w, self.h = width, height
        if (width, height) not in self.plates:
            self.plates[width, height] = (gl.Target(width*self.ss, height*self.ss, 'rgba16f', 'r32f'),
                                          gl.Target(width, height, 'rgba32f'))
        self.film, self.paper = self.plates[width, height]

    def expose(self, key=(-.7, .7), **uniforms):
        self.film.draw(self.program, RES=(self.w*self.ss, self.h*self.ss), **uniforms)
        self.film.maps[0].bind(0)
        self.film.maps[1].bind(1)
        self.paper.draw(self.printer, INKS=0, DEPTHS=1, SS=self.ss, KEYDIR=key)
        return self.paper.read()


def locate(name):
    p = Path(name)
    if p.exists():
        return p
    hits = next((h for d in ('films', 'loops', 'sprites', 'tests') if (h := sorted((FILMS.parent/d).glob(f'*{name}*.glsl')))), None)
    if not hits:
        sys.exit(f'no film called {name}')
    return hits[0]


def expose_shot(stage, shots, k, frames=None, fps=FPS, **extra):
    sec, opts = shots[k]
    if 'kind' in opts:
        fps = opts['fps']
        extra['ARG'] = int(opts.get('arg', extra.get('ARG', 0)))
    w, h = opts.get('size', (128, 64))
    stage.load(int(w), int(h))
    start = sum(s for s, _ in shots[:k])
    n = max(1, round(sec*fps))
    out = []
    for i in (range(n) if frames is None else frames):
        t = i/fps
        out.append(stage.expose(FRAME=i, key=opts.get('key', (-.7, .7)), T=t, U=t/sec, SEC=sec, FILM=start+t,
                                SHOT=k, GAIN=opts.get('gain', 1.), LIFT=opts.get('lift', 0.), **extra))
    return np.stack(out)


def develop(light, opts):
    o = {k: v for k, v in opts.items() if k in ('sharp', 'hold')}
    if opts.get('kind') == 'sprite':
        edge = opts.get('edge')
        return lab.cut_out(light[..., 0], light[..., 3], edge, crumb=int(opts.get('crumb', 3)), **dict(dict(hold=0), **o))
    return lab.develop(light[..., 0], light[..., 1], crumb=int(opts.get('crumb', 5)),
                       loop=bool(opts.get('loop', 0)), **o)


def print_film(path, fps=FPS, only=None, stage=None, **extra):
    """Every frame of the film as (n, 64, 128) booleans."""
    shots = script(path)
    stage = stage or Stage(path)
    return np.concatenate([develop(expose_shot(stage, shots, k, fps=fps, **extra), shots[k][1])
                           for k in range(len(shots)) if only is None or k == only])


def sheet(frames, columns, scale=3, gap=4):
    n, h, w = len(frames), *frames[0].shape
    rows = (n+columns-1)//columns
    im = np.full((rows*(h+gap)+gap, columns*(w+gap)+gap), 96, np.uint8)
    for i, f in enumerate(frames):
        y, x = gap+i//columns*(h+gap), gap+i % columns*(w+gap)
        im[y:y+h, x:x+w] = np.where(f, 255, 0) if f.dtype == bool else np.where(f == 128, 110, f)
    im = Image.fromarray(im)
    return im.resize((im.width*scale, im.height*scale), 0)


def save_strip(frames, path):
    """Negatives are stored as one tall one-bit PNG."""
    path.parent.mkdir(parents=True, exist_ok=True)
    n, h, w = frames.shape
    if frames.dtype == bool:
        Image.fromarray(np.where(frames.reshape(n*h, w), 255, 0).astype(np.uint8)).convert('1').save(path, optimize=True)
    else:
        Image.fromarray(frames.reshape(n*h, w)).save(path, optimize=True)


def shoot_strips(path, stage, shots, picks):
    """Loops and sprites go to art/loops and art/sprites, one strip per line."""
    for k in picks:
        opts = shots[k][1]
        frames = print_film(path, only=k, stage=stage)
        dest = ART/(opts['kind']+'s')/(opts['name']+'.png')
        save_strip(frames, dest)
        if opts['kind'] == 'sprite':
            index = ART/'sprites/sprites.json'
            with (ART/'sprites/.lock').open('w'):
                meta = json.loads(index.read_text()) if index.exists() else {}
                meta[opts['name']] = dict(height=frames.shape[1], frames=len(frames), anchor=[int(x) for x in opts['anchor']])
                index.write_text(json.dumps(dict(sorted(meta.items())), indent=1)+'\n')
        print(dest, len(frames), 'frames', dest.stat().st_size, 'bytes')


def load_strip(path, height=64):
    a = np.asarray(Image.open(path).convert('L')) > 127
    return a.reshape(-1, height, a.shape[1])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('job', choices=['proof', 'play', 'shoot', 'light', 'stats'])
    ap.add_argument('film')
    ap.add_argument('--shot', type=int)
    ap.add_argument('--only', help='loops and sprites: only strips whose name contains this')
    ap.add_argument('--n', type=int, default=6, help='frames per shot on a proof')
    ap.add_argument('--columns', type=int)
    ap.add_argument('--scale', type=int, default=3)
    ap.add_argument('--at', type=str, help='comma separated seconds within the shot')
    ap.add_argument('--arg', type=int, default=0)
    ap.add_argument('--out')
    a = ap.parse_args()
    path = locate(a.film)
    out = Path(a.out) if a.out else ROOT/'build'/'proofs'/path.stem
    out.parent.mkdir(parents=True, exist_ok=True)
    shots = script(path)
    lines = [k for k, (_, o) in enumerate(shots) if a.shot in (None, k) and (not a.only or a.only in o.get('name', ''))]
    if a.job in ('proof', 'light'):
        stage = Stage(path)
        picks = []
        for k in lines:
            fps = shots[k][1].get('fps', FPS)
            n = round(shots[k][0]*fps)
            at = [min(n-1, round(float(x)*fps)) for x in a.at.split(',')] if a.at else \
                 [int((i+.5)*n/a.n) for i in range(a.n)]
            for i in at:
                light = expose_shot(stage, shots, k, [i-2, i-1, i] if i > 1 else [i], ARG=a.arg)
                picks.append(np.clip(light[-1, ..., 0], 0, 1) if a.job == 'light' else develop(light, shots[k][1])[-1])
        big = max(p.shape[0] for p in picks), max(p.shape[1] for p in picks)
        if any(p.shape != big for p in picks):   # strips of different sizes on one sheet
            picks = [np.pad(np.where(p, 255, 0).astype(np.uint8) if p.dtype == bool else np.asarray(p),
                            ((0, big[0]-p.shape[0]), (0, big[1]-p.shape[1])), constant_values=128) for p in picks]
        if a.job == 'light':   # what the lens saw, before the lab
            im = Image.fromarray((np.concatenate(picks, 1)*255).astype(np.uint8))
            im = im.resize((im.width*a.scale, im.height*a.scale), 0)
        else:
            im = sheet(picks, a.columns or (len(a.at.split(',')) if a.at else a.n), a.scale)
        dest = out.with_suffix('.png')
        im.save(dest)
        print(dest, im.size)
        return
    if a.job == 'stats':
        # Boil is the share of the panel that flips between frames. A held shot
        # should stay under 2 percent, a tracking shot under 8.
        stage = Stage(path)
        for k in lines:
            f = print_film(path, only=k, stage=stage, ARG=a.arg)
            f = f if f.dtype == bool else f == 255
            if len(f) < 2:
                continue
            flips = (f[1:] != f[:-1]).mean((1, 2))*100
            size = f.shape[1]*f.shape[2]//8
            raw = np.packbits(f.reshape(len(f), -1, 8, f.shape[2]), axis=2, bitorder='little').tobytes()
            cost = len(reel.encode(raw, size, 'kind' in shots[k][1])[0])/len(f)
            print(f'{shots[k][1].get("name", "shot %d" % k)}: {len(f)} frames, white {f.mean()*100:.0f}% ({f.mean((1,2)).min()*100:.0f}..'
                  f'{f.mean((1,2)).max()*100:.0f}), boil {flips.mean():.1f}% (worst {flips.max():.1f} at frame {flips.argmax()+1}), {cost:.0f} bytes a frame packed')
        return
    if a.job == 'shoot' and 'kind' in shots[0][1]:
        return shoot_strips(path, Stage(path), shots, lines)
    frames = print_film(path, only=lines[0] if a.only else a.shot, ARG=a.arg)
    if a.job == 'shoot':
        dest = ART/'films'/(path.stem+'.png')
        save_strip(frames, dest)
        print(dest, len(frames), 'frames', dest.stat().st_size, 'bytes')
    else:
        ims = [Image.fromarray(np.where(f, 255, 0).astype(np.uint8) if f.dtype == bool else f).resize((f.shape[1]*4, f.shape[0]*4), 0).convert('P') for f in frames[::2]]
        ims[0].save(out.with_suffix('.gif'), save_all=True, append_images=ims[1:], duration=64, loop=0)
        print(out.with_suffix('.gif'), len(frames), 'frames')


if __name__ == '__main__':
    main()

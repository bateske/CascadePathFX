"""The loading screen's pictures: the company on the road, and the wheel that comes off.

    python tools/saloon/road.py            puts every frame, and the game's letters, into docs/arcade/road.js
    python tools/saloon/road.py proof      a few frames on a sheet, build/saloon/road-proof.png

Drawn with the game's own studio, so it has the game's oxen and the game's people, pixel for pixel."""
import base64
import re
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path[:0] = [str(ROOT/'tools/studio'), str(ROOT/'tools')]
import book
import lab
import studio

W, H, WALK, WHEEL, FPS = 192, 43, 64, 95, 15.625
ORDER = (0, 1, 4, 3, 5, 2)     # who stands in front of whom: team, lead, child, mother, wheel, boy


def layers(stage, shot, frames):
    """One sprite a layer: 255 lit, 0 dark, 128 nothing there."""
    out = {}
    for arg in ORDER:
        light = np.stack([stage.expose(FRAME=i, SHOT=shot, ARG=arg, T=i/FPS, U=i/WALK/4 if shot == 0 else 0., SEC=1., FILM=0., GAIN=1., LIFT=0.) for i in frames])
        out[arg] = lab.cut_out(light[..., 0], light[..., 3], None, sharp=.8, hold=.05 if len(frames) > 9 else 0, crumb=3)
    return out


def lay(parts):
    """Over one another, a black pixel between."""
    first = parts[ORDER[0]]
    pic = np.zeros(first.shape, bool)
    for arg in ORDER:
        a = parts[arg]
        solid = a != 128
        round_ = ndimage.binary_dilation(solid, ndimage.generate_binary_structure(2, 1)[None])
        pic = np.where(solid, a == 255, pic & ~round_)
    return pic


def main():
    stage = studio.Stage(HERE/'road.glsl', W, H)
    if 'proof' in sys.argv:
        at = [float(x) for x in sys.argv[2].split(',')] if len(sys.argv) > 2 else [0, .15, .35, .6, .9, 1.3, 1.7, 2.1, 2.5, 2.9, 3.3, 3.8, 4.3, 4.6, 4.8, 5.0, 5.2, 5.5]
        pics = [*lay(layers(stage, 0, [0, 16, 32, 48])), *lay(layers(stage, 1, [round(t*FPS) for t in at]))]
        studio.sheet(np.stack(pics), 2, 5).save(ROOT/'build/saloon/road-proof.png')
        return
    pics = np.concatenate([lay(layers(stage, 0, range(WALK))), lay(layers(stage, 1, range(WHEEL)))])
    n, strip = len(pics), ROOT/'build/saloon/road.png'
    Image.fromarray(np.where(pics.reshape(n*H, W), 255, 0).astype(np.uint8)).convert('1').save(strip, optimize=True)
    page = ROOT/'docs/arcade/road.js'
    text = page.read_text(encoding='utf-8')
    letters = ', '.join(f"'{c}': [{', '.join(book.glyphs[c])}]" for c in dict.fromkeys('LOADING%0123456789'))
    text = re.sub(r"const FRAMES = '[^']*';", lambda _: f"const FRAMES = '{base64.b64encode(strip.read_bytes()).decode()}';", text)
    text = re.sub(r'const LETTERS = \{[^}]*\};', lambda _: f'const LETTERS = {{{letters}}};', text)
    page.write_text(text, encoding='utf-8', newline='\n')
    print(n, 'frames', strip.stat().st_size, 'bytes')


main()

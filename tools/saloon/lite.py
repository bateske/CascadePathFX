"""The saloon's pictures as a phone gets them: python tools/saloon/lite.py

A phone that draws a small picture from a large one has to unpack the large one first, and that is what throws the page
out: a light map of 2048 x 2048 takes 16 MB for a moment, however small it is used. So the small ones are made here, and
on a phone nothing larger than what stays is ever unpacked. They lie in docs/arcade/saloon/lite under the names of the
large ones (larder.js looks there). Run it again after texture.py, bake.mjs, cards.py, notebook.py, board.py or carve.py,
and lite.mjs for the building itself.
"""
import pathlib
import numpy as np
from concurrent.futures import ThreadPoolExecutor
from PIL import Image

FROM = pathlib.Path(__file__).resolve().parents[2] / 'docs/arcade/saloon'
OUT = FROM / 'lite'


def read(name):
    return np.asarray(Image.open(FROM / name).convert('RGB')).astype(np.float32) / 255


def shrink(a, n):
    h, w = a.shape[0] // n, a.shape[1] // n
    return a[:h * n, :w * n].reshape(h, n, w, n, -1).mean((1, 3))


def put(name, a, quality):
    f = OUT / name
    f.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(np.clip(a * 255 + .5, 0, 255).astype(np.uint8)).save(f, quality=quality, method=6, use_sharp_yuv=True)


def linear(c):
    return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)


def srgb(c):
    return np.where(c <= .0031308, c * 12.92, 1.055 * np.maximum(c, 1e-9) ** (1 / 2.4) - .055)


def light(name):
    """A quarter of the size. Only the inner four of every sixteen points count: the strips of the map lie so close
    together that the outer ones would bring in the light of the board next door."""
    a = read(name)
    put(name, shrink(np.concatenate([a[i::4, j::4][:, :, None] for i in (1, 2) for j in (1, 2)], 2).reshape(a.shape[0] // 4, a.shape[1] // 4, 4, 3).mean(2), 1), 92)


def colour(name):
    a = read(name)
    put(name, srgb(shrink(linear(a), a.shape[0] // 256)), 88)


def relief(name):
    """Slope, roughness and height lie side by side in one picture, four quarters, and stay apart."""
    a = read(name)
    put(name, shrink(a, a.shape[0] // 512), 84)


def plain(name, n, quality, gamma=True):
    a = read(name)
    put(name, srgb(shrink(linear(a), n)) if gamma else shrink(a, n), quality)


def smaller(name, k, quality):
    """By any measure. What a dot says is no colour but a depth or a slope, so nothing is turned into light first."""
    p = Image.open(FROM / name).convert('RGB')
    f = OUT / name
    f.parent.mkdir(parents=True, exist_ok=True)
    p.resize((round(p.width * k), round(p.height * k)), Image.BOX).save(f, quality=quality, method=6, use_sharp_yuv=True)


def main():
    todo = []
    for f in sorted((FROM / 'light').glob('*.webp')):
        todo.append((light, f'light/{f.name}'))
    for f in sorted((FROM / 'tex').glob('*.webp')):
        n = f'tex/{f.name}'
        if f.name.startswith('wide-'):
            continue
        if f.name.startswith(('sky-', 'view-')):
            todo.append((plain, n, 2, 90, False))  # the light of the sky is packed in there, not a colour
        elif f.name in ('board.webp', 'carve.webp'):
            todo.append((smaller, n, .375, 92))
        else:
            todo.append((relief if f.name.endswith('-d.webp') else colour, n))
    for f in sorted((FROM / 'cards').glob('*.webp')):
        todo.append((smaller, f'cards/{f.name}', .43, 86))
    for f in sorted((FROM / 'notebook').glob('*.webp')):
        todo.append((smaller, f'notebook/{f.name}', 3 / 7, 82))
    with ThreadPoolExecutor(8) as pool:
        for job in [pool.submit(f, *a) for f, *a in todo]:
            job.result()
    for d in ('light', 'tex', 'cards', 'notebook'):
        files = list((OUT / d).glob('*.webp'))
        print(f'{d}: {len(files)} pictures, {sum(f.stat().st_size for f in files) / 1e6:.2f} MB, the largest {max(Image.open(f).size for f in files)}')


if __name__ == '__main__':
    main()

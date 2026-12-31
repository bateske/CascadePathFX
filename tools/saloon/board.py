"""Draw the copper of the Arduboy's circuit board: python tools/saloon/board.py

boy.py has taken it out of the maker's own model (build/saloon/board.npz). Red is copper under the solder
mask, green is bare metal: pads, vias, and what the chips stand on, blue the traces alone, without the areas
that are copper all over. The picture covers the whole case.
"""
from pathlib import Path

import cv2
import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
WIDE, HIGH, W, H, FINE = 53.68, 85.6, 1024, 1632, 4


def sheet(tris):
    im = np.zeros((H*FINE//2, W*FINE//2), np.uint8); kx, ky = im.shape[1]/WIDE, im.shape[0]/HIGH
    p = np.stack([(tris[..., 0] + WIDE/2)*kx - .5, (HIGH - tris[..., 1])*ky - .5], -1)
    for q in np.round(p*256).astype(np.int32):
        cv2.fillConvexPoly(im, q, 255, cv2.LINE_8, 8)
    return cv2.resize(im, (W, H), interpolation=cv2.INTER_AREA)


d = np.load(ROOT / 'build/saloon/board.npz')
copper = np.maximum(sheet(d['Body2']), sheet(d['Body1_016'])); bare = np.maximum.reduce([sheet(d[k]) for k in ('Body4', 'Body3', 'CopperHoles')])
disc = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (11, 11)); pad = cv2.dilate(bare, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5)))
trace = np.where(pad > 90, 0, cv2.subtract(copper, cv2.morphologyEx(copper, cv2.MORPH_OPEN, disc)))
out = ROOT / 'docs/arcade/saloon/tex/board.webp'
Image.fromarray(np.stack([copper, bare, trace], -1)).save(out, quality=88, method=6)
print(out.stat().st_size, 'bytes')

"""The darkroom. Every sample arrives already cut to black or white.

The lab only decides which side each OLED pixel falls on. There is no
dithering, stipple or halftone anywhere: a pixel is lit when most of it is.
Edges get a small accent so thin highlights survive, pixels hold until the
light has clearly crossed over, and crumbs too small to be a shape are swept
up unless the shot says they are stars, sparks or rain.
"""
import numpy as np
from scipy import ndimage


def soft(a):
    """3x3 tent in the picture plane."""
    p = np.pad(a, ((0, 0), (1, 1), (1, 1)), 'edge')
    p = (p[:, :-2]+2*p[:, 1:-1]+p[:, 2:])/4
    return (p[:, :, :-2]+2*p[:, :, 1:-1]+p[:, :, 2:])/4


FLAT = np.zeros((3, 3, 3), int)
FLAT[1] = 1          # neighbours within a frame, never from one frame to the next


def sweep(a, keep, crumb):
    """Fill marks smaller than `crumb` pixels, black or white, into what surrounds them."""
    out = a.copy()
    for side in (True, False):
        names, count = ndimage.label(out == side, FLAT)
        if count:
            size = np.bincount(names.ravel())
            flagged = np.bincount(names.ravel(), keep.ravel()) > 0
            small = (size < crumb) & ~flagged
            small[0] = False
            out[small[names]] = not side
    return out


def cut_out(cover, body, edge, **o):
    """A sprite: 255 lit, 0 dark, 128 clear, with a one-pixel outline in white or black."""
    lit = develop(cover, np.zeros_like(cover), **o)
    solid = develop(body, np.zeros_like(body), **dict(o, sharp=.3, hold=0))
    lit &= solid
    art = np.where(solid, np.where(lit, 255, 0), 128).astype(np.uint8)
    if edge is not None:
        rim = (ndimage.binary_dilation(solid, np.ones((1, 3, 3), bool)) & ~solid)
        art[rim] = 255 if edge else 0
    return art


def develop(cover, speck, sharp=.6, hold=.05, crumb=5, loop=False):
    """cover and speck are (frames, height, width). Returns booleans, True is lit."""
    n = len(cover)
    margin = cover+sharp*(cover-soft(cover))-.5
    out = np.empty(cover.shape, bool)
    last = margin[0] > 0
    for k in range(-min(n, 24) if loop else 0, n):
        last = margin[k % n]+np.where(last, hold, -hold) > 0
        if k >= 0:
            out[k] = last
    return sweep(out, speck > .5, crumb) if crumb > 1 else out

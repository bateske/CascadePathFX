"""Reel codec. Picture data the ATmega32U4 can unspool straight from the FX chip.

The panel is page-major, so one byte is a column of eight pixels and scenery
that slides sideways repeats itself byte for byte. The decoder needs no work
RAM: earlier footage on the flash chip is the dictionary, the framebuffer is
the previous frame.

    00nnnnnn          leave n+1 bytes of the screen as they are
    01nnnnnn          n+1 literal bytes follow
    10vnnnnn          n+2 bytes of 00 (v=0) or FF (v=1)
    11nnnnnn lo hi    n+4 bytes from this many bytes before the op

Films start from a black screen and each frame builds on the last. Loops that
can be entered anywhere (road, side view, incidents) are drawn on a cleared
panel, so "leave alone" means black and every frame stands by itself.
"""
import numpy as np
from numba import njit

WINDOW = 65535


@njit(cache=True)
def _encode(raw, frames, size, standalone, out, starts, head, prev, depth):
    """raw is (frames*size). Fills out, returns the byte count."""
    n = 0
    seen = 0                       # stream bytes already entered in the hash chains
    mask = head.shape[0]-1
    ring = prev.shape[0]
    INF = 1 << 28
    cost = np.empty(size+1, np.int64)      # cheapest way to finish from i, op boundary at i
    lit = np.empty(size+1, np.int64)       # the same with a literal run already open at i
    kind = np.empty(size+1, np.int64)
    length = np.empty(size+1, np.int64)
    source = np.empty(size+1, np.int64)
    litlen = np.empty(size+1, np.int64)
    zero = np.zeros(size, np.uint8)
    for f in range(frames):
        starts[f] = n
        cur = raw[f*size:(f+1)*size]
        old = zero if standalone or f == 0 else raw[(f-1)*size:f*size]
        # Everything on the reel before this frame can be quoted.
        while seen+4 <= n:
            h = ((int(out[seen]) | int(out[seen+1]) << 8 | int(out[seen+2]) << 16 | int(out[seen+3]) << 24)*2654435761 >> 12) & mask
            prev[seen % ring] = head[h]
            head[h] = seen
            seen += 1
        cost[size] = 0
        lit[size] = 0
        litlen[size] = 0
        keep = 0
        run = 0
        for i in range(size-1, -1, -1):
            keep = keep+1 if cur[i] == old[i] else 0
            run = run+1 if i+1 < size and cur[i] == cur[i+1] else 1
            best, k, l, s = INF, 0, 0, 0
            if keep:
                m = min(keep, 64)
                c = 1+cost[i+m]
                if c < best:
                    best, k, l = c, 0, m
            if run >= 2 and (cur[i] == 0 or cur[i] == 255):
                m = min(run, 33)
                c = 1+cost[i+m]
                if c < best:
                    best, k, l = c, 2, m
            if i+4 <= size:
                h = ((int(cur[i]) | int(cur[i+1]) << 8 | int(cur[i+2]) << 16 | int(cur[i+3]) << 24)*2654435761 >> 12) & mask
                p = head[h]
                tries = 0
                top = min(67, size-i)
                found = 3
                while p >= 0 and n+size+64-p < WINDOW and tries < depth:
                    m = 0
                    while m < top and p+m < n and out[p+m] == cur[i+m]:
                        m += 1
                    if m > found:
                        for q in range(max(4, found+1), m+1):
                            c = 3+cost[i+q]
                            if c < best:
                                best, k, l, s = c, 3, q, p
                        found = m
                        if m == top:
                            break
                    q = prev[p % ring]
                    if q >= p:
                        break
                    p = q
                    tries += 1
            # Open a literal run here (one header byte) or extend the one that is open.
            j = litlen[i+1]+1 if lit[i+1] <= cost[i+1] else 1
            c = 1+min(lit[i+1], cost[i+1])
            if j > 64:
                j, c = 1, 1+cost[i+1]
            lit[i] = c
            litlen[i] = j
            if c+1 < best:
                best, k, l = c+1, 1, j
            cost[i], kind[i], length[i], source[i] = best, k, l, s
        i = 0
        while i < size:
            k, l = kind[i], length[i]
            if k == 0:
                out[n] = l-1
                n += 1
            elif k == 1:
                out[n] = 64+l-1
                n += 1
                out[n:n+l] = cur[i:i+l]
                n += l
            elif k == 2:
                out[n] = 128+(32 if cur[i] else 0)+l-2
                n += 1
            else:
                d = n-source[i]
                out[n] = 192+l-4
                out[n+1] = d & 255
                out[n+2] = d >> 8
                n += 3
            i += l
    return n


def encode(raw, size, standalone, depth=400):
    """Bytes of equal frames in, (reel bytes, start offset of each frame) out."""
    raw = np.frombuffer(raw, np.uint8)
    frames = len(raw)//size
    assert frames*size == len(raw)
    out = np.zeros(len(raw)+len(raw)//32+1024, np.uint8)
    starts = np.zeros(frames, np.int64)
    head = np.full(1 << 16, -1, np.int64)
    prev = np.full(1 << 17, -1, np.int64)
    n = _encode(raw, frames, size, standalone, out, starts, head, prev, depth)
    return out[:n].tobytes(), starts


def decode(reel, start, screen):
    """What the handheld does, for tests. Returns the next offset."""
    p, i = int(start), 0
    while i < len(screen):
        at, op = p, reel[p]
        p += 1
        if op < 64:
            i += op+1
        elif op < 128:
            n = op-63
            screen[i:i+n] = reel[p:p+n]
            p += n
            i += n
        elif op < 192:
            n = (op & 31)+2
            screen[i:i+n] = (b'\xff' if op & 32 else b'\0')*n
            i += n
        else:
            n = op-188
            q = at-(reel[p] | reel[p+1] << 8)
            screen[i:i+n] = reel[q:q+n]
            p += 2
            i += n
    assert i == len(screen)
    return p


def verify(raw, size, reel, starts, standalone):
    screen = bytearray(size)
    for f, s in enumerate(starts):
        if standalone:
            screen = bytearray(size)
        decode(reel, s, screen)
        assert screen == raw[f*size:(f+1)*size], f'frame {f} damaged'

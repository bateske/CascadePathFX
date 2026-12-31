"""The engraver's hand: lines that run over a form, swell with its shadow and never touch.

Used by cards.py. Everything here works on a plate of floats, 0 paper and 1 ink.
"""
import numpy as np
from numba import njit


@njit(cache=True)
def _segment(ink, x0, y0, x1, y1, w0, w1, v):
    """One tapering piece of a line. v > 0 lays ink, v < 0 scrapes the plate clean."""
    h, w = ink.shape
    r = max(w0, w1)*.5+1.
    xa, xb = int(max(0, min(x0, x1)-r)), int(min(w-1, max(x0, x1)+r+1))
    ya, yb = int(max(0, min(y0, y1)-r)), int(min(h-1, max(y0, y1)+r+1))
    dx, dy = x1-x0, y1-y0
    L = dx*dx+dy*dy
    for y in range(ya, yb+1):
        for x in range(xa, xb+1):
            t = 0. if L < 1e-9 else ((x-x0)*dx+(y-y0)*dy)/L
            t = 0. if t < 0. else 1. if t > 1. else t
            ex, ey = x-x0-dx*t, y-y0-dy*t
            rad = .5*(w0+(w1-w0)*t)
            c = rad+.5-np.sqrt(ex*ex+ey*ey)
            if rad < .5:
                c = min(c, rad*2.)
            if c <= 0.:
                continue
            c = min(c, 1.)
            if v > 0.:
                ink[y, x] = max(ink[y, x], c*v)
            else:
                ink[y, x] *= 1.-c*-v


@njit(cache=True)
def _stamp(occ, lab, x, y, r, mine, line):
    h, w = occ.shape
    R = int(r+1)
    xi, yi = int(x), int(y)
    for j in range(max(0, yi-R), min(h, yi+R+1)):
        for i in range(max(0, xi-R), min(w, xi+R+1)):
            if lab[j, i] == mine and (i-x)*(i-x)+(j-y)*(j-y) <= r*r and occ[j, i] == 0:
                occ[j, i] = line


@njit(cache=True)
def _trace(wx, wy, lab, dark, near, sep, x, y, sign, line, xs, ys, low, high):
    """Follow the form from a seed until it ends, turns sharply, or meets another line."""
    h, w = lab.shape
    mine = lab[int(y), int(x)]
    n = 0
    px = wx[int(y), int(x)]*sign
    py = wy[int(y), int(x)]*sign
    out = 0
    while n < xs.shape[0]:
        xi, yi = int(x), int(y)
        if xi < 1 or yi < 1 or xi >= w-1 or yi >= h-1 or lab[yi, xi] != mine:
            break
        o = near[yi, xi]
        if o != 0 and o != line:
            break
        if dark[yi, xi] < low or dark[yi, xi] > high:
            out += 1
            if out > 8:
                break
        else:
            out = 0
        dx, dy = wx[yi, xi], wy[yi, xi]
        d = dx*px+dy*py
        if d < 0.:
            dx, dy, d = -dx, -dy, -d
        if d < .55 and n > 0:
            break
        px, py = px*.55+dx*.45, py*.55+dy*.45
        k = np.sqrt(px*px+py*py)+1e-9
        px, py = px/k, py/k
        xs[n], ys[n] = x, y
        n += 1
        x += px*1.5
        y += py*1.5
    return n


@njit(cache=True)
def cut(ink, wx, wy, lab, dark, sep, width, low, high, seed, jitter, dash):
    """Cover the plate with lines `sep` apart, each `width` wide where it passes."""
    np.random.seed(seed)
    h, w = lab.shape
    far = np.zeros((h, w), np.int32)        # no new line may start here
    near = np.zeros((h, w), np.int32)       # no line may run through here
    cap = 2600
    ax, ay, bx, by = np.zeros(cap), np.zeros(cap), np.zeros(cap), np.zeros(cap)
    qx, qy = np.zeros(cap*2), np.zeros(cap*2)
    line = 0
    # seeds wait in a ring; when it runs dry the plate is searched for a bare place
    ring = 1 << 21
    sx, sy = np.zeros(ring, np.float32), np.zeros(ring, np.float32)
    head = tail = 0
    scan = 0
    total = h*w
    stride = 7919*2+1                      # visits every sample once, in no visible order
    while True:
        if head != tail:
            x, y = float(sx[head]), float(sy[head])
            head = (head+1) % ring
        else:
            while scan < total:
                k = (scan*stride) % total
                scan += 1
                yi, xi = k//w, k % w
                if lab[yi, xi] >= 0 and far[yi, xi] == 0 and low <= dark[yi, xi] <= high:
                    break
            else:
                break
            x, y = float(xi), float(yi)
        xi, yi = int(x), int(y)
        if xi < 1 or yi < 1 or xi >= w-1 or yi >= h-1 or lab[yi, xi] < 0 or far[yi, xi] != 0 or not (low <= dark[yi, xi] <= high):
            continue
        line += 1
        na = _trace(wx, wy, lab, dark, near, sep, x, y, 1., line, ax, ay, low, high)
        nb = _trace(wx, wy, lab, dark, near, sep, x, y, -1., line, bx, by, low, high)
        n = 0
        for i in range(nb-1, 0, -1):
            qx[n], qy[n] = bx[i], by[i]
            n += 1
        for i in range(na):
            qx[n], qy[n] = ax[i], ay[i]
            n += 1
        mine = lab[yi, xi]
        for i in range(n):
            s = sep[int(qy[i]), int(qx[i])]
            _stamp(far, lab, qx[i], qy[i], s*.93, mine, line)
            _stamp(near, lab, qx[i], qy[i], s*.52, mine, line)
        if n < 3:
            continue
        s0 = sep[yi, xi]
        taper = max(3., s0*1.2/1.5)
        wob = np.random.random()*6.28
        lift = .93+.14*np.random.random()
        phase = np.random.random()*40.
        last = 0.
        for i in range(n):
            X, Y = int(qx[i]), int(qy[i])
            e = min(1., (min(i, n-1-i)+1.2)/taper)
            v = width[Y, X]*e*lift*(1.+.10*np.sin(i*.11+wob))
            if dash > 0. and dark[Y, X] < dash:       # in the light a line breaks into dashes
                s = sep[Y, X]
                f = ((i*1.5+phase) % (s*4.5))/(s*4.5)
                if f > .30+.70*(dark[Y, X]-low)/max(dash-low, 1e-3):
                    v = 0.
            if i > 0 and (v > .12 or last > .12):
                jx = jitter*np.sin(i*.043+wob*2.)
                _segment(ink, qx[i-1]+jx, qy[i-1]+jx, qx[i]+jx, qy[i]+jx, last, v, 1.)
            last = v
            # offer places on both sides for the next lines
            s = sep[Y, X]
            if i % max(2, int(s*.8)) == 0:
                dx, dy = wx[Y, X], wy[Y, X]
                for sg in (-1., 1.):
                    cx, cy = qx[i]-dy*s*sg, qy[i]+dx*s*sg
                    ci, cj = int(cx), int(cy)
                    if 1 <= ci < w-1 and 1 <= cj < h-1 and far[cj, ci] == 0 and lab[cj, ci] == mine and (tail+1) % ring != head:
                        sx[tail], sy[tail] = cx, cy
                        tail = (tail+1) % ring
    return line


@njit(cache=True)
def rule(ink, dark, on, pitch, seed, most, slope):
    """A machine-ruled sky: dead straight lines, swelling with the tone."""
    np.random.seed(seed)
    h, w = ink.shape
    y = pitch*.5-abs(slope)*w
    while y < h+abs(slope)*w:
        a, b = np.random.random()*6.28, np.random.random()*6.28
        lift = .92+.16*np.random.random()
        last = 0.
        for x in range(1, w, 2):
            Y = y+slope*x+.35*np.sin(x*.0021+a)
            yi = int(Y)
            v = 0.
            if 0 <= yi < h and on[yi, x]:
                d = dark[yi, x]
                v = pitch*min(most, d)*lift*(1.+.06*np.sin(x*.013+b)) if d > .035 else 0.
            if v > .12 or last > .12:
                _segment(ink, x-2, Y, x, Y, last, v, 1.)
            last = v
        y += pitch


@njit(cache=True)
def blades(ink, X, Y, H, S, seed):
    """Tufts of grass, from the far ones to the near ones: a few cuts of light, then the ink."""
    np.random.seed(seed)
    for k in range(len(X)):
        x, y, H_ = X[k], Y[k], H[k]
        n = int(4+np.random.random()*4+S[k]*4)
        lean = (np.random.random()-.42)*.5
        for g in range(n*2 if H_ > 14 else n):
            light = H_ > 14 and g < n
            bx = x+(np.random.random()-.5)*H_*.55
            a = lean+(np.random.random()-.5)*1.1+(bx-x)/H_*.9
            L = H_*(.45+.6*np.random.random())
            curl = a*(.5+.9*np.random.random())
            wd = max(1.5, H_*(.040 if light else .052))*(.8+.4*np.random.random())
            last = wd
            ox, oy = bx, y+(np.random.random()-.5)*H_*.10
            m = max(3, int(L/5))
            px, py = ox, oy
            for i in range(1, m+1):
                u = i/m
                cx = ox+L*(a*u*.6+curl*u*u*.55)
                cy = oy-L*u*(1.-.18*abs(a)*u)
                v = wd*(1.-u)**.8
                _segment(ink, px, py, cx, cy, last, v, -.92 if light else 1.)
                px, py, last = cx, cy, v
    return 0


@njit(cache=True)
def leaves(ink, X, Y, R, V, seed):
    """Little hooked strokes, the way an engraver writes a tree."""
    np.random.seed(seed)
    for k in range(len(X)):
        a = np.random.random()*6.283
        r = R[k]
        turn = (1.4+1.6*np.random.random())*(1. if np.random.random() < .5 else -1.)
        px, py = X[k], Y[k]
        last = V[k]*.4
        for i in range(1, 6):
            u = i/5.
            b = a+turn*u
            cx, cy = px+np.cos(b)*r*.42, py+np.sin(b)*r*.30
            v = V[k]*(.45+.9*np.sin(3.1416*u))
            _segment(ink, px, py, cx, cy, last, v, 1.)
            px, py, last = cx, cy, v
    return 0

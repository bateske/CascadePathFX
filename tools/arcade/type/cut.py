"""Cut the wood type: a fat Antique of our own, after the title of the game.

    python tools/arcade/type/cut.py                    CascadeWood.ttf here and CascadeWood.woff in docs/arcade
    python tools/arcade/type/cut.py proof out.png      also sets a proof sheet

Every letter is drawn as a joiner would: blocks and bowls are glued on (add) and
counters are cut out (cut). A letter is a function of the case it belongs to, so
the small capitals are drawn again with stouter stems and not merely shrunk.
Units: 1000 to the em, y up, capitals 700 high. Lower case letters are the small
capitals. The capitals sit exactly in the middle of the line, 900 above to 200 below.
"""
import sys
from pathlib import Path

import numpy as np
from fontTools.cu2qu import curve_to_quadratic
from fontTools.feaLib.builder import addOpenTypeFeaturesFromString
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.ttLib import TTFont, newTable
from fontTools.ttLib.tables._k_e_r_n import KernTable_format_0
from shapely.geometry import Polygon
from shapely.geometry.polygon import orient
from shapely.ops import unary_union

HERE = Path(__file__).resolve().parent
SITE = HERE.parents[2]/'docs/arcade'
UP, DOWN = 900, 200


# ---- the bench: curves in, curves out ----------------------------------
class Block:
    """Pieces glued and cut in order. The curves survive the saw: see outline()."""
    N = 40

    def __init__(self):
        self.shape, self.segs = Polygon(), []

    def ring(self, path):
        """path: a start point, then points (lines) or triples of points (cubics)."""
        at, pts = np.array(path[0], float), []
        for step in list(path[1:])+[path[0]]:
            if np.ndim(step) == 1:
                b = np.array(step, float)
                if np.hypot(*(b-at)) < 1e-6:
                    continue
                self.segs.append(np.array([at, at+(b-at)/3, b-(b-at)/3, b]))
                pts.append(at[None])
            else:
                c = np.array([at, *step], float)
                b, t = c[3], np.linspace(0, 1, self.N+1)[:-1, None]
                self.segs.append(c)
                pts.append((1-t)**3*c[0]+3*t*(1-t)**2*c[1]+3*t*t*(1-t)*c[2]+t**3*c[3])
            at = b
        return Polygon(np.concatenate(pts)).buffer(0)

    def add(self, *paths):
        self.shape = unary_union([self.shape]+[self.ring(p) for p in paths])
        return self

    def cut(self, *paths):
        self.shape = self.shape.difference(unary_union([self.ring(p) for p in paths]))
        return self

    def outline(self):
        """The rings of the finished shape as lines and pieces of the cubics it was made from."""
        A, B, seg, t0 = [], [], [], []
        for i, c in enumerate(self.segs):
            line = np.allclose(c[1], c[0]+(c[3]-c[0])/3)
            n = 1 if line else self.N
            t = np.linspace(0, 1, n+1)[:, None]
            p = (1-t)**3*c[0]+3*t*(1-t)**2*c[1]+3*t*t*(1-t)*c[2]+t**3*c[3]
            A.append(p[:-1]); B.append(p[1:]); seg += [i]*n; t0 += [(k/n, 1/n) for k in range(n)]
        A, B, seg, t0 = np.concatenate(A), np.concatenate(B), np.array(seg), np.array(t0)
        L2 = ((B-A)**2).sum(1)
        polys = getattr(self.shape, 'geoms', [self.shape])
        rings = []
        for g in polys:
            if g.area < 30:
                continue
            g = orient(g, -1.)
            for r in [g.exterior, *g.interiors]:
                p = np.array(r.coords)[:-1]
                q = np.roll(p, -1, 0)
                keep = np.hypot(*(q-p).T) > 1e-7
                p = p[keep]
                q = np.roll(p, -1, 0)
                runs = []
                for a, b in zip(p, q):
                    m = (a+b)/2
                    u = np.clip(((m-A)*(B-A)).sum(1)/L2, 0, 1)
                    d = ((A+u[:, None]*(B-A)-m)**2).sum(1)+1e-9*np.abs(u-.5)
                    k = int(d.argmin())
                    ta, tb = (t0[k, 0]+t0[k, 1]*np.clip(((v-A[k])*(B[k]-A[k])).sum()/L2[k], 0, 1) for v in (a, b))
                    if runs and runs[-1][0] == seg[k] and (runs[-1][2] < runs[-1][1]) == (tb < ta):
                        runs[-1][2], runs[-1][4] = tb, b
                    else:
                        runs.append([seg[k], ta, tb, a, b])
                if len(runs) > 1 and runs[0][0] == runs[-1][0] and (runs[0][2] < runs[0][1]) == (runs[-1][2] < runs[-1][1]):
                    last = runs.pop()
                    runs[0][1], runs[0][3] = last[1], last[3]
                rings.append([self.piece(*x) for x in runs])
        return rings

    def piece(self, i, a, b, start, end):
        c = self.segs[i]
        if np.allclose(c[1], c[0]+(c[3]-c[0])/3):
            return [start, end]

        def at(u, v, w):                                     # the blossom of the cubic
            p = [c[k]+(c[k+1]-c[k])*u for k in range(3)]
            p = [p[k]+(p[k+1]-p[k])*v for k in range(2)]
            return p[0]+(p[1]-p[0])*w
        return [start, at(a, a, b)+(start-at(a, a, a)), at(a, b, b)+(end-at(b, b, b)), end]

    def glyph(self, dx):
        pen, n = TTGlyphPen(None), lambda p: (round(p[0]+dx), round(p[1]))
        for ring in self.outline():
            pts = [n(ring[0][0])]
            pen.moveTo(pts[0])
            for s in ring:
                if n(s[-1]) == n(s[0]):
                    continue
                if len(s) == 2:
                    pen.lineTo(n(s[1]))
                else:
                    q = curve_to_quadratic([tuple(p) for p in s], .7)
                    pen.qCurveTo(*[n(p) for p in q[1:]])
            pen.closePath()
        return pen.glyph()


def box(x0, y0, x1, y1):
    return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]


def oval(x0, y0, x1, y1, k=.60, ky=None, x=None, y=None):
    """Four quarters. k .55 is an ellipse, more is squarer. x, y: where the extremes sit."""
    ky = ky or k
    x, y = (x0+x1)/2 if x is None else x, (y0+y1)/2 if y is None else y
    return [(x, y0), ((x+(x1-x)*k, y0), (x1, y-(y-y0)*ky), (x1, y)), ((x1, y+(y1-y)*ky), (x+(x1-x)*k, y1), (x, y1)),
            ((x-(x-x0)*k, y1), (x0, y+(y1-y)*ky), (x0, y)), ((x0, y-(y-y0)*ky), (x-(x-x0)*k, y0), (x, y0))]


def dee(x0, y0, x1, y1, xm, k=.60, ky=None):
    """Flat on the left, a bowl on the right that begins at xm."""
    ky, y = ky or k, (y0+y1)/2
    return [(x0, y0), (xm, y0), ((xm+(x1-xm)*k, y0), (x1, y-(y-y0)*ky), (x1, y)),
            ((x1, y+(y1-y)*ky), (xm+(x1-xm)*k, y1), (xm, y1)), (x0, y1)]


def turn(path, cx, cy):
    """Half a turn about a point."""
    f = lambda p: (2*cx-p[0], 2*cy-p[1])
    return [f(s) if np.ndim(s) == 1 else tuple(f(p) for p in s) for s in path]


def move(path, dx, dy=0, k=1.):
    f = lambda p: (p[0]*k+dx, p[1]*k+dy)
    return [f(s) if np.ndim(s) == 1 else tuple(f(p) for p in s) for s in path]


# ---- a case of type ----------------------------------------------------
class Case:
    def __init__(self, H=700, S=174, T=134, B=98, O=42, V=11, k=.94):
        self.H, self.S, self.T, self.B, self.O, self.V, self.k = H, S, T, B, O, V, k
        self.R, self.A = S+16, T*.80            # side and top of a round letter
        self.thin = S*.62                       # the light stroke of A, M, N, U, V, W, X, Y

    def w(self, x):
        return x*self.k


BIG, LOW = Case(), Case(H=560, S=154, T=112, B=84, O=36, V=9, k=.81)
LETTERS = {}


def cutter(chars):
    def note(f):
        for c in chars:
            LETTERS[c] = f
        return f
    return note


def leg(p, x, s, lo=None, hi=None, l=None, r=None):
    """An upright from the baseline to the cap line with a slab at each end wanted."""
    out = [box(x, 0, x+s, p.H)]
    if lo:
        out.append(box(x-lo[0], 0, x+s+lo[1], p.T))
    if hi:
        out.append(box(x-hi[0], p.H-p.T, x+s+hi[1], p.H))
    return out


def slant(x0, y0, x1, y1, s0, s1=None):
    """A stroke from (x0..x0+s0, y0) to (x1..x1+s1, y1)."""
    s1 = s0 if s1 is None else s1
    return [(x0, y0), (x0+s0, y0), (x1+s1, y1), (x1, y1)]


# Each returns the block, its ink width and its bearings (left, right).
E_, R_, F_ = 31, 41, 19           # room beside a slab, a round, an open side


@cutter('A')
def A(p, b):
    H, T, O = p.H, p.T, p.O
    w, a, c = p.w(690), p.thin, p.S+12
    ap0, ap1 = w*.5-p.w(118), w*.5+p.w(108)                         # the flat top
    l0, r1 = p.w(62), w-p.w(58)
    b.add([(l0, 0), (ap0, H), (ap1, H), (r1, 0)])
    ix0, ix1 = l0+a*1.10, r1-c*1.06                                 # inner feet
    # inner lines run parallel to the outer ones
    sl, sr = (ap0-l0)/H, (r1-ap1)/H
    top = (ix1-ix0)/(sl+sr)
    b.cut([(ix0, 0), (ix0+sl*top, top), (ix1, 0)])
    bar = p.H*.262
    b.add([(l0+sl*bar+10, bar), (r1-sr*bar-10, bar), (r1-sr*(bar+p.B)-10, bar+p.B), (l0+sl*(bar+p.B)+10, bar+p.B)])
    b.add(box(0, 0, ix0+p.w(46), T), box(ix1-p.w(40), 0, w, T))
    return w, F_, F_


@cutter('B')
def B(p, b):
    H, T, O, S = p.H, p.T, p.O, p.S
    w, m, j = p.w(604), H*.525, p.B
    b.add(box(0, 0, O+S+20, T), box(0, H-T, O+S+20, H), box(O, 0, O+S, H))
    b.add(dee(O, m-j/2, w-p.w(26), H, w*.50, .58), dee(O, 0, w, m+j/2, w*.52, .58))
    b.cut(dee(O+S, m+j/2, w-p.w(26)-p.R*.94, H-p.A, w*.50, .60), dee(O+S, p.A, w-p.R, m-j/2, w*.52, .60))
    return w, E_, R_-4


@cutter('C')
def C(p, b, g=0):
    H, V = p.H, p.V
    w = p.w(600)
    b.add(oval(0, -V, w+p.w(20), H+V, .60, .58, x=w*.52))
    b.cut(oval(p.R, p.A-V*.5, w-p.w(112), H-p.A+V*.5, .60, .62, x=w*.54))
    lo, hi = H*.335, H*.615
    b.cut([(w*.60, lo+p.w(16)), (w+60, lo-p.w(14)), (w+60, H+60), (w-p.w(108), H+60), (w-p.w(108), hi), (w*.60, hi)])
    b.add(box(w-p.w(122), hi, w-p.w(4), H+V*.4))
    return w, R_, 26


@cutter('D')
def D(p, b):
    H, T, O, S = p.H, p.T, p.O, p.S
    w = p.w(632)
    b.add(box(0, 0, O+S, T), box(0, H-T, O+S, H), dee(O, 0, w, H, w*.47, .60, .60))
    b.cut(dee(O+S, p.A, w-p.R, H-p.A, w*.47, .60, .64))
    return w, E_, R_


def arm(p, x, y0, up, reach, wide):
    """The slab that ends an arm: up +1 rises from it, -1 hangs from it. x is its outer edge."""
    y1 = y0+up*reach
    return [(x, y0), (x, y1), (x-wide*.80, y1), (x-wide*1.12, y0)]


@cutter('EF')
def E(p, b, foot=True):
    H, T, O, S = p.H, p.T, p.O, p.S
    w = p.w(556 if foot else 540)
    tip, drop = p.w(104), H*.170
    m = H*.515 if foot else H*.485
    b.add(*leg(p, O, S, (O, O if not foot else 0), (O, 0)))
    b.add(box(O, H-T, w-p.w(12 if foot else 0), H), arm(p, w-p.w(12 if foot else 0), H-T+1, -1, drop, tip))
    mx = O+S+p.w(188)
    b.add(box(O+S-9, m-p.B*.47, mx-9, m+p.B*.47), box(mx-p.w(76), m-H*.135, mx, m+H*.135))
    if foot:
        b.add(box(O, 0, w, T), arm(p, w, T-1, 1, drop*1.08, tip))
    else:
        b.add(box(O, 0, O+S+p.w(66), T))
    return w, E_, F_+4


@cutter('G')
def G(p, b):
    H, V = p.H, p.V
    w = p.w(656)
    x1, hi, sh = w-p.w(24), H*.625, H*.440
    b.add(oval(0, -V, x1, H+V, .60, .58, x=w*.49))
    b.cut(oval(p.R, p.A-V*.5, x1-p.S*.80, H-p.A+V*.5, .60, .62, x=w*.50))
    b.cut(box(w*.54, sh-9, w+60, hi), box(x1-p.w(28), hi-1, w+60, H+60))
    b.add(box(x1-p.w(150), hi, x1-p.w(28), H+V*.4))
    x = x1-p.S*.96
    b.add(box(x, 0, x1, sh), box(x-p.w(70), sh-p.T*.86, w, sh))
    return w, R_, F_+4


@cutter('H')
def H_(p, b):
    O, S = p.O, p.S
    gap = p.w(172)
    b.add(*leg(p, O, S, (O, O*.92), (O, O*.92)), *leg(p, O+S+gap, S, (O*.92, O), (O*.92, O)))
    b.add(box(O+9, p.H*.5-p.B*.5+6, O+S+gap+9, p.H*.5+p.B*.5+6))
    return 2*O+2*S+gap, E_, E_


@cutter('I')
def I(p, b):
    o = p.O+p.w(12)
    b.add(*leg(p, o, p.S, (o, o), (o, o)))
    return p.S+2*o, E_, E_


@cutter('J')
def J(p, b):
    H, T, O, S, V = p.H, p.T, p.O, p.S, p.V
    w = p.w(500)
    x1 = w-O
    b.add(oval(0, -V, x1, H*.66, .60, .60, x=x1*.47, y=H*.29)).cut(box(-9, H*.29, w, H))
    b.cut(oval(p.w(136), p.A-V*.5, x1-S, H*.60, .60, .60, x=x1*.46, y=H*.29))
    b.add(box(x1-S, H*.29-1, x1, H), box(x1-S-O*1.5, H-T, w, H), box(0, H*.24, p.w(136), H*.405))
    return w, F_+8, E_


@cutter('K')
def K(p, b):
    H, T, O, S = p.H, p.T, p.O, p.S
    w, t = p.w(690), p.thin*1.32
    x0, x1, foot = O+S-20, w-p.w(178), w-p.w(62)
    b.add(slant(foot-S*1.12, 0, O+S-p.w(70), H, S*1.12))              # the leg, sawn off along the arm
    y0 = H*.335
    b.cut([(x0, y0), (x1, H), (x0, H+400), (-400, H+400), (-400, 0), (x0, 0)])
    b.add(slant(x0, y0, x1, H, t))
    b.cut(box(-400, -9, O+S, H+400), box(-400, H, w+400, H+500))
    b.add(*leg(p, O, S, (O, O*.86), (O, O*.86)))
    b.add(box(w-p.w(248), H-T, w-p.w(14), H), box(foot-S*1.12-p.w(36), 0, w, T))
    return w, E_, F_


@cutter('L')
def L(p, b):
    H, T, O, S = p.H, p.T, p.O, p.S
    w = p.w(548)
    b.add(*leg(p, O, S, (O, 0), (O, O*1.2)), box(O, 0, w, T), arm(p, w, T-1, 1, H*.225, p.w(106)))
    return w, E_, F_


@cutter('M')
def M(p, b):
    H, T, O, S = p.H, p.T, p.O, p.S
    w, t = p.w(862), p.thin*.98
    x0, x1 = O*1.1, w-O-S
    v = x0+t+(x1-x0-t)*.555                                          # the point of the V
    a = S*1.08
    b.add([(x0, H), (x0+a*1.02, H), (v+p.w(16), H*.16), (v+p.w(16), 0), (v-p.w(62), 0)], [(x1+20, H), (x1-t*.62, H), (v-p.w(40), 0), (v+p.w(28), 0), (x1+20, H*.80)])
    b.add(*leg(p, x0, t, (x0, O*1.0), None), *leg(p, x1, S, (O*1.0, O), None))
    b.add(box(0, H-T, x0+a*.98, H), box(x1-t*.6, H-T, w, H))
    return w, E_, E_


@cutter('N')
def N(p, b):
    H, T, O, S = p.H, p.T, p.O, p.S
    w, t = p.w(690), p.thin
    x0, x1 = O*1.15, w-O*1.15-t
    b.add(*leg(p, x0, t, (x0, O*1.05), None), box(x1, 0, x1+t, H), box(x1-O*1.05, H-T, w, H))
    b.add([(x0, H), (x0+S*1.12, H), (x1+t, H*.10), (x1+t, 0), (x1+t-S*1.02, 0), (x0, H*.86)], box(0, H-T, x0+S*1.0, H))
    return w, E_, E_


@cutter('O')
def O_(p, b):
    w = p.w(638)
    b.add(oval(0, -p.V, w, p.H+p.V, .60, .59)).cut(oval(p.R, p.A-p.V*.5, w-p.R, p.H-p.A+p.V*.5, .60, .64))
    return w, R_, R_


@cutter('P')
def P(p, b):
    H, T, O, S = p.H, p.T, p.O, p.S
    w, y = p.w(596), H*.375
    b.add(*leg(p, O, S, (O, O+p.w(26)), (O, 0)), dee(O, y, w, H, w*.50, .60))
    b.cut(dee(O+S, y+p.A*.94, w-p.R, H-p.A, w*.50, .60))
    return w, E_, R_-6


@cutter('Q')
def Q(p, b):
    w, H = O_(p, b)[0], p.H
    b.add([(w*.41, H*.285), ((w*.52, H*.285), (w*.60, H*.255), (w*.67, H*.125)), ((w*.72, H*.035), (w*.80, H*.005), (w*1.02, H*.01)),
           (w*1.02, -H*.155), ((w*.74, -H*.175), (w*.58, -H*.125), (w*.50, H*.03)), ((w*.465, H*.095), (w*.44, H*.125), (w*.41, H*.125))])
    return w, R_, R_-8


@cutter('R')
def R(p, b):
    H, T, O, S = p.H, p.T, p.O, p.S
    w, y = p.w(668), H*.40
    b.add(dee(O, y, w-p.w(58), H, w*.45, .60)).cut(dee(O+S, y+p.B*.96, w-p.w(58)-p.R*.96, H-p.A, w*.45, .60))
    b.add(slant(w-p.w(52)-S*1.04, 0, p.w(240), y+H*.112, S*1.04, S*1.06), box(w-p.w(82)-S*1.04, 0, w, T))
    b.add(*leg(p, O, S, (O, O*.86), (O, 0)))
    return w, E_, F_


@cutter('S')
def S(p, b):
    H, V, R, a = p.H, p.V, p.R*.98, p.A
    w = p.w(570)
    x, y = p.w, lambda v: v*H
    b.add([(x(272), H+V), ((x(118), H+V), (x(10), y(.90)), (x(10), y(.715))),                      # over the top and down the left
           ((x(10), y(.55)), (x(96), y(.482)), (x(228), y(.432))),                                  # under the spine
           ((x(334), y(.392)), (w-R, y(.360)), (w-R, y(.262))),
           ((w-R, y(.185)), (x(338), a-V*.5), (x(268), a-V*.5)),                                    # the lower counter
           ((x(186), a-V*.5), (x(136), y(.215)), (x(122), y(.335))),
           (x(60), y(.335)), (x(60), y(.09)), ((x(130), y(.02)), (x(210), -V), (x(300), -V)),
           ((x(462), -V), (w, y(.10)), (w, y(.290))),                                               # round the bottom
           ((w, y(.455)), (x(478), y(.525)), (x(346), y(.572))),                                    # over the spine
           ((x(240), y(.610)), (x(10)+R, y(.640)), (x(10)+R, y(.738))),
           ((x(10)+R, y(.815)), (x(222), H-a+V*.5), (x(294), H-a+V*.5)),                            # the upper counter
           ((x(372), H-a+V*.5), (x(418), y(.79)), (x(432), y(.668))),
           (x(500), y(.668)), (x(500), y(.91)), ((x(436), y(.98)), (x(362), H+V), (x(272), H+V))])
    b.add(box(x(14), -V*.4, x(126), y(.350)), box(w-x(140), y(.655), w-x(28), H+V*.4))
    return w, 28, 30


@cutter('T')
def T(p, b):
    H, t, S = p.H, p.T, p.S
    w = p.w(630)
    x, tip, d = (w-S)/2, p.w(104), H*.205
    b.add(*leg(p, x, S, (p.w(72), p.w(72)), None), box(0, H-t, w, H), arm(p, w, H-t+1, -1, d, tip),
          [(w-q[0], q[1]) for q in arm(p, w, H-t+1, -1, d, tip)])
    return w, F_, F_


@cutter('U')
def U(p, b):
    H, T, O, S, V = p.H, p.T, p.O, p.S, p.V
    w, t = p.w(676), p.thin
    x0, x1, y = O, w-O*1.15, H*.37
    a, c, m = x0+S, x1-t, w*.505
    n = (a+c)/2+4
    b.add([(x0, y), ((x0, y-(y+V)*.60), (m-(m-x0)*.62, -V), (m, -V)), ((m+(x1-m)*.62, -V), (x1, y-(y+V)*.60), (x1, y)), (x1, H), (x0, H)])
    b.cut([(a, y), ((a, y-(y-p.A)*.62), (n-(n-a)*.62, p.A), (n, p.A)), ((n+(c-n)*.62, p.A), (c, y-(y-p.A)*.62), (c, y)), (c, H+9), (a, H+9)])
    b.add(box(0, H-T, a+O*.88, H), box(c-O*1.0, H-T, w, H))
    return w, E_, E_


@cutter('V')
def V(p, b):
    H, T, S = p.H, p.T, p.S
    w, t = p.w(676), p.thin
    x0, x1, m = p.w(54), w-p.w(56), w*.515
    b.add([(x0, H), (x0+S*1.10, H), (m+p.w(12), H*.27), (x1-t*1.06, H), (x1, H), (m+p.w(84), 0), (m-p.w(96), 0)])
    b.add(box(0, H-T, x0+S*1.10+p.w(34), H), box(x1-t*1.06-p.w(48), H-T, w, H))
    return w, F_-4, F_-4


@cutter('W')
def W(p, b):
    H, T, S = p.H, p.T, p.S*.96
    w, t = p.w(984), p.thin*.92
    x0, x1, m, n = p.w(48), w-p.w(50), w*.335, w*.70
    b.add([(x0, H), (x0+S*1.08, H), (m+p.w(24), H*.30), (w*.475, H*.86), (w*.475+S*.5, H*.86), (w*.475+S*.4, H*.62), (m+p.w(76), 0), (m-p.w(86), 0)])
    c = w*.455
    b.add([(c, H), (c+S*1.08, H), (n+p.w(24), H*.30), (x1-t*1.06, H), (x1, H), (n+p.w(76), 0), (n-p.w(86), 0)])
    b.add(box(0, H-T, x0+S*1.08+p.w(26), H), box(x1-t*1.06-p.w(44), H-T, w, H), box(c-p.w(40), H-T, c+S*1.08+p.w(26), H))
    return w, F_-4, F_-4


@cutter('X')
def X(p, b):
    H, T, S = p.H, p.T, p.S*1.06
    w, t = p.w(676), p.thin*1.08
    b.add(slant(w-p.w(52)-S, 0, p.w(52), H, S), slant(p.w(56), 0, w-p.w(66)-t, H, t))
    b.add(box(0, H-T, p.w(52)+S+p.w(30), H), box(w-p.w(66)-t-p.w(46), H-T, w-p.w(8), H))
    b.add(box(p.w(6), 0, p.w(56)+t+p.w(44), T), box(w-p.w(52)-S-p.w(32), 0, w, T))
    return w, F_, F_


@cutter('Y')
def Y(p, b):
    H, T, S = p.H, p.T, p.S
    w, t = p.w(676), p.thin
    x, j = w*.52-S/2, H*.40
    b.add([(p.w(50), H), (p.w(50)+S*1.10, H), (w*.52+p.w(14), H*.52), (w-p.w(56)-t*1.06, H), (w-p.w(56), H), (x+S, j), (x+S, 0), (x, 0), (x, j)])
    b.add(box(0, H-T, p.w(50)+S*1.10+p.w(30), H), box(w-p.w(56)-t*1.06-p.w(46), H-T, w, H), box(x-p.w(66), 0, x+S+p.w(66), T))
    return w, F_-6, F_-6


@cutter('Z')
def Z(p, b):
    H, T, S = p.H, p.T, p.S
    w, tip, d = p.w(580), p.w(104), H*.175
    b.add(box(p.w(10), H-T, w-p.w(6), H), box(0, 0, w, T), slant(0, T-2, w-p.w(6)-S*1.32, H-T+2, S*1.32))
    b.add([(p.w(10)+w-q[0], q[1]) for q in arm(p, w, H-T+1, -1, d, tip)], arm(p, w, T-1, 1, d*1.06, tip))
    return w, F_+4, F_+4


# ---- figures, all on the same width so a counter does not dance --------
FIG = 572


def fig(b, w):
    r = (FIG-w)/2
    return w, r, r


@cutter('0')
def n0(p, b):
    w = 534
    b.add(oval(0, -p.V, w, p.H+p.V, .62, .60)).cut(oval(p.S+4, p.A-4, w-p.S-4, p.H-p.A+4, .62, .66))
    return fig(b, w)


@cutter('1')
def n1(p, b):
    H, T, S = p.H, p.T, p.S
    w = 436
    x = (w-S)/2+8
    b.add(box(x, 0, x+S, H), box(0, 0, w, T), [(x+S-4, H), (x+36, H), ((x-10, H-62), (x-70, H-96), (16, H-104)), (16, H-104-92), (x+S-4, H-104-92)])
    return fig(b, w)


@cutter('2')
def n2(p, b):
    H, T, V, a = p.H, p.T, p.V, p.A
    w, r = 520, 520-p.R-4
    b.add([(256, H+V), ((112, H+V), (10, 628), (8, 462)), (148, 462), ((152, 556), (184, H-a+4), (240, H-a+4)),
           ((302, H-a+4), (r, 562), (r, 498)), ((r, 384), (6, 320), (6, T)), (6, 0), (w, 0), (w, T), (232, T),
           ((292, 250), (w-6, 300), (w-6, 498)), ((w-6, 630), (404, H+V), (256, H+V))])
    b.add(box(6, 0, w, T), arm(p, w, T-1, 1, H*.165, 100))
    return fig(b, w)


@cutter('3')
def n3(p, b):
    H, V, a = p.H, p.V, p.A
    w = 526
    r, q = w-20-p.R*.96, w-p.R
    b.add([(250, H+V), ((112, H+V), (12, 640), (8, 480)), (148, 480), ((154, 562), (184, H-a+4), (238, H-a+4)), ((292, H-a+4), (r, 570), (r, 512)),
           ((r, 446), (292, 412), (232, 412)), (176, 412), (176, 312), (236, 312), ((300, 312), (q, 272), (q, 206)), ((q, 138), (304, a-4), (242, a-4)),
           ((184, a-4), (152, 142), (146, 228)), (4, 228), ((8, 72), (108, -V), (250, -V)), ((430, -V), (w, 66), (w, 196)),
           ((w, 290), (474, 344), (408, 366)), ((468, 392), (w-20, 444), (w-20, 520)), ((w-20, 644), (400, H+V), (250, H+V))])
    return fig(b, w)


@cutter('4')
def n4(p, b):
    H, T, S = p.H, p.T, p.S*.96
    w = 562
    x, y = 298, H*.265
    b.add([(x+S, 0), (x+S, H), (x+20, H), (0, y+p.B+14), (0, y), (x, y), (x, 0)], box(x-70, 0, x+S+56, T*.92), box(x, y, w, y+p.B))
    b.cut([(x, y+p.B), (x, H-232), (128, y+p.B)])
    return fig(b, w)


@cutter('5')
def n5(p, b):
    H, T, V, a = p.H, p.T, p.V, p.A
    w, q = 526, 526-p.R
    b.add([(40, H), (40, 296), (172, 296), ((196, 336), (228, 356), (262, 356)), ((314, 356), (q, 310), (q, 230)), ((q, 150), (308, a-4), (246, a-4)),
           ((186, a-4), (152, 142), (146, 224)), (2, 224), ((8, 72), (108, -V), (250, -V)), ((426, -V), (w, 84), (w, 234)),
           ((w, 378), (436, 464), (314, 464)), ((252, 464), (200, 448), (156, 414)), (156, H-T), (w-30, H-T), (w-30, H)])
    return fig(b, w)


@cutter('6')
def n6(p, b, flip=False):
    H, V, a, R = p.H, p.V, p.A, p.R*.96
    w, m = 534, 272
    f = (lambda q: turn(q, w/2, H/2)) if flip else (lambda q: q)
    b.add(f(oval(0, -V, w-10, H+V, .60, .60, x=m, y=338))).cut(f(oval(R, 120, w-10-136, H-a+4, .60, .60, x=m+14, y=440)))
    b.cut(f(box(m, -60, w+20, 512)))
    b.add(f(oval(46, -V, w, 446, .60, .59, x=m)))
    b.cut(f(oval(R, a-6, w-R, 446-a*.92, .60, .62, x=m-4)))
    return fig(b, w)


@cutter('7')
def n7(p, b):
    H, T, S = p.H, p.T, p.S
    w = 510
    b.add(box(0, H-T, w, H), [(w-q[0], q[1]) for q in arm(p, w, H-T+1, -1, H*.18, 98)])
    b.add([(w, H), (w, H-T-26), ((400, 430), (336, 250), (330, 0)), (330-S*1.16, 0), ((130, 250), (230, 440), (346, H-T+4)), (346, H)])
    return fig(b, w)


@cutter('8')
def n8(p, b):
    H, V, a, R = p.H, p.V, p.A, p.R*.94
    w = 540
    b.add(oval(20, 312, w-20, H+V, .60, .58), oval(0, -V, w, 408, .60, .58))
    b.cut(oval(20+R, 408, w-20-R, H-a+4, .60, .62), oval(R+4, a-6, w-R-4, 314, .60, .62))
    return fig(b, w)


@cutter('9')
def n9(p, b):
    return n6(p, b, True)


# ---- points, marks and ornaments ---------------------------------------
DOT = 164


def tail(x, y, k=1.):
    """A comma with its head at x, y (bottom left of the head)."""
    d = DOT*k
    return [(x+d/2, y+d), ((x+d*.22, y+d), (x, y+d*.78), (x, y+d/2)), ((x, y+d*.24), (x+d*.2, y), (x+d*.5, y)),
            ((x+d*.5, y-d*.30), (x+d*.3, y-d*.52), (x+d*.06, y-d*.62)), (x+d*.16, y-d*.86),
            ((x+d*.70, y-d*.70), (x+d*1.02, y-d*.20), (x+d*1.02, y+d*.46)), ((x+d*1.02, y+d*.78), (x+d*.8, y+d), (x+d/2, y+d))]


def mark(char, side=34):
    def note(f):
        def g(p, b):
            return f(p, b), side, side
        LETTERS[char] = g
        return f
    return note


@mark('.')
def _(p, b):
    b.add(oval(0, -6, DOT, DOT-6, .56)); return DOT
@mark(',')
def _(p, b):
    b.add(tail(0, -6)); return DOT
@mark(':')
def _(p, b):
    b.add(oval(0, -6, DOT, DOT-6, .56), oval(0, 350, DOT, 350+DOT, .56)); return DOT
@mark(';')
def _(p, b):
    b.add(tail(0, -6), oval(0, 350, DOT, 350+DOT, .56)); return DOT
@mark('…')
def _(p, b):
    b.add(*[oval(i*(DOT+76), -6, i*(DOT+76)+DOT, DOT-6, .56) for i in range(3)]); return 3*DOT+152
@mark('·')
def _(p, b):
    b.add(oval(0, 268, DOT, 268+DOT, .56)); return DOT
@mark('•')
def _(p, b):
    b.add(oval(0, 230, 240, 470, .56)); return 240
@mark('!')
def _(p, b):
    b.add([(6, 640), ((6, 690), (40, 712), (100, 712)), ((160, 712), (194, 690), (194, 640)), ((194, 520), (142, 360), (132, 226)), (68, 226), ((58, 360), (6, 520), (6, 640))],
          oval(18, -6, 182, 158, .56)); return 200
@mark("'")
def _(p, b):
    b.add([(0, 712), (150, 712), (112, 440), (38, 440)]); return 150
@mark('"')
def _(p, b):
    b.add([(0, 712), (150, 712), (112, 440), (38, 440)], [(204, 712), (354, 712), (316, 440), (242, 440)]); return 354
@mark('’')
def _(p, b):
    b.add(tail(0, 548)); return DOT
@mark('‘')
def _(p, b):
    b.add(turn(tail(0, 548), DOT/2, 566)); return DOT
@mark('”')
def _(p, b):
    b.add(tail(0, 548), tail(DOT+44, 548)); return 2*DOT+44
@mark('“')
def _(p, b):
    b.add(turn(tail(0, 548), DOT/2, 566), turn(tail(DOT+44, 548), DOT*1.5+44, 566)); return 2*DOT+44
@mark('-', 40)
def _(p, b):
    b.add(box(0, 268, 250, 392)); return 250
@mark('–', 40)
def _(p, b):
    b.add(box(0, 274, 440, 386)); return 440
@mark('—', 30)
def _(p, b):
    b.add(box(0, 274, 860, 386)); return 860
@mark('(', 34)
def _(p, b):
    b.add([(280, 782), ((90, 700), (0, 520), (0, 330)), ((0, 140), (90, -40), (280, -122)), (280, -52), ((190, 20), (166, 160), (166, 330)), ((166, 500), (190, 640), (280, 712))]); return 280
@mark(')', 34)
def _(p, b):
    b.add(turn([(280, 782), ((90, 700), (0, 520), (0, 330)), ((0, 140), (90, -40), (280, -122)), (280, -52), ((190, 20), (166, 160), (166, 330)), ((166, 500), (190, 640), (280, 712))], 140, 330)); return 280
@mark('/', 14)
def _(p, b):
    b.add([(0, -60), (124, -60), (380, 760), (256, 760)]); return 380
@mark('+', 40)
def _(p, b):
    b.add(box(0, 290, 440, 410), box(160, 130, 280, 570)); return 440
@mark('×', 40)
def _(p, b):
    r = lambda q: [(200+(x-200)*.7071-(y-350)*.7071, 350+(x-200)*.7071+(y-350)*.7071) for x, y in q]
    b.add(r(box(-30, 290, 430, 410)), r(box(140, 120, 260, 580))); return 400
@mark('=', 40)
def _(p, b):
    b.add(box(0, 390, 420, 500), box(0, 200, 420, 310)); return 420
@mark('%', 30)
def _(p, b):
    q = [oval(0, 300, 330, 712, .60, .60), oval(400, -12, 730, 400, .60, .60)]
    b.add(*q, [(150, -30), (262, -30), (590, 730), (478, 730)])
    b.cut(oval(116, 380, 214, 632, .60, .66), oval(516, 68, 614, 320, .60, .66)); return 730
@mark('$', 28)
def _(p, b):
    w = S(p, b)[0]
    b.add(box(w/2-44, H0-20, w/2+44, 800), box(w/2-44, -100, w/2+44, 20)); return w
@mark('¢', 34)
def _(p, b):
    c = Case(H=540, S=150, T=104, V=9, k=.84); w = C(c, b)[0]
    b.shape = move_shape(b, 0, 80)
    b.add(box(w*.52-40, 540, w*.52+40, 720), box(w*.52-40, -20, w*.52+40, 150)); return w
@mark('#', 24)
def _(p, b):
    b.add(box(0, 400, 600, 496), box(0, 204, 600, 300), [(110, 0), (222, 0), (302, 700), (190, 700)], [(338, 0), (450, 0), (530, 700), (418, 700)]); return 600
H0 = 700


def star(cx, cy, r, inner, n=5):
    a = np.pi/2+np.arange(2*n)*np.pi/n
    return [(cx+(r if i % 2 == 0 else inner)*np.cos(t), cy+(r if i % 2 == 0 else inner)*np.sin(t)) for i, t in enumerate(a)]


@mark('★', 30)
def _(p, b):
    b.add(star(340, 330, 380, 158)); return 680
@mark('*', 30)
def _(p, b):
    for i in range(3):
        t = np.pi/2+i*np.pi/3; c, s = np.cos(t), np.sin(t)
        b.add([(190+u*c-v*s, 530+u*s+v*c) for u, v in [(-190, -62), (-190, 62), (0, 26), (190, 62), (190, -62), (0, -26)]])
    return 380


def arrow(turns):
    c, s = [(1, 0), (0, 1), (-1, 0), (0, -1)][turns]
    pts = [(-360, -62), (20, -62), (20, -210), (360, 0), (20, 210), (20, 62), (-360, 62)]
    w, h = (720, 420) if c else (420, 720)
    return [(w/2+x*c-y*s, 350+x*s+y*c) for x, y in pts], w


for i, c in enumerate('→↑←↓'):
    @mark(c, 30)
    def _(p, b, i=i):
        path, w = arrow(i); b.add(path); return w


def move_shape(b, dx, dy):
    """Shift all that has been made so far."""
    from shapely.affinity import translate
    b.segs = [s+np.array([dx, dy]) for s in b.segs]
    return translate(b.shape, dx, dy)


@mark('№', 26)
def _(p, b):
    w = N(p, b)[0]
    b.add(oval(w+26, 250, w+26+300, 712, .60)).cut(oval(w+26+104, 330, w+26+196, 632, .60, .66)).add(box(w+36, 80, w+316, 176)); return w+326
@mark('&', 26)
def _(p, b):
    H, V, a, T = p.H, p.V, p.A, p.T
    b.add([(250, 430), ((90, 380), (0, 310), (0, 196)), ((0, 66), (96, -V), (246, -V)), ((420, -V), (560, 80), (640, 350)), (530, 350),
           ((470, 180), (384, a-6), (296, a-6)), ((226, a-6), (180, 142), (180, 206)), ((180, 270), (240, 310), (330, 350))])
    b.add([(120, 480), (318, 480), (690, 0), (486, 0)], box(486, 0, 724, T*.94), box(462, 330, 718, 330+T*.86))
    b.add(oval(66, 338, 452, H+V, .60, .58, x=256)).cut(oval(196, 446, 330, H-a+10, .60, .62))
    return 724
@mark('?', 28)
def _(p, b):
    H, V, a, R = p.H, p.V, p.A, p.R
    b.add([(240, H+V), ((106, H+V), (6, 636), (2, 470)), (142, 470), ((148, 566), (172, H-a+4), (224, H-a+4)), ((286, H-a+4), (310, 566), (310, 520)),
           ((310, 420), (146, 400), (146, 226)), (304, 226), ((304, 340), (494, 346), (494, 520)), ((494, 644), (386, H+V), (240, H+V))])
    b.add(oval(142, -6, 142+DOT, DOT-6, .56)); return 494


@cutter('É')
def E_acute(p, b):
    m = E(p, b)
    x, y = m[0]*.52, p.H
    b.add([(x-p.w(70), y+36), (x+p.w(40), y+36), (x+p.w(150), y+p.T*1.5), (x-p.w(20), y+p.T*1.5)])
    return m


LETTERS['F'] = lambda p, b: E(p, b, False)

NAMES = dict(zip('0123456789', 'zero one two three four five six seven eight nine'.split())) | {
    '.': 'period', ',': 'comma', ':': 'colon', ';': 'semicolon', '…': 'ellipsis', '·': 'periodcentered', '•': 'bullet', '!': 'exclam', "'": 'quotesingle',
    '"': 'quotedbl', '’': 'quoteright', '‘': 'quoteleft', '”': 'quotedblright', '“': 'quotedblleft', '-': 'hyphen', '–': 'endash', '—': 'emdash', '(': 'parenleft',
    ')': 'parenright', '/': 'slash', '+': 'plus', '×': 'multiply', '=': 'equal', '%': 'percent', '$': 'dollar', '¢': 'cent', '#': 'numbersign', '★': 'uni2605',
    '*': 'asterisk', '→': 'arrowright', '↑': 'arrowup', '←': 'arrowleft', '↓': 'arrowdown', '№': 'uni2116', '&': 'ampersand', '?': 'question', 'É': 'Eacute', 'é': 'eacute'}


# ---- kerning -----------------------------------------------------------
def edges(shape, adv):
    """Room at the left and right of a glyph inside its advance, at heights 0..700."""
    from shapely.geometry import LineString
    ys = np.arange(8, 700, 14)
    out = np.full((2, len(ys)), 400.)
    for i, y in enumerate(ys):
        hit = shape.intersection(LineString([(-900, y), (2000, y)]))
        if not hit.is_empty:
            x0, _, x1, _ = hit.bounds
            out[:, i] = x0, adv-x1
    return out


def white(room, a, b, tall):
    """The mean gap between two letters, not counting more than 230 at any height, and the smallest gap."""
    gap = (room[a][1]+room[b][0])[:tall and int(np.ceil(tall/14))]
    near = np.minimum.reduce([gap, np.r_[gap[1:], 999]+6, np.r_[999, gap[:-1]]+6]).min()
    return np.minimum(gap, 230).mean(), near


def kern(room, a, b, tall):
    """How far b should move so that the white between a and b is like that between two H's."""
    h = 'h' if tall else 'H'
    (w, near), (even, _) = white(room, a, b, tall), white(room, h, h, tall)
    k = even-w
    k = max(min(k+34, 0), 50-near) if k < 0 else min(k*.8, 24)
    return int(round(k)) if abs(k) >= 6 else 0


def make():
    glyphs, adv, cmap, shapes = {}, {}, {}, {}
    pen = TTGlyphPen(None)
    pen.moveTo((60, 0)); pen.lineTo((60, 700)); pen.lineTo((440, 700)); pen.lineTo((440, 0)); pen.closePath()
    pen.moveTo((120, 60)); pen.lineTo((380, 60)); pen.lineTo((380, 640)); pen.lineTo((120, 640)); pen.closePath()
    glyphs['.notdef'], adv['.notdef'] = pen.glyph(), 500
    glyphs['space'], adv['space'], cmap[32] = TTGlyphPen(None).glyph(), 250, 'space'
    cmap[160] = 'space'

    def lay(char, f, case, name):
        b = Block()
        w, l, r = f(case, b)
        glyphs[name], adv[name], cmap[ord(char)] = b.glyph(l), round(w+l+r), name
        from shapely.affinity import translate
        shapes[name] = translate(b.shape, l, 0)
    for c, f in LETTERS.items():
        lay(c, f, BIG, NAMES.get(c, c))
        if c.isalpha() and c != '№':
            lay(c.lower(), f, LOW, NAMES.get(c.lower(), c.lower()))
    room = {n: edges(s, adv[n]) for n, s in shapes.items()}
    caps, low = [chr(65+i) for i in range(26)]+['Eacute'], [chr(97+i) for i in range(26)]+['eacute']
    points = ['period', 'comma', 'quoteright', 'quotesingle', 'hyphen', 'quotedblright', 'quotedblleft', 'quoteleft']
    pairs = {}
    for rows, tall in ((caps, None), (low, 560)):
        for a in rows:
            for c in rows:
                pairs[a, c] = kern(room, a, c, tall)
            for c in points:
                pairs[a, c], pairs[c, a] = max(kern(room, a, c, tall), -110), max(kern(room, c, a, tall), -110)
    for a in caps:
        for c in low:
            pairs[a, c] = kern(room, a, c, 560)
    return glyphs, adv, cmap, {k: v for k, v in pairs.items() if v}


def font():
    glyphs, adv, cmap, pairs = make()
    order = list(glyphs)
    fb = FontBuilder(1000, isTTF=True)
    fb.setupGlyphOrder(order)
    fb.setupCharacterMap(cmap)
    fb.setupGlyf(glyphs)
    glyf = fb.font['glyf']
    fb.setupHorizontalMetrics({n: (adv[n], getattr(glyf[n], 'xMin', 0) or 0) for n in order})
    fb.setupHorizontalHeader(ascent=UP, descent=-DOWN, lineGap=0)
    fb.setupNameTable(dict(familyName='Cascade Wood', styleName='Regular', uniqueFontIdentifier='CascadeWood-1.0', fullName='Cascade Wood',
                           psName='CascadeWood', version='Version 1.000', copyright='Cut for Cascade Path FX.'))
    fb.setupOS2(version=4, sTypoAscender=UP, sTypoDescender=-DOWN, sTypoLineGap=0, usWinAscent=UP+20, usWinDescent=DOWN, sCapHeight=700, sxHeight=560,
                usWeightClass=400, usWidthClass=5, fsSelection=0x40 | 0x80, achVendID='CPFX', fsType=0)
    fb.setupPost(underlinePosition=-100, underlineThickness=80)
    # Browsers read GPOS, Pillow the old table.
    by = {}
    for (a, c), v in pairs.items():
        by.setdefault(a, {})[c] = v
    lines = '\n'.join(f'  pos {a} {c} {v};' for a, r in by.items() for c, v in r.items())
    addOpenTypeFeaturesFromString(fb.font, f'languagesystem DFLT dflt;\nlanguagesystem latn dflt;\nfeature kern {{\n{lines}\n}} kern;')
    k = newTable('kern')
    k.version, t = 0, KernTable_format_0()
    t.apple, t.version, t.coverage, t.format, t.tupleIndex, t.kernTable = False, 0, 1, 0, None, pairs
    k.kernTables = [t]
    fb.font['kern'] = k
    g = newTable('gasp')
    g.version, g.gaspRange = 1, {0xffff: 0x000a}                  # smooth at every size, no grid fitting
    fb.font['gasp'] = g
    return fb.font, pairs


def proof(out):
    from PIL import Image, ImageDraw, ImageFont
    f = lambda s: ImageFont.truetype(str(HERE/'CascadeWood.ttf'), s)
    im = Image.new('RGB', (1900, 2130), (240, 219, 168))
    d, y = ImageDraw.Draw(im), 14
    for s, rows in ((150, ['ABCDEFGHIJKLM', 'NOPQRSTUVWXYZ', '0123456789 &?!$¢%']), (92, ["abcdefghijklmnopqrstuvwxyz é", '. , : ; “Oh” ‘’ \'" - – — ( ) / + # * • · ★ ← → ↑ ↓ № É × =']),
                    (150, ['CASCADE PATH FX']), (48, ['PRESS START   PLEASE DO NOT SHOOT THE MACHINE   HOW TO PLAY', 'HITCHING THE OXEN 45%   DOWNLOAD   Independence to Oregon City, 1848']),
                    (24, ['PRESS START  PLEASE DO NOT SHOOT THE MACHINE  HOW TO PLAY  HITCHING THE OXEN 45%  DOWNLOAD', 'Independence to Oregon City, 1848. Two thousand miles, one pair of boots.  JUMPY WIZARDS QUICKLY VEX THE BIG FOX']),
                    (18, ['CASCADE PATH  PRESS START  PLEASE DO NOT SHOOT THE MACHINE  HOW TO PLAY  HITCHING THE OXEN 45%  DOWNLOAD', 'Independence to Oregon City, 1848. Two thousand miles, one pair of boots.  JUMPY WIZARDS QUICKLY VEX THE BIG FOX  0123456789'])):
        for r in rows:
            d.text((20, y), r, (18, 10, 6), f(s)); y += round(s*1.12)
        y += 10
    im.crop((0, 0, 1900, y+10)).save(out)


if __name__ == '__main__':
    F, pairs = font()
    F.save(HERE/'CascadeWood.ttf')
    SITE.mkdir(parents=True, exist_ok=True)
    F.flavor = 'woff'
    F.save(SITE/'CascadeWood.woff')
    print(len(F.getGlyphOrder()), 'glyphs', len(pairs), 'pairs', *(f'{x.name} {x.stat().st_size}' for x in (HERE/'CascadeWood.ttf', SITE/'CascadeWood.woff')))
    if sys.argv[1:2] == ['proof']:
        proof(sys.argv[2])

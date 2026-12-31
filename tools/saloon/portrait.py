"""Draw the face on the wanted poster: python tools/saloon/portrait.py [out.png]

The sheriff's nephew says he can draw, and this time he looked twice. The quiff blown forward, the short
sides, the hooded eyes under straight brows, the long nose, the flat mouth and the big jaw all sit where
they should, so somebody might well know the man. The pen still trembles, the near eye is still a size
too large, and he still cannot do hands, which is why there are none. No photograph is read; the strokes
below are the whole drawing.
"""
import sys

import cv2
import numpy as np

W, H = 1230, 1640
R = np.random.default_rng(1874)


def curve(points, closed=False):
    """A line through the points, as evenly as a hand would take it."""
    p = np.array(points, float)
    p = np.vstack([p[-1:], p, p[:2]]) if closed else np.vstack([2*p[0] - p[1], p, 2*p[-1] - p[-2]])
    out = []
    for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
        n = max(3, int(np.hypot(*(c - b))/5)); t = np.linspace(0, 1, n, endpoint=False)[:, None]
        out.append(.5*(2*b + (c - a)*t + (2*a - 5*b + 4*c - d)*t**2 + (3*b - a - 3*c + d)*t**3))
    return np.vstack(out + [p[-2:-1]])


def shake(n, reach, size):
    k = np.hanning(reach*2 + 3)[1:-1]; k /= np.sqrt((k**2).sum())
    return np.convolve(R.normal(0, size, n + len(k) - 1), k, 'valid')


def pen(ink, points, wide=13, closed=False, wobble=3.2, smooth=True):
    """One stroke: it trembles, presses unevenly and starts with a blot."""
    q = curve(points, closed) if smooth else np.array(points, float)
    n = len(q); q = q + np.stack([shake(n, 9, wobble), shake(n, 9, wobble)], -1)
    press = np.clip(1 + shake(n, 14, .20), .55, 1.6)*np.minimum(1, np.minimum(np.arange(n) + 3, np.arange(n)[::-1] + 1.5)/6)
    for a, b, t in zip(q, q[1:], press):
        cv2.line(ink, tuple(int(v*16) for v in a), tuple(int(v*16) for v in b), 1., max(2, int(round(wide*t))), cv2.LINE_AA, 4)
    cv2.circle(ink, tuple(int(v*16) for v in q[0]), int(wide*.62*16), 1., -1, cv2.LINE_AA, 4)


def scribble(ink, one, other, turns, wide=12, loose=16):
    """To and fro between two lines without lifting the pen."""
    a, b = curve(one), curve(other); t = np.linspace(0, 1, turns); p = []
    for i, u in enumerate(t):
        c = a if i % 2 else b; p.append(c[int(u*(len(c) - 1))] + R.normal(0, loose, 2))
    pen(ink, p, wide, wobble=2.4)


def hatch(ink, one, other, n, wide=6, miss=.1):
    """Shading by somebody who has seen it done: strokes side by side, some forgotten."""
    a, b = curve(one), curve(other)
    for t in np.linspace(0, 1, n):
        if R.random() > miss:
            p, q = a[int(t*(len(a) - 1))] + R.normal(0, 7, 2), b[int(t*(len(b) - 1))] + R.normal(0, 13, 2); pen(ink, [p, (p + q)/2 + R.normal(0, 4, 2), q], R.uniform(.7, 1.15)*wide, wobble=1.2)


def lock(ink, points, wide=12, spread=16, n=5, thin=.35):
    """A lock of hair: a few strokes that leave the same root and come together in a point."""
    q = np.array(points, float); d = q[-1] - q[0]; side = np.array([-d[1], d[0]])/(np.hypot(*d) + 1e-6)
    for k in np.linspace(-1, 1, n):
        w = np.linspace(1, thin*.4, len(q))[:, None]; pen(ink, q + side*k*spread*w + R.normal(0, 3.5, q.shape), wide*R.uniform(.7, 1.1), wobble=1.8)


def main():
    ink = np.zeros((H, W), np.float32)
    # the face is drawn with the hand it was first drawn with, whatever becomes of the rest
    R.bit_generator.advance(3155)
    # the head, turned a little away: brow, cheekbone, the long flat cheek, and a jaw one could tie a horse to
    pen(ink, [(262, 548), (254, 640), (262, 730), (252, 860), (258, 980), (280, 1100), (306, 1210), (330, 1290), (378, 1340), (470, 1362), (580, 1352), (700, 1312), (820, 1240), (906, 1150), (944, 1060), (952, 1010)], 13, wobble=3.2)
    # the ear, still a little large
    pen(ink, [(944, 866), (972, 806), (1034, 756), (1106, 760), (1132, 830), (1112, 920), (1066, 1000), (1004, 1044), (958, 1036), (946, 990)], 12, wobble=3)
    pen(ink, [(1006, 836), (1052, 798), (1086, 812), (1084, 880), (1050, 950), (1008, 982)], 9, wobble=2); pen(ink, [(984, 868), (1000, 900), (986, 948)], 8, wobble=2); hatch(ink, [(1010, 860), (1024, 940)], [(1048, 846), (1048, 930)], 6, 6)
    # eyes under heavy lids, looking off to the left; the near one is rather large
    pen(ink, [(278, 724), (320, 702), (372, 706), (414, 740)], 17, wobble=2); pen(ink, [(290, 750), (340, 766), (404, 750)], 7, wobble=1.6)
    pen(ink, [(516, 748), (566, 712), (640, 702), (716, 720), (794, 762)], 20, wobble=2); pen(ink, [(534, 764), (600, 788), (690, 784), (752, 760)], 8, wobble=1.6); pen(ink, [(540, 702), (640, 682), (740, 706)], 6, wobble=1.6)
    for x, y, r in ((332, 730, 20), (616, 738, 28)):
        t = np.linspace(0, 6*np.pi, 60); pen(ink, np.stack([x + r*t/19*np.cos(t), y + r*t/19*np.sin(t)*.86], -1), 10, wobble=1)
        cv2.circle(ink, (int(x - r*.3), int(y - r*.25)), max(4, int(r*.2)), 0., -1, cv2.LINE_AA)
    pen(ink, [(548, 818), (640, 836), (742, 806)], 6, wobble=1.6); pen(ink, [(796, 772), (838, 764)], 6); pen(ink, [(790, 788), (826, 796)], 6); pen(ink, [(300, 792), (352, 804), (400, 786)], 6, wobble=1.6)
    # the scowl: straight brows, close above the eyes
    scribble(ink, [(250, 664), (310, 640), (376, 656), (420, 692)], [(256, 690), (314, 672), (372, 684), (414, 712)], 21, 10, 5)
    scribble(ink, [(500, 676), (590, 646), (690, 646), (786, 704)], [(506, 704), (596, 676), (690, 678), (776, 722)], 31, 10, 5)
    pen(ink, [(430, 622), (440, 664), (428, 706)], 7, wobble=1.6); pen(ink, [(468, 626), (478, 668)], 7, wobble=1.6)
    # the nose: long and straight, a round end, seen from a little to one side
    pen(ink, [(424, 720), (420, 790), (392, 870), (366, 918), (376, 950), (418, 964), (446, 950), (480, 936), (520, 950), (548, 930), (546, 886), (528, 852)], 11, wobble=2.4); pen(ink, [(446, 944), (476, 926), (512, 936)], 13, wobble=1.4)
    pen(ink, [(500, 744), (490, 800), (500, 846)], 6, wobble=1.6)
    # a mouth that is having none of it
    pen(ink, [(340, 1088), (396, 1072), (446, 1074), (520, 1088), (580, 1104)], 14, wobble=2); pen(ink, [(576, 1082), (596, 1108), (590, 1140)], 8, wobble=1.6); pen(ink, [(392, 1132), (450, 1146), (520, 1138)], 7, wobble=1.6); pen(ink, [(392, 1042), (424, 1032), (456, 1044), (496, 1048)], 6, wobble=1.4)
    pen(ink, [(572, 940), (612, 1000), (640, 1072), (636, 1130)], 7, wobble=2); pen(ink, [(410, 1200), (470, 1186), (530, 1204)], 6, wobble=1.6); pen(ink, [(452, 1282), (458, 1316)], 6, wobble=1)
    # shade: the far cheek, beside the nose, under the lip and the jaw
    hatch(ink, [(264, 800), (262, 920), (284, 1060), (322, 1240)], [(352, 830), (344, 940), (352, 1060), (396, 1210)], 25, 6, .06)
    hatch(ink, [(274, 760), (290, 800)], [(394, 800), (380, 850)], 5, 5); hatch(ink, [(380, 980), (400, 1026)], [(446, 976), (440, 1020)], 5, 5); hatch(ink, [(400, 1156), (412, 1184)], [(520, 1152), (510, 1182)], 4, 5)
    hatch(ink, [(400, 1370), (560, 1378), (740, 1320), (900, 1200), (948, 1120)], [(396, 1450), (560, 1486), (740, 1462), (900, 1384), (952, 1290)], 38, 6, .06)
    hatch(ink, [(660, 860), (760, 930), (850, 1010)], [(600, 910), (700, 990), (800, 1080)], 9, 5, .2)
    # stubble along the jaw and round the chin
    for _ in range(230):
        a = R.uniform(.05, .80)*np.pi; k = R.uniform(.66, .97); x, y = 590 + 345*k*np.cos(a), 960 + 385*k*np.sin(a)
        if y > 1050 and not (330 < x < 640 and 1040 < y < 1170):
            pen(ink, [(x, y), (x + R.normal(-3, 4), y + R.uniform(10, 20))], R.uniform(4, 6), wobble=.4, smooth=False)
    # hair. First the dark of it, combed from the crown over the front, and then the locks the wind took
    crown = curve([(1130, 420), (1080, 320), (1000, 236), (880, 184), (740, 164), (600, 146), (480, 180), (400, 236)])
    brow = curve([(1040, 470), (930, 456), (830, 452), (740, 420), (660, 412), (590, 440), (500, 508), (400, 520)])
    for t in np.sort(R.uniform(0, 1, 88)):
        p, q = crown[int(t*(len(crown) - 1))] + R.normal(0, 13, 2), brow[int(t*(len(brow) - 1))] + R.normal(0, 13, 2); m = (p + q)/2 + np.array([-44, -10])*np.sin(np.pi*min(1, t*1.15)) + R.normal(0, 9, 2)
        pen(ink, [p, m, q], R.uniform(8, 15), wobble=2.2)
    for pts, sp in (([(520, 430), (400, 470), (270, 520), (130, 536)], 26), ([(500, 380), (360, 430), (220, 470), (104, 404)], 30), ([(480, 330), (340, 380), (210, 390), (150, 300)], 28), ([(470, 290), (350, 320), (240, 330), (184, 238)], 26),
                    ([(470, 250), (370, 280), (290, 280), (244, 196)], 24), ([(480, 220), (400, 250), (330, 250), (296, 186)], 20), ([(500, 200), (430, 226), (376, 226), (360, 176)], 16), ([(560, 460), (450, 500), (340, 520), (236, 540)], 22)):
        lock(ink, pts, 13, sp, 7)
    for a, b, c in (((744, 190), (716, 150), (692, 108)), ((620, 160), (590, 132), (548, 140)), ((1000, 240), (1010, 200), (960, 176)), ((880, 190), (846, 150), (800, 150))):
        pen(ink, [a, b, c], 10, wobble=2.4)
    # clipped short at the sides
    pen(ink, [(1128, 416), (1172, 480), (1176, 560), (1144, 660), (1116, 746)], 11, wobble=3)
    for u in np.linspace(0, 1, 9): # shorter and lighter the further down
        l, e = np.array([852 + 84*u**1.4, 474 + 330*u]), np.array([1150 - 30*u, 470 + 250*u]); up = np.array([(l + e)/2 + [0, -14]])
        hatch(ink, [l, up[0], e], [l + [16, 62 - 22*u], up[0] + [8, 62 - 22*u], e + [-6, 60 - 22*u]], int(30 - 17*u), 7.5 - 3*u, .06 + .2*u)
    pen(ink, [(850, 480), (866, 580), (888, 690), (920, 800), (944, 846)], 7, wobble=2.4)
    # the neck, and as much below it as an open collar shows. Of the collar itself there is nothing
    pen(ink, [(376, 1344), (371, 1392), (366, 1440)], 11, wobble=2.4); pen(ink, [(962, 1080), (954, 1190), (960, 1290), (984, 1372)], 11, wobble=2.6)
    pen(ink, [(364, 1436), (440, 1508), (520, 1570), (612, 1626)], 12, wobble=2.6); pen(ink, [(988, 1366), (880, 1452), (750, 1546), (606, 1628)], 12, wobble=2.6)
    pen(ink, [(560, 1500), (584, 1534), (606, 1548)], 6, wobble=1.4); pen(ink, [(700, 1496), (668, 1532), (640, 1548)], 6, wobble=1.4)
    # a slip of the pen and a blot
    pen(ink, [(1090, 1180), (1112, 1206), (1098, 1226)], 6); cv2.circle(ink, (150, 1196), 11, 1., -1, cv2.LINE_AA)
    cv2.imwrite(sys.argv[1] if len(sys.argv) > 1 else 'tools/saloon/art/portrait.png', np.clip(255 - ink*255, 0, 255).astype(np.uint8))


if __name__ == '__main__':
    main()

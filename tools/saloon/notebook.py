"""Write the pioneer's notebook: python tools/saloon/notebook.py [page ...] [--proof DIR]

Fourteen pages about the road west and the machine it runs in, the insides of the covers, and at the very back, after a leaf that looks
empty, three more about the house itself that the contents keep quiet about. All in the hand of somebody who has gone over twice. Every number in it is the game's own (src/CascadePathFX.cpp); the history is what the printed guides,
the diaries and the National Park Service say (docs/HISTORY.md). Pictures are drawn after the films (sketch.py).

It leaves docs/arcade/saloon/notebook/00.webp to 19.webp, ink only, white where there is none, and notebook.json:
what is written on each page, for those who have it read to them, and the places one can put a finger on.
Rasterised with the handwriting that comes with Windows, so it only runs there; the pages are committed.
"""
import json
import sys
from pathlib import Path

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

import sketch
from sketch import hatch, outline, stroke

HERE = Path(__file__).resolve().parent; ROOT = HERE.parents[1]; OUT = ROOT/'docs/arcade/saloon/notebook'; W, H = 1344, 1792
FONTS = {'hand': 'C:/Windows/Fonts/segoepr.ttf', 'bold': 'C:/Windows/Fonts/segoeprb.ttf', 'later': 'C:/Windows/Fonts/segoesc.ttf', 'wood': str(ROOT/'tools/arcade/type/CascadeWood.ttf')}
CACHE = {}


def font(name, size):
    return CACHE.setdefault((name, size), ImageFont.truetype(FONTS[name], size))


class Page:
    def __init__(self, no, title):
        self.no, self.title, self.ink, self.said, self.spots, self.r = no, title, np.zeros((H, W), np.float32), [], [], np.random.default_rng(100 + no); sketch.R = np.random.default_rng(700 + no)
        self.cross = (-3, 5); self.dip = 0.; self.left = 92 if no % 2 == 0 else 176; self.right = W - 176 if no % 2 == 0 else W - 92 # the twine needs its margin

    def lay(self, tile, x, y, k=1.):
        """Ink over ink is darker, but never darker than ink."""
        h, w = tile.shape; x0, y0, x1, y1 = max(0, x), max(0, y), min(W, x + w), min(H, y + h)
        if x1 > x0 and y1 > y0:
            a = self.ink[y0:y1, x0:x1]; np.maximum(a, tile[y0 - y:y1 - y, x0 - x:x1 - x]*k, out=a)

    def glyph(self, c, x, y, f, k):
        s = f.size; tile = Image.new('L', (int(s*1.9), int(s*2.4))); ImageDraw.Draw(tile).text((s*.4 + x % 1, s*.4), c, 255, f); tile = tile.rotate(self.r.normal(0, 1.1), Image.BICUBIC, center=(s*.7, s*1.2)); self.lay(np.asarray(tile, np.float32)/255, int(x) - int(s*.4), int(round(y + self.r.normal(0, s*.018))) - int(s*.4), k)

    def line(self, text, x, y, size=36, face='hand', shade=.93, say=False):
        """One line: **heavy**, ~~thought better of~~, __underlined__. Returns where it ends."""
        bold = struck = under = False; start = None; words = text; i = 0; drift = self.r.uniform(-1.2, 1.2)
        while i < len(words):
            two = words[i:i + 2]
            if two in ('**', '~~', '__'):
                if two == '**':
                    bold = not bold
                elif two == '~~':
                    if struck:
                        for d in self.cross:
                            self.pen([(start - (4 if len(self.cross) < 2 else 0), y + size*.98 + d), ((start + x)/2, y + size*.90 + d), (x + 4, y + size*.95 - d)], 5)
                    struck, start = not struck, x
                else:
                    if under:
                        self.pen([(start - 3, y + size*1.46), ((start + x)/2, y + size*1.49), (x + 2, y + size*1.44)], 4)
                    under, start = not under, x
                i += 2; continue
            c = words[i]; f = font('bold' if bold and face == 'hand' else face, size); self.dip = 0 if self.dip > self.r.uniform(26, 60) else self.dip + 1
            if c != ' ':
                self.glyph(c, x, y + drift*np.sin(x*.004), f, shade*(1.02 - .0065*self.dip)*self.r.uniform(.93, 1.04))
            x += (f.getlength(words[i:i + 2]) - f.getlength(words[i + 1:i + 2]) if i + 1 < len(words) else f.getlength(c)); i += 1
        if say:
            self.tell(text)
        return x

    def width(self, text, size, face='hand'):
        w = 0.; bold = False
        for n, part in enumerate(text.replace('~~', '').replace('__', '').split('**')):
            w += font('bold' if n % 2 and face == 'hand' else face, size).getlength(part)
        return w

    def tell(self, text, tag='p'):
        out, n = '', 0
        for i, part in enumerate(text.split('~~')):
            out += '' if i % 2 else part
        self.said.append([tag, ' '.join(out.replace('**', '').replace('__', '').split())])

    def text(self, text, y, x0=None, x1=None, size=36, lead=1.36, face='hand', shade=.93, holes=(), indent=0, say=True):
        """A paragraph that goes round what is already there. holes: [x0, y0, x1, y1]. Returns the next y."""
        x0, x1 = self.left if x0 is None else x0, self.right if x1 is None else x1
        if say:
            self.tell(text)
        words, step = text.split(), size*lead; k = 0; first = True
        while k < len(words):
            a, b = x0 + (0 if first else indent), x1
            for h in holes:
                if y + step > h[1] and y < h[3]:
                    if h[0] - a < b - h[2]:
                        a = max(a, h[2])
                    else:
                        b = min(b, h[0])
            n = k + 1
            while n < len(words) and self.width(' '.join(words[k:n + 1]), size, face) < b - a:
                n += 1
            part = ' '.join(words[k:n]) # what is open at the end of a line goes on in the next
            for m in ('**', '~~', '__'):
                if part.count(m) % 2:
                    part = part + m; words[n:n + 1] = [m + words[n]] if n < len(words) else []
            self.line(part, a + self.r.uniform(-2, 3), y, size, face, shade); y += step; k = n; first = False
        return y

    def pen(self, points, wide=7, wobble=1.0):
        ink = np.zeros((H, W), np.uint8); p = np.array(points, float); stroke(ink, sketch.even(p) if len(p) < 3 else sketch.even(np.stack([np.interp(np.linspace(0, len(p) - 1, 60), range(len(p)), p[:, i]) for i in (0, 1)], -1)), wide*.62, wobble); np.maximum(self.ink, ink/255.*.92, out=self.ink)

    def head(self, text, y, size=92, x=None, middle=True, fill=8., say=True):
        """A heading in wood type, drawn by somebody who has no wood type."""
        f = font('wood', size*2); lines = text.split('\n')
        for n, t in enumerate(lines):
            w = int(f.getlength(t)); im = Image.new('L', (w + 60, int(size*2.5))); ImageDraw.Draw(im).text((30, 20), t, 255, f); m = np.asarray(im) > 127; ink = np.zeros(m.shape, np.uint8); hatch(ink, m, -.9, fill, 3.4, .02, .7, 2.); outline(ink, m, 5.4, 30, .9); a = cv2.resize(ink, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA).astype(np.float32)/255; at = (self.left + self.right - a.shape[1])//2 if middle else (x or self.left) - 15; self.lay(a, int(at), int(y - 10 + n*size*1.05), .95)
        if say:
            self.tell(text.replace('\n', ' '), 'h3')
        return y + len(lines)*size*1.05 + size*.30

    def picture(self, tone, x, y, width, crop=None, say=None, round_=True, k=.92, **o):
        """crop: left, top, right, bottom of the set in parts of it."""
        if crop:
            h, w = tone.shape; tone = tone[int(crop[1]*h):int(crop[3]*h), int(crop[0]*w):int(crop[2]*w)]
        ink = sketch.draw(tone, int(width*2), **dict(dict(wide=6.2, sky=25, close=9.6, soft=2.9), **o)).astype(np.float32)/255; h, w = ink.shape
        if round_: # no frame: the strokes come to an end where the wrist did
            r = self.r; X, Y = np.meshgrid(np.arange(w), np.arange(h)); n = cv2.resize(r.random((9, 15)).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC); d = np.minimum(np.minimum(X, w - X), np.minimum(Y, h - Y)*1.0); ink *= np.clip((d - 10 - n*46)/10, 0, 1)
        a = cv2.resize(ink, (w//2, h//2), interpolation=cv2.INTER_AREA); self.lay(a, int(x), int(y), k)
        if say:
            self.tell('Picture: ' + say)
        return y + h//2

    def later(self, text, y, x0=None, x1=None, size=31, holes=()):
        """What somebody else wrote in the margins long after."""
        self.tell('A later hand: ' + text); return self.text(text, y, x0, x1, size, 1.34, 'later', .70, holes, say=False)

    def rule(self, y, x0=None, x1=None, wide=4, lower=0):
        x0, x1 = x0 or self.left, x1 or self.right; y += lower; self.pen([(x0, y), ((x0 + x1)/2, y + self.r.uniform(-4, 4)), (x1, y + self.r.uniform(-3, 3))], wide); return y + 12

    def table(self, rows, y, cols, size=34, lead=1.34, first='bold', lines=()):
        """cols: x of each column; a cell may be [text, 'r'] to stand against the next column's left side."""
        for n, row in enumerate(rows):
            self.said.append(['p', ', '.join(c.replace('*', '') for c in row if c)]); tall = 1
            for i, c in enumerate(row):
                x = cols[i]; right = cols[i + 1] - 18 if i + 1 < len(cols) else self.right
                if c:
                    tall = max(tall, round((self.text(('**' + c + '**') if i == 0 and first == 'bold' else c, y, x, right, size, lead, say=False) - y)/(size*lead)))
            y += tall*size*lead
            if n in lines:
                self.rule(y + 5); y += 14
        return y

    def number(self):
        self.line(f'~ {self.no} ~'.replace('~~', '~'), (self.left + self.right)/2 - 34, H - 86, 28, 'hand', .75)

    def blot(self, x, y, r):
        ink = np.zeros((H, W), np.uint8); a = np.linspace(0, 2*np.pi, 40); q = r*(1 + .22*np.sin(a*3 + x) + .12*np.sin(a*7 + y)); cv2.fillPoly(ink, [np.stack([x + np.cos(a)*q, y + np.sin(a)*q], -1).astype(np.int32)], 255, cv2.LINE_AA)
        for _ in range(4):
            t, d = self.r.uniform(0, 6.28), r*self.r.uniform(1.6, 3.2); cv2.circle(ink, (int(x + np.cos(t)*d), int(y + np.sin(t)*d)), int(r*self.r.uniform(.08, .22)) + 1, 255, -1, cv2.LINE_AA)
        np.maximum(self.ink, ink/255.*.96, out=self.ink)

    def spot(self, box, to, line=None):
        """line: where its words can be underlined, from, to and how low"""
        self.spots.append({'box': [round(box[0]/W, 4), round(box[1]/H, 4), round(box[2]/W, 4), round(box[3]/H, 4)], 'to': to} | ({'line': [round(line[0]/W, 4), round(line[1]/W, 4), round(line[2]/H, 4)]} if line else {}))

    def done(self):
        """Ink creeps a little into rag paper, and dries unevenly."""
        a = self.ink; n = cv2.resize(self.r.random((H//5, W//5)).astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC); big = cv2.resize(self.r.random((9, 7)).astype(np.float32), (W, H), interpolation=cv2.INTER_CUBIC); a = np.maximum(a, cv2.GaussianBlur(a, (0, 0), 1.1)*.9); return np.clip(a*(.86 + .16*n + .10*(big - .5)), 0, 1)


# ---- the pages
def one(p):
    y = p.head('CASCADE\nPATH', 150, 178, fill=9.); p.rule(y + 4, 330, 1105, 7); p.rule(y + 18, 350, 1085, 4)
    for t, s in (('being a True Account of how to get', 42), ('**one wagon, five people & most of a temper**', 44), ('from Independence to Oregon City', 42)):
        y += 62 if s > 30 else 50; p.line(t, (p.left + p.right - p.width(t, s))/2, y - 18, s, say=True)
    p.picture(sketch.pose('side-prairie', 0, 200), p.left - 30, y + 84, p.right - p.left + 60, say='an ox team and a covered wagon go by in front of a low sun.')
    y = 1392; p.text('Kept by a ~~careful~~ hand that has gone over twice & come back once.', y, 240, 1230, 38)
    p.text('If found, kindly return to the wagon with the mended wheel. If the wagon is not to be found, keep going.', 1512, 240, 1210, 34); p.line('1848', 640, 1650, 52, 'bold'); p.blot(1130, 1668, 13)


CHAPTERS = [('The Machine & Its Handles', 3), ('Before You Go', 4), ('A Day’s Road', 5), ('Keeping Folks Alive', 6), ('Making Camp', 7), ('The Road, Place by Place', 8), ('Rivers', 10), ('Troubles', 11), ('Hunting & Night Riders', 12), ('Fishing & the Rapids', 13), ('The Far End', 14)]


def two(p):
    y = p.head('WHAT IS WHERE', 96, 92); p.rule(y, 260, 1010, 5); y += 26
    for t, n in CHAPTERS:
        e = p.line(t, p.left + 30, y, 42); r = p.right - 40 - p.width(str(n), 42, 'bold'); x = e + 26
        while x < r - 20:
            p.blot_dot(x, y + 52); x += 27
        p.line(f'**{n}**', r, y, 42); p.said.append(['a', t, n]); p.spot((p.left, y + 2, p.right, y + 78), n, (p.left + 30, e, y + 62)); y += 81
    y = p.text('Put a finger on a line and the book falls open there. It has been dropped often enough to know the way.', y + 26, p.left + 30, p.right - 30, 33)
    p.picture(sketch.pose('chimney', 1, 60), p.left + 60, y + 14, 960, (.0, .0, 1, .94), 'an eagle over a train of wagons on the plain.')


def three(p):
    y = p.head('THE MACHINE &\nITS HANDLES', 84, 84); top = y + 4; ink = np.zeros((2*430, 2*1076), np.uint8); L = p.left; q = lambda pts, w=9, c=False: sketch.stroke(ink, sketch.even(np.array(pts + pts[:1] if c else pts, float)), w, 1.4)
    ring = lambda x, y, a, b, w=9, t0=0, t1=6.6: sketch.stroke(ink, sketch.even(np.stack([x + a*np.cos(np.linspace(t0, t1, 90)), y + b*np.sin(np.linspace(t0, t1, 90))], -1)), w, 1.6)
    board = np.zeros(ink.shape, bool); cv2.fillPoly(m := np.zeros(ink.shape, np.uint8), [np.array([(150, 170), (2002, 170), (2110, 640), (42, 640)])], 1); q([(150, 170), (2002, 170), (2110, 640), (42, 640)], 11, True); q([(42, 640), (42, 742), (2110, 742), (2110, 640)], 11)
    for i in range(1, 7):
        x = i/7; q([(150 + 1852*x, 176), (42 + 2068*x, 634)], 4)
    hatch(ink, np.pad(np.ones((92, 2050), bool), ((645, ink.shape[0] - 737), (52, ink.shape[1] - 2102))), -.9, 17, 5)
    for x, yy, a, b in ((470, 440, 150, 70), (960, 452, 96, 46), (1370, 470, 132, 66), (1720, 372, 132, 66)): # what is behind them is rubbed out
        cv2.ellipse(ink, (x, yy), (a, b), 0, 0, 360, 0, -1); ring(x, yy, a, b, 9)
    cv2.ellipse(ink, (470, 432), (80, 36), 0, 0, 360, 255, -1); q([(462, 430), (452, 300)], 26); cv2.circle(ink, (450, 214), 96, 0, -1); ring(450, 214, 96, 96, 10); s = np.zeros(ink.shape, np.uint8); cv2.circle(s, (450, 214), 90, 1, -1); cv2.circle(s, (418, 178), 66, 0, -1); hatch(ink, s > 0, -.9, 10, 6)
    s = np.zeros(ink.shape, np.uint8); cv2.ellipse(s, (960, 440), (90, 100), 0, 180, 360, 1, -1); ink[s > 0] = 0; ring(960, 440, 90, 100, 10, np.pi, 2*np.pi); q([(868, 440), (1052, 440)], 9); cv2.circle(ink, (960, 330), 15, 255, -1); s[:, :972] = 0; hatch(ink, s > 0, -.9, 11, 6)
    for x, yy, d in ((1370, 440, 11), (1720, 342, 22)):
        s = np.zeros(ink.shape, np.uint8); cv2.ellipse(s, (x, yy), (106, 52), 0, 0, 360, 1, -1); cv2.rectangle(s, (x - 106, yy), (x + 106, yy + 24), 1, -1); cv2.ellipse(s, (x, yy + 24), (106, 52), 0, 0, 180, 1, -1); ink[s > 0] = 0; ring(x, yy, 106, 52, 9); ring(x, yy + 24, 106, 52, 9, 0, np.pi); hatch(ink, s > 0, -.9, d, 6)
    p.lay(cv2.resize(ink, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA).astype(np.float32)/255, L, int(top), .93); p.tell('Picture: the board of the machine with its stick, its bell and two buttons, red and green.')
    for t, x, dy in (('stick', 170, -6), ('bell', 440, 78), ('A, red', 640, 86), ('B, green', 800, 28)):
        p.line(t, L + x, top + dy, 30, 'bold')
    y = top + 392
    for t in ('**The stick** (arrow keys) chooses & aims. On the road, __up__ unrolls the map, __left__ or __right__ walks you round the wagon, and __down__, held, only looks at the country: no day passes.',
              '**A, the red one** (A or Z) means yes. It buys, shoots & turns the page. Held on the road, it doubles the pace.',
              '**B, the green one** (B or X) means whoa: make camp, or go back. On the title page it opens the machine’s own field guide. Either one skips a picture show.',
              '**The bell** (P) stops the clock and opens this book. M hushes everything. The right button of a mouse, held, turns your head a little. The keys are cut into the board.',
              '**Two quick taps on the glass** (F) bring the game right up to your nose, & one tap anywhere sets you back on your feet.',
              '**The title page** hides four doors: up, the ten best; left, the picture show; right, the songbook; down, silence.'):
        y = p.text(t, y, size=34, lead=1.33) + 9
    y = p.text('**Your trip is written down** at every landmark, and when you choose Save in camp. One trip at a time, in this browser only, whatever a browser is. A new party takes the old one’s place at the store.', y + 2, size=34, lead=1.33) + 16
    y = p.later('How the machine runs, nobody here can say. A label inside reads Ardens, MIT License.', y)


def four(p):
    y = p.head('BEFORE YOU GO', 84, 92); pic = p.picture(sketch.pose('stockade', 0, 70), p.right - 580, y - 14, 600, (.12, .10, 1, 1), 'a wagon rolls up to a fort with a flag.'); h = [(p.right - 565, 0, W, pic - 24)]
    y = p.text('**Four presses of A** and you are gone: the wagon stands packed at the door. Those with patience may first name all five, and pick a trade & a month.', y + 6, holes=h) + 12
    y = p.text('**What you were** settles your purse, and what the end is worth.', max(y, pic - 10)) + 2
    y = p.table([['Banker', '$1600', 'The score as it stands.'], ['Carpenter', '$800', 'Score doubled. Mends in 1 day what others mend in 3.'], ['Farmer', '$400', 'Score tripled, and he will need it.']], y, [p.left + 20, p.left + 270, p.left + 420]) + 12
    y = p.text('**Leave** on the first of March, April, May, June or July. Go early for cool grass & cold nights; go late and you will meet October in the mountains.', y) + 12
    y = p.text('**Packed already:** 6 oxen, 500 lb of food, 60 bullets, 8 coats, 3 medicine, and one spare each of wheel, axle & tongue. A farmer gets 300 lb & 5 coats. The first store takes any of it back for what it cost.', y) + 14
    a = [['2 oxen', '$40', '20 bullets', '$2'], ['50 lb food', '$10', '1 coat', '$10'], ['1 medicine', '$5', 'wheel, axle, tongue', '$10 each']]; y0 = y; y = p.table(a, y + 8, [p.left + 40, p.left + 300, p.left + 520, p.left + 880], first='') + 8; p.pen([(p.left + 14, y0), (p.right - 6, y0 + 3), (p.right - 2, y), (p.left + 10, y + 3), (p.left + 14, y0)], 5)
    y = p.text('Every fort further west adds a quarter to the price: Kearny asks 1¼ times, Laramie 1½, and by Walla Walla it is 2½. **Buy oxen here.** The wagon holds 2,000 lb, 20 oxen & 3 of each spare.', y + 14) + 12
    y = p.text('Mr. Hastings’ printed guide says 200 lb of flour, 150 of bacon, 10 of coffee, 20 of sugar & 10 of salt for every grown traveler. He does not say who lifts it.', y, size=33)


def five(p):
    y = p.picture(sketch.pose('chase-prairie', 0, 60), p.left - 40, 60, p.right - p.left + 80, (0, 0, 1, 1), 'the wagon seen from behind, on its way into the evening.'); y = p.head('A DAY’S ROAD', y + 12, 92)
    y = p.text('A day goes by in four or five seconds, half that if you hold A. How far you get in one:', y) + 4
    y = p.table([['18 miles', 'on the plains, as far as Fort Laramie'], ['12 miles', 'from there on, for it is all uphill'], ['+1 or −1', 'for each ox over or under six; ten is all that can pull'], ['+4', 'at a strenuous pace, **+8** at a grueling one'], ['−6', 'in storm or snow'], ['±3', 'for no reason anybody can give']], y, [p.left + 20, p.left + 250]) + 10
    y = p.text('With no oxen at all you make 2 miles, pulling it yourselves.', y) + 12; y = p.rule(y, p.left + 100, p.right - 100, lower=14)
    y = p.text('**Six oxen & a steady pace** see Oregon City in about 150 days. Ten oxen do it in 117, and so do six at a strenuous pace. Grueling makes it 96, for those still living. All of this if nothing goes wrong, ~~which it won’t~~ which it will.', y) + 12
    y = p.text('**The cold** comes November to February anywhere, and October to April in the high country: half of such days snow. No gate ever shuts. The road only gets slower, and coats get dearer.', y) + 16
    p.text('An ox does two miles in an hour and will not discuss it. Mules are quicker & cost more, and somebody always wants to steal them. Near everybody walks. The wagon is for the flour.', y, size=33)


def six(p):
    y = p.head('KEEPING FOLKS\nALIVE', 84, 88); y = p.picture(sketch.pose('incident-00', 0, 95), p.left - 20, y - 4, p.right - p.left + 40, None, 'somebody lies ill by candlelight, somebody else sits up.', sky=22) + 6
    y = p.text('Everybody sets out at **100**. From 75 it reads Good, from 50 Fair, from 25 Poor, and under that Dire. At nothing you dig. Each day puts on or takes off:', y) + 4; m = p.left + 548
    a = [['+11', 'a day of rest'], ['+1', 'a day on the road'], ['−1', 'strenuous pace'], ['−2', 'grueling pace'], ['−1', 'a hot day']]; b = [['−1', 'cold, with two coats each'], ['−3', 'cold, with fewer'], ['−5', 'while sick'], ['−6', 'when the food is out'], ['+25', 'one medicine: cured']]; e = p.table(a, y, [p.left + 30, p.left + 140, m], 34); keep = p.right; y = p.table(b, y, [m, m + 110], 34) + 14
    y = p.text('**Meals,** for each mouth, each day: __Filling__ is 3 lb. __Meager__ is 2 lb and costs 1 health. __Bare bones__ is 1 lb and costs 2. Resting eats as much as walking does.', y) + 12
    y = p.text('**Sickness** has seven names & one manner. Eat well, go steady, own a coat a head, and it calls on 3 days in the hundred. Skimp & push and it is 9, and 5 more for want of coats. A day of rest sends it off one time in three; the road, one in twenty-five.', y) + 12
    y = p.text('In camp, look under Party and press A on whoever needs the bottle.', y) + 14
    p.later('My chest held quinine, peppermint oil, laudanum & calomel. The calomel was mercury. We were stronger than we knew.', y + 2)


def seven(p):
    y = p.picture(sketch.pose('fire', 0, 95), p.left - 40, 64, p.right - p.left + 80, None, 'a man with a fiddle by the fire, a wagon wheel behind him.', sky=22); y = p.head('MAKING CAMP', y + 8, 92)
    y = p.text('**Press B** wherever you are. Nothing in camp costs a day but these:', y) + 4; X = [p.left + 20, p.left + 200]
    y = p.table([['Rest', '1 to 9 days. The best medicine there is.'], ['Hunt', 'one day, and bullets. See page 12.'], ['Fish', 'one day, and patience. See page 13. Not at a fort.'], ['Trade', 'one day. One lot of a thing for one of another. If the offer is poor, press Up & wait a day.']], y, X) + 12
    y = p.text('**Pace & Meals** change with left & right, right there on the line. Look at them again at every fort: what was thrift in May is folly in August.', y) + 10
    y = p.text('**Party** shows who ails, and what is in the wagon. **Camp talk** is gossip, and now & then good advice. The **Logbook** has your last eight mishaps, in case you forgot. At a fort, the **Store** is open.', y) + 10
    y = p.text('**Save** writes the trip down in the middle of nowhere, which is where you will want it.', y) + 14; y = p.rule(y, p.left + 100, p.right - 100, lower=14)
    y = p.text('We ring the wagons at night. Folks back East think that is for defense. It is to keep the oxen from strolling home.', y, size=33) + 8
    p.text('On the plains there is no wood. You burn what the buffalo left. It burns hot. We do not speak of it.', y, size=33)


# the road goes over both pages: miles along it, where it lies on its own page, where its name is written and how wide that may run
PLACES = [('Independence', 0, 'S', 1, 1170, 870, 1040, 912, 280, 'A courthouse, & a store for everything.'), ('Kansas River', 102, 'R', 1, 1020, 650, 930, 470, 270, 'Pappin’s ferry.'), ('Big Blue', 185, 'R', 1, 880, 885, 790, 928, 230, 'Its ferry is shut. It is always shut.'), ('Fort Kearny', 304, 'S', 1, 735, 650, 640, 432, 280, 'Brand new on the Platte, this year.'), ('Chimney Rock', 554, '', 1, 585, 905, 490, 975, 280, 'You see it three days before you get there.'), ('Fort Laramie', 640, 'S', 1, 425, 650, 330, 470, 280, 'Still a trading post.'),
          ('Independence Rock', 830, '', 1, 268, 905, 170, 950, 300, 'Be here by July 4. Bring a chisel.'), ('South Pass', 932, '', 0, 1110, 1050, 965, 1085, 290, 'The top of the country, & flat as a table.'), ('Green River', 989, 'R', 0, 1000, 790, 1052, 742, 240, '20 ft deep. Take the ferry.'), ('Soda Springs', 1133, '', 0, 930, 480, 968, 430, 260, 'The water fizzes!'), ('Fort Hall', 1190, 'S', 0, 730, 412, 640, 232, 300, 'Hudson’s Bay men.'), ('Snake River', 1372, 'R', 0, 640, 760, 575, 806, 230, 'Hire the guide.'), ('Fort Boise', 1486, 'S', 0, 470, 560, 492, 418, 200, 'A garden!'),
          ('Blue Mountains', 1646, '', 0, 290, 340, 215, 202, 290, 'Coats on.'), ('The Dalles', 1771, '', 0, 170, 640, 214, 606, 240, 'Raft, or $10 for the Barlow Road.'), ('Oregon City', 1871, '', 0, 130, 960, 172, 918, 260, 'Wash your face.')]


def road(left, right):
    """Both pages at once, so that the line goes on where the fold is."""
    S = np.zeros((H, W*2), np.uint8); r = np.random.default_rng(77); sketch.R = np.random.default_rng(77); at = {n: (x + W*side, y) for n, _, _, side, x, y, *_ in PLACES}
    def curve(pts, n=26):
        p = np.array(pts, float); p = np.vstack([2*p[0] - p[1], p, 2*p[-1] - p[-2]]); out = []
        for a, b, c, d in zip(p, p[1:], p[2:], p[3:]):
            t = np.linspace(0, 1, n, endpoint=False)[:, None]; out.append(.5*(2*b + (c - a)*t + (2*a - 5*b + 4*c - d)*t**2 + (3*b - a - 3*c + d)*t**3))
        return np.vstack(out + [p[-2:-1]])
    def dashes(pts, wide=8, on=26, off=17):
        q = sketch.even(curve(pts), 5.); k = 0
        while k < len(q):
            stroke(S, q[k:k + on//5 + 1], wide, .6, 0); k += (on + off)//5
    def water(pts, wide=5):
        q = curve(pts); d = np.gradient(q, axis=0); n = np.stack([-d[:, 1], d[:, 0]], -1)/np.hypot(*d.T)[:, None]
        for o in (-9, 0, 9):
            stroke(S, sketch.even(q + n*o)[(4 if o else 0):], wide if o else wide*.6, 1.4, 0)
    water([(W + 1290, 500), (W + 1160, 590), (W + 1020, 650), (W + 960, 735)]); water([(W + 960, 790), (W + 880, 885), (W + 760, 900), (W + 690, 850)]); water([(955, 885), (1000, 790), (1035, 640), (1140, 575)]); water([(760, 650), (640, 760), (550, 776), (478, 756)]); water([(-12, 700), (70, 668), (170, 640), (258, 545), (330, 478), (405, 455)], 6)
    dashes([at[p[0]] for p in PLACES]); dashes([at['South Pass'], (935, 1030), (850, 900), (845, 650), at['Soda Springs']], 5, 14, 14); dashes([at['Blue Mountains'], (170, 345), (98, 450), at['The Dalles']], 5, 14, 14)
    def peak(x, y, s): # a mountain, its dark side to the east
        a, b, c = (x - s, y + s*.72), (x + r.uniform(-.1, .1)*s, y - s*.62), (x + s, y + s*.70); m = np.zeros(S.shape, np.uint8); cv2.fillPoly(m, [np.array([a, b, c], np.int32)], 1); S[m > 0] = 0; m[:] = 0; cv2.fillPoly(m, [np.array([b, (x + .16*s, y - .1*s), (x + .02*s, y + .25*s), (x + .22*s, y + .7*s), c], np.int32)], 1); x0, x1, y0, y1 = int(max(0, x - s - 9)), int(min(2*W, x + s + 9)), int(max(0, y - s)), int(min(H, y + s)); sub = np.zeros((y1 - y0, x1 - x0), np.uint8); hatch(sub, m[y0:y1, x0:x1] > 0, -.95, 9, 4.2); np.maximum(S[y0:y1, x0:x1], sub, out=S[y0:y1, x0:x1]); stroke(S, sketch.even(np.array([a, (x - .45*s, y + .03*s), b, (x + .4*s, y - .02*s), c])), 6.5, 1.8)
    for x, y, s in ((540, 318, 62), (474, 342, 46), (640, 1105, 62), (720, 1140, 88), (812, 1175, 60), (300, 1130, 104), (420, 1170, 60)):
        peak(x, y, s)
    def fir(x, y, s):
        stroke(S, sketch.even(np.array([(x, y), (x, y - s)])), 5, .8, 0)
        for k in range(4):
            w = s*(.42 - .09*k); yy = y - s*(.16 + .23*k); stroke(S, sketch.even(np.array([(x - w, yy), (x, yy - s*.18), (x + w, yy)]), 5), 5.5, 1.2, 0)
    for x, y in ((52, 850), (66, 1100), (128, 1160), (190, 1220), (46, 1215), (505, 1230)):
        fir(x, y, 60)
    x, y = at['Chimney Rock']; c = curve([(x - 84, y + 66), (x - 58, y + 50), (x - 26, y + 10), (x - 14, y - 112), (x, y - 122), (x + 14, y - 110), (x + 30, y + 8), (x + 62, y + 48), (x + 94, y + 68)]); m = np.zeros(S.shape, np.uint8); cv2.fillPoly(m, [c.astype(np.int32)], 1); S[m > 0] = 0; m[:] = 0; cv2.fillPoly(m, [np.vstack([c[len(c)//2:], [(x + 14, y + 66)]]).astype(np.int32)], 1); stroke(S, sketch.even(c), 6.5, 1.3); hatch(S, m > 0, -.95, 9, 4.2)
    x, y = at['Independence Rock']; t = np.linspace(np.pi, 0, 50); c = np.stack([x + 112*np.cos(t), y + 26 - 92*np.sin(t)**.7], -1); m = np.zeros(S.shape, np.uint8); cv2.fillPoly(m, [c.astype(np.int32)], 1); S[m > 0] = 0; stroke(S, sketch.even(c), 6.5, 1.6); m[:, :int(x + 34)] = 0; hatch(S, m > 0, -.95, 10, 4.2)
    for q in ([(-70, -14), (-58, -14)], [(-64, -30), (-64, -4)], [(-40, -4), (-40, -30), (-26, -18), (-12, -30), (-12, -4)]): # somebody was here
        stroke(S, sketch.even(np.array(q, float)*.8 + (x + 10, y - 26)), 4, .5, 0)
    for n, mile, kind, side, *_ in PLACES + [('Fort Bridger', 0, 'S', 0)]:
        x, y = at.get(n, (850, 900)); cv2.circle(S, (int(x), int(y)), 25, 0, -1)
        if kind == 'S':
            stroke(S, sketch.even(np.array([(x - 20, y + 17), (x - 20, y - 8), (x, y - 25), (x + 20, y - 8), (x + 20, y + 17), (x - 20, y + 17)])), 6, .8, 0); cv2.rectangle(S, (int(x - 5), int(y + 1)), (int(x + 5), int(y + 17)), 255, -1)
        elif kind == 'R':
            t = np.linspace(0, 6.6, 40); stroke(S, sketch.even(np.stack([x + 18*np.cos(t), y + 18*np.sin(t)], -1)), 6, .8, 0); stroke(S, np.array([(x - 11, y), (x - 4, y - 6), (x + 4, y + 5), (x + 11, y - 2)]), 5, .3, 0)
        else:
            cv2.circle(S, (int(x), int(y)), 12, 255, -1, cv2.LINE_AA)
    cx, cy = W + 1150, 330 # a rose, so that everybody knows where the trouble comes from
    for k in range(8):
        a = k*np.pi/4; l = 108 if k % 2 == 0 else 62; tip, s1 = np.array([cx + l*np.sin(a), cy - l*np.cos(a)]), np.array([cx + 17*np.sin(a + .7), cy - 17*np.cos(a + .7)]); s2 = np.array([cx + 17*np.sin(a - .7), cy - 17*np.cos(a - .7)]); stroke(S, sketch.even(np.array([s2, tip, s1])), 5, .7, 0); m = np.zeros(S.shape, np.uint8); cv2.fillPoly(m, [np.array([tip, s1, (cx, cy)], np.int32)], 1); S[m > 0] = 235
    for p, x0 in ((left, 0), (right, W)):
        p.ink = np.maximum(p.ink, S[:, x0:x0 + W].astype(np.float32)/255*.92)
    for n, mile, kind, side, _, _, x, y, w, note in PLACES:
        p = (left, right)[side]; p.line(f'**{n}**', x, y, 31); p.line(f'{mile} miles', x, y + 38, 29); p.text(note, y + 74, x, x + w, 26, 1.26, say=False); p.tell(f'{n}, {mile} miles{", store" if kind == "S" else ", river" if kind == "R" else ""}. {note}')


def eight(p):
    p.head('THE ROAD,', 84, 92, 700, False)
    p.text('**Fort Bridger** & its store: 86 miles longer', 926, 598, 830, 26, 1.26, say=False); p.text('**Walla Walla** & store: +50', 232, 30, 205, 26, 1.26, say=False); p.tell('South of the Green River a second road goes by Fort Bridger, which has a store. It is 86 miles longer and spares you the river. From the Blue Mountains one may go by Fort Walla Walla, which also has a store, 50 miles longer.')
    y = 1300; y = p.text('**On the map,** left takes your eye on toward Oregon & right back home. Up asks a scout what lies there, down tells its history, and A its story.', y, p.left, p.right, 34) + 10
    y = p.text('**Stop & look around** at each place: there is somebody there with a story, and a choice in it. You get one answer, and only till the next stop. The price is always named first. South Pass is twenty miles wide, and we argued whether we had crossed it.', y, size=34)


def nine(p):
    p.head('PLACE BY PLACE', 84, 92, 120, False); y = 230; p.line('a house is a store', 205, y, 31); p.line('a ring is a river', 205, y + 58, 31); p.line('small dots: the long way round', 205, y + 116, 31)
    ink = np.zeros((H, W), np.uint8); x = 158; yy = y + 30; stroke(ink, sketch.even(np.array([(x - 18, yy + 15), (x - 18, yy - 7), (x, yy - 22), (x + 18, yy - 7), (x + 18, yy + 15), (x - 18, yy + 15)])), 5.5, .8, 0); t = np.linspace(0, 6.6, 40); stroke(ink, sketch.even(np.stack([x + 17*np.cos(t), yy + 58 + 17*np.sin(t)], -1)), 5.5, .8, 0)
    for k in (-30, -4, 22):
        stroke(ink, np.array([(x + k - 5, yy + 118), (x + k + 1, yy + 117), (x + k + 7, yy + 118)], float), 5.5, .2, 0)
    np.maximum(p.ink, ink/255.*.92, out=p.ink)
    y = p.text('**The forks** are at South Pass, the Blue Mountains & the Dalles. Straight on is 1,871 miles. By way of every fort it is 2,007, and they give you a stamp for stubbornness.', 1230, p.left, p.right, 34) + 12
    y = p.text('Everybody carves a name on Independence Rock. A priest who passed it called it the great register of the desert. Mine is on the north side, low down. I had no ladder.', y, p.left, p.right, 34) + 12
    p.later('Mostly it was not one road but a hundred, side by side, a mile wide in places. In the soft rock the ruts are still as deep as a man’s hip.', y)


def ten(p):
    y = p.head('RIVERS', 84, 100); y = p.picture(sketch.pose('field-ford', 0, 119), p.left - 40, y - 10, p.right - p.left + 80, None, 'oxen and wagon up to their middles in a river, a man at the leader’s head.') + 4
    y = p.text('**Look at the depth first,** then choose, then hold your breath. The Kansas & the Blue run 1 to 3 ft, the Snake 6 to 8, the Green 20. Of a hundred crossings, how many go wrong:', y) + 6
    y = p.table([['Ford', 'Up to 2 ft: 4, but 12 at the Big Blue, where the bottom is bad. To 3 ft: 32. Deeper: 90.'], ['Float', '10; add 15 in a storm & 12 on the Snake. Under 2 ft she drags, and it is 53.'], ['Ferry', '2. It costs $5, and 1 to 3 days in line. At the Kansas & the Green.'], ['Guide', '2. On the Snake. He asks a coat, and one more for every four animals you shot. Six at most.']], y, [p.left + 10, p.left + 170], 34) + 12
    y = p.text('**Any crossing takes a day.** Waiting one may bring the water down a foot & a half, or up half a foot; it does everybody good either way. Rain on the day you arrive puts on a foot & a half.', y) + 10
    y = p.text('**If she goes over** you lose an ox, up to 65 lb of food & 15 bullets. One time in five, you lose somebody.', y) + 14; y = p.rule(y, p.left + 100, p.right - 100, lower=14)
    y = p.text('To float a wagon: wheels off, tar & tallow in every seam, and pray in the direction of the current.', y, size=33) + 6
    p.text('The ferryman says it takes a day. A grave takes longer.', y, size=33)


def eleven(p):
    y = p.head('TROUBLES', 84, 100); pic = p.picture(sketch.pose('lightning', 0, 34), p.right - 540, y - 20, 570, (.32, .06, 1, .98), 'a twister comes down on a line of wagons.'); y = p.text('One day in six or so, something happens. A is most often the brave answer & B the dear one. Counted in a hundred days:', y + 4, holes=[(p.right - 520, 0, W, pic - 20)]) + 8; y = max(y, pic - 6); c = [p.left, p.left + 306, p.left + 372]
    y = p.table([['Sickness', '3', 'or more. A gives 1 medicine. See page 6.'], ['Something breaks', '4', 'A fits the spare at once. No spare: 3 days, or 1 for a carpenter.'], ['Night riders', '2', 'A stands watch, page 12. B: 75 lb gone.'], ['An ox strays', '2', 'A looks for it, 2 days. B lets it go.'], ['Berries!', '2', '25 lb, whoever picks them.'], ['The way is shut', '4', 'In the mountains. 3 days, dig or go round.'], ['Fire in the wagon', '1', '40 lb & a coat, whatever you do.'], ['A hungry family', '1', 'A gives 50 lb. They have medicine.'], ['Twister', '7', 'In a storm, on the plains. A shelters 2 days. B loses 50 lb & 2 coats.'], ['Blizzard', '8', 'In snow. A sits it out, 3 days. B loses an ox & a medicine.'], ['Bad water', '8', 'On hot days. A boils it, 1 day. B, and somebody is sorry.']], y, c, 32, 1.28) + 10
    y = p.text('**Days you wait out are days of rest,** and mend folks as well.', y, size=33) + 6
    y = p.text('If you find a grave with a name you know, that was your last party.', y, size=33) + 10
    p.later('Of those who went, about one in twenty never arrived. Seldom arrows. Mostly water, wheels & each other’s guns.', y)


def twelve(p):
    y = p.head('HUNTING', 84, 92); pic = p.picture(sketch.pose('buck', 2, 20), p.right - 590, y - 30, 610, (.14, 0, 1, 1), 'a stag among the trees.'); h = [(p.right - 575, 0, W, pic + 8)]
    y = p.text('A day, and 32 seconds of it count. Walk to aim, eight ways. **Tap A** and it fires where you face. **Hold A** and your feet stay put: turn, and it goes off by itself when something crosses the sights.', y + 4, holes=h) + 10; y = max(y, pic - 40)
    y = p.table([['Rabbit', '8 lb', 'quick & narrow. Leave it to the dog.'], ['Deer', '57 lb', 'the honest supper.'], ['Buffalo', '100 lb', 'as far as South Pass, and slow.'], ['Bear', '100 lb', 'after it, and the same.']], y, [p.left + 10, p.left + 190, p.left + 350]) + 8
    y = p.text('One bullet a shot, and a breath to load. **100 lb** is all you can carry back, so stop when you have it. Shoot for the pot and not for sport: the guide on the Snake counts what you killed.', y) + 22
    y = p.head('NIGHT RIDERS', y, 80); pic = p.picture(sketch.pose('riders', 0, 68), p.left - 20, y - 8, 560, (.12, .0, .92, 1), 'a rider against the moon.'); h = [(0, 0, p.left + 560, pic + 6)]
    y = p.text('**Three of them,** a second apart. The first comes from the __left__. The second from up the hill. The third from the side the second did not. You cannot walk, only turn. You need 3 bullets, and nerve.', y, holes=h) + 12; y = max(y, pic + 8)
    y = p.text('Stop all three and nothing is lost. Let one through & it is 75 lb, and somebody hurt. **B lets them have the food,** and nobody is hurt at all. No shame in it.', y)


def thirteen(p):
    y = p.head('FISHING', 84, 92); pic = p.picture(sketch.pose('rise', 2, 60), p.right - 600, y - 24, 620, (.0, 0, 1, 1), 'two anglers before the moon, the rod bent double.'); h = [(p.right - 588, 0, W, pic + 6)]
    y = p.text('A day, no bullets, at any camp but a fort. You have 17 seconds. **Let go of A** and the hook sinks. **Hold it** to reel in.', y + 4, holes=h) + 10; y = max(y, pic + 4)
    y = p.text('Near the top swim 9 lb fish, quick ones. In the middle, 21 lb, going the other way. At the bottom, slow as deacons, **33 lb.** The deep ones want playing: reel till the line creaks, ease off, reel again. It eases faster than it strains, but hold on too long & it snaps.', y) + 18
    y = p.head('THE RAPIDS', y, 84); y = p.picture(sketch.pose('columbia', 1, 60), p.left + 130, y - 14, p.right - p.left - 260, (0, .06, 1, .98), 'a raft goes down between waves as tall as a house.') + 4
    y = p.text('At the Dalles the road stops. **Pay $10** for the Barlow Road, & drive the last 100 miles; or **build a raft** and be there by supper. 15 seconds of white water, some 18 rocks. Each one you find costs 40 lb & 10 bullets, and hurts somebody.', y) + 10
    y = p.text('**When the sign shows, lean hard right** and stay there. Miss the dock and 100 lb more go by.', y) + 14
    p.later('On Laurel Hill they let the wagons down by ropes, tied round trees. You may still see where they cut in.', y)


def fourteen(p):
    y = p.head('THE FAR END', 84, 92); y = p.picture(sketch.pose('oregon', 0, 120), p.left + 10, y - 14, p.right - p.left - 20, (0, .12, 1, 1), 'five people and a wagon, and a white mountain ahead.') + 2
    y = p.text('**They will ask what it came to.** For each one living 200, & 100 more for every step of health above Dire. For the wagon 50, an ox 4, a coat or spare 2. For 25 lb of food, $5 or 50 bullets, 1. All of it once for a banker, twice for a carpenter, three times for a farmer.', y) + 10
    y = p.text('The **Ten Best** hang behind the title page, under three letters of the leader’s name. And there are **twelve stamps**, for those who arrive:', y) + 8; a, b, c = p.left + 6, p.left + 372, p.left + 712; y0 = y
    p.table([['as Banker', 'five alive', 'broke: $0 left'], ['as Carpenter', 'no animal shot', '4,000 points'], ['as Farmer', 'raft at the dock', '130 days or less'], ['all 2,007 miles', 'by Barlow’s Road', '15 stories heard']], y, [a, b, c], 32, 1.36, ''); y += 4*32*1.36 + 16
    y = p.text('**If all are lost,** you choose what the stone says. The next party you send will come by it.', y) + 10
    y = p.text('Sixteen pictures go with the road. Each shows itself once a trip, at its hour; the picture show has them all. The songbook has twenty tunes.', y) + 12
    y = p.later('Some four hundred thousand came this way before the railroad did. The land was not empty when we got here, & we knew it. That belongs in the book too.', y + 2)


def cover(p):
    """The inside of the front: every day of the first time over, five to a bundle."""
    r = p.r; n = 0; y = 250
    while n < 163:
        x = p.left + 60 + r.uniform(-8, 8)
        while x < p.right - 190 and n < 163:
            k = min(5, 163 - n); n += k
            for i in range(min(4, k)):
                p.pen([(x + i*24, y + r.uniform(-6, 6)), (x + i*24 + r.uniform(-5, 5), y + 74 + r.uniform(-7, 7))], 8, 1.4)
            if k == 5:
                p.pen([(x - 18, y + 62), (x + 92, y + 10)], 8, 1.4)
            x += 142 + r.uniform(-6, 10)
        y += 118
    p.line('163 days', p.left + 60, y + 34, 54, 'bold'); p.line('and I would not take back above a dozen.', p.left + 60, y + 118, 38); p.tell('Inside the cover are 163 strokes in bundles of five. 163 days, and I would not take back above a dozen.')


def fifteen(p):
    """Here the book ends, or so it says."""
    p.text('The rest of this book I have left empty, in case there is another road.', 640, 330, 1100, 40)
    c = np.array([650, 1010.]); p.pen([c + (6, 60), c + (22, 190), c + (2, 330)], 8); [p.pen([c, c + 44*np.array([np.cos(a - .30), np.sin(a - .30)]), c + 84*np.array([np.cos(a), np.sin(a)]), c + 44*np.array([np.cos(a + .30), np.sin(a + .30)]), c], 6) for a in np.arange(8)*np.pi/4 + .1]; p.blot(c[0], c[1], 15) # a flower was pressed here once
    p.line('from the Platte.', 720, 1290, 36); p.tell('Picture: a wildflower with eight petals. From the Platte.')


def sixteen(p):
    y = p.head('THE HOUSE', 84, 92); y = p.text('**So you turn empty pages too.** Then you may know the rest. The contents keep quiet about these five, and so should you. What the house does when it is touched:', y + 2) + 12
    X = [p.left + 2, p.left + 218]; y = p.table([
        ['Bottles', 'rock when pushed, more so near the neck, and the drink rocks after them. The big ones go slow & ring low, the small ones quick & high. Keep the finger down & run it along the shelf.'],
        ['Glasses', 'hop, and are glad to be put back.'], ['The tin mug', 'says pew. It says it again when it comes down.'],
        ['The stool', 'climbs a turn if you touch the seat, three times, then it is low again. Pull at its legs and it goes with you.'],
        ['Lamps', 'swing when knocked, those out in the street too. Every flame in here burns after its own fashion.'],
        ['The poster', 'comes off its nail to be looked at.'],
        ['The candle', 'goes out at a touch, and on again at another. Hold on & you may carry it about. ~~Not near the poster~~ Near the poster. Somebody across the street will have words for you. Touch the bare nail for a new one.'],
        ['Windows', 'may be tapped, from outside as well. Then the drops run.'],
        ['The screen', 'has a little dust on it. Your hand takes it off.'],
        ['This ribbon', 'stays where you lay it. Its end finds page 2.'],
        ['All the rest', 'gives up a breath of dust, or clinks if metal.'],
        ['Far ends', 'show only in a very wide window. On the bar stands a machine no bigger than a playing card. Pick it up: it runs the same game, and its lamp has another colour every time. On the right hangs a clock, with a family in it.']], y, X, 33, 1.31) + 12
    p.text('The **right button**, held, turns your head a little; let go & it turns back. On a tired engine the house puts its finery away by itself, piece by piece, & never says a word.', y, size=33, lead=1.31)


SKY, SKY_CROP = ('incident-08', 0, 60), None


def seventeen(p):
    y = p.picture(sketch.pose(*SKY), p.left - 40, 60, p.right - p.left + 80, SKY_CROP, 'a tornado comes over the plain toward the wagon.', sky=20); y = p.head('ITS WEATHER', y + 10, 92)
    y = p.text('**Before you set out** there are nine kinds of day outside, and you never know which will be there: clear, cloudy, dusty, rain, the hour after rain, fog, snow, bright frost and thaw. One turns into another every few minutes. From dawn to dawn is five, night & moon included.', y, size=35, lead=1.34) + 11
    y = p.text('**Once you are on the road** the sky in here is the one over your wagon, by & by at first, then day for day. And **the house knows it before you do:** it clouds over in here while you still drive in the sun. The storm is a tenth kind, and only your road can call it.', y, size=35, lead=1.34) + 11
    y = p.text('**The hour is how tired they are.** Let them rest & it is day in the saloon. Every day without a camp makes it later, faster if you push or somebody is sick, until you are playing by lamplight. Rest, and the sun comes up on them and on you.', y, size=35, lead=1.34) + 11
    y = p.text('**What strikes them strikes here.** If the wind gets up & the light goes bad, there is a tornado about. It may pass you by. If not, it comes here in the same moment, and stays for as long as you look it in the eye. So does a blizzard. The rapids & a burial you will feel as well.', y, size=35, lead=1.34) + 11
    y = p.text('Drops on the panes gather until they are heavy, then run. Frost begins at the foot of the glass, where it is coldest. On a fair day a sunbeam may cross the machine.', y, size=35, lead=1.34) + 10
    p.later('I once sat out a whole night in here, only to see whether the morning would come. It did.', y)


def eighteen(p):
    y = p.head('THE PIANO', 84, 92); top = y + 2; ink = np.zeros((2*300, 2*1076), np.uint8); q = lambda pts, w=9, c=False: sketch.stroke(ink, sketch.even(np.array(pts + pts[:1] if c else pts, float)), w, 1.4); n = 13; w = 2076/n; at = lambda i: 36 + i*w
    q([(at(0), 24), (at(n), 24), (at(n), 560), (at(0), 560)], 11, True); [q([(at(i), 24), (at(i), 560)], 7) for i in range(1, n)]; blacks = {1: '2', 2: '3', 4: '5', 5: '6', 6: '7', 8: '9', 9: '0', 11: '=', 12: '←'}
    for i in blacks:
        x = at(i); m = np.zeros(ink.shape, np.uint8); cv2.rectangle(m, (int(x - 46), 28), (int(x + 46), 330), 1, -1); ink[m > 0] = 0; m[222:, :] = 0; hatch(ink, m > 0, -.9, 8, 6); q([(x - 46, 28), (x - 46, 330), (x + 46, 330), (x + 46, 28)], 9)
    p.lay(cv2.resize(ink, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA).astype(np.float32)/255, p.left, int(top), .93); p.tell('Picture: thirteen white keys with the letters Q W E R T Y U I O P, two brackets and the backslash on them, and nine black ones with 2 3, 5 6 7, 9 0, the equals sign and the arrow that rubs out.')
    for i, c in enumerate('QWERTYUIOP[]\\'):
        p.line(c, p.left + at(i + .5)/2 - p.width(c, 40, 'bold')/2 - 1, top + 204, 40, 'bold')
    for i, c in blacks.items():
        p.line(c, p.left + at(i)/2 - p.width(c, 32, 'bold')/2 if c != '←' else p.left + at(i)/2 - 14, top + 112, 32, 'bold') if c != '←' else p.pen([(p.left + at(i)/2 + 13, top + 138), (p.left + at(i)/2 - 12, top + 138), (p.left + at(i)/2 - 2, top + 129), (p.left + at(i)/2 - 12, top + 138), (p.left + at(i)/2 - 2, top + 147)], 5)
    y = top + 314; o = dict(size=34, lead=1.33)
    y = p.text('**The row under the numbers** is white, from the middle C on. The numbers are black. The lid shuts, and both pedals do what they should.', y, **o) + 9
    y = p.text('**Five people sit behind you** by the window. They will never tell you that they listen. But while the title stands on the machine, or its songbook lies open, __play the tune along with it__, in any octave. A little early or late is forgiven, & what belongs to the chord does no harm.', y, **o) + 9
    y = p.text('**Each right note** glows, and counts one cent. Keep a run going & it counts 2, then 3, then 4, and every time it grows they throw as many coins. One slip costs you a third of the run, two in a row the whole of it.', y, **o) + 9
    y = p.text('**Play a song from first bar to last** and it gets its stars:', y, **o) + 2
    y = p.table([['one', 'a quarter of the notes', 'four', '78 in the hundred'], ['two', '45 in the hundred', 'five', '90 in the hundred,'], ['three', '62 in the hundred', '', 'and a seal']], y, [p.left + 30, p.left + 150, p.left + 590, p.left + 710], 33, 1.31) + 9
    y = p.text('As many hands clap as there are stars. Once. Then the wind brings you the sheet, with the stars stamped on, and lays it on the pile on the piano. Touch the pile to spread it out & thumb through. Play a song better & it is stamped anew.', y, **o) + 9
    y = p.text('There are **twenty songs.** They say that if all of them have five stars, the machine turns into one lump of gold, for good, & rather badly carved. Once you set out they stop listening, & it is only a piano.', y, **o) + 10
    p.later('It is so. I have seen it.', y)


def nineteen(p):
    y = p.head('IF THEY ALL COME', 84, 88); o = dict(size=35, lead=1.34); y += 4
    y = p.text('**When a wagon reaches the valley** the house knows it. The sun is out over the street before you have read the page to its end, whatever the sky was doing.', y, **o) + 11
    y = p.text('**The five by the window put down their cards.** There are only five, so do not look for a theatre. If one of yours is left to tell of it they are kind about it. The more of you come in, the louder they get, & for all five there are whistles and a boot or two on the floor.', y, **o) + 11
    y = p.text('**Then the piano sits in** with the song the machine is playing. Nobody is on the stool. Lay your hands on the keys and it lets you have them.', y, **o) + 11
    y = p.text('**The mail comes** a moment after. A card blows in at the door & stands before you. Turn it over: there is your whole road, in few words, & who did not see the end of it. Touch beside it, and it goes to the others on the piano, left of the music. They keep sixty.', y, **o) + 11
    y = p.text('**And they stay merry.** For as long as you are there somebody will shout, or laugh, or slap down a card that wins. They have forgotten why by then. It is catching all the same.', y, **o) + 11
    y = p.text('**If you have lost nobody,** there is a thing more. Turn over.', y, **o) + 10
    p.later('Buried my brother at Ash Hollow. They clapped very softly. I had not thought they would.', y)


def twenty(p):
    y = p.head('ONE ON THE HOUSE', 84, 88); ink = np.zeros((2*1060, 2*340), np.uint8); q = lambda pts, w=9, k=1.4: sketch.stroke(ink, sketch.even(np.array(pts, float)), w, k); r = p.r
    # a mug, and what comes down into it from above the edge of the page
    [q([(x + 5*np.sin(t/90 + x), t) for t in range(0, 1392, 24)], 7) for x in (318, 352)]; q([(335, 60), (334, 420)], 4); q([(336, 700), (334, 1100)], 4)
    m = np.zeros(ink.shape, np.uint8); foam = [(150 + 40*i, 1392 - 26*abs(np.sin(i*1.9 + .6)) - 14) for i in range(10)]; q([(142, 1410)] + foam + [(522, 1410)], 9)
    q([(140, 1400), (150, 1830), (170, 1868), (330, 1876), (495, 1868), (514, 1830), (526, 1400)], 11); q([(146, 1500), (240, 1512), (330, 1496), (430, 1514), (520, 1500)], 7); q([(524, 1470), (600, 1462), (646, 1510), (650, 1640), (622, 1730), (566, 1762), (516, 1752)], 11); q([(522, 1520), (580, 1512), (600, 1550), (602, 1630), (582, 1690), (518, 1704)], 9)
    cv2.fillPoly(m, [np.array([(160, 1524), (508, 1524), (500, 1826), (168, 1826)])], 1); hatch(ink, m > 0, -.95, 15, 6)
    for x, t in ((232, 1580), (300, 1660), (390, 1600), (430, 1740), (270, 1770), (356, 1790)): cv2.circle(ink, (x, t), 11, 0, -1); q([(x + 9*np.cos(a), t + 9*np.sin(a)) for a in np.linspace(0, 6.3, 14)], 4, .3)
    q([(40, 1896), (90, 1922), (260, 1934), (420, 1926), (560, 1938), (650, 1908), (664, 1890)], 7); q([(110, 1968), (180, 1974)], 6)
    for x, t in ((96, 1330), (60, 1420), (590, 1350), (640, 1410), (108, 1262)): q([(x, t - 13), (x + 8, t + 3), (x, t + 12), (x - 8, t + 3), (x, t - 13)], 6, .4)
    p.lay(cv2.resize(ink, None, fx=.5, fy=.5, interpolation=cv2.INTER_AREA).astype(np.float32)/255, int(p.right - 330), int(y - 4), .93); p.tell('Picture: a glass of beer with a good head on it. A thin stream comes down into it from above, and nobody is pouring.'); o = dict(size=34, lead=1.33); R = p.right - 350; top = y; y += 4
    y = p.text('**All five through, and a beer comes down the bar.** Whoever sends it knows how hard. It stops by itself, and may knock the tin mug aside. On a tall narrow window it comes over the top of the machine.', y, x1=R, **o) + 10
    y = p.text('**Touch it to take it.** Then hold on, & you drink, as long as you like. Let go to stop. Touch beside it to put it down.', y, x1=R, **o) + 10
    y = p.text('**Wait a moment** by an empty one. It fills again from above. I have looked up. There is no one there. Some goes on the bar, more every time, & it never quite dries.', y, x1=R, **o) + 10
    y = p.text('**It is honest beer.** After two the floor is not where you left it. After three there are more lamps. The mug shows what is left, you do not.', y, x1=R, **o) + 10; y = max(y, top + 1010)
    y = p.text('**Nobody has stood after five.** The machine plays you to sleep, & somebody puts you out in the street. You get up on one knee, then on two feet. The machine knows nothing of you, the bar is dry, the doors are where they were. Only the cards on the piano are still yours.', y, **o) + 10
    p.later('So that is how one starts again.', y)


def back(p):
    """The inside of the back: what was still to be bought."""
    y = p.line('**At the store**', p.left + 330, 330, 52) and 440; p.tell('At the store')
    p.cross = (2,) # done with, not regretted: one stroke will do, and it can still be read
    # written at four sittings, whenever something had run out or broken: hence the cup and the twine twice, further down
    for t, x, size, ink in (('~~coffee~~', 0, 46, .93), ('~~salt~~', 3, 46, .93), ('~~new cup~~', -2, 46, .93), ('~~nails~~', 1, 46, .93), ('new cup', 9, 48, .80), ('~~twine for book~~', 5, 47, .82), ('Ida’s birthday', -5, 45, .95), ('~~better twine for book~~', 7, 47, .76)):
        p.line(t, p.left + 330 + x, y, size, shade=ink, say=False); y += 88
    for t in ('coffee, crossed out', 'salt, crossed out', 'new cup, crossed out', 'nails, crossed out', 'new cup', 'twine for book, crossed out', 'Ida’s birthday', 'better twine for book, crossed out'):
        p.tell(t)


def dot(p, x, y):
    ink = p.ink[int(y) - 6:int(y) + 7, int(x) - 6:int(x) + 7]; t = np.zeros(ink.shape, np.uint8); cv2.circle(t, (6*16 + int(p.r.integers(-12, 12)), 6*16 + int(p.r.integers(-20, 20))), int(p.r.uniform(2.4, 3.8)*16), 255, -1, cv2.LINE_AA, 4); np.maximum(ink, t/255.*.85, out=ink)


Page.blot_dot = dot
PAGES = [(cover, 'Inside the front cover'), (one, 'Cascade Path'), (two, 'What is where'), (three, 'The machine and its handles'), (four, 'Before you go'), (five, 'A day’s road'), (six, 'Keeping folks alive'), (seven, 'Making camp'), (eight, 'The road, place by place'), (nine, 'The road, place by place'), (ten, 'Rivers'), (eleven, 'Troubles'), (twelve, 'Hunting and night riders'), (thirteen, 'Fishing and the rapids'), (fourteen, 'The far end'), (fifteen, 'An empty page'), (sixteen, 'The house'), (seventeen, 'Its weather'), (eighteen, 'The piano'), (nineteen, 'If they all come'), (twenty, 'One on the house'), (back, 'Inside the back cover')]


def main():
    proof = Path(sys.argv[sys.argv.index('--proof') + 1]) if '--proof' in sys.argv else None; want = [int(a) for a in sys.argv[1:] if a.isdigit()] or list(range(len(PAGES))); OUT.mkdir(parents=True, exist_ok=True); note = OUT/'notebook.json'; book = json.loads(note.read_text(encoding='utf-8')) if note.exists() and len(want) < len(PAGES) else {}
    if 8 in want or 9 in want:
        want = sorted({*want, 8, 9})
    pages = {n: Page(n, PAGES[n][1]) for n in want}
    for n, p in pages.items():
        PAGES[n][0](p)
        if n == 9:
            road(pages[8], p)
    for n, p in pages.items():
        if 1 < n < 15 or 15 < n < 21:
            p.number()
        a = np.uint8(255 - p.done()*255); (Image.fromarray(a).save(proof/f'{n:02}.png') if proof else Image.fromarray(a).convert('RGB').save(OUT/f'{n:02}.webp', quality=58, method=6)); book[str(n)] = {'title': p.title, 'said': p.said, 'spots': p.spots}; print(n, 'done', flush=True)
    if not proof:
        note.write_text(json.dumps({k: book[k] for k in sorted(book, key=int)}, ensure_ascii=False, separators=(',', ':')) + '\n', encoding='utf-8', newline='\n')


if __name__ == '__main__':
    main()

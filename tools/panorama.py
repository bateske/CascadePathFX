"""Cascade Path FX | One-bit travel plates

Draw a 128 x 48 vertical slice of the world, ready for a foreground wagon
and two independent HUD strips. All coordinates are final-size pixels.
Run as a script to inspect the different landscapes in build/panorama.png.
"""
from functools import lru_cache
from math import cos, sin, pi
from pathlib import Path
from random import Random

from PIL import Image, ImageChops, ImageDraw

K, CLEAR, W = 0, 128, 255
MASK = [0 if i == CLEAR else 255 for i in range(256)]
SIZE = (128, 48)


class Plate:
    """Wrap each stroke as it is drawn. Leave a one-pixel rim where
    silhouettes in adjacent planes might otherwise run together.
    """
    def __init__(self, night=False, tick=0):
        self.image = Image.new("L", SIZE, CLEAR)
        self.d = ImageDraw.Draw(self.image)
        self.night = night
        self.t = tick

    @staticmethod
    def stroke(draw, points, color):
        left, right = min(points[::2]), max(points[::2])
        for n in range(left // 128, right // 128 + 1):
            p = points if not n else tuple(a if i & 1 else a - n*128
                                         for i, a in enumerate(points))
            draw(p, fill=color)

    def dot(self, x, y, c=K):
        self.d.point((x % 128, y), c)

    def line(self, *points, c=K):
        self.stroke(self.d.line, points, c)

    def poly(self, *points, c=K):
        self.stroke(self.d.polygon, points, c)

    def h(self, x, y, w, c=K):
        self.line(x,y,x+w-1,y,c=c)

    def v(self, x, y, h, c=K):
        self.line(x,y,x,y+h-1,c=c)

    def box(self, x, y, w, h, c=K):
        self.stroke(self.d.rectangle, (x,y,x+w-1,y+h-1), c)

    def disk(self, x, y, w, h, c=K):
        self.stroke(self.d.ellipse, (x-w,y-h,x+w,y+h), c)

    def matte(self, rim=True):
        mask = self.image.point(MASK)
        if rim:
            # Side and top light. Do not let the bottom edge wrap vertically.
            cover = ImageChops.lighter(ImageChops.offset(mask,1,0),
                                       ImageChops.offset(mask,-1,0))
            top = ImageChops.offset(mask,0,-1)
            top.paste(0,(0,47,128,48))
            cover = ImageChops.lighter(cover, top)
            self.image.paste(W, (0,0,128,48), ImageChops.subtract(cover,mask))
            mask = ImageChops.lighter(mask,cover)
        return self.image, mask

    def overlay(self, matte, x=0):
        image, mask = matte
        self.image.paste(ImageChops.offset(image,x,0), (0,0),
                         ImageChops.offset(mask,x,0))

    def cloud(self, x, y, tall):
        # Contour and shadow broken by two horizontal cuts of sunlight.
        if tall:
            self.disk(x-5,y-2,5,3)
            self.disk(x+2,y-4,6,5)
            self.disk(x+8,y-2,5,3)
            self.box(x-11,y-2,24,4)
            self.disk(x-5,y-2,4,2,W)
            self.disk(x+2,y-4,5,4,W)
            self.disk(x+8,y-2,4,2,W)
            self.h(x-14,y,22)
            self.h(x-9,y-1,6,W)
            self.h(x+6,y+1,12)
            self.h(x,y+3,7)
        else:
            self.h(x-10,y,15)
            self.h(x-6,y-1,11)
            self.h(x-2,y-2,4)
            self.h(x+2,y+1,8)
            self.h(x+12,y+1,2)

    def bird(self, x, y, step):
        rise = (2,2,1,1,0,1,1,2)[step % 8]
        span = 2 if rise==2 else 3
        self.line(x-span,y-rise, x-1,y-1, x,y, x+1,y-1, x+span,y-rise)

    def sky(self, site, t):
        # Fill the sky with the shadow of the earth, from overhead down to
        # the far hills. The advancing edge breaks into long bands at dusk.
        altitude = 64 - abs(((t+64) % 256)-128)
        self.box(0,0,128,48,W)
        cut = min(48, max(-6, 10-altitude))
        if cut>0:
            self.box(0,0,128,cut)
        if -4 <= cut < 37:
            for i in range(4):
                x = 32*i + (site*31 + t)//2
                self.h(x, cut, 27+i)
                self.h(x+4, cut+1, 19+i*2)
                self.h(x+8, cut+2, 8+i*3)

        x = sunx(site,t)
        y = 23 - round(15*sin(pi*(t%128)/128)) + max(0,13-abs(altitude))
        if altitude < 0:
            rr = Random(site+801)
            for i in range(25):
                a, b = rr.randrange(128), rr.randint(1,21)
                if b+3>=cut or (a-x)**2+(b-y)**2<65:
                    continue
                self.dot(a,b,W)
                if i%5==0 and (t+i*9)%48<8:
                    self.h(a-1,b,3,W)
                    self.v(a,b-1,3,W)
            # A meteor in the hour before sunrise.
            u = t-200-site
            if 0 <= u<14:
                v = min(13,u)
                w = max(0,u-4)
                self.line(72-2*w,1+w,72-2*v,1+v,c=W)
            self.disk(x,y,6,6,W)
            self.disk(x+2,y-2,5,5)

        # A cloud bank is behind the sun at midday and dissolves after
        # sunset. The small open V's are a migrating flock of geese.
        if cut<15:
            p = Plate()
            drift = -t//2 - 17*site
            p.cloud(drift+19, 10+site%3, True)
            p.cloud(drift+72, 6, False)
            if site not in PEAKS:
                p.cloud(drift+95, 14, False)
            for i,(dx,dy) in enumerate(((0,0),(8,3),(15,0))):
                a=(t-15)*2-19+dx
                if -3 <= a <= 130:
                    p.bird(a,5+(site%3)+dy,t+i*3)
            if altitude>=0:
                p.disk(x,y,10,10,CLEAR)
            if cut>=-1:
                p.d.rectangle((0,0,127,cut+3),CLEAR)
            self.overlay(p.matte(False))
        if altitude>=0:
            self.disk(x,y,6,6)
            self.disk(x,y,5,5,W)
            if altitude >= 15:
                for a,b,c,d in [(8,0,9,0),(0,8,0,9),(6,6,7,7),(6,-6,7,-7)]:
                    for s in (-1,1):
                        self.line(x+a*s,y+b*s,x+c*s,y+d*s)
            else:
                self.h(x-11,y+1,15)
                self.h(x-4,y+3,15)

    def pine(self, x, y, h):
        top = y-h
        self.v(x,top,h+1)
        if h>=15:
            self.box(x-1,y-4,3,5)
        for i in range(3, h-1, 3):
            w = min(h//4, (i+2)//3)
            self.poly(x,top+max(0,i-5),x-w,top+i,x,top+i-1,x+w,top+i)
            if i>7 and i+2<h:
                self.h(x-w+1,top+i, max(1,w//2),W)
                self.dot(x+w-1,top+i+1)
            if i>5:
                self.dot(x-w,top+i-1)
        self.h(x-2,y,5)

    def cottonwood(self, x, y, h):
        w=h//3
        self.line(x-2,y,x,y-h//3,x-1,y-h+4)
        self.line(x,y,x+1,y-h//3,x+4,y-h*2//3)
        self.line(x+1,y-h//3,x-w,y-h*2//3)
        self.poly(x-2,y,x,y-h//2,x+1,y-2,x+3,y)
        z=y-h+w
        r=max(2,w*2//3)
        for a,b in ((-w+2,2), (w,2),(0,-2),(-2,-1),(2,3)):
            self.disk(x+a,z+b,r,r)
        self.h(x-r,z-r+1,3,W)
        self.line(x-w-r+4,z,x-w-r+6,z-1,x-w+1,z-1,c=W)
        self.h(x+w-2,z-r+4,3,W)
        self.h(x-2,z+3,2,W)
        self.h(x-6,y,12)

    def peak(self, x, y, w):
        # Long angular gouges cut from the sunward face. Ridge knuckles
        # continue down the sides instead of capping triangular cones.
        h = 31-y
        def point(u,v):
            return x+round(u*w/20),y+round(v*h/20)
        def face(*pts,c=K):
            self.poly(*(q for u,v in pts for q in point(u,v)),c=c)
        face((-24,21),(-17,14),(-14,13),(-8,6),(-6,7),(-3,3),(-2,3),
             (0,0),(4,5),(7,6),(9,9),(12,9),(14,13),(27,21),(-24,21))
        face((-14,15),(-8,9),(-6,9),(-3,5),(-2,5),(0,2),(-2,8),
             (-1,7),(-7,15),(-5,10),(-10,14),(-9,12),c=W)
        face((1,4),(4,7),(6,7),(10,13),(5,9),(6,13),(3,9),(3,11),c=W)
        face((-3,17),(0,10),(-1,15),(2,13),(0,17),c=W)
        if not self.night:
            face((10,11),(12,11),(14,15),(18,18),(12,15),c=W)
            face((-15,19),(-10,16),(-8,16),(-12,19),c=W)

    def banner(self, x, y, h):
        z=y-h
        self.v(x,z-1,h+2)
        for i in range(10):
            dy = round(sin(pi*(self.t-2*i)/8))
            self.v(x+1+i,z+dy,5)
            if i>3:
                self.dot(x+1+i,z+dy+1,W)
            self.dot(x+1+i,z+dy+3,W)
        self.dot(x+2,z+1,W)

    def cabin(self, x, y, w, h, stack=False):
        # The wall facing the sun is pale, the long gallery in shade.
        apex = min(7,w//4)
        z=y-h
        self.box(x,z,w,h+1)
        self.poly(x-2,z,x+apex,z-apex-1,x+w-apex,z-apex-1,x+w+1,z)
        self.poly(x+1,z,x+apex,z-apex+1,x+2*apex-1,z,c=W)
        self.box(x+1,z,2*apex-1,h,W)
        if self.night:
            self.poly(x+1,z+2,x+apex,z-apex+2,x+2*apex-1,z,
                      x+2*apex-1,y,x+1,y)
        self.h(x+2*apex,z,w-2*apex,W)
        self.box(x+apex-1,y-4,3,5)
        if apex>3:
            self.box(x+apex-1,z-1,2,2,W if self.night else K)
        if self.night:
            self.v(x+apex,y-3,3,W)
        for u in range(x+2*apex+2,x+w-2,5):
            self.box(u,z+2,2,3 if self.night else 2,W)
            if h>9:
                self.box(u,z+7,2,2,W)
        if stack:
            a=x+w-apex-3
            self.box(a-1,z-apex-4,3,5)
            self.h(a-2,z-apex-4,5)
            for i in range(3):
                rise = (i*5+self.t)%16
                if rise<10:
                    self.h(a+rise//2,z-apex-6-rise, 2 if rise>5 else 3)

    def tower(self,x,y,h):
        z=y-h
        self.box(x-5,z,11,h+1)
        self.box(x-7,z,15,8)
        self.poly(x-8,z,x,z-5,x+8,z)
        self.h(x-6,z,13,W)
        self.h(x-6,z+7,13,W)
        self.box(x-4,z+8,4,h-8,W)
        for u in (-5,-1,3):
            self.box(x+u,z+2,2,3,W)

    def fort(self,x,y,w,h):
        z=y-h
        self.box(x,z,w,h+1)
        self.box(x+1,z+1,w-2,h-1,W if not self.night else K)
        self.h(x,z+3,w,W if self.night else K)
        for i in range(x+3,x+w-1,4):
            self.v(i,z+1,3 if self.night else h-1,W if self.night else K)
        u=x+w//2
        self.disk(u,z+4,5,4)
        self.box(u-5,z+4,11,h-3)
        self.h(u-6,z,13)
        self.v(u,y-5,5,W)

    def rails(self,x,y,n):
        self.h(x,y-4,n*8)
        self.h(x,y-2,n*8)
        for i in range(n+1):
            self.v(x+8*i,y-6,7)

    def horse(self,x,y):
        self.disk(x,y-6,6,2)
        self.poly(x+3,y-6,x+5,y-11,x+7,y-11,x+9,y-8,x+6,y-8,x+5,y-5)
        self.v(x+6,y-12,2)
        self.line(x-5,y-7,x-7,y-6,x-8,y-3)
        self.line(x-4,y-5,x-5,y,x-3,y)
        self.line(x+2,y-5,x+1,y,x+2,y)
        self.line(x+4,y-5,x+5,y-1,x+6,y-1)
        self.line(x-2,y-5,x-1,y-1)

    def dock(self, x, y, w):
        self.box(x,y,w,3)
        self.h(x+2,y+1,w-4,W)
        for i in range(x+2,x+w-1,9):
            self.box(i,y-3,2,8)

    def water(self,y):
        self.box(0,y,128,39-y)
        self.h(0,y,128,W)
        rr = Random(y)
        for i in range(14 if self.night else 22):
            x=rr.randrange(128)
            v=rr.randint(y+2,37)
            t=2*pi*(self.t+i*5)/32
            self.h(x+round(2*sin(t)),v,rr.randint(5,9)+round(3*cos(t)),W)

    def boat(self,x,y,w):
        self.poly(x-w,y, x+w,y, x+w-3,y+3,x-w+3,y+3)
        self.h(x-w+4,y+1,w+2,W)


    def independence(self):
        self.cabin(71,32,17,6)
        self.cabin(89,32,20,8,True)
        self.cottonwood(116,33,22)
        self.cabin(36,32,23,10,True)
        self.cabin(12,34,30,12)
        # Tall square belfry and a bell opening under a needle steeple.
        self.box(17,13,10,22)
        self.box(18,14,6,20,W)
        self.poly(16,13,22,4,28,13)
        self.v(22,1,5)
        self.h(20,3,5)
        self.box(20,15,2,4)
        self.h(17,20,10)
        self.disk(21,24,2,2)
        self.v(21,23,2,W)
        self.dot(22,24,W)
        self.box(20,29,3,6)
        self.cottonwood(4,35,18)

    def kansas(self):
        self.cottonwood(5,28,19)
        self.cabin(97,28,20,7,True)
        self.cottonwood(120,28,18)
        self.poly(-42,29,-10,27,15,27,24,30,0,30)
        for x in (15,87):
            self.box(x-1,13,3,17)
            self.h(x-2,12,5)
        self.line(15,13,43,17,64,17,87,13)
        # The ferry shuttles along a cable.
        x=50+round(12*sin(self.t*pi/32))
        y=31
        self.line(x-10,y,x,17,x+10,y)
        self.box(x-4,y-5,9,5)
        self.line(x-3,y-1,x+2,y-4,c=W)
        for u in (x-13,x+13):
            self.box(u-1,y-5,3,5)
            self.h(u-2,y-6,5)
            self.v(u,y-7,2)
        self.boat(x,y,18)

    def big_blue(self):
        self.cottonwood(111,27,16)
        self.cottonwood(122,27,23)
        self.poly(-32,27,0,26,25,26,45,29,16,30)
        # Willow ribbons and a low hollow in the trunk.
        self.poly(-2,28,6,26,13,13,21,9,19,12,14,17,11,27,15,28)
        self.line(4,25,9,21,9,13,4,9)
        self.line(6,26,8,23,8,26,c=W)
        self.line(10,23,18,15,31,11)
        for x,y,r in ((1,10,6),(10,9,5),(23,9,7),(31,11,5),(37,13,4)):
            self.disk(x,y,r,r-2)
            self.h(x-r//2,y-r+3,r//2,W)
            for a in range(x-r+1,x+r,2):
                self.v(a,y,5+(a*31)%7)
        # A snag and its kingfisher.
        self.line(101,34,107,32,116,32,122,29)
        self.line(110,32,105,28,104,25)
        self.line(115,32,118,29,117,23)
        self.box(103,22,4,4)
        self.h(100,22,6)
        self.dot(104,23,W)
        for i in range(3):
            x=61+i*9+round(4*cos(self.t*pi/32))
            y=31+i%2*2
            self.h(x,y,5)
            self.v(x+1,y-2,2)
            self.h(x-1,y-2,2)

    def kearney(self):
        self.cottonwood(9,31,15)
        self.cabin(16,30,19,7,True)
        self.cabin(38,31,18,7)
        self.cabin(58,30,18,6)
        self.cabin(109,30,20,7)
        self.banner(41,32,28)
        self.fort(15,34,52,7)
        self.horse(94,36)

    def chimney(self):
        # The needle and its fluted apron. The spur on the opposite side
        # of the valley is a separate, slower-moving layer.
        self.poly(-6,32,9,25,14,22,17,18,24,17,27,13,28,4,29,3,32,3,
                  33,15,36,19,40,20,47,26,64,32,56,33,7,33)
        self.line(29,5,29,13,26,19,16,23,c=W)
        self.poly(1,31,15,25,22,23,17,28,24,24,21,29,12,31,16,28,c=W)
        self.line(13,25,17,20,23,19,c=W)
        self.line(24,29,29,21,27,29,c=W)
        self.line(31,17,33,21,35,21,39,26,c=W)
        self.line(32,23,35,29,43,31,c=W)
        self.h(7,32,18,W)
        self.h(38,32,11,W)
        # A distant train for scale.
        for x in (78,91,105):
            self.disk(x,32,4,3)
            self.box(x-4,32,9,2)
            self.h(x-7,34,12)
            self.h(x-3,35,2)
            self.h(x+2,35,2)
            self.box(x-2,31,5,2,W)

    def laramie(self):
        self.cottonwood(6,31,16)
        self.cabin(16,33,40,15)
        # The gallery is under a dark, projecting roof.
        for y in (19,25,27,33):
            self.h(30,y,29,W)
        for x in range(30,57,5):
            self.v(x,19,15,W)
        self.banner(64,33,27)
        self.cabin(77,30,22,9,True)
        self.cabin(101,31,17,7)
        self.horse(119,36)

    def granite(self):
        self.poly(-1,32,5,25,10,20,17,16,24,14,48,14,57,17,63,21,
                  71,31,52,33,11,33)
        self.poly(4,30,13,20,21,17,39,15,50,16,31,18,17,22,22,19,15,22,c=W)
        self.line(15,26,24,21,37,19,c=W)
        self.line(24,26,31,22,48,18,52,19,c=W)
        self.line(58,25,54,21,49,21,40,24,c=W)
        self.line(17,31,25,28,40,26,c=W)
        self.h(4,32,14,W)
        self.h(31,31,23,W)
        self.h(49,29,12,W)
        # Tiny figures above the outcrop.
        for x in (29,34):
            self.v(x,8,6)
            self.h(x-1,10,3)
            self.line(x+1,10,x+2,9)
            self.line(x,12,x-1,13)
            self.v(x+1,11,2)
        for x,h in ((106,17),(114,24),(119,16),(95,13)):
            self.pine(x,33,h)

    def south_pass(self):
        for x,h in ((3,16),(12,19),(21,11),(96,14),(107,21),(121,27)):
            self.pine(x,33,h)
        # Wagon ruts wind across the divide, ending at a fork board.
        self.poly(65,28,74,28,59,31,81,34,72,37,56,37,71,34,48,31)
        self.line(64,29,54,31,75,34,67,37,c=W)
        self.box(26,17,3,19)
        self.poly(22,18,38,18,41,20,38,22,22,22)
        self.poly(31,23,17,23,14,25,17,27,31,27)
        self.h(29,20,8,W)
        self.h(19,25,6,W)

    def green(self):
        # Sandstone steps above the river.
        self.poly(-47,27,-39,23,-39,19,-29,19,-29,16,-12,12,-10,8,9,8,
                  11,12,23,12,24,16,34,17,36,21,47,23,50,27)
        for x,y,w in ((-38,20,8),(-28,17,14),(-9,9,13),(11,13,9),
                      (26,18,6),(36,22,6)):
            self.h(x,y,w,W)
            self.poly(x,y, x+w//2,y, x+2,y+4,x+1,y+3,x-2,26,c=W)
            self.v(x+w-2,y+2,3,W)
            self.line(x+w//2,y+7,x+w//2+1,y+5,c=W)
        self.h(-38,26,23,W)
        self.h(8,25,22,W)
        for x,h in ((0,12),(7,9),(18,11),(-16,13),(-26,10)):
            self.pine(x,30,h)
        self.poly(-37,30,5,28,25,30,36,32,-15,32)

    def bridger(self):
        self.cabin(73,32,20,8)
        self.cabin(14,33,29,11,True)
        self.cabin(44,33,17,8)
        self.cottonwood(121,32,23)
        self.rails(1,35,7)
        self.horse(104,36)
        self.pine(7,35,22)

    def soda(self):
        for x,h in ((4,14),(12,21),(20,11),(86,12),(101,22),
                    (111,17),(121,26)):
            self.pine(x,33,h)
        for x,y,w in ((40,35,38),(55,32,26),(33,30,26),(40,27,17),(36,24,10)):
            self.disk(x,y,w,3)
            self.disk(x,y-1,w-4,1,W)
        # Mineral pools trail rising columns of bubbles and steam.
        for n,x in enumerate((31,37,43)):
            for i in range(3):
                age = (self.t+6*i+3*n)%16
                u=x+round(sin(age*pi/8)*2)
                y=24-age
                self.v(u,y,3)
                if age<10:
                    self.dot(u+1,y+2)

    def hall(self):
        self.cabin(24,25,21,8)
        self.banner(52,22,18)
        self.box(10,21,67,12)
        self.box(11,22,51,10,W)
        self.disk(42,27,4,4)
        self.box(38,27,9,6)
        for x in range(26,59,5):
            self.h(x,24,2)
        if self.night:
            self.box(12,23,47,9)
            for x in range(26,59,5):
                self.h(x,24,2,W)
            self.v(42,28,4,W)
        self.tower(16,33,17)
        self.tower(70,33,14)
        self.cottonwood(96,34,20)
        self.rails(92,35,4)

    def snake(self):
        self.poly(-57,31,-49,22,-40,21,-28,14,-17,13,-17,10,-7,10,
                  4,14,14,15,24,19,30,22,43,22,49,27,60,31)
        for x,y,w in ((-44,23,9),(-23,15,5),(-16,11,8),(-4,14,4),(7,17,6)):
            self.h(x,y,w,W)
            self.v(x,y,6,W)
            self.v(x+2,y,3,W)
        for x,h in ((-39,8),(-33,10),(3,9),(12,11),(20,8)):
            self.pine(x,21,h)
        self.waterfall(22,21,24,12)
        self.waterfall(43,23,17,10)
        self.waterfall(59,26,9,7)
        self.h(-38,30,23,W)
        self.h(-15,28,14,W)
        self.h(6,30,11,W)

    def waterfall(self,x,y,w,h):
        self.box(x,y,w,h)
        self.h(x-1,y-1,w+3)
        self.box(x+1,y,w-2,h-1,W)
        for i in range(x+2,x+w-1,4):
            t=(self.t+i*3)%8
            self.v(i,y+(h-4)*t//8,3)
            self.disk(i,y+h-1,3,1+int(t<3),W)
        self.h(x-2,y+h+1,w+3)

    def boise(self):
        self.cabin(28,27,19,8)
        self.cabin(50,27,15,6,True)
        self.fort(5,28,51,7)
        self.tower(16,28,14)
        self.banner(45,24,20)
        self.cottonwood(123,28,21)
        self.cottonwood(98,28,15)
        self.dock(2,30,16)
        self.boat(30,32,11)
        self.line(31,30,35,35)

    def blues(self):
        self.poly(-48,33,-22,30,-6,24,10,25,34,32,40,34,0,35)
        for x,h in ((-45,9),(-39,13),(-29,19),(-21,24),(-11,18),
                    (2,29),(13,17),(20,22),(31,14),(43,11),(66,9)):
            self.pine(x,32,h)

    def walla(self):
        self.cabin(20,28,30,11)
        self.fort(10,33,54,10)
        self.tower(11,33,14)
        self.tower(64,33,15)
        self.banner(35,27,23)
        self.cottonwood(93,31,18)
        self.cottonwood(106,32,24)
        self.rails(84,36,5)

    def dalles(self):
        self.poly(-50,29,-29,25,-17,19,6,18,23,24,40,28,10,30)
        for x,h in ((-35,10),(-30,13),(-18,18),(-8,21),(6,24),(16,15),(24,9)):
            self.pine(x,26,h)
        # A small sailing boat and its landing.
        self.v(47,13,20)
        self.poly(48,16,48,30,58,30)
        self.poly(49,19,49,28,54,28,c=W)
        self.h(47,13,5)
        self.boat(47,31,12)
        self.dock(-5,31,32)

    def oregon(self):
        self.cabin(75,25,15,6)
        self.cabin(90,25,18,8)
        self.cottonwood(117,25,19)
        self.cabin(11,28,31,14,True)
        self.cabin(-3,28,14,7)
        self.box(29,21,27,4)
        self.h(29,22,27,W)
        self.waterfall(47,23,16,10)
        # The waterwheel turns on its axle in eight steps per spoke.
        x,y=29,26
        self.disk(x,y,10,10,W)
        self.disk(x,y,9,9)
        self.disk(x,y,7,7,W)
        for i in range(8):
            angle = (i+self.t/8)*pi/4
            self.line(x,y,x+round(9*cos(angle)),y+round(9*sin(angle)))
        self.disk(x,y,2,2)
        self.dot(x,y,W)


LANDMARKS = (Plate.independence, Plate.kansas, Plate.big_blue, Plate.kearney,
             Plate.chimney, Plate.laramie, Plate.granite, Plate.south_pass,
             Plate.green, Plate.bridger, Plate.soda, Plate.hall, Plate.snake,
             Plate.boise, Plate.blues, Plate.walla, Plate.dalles, Plate.oregon)

RIVERS = {1:25,2:24,8:23,10:31,11:33,12:24,13:26,14:28,16:25,17:24}

PEAKS = {
    5: ((12,19,21),(70,15,25),(111,10,25)),
    6: ((15,16,22),(83,14,23),(119,7,30)),
    7: ((8,12,22),(49,16,27),(86,14,21),(29,4,24),(109,6,27)),
    9: ((55,17,28),(102,12,24),(26,7,30)),
    10: ((19,16,22),(62,12,29),(104,6,29)),
    11: ((27,17,22),(88,15,29),(113,12,22)),
    13: ((16,16,23),(106,14,24),(71,10,27)),
    14: ((29,13,24),(77,10,20),(103,14,25),(47,4,27),(122,6,27)),
    16: ((22,16,26),(67,17,27),(93,6,26)),
    17: ((5,18,21),(46,14,27),(94,4,30)),
}


def sunx(site,t):
    # Place the apex of each arc in an opening in the stationary skyline.
    center = (70,61,60,68,69,79,65,68,57,70,80,65,67,57,60,76,65,65)[site]
    return (10 + (t%128)*108//128
            + round((center-64)*sin(pi*(t%128)/128)))


@lru_cache(maxsize=64)
def far(site, night):
    p = Plate(night)
    rr = Random(105+site)
    if site in PEAKS:
        for x,y,w in PEAKS[site]:
            p.peak(x,y,w)
        p.box(0,26,128,8)
    elif site==4:
        p.poly(0,25,48,27,63,24,82,22,83,19,102,19,104,21,128,25,128,32,0,32)
        p.h(85,20,10,W)
        p.line(87,20,84,23,76,24,c=W)
        p.h(73,26,25,W)
    else:
        y = 20 if site in RIVERS else 24
        heights = [rr.randrange(y-5,y+3) for _ in range(8)]
        heights.append(heights[0])
        for i in range(8):
            x = i*16
            p.poly(x,heights[i],x+16,heights[i+1],x+16,31,x,31)
            if i%3:
                p.h(x,heights[i]+3,rr.randint(5,12),W)
                p.h(x+5,heights[i]+5,rr.randint(5,9),W)
            for j in range(3):
                p.disk(x+j*3,heights[i]+1,rr.randint(2,4),rr.randint(2,4))
    return p.matte()


@lru_cache(maxsize=128)
def middle(site, night, t):
    p = Plate(night,t)
    rr = Random(site+322)
    if site in RIVERS:
        p.water(RIVERS[site])
    else:
        p.box(0,28,128,11,K if night else W)
        p.h(0,28,128,W if night else K)
        for i in range(15):
            p.h(rr.randrange(128),rr.randint(29,37),rr.randint(2,8),W if night else K)
    return p.matte()


@lru_cache(maxsize=128)
def feature(site, night, t):
    p = Plate(night,t)
    LANDMARKS[site](p)
    return p.matte()


@lru_cache(maxsize=64)
def verge(site, night):
    p = Plate(night)
    rr = Random(95+site*41)
    p.box(0,38,128,4)
    p.box(0,41,128,7,W)
    for i in range(6):
        x=rr.randrange(128)
        p.h(x,37,rr.randrange(6,14))
        p.h(x+3,39,rr.randrange(3,9),W)
        for j in range(4):
            a=x+j*2
            h=rr.randint(2,5)
            p.line(a,38,a-2+j,39-h)
        p.h(x+10,41,rr.randrange(4,9))
    if site in (0,3,5,9,15):
        p.rails(102,39,4)
    if site in RIVERS:
        for i in range(4):
            x=116+i*3
            y=rr.randint(27,32)
            p.v(x,y,39-y)
            p.v(x-1,y,3)
            p.line(x,37,x+3,32)
    for i in range(7):
        p.h(rr.randrange(128),rr.randint(43,45),rr.randint(2,8))
    return p.matte()


@lru_cache(maxsize=64)
def foreground(site):
    p = Plate()
    rr = Random(21+site*17)
    p.h(0,47,128)
    for i in range(14):
        x=rr.randrange(128)
        p.h(x,46,rr.randint(2,10))
        if i%3==0:
            p.line(x,46,x-2,44)
            p.line(x+1,46,x+3,43)
    return p.matte(False)


def land(site, night, t, step):
    p = Plate(night,t)
    p.overlay(far(site,night),step//2)
    p.overlay(middle(site,night,t%32),step)
    if site in RIVERS:
        for i,y in enumerate(range(RIVERS[site]+2,38,2)):
            u=sunx(site,t)+round(3*sin((t+6*i)*pi/16))
            w=2+i+round(2*cos((t+4*i)*pi/16))
            p.h(u-w,y,2*w+1,W)
    p.overlay(feature(site,night,t%64),step)
    p.overlay(verge(site,night),step*3//2)
    p.overlay(foreground(site),step*2)
    return p.image


def landscape(site, phase, rolling):
    """128x48 PIL L, black (0) or white (255). Eastbound scenery
    passes the westbound wagon at 1/2, 1, 3/2 and 2 pixels per frame.
    Every plane completes an integer number of turns per 256-frame day.
    """
    t = phase & 255
    step = t if rolling else 0
    # Shadow climbs down the walls gradually and window lights come on
    # in succession. Avoid changing hundreds of pixels at once.
    line = (64 - abs(((t+64)%256)-128))
    cut = 10-line
    p = Plate(tick=t)
    p.sky(site,t)
    face = land(site,cut>=40,t,step)
    if 0<cut<40:
        dim = land(site,True,t,step)
        face.paste(dim.crop((0,0,128,cut)))
    p.image.paste(face,(0,0),face.point(MASK))
    return p.image


def sheet(phase=64, rolling=False, dest="panorama.png"):
    out = Path(__file__).resolve().parents[1]/"build"
    out.mkdir(exist_ok=True)
    board = Image.new("L",(3*132+4,6*52+4),95)
    for i in range(18):
        pic = landscape(i,phase,rolling)
        board.paste(pic,(4+i%3*132,4+i//3*52))
    board.resize((board.width*4,board.height*4),0).save(out/dest)


if __name__=="__main__":
    sheet()
    sheet(192,False,"panorama-night.png")
    sheet(39,True,"panorama-road.png")

"""Cascade Path FX • one-bit film negatives.

Render to the panel's native grid. Shadows are designed contours, not
thresholded light values. Keep highlights broad and animation deterministic
so single pixels don't boil. See also the page packer in the asset builder.
"""
from math import sin, cos, tau, pi
from random import Random
from PIL import Image, ImageDraw

FILMS = [
    ('Cascade Path FX', 120), ('Westbound', 135), ('The crossing', 120),
    ('The stockade', 120), ('Chimney Rock', 105), ('Independence Rock', 105),
    ('Over the divide', 135), ('Embers', 135), ('Lightning', 105),
    ('Night riders', 120), ('The Columbia', 135), ('A mile of silence', 135),
    ('Oregon City', 180), ('Rise', 105), ('The buck', 105), ('Broken spoke', 105),
]

W, B = 255, 0

def ease(x):
    x = max(0., min(x, 1.))
    return x*x*(3-2*x)

def p(x,y):
    return round(x),round(y)

class Ink:
    def __init__(self, image, x=0, y=0, s=1, mirror=False):
        self.image=image
        self.d = ImageDraw.Draw(image)
        self.x, self.y, self.s = x,y,s
        self.sx = -s if mirror else s

    def point(self,x,y):
        return p(x*self.sx+self.x, y*self.s+self.y)

    def pen(self,pts):
        return [self.point(x,y) for x,y in zip(pts[::2],pts[1::2])]

    def poly(self,c,*pts,edge=None):
        self.d.polygon(self.pen(pts),fill=c,outline=edge)

    def line(self,c,*pts,width=1):
        self.d.line(self.pen(pts),fill=c,width=max(1,round(width*self.s)))

    def dot(self,c,x,y,r=0,ry=None,edge=None):
        if not r:
            self.d.point(self.point(x,y),fill=c)
            return
        x,y=self.point(x,y)
        rx=round(r*self.s)
        ry=rx if ry is None else round(ry*self.s)
        self.d.ellipse((x-rx,y-ry,x+rx,y+ry), fill=c,outline=edge)


def pine(a,x,y,h,c=B):
    # Alternating open cuts give branches weight in silhouette.
    w = h*.20
    a.line(c,x,y,x,y-h,width=h*.045)
    for j in range(5):
        top = y-h+h*j*.139
        bot = top+h*(.238+j*.019)
        r = w*(.40+j*.15)
        a.poly(c,x,top,x-r*.62,bot-h*.08,x-r,bot,x-r*.27,bot-h*.055,
               x+r*.31,bot-h*.058,x+r,bot-h*.012,x+r*.39,bot-h*.14)


def peaks(a,x,y,h=1):
    a.poly(B, x-46*h,y,x-20*h,y-12*h,x-16*h,y-10*h,x-6*h,y-21*h,
           x-4*h,y-20*h,x,y-26*h,x+12*h,y-14*h,x+15*h,y-16*h,
           x+25*h,y-7*h,x+30*h,y-8*h,x+43*h,y)
    a.poly(W,x-22*h,y-5*h,x-6*h,y-20*h,x-4*h,y-19*h,x,y-25*h,
           x-h,y-17*h,x-3*h,y-18*h,x-7*h,y-11*h,x-7*h,y-15*h)
    a.poly(W,x+3*h,y-21*h,x+5*h,y-15*h,x+8*h,y-14*h,x+9*h,y-11*h)
    a.poly(W,x+8*h,y-6*h,x+15*h,y-15*h,x+14*h,y-11*h)


def sky(a,t,level=38,sun=88,r=17):
    # Wind-carved clouds against a black sky.
    a.dot(W,sun,level-r*.72,r)
    a.poly(W,0,level-2,23,level-1,72,level-3,127,level-3,127,70,0,70)
    for i in range(6):
        x = ((i*85+round(t*(3+i%3)))%204)-52
        y = level-(i*17%26)-7
        a.poly(W,x,y,x+12,y-1,x+17,y-3,x+21,y-3,
               x+28,y-1,x+35,y-1,x+45,y)
        a.line(W,x+17,y+2,x+26,y+2)
    for x,y,w in ((-21,-3,14),(-22,0,30),(2,7,20)):
        a.line(B,sun+x,level-r*.72+y,sun+x+w,level-r*.72+y)


def stars(a,t,x=86,y=17,r=12):
    rng=Random(67)
    for i in range(36):
        xx,yy = rng.randrange(128),rng.randrange(43)
        if i%6 or sin(t*2+i)>.3:
            a.dot(W,xx,yy)
        if i in (5,24) and sin(t*4+i)>.75:
            a.line(W,xx,yy-1,xx,yy+1)
            a.line(W,xx-1,yy,xx+1,yy)
    a.dot(W,x,y,r)
    a.dot(B,x-r*.4,y-r*.28,r*.84)


def birds(a,t,x,y,n=3,c=W):
    for i in range(n):
        xx = round(x+i*8)
        yy = round(y+abs(i-1)*4+sin(t+i))
        d = round(1.4*sin(6*t-i))
        a.line(c,xx-3,yy-d,xx-1,yy-1,xx,yy,xx+1,yy-1,xx+3,yy-d)


def ripples(a,t,y,c=B,flow=11):
    rng=Random(13)
    for i in range(30):
        yy = rng.randrange(y+1,66)
        x = (rng.randrange(148)+round((yy-y+7)*flow*t/30))%148-17
        w = rng.randrange(3,13)+round(2*cos(i+4*t))
        a.line(c,x,yy,x+w,yy)


def brush(a,t,y=63):
    for i in range(11):
        x = (i*59+round(t))%150-13
        h = 3+i%4
        a.poly(B,x,y,x-4,y-h+2,x+1,y-1,x-1,y-h-2,x+3,y-1,x+5,y-h,x+4,y)
    a.poly(B,-1,y,6,y-1,38,y+1,81,y-1,128,y,128,69,-1,69)


def face(im,t,x=0,y=0,s=1,night=False):
    """Windward profile. Front brim, eye, cheek, collar and bandanna."""
    a=Ink(im,x,y,s)
    a.poly(B,-6,71,0,52,22,44,26,31,32,16,69,13,66,31,
           69,37,74,42,69,43,68,46,66,47,68,48,66,54,62,55,
           55,54,58,60,73,73)
    a.poly(W,48,34,65,30,65,34,61,33,64,37,58,36,52,43,52,47,46,41)
    a.poly(W,65,37,71,42,66,41,65,43,62,43,60,41,63,41)
    a.poly(W,65,44,66,45,63,45,59,46,59,45)
    a.line(W,63,50,64,51,65,50)
    a.poly(B,48,34,64,31,62,34,62,35,59,37,55,37,53,39,54,36)
    if sin(t*2.6)<.978:
        # The moving catchlight vanishes during each blink.
        a.poly(W,55,35,58,34,61,35,60,35.5,57,35.5)
        lx=58+ease(sin(t*2)+.4)
        a.line(B,lx,34,lx,35.5)
    a.line(B,48,45,50,46,51,45)
    a.line(B,47,41,47,42)
    a.line(B,49,42,49,43)
    a.line(W,51,49,53,50)
    a.dot(W,55,51)
    a.line(W,43,39,44,41)
    a.poly(W,42,36,39,34,35,36,37,42,41,44,38,40,38,36)
    a.line(W,28,34,24,43,20,45)
    a.line(W,30,37,27,42)
    # Crown and sweeping brim
    a.poly(B,8,29,13,21,25,20,33,4,36,1,50,3,60,1,64,3,69,18,
           89,15,95,15,92,19,81,24,62,30,38,35,23,34,11,32)
    a.poly(W,33,6,36,3,51,5,60,3,63,5,65,15,61,8,58,7,45,8,53,6)
    a.poly(W,28,20,39,20,61,18,67,16,68,19,57,21,45,22,51,21,27,22)
    a.poly(W,9,29,14,26,25,26,47,25,33,28,20,28,13,29,20,31,25,32,13,31)
    a.line(W,50,31,77,24,90,18)
    a.line(W,69,17,89,15,92,15)
    a.line(W,15,24,23,22,26,22)
    a.line(W,35,10,38,7,44,8)
    a.line(W,59,9,61,13)
    a.line(W,68,31,69,34)
    a.line(W,57,51,60,52)
    a.dot(W,37,23,1)
    a.poly(B,18,44,14,47,20,51,42,58,50,65,62,65,57,55)
    a.poly(W,20,46,27,47,50,55,37,53,48,59,28,52)
    a.line(W,27,55,36,61,46,63)
    a.line(W,53,56,58,62)
    wave = 3*sin(6*t)
    a.poly(W,18,47,2,44+wave,-16,42-wave,-12,49-wave,5,47+wave,16,50,
           8,51+wave,0,59+wave,8,56+wave,20,50)
    if night:
        a.poly(B,36,46,50,42,64,40,71,44,70,53,59,59,44,54)
        a.poly(W,39,46,66,41,68,43,58,43,49,48,52,45)
        a.line(W,51,50,65,48)


def wagon(im,x,y,s,angle,t,moving=True):
    """Project the wheel rims, truck and ribbed canvas from wagon space.

    The camera sees the back (+z) and near side (-x). Rim and side
    occlusion are solved by drawing these convex parts back to front.
    """
    d=ImageDraw.Draw(im)
    ca,sa=cos(angle),sin(angle)
    def view(X,Y,Z):
        z=Z*ca-X*sa
        k=142/(142-z)
        return p(x+s*k*(X*ca+Z*sa), y-s*(14+k*(Y-14)))
    def strip(c,verts,edge=None):
        d.polygon([view(*v) for v in verts],fill=c,outline=edge)
    def line(c,*verts):
        d.line([view(*v) for v in verts],fill=c)
    def tyre(X,Z,r):
        # Turn with linear distance, so that both sizes travel at the
        # same speed. Rim and hubs are solid prism rings.
        spin=t*24/r if moving else 0
        def hub(a,k,bias=0):
            return view(X+bias,r+k*sin(a),Z+k*cos(a))
        def ring(k,bias):
            return [hub(tau*i/36,k,bias) for i in range(37)]
        rim=ring(r,-1)
        back=ring(r,1)
        inner=ring(r-2,-1)
        for i in range(5):
            a=pi*i/5+spin
            d.line([hub(a,-r),hub(a,r)],fill=B,width=max(1,round(.75*s)))
        for i in range(36):
            d.polygon([rim[i],back[i],back[i+1],rim[i+1]],fill=B)
            d.polygon([rim[i],inner[i],inner[i+1],rim[i+1]],fill=B)
        if s>.64 and angle>.28:
            d.line(ring(r-1,-1),fill=W)
        d.polygon(ring(2.5,-1),fill=B)
        d.polygon(ring(1.55,-2),fill=W)
        if s>1.2: d.polygon(ring(.65,-3),fill=B)

    tyre(13,-14,8)
    tyre(13,14,10)
    for z,r in ((-14,8),(14,10)):
        strip(B,[(-13,r-1,z),(13,r-1,z),(13,r+1,z),(-13,r+1,z)])
        strip(B,[(-9,r,z),(-9,11,z),(-9,11,z+3),(-9,r,z+3)])
        strip(B,[(9,r,z),(9,11,z),(9,11,z+3),(9,r,z+3)])


    # tongue and brake
    strip(B,[(0,9,-20),(0,10,-53),(0,12,-53),(0,13,-20)])
    strip(B,[(-10,10,-21),(-10,10,21),(10,10,21),(10,10,-21)])
    for x1,x2,z1,z2 in ((10,-10,21,21),(-10,-10,21,-21)):
        strip(B,[(x1,10,z1),(x2,10,z2),(x2,20,z2),(x1,20,z1)])
        for h in (12,16,19):
            line(W,(x1,h,z1),(x2,h,z2))
    for z in (-20,-10,1,12,20):
        strip(B,[(-10,11,z),(-10,11,z+2),(-10,21,z+2),(-10,21,z)])
    def hoop(z,scale=1,fold=0):
        return [(xx*scale,19+(hh-19)*scale+fold,z) for xx,hh in
                ((-10,19),(-12,24),(-12,31),(-9,37),(-5,40),(4,40),
                 (9,37),(12,31),(12,24),(10,19))]
    for z in (-22,-11,0,11):
        front,back=hoop(z),hoop(z+11)
        strip(W,front+back[::-1],B)
        for i in range(9):
            strip(W,[front[i],front[i+1],back[i+1],back[i]])
        line(B,*front[:5])
        line(B,front[4],back[4])
        line(B,front[0],back[0])
        line(B,(-11,20,z),(-12,26,z+2))
        if s>.6: line(B,(-11,20,z+1),(-12,23,z+4))
    strip(W,hoop(22),B)
    strip(B,hoop(22,.72))
    line(B,(-10,20,22),(-6,25,22))
    line(B,(11,23,22),(6,27,22))
    line(B,(-1,38,22),(-2,34,22))
    line(W,(-8,20,22),(7,20,22))
    if s>=.75:
        # A bunched tarp, ropes crossing under the window and the tailgate latch.
        line(B,(-8,22,22),(-10,26,22))
        line(B,(7,34,22),(6,36,22))
        line(W,(-6,24,22),(-2,21,22),(5,24,22))
        line(W,(-6,28,22),(-4,32,22))
        for i in (-7,7):
            line(B,(i,18,22),(i,12,22))
        line(W,(-2,14,22),(2,14,22))
        if angle<1.12:
            for sign in (-1,1):
                line(W,(9*sign,13,22),(9*sign,18,22))
                line(W,(8*sign,13,22),(8*sign,15,22))
        # Sun catches the edge of the bows.
        for z in (-21,-10,1,12):
            line(B,(-10,23,z),(-12,27,z))
    tyre(-13,-14,8)
    tyre(-13,14,10)


def ox(im,x,y,s,t):
    a=Ink(im,x,y,s)
    for j in range(4):
        b=4 if j<2 else 20
        d=sin(t+j*pi+j//2*2.3)
        h=max(0,cos(t+j*pi+j//2*2.3))
        a.poly(B,b,-10,b+3,-11,b+3+d*3,-5,b+2+d*5,-2*h,
               b-1+d*5,-2*h,b+d*3,-5)
    yy = sin(t*2)*.55
    a.poly(B,0,-17,5,-20,15,-18,21,-19,25,-16,23,-9,20,-8,17,-7,6,-7,1,-9,-3,-12)
    a.line(B,22,-17,25,-16,26+sin(t),-5,28+sin(t),-4)
    a.line(W,6,-18,17,-17)
    a.poly(B,2,-16,-6,-18+yy,-10,-15+yy,-14,-10+yy,-11,-7+yy,-6,-10+yy,0,-9)
    a.line(B,-5,-16+yy,-10,-18+yy,-11,-21+yy,-8,-19+yy,-4,-19+yy)
    a.line(B,-3,-16,-9,-16,-7,-20)
    a.dot(W,-9,-14+yy)
    a.line(W,1,-17,0,-13,2,-10)


def team(im,x,y,s,t,angle=1.18):
    wagon(im,x,y,s,angle,t)
    a=Ink(im,x,y,s)
    a.line(B,-53,-11,-15,-10,width=1.5)
    ox(im,x-53*s,y,s,t*6)


# Slab wood type, 13 x 15 units. Pinch the sides at the stress of the stroke.
def glyph(a,ch):
    if ch=='C':
        a.poly(W,0,3,3,0,8,0,9,1,10,0,12,0,12,5,8,5,8,3,5,3,
               4,4,4,11,5,11,8,11,8,9,12,9,12,12,10,14,3,14,0,11,0,8,1,7,0,6)
    elif ch=='A':
        a.poly(W,0,14,0,12,1,11,3,3,2,2,2,0,10,0,10,2,9,3,11,11,12,12,12,14,
               7,14,7,12,8,12,8,10,4,10,4,12,5,12,5,14)
        a.poly(B,5,8,6,3,7,8)
    elif ch=='S':
        a.poly(W,0,3,3,0,9,0,12,2,12,4,8,4,7,3,4,3,4,5,10,6,12,8,12,12,
               10,14,3,14,2,13,0,14,0,10,4,10,5,11,8,11,8,9,2,8,0,6)
    elif ch=='D':
        a.poly(W,0,0,9,0,12,3,12,6,11,7,12,8,12,11,9,14,0,14,
               0,12,1,11,1,3,0,2)
        a.poly(B,5,3,7,3,8,4,8,10,7,11,5,11)
    elif ch=='E':
        a.poly(W,0,0,12,0,12,4,10,4,9,3,5,3,5,6,7,6,8,5,8,9,7,8,5,8,5,11,
               9,11,10,10,12,10,12,14,0,14,0,12,1,11,1,3,0,2)
    elif ch=='P':
        a.poly(W,0,0,10,0,12,2,12,7,10,9,5,9,5,11,7,12,7,14,0,14,0,12,1,11,1,3,0,2)
        a.poly(B,5,3,8,3,8,6,5,6)
    elif ch=='T':
        a.poly(W,0,0,12,0,12,5,10,5,9,3,8,3,8,11,10,12,10,14,2,14,2,12,
               4,11,4,3,3,3,2,5,0,5)
    elif ch=='H':
        a.poly(W,0,0,5,0,5,2,4,3,4,6,8,6,8,3,7,2,7,0,12,0,12,2,11,3,
               11,11,12,12,12,14,7,14,7,12,8,11,8,9,4,9,4,11,5,12,5,14,
               0,14,0,12,1,11,1,3,0,2)


def logo(im):
    a=Ink(im)
    for i,ch in enumerate('CASCADE'):
        x=9+16*i
        y=2+round(.55*(3-i)**2)
        glyph(Ink(im,x,y,1.08),ch)
    for i,ch in enumerate('PATH'):
        glyph(Ink(im,35+i*15,21),ch)
    for m in (0,):
        b=Ink(im,127 if m else 0,0,1,m)
        b.poly(W,8,26,32,24,31,26)
        b.poly(W,17,28,31,28,30,30)
        b.poly(W,21,32,31,32,31,33)
    a.line(W,102,24,120,24)
    a.line(W,102,35,120,35)
    a.poly(W,104,26,110,26,110,27,106,27,106,29,109,29,109,30,
           106,30,106,33,104,33)
    a.poly(W,112,26,114,26,115,28,117,26,119,26,117,29,119,33,
           117,33,115,31,114,33,112,33,114,29)


def title(im,a,t,f):
    a.dot(W,98,49,11)
    a.line(B,86,41,93,41)
    a.poly(W,0,42,12,43,36,42,58,42,89,41,128,43,128,54,0,54)
    peaks(a,14,49,.53)
    peaks(a,121,50,.55)
    pine(a,0,54,24)
    pine(a,7,54,15)
    pine(a,126,54,19)
    pine(a,119,54,12)
    x=67+round(sin(t*tau/8)*7)
    team(im,x,53,.4,tau/6*t)
    brush(a,t*21,56)
    a.poly(B,0,54,128,54,128,64,0,64)
    logo(im)


def departure(im,a,t,f):
    if f<40:
        sky(a,t,47,85,19)
        face(im,t,-4-6*ease(t*.4),0)
        birds(a,t,89+6*t,7,2)
        a.poly(B,68,62,88,58,101,57,127,48,127,64,62,64)
    elif f<70:
        sky(a,t,7,12,7)
        # Cut on the first turn of the wheel.
        wagon(im,51+9*sin(t),68,2.55,1.47-.36*ease((f-40)/30),t)
        for i in range(9):
            x=(i*37+round(t*52))%153-14
            y=56+i%7
            a.line(B,x,y,x+5,y)
    else:
        t=(f-70)/15
        sky(a,t,29,32+t,14)
        peaks(a,-6+t*1.5,30,.52)
        peaks(a,127+t*3,38,.64)
        a.poly(W,0,39,127,38,127,63,0,63)
        a.line(B,0,42,23,42)
        for i in range(17):
            x=(i*17+round(t*35))%149-20
            y=i*7%19+42
            a.line(B,x,y,x+4+i%5,y)
        a.line(B,0,58,127,58)
        team(im,105-7*t,57+sin(t*8)*.4,1.06,t,1.38-.138*t)
        brush(a,t*52,64)


def crossing(im,a,t,f):
    if f<30:
        # The first wave runs up the near wheel.
        sky(a,t,20,98,20)
        wagon(im,64,66+9*ease(f/25),2.35,1.25+.14*t,t,False)
        y=52-12*ease(f/30)+sin(t*4)*2
        a.poly(W,0,y-3,33,y,45,y-3,58,y,92,y-2,115,y+1,128,y-4,128,64,0,64)
        ripples(a,t,round(y),B,26)
        return
    t=(f-30)/15
    sky(a,t,26,94,12)
    peaks(a,15,29,.71)
    peaks(a,96,30,.5)
    for i in range(32):
        pine(a,i*5-4,31,7+(i*7%8))
    a.poly(B,0,29,127,27,127,32,0,32)
    a.poly(W,0,33,127,33,127,65,0,65)
    ripples(a,t,33,B,29)
    x=106-13*t
    y=55+1.6*sin(t*3)
    wagon(im,x,y,1.07,1.31-1.14*ease(t/6),t,False)
    # Caulked hull disappears below the surface.
    a.poly(W,x-31,y-5,x-17,y-7,x+5,y-5,x+24,y-7,x+31,y-5,
           x+32,y+2,x-30,y+2)
    for j in range(3):
        xx=x-24+(t*11+j*9)%14
        yy=y-4+j*3
        a.line(B,xx-6,yy,xx+9,yy,xx+13,yy+1,xx+34,yy+1)
    a.poly(B,0,61,6,55,14,54,21,58,27,63,43,65,0,65)
    a.poly(B,96,65,113,60,117,56,128,53,128,65)
    pine(a,-10,64,73)
    pine(a,132,64,57)


class Lens:
    """Three dimensional sets viewed through a moving pinhole camera.

    Static, convex building faces are sorted by construction. Window slots,
    cut timber and rim lights are strokes on the same faces. No depth buffer,
    texture filtering or subpixel grey is needed.
    """
    def __init__(self, a, eye, focus, lens=86):
        self.a,self.eye,self.lens=a,eye,lens
        dx,dy,dz=(b-x for x,b in zip(eye,focus))
        h=(dx*dx+dz*dz)**.5
        d=(h*h+dy*dy)**.5
        self.cs,self.sn=dz/h,dx/h
        self.cp,self.sp=h/d,dy/d
        self.horizon=32+lens*dy/h

    def project(self,x,y,z):
        xx,yy,zz=self.eye
        dx,dy,dz=x-xx,y-yy,z-zz
        X=dx*self.cs-dz*self.sn
        Z=dz*self.cs+dx*self.sn
        scale=self.lens/max(Z*self.cp+dy*self.sp,.01)
        return p(64+scale*X,32-scale*(dy*self.cp-Z*self.sp))

    def line(self,c,*pts):
        self.a.d.line([self.project(*q) for q in pts],fill=c)

    def poly(self,c,*pts):
        self.a.d.polygon([self.project(*q) for q in pts],fill=c)

    def timber(self,x,y,z,w,h,depth):
        side=x if x>self.eye[0] else x+w
        self.poly(B,(side,y,z),(side,y+h,z),(side,y+h,z+depth),(side,y,z+depth))
        self.poly(B,(x,y,z),(x+w,y,z),(x+w,y+h,z),(x,y+h,z))
        self.line(W,(x,y+h,z),(x+w,y+h,z))
        self.line(W,(side,y+h,z),(side,y,z))
        self.line(W,(side,y+h-1,z+depth),(side,y+h-1,z))

    def battlement(self,x):
        z=-9
        self.timber(x-8,0,z,16,22,17)
        for i in range(1,5):
            self.line(W,(x-8,4*i,z),(x+5,4*i,z))
        self.timber(x-10,21,z-1,20,10,19)
        for i in (-5,0,5):
            self.line(W,(x+i-1,26,z-1),(x+i+1,26,z-1))
        self.line(W,(x-8,22,z-1),(x+7,22,z-1))
        self.poly(B,(x-12,30,z-2),(x,40,1),(x+12,30,z-2))
        side=x-12 if x>self.eye[0] else x+12
        self.poly(B,(side,30,z-2),(x,40,1),(side,30,10))
        self.line(W,(x-11,30,z-2),(x,40,1),(x+11,30,z-2))
        self.line(W,(x-11,30,z-2),(x+10,30,z-2))
        self.line(W,(x-5,30,z-2),(x,39,1))


def fort(im,a,t,f):
    u=ease(f/88)
    if f<86:
        eye=(85-77*u,22-15*u,-129+71*u)
    else:
        # Cut to the low angle at the gate, where the doors swing inward.
        eye=(1,6,-37+13*ease((f-86)/34))
    b=Lens(a,eye,(0,11,0),80)
    sky(a,t,b.horizon,25+u*8,25)
    birds(a,t,32+t*4,5,2)
    a.poly(W,0,b.horizon,127,b.horizon,127,64,0,64)
    for x in range(-110,112,4):
        if -9<=x<=9:
            continue
        h=17+(x//4)%3*.4
        b.poly(B,(x-2,0,0),(x-2,h,0),(x,h+2,0),(x+2,h,0),(x+2,0,0))
        b.line(W,(x-1,2,0),(x-1,h,0))
    for side in (-1,1):
        for h in (3,14):
            b.poly(B,(side*10,h,-1),(side*80,h,-1),(side*80,h+2,-1),(side*10,h+2,-1))
    for x in (-39,39):
        b.battlement(x)
    # Buildings on the far side of the courtyard.
    b.timber(-29,0,55,55,10,7)
    b.poly(B,(-30,10,55),(5,19,56),(27,10,55))
    b.line(W,(-30,10,55),(5,19,56),(27,10,55))
    for x in range(-26,23,7):
        b.line(W,(x,4,55),(x,7,55))
    b.timber(-14,17,0,28,5,4)
    b.line(W,(-12,19,0),(13,19,0))
    b.line(W,(0,22,0),(0,37,0))
    b.line(B,(1,22,0),(1,37,0))
    for i in range(3):
        b.line(W,*[(j,36-2*i+sin(j*.5-t*5),0) for j in range(17)])
    q=ease((f-81)/32)*pi/2
    for side in (-1,1):
        u=side*10
        x=side*(10-10*cos(q))
        z=10*sin(q)
        b.poly(B,(u,0,0),(x,0,z),(x,17,z),(u,17,0))
        b.line(W,(x,1,z),(x,16,z),(u,16,0))
        b.line(W,(x,2,z),(u,15,0))
        b.line(W,(x,2,z),(u,2,0))
        for h in (4,13):
            b.line(W,(u,h,0),(.6*u+.4*x,h,.4*z))
        b.timber(u-(2 if u<0 else 0),0,-2,2,21,3)
        b.poly(B,(side*5,0,0),(side*6,0,0),(side*8,0,-25),(side*6,0,-24))
    for side in (1,-1):
        for i in range(8):
            x=(13+i*19%35)*side
            z=-(i*31%42)
            b.line(B,(x,0,z),(x+side*4,0,z))
    for i in range(5):
        x,y=b.project(38+8*i,0,-28-i*3)
        _,yt=b.project(38+8*i,34+7*i%24,-28-i*3)
        if -20<x<150:
            pine(a,x,y,abs(y-yt))


def spruce(cam,x,y,z,h):
    # Boughs in broad, offset tiers around a central trunk.
    p=cam.project
    xx,yy=p(x,y,z)
    mid,_=p(x+h*.3,y,z)
    if abs(xx-64)>73+abs(mid-xx): return
    cam.poly(B,(x-h*.025,y,z),(x+h*.025,y,z),(x,y+h,z))
    for i in range(5):
        base=y+h*(.12*i+.093)
        tip=x,base+h*(.34+.017*i),z
        w=h*(.20-i*.032)
        ring=[]
        for j in range(8):
            a=.7854*j+.4*i
            ring.append((x+cos(a)*w,base-.045*h*(j%2),z+sin(a)*w))
        for j in range(len(ring)):
            cam.poly(B,tip,ring[j-1],ring[j])


def rock(im,a,t,f):
    # Independent rings describe the broad apron, the bluff and its spire.
    # The sun and the rock drift at different speeds as we orbit the rock.
    k=ease(f/105)
    c=Lens(a,(109-177*k,26,-155),(0,28,0),103)
    sky(a,t,41,40+6*k,30)
    ring=[]
    levels=((0,103),(5,64),(13,35),(18,26),(24,19),(32,10),(38,7),
            (40,5),(46,4.5),(49,3.3),(58,2.8),(62,1))
    for i,(y,r) in enumerate(levels):
        pts=[]
        for j in range(14):
            w=r*(1+.16*sin(j*7+i*.55))
            theta=(j+.2)*tau/14
            pts.append((w*cos(theta),y+min(2,r*.06)*sin(j*13+i),w*sin(theta)))
        if i:
            for j in range(14):
                c.poly(B,ring[j-1],ring[j],pts[j],pts[j-1])
        ring=pts
    # Chiselled faces on the east side, placed in the same world space.
    for q in (3.23,4.08,4.63):
        def v(level,angle):
            y,r=levels[level]
            return r*cos(angle),y,r*sin(angle)
        c.poly(W,v(2,q-.1),v(4,q+.01),v(5,q+.05),v(3,q+.01),v(4,q+.16),v(2,q+.04))
        c.line(W,v(3,q-.18),v(5,q-.15))
    c.poly(W,(-4,38,-4),(-1,56,-2),(-2,38,-4))
    a.poly(W,0,46,127,45,127,64,0,64)
    a.line(B,0,47,24,47)
    a.line(B,117,48,127,48)
    for i in range(3):
        team(im,41-t*8+i*60,58,.36,t+i/3)
    birds(a,t,7+t*4,14,3)
    brush(a,37*t,62)
    # A foreground slab wipes the view open.
    if f<46:
        c.poly(B,(93,-6,-107),(88,18,-107),(93,28,-108),(85,45,-109),
               (85,67,-109),(145,67,-113),(145,-6,-113))
        c.line(W,(93,22,-108),(99,23,-108),(89,43,-109))


def inscription(im,a,t,f):
    if f<34:
        # Carved names catch the first light.
        b=Ink(im,-11+ease(f/33)*18,0)
        b.poly(W,-10,8,2,3,28,2,21,4,9,4)
        b.line(W,2,10,15,7,24,8)
        b.poly(W,82,51,110,46,118,39,109,48)
        b.line(W,100,56,114,50,117,51)
        b.line(W,18,13,12,47,11,63)
        b.line(W,28,27,31,12,36,12,38,26)
        b.line(W,30,21,36,21)
        b.line(W,44,26,45,13,52,12,55,20,52,25,45,26)
        b.line(W,60,27,66,12,72,25)
        b.line(W,62,21,69,21)
        b.dot(W,82,25,1)
        b.line(W,40,35,43,33,42,46)
        b.line(W,39,46,45,46)
        for x in (50,74):
            b.line(W,x+2,33,x+5,34,x+5,37,x,42,x,45,x+5,45,x+6,41,
                   x,36,x,34,x+2,33)
        b.line(W,66,46,67,33,61,42,70,42)
        b.line(W,27,53,63,51,86,52)
    else:
        sky(a,t,32,39,20)
        a.poly(B,0,46,5,40,9,39,14,32,21,30,25,26,32,26,35,23,50,19,
               74,18,80,20,89,20,100,24,110,30,112,35,122,38,128,45,128,49,0,49)
        a.poly(W,13,37,28,28,34,28,29,33,26,31)
        a.poly(W,32,36,39,25,52,21,71,20,51,23,43,27,46,27)
        a.line(W,63,27,74,23,86,24)
        a.line(W,54,27,42,34)
        birds(a,t,58+t*5,5,3)
        team(im,112-9*t,58,.51,t)
        brush(a,t*15,62)


def divide(im,a,t,f):
    # A crane shot from the forest floor to the divide. Faceted mountain
    # shoulders, the switchbacks and trees share one perspective transform.
    u=ease(f/106)
    b=Lens(a,(-27+44*u,6+15*u,-93+54*u),(14,16,150),99)
    sky(a,t,34,76+5*u,28)
    for x,h,z in ((-124,93,276),(125,81,216),(25,105,243)):
        def m(v,w,d=0):
            return x+v*h,h*w,z+h*d
        b.poly(B,m(-1.44,-.2),m(-1.35,.17),m(-.79,.51),m(-.61,.45),m(-.2,.85),
               m(-.16,.8),m(0,1),m(.18,.74),m(.31,.7),m(.38,.72),
               m(.71,.36),m(.79,.38),m(1.4,.15),m(1.8,-.2))
        b.poly(W,m(-.72,.21),m(-.2,.82),m(-.16,.77),m(0,.97),m(-.11,.53,-.3),
               m(-.18,.68,-.18),m(-.33,.46,-.14),m(-.29,.59,-.16))
        b.poly(W,m(-.01,.75,-.17),m(.12,.39,-.27),m(.21,.33,-.33),m(.16,.42,-.36))
        b.poly(W,m(.21,.68),m(.32,.63),m(.44,.49,-.19))
        b.line(W,m(-.55,.34,-.09),m(-.46,.41,-.13))
    b.poly(W,(-155,-6,133),(145,-6,133),(120,14,110),(68,15,105),(33,6,106),
           (6,5,104),(-38,10,100),(-108,16,100))
    b.line(B,(-63,9,100),(-20,3,100),(3,3,100))
    b.line(B,(62,8,100),(26,4,100))
    b.poly(W,(-200,0,128),(200,0,128),(200,0,-35),(-200,0,-35))
    road=[(-28,-82),(-25,-72),(-15,-57),(-12,-49),(-8,-20),(-4,-5),(8,17),(17,27),(15,33),(-5,50),
          (-11,56),(-6,70),(26,100),(24,110),(14,126)]
    for i in range(1,len(road)):
        xa,za=road[i-1]
        xb,zb=road[i]
        if zb<b.eye[2]+3: continue
        za=max(za,b.eye[2]+2)
        b.poly(B,(xa-3,0,za),(xa+3,0,za),(xb+3,0,zb),(xb-3,0,zb))
    for i in range(15,-1,-1):
        for side in (-1,1):
            x=side*(32+(i*19%38))
            z=8*i-19+(side*7)
            h=9+i*19%16
            if z< -21 and side>0: continue
            spruce(b,x,0,z,h)
    for i in range(16):
        z=i*31%59-70
        x=-49+i*21%53
        if z>b.eye[2]+12: b.line(B,(x,0,z),(x+1.5,0,z))
    for x in (-37,-9):
        if b.eye[2]<-66: spruce(b,x,0,-62,19)
    for i in range(8):
        x=i*27%29-18
        z=i*13%48
        b.line(B,(x,0,z),(x+3,0,z))
    birds(a,t,84-t*10,7,2)
    # A red-tail climbs past the camera.
    if f>=84:
        v=(f-84)/51
        r=Ink(im,-24+205*v,29-16*v,.78)
        wing=sin(t*5)
        r.poly(B,-17,1,-12,-4,-5,-2,5,-5,10,-6,14,-4,17,-2,10,-2,
               6,1,1,2,-5,3,-16,5,-13,2)
        r.poly(B,-5,1,-16,-9+wing*9,-28,-11+wing*11,-18,-12+wing*9,
               -11,-11+wing*9,3,-1)
        r.poly(B,-5,3,5,7-wing*9,11,11-wing*11,9,7-wing*11,7,5-wing*9,0,1)
        r.line(W,-8,-5,-2,-1,5,-3)


def flame(a,x,y,h,t):
    for i in range(5):
        d=sin(t*8+i*2)
        u=x+(i-2)*h*.21
        g=h*(1.2-abs(i-2)*.3+.25*cos(t*12+i*2))
        a.poly(W,u-h*.21,y,u-h*.23,y-g*.42,u+d*h*.18,y-g*.76,
               u+d*h*.06,y-g,u+d*h*.3,y-g*.61,u+h*.18,y-g*.31,u+h*.18,y)
    a.poly(B,x-h*.2,y,x-h*.12,y-h*.3,x+sin(t*9)*h*.23,
           y-h*(.54+.15*sin(t*12)),x+h*.25,y)
    for i in range(12):
        k=(t*.63+i*.755)%1
        a.dot(W,x+h*.45*sin(i*8+5*k)+k*h*.3,y-h*.75-k*h*2.3)


def embers(im,a,t,f):
    if f<45:
        coffee(im,a,t,f)
        return
    stars(a,t,25,16,12)
    # Prairie fires at other camps on the horizon.
    a.line(W,0,39,24,38)
    for i in (1,2,5,6,7):
        a.dot(W,i*14,36)
    a.poly(W,8,57,22,52,49,50,79,48,114,51,128,55,102,58,59,59,43,61)
    wagon(im,107,49,.95,.79,t,False)
    a.dot(B,120,53,14,3)
    # A traveler and a child share a fire.
    a.poly(B,14,55,17,47,19,43,25,41,23,36,30,34,33,39,31,41,34,45,
           39,47,42,53,47,54,46,56,33,55,28,55)
    a.poly(W,28,39,30,41,33,38,31,43)
    a.line(W,21,43,26,42,31,44)
    a.line(W,22,44,19,48)
    a.line(W,20,54,29,54,35,52,39,56)
    a.line(W,27,47,31,49,34,48)
    a.line(W,29,45,35,47,40,47,45,50,49,50)
    a.line(W,44,49,56,44+sin(t*2))
    a.line(W,16,36,34,34)
    a.line(W,20,37,22,39,22,41)
    a.line(W,30,37,31,37)
    a.line(W,33,39,30,39)
    a.line(W,18,49,16,53)
    a.poly(W,21,35,23,31,29,31,31,34)
    a.dot(B,78,42,4)
    a.poly(B,73,43,76,39,79,39,83,44,85,49,87,55,70,55,68,51,73,49)
    a.line(W,69,49,74,47,77,45)
    a.line(W,74,43,75,40,78,39)
    a.line(W,80,40,81,42,81,44)
    a.line(W,76,47,74,49)
    a.line(W,80,47,81,52)
    a.line(W,74,44,75,44)
    a.dot(B,60,55,11,2)
    flame(a,60,52,11,t)
    a.line(W,52,54,66,56,69,55)
    a.line(W,53,56,63,54)
    a.dot(W,55,55)
    pine(a,1,55,64)


def lightning(im,a,t,f):
    if f<30:
        eyes(a,t,False)
        # The flash passes just once across the eyes.
        if 22<=f<26:
            a.line(W,73,0,53,20,63,18,36,45,46,43,28,64,width=2)
        return
    f-=30
    strike=18<=f<22 or 50<=f<55
    a.poly(W,0,28,25,30,54,28,78,22 if strike else 28,93,28,128,25,128,54,0,54)
    for j in range(5):
        x=(j*37-t*14)%200-57
        y=5+(j*8%18)
        a.poly(W,x,y,x+26,y-1,x+43,y-4,x+52,y-4,x+38,y-2,x+46,y-2,x+35,y)
    if strike:
        b=Ink(im,0 if f<30 else 15,0)
        b.poly(W,43,0,62,0,48,11,55,10,38,23,45,22,30,35,36,25,31,26,
               44,14,37,15)
        b.line(W,41,17,23,15,14,19,8,19)
        b.line(W,45,10,38,7,32,7)
        b.line(W,46,16,55,15,59,19,69,20)
    a.poly(B,0,41,15,36,28,39,46,36,55,39,73,35,123,40,127,39,127,46,0,46)
    wagon(im,91,52,.86,.62+.05*sin(t*5),t,False)
    pine(a,2,46,39)
    pine(a,8,46,32)
    pine(a,125,44,44)
    a.poly(B,0,51,26,49,53,52,92,51,127,50,127,65,0,65)
    rng=Random(4)
    for i in range(28):
        speed=5+i%4
        x=(rng.randrange(134)-f*speed)%134-4
        y=(rng.randrange(70)+f*speed)%70-5
        a.line(B if 29<y<48 else W,x,y,x-3,y+3)


def horse(im,x,y,s,theta):
    b=Ink(im,x,y,s)
    # Four limbs, with separate knee and hoof trajectories.
    for i in range(4):
        ax=6 if i<2 else 19
        phase=theta+i*1.55
        ay=-8
        h=max(0,sin(phase))
        xx=ax+8*cos(phase)
        yy=-4*h
        knee=(xx+ax)*.5+(-1 if i<2 else 3)
        b.poly(B,ax-2,ay,ax+2,ay-1,knee+1,-5-h,xx+1,yy,xx-2,yy,knee-1,-5-h)
    z=sin(theta*2)*.6
    b=Ink(im,x,y+s*z,s)
    b.poly(B,2,-16,7,-15,15,-14,18,-16,23,-15,25,-10,21,-7,8,-7,
           0,-12,-3,-15,-8,-13,-10,-15,-5,-20,-5,-23,-3,-21,0,-21,4,-19)
    b.poly(B,21,-15,27,-13,31,-14+2*sin(theta),27,-10,24,-10)
    b.poly(W,18,-14,22,-14,23,-12)
    b.line(W,-4,-19,-8,-15)
    b.poly(B,7,-15,5,-19,7,-25,6,-29,12,-29,13,-26,16,-21,14,-16,14,-13)
    b.poly(B,2,-28,5,-29,6,-32,11,-32,12,-30,17,-30,14,-28)
    b.line(B,7,-23,2,-19,-3,-18,width=2)
    b.line(W,8,-14,11,-14,9,-9)
    b.line(W,5,-27,10,-28)


def eyes(a,t,masked=True):
    """Extreme close-up under a dipping brim. A held gaze after the blink."""
    a.poly(W,-3,8,24,13,59,15,102,10,128,3,128,6,103,14,68,18,31,17,-3,12)
    a.poly(W,0,5,34,11,13,9)
    a.poly(W,77,8,109,3,122,0,107,5)
    a.poly(W,0,19,14,21,22,26,11,26,7,34,5,26,2,25)
    a.poly(W,115,22,127,16,121,33,118,26,109,25)
    a.poly(W,62,22,61,28,66,36,68,45,76,41,71,37,70,30,66,34)
    a.line(W,60,32,57,40,54,42)
    # Irises move together, held until the final reveal.
    shift=round(-3+6*ease((t-.61)/.23))
    blink=abs(t-.53)<.082
    for i in (0,1):
        b=Ink(a.image,130 if i else 0,2 if i else 0,1,i)
        b.poly(W,14,29,24,27,36,28,54,34,41,34,33,32,21,31)
        b.line(W,22,25,38,27,46,30)
        b.line(W,30,38,40,40,46,39)
        b.line(W,50,37,55,36)
        if not blink:
            b.poly(W,20,34,28,31,43,33,49,36,35,37,30,37)
            x=34+shift*(1-i*2)
            b.dot(B,x,32,5)
            b.line(W,x-1,34,x+1,34)
            b.dot(W,x-1,33)
        b.line(W,17,35,20,37)
        b.poly(W,13,37,20,40,24,40,36,44,29,45,19,43)
    if masked:
        a.poly(W,-2,40,25,48,68,45,128,38,128,43,71,48,44,49,27,52)
        a.poly(W,91,51,121,47,113,51,86,53,62,61)
        a.line(W,4,55,27,58,39,56)
    else:
        a.line(W,57,49,64,48,68,49)
        a.poly(W,66,52,70,50,77,51,79,48,76,53,72,53)
        a.line(W,45,61,55,58,65,59,74,57,81,60)
        a.poly(W,103,41,98,54,85,61,94,49,90,50)
        a.line(W,20,44,22,49,27,52)


def riders(im,a,t,f):
    if f<57:
        a.dot(W,79-6*t,32,34)
        a.poly(W,0,39,127,34,127,54,0,54)
        for i in range(3):
            x=81+45*i-37*t
            horse(im,x,51,.97,t*9+i)
        brush(a,t*29,56)
        for i in range(6):
            x=(i*17+round(t*56))%159-16
            a.line(W,x,58+i%4,x+5+i%7,58+i%4)
    elif f<86:
        stars(a,t,101,15,10)
        a.poly(W,0,28,42,26,81,19,128,17,128,60,0,60)
        face(im,t,-39-23*ease((f-57)/28),-28-8*ease((f-57)/28),
             1.68+.36*ease((f-57)/28),True)
    else:
        eyes(a,(f-86)/15)


def rapids(im,a,t,f):
    if f<34:
        paddle(im,a,t,f)
        return
    t=(f-34)/15
    # Draw a fast moving world of banks and boulders from the bow.
    horizon=23
    sky(a,t,horizon,31,12)
    peaks(a,71,horizon,.69)
    a.poly(W,0,24,128,24,128,65,0,65)
    dx=sin(t*1.65)*8
    a.poly(B,0,16,23,18,50+dx,23,10,36,0,43)
    a.line(W,3,33,13,30,31,28,18,31)
    a.line(W,11,34,26,30)
    a.poly(B,128,14,109,16,77+dx,23,110,36,128,45)
    a.line(W,105,27,115,28,126,34)
    a.line(W,122,39,113,34)
    for i in range(11):
        pine(a,i*5,29-.62*i,(12-i)*1.8)
        pine(a,128-i*5,29-.62*i,(12-i)*1.85)
    # The water moves beneath the boat. Boulders and current lines share
    # a world coordinate system, with the camera rolling past on the right.
    b=Lens(a,(-dx/9,1.67,0),(dx/16,.7,7.5),68)
    for i in range(32):
        z=(i*4.27-t*6)%25+2
        x=7*sin(i*14)
        if abs(x)<5.4: b.line(B,(x,0,z),(x,0,z+1.2))
    for i in range(9):
        z=(i*5.37-t*6)%29+1.1
        x=(1.9+.83*(i%3))*(1-2*(i%2))
        r=.6+i%4*.14
        def v(X,Y,Z):
            return x+X*r,Y*r,z+Z*r
        b.poly(B,v(-1,0,-.4),v(-.72,.6,-.2),v(-.32,.8,.1),v(.2,.86,.2),
               v(.8,.55,.3),v(1,0,.3),v(.5,0,-.8),v(-.54,0,-.76))
        b.poly(W,v(-.83,.14,-.39),v(-.62,.53,-.22),v(-.31,.74,.1),
               v(.19,.76,.21),v(-.21,.61,0),v(-.51,.46,-.25))
        b.line(W,v(.3,.49,.1),v(.57,.18,-.11))
        for j in (-1,1):
            b.line(B,v(j*1.11,0,.18),v(j*1.3,0,-.32),v(j*1.16,0,-.78))
            b.line(B,v(j*.93,0,-1.11),v(j*.74,0,-1.25))
    for i in range(5):
        k=(t*1.91+i*.27)%1
        x=117-10*k if i%2 else 8+12*k
        y=62-4*k*(1-k)*(10+i*3)
        a.line(B,x,y,x+1,y+1)


    # Three boards overlap, the shape of a rope coil hints at the cargo.
    x=64-dx*2
    b=Ink(im,x,49+sin(t*5)*1.6)
    b.poly(B,-21,0,21,0,41,20,-40,20)
    b.line(W,-19,2,20,2)
    b.line(W,-12,4,-20,17)
    b.line(W,12,4,20,17)
    b.line(W,-7,4,-9,17)
    b.line(W,2,4,5,17)
    b.dot(B,11,10,6,4,W)
    b.dot(B,11,10,3,2,W)
    b.line(W,17,10,26,13)


def burial(im,a,t,f):
    if f<45:
        # A single wildflower. Seed heads from the verge drift east.
        stars(a,t,90,25,17)
        a.line(W,0,49,23,45,52,48,84,47,121,41,127,38)
        a.line(W,0,53,18,51)
        for i in range(7):
            v=i*tau/7+t*.48
            x=37+f*(1.18+.38*i)+sin(v)*13
            y=21+sin(v*2)*12+.31*f
            a.line(W,x,y,x+3,y-1)
        x=34+sin(4*t)*4
        a.line(W,43,68,34,50,x,23,width=2)
        a.poly(W,37,50,46,42,57,40,50,46)
        a.poly(W,36,42,29,36,17,34,23,40)
        for i in range(8):
            q=pi*i/4
            a.poly(W,x,22,x+13*cos(q-.23),22+13*sin(q-.23),x+16*cos(q),22+16*sin(q),
                   x+13*cos(q+.23),22+13*sin(q+.23))
        a.dot(B,x,22,6)
        a.dot(W,x-1,21,2)
        return
    t=(f-45)/15
    sky(a,t,43,43,25)
    a.dot(W,43,25,25)
    peaks(a,10,47,.65)
    peaks(a,119,48,.52)
    a.poly(W,0,46,43,43,88,47,116,44,127,49,127,63,0,63)
    birds(a,t,114-5*t,6+t,3)
    b=Ink(im,39+3*ease(t/6),54,1+ease(t/6)*.1)
    b.poly(B,-4,2,-2,-40,3,-40,2,1)
    b.poly(B,-15,-31,15,-29,15,-24,-15,-26)
    b.line(W,-2,-38,-2,-31)
    b.line(W,0,-29,13,-28)
    b.line(W,-1,-24,-2,-6)
    b.line(W,-13,-30,-5,-29)
    b.line(W,3,-39,3,-31)
    # A tied cloth flutters from the cross.
    yy=sin(t*5)
    b.poly(B,6,-25,9,-25,11,-21,18,-19+2*yy,26,-21-yy,
           21,-17-yy,17,-16+yy,8,-17)
    b.line(W,6,-29,8,-25)
    b.line(W,9,-29,10,-25)
    a.poly(B,0,54,21,51,27,49,45,48,54,49,68,54,96,56,128,56,128,65,0,65)
    a.line(W,24,52,37,50,51,51)
    brush(a,0,59)
    for i in range(5):
        x=81+8*i
        a.line(B,x,57,x-2+2*sin(t*4+i),50-i)
        a.line(B,x,57,x+2+sin(t*4+i),54)


def house(a,x,y,w=20,lit=True):
    h=w*.59
    a.poly(B,x,y,x,y-h,x+w*.42,y-h*1.54,x+w,y-h,x+w,y)
    a.poly(B,x-2,y-h,x+w*.42,y-h*1.64,x+w+2,y-h)
    a.poly(B,x+w*.65,y-h*1.25,x+w*.65,y-h*1.64,x+w*.77,y-h*1.64,x+w*.77,y-h)
    a.line(W,x+1,y-h,x+w*.42,y-h*1.48,x+w-1,y-h)
    a.line(W,x+2,y-h+1,x+2,y-2)
    a.line(W,x+4,y-h+1,x+w-4,y-h+1)
    a.poly(W,x+w*.4,y-h*.6,x+w*.66,y-h*.6,x+w*.66,y-h*.22,x+w*.4,y-h*.22)
    if w>25:
        a.line(B,x+w*.53,y-h*.6,x+w*.53,y-h*.19)
        a.line(B,x+w*.4,y-h*.4,x+w*.66,y-h*.4)
    if not lit:
        a.poly(B,x+w*.41+1,y-h*.6+1,x+w*.66-1,y-h*.6+1,x+w*.66-1,y-h*.22-1,x+w*.41+1,y-h*.22-1)


def waterwheel(b,t):
    """A double rim, paddles and spokes mounted to the mill's east face."""
    def at(x,q,r):
        return (x,8.3+r*sin(q),-1+r*cos(q))
    def ring(x,r):
        return [at(x,j*tau/42,r) for j in range(43)]
    b.poly(B,*ring(1,9))
    b.line(W,*ring(1,8.7))
    for j in range(12):
        q=j*tau/12+t*.84
        b.poly(B,at(1,q,9.5),at(8,q,9.5),at(8,q+.24,9.5),at(1,q+.24,9.5))
        b.line(W,at(1,q,9.3),at(8,q,9.3))
    b.poly(B,*ring(8,9))
    b.line(W,*ring(8,8.6))
    b.line(W,*ring(8,7.8))
    for j in range(6):
        q=j*pi/6+t*.84
        b.line(W,at(8,q,7.9),at(8,q,-7.9))
    b.poly(B,*ring(8,2))
    b.line(W,*ring(8,1.6))
    b.line(W,at(8,0,0),at(9,0,0))


def oregon(im,a,t,f):
    if f<109:
        sky(a,t,31,79,21)
        peaks(a,81,32,.91)
        for i in range(5):
            x=1+i*14
            house(a,x,33,12+i%3*3)
        a.poly(B,0,32,127,31,127,46,0,47)
        for i in range(14):
            pine(a,83+4*i,32,5+i*7%13)
        # Falls and foam at the foot of the bluff.
        for i in range(18):
            x=41+i*4
            y=32+i*7%3
            a.line(W,x,y,x,49,width=2+i%3)
            h=(2*f+i*5)%14
            a.line(B,x,y+h,x,y+h+2)
            a.dot(W,x,47,3+round(sin(t*8+i)))
        a.poly(W,0,48,128,48,128,65,0,65)
        ripples(a,t,48,B,9)
        birds(a,t,39+t*7,7,2)
        if f<67:
            k=ease(f/67)
            b=Lens(a,(21+26*k,12,-53+9*k),(24,15,0),85)
        else:
            # A hard cut from the town to the turning wheel.
            k=ease((f-67)/42)
            b=Lens(a,(25+13*k,7,-42+25*k),(5,8,0),97)
        b.timber(-32,-1,-16,32,29,32)
        # Gable and two roof faces. Lit edges show their intersection.
        b.poly(B,(-34,27,-16),(-16,42,-16),(2,27,-16))
        b.poly(B,(2,27,-16),(-16,42,-16),(-16,42,16),(2,27,16))
        b.line(W,(-33,27,-16),(-16,42,-16),(2,27,-16),(2,27,16))
        b.line(W,(-12,38,-16),(-12,38,16))
        for i in range(3):
            x0=-28+i*10
            b.poly(W,(x0,16,-16),(x0+4,16,-16),(x0+4,22,-16),(x0,22,-16))
            b.line(B,(x0,19,-16),(x0+4,19,-16))
        for i in range(5):
            b.line(W,(0,5*i+3,-16),(0,5*i+3,-11))
        b.line(W,(0,23,-10),(0,23,14))
        b.line(W,(0,21,-10),(0,21,14))
        waterwheel(b,t)
        for i in range(11):
            k=(t*1.94+i*.31)%1
            xyz=(9+7*k,.4+abs(1.2*sin(k*pi)),i-6)
            b.line(W,xyz,(xyz[0]+1,xyz[1],xyz[2]))
    else:
        t=(f-109)/15
        stars(a,t,31,17,13)
        a.line(W,0,46,32,45,60,47,96,44,128,49)
        house(a,52,52,40,t>.54)
        for i in range(8):
            k=(t*.35+i*.125)%1
            a.line(W,80+k*21+sin(t*3+i),12-15*k,82+k*21,13-15*k)
        a.poly(W,44,52,81,51,66,54,56,59,63,63,46,63,51,58,63,54)
        # A small pair of silhouettes at the door.
        a.line(W,55,37,63,37,63,51)
        a.line(W,84,32,84,48)
        a.line(W,57,32,82,32)
        a.line(W,62,22,76,22)
        if t>.55:
            for i in range(2):
                x=46+7*i+10*ease((t-.55)/3)
                y=58-1.61*t
                a.dot(W,x,y-7,2 if not i else 1)
                a.line(W,x,y-6,x,y-1,width=2)
                a.line(W,x,y-4,x+(2 if not i else -2),y-3)
        # The last light shrinks to one bright window.
        if f>=164:
            r=round(94-87*ease((f-164)/15))
            mask=Image.new('L',(128,64),255)
            ImageDraw.Draw(mask).ellipse((73-r,42-r,73+r,42+r),fill=0)
            im.paste(0,(0,0,128,64),mask)


def fish(im,x,y,s,theta,t):
    b=Ink(im,x,y,s)
    def draw(c,*pts):
        b.poly(c,*sum(([u*cos(theta)-v*sin(theta),u*sin(theta)+v*cos(theta)]
                       for u,v in zip(pts[::2],pts[1::2])),[]))
    z=2*sin(t*7)
    draw(B,-5,-5,3,-10,7,-9,7,-5)
    draw(B,-3,3,1,8,5,8,2,4)
    draw(B,-19,-1,-14,-4,-9,-5,0,-6,9,-4,14,-2+z,21,-6+z,
         19,z,21,6+z,14,2+z,6,4,-2,5,-12,4,-19,1,-14,0)
    draw(W,-15,2,-6,4,1,4,10,1,15,z,7,1,-5,2)
    draw(B,-7,0,-4,3,1,3,-3,1)
    draw(W,-10,-3,-9,0,-10,2,-8,0)
    for u,v in ((-14,-1),(-4,-3),(1,-2),(5,-2),(8,-1)):
        draw(W,u,v,u+1,v,u+1,v+1,u,v+1)


def rise(im,a,t,f):
    if f<30:
        underwater(im,a,t,f)
        return
    f-=30
    t=f/15
    sky(a,t,31,66,33)
    a.dot(W,65,33,37)
    birds(a,t,34+3*t,6,2,B)
    peaks(a,5,24,.6)
    peaks(a,123,26,.57)
    for i in range(9):
        pine(a,2+i*3,34,27-i*2)
        pine(a,125-3*i,34,25-i*2)
    a.poly(W,0,33,128,33,128,64,0,64)
    ripples(a,t,39,B,15)
    # The trout breaks the surface and slowly turns in flight.
    k=(f-9)/53
    x=94-k*67
    y=50-88*k*(1-k)
    s=.98+sin(k*pi)*.45
    if 0<k<1:
        # Clip to the moving waterline so the submerged tail cannot show
        # through the opaque surface.
        surface=im.crop((0,48,128,64))
        fish(im,x,y,s,1.2-2.35*k,t)
        im.paste(surface,(0,48))
    for j in range(2):
        u=(f-(9 if j==0 else 56))/21
        if 0<u<1:
            x=92 if not j else 27
            a.dot(W,x,49,u*31,round(4*u)+1,B)
            for i in range(11):
                yy=48-(i*17%27+6)*4*u*(1-u)
                xx=x+(i-5)*u*7
                a.line(B,xx,yy,xx+1,yy+2)
    a.poly(B,0,51,7,53,14,59,37,63,45,64,0,64)
    a.poly(B,91,64,110,60,118,54,127,52,127,64)
    a.line(B,117,58,112,38,112,31)
    a.line(B,120,58,116,44,119,34)
    a.line(B,17,62,12,43,11,38)


def buck(im,x,y,s,t,leap):
    b=Ink(im,x,y,s)
    for j in range(4):
        u=-11 if j<2 else 10
        z=cos(t+j*pi+j//2*2)
        d=sin(t+j*pi+j//2*2)
        front=-1 if j<2 else 1
        k=u+(7*z+front*3)*(1-leap)+front*(10+2*z)*leap
        hoof=u+8*z*(1-leap)+front*(17+4*z)*leap
        h=-max(0,4*d)*(1-leap)-leap*(9+3*d)
        knee=-6-leap*5
        b.poly(B,u-3,-18,u+3,-18,k+1,knee,k-1,knee)
        b.line(B,k,knee,hoof,h,width=2)
        b.line(B,hoof-1,h,hoof+1,h)
    b.poly(B,-13,-21,-4,-22,8,-23,13,-22,16,-19,14,-15,11,-12,4,-14,
           -3,-13,-13,-13,-16,-16,-18,-24,-22,-27,-26,-26,-29,-29,
           -24,-31,-21,-33,-18,-33,-17,-36,-15,-34,-16,-30,-12,-27)
    b.poly(B,12,-21,17,-24,16,-19)
    b.poly(W,12,-18,14,-21,15,-20,13,-17)
    b.poly(W,-17,-23,-13,-17,-16,-19)
    b.poly(W,-7,-15,0,-15,-5,-14)
    b.dot(W,-22,-30)
    b.line(B,-20,-32,-17,-37,-14,-38,-13,-42,-10,-44)
    b.line(B,-14,-38,-9,-39,-6,-44)
    b.line(B,-20,-32,-22,-37,-21,-42)
    b.line(B,-22,-36,-26,-39,-26,-42)
    b.line(B,-21,-36,-19,-40)


def hunt(im,a,t,f):
    if f<30:
        stag(im,a,t,f)
        return
    f-=30
    t=f/15
    sky(a,t,27,62,32)
    a.dot(W,60,25,42)
    a.line(B,18,9,36,9)
    a.line(B,87,6,106,6)
    for i in range(9):
        pine(a,128-i*4,34,29-i*3)
        pine(a,i*4,34,27-i*3)
    a.poly(W,0,33,127,33,127,64,0,64)
    a.line(B,0,37,36,37)
    a.line(B,92,36,127,36)
    k=max(0,sin(pi*(f-15)/46)) if f>=15 else 0
    x=123-f*1.63
    buck(im,x,56-10*k,.96,t*7.7,k)
    # The buck clears a windfall.
    a.poly(B,63,58,67,48,62,44,61,39,68,46,72,43,71,49,72,55,77,58)
    a.poly(B,15,58,47,56,112,58,128,54,128,65,0,65)
    brush(a,12*t,59)
    pine(a,98+38*t,61,84)
    pine(a,-166+55*t,61,84)


def broken(im,a,t,f):
    if f>=59:
        splinters(im,a,(f-59)/15,f-59)
        return
    # A low tracking shot against the chassis. A fractured rim opens,
    # the box drops onto its axle and the downhill half rolls away.
    sky(a,t,30,105,13)
    split=ease((f-29)/13)
    a.poly(W,0,22,127,22,127,62,0,62)
    b=Ink(im,-8+21*split,17*split)
    b.poly(B,-30,-19,110,-19,110,18,86,18,27,26,22,22,-35,24)
    b.line(W,-19,3,108,1)
    b.line(W,1,12,94,10)
    b.line(W,8,18,19,18,26,17)
    for x in (9,55,88):
        b.poly(B,x,0,x+4,0,x+4,21,x,21)
        b.line(W,x+5,0,x+5,16)
        b.dot(W,x+2,7,1)
    def segment(c,x,y,theta,alpha,beta):
        def pt(k,r):
            return (x+cos(k+theta)*r,y+sin(k+theta)*r)
        for j in range(6):
            a.line(c,*pt(0,0),*pt(alpha+pi*(j+.5)/6,23),width=2)
        for r in range(21,26):
            a.line(c,*sum(([u,v] for u,v in (pt(alpha+i*(beta-alpha)/40,r)
                                             for i in range(41))),[]),width=2)
        a.line(W,*sum(([u,v] for u,v in (pt(alpha+i*(beta-alpha)/40,23)
                                         for i in range(41))),[]))
    spin=min(0,(f-30)/15)*3.7
    x=61+4*split
    y=31+17*split
    segment(B,x,y,spin-.28*split,pi,2*pi)
    segment(B,x+37*split,31+9*split,spin-.99*split,0,pi)
    a.dot(B,x,y,8)
    a.dot(W,x,y,5)
    a.dot(B,x,y,3)
    a.line(W,x-2,y-1,x,y-2)
    a.poly(B,0,57,127,57,127,64,0,64)
    for i in range(7):
        x=(i*21+round(min(t,2)*67))%151-12
        a.line(W,x,59+i%3,x+9,59+i%3)
    if 29<f<54:
        k=(f-29)/25
        for i in range(13):
            x=61+(i-6)*10*k
            y=52-(i*17%31)*k*4*(1-k)
            a.line(B,x,y,x+2,y-2,width=1+i%2)


_SHOTS = (title,departure,crossing,fort,rock,inscription,divide,embers,
          lightning,riders,rapids,burial,oregon,rise,hunt,broken)

def movie(i, frame):
    """One exposure in OLED polarity. Frame numbers start at zero."""
    image=Image.new('L',(128,64))
    _SHOTS[i](image,Ink(image),frame/15,frame)
    return image


def coffee(im,a,t,f):
    # Steam winds over a blackened camp kettle.
    flame(a,46,59,17,t)
    a.dot(B,62,47,46,5)
    a.line(W,9,54,27,49,46,49)
    a.line(W,63,50,95,51,105,57)
    a.poly(B,0,63,18,53,41,59,81,55,78,59,118,56,116,64)
    a.line(W,6,60,27,55,42,60)
    a.line(W,81,60,110,56,118,60)
    a.line(W,84,62,99,60)
    a.line(W,21,61,27,60)
    a.line(W,34,16,33,35,39,42,66,45,70,41,72,35,68,16)
    a.poly(B,34,16,69,16,72,40,66,45,39,44,34,40)
    a.poly(W,39,23,39,38,43,41,39,40,36,37,36,29)
    a.line(W,41,32,42,37)
    a.dot(B,51,16,18,4,W)
    a.line(W,38,16,43,15,64,15)
    a.dot(W,51,11,3,2)
    a.poly(W,68,29,74,25,82,12,88,12,81,20,77,33,71,38)
    a.poly(B,70,32,77,26,76,30)
    a.line(W,35,21,24,21,20,24,22,35,30,40,34,39,width=2)
    a.dot(W,65,34,1)
    a.line(W,65,25,68,33)
    for i in range(3):
        k=(t*.52+i/3)%1
        x=86+9*k
        y=11-16*k
        a.line(W,x,y,x+sin(t*4+i)*4,y-4,x+4,y-7,x+6,y-7)
    flame(a,13,59,8,t+.1)
    flame(a,76,57,11,t+.4)
    # A falling star streaks past the handle.
    if 11<f<25:
        x=128-(f-11)*3.7
        a.line(W,x,6+.25*(128-x),x+11,3+.25*(128-x))


def paddle(im,a,t,f):
    # Paddle blade fixed to its shaft. The pivot stays above the image.
    sky(a,t,27,98,18)
    peaks(a,31,31,.67)
    a.poly(W,0,29,128,29,128,64,0,64)
    ripples(a,t,29,B,39)
    theta=1.3*ease(f/30)-.57
    c=Lens(a,(11,-7,-77),(0,-10,0),86)
    def pt(r,w):
        return r*sin(theta)+w*cos(theta),34-r*cos(theta)+w*sin(theta),0
    blade=[(20,-2),(50,-2),(57,-6),(79,-8),(83,-3),(83,4),(79,8),(57,6),(50,2),(20,2)]
    c.poly(B,*[pt(r,w) for r,w in blade])
    c.line(W,pt(21,-1),pt(50,-1),pt(60,-4),pt(79,-6))
    c.line(W,pt(58,0),pt(76,1))
    a.poly(W,0,54,30,55,47,54,128,57,128,62,0,62)
    x,_=c.project(*pt(65,0))
    a.line(B,x-18,53,x-8,53,x,55,x+17,54)
    a.line(B,x-26,59,x-5,59)
    a.line(B,x-32,57,x-26,57)
    for i in range(9):
        h=(i*13+f*2)%27
        x1=x-h*1.8
        y1=52-.07*h*(27-h)
        a.line(B,x1,y1,x1+1,y1)


def underwater(im,a,t,f):
    # A glancing look up at the silver surface.
    a.poly(W,0,0,128,0,128,10,82,11,64,9,29,12,0,11)
    for i in range(15):
        x=(i*31+int(t*19))%153-24
        y=3+11*i%18
        a.line(B if y<10 else W,x,y,x+8+i%9,y)
    x=37+sin(t*5)*3
    y=30+sin(t*4)*3
    a.line(W,34,11,x,y)
    a.line(W,x,y,x+3,y+4,x+6,y+4,x+7,y)
    a.line(B,34,0,34,11)
    a.dot(W,x+3,y+1,2)
    for i in range(5):
        k=(i*.37+t*.65)%1
        a.dot(B,55+i*13+sin(6*k)*2,58-36*k,1+i%2,edge=W)
    # Silhouette turns broadside into the current.
    x=136-31*t
    y=38+2*sin(t*4)
    b=Ink(im,x,y)
    b.poly(W,-33,-4,-20,-9,-13,-9,1,-17,11,-17,9,-11,22,-7,33,-3,
           43,-10,42,9,33,4,11,8,4,12,-1,9,-19,7,-32,2,-20,-1)
    b.poly(B,-29,1,-18,3,15,1,9,5,23,2,12,6,-19,6)
    b.dot(B,-20,-5,2)
    b.dot(W,-20,-6)
    b.line(B,-13,-8,-10,-4,-11,0)
    for j in range(3):
        b.dot(B,j*5-5,-6+j,1)
    for i in range(6):
        xx=6+i*6
        a.line(W,xx,66,xx-4,58,xx+2*sin(t*3+i),53,xx-7,44+i)


def stag(im,a,t,f):
    sky(a,t,44,53,43)
    a.dot(W,47,25,39)
    a.line(B,8,11,20,11)
    pine(a,-6,63,53)
    pine(a,120,60,47)
    a.poly(B,0,51,11,50,34,52,67,59,122,48,128,49,128,65,0,65)
    b=Ink(im,15-7*ease(t*.5),0)
    # A listening buck, still except for the far ear and one blink.
    b.poly(B,35,63,44,52,46,38,53,26,66,26,73,34,80,45,85,64)
    b.poly(B,47,32,42,30,31,43,17,45,12,42,13,37,24,34,32,26,48,23,60,24,69,39,54,34)
    b.poly(W,15,39,24,38,37,31,31,37,22,41)
    b.line(W,18,42,28,41,34,39)
    b.line(W,35,44,46,40,42,53,43,45)
    b.dot(W,16,38)
    b.line(W,31,30,36,27,41,27)
    b.line(W,51,36,55,41,53,43)
    if f not in (17,18):
        b.dot(W,39,30,3,2)
        b.dot(B,38,30,2)
        b.dot(W,37,29)
    b.line(W,42,26,47,26,50,28)
    b.poly(B,52,24,64,20,83,20,77,26,68,29,54,29)
    b.poly(W,59,26,75,22,66,26)
    h=9*ease(sin(t*5))
    b.poly(B,47,25,50-h,12,55-h,16,55,25)
    # Forks in silhouette, a rim catches the morning light.
    b.line(B,43,27,28,19,23,10,18,0,width=3)
    b.line(B,27,18,18,14,8,4,width=2)
    b.line(B,33,21,33,14,37,6,width=2)
    b.line(B,51,26,60,15,72,11,81,2,width=3)
    b.line(B,58,18,59,12,65,4,width=2)
    b.line(B,69,13,75,6,74,0,width=2)
    b.line(W,47,29,59,33,62,36)
    b.poly(W,67,36,73,42,81,59,74,52)


def splinters(im,a,t,f):
    sky(a,t,30,79,17)
    peaks(a,107,32,.55)
    a.poly(W,0,32,128,32,128,62,0,62)
    def boot(x,y,s):
        b=Ink(im,x,y,s)
        b.poly(B,0,-58,26,-58,30,-39,22,-22,24,-14,37,-9,45,-8,
               49,-5,48,0,23,0,16,-3,15,0,1,0,2,-16,-3,-26,0,-30,-3,-33)
        b.line(W,3,-4,12,-5,25,-3,41,-3)
        b.line(W,19,-20,18,-14,25,-11,36,-8)
        b.line(W,2,-24,18,-28,24,-27)
        b.line(W,4,-28,12,-30)
        b.line(W,24,-52,24,-41,19,-30)
        b.line(W,8,-8,6,-16)
    boot(-20+78*ease(f/18),42-13*max(0,sin(min(1,f/18)*pi)),.86)
    boot(-42+60*ease((f-14)/14),49-12*max(0,sin(min(1,(f-14)/14)*pi)),1)
    a.poly(B,0,55,18,53,28,56,52,51,76,47,83,49,72,53,92,51,110,55,
           127,54,127,65,0,65)
    # The split spoke sits just inside the pool of light at the boot.
    a.poly(B,61,54,70,46,76,43,75,46,84,41,81,45,89,45,84,48,68,57)
    a.line(W,69,52,78,47)
    a.line(W,53,55,64,52)
    a.line(W,12,58,38,56)
    a.line(W,87,59,103,58)
    a.line(W,92,62,114,61)
    for i in range(6):
        k=((f-12)+4*i)%31/31
        x=64+k*51
        y=46-20*k*(1-k)-2*i
        if f>16: a.line(B,x,y,x+1,y)

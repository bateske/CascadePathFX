"""Wide 128 x 32 moving illustrations for the twelve roadside decisions.

One turn of the clock is exactly 96 frames. All action is confined to the
central four OLED pages, leaving clear space above and below for the choices.
"""
from math import cos, sin, tau, pi
from pathlib import Path
from PIL import Image

if __package__:
    from .cinema import Ink, pine, peaks, ox, wagon, eyes, W, B
else:
    from cinema import Ink, pine, peaks, ox, wagon, eyes, W, B

FRAMES = 96


def light(a,t,x,y,r=16,striped=True):
    a.dot(W,x,y,r)
    a.poly(W,0,y+1,51,y,93,y+2,128,y,128,34,0,34)
    for i in range(4):
        u=(i*57-164*t/tau)%164-35
        v=3+i*3
        a.poly(W,u,v,u+12,v-1,u+17,v-3,u+24,v-3,u+34,v)
        a.line(W,u+8,v+2,u+15,v+2)
    if striped:
        a.line(B,x-r,y-4,x+3,y-4)
        a.line(B,x-4,y-1,x+r,y-1)


def ill(im,a,t):
    # Three-quarter profile on a pillow. Breath lifts the quilt.
    a.poly(W,25,28,32,16,50,11,59,14,73,17,84,30,64,32,35,32)
    a.poly(B,28,30,32,26,41,22,39,28,48,33)
    a.poly(B,38,21,40,17,46,12,51,10,65,12,76,21,89,24,84,34,58,31,47,27)
    a.poly(W,46,20,48,15,54,12,59,11,63,11,67,6,69,7,69,11,
           73,11,74,13,76,13,78,15,81,18,80,20,75,23,69,24,66,28,62,28,
           64,23,55,20,53,24,50,24,49,21)
    a.poly(B,46,19,52,16,50,19,55,17,53,20,63,22,63,26,56,25,49,28)
    a.line(B,57,12,56,15,58,17)
    a.line(B,62,12,60,14,61,17,63,18)
    a.line(B,61,16,63,16)
    u=(t/pi)%1
    if u<.74:
        a.line(B,57,17+u*6,58,18+u*6)
    a.line(B,67,11,69,12)
    a.line(B,72,13,73,15,76,15)
    a.line(B,51,22,53,22)
    a.poly(B,67,28,71,25,96,17,129,18,128,33,54,33)
    q=1.3*sin(3*t)
    a.poly(W,66,30,81,20+q,83,16+q,104,12+q,112,15+q,130,13,
           128,19,105,15+q,87,20+q,96,19+q)
    a.line(W,86,26+q,99,21+q,107,20+q)
    a.poly(W,100,31,112,23+q,127,22,116,25,125,25)
    # A candle left burning at the bedside.
    a.dot(W,15,26,11,2)
    a.dot(B,15,25,9,1)
    a.poly(W,11,24,11,12,14,13,18,12,18,24)
    a.line(B,16,15,16,22)
    a.dot(W,15,9,2,2)
    a.poly(W,13,9,15+2*sin(t*8),2+sin(6*t),17,9)
    a.line(B,15,11,15,10)
    a.line(W,6,29,25,29)
    # A cool, damp cloth slips over the brow.
    a.poly(W,31,18,36,11,44,9,49,5,54,5,56,8,51,11,50,18,47,19,46,12,42,12)
    a.line(B,43,10,48,10,50,8)
    a.line(B,48,13,48,17)
    # A hand keeping the damp cloth in place.
    a.poly(W,22,-2,38,0,46,2,49,5,44,6,36,4,27,4)
    a.line(B,35,2,43,3,46,5)
    a.line(W,29,5,35,6,39,4)


def broken(im,a,t):
    # The cart rests on a stave. A broken rim and two spokes lie apart.
    light(a,t,98,13)
    peaks(a,105,18,.48)
    a.poly(B,0,22,19,23,31,28,54,25,92,24,128,21,128,34,0,34)
    a.poly(B,0,0,73,0,68,8,56,11,26,13,0,10)
    a.line(W,0,4,64,2,69,1)
    a.line(W,42,8,62,6)
    for x in (8,54):
        a.poly(B,x-4,0,x,0,x+3,12,x,13)
        a.line(W,x,3,x+1,10)
    a.poly(B,65,5,70,6,79,25,74,25)
    a.line(W,67,9,73,22)
    a.dot(W,30,13,19)
    a.dot(B,30,13,17)
    a.dot(W,30,13,14)
    for i in range(5):
        u=i*pi/5+.25
        x,y=14*cos(u),14*sin(u)
        a.line(B,30-x,13-y,30+x,13+y,width=2)
    a.dot(B,30,13,5)
    a.dot(W,30,13,3)
    a.dot(B,31,14,2)
    a.poly(B,40,22,35,25,35,29,31,26,30,33,59,34,57,12,46,14)
    a.poly(W,35,26,35,23,39,21,42,15,49,14,46,17,47,19,39,24)
    a.poly(W,45,30,54,25,60,14,64,17,56,27,51,29)
    a.line(W,11,28,22,30,32,30)
    # The broken end of a leather strap sways just clear of the rim.
    u=57+3*sin(2*t)
    a.line(B,57,9,u,18,width=2)
    a.line(W,56,7,u-1,17)
    a.line(B,u-1,19,u+1,19)
    a.line(W,63,28,96,28)
    for i in range(4):
        x=(i*37-160*t/tau)%160-22
        a.line(W,x,26+2*i,x+6+i*2,26+2*i)


def theft(im,a,t):
    # Cut straight to the rider's eyes over the top of a bandanna.
    portrait=Image.new('L',(128,64),B)
    eyes(Ink(portrait),.55+.46*sin(t-.74),True)
    y=18
    im.paste(portrait.crop((0,y,128,y+32)))
    tilt=1.5*sin(t)
    a.poly(W,0,0,22,3+tilt,59,4,92,3-tilt,127,0,
           127,1,92,4-tilt,56,5,18,4+tilt)
    a.line(W,97,30+sin(3*t),119,27+sin(3*t))


def lost(im,a,t):
    light(a,t,56,17,31,False)
    a.poly(B,0,25,31,24,55,26,81,24,127,25,127,35,0,35)
    ox(im,51+3*sin(t),24+sin(8*t)*.44,.96,t*5)
    for i in range(5):
        x=(i*31+155*t/tau)%155-14
        a.line(W,x,27+i%4,x+8,27+i%4)
    # Frayed end of a tether still tied to a hitching post.
    a.poly(B,103,34,107,5,117,3,113,33)
    a.line(W,104,19,106,5,117,3,116,13)
    a.line(W,108,12,115,11)
    a.line(W,105,15,114,14)
    a.line(W,108,18,107,24)
    a.poly(B,111,15,94,18+sin(t*6),87,15,88,12,93,14+sin(t*6),109,12)
    a.line(B,91,15,85,11+sin(t*5),82,11+sin(t*5))
    a.line(B,91,17,83,16+sin(t*5))
    a.line(B,90,17,85,19+sin(t*4))
    pine(a,3,26,24)
    pine(a,12,26,16)
    a.line(W,1,6,4,3,7,9)
    a.line(W,9,14,12,10,14,14)


def fire(im,a,t):
    # A white blaze behind the black truck keeps the wagon legible.
    a.poly(W,4,26,27,20,41,21,68,19,109,23,125,27,101,28,82,26,34,27)
    for i in range(10):
        x=16+10*i
        h=(22-abs(i-4.5)*1.8)*(1+.22*sin(9*t+4*i))
        j=3*sin(t*6+i*2)
        a.poly(W,x-6,24,x-5,24-h*.34,x-1,24-h*.53,x-3,24-h*.77,
               x+2+j,24-h,x+1+j,24-h*.8,x+5+j,24-h*.66,
               x+7,24-h*.43,x+6,24-h*.31,x+11,24)
        a.poly(B,x-2,24,x-2,24-h*.25,x+1,24-h*.43,x+j,24-h*.62,
               x+4,24-h*.39,x+3,24-h*.26,x+6,24)
    for i in range(17):
        k=(i*.58+3*t/tau)%1
        x=16+i*5+k*20+2*cos(t*5+i)
        a.line(W,x,19-k*27,x+1,18-k*27)
    wagon(im,65,27,.55,1.13,t,False)
    a.poly(B,0,27,46,26,91,27,128,26,128,34,0,34)
    a.line(W,32,29,45,29,55,30)
    a.line(W,68,28,90,28,97,29)
    pine(a,117,28,26)
    pine(a,9,31,39)


def berries(im,a,t):
    # The cane bends under the weight of the fruit.
    a.line(W,-1,22,19,16,36,9,56,7,74,0,81,-1,width=2)
    a.line(W,30,12,34,4,32,0)
    a.poly(W,26,13,22,8,15,4,-2,5,7,10,10,14,13,12,17,14)
    a.line(B,5,6,15,8,20,11)
    a.poly(W,23,16,13,21,10,27,0,32,12,32,17,30,19,26,19,29,22,26)
    a.line(B,7,29,20,21)
    a.poly(W,73,2,85,0,97,1,108,7,96,7,98,10,86,10,81,7)
    a.line(B,78,3,94,5)
    for x,y,r in ((34,20,4),(42,24,6),(47,15,5),(55,20,6),(61,12,5),(67,20,6)):
        v=sin(2*t+x*.1)
        a.line(W,x-4,9,x,y+v)
        a.dot(W,x,y+v,r+1)
        a.dot(B,x,y+v,r)
        a.line(W,x-r+2,y-1+v,x-1,y-r+2+v)
        if cos(t*2+x*.2)>.8:
            a.line(W,x-3,y-3+v,x+1,y-3+v)
            a.line(W,x-1,y-5+v,x-1,y-1+v)
    # A hand approaches, thumb beneath the twig.
    b=Ink(im,6*cos(t),1.2*sin(t))
    b.poly(W,139,11,122,13,110,11,87,12,83,14,83,16,88,17,105,16,
           100,21,93,24,86,24,81,27,83,30,96,30,106,28,120,23,139,26)
    b.poly(B,139,15,117,15,111,17,108,22,91,28,101,27,118,22,139,24)
    b.line(B,85,15,90,15)
    b.line(B,84,28,88,27)
    b.line(W,110,20,101,24,92,26)
    b.line(W,110,22,103,26,96,28)
    b.line(W,118,12,117,19,120,24)


def stuck(im,a,t):
    light(a,t,63,15,22,False)
    # A switchback snakes between high walls of granite.
    a.poly(B,-1,0,12,1,34,6,47,12,70,14,84,11,100,2,
           128,0,128,32,-1,32)
    a.poly(W,54,14,75,14,69,15,73,16,85,18,58,23,47,25,
           89,32,55,32,36,26,49,21,75,18,65,15)
    a.poly(W,4,3,24,5,39,12,29,10,31,12,20,10,24,15,12,9)
    a.poly(W,127,2,110,7,95,12,101,12,94,19,105,14,115,12,111,11)
    for x,y,h in ((34,11,8),(40,13,12),(44,13,8),(96,11,10),(90,13,7)):
        pine(a,x,y,h)
    # Three slides have swallowed the trail. Little stones still fall.
    def boulder(x,y,s):
        b=Ink(im,x,y,s)
        b.poly(B,-12,0,-9,-6,-2,-10,5,-9,11,-4,12,0,edge=W)
        b.poly(W,-9,-1,-8,-5,-2,-9,4,-8,-3,-6,-2,-5)
    for j in range(5):
        u=(j*.163+2*t/tau)%1
        x=100-29*u
        y=7+16*u-5*abs(sin(3*pi*u))*(1-u)
        boulder(x,y,.16+.08*u)
    boulder(64,21,.96)
    boulder(76,24,.82)
    boulder(57,25,.73)
    # A split trunk swept down with the rocks.
    a.poly(B,18,14,22,16,28,16,28,18,47,23,53,25,51,28,38,25,
           23,20,18,20,20,18,16,17,edge=W)
    a.line(W,29,20,41,24,48,25)
    a.line(W,32,18,34,16,34,13)
    a.poly(W,85,29,92,22,101,20,103,22,94,23)
    a.line(W,104,18,117,14,124,14)
    a.line(W,8,25,26,23,32,26)


def grave(im,a,t):
    light(a,t,43,15,24,False)
    peaks(a,112,22,.53)
    peaks(a,4,21,.52)
    a.poly(B,0,26,19,25,27,22,42,21,49,23,59,25,79,26,
           94,24,116,25,128,23,128,34,0,34)
    # A tied scarf moves in the same breeze as the grass.
    a.poly(B,30,26,34,1,39,1,36,25)
    a.poly(B,22,6,49,9,48,13,21,11)
    a.line(W,34,2,35,2,34,6)
    a.line(W,22,8,26,8,45,10)
    a.line(W,34,14,33,20)
    a.line(W,43,12,45,13)
    v=1.4*sin(4*t)
    a.poly(B,44,12,50,14,56,13+v,68,15-v,62,17-v,65,19-v,56,16+v,50,17,44,15)
    a.line(W,25,25,36,23,47,25)
    for i in range(4):
        x=80+i*9
        a.line(B,x,27,x+2+sin(t*4+i),20-i)
    for i in range(3):
        x=(149-150*t/tau+7*i)%150-10
        y=5+abs(i-1)*3
        w=1.5*sin(t*6+i)
        if not 28<x<40:
            a.line(B if 21<x<66 else W,x-3,y-w,x-1,y-1,x,y,x+1,y-1,x+3,y-w)


def twister(im,a,t):
    a.poly(W,0,8,15,7,33,6,49,7,73,6,91,8,127,6,128,32,0,32)
    a.poly(W,4,3,63,1,108,3,72,3,47,4)
    a.poly(B,0,24,24,23,35,24,65,23,90,26,128,24,128,32,0,32)
    # A helical funnel, narrow at its point of contact.
    def center(j):
        return 79-11*j+2*sin(2*t-5*j)
    def radius(j):
        return 23*(1-j)**2+3+1.3*cos(t*4-11*j)
    def edge(j,sign):
        return center(j)+sign*radius(j),6+18*j
    rows=[i/18 for i in range(19)]
    a.poly(B,*sum((list(edge(j,s)) for s,seq in [(-1,rows),(1,rows[::-1])]
                   for j in seq),[]))
    for i in range(5):
        u=(i/5+2*t/tau)%1
        x,y=edge(u,-1)
        a.line(W,x,y+1,x+radius(u)*.96,y)
    a.poly(B,44,25,49,23,57,22,62,20,67,22,73,20,82,22,89,25)
    for i in range(8):
        u=5*t+i*2.71
        x=center(i/8)+(radius(i/8)+7)*cos(u)
        y=8+i*1.92+sin(u)
        a.line(B,x,y,x+3*sin(u),y-cos(u))
    # A fragile cabin in the path.
    a.poly(B,8,25,8,19,16,14,30,14,35,19,33,19,33,26)
    a.line(W,10,19,16,15,21,19,31,19)
    a.line(W,14,24,14,21,16,21,16,24)
    a.line(W,25,21,27,21)
    a.line(W,34,12,7,12)
    a.line(B,0,11,19,11)
    a.line(B,99,15,127,14)
    a.line(W,67,27,92,27)
    a.line(W,54,29,72,29)
    pine(a,125,28,19)


def water(im,a,t):
    # The eye sees a bleached skull on the shore and a full dipper.
    a.poly(W,0,19,19,16,39,17,51,19,67,20,86,18,99,18,120,14,128,14,
           128,22,98,23,79,22,62,25,39,24,22,21,0,23)
    for i in range(12):
        x=(i*47-144*t/tau)%144-15
        y=24+i*5%8
        a.line(W,x,y,x+4+i%8,y)
    a.poly(B,8,17,23,14,40,14,54,19,45,22,33,25,24,25,16,20)
    a.poly(W,18,10,9,9,4,5,3,1,6,4,12,6,21,6,
           25,4,37,4,41,6,49,6,55,4,58,1,57,5,52,9,43,10,38,15,36,24,24,24,22,15)
    a.poly(B,18,10,22,8,26,9,28,13,25,15,21,14)
    a.poly(B,42,10,38,8,34,9,32,13,35,15,39,14)
    a.poly(B,27,23,29,16,30,20,32,15,34,23)
    a.line(B,29,4,31,6,30,9)
    a.line(B,10,19,22,19)
    a.line(B,0,21,8,21)
    a.line(B,28,22,33,22)
    u=sin(2*t)
    b=Ink(im,0,u)
    b.line(W,95,10,126,-2,width=4)
    b.line(B,99,10,126,-1)
    b.poly(B,72,9,97,9,95,20,90,22,78,22,74,20,edge=W)
    b.dot(W,84,9,13,3)
    b.dot(B,84,9,11,2)
    b.line(W,78,15,79,19,82,20)
    b.line(W,92,14,91,17)
    b.line(W,79,9,87,9)
    for i in range(3):
        v=(i/3+2*t/tau)%1
        b.dot(W,82+i*3,9-v*8,1)
    a.line(B,61,21,80,21)
    a.line(B,89,22,113,21)


def whiteout(im,a,t):
    a.poly(W,0,5,17,8,41,-2,65,-3,98,6,128,6,128,32,0,32)
    for x,h in ((0,23),(9,17),(15,12),(95,13),(103,18),(114,25),(125,18)):
        pine(a,x,23,h)
    a.poly(B,0,26,27,29,55,26,90,29,127,25,128,33,0,33)
    # The traveller leans into the wind and braces a hand on the hat.
    b=Ink(im,26,3)
    b.poly(B,-7,29,-1,20,14,14,22,13,23,9,29,4,36,5,38,7,40,7,39,10,
           37,11,38,13,34,14,34,18,40,20,44,17,42,11,46,10,49,19,46,24,
           40,27,35,26,37,31)
    b.poly(B,12,7,23,6,26,-1,31,0,37,-1,38,6,48,7,44,10,33,10,18,11)
    b.line(W,25,5,36,5)
    b.line(W,19,9,39,9,44,8)
    b.line(W,31,12,35,11,36,13)
    b.line(W,21,14,30,16,34,14)
    b.line(W,29,20,38,24,43,22)
    b.line(W,4,21,16,18,19,20)
    b.poly(B,25,16,16,15,4,12+sin(6*t),-8,14-sin(6*t),-20,10,-9,16,
           2,15+sin(6*t),17,18)
    for i in range(24):
        u=((i*73-t/tau*(144*(1+i%3)))%144)-14
        v=round(i*37%33)
        a.line(W if u<58 or v>26 else B,u,v,u+4+i%6,v-1)


def neighbor(im,a,t):
    # Two hands and a loaf, a few inches apart.
    gap=5*cos(t)
    b=Ink(im,-gap,0)
    b.poly(W,-6,4,24,6,37,5,50,7,54,9,49,12,36,10,49,16,66,17,
           72,19,70,22,50,23,39,21,23,15,-6,17)
    b.poly(B,0,7,28,8,20,10,31,11,24,12,40,18,51,20,67,20,
           55,22,51,22,36,20,21,14,0,15)
    b.line(B,35,7,46,8,50,9)
    b.line(B,20,6,18,13)
    # Split crust and knife marks.
    b.poly(W,40,13,41,9,45,5,54,3,65,3,72,6,77,11,77,15,73,17,46,17)
    b.poly(B,44,14,49,13,57,14,72,12,76,10,74,15,47,16)
    for i in range(3):
        u=50+i*7
        b.poly(B,u,5,u+4,6,u+5,10,u+3,8)
    b=Ink(im,gap,0)
    b.poly(W,136,17,114,18,105,21,91,23,79,22,69,23,64,25,67,28,
           83,31,99,30,110,27,132,28)
    b.poly(W,111,20,102,15,93,13,89,14,91,17,98,19,100,23,107,23)
    b.poly(B,132,20,112,21,101,25,88,25,100,27,86,29,68,27,
           78,30,99,29,110,26,132,26)
    b.line(B,110,23,111,27)
    b.line(B,73,24,82,25)
    b.line(B,93,15,97,16)
    for i in range(3):
        k=(2*t/tau+i*.31)%1
        if k<.82:
            a.dot(W,70-gap+i*3,17+k*8)


SCENES=(ill,broken,theft,lost,fire,berries,stuck,grave,twister,water,whiteout,neighbor)


def incident(id,phase):
    """Return a single two-level PIL L frame in Trouble enumeration order."""
    im=Image.new("L",(128,32),B)
    SCENES[id](im,Ink(im),(phase%FRAMES)*tau/FRAMES)
    return im


if __name__=="__main__":
    out=Path(__file__).resolve().parents[1]/'build'
    out.mkdir(exist_ok=True)
    grid=Image.new('L',(2*132+4,6*36+4),95)
    for i in range(len(SCENES)):
        for n in range(FRAMES):
            shot=incident(i,n)
            assert {v for _,v in shot.getcolors()}=={B,W}
            if n==24:
                grid.paste(shot,(4+i%2*132,4+i//2*36))
    grid.resize((grid.width*6,grid.height*6),0).save(out/'incidents.png')

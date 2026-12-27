"""Eighteen marginal illustrations, one for each camp conversation in tales.TALES.

Like the short films, these are drawn at panel resolution. Compose in black
with little pools of reflected light, never a halftone screen.
"""
from math import sin, cos, pi
from PIL import Image
from cinema import Ink, W, B, sky, peaks, pine, birds, team, ox, face


def clock(im,a):
    # A mantel clock and the winding key, left on the sill.
    a.poly(W,1,1,73,1,73,25,1,25)
    peaks(a,8,19,.51)
    pine(a,15,23,14)
    pine(a,6,23,23)
    birds(a,0,24,4,2,B)
    ox(im,41,23,.62,2.2)
    a.line(B,43,6,51,6)
    a.line(B,1,22,16,21,27,23,58,23)
    a.line(W,0,27,80,27)
    a.line(W,0,29,14,29)
    a.poly(B,61,31,63,26,65,25,68,10,73,8,91,8,108,13,109,25,113,28,114,31)
    a.line(W,64,26,69,24,71,14,75,9)
    a.line(W,99,7,105,11,107,25,111,27)
    a.line(W,68,28,108,28)
    a.dot(B,88,13,14,edge=W)
    a.dot(W,88,13,11)
    for i in range(12):
        q=i*pi/6
        a.line(B,88+cos(q)*10,13+sin(q)*10,88+cos(q)*8.7,13+sin(q)*8.7)
    a.line(B,83,10,88,13,95,8,width=2)
    a.dot(B,88,13,1)
    a.dot(B,119,10,4,edge=W)
    a.dot(B,119,10,2,edge=W)
    a.line(W,119,14,119,26,width=2)
    a.line(W,116,22,119,22)
    a.line(W,116,25,119,25)


def sticks(im,a):
    # Two ripples pass under a bell and a flat-bottomed ferry.
    a.dot(W,85,10,17)
    a.poly(W,0,11,127,10,127,24,0,24)
    a.line(B,64,6,77,6)
    a.line(B,91,3,117,3)
    for i in range(6):
        pine(a,125-5*i,13,15-i*2)
    a.poly(B,59,12,102,12,98,15,64,15)
    a.poly(B,72,11,74,4,76,3,79,5,78,11)
    a.dot(B,76,2,2)
    a.line(B,70,8,80,5)
    a.line(B,89,2,77,7,67,15)
    a.poly(B,0,0,6,0,6,16,16,19,0,19)
    a.line(B,0,2,30,2,width=3)
    a.line(W,14,11,23,11)
    a.line(W,9,4,12,4)
    a.line(W,2,1,30,1)
    a.poly(B,11,14,14,10,15,5,17,3,21,4,24,6,25,11,28,14)
    a.line(W,17,6,16,11,14,13)
    a.line(W,18,4,22,5,24,9)
    a.line(W,14,13,24,13)
    a.dot(B,19,14,2)
    for x,y,w in ((4,21,19),(33,13,14),(89,16,24),(65,17,15),(30,16,8),(100,21,25)):
        a.line(B,x,y,x+w,y)
    a.poly(B,22,23,44,20,50,17,49,20,79,19,65,21,69,22,29,24)
    a.line(W,10,27,26,27,50,25)
    a.line(W,76,26,91,24,113,25)
    a.line(W,57,30,71,28,94,28)
    a.line(W,84,22,96,20)


def mud(im,a):
    a.poly(W,0,0,127,0,127,23,0,23)
    # Half a wheel above the mud.
    a.dot(B,96,16,26)
    a.dot(W,96,16,24)
    a.dot(B,96,16,23)
    a.dot(W,96,16,19)
    for i in range(6):
        q=i*pi/6+.22
        a.line(B,96-20*cos(q),16-20*sin(q),96+20*cos(q),16+20*sin(q),width=2)
    a.dot(B,96,16,7)
    a.dot(W,96,16,4)
    a.dot(B,96,16,2)
    a.poly(B,0,19,12,20,35,20,55,17,73,20,90,19,108,17,127,20,127,28,0,28)
    a.poly(B,12,0,39,0,38,6,44,10,49,12,58,13,61,19,23,24,14,21,13,13,15,9,11,7)
    a.line(W,17,7,26,5,36,4)
    a.line(W,16,8,21,11,34,10,40,8)
    a.line(W,39,9,44,13,54,14)
    a.line(W,8,19,23,18,30,20,48,19,52,18)
    a.line(W,30,23,52,21,62,24,69,24)
    a.line(W,3,23,17,22,23,23)
    a.line(W,76,21,108,21)
    a.line(W,95,24,116,23,121,24)
    a.line(W,41,27,50,26)
    a.poly(B,49,23,62,15,65,10,65,17,72,14,68,23)
    a.dot(B,61,7,1)
    a.dot(B,69,10)
    a.dot(B,54,8,1)
    a.line(W,61,20,64,16)


def flour(im,a):
    # A cup of weak tea and a stencilled flour sack on the store counter.
    a.poly(W,0,27,21,25,47,28,83,26,112,24,127,25,127,27,98,29,0,30)
    a.poly(B,7,13,33,13,32,26,11,26,8,23,edge=W)
    a.dot(B,20,13,13,3,W)
    a.line(W,9,17,2,16,2,21,9,23)
    a.line(W,29,18,28,23,23,24)
    a.line(W,14,9,16,6,14,4,13,3,15,0)
    a.line(W,22,7,20,5,23,1)
    a.poly(W,41,26,44,13,50,9,54,7,48,2,62,3,67,1,77,2,73,6,80,9,87,12,
           92,23,89,27,76,28,56,27)
    a.line(B,50,5,62,7,75,6)
    a.poly(B,46,16,49,11,58,8,50,13)
    a.line(B,71,8,78,11,83,16)
    a.line(B,49,24,57,25,78,24)
    # A stencil drawn in the same five-pixel cap height as the journal.
    b=Ink(im,51,15)
    b.line(B,0,5,0,0,4,0)
    b.line(B,1,2,3,2)
    b.line(B,6,0,6,5,9,5)
    b.poly(W,11,0,15,0,15,5,11,5,edge=B)
    b.line(B,17,0,17,4,18,5,20,5,21,4,21,0)
    b.line(B,24,5,24,0,27,0,28,1,27,2,24,2)
    b.line(B,25,2,28,5)
    # Loose grain beside the bag.
    for x,y in ((95,23),(99,25),(107,22),(112,21),(119,23),(101,21)):
        a.line(W,x,y,x+2,y-1)


def spire(im,a):
    # Looking past a traveler's shoulder.
    sky(a,3,25,98,22)
    a.dot(W,98,14,19)
    a.poly(B,59,29,68,24,79,22,86,16,91,14,94,9,96,2,98,4,
           99,12,104,18,111,22,117,24,127,25,127,31,54,31)
    a.poly(W,81,24,92,15,97,6,95,15,90,17)
    a.line(W,90,23,97,15)
    a.line(W,98,17,105,22)
    birds(a,0,55,3,2)
    a.dot(W,43,19,17)
    face(im,.15,-4,-13,.72)
    a.poly(B,0,5,8,6,16,7,16,13,8,18,4,28,0,30)


def forge(im,a):
    a.poly(W,5,14,51,14,52,16,72,16,64,20,52,21,43,21,39,24,43,27,51,28,51,30,
           5,30,5,28,15,25,16,22,6,20)
    a.poly(B,8,17,46,17,44,19,37,20,34,24,37,27,26,26,27,22,21,20,8,19)
    a.line(B,11,28,25,28)
    a.line(B,35,28,44,28)
    a.line(B,52,19,61,18)
    a.line(W,36,13,82,12,103,9,width=2)
    a.poly(W,45,0,53,1,64,3,63,11,58,11,57,8,44,5)
    a.poly(B,48,2,57,3,60,7,46,4)
    a.line(W,62,5,90,1,width=3)
    a.line(B,65,5,83,2)
    # Pinwheel of sparks at the ringing edge.
    for x,y,dx,dy in ((45,11,-21,-9),(40,12,-24,-4),(34,12,-10,-1),(73,10,8,-4),
                       (64,16,12,9),(72,16,12,4),(58,18,8,10)):
        a.line(W,x,y,x+dx,y+dy)
        a.dot(W,x+1.2*dx,y+1.2*dy)
    a.poly(W,106,0,100,8,103,14,110,10,112,16,120,12,124,4,128,4,128,0)
    a.line(B,104,8,106,4)
    a.line(B,110,8,112,4)
    a.line(B,115,12,118,6)
    a.line(B,118,11,122,6)
    a.line(W,96,5,100,1)
    a.line(W,103,13,108,17,113,16,115,20,124,14)
    a.line(W,88,15,97,10)
    a.line(W,123,12,121,19,112,26)


def junior(im,a):
    # A second S, scored out with a pocket knife.
    b=Ink(im,14,4)
    b.line(W,2,2,9,2,7,13,3,14,0,12)
    b.line(W,11,14,16,2,18,2,20,14)
    b.line(W,13,10,19,10)
    b.line(W,23,14,25,2,29,10,34,2,34,14)
    b.line(W,46,2,39,3,38,14,46,13)
    b.line(W,39,8,44,7)
    for x in (49,60):
        b.line(W,x+8,3,x+5,1,x,4,x,6,x+6,8,x+7,11,x+4,14,x,13)
    b.line(W,60,16,69,0,width=2)
    b.line(W,59,0,69,16)
    a.line(W,0,22,26,23,35,22)
    a.line(W,0,25,12,25)
    a.line(W,0,4,4,2,10,1)
    a.line(W,102,0,98,5,100,8,93,12,95,19)
    a.line(W,94,11,90,8)
    # Blade and brass pins of the handle.
    a.poly(W,38,29,49,24,78,22,84,24,79,27,59,29)
    a.line(B,47,27,75,25)
    a.poly(W,81,24,89,21,120,18,125,22,123,25,115,26,92,25,82,27)
    a.line(B,83,25,90,23,117,20,121,21)
    a.dot(B,90,24,1)
    a.dot(B,117,23,1)


def fork(im,a):
    sky(a,2,26,30,23)
    peaks(a,16,27,.81)
    peaks(a,119,27,.9)
    a.poly(W,0,26,127,25,127,29,0,29)
    a.poly(B,0,29,33,24,54,32,69,32,96,24,127,28,127,32,0,32)
    pine(a,6,31,20)
    pine(a,124,31,24)
    a.poly(B,20,8,29,1,88,1,88,13,96,13,106,20,97,26,34,26,34,13,27,13)
    a.poly(B,57,0,67,0,67,31,57,31)
    a.line(W,59,0,59,29)
    a.poly(B,22,8,30,2,87,2,87,12,30,12,edge=W)
    a.poly(B,36,14,95,14,103,20,95,25,36,25,edge=W)
    # Hand-lettered road signs.
    b=Ink(im,38,5)
    b.line(W,0,5,0,0,5,0)
    b.line(W,0,2,3,2)
    b.poly(B,8,0,12,0,12,5,8,5,edge=W)
    b.line(W,15,5,15,0,18,0,19,1,18,2,15,2)
    b.line(W,16,2,19,5)
    b.line(W,22,0,26,0)
    b.line(W,24,0,24,5)
    b=Ink(im,54,17)
    b.line(W,0,5,0,0,3,0,4,1,3,2,0,2)
    b.line(W,1,2,4,5)
    b.line(W,7,0,7,5)
    b.line(W,10,0,10,2,12,5,14,2,14,0)
    b.line(W,21,0,17,0,17,5,21,5)
    b.line(W,17,2,19,2)
    b.line(W,24,5,24,0,27,0,28,1,27,2,24,2)
    b.line(W,25,2,28,5)
    a.dot(W,30,7,1)
    a.dot(W,92,19,1)
    a.line(W,70,5,83,5)
    a.line(W,76,7,80,7)
    a.line(W,23,7,30,2)
    a.line(W,23,8,29,12)
    a.line(W,96,15,103,20,96,25)
    a.line(W,39,19,48,19)
    a.line(W,40,22,44,22)


def foam(im,a):
    # A green leaf carried over the wave crest.
    a.poly(W,0,13,9,16,22,16,42,13,50,12,68,16,84,14,96,7,114,4,127,9,
           127,17,117,15,103,16,84,22,65,22,43,18,20,23,0,18)
    a.poly(B,96,15,116,6,127,11,127,25,106,23,100,19)
    a.poly(W,0,6,10,4,21,6,30,13,45,14,57,18,24,17,11,11)
    a.poly(B,2,7,7,6,16,8,29,16,15,13)
    a.poly(W,31,8,33,4,39,3,49,4,58,11,66,14,58,14,47,8,40,7,35,11)
    for i in range(8):
        a.dot(W,13+i*4,6+i*.9,1+i%3)
    a.line(B,15,6,24,11,38,14)
    a.line(W,7,21,17,24,40,22)
    a.line(W,2,29,14,28,24,30)
    a.line(W,35,29,46,25,64,28,75,26,85,30)
    a.line(W,92,23,103,25,119,22,127,25)
    a.line(W,111,28,122,27,127,28)
    # Folds of a maple leaf just above the river.
    a.poly(B,55,0,99,0,96,10,85,15,65,14,57,11)
    a.poly(W,58,3,65,4,70,2,83,3,89,7,82,11,73,11,65,9)
    a.line(B,65,5,79,7,87,7)
    a.line(B,71,5,76,9)
    a.line(B,74,6,79,4)
    a.line(W,89,7,95,5)
    a.line(W,103,9,111,6)
    for x,y in ((2,2),(20,1),(26,4),(49,1),(53,3),(58,7),(100,4),(115,2)):
        a.dot(W,x,y)


def loaf(im,a):
    # A hot round loaf. One sock has not quite fallen off the counter.
    a.poly(W,0,26,21,23,80,22,127,25,127,29,82,27,55,30,0,28)
    a.dot(B,39,23,32,6,W)
    a.poly(W,10,21,12,14,19,9,30,7,48,7,57,10,64,16,64,21,55,23,18,23)
    for x in (20,33,46):
        a.poly(B,x,17,x+2,11,x+6,7,x+10,7,x+5,10)
    a.line(B,15,19,24,21,46,21,56,20)
    a.dot(B,48,17)
    a.line(B,54,14,56,15)
    a.line(W,23,5,20,3,24,0)
    a.line(W,36,5,33,2,35,0)
    a.line(W,49,5,46,3,49,0)
    sock=(0,0,15,0,15,10,23,14,34,14,38,17,39,21,35,24,20,24,
          12,20,3,20,-1,17)
    b=Ink(im,74,1)
    b.poly(W,*sock)
    b.line(B,0,4,15,4)
    for i in range(1,15,3):
        b.line(B,i,0,i,2)
    b.poly(B,1,13,4,14,8,19,3,19,1,18)
    b.poly(B,34,15,37,18,38,21,35,23,31,23,31,18)
    b.line(B,13,13,18,16,25,18)
    b.line(B,12,18,21,22,29,22)
    b.line(B,1,7,14,7)
    b.line(B,1,9,14,9)


def bubbles(im,a):
    # Biscuits on a tin plate beside clouds of steam.
    a.dot(B,74,24,37,6,W)
    a.dot(B,74,24,32,4,W)
    for x,y in ((58,20),(85,19),(70,23)):
        a.poly(W,x-11,y-2,x+11,y-2,x+10,y+2,x-9,y+2)
        a.dot(W,x,y-2,11,4,B)
        a.line(B,x-7,y-2,x-3,y-4)
        a.line(B,x-3,y+1,x+6,y)
        a.dot(B,x+3,y-3)
        a.dot(B,x+6,y-2)
    a.line(W,54,12,52,9,54,6,58,5,59,2,57,0)
    a.line(W,68,14,64,10,66,7,71,5,70,2)
    a.line(W,78,9,82,6,81,4,77,2)
    for x,y,r in ((6,24,3),(17,16,5),(27,26,6),(35,13,3),(14,4,2),(24,6,1),
                  (1,15,1),(6,10,2),(111,8,5),(117,16,2),(124,23,6),(113,29,2)):
        a.dot(B,x,y,r,edge=W)
        if r>=4:a.line(W,x-2,y-1,x,y-3)
    a.line(W,0,28,9,29,22,28)
    a.line(W,0,30,21,30)
    a.line(W,105,27,113,25,119,25)


def coat(im,a):
    sky(a,0,24,53,15)
    peaks(a,48,25,.59)
    pine(a,39,28,17)
    pine(a,71,31,14)
    a.poly(B,0,0,34,0,35,32,0,32)
    a.poly(B,75,0,127,0,127,32,75,32)
    a.line(W,0,4,32,4)
    a.line(W,87,5,126,5)
    a.line(W,108,3,108,8,112,9,113,6)
    a.line(W,114,15,127,15)
    # Two coats hung on door pegs.
    for x,y,s in ((5,2,.9),(79,1,1.18)):
        b=Ink(im,x,y,s)
        b.poly(B,13,7,13,4,17,4,18,6,26,9,32,22,26,24,22,17,24,29,8,29,
               9,17,4,24,0,21,6,10,edge=W)
        b.poly(W,12,6,16,13,20,7,23,10,18,14,15,17,12,12,10,8)
        b.line(W,16,14,16,28)
        for j in (17,20,23): b.dot(W,18,j)
        b.line(W,14,1,14,3,16,4,17,2)
        b.line(W,1,20,5,22)
        b.line(W,27,21,30,20)


def loom(im,a):
    # The far river and moonlight pass through the weaver's shed.
    a.dot(W,87,9,8)
    a.dot(B,83,6,7)
    for x,y in ((52,5),(60,10),(68,2),(103,5),(113,9),(100,2)):
        a.dot(W,x,y)
    a.line(W,52,16,72,15,89,16,122,14)
    a.poly(W,74,17,104,16,80,19,73,21,89,23,103,24,112,26,
           108,29,99,31,67,31,87,28,93,26,83,25,67,23,62,21)
    a.line(W,106,20,127,19)
    a.line(W,114,25,126,26)
    a.line(W,41,28,65,28)
    a.line(W,54,25,63,25)
    pine(a,126,26,22,W)
    pine(a,119,25,17,W)
    a.poly(B,0,0,32,0,51,26,54,31,0,31)
    for x in range(-17,32,5):
        a.line(W,x,0,x+16,22)
    a.poly(B,0,3,36,3,37,7,0,7,edge=W)
    a.poly(B,0,21,46,21,53,26,0,26,edge=W)
    # Winding of the shuttle.
    a.poly(B,11,17,18,12,37,11,50,14,40,17,21,19,edge=W)
    for x in range(23,36,3):
        a.line(W,x,13,x,16)
    a.line(W,50,14,56,13,62,15)
    a.line(W,3,29,40,29)


def geese(im,a):
    a.dot(W,41,28,42)
    a.poly(W,0,23,127,25,127,31,0,31)
    a.line(B,2,6,15,6)
    a.line(B,8,8,22,8)
    peaks(a,105,34,.83)
    a.poly(B,0,30,10,26,32,29,52,28,81,31,81,32,0,32)
    # The lead bird's neck, chin strap, wing bars and primaries.
    a.poly(B,7,17,11,14,15,14,19,16,29,16,35,13,44,12,56,14,67,13,
           61,16,66,19,54,18,49,20,38,21,30,19,21,19,16,18,11,18)
    a.poly(B,29,16,39,7,63,1,58,4,68,2,61,6,68,6,56,10,61,10,
           47,14,44,17)
    a.poly(B,31,18,43,25,60,28,53,24,59,25,47,18)
    a.line(W,12,17,15,17,14,15)
    a.line(W,35,14,43,10,53,8)
    a.line(W,41,14,53,12)
    a.line(W,39,19,47,18,53,16)
    for x,y,k in ((84,8,1),(103,5,-1),(118,11,1)):
        a.line(W,x-6,y,x+4,y,x+7,y+1)
        a.line(W,x-2,y,x+1,y-3*k,x+7,y-4*k)


def prints(im,a):
    a.poly(W,0,0,127,0,127,31,0,31)
    a.poly(B,0,0,17,0,11,5,16,10,4,13,0,13)
    a.poly(B,127,20,121,19,111,26,106,25,92,30,88,31,127,31)
    a.line(B,7,24,29,25,42,30)
    a.line(B,82,3,104,4,117,7)
    # Fresh impression, followed by two filling in with snow.
    for x,y,s in ((15,10,1.05),(52,3,.72),(85,12,.60)):
        b=Ink(im,x,y,s)
        b.poly(B,1,15,6,18,12,17,14,12,3,9)
        b.poly(B,6,7,17,10,25,8,31,2,32,-2,28,-5,20,-5,14,-2)
        b.line(B,0,15,-1,16,4,20,10,19)
        b.line(B,26,-7,20,-7,14,-4)
        b.line(W,10,6,16,8,21,7)
        b.poly(W,22,-4,25,-3,23,0,19,-1,15,0)
        b.dot(W,8,13,1)
    for i in range(23):
        x=(i*47)%131
        y=(i*11)%33
        a.dot(B,x,y,1 if i%7==3 else 0)
    # A crisp snow crystal in the corner.
    for x,y in ((69,23),(116,8)):
        a.line(B,x-5,y,x+5,y)
        a.line(B,x,y-5,x,y+5)
        a.line(B,x-3,y-3,x+3,y+3)
        a.line(B,x+3,y-3,x-3,y+3)
        a.dot(W,x,y)


def berries(im,a):
    # Armature of the cane, two serrated leaves and their veins.
    a.poly(W,0,0,127,0,127,31,0,31)
    a.poly(B,0,0,19,1,27,4,55,3,52,0,61,4,80,8,105,8,127,0,127,3,107,10,
           112,13,103,11,81,11,66,8,72,14,68,13,60,7,48,6,36,10,30,5,16,4,0,3)
    a.poly(B,3,7,15,7,20,9,22,7,29,11,30,9,36,14,38,13,41,22,
           36,23,33,27,32,25,23,28,24,25,17,25,18,23,10,21,13,19)
    a.line(W,9,11,22,15,36,20)
    a.line(W,20,15,17,10)
    a.line(W,27,17,23,12)
    a.line(W,28,18,21,22)
    a.poly(B,89,17,97,13,103,14,105,12,112,13,121,10,119,15,123,14,
           117,21,112,22,114,24,102,26,103,28,96,27,92,23)
    a.line(W,95,21,106,19,116,15)
    a.line(W,101,20,105,16)
    a.line(W,105,20,111,21)
    for xx,yy,s in ((47,9,.8),(73,9,.76),(59,10,1.1)):
        b=Ink(im,xx,yy,s)
        b.poly(B,0,-2,11,0,15,8,7,16,0,16,-4,5)
        for x,y in ((1,0),(8,0),(13,4),(-2,5),(5,5),(10,9),(0,11),(6,15)):
            b.dot(B,x,y,4)
            b.line(W,x-2,y-1,x,y-2)
    a.line(B,0,20,5,23,8,30)
    a.line(B,120,31,126,22)


def toll(im,a):
    # A silver dollar held beside the landing.
    sky(a,2,16,93,18)
    peaks(a,124,17,.6)
    a.poly(W,0,16,128,16,128,31,0,31)
    a.poly(B,66,18,93,14,127,14,127,31,114,31,109,22,66,20)
    for i in range(4):
        x=72+13*i
        h=9 if i%2 else 6
        a.line(B,x,h,x,23,width=3)
        a.line(W,x-1,17,x-1,21)
        a.line(W,x+5,19,x+9,17)
    a.line(B,51,24,75,24)
    a.line(B,68,28,88,28)
    a.line(B,92,26,107,26)
    a.line(B,59,21,62,21)
    a.dot(W,40,15,14)
    a.dot(B,40,15,12)
    a.dot(W,40,15,10)
    a.poly(B,34,19,37,17,37,14,35,13,37,9,40,8,44,9,45,12,48,14,
           46,15,46,18,42,18,42,20,46,22,36,22)
    a.line(W,37,11,40,10,43,10)
    a.dot(W,43,13)
    a.poly(B,0,9,13,7,21,10,30,18,40,19,42,22,37,26,53,25,61,28,59,31,0,31)
    a.line(W,0,11,13,9,23,15,27,19,36,20,39,22,34,24,27,23)
    a.line(W,34,27,50,27,54,29)
    a.line(W,13,19,18,20,26,27)


def child(im,a):
    # A small face peeks out from under the drawstring of the canvas.
    sky(a,1,19,15,13)
    peaks(a,8,22,.44)
    pine(a,2,26,18)
    a.poly(B,0,23,15,20,37,23,43,31,0,31)
    a.line(W,0,26,19,25)
    a.line(W,7,29,17,29)
    a.poly(W,26,25,29,13,39,4,43,1,47,0,103,0,112,4,119,13,123,25,118,31,31,31)
    a.poly(B,39,26,44,12,50,7,62,3,88,3,100,9,108,25,105,31,40,31)
    a.line(B,31,25,35,16,42,10,47,2)
    a.line(B,39,24,38,17,41,12)
    a.line(B,101,1,112,11,114,21)
    a.line(B,107,13,112,25)
    a.line(B,33,24,42,21)
    a.line(B,121,23,108,18)
    a.line(W,44,19,48,13,52,11)
    a.line(W,97,11,101,16,102,21)
    # Curls and a narrow bonnet brim.
    a.poly(W,59,15,62,9,68,6,77,6,84,10,87,15,83,21,60,21)
    a.poly(B,61,14,65,9,74,7,81,10,85,15,82,18,58,19)
    a.poly(W,64,15,67,11,70,13,74,10,78,13,81,14,81,20,78,23,67,23,64,20)
    a.line(B,67,16,68,16,68,18)
    a.line(B,76,16,77,16,77,18)
    a.line(B,71,21,74,21)
    a.poly(B,26,25,123,25,123,31,26,31)
    a.line(W,31,26,117,26)
    a.line(W,38,30,84,30)
    for x in (55,85):
        a.dot(W,x,25,4,3,B)
        a.line(B,x,25,x,27)
        a.line(B,x-2,25,x-2,27)


_DRAW=(clock,sticks,mud,flour,spire,forge,junior,fork,foam,loaf,bubbles,
       coat,loom,geese,prints,berries,toll,child)


def letter(site):
    """Return one 128x32 monochrome plate in route order, starting at zero."""
    im=Image.new("L",(128,32))
    _DRAW[site](im,Ink(im))
    return im

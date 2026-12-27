"""Original native-resolution masks, animals, whitewater and chart."""
from math import cos,sin,pi
from PIL import Image,ImageDraw,ImageFilter
import numpy as np

def pages(im):
    arr=np.asarray(im.convert('L'))>127
    return np.packbits(arr.reshape(-1,8,arr.shape[1]),axis=1,bitorder='little').tobytes()

def masked(im):
    alpha=im.getchannel('A')
    paper=alpha.filter(ImageFilter.MaxFilter(3))
    white=Image.new('L',im.size,255)
    white.paste(im.convert('L'),mask=alpha)
    return pages(paper)+pages(white)

def wagon(t):
    im=Image.new('RGBA',(64,24))
    d=ImageDraw.Draw(im)
    b,w='black','white'
    bounce=int(t%8 in [1,2])
    d.line((9,16,53,16),b,2)
    for x,phase in [(20,t+4),(3,t)]:
        for i in range(4):
            v=(phase+i*4)%16
            a=x+6+(i//2)*7+i%2
            d.line((a,16,a+round(2*sin(pi*v/8)),21-(v<6)),b,2)
        y=11+(phase%8<3)
        d.rounded_rectangle((x+3,11,x+15,17),2,b)
        d.line((x+15,12,x+16,16,x+17,17+(phase%4<2)),b)
        d.rectangle((x,y+1,x+4,y+5),b)
        d.line((x-1,y-1,x,y+1,x+3,y+1,x+5,y-1),b)
        d.point((x+1,y+2),w)
        d.line((x+5,12,x+6,15),w)
        d.line((x+9,12,x+12,12),w)
    d.rectangle((37,12,60,16),b)
    d.line((37,14,59,14),w)
    y=2+bounce
    d.rounded_rectangle((39,y,61,13),5,w,b)
    d.rectangle((39,y+5,61,12),w,b)
    d.line((40,y+5,60,y+5),w)
    for x in (44,50,56):d.line((x+1,y+1,x,y+3,x,10),b)
    d.rectangle((39,y+4,42,12),b)
    d.rectangle((35,y+6,38,12),b)
    d.line((34,y+6,39,y+6),b)
    d.point((35,y+7),w)
    for x in (42,56):
        d.ellipse((x-4,13,x+4,21),b)
        d.ellipse((x-3,14,x+3,20),w)
        for a in range(4):
            theta=(a*4-t)*pi/8
            d.line((x,17,x+round(3*cos(theta)),17+round(3*sin(theta))),b)
    return im

# The walking cycle is drawn from the feet up. A 1px keyline survives
# against both dark water and the open white prairie.
actors=[
["  # #","  # #","   ##","  #### ###"," ########## #"," ###########","    #######","   ##    ##"],
["   # #","  #### #","   ####","  ####"," ######      ##","   ###########","    ##########","    ##########","    ##     ##"],
["  #   ####","  # ########","  ###########"," #############","##############","## ###########","    #########","     ##    ##"],
["  ##     ##","  #########"," ############","##############","### ##########","   ###########","    #########","     ##    ##"],
["       ##","      ####","      ###","     ####","     ####"," ## ######"," ### #####","  ##########"," ############","   ###########","    ##     ##"],
["      ###","     ####","    #######","     ####","      ###","     #####","    ### ##","     #####","     #####","     #####"],
["          #"," #     #####","  ## ########"," #############","  ## ########"," #      ###","          #"],
["   ######","  #########"," ###########","#############","   #######"],
["      ##","   #######","  #########"," ###########","#############"," ###########","  #########","   #######","    #####"]]
def actor(i,t,flip):
    im=Image.new('RGBA',(16,16))
    d=ImageDraw.Draw(im)
    rows=actors[i];top=12-len(rows)-(i<6 and t==2)
    for y,r in enumerate(rows):
        for x,c in enumerate(r):
            if c=='#':d.point((x+1,y+top),'black')
    if i<6:
        for x,c in enumerate(rows[-1]):
            if c=='#':
                d.line((x+1,top+len(rows)-1,x+1+round(2*sin(t*pi/2+x*pi)),14-(x+t)%2),'black')
        if i==5:d.line((6,top+3,6,top+4),'white')
        elif i==4:d.line((6,top+8,10,top+8),'white')
        else:d.point((3,top+len(rows)-5),'white')
    if i==6:
        d.point((12,top+3),'white')
        d.line((4,top+3,1,top+3+(t%3-1)*2),'black')
    if i==7:d.line((4,top+2,6,top+1,9,top+1),'white')
    if i==8:
        for x in range(5,11,2):d.line((x,top+2,x,top+6),'white')
        d.line((1,top+5+(t%3),14,top+5-(t%3)),'black',2)
    return im.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if flip else im

def field(i,t):
    im=Image.new('L',(128,48),0 if i in (1,2) else 255)
    d=ImageDraw.Draw(im)
    if i in (0,1,2):
        d.ellipse((82,1,91,10),255 if i else 0)
        if i==1:d.ellipse((80,0,88,8),0)
        if i:
            for x in range(2,128,11):d.point((x,x*5%7),255)
        for x in range(0,140,10):
            y=3+x*7%8
            d.polygon([(x-18,14),(x,y),(x+12,14)],0 if i==0 else 255)
        for x in range(0,132,4):
            y=(7*x)%9
            d.polygon([(x-4,15),(x,y+4),(x+3,15)],0)
        # A few trackable specks of life beat random noise. The same
        # flight crosses the horizon on each exact 64-frame loop.
        for dx,dy in ((0,0),(6,2),(10,-1)):
            x=(2*t+dx)%128
            y=4+dy+round(1.5*sin(t*pi/32))
            d.line((x-1,y-(t%8<4),x,y,x+1,y-(t%8<4)),0 if i==0 else 255)
        d.line((0,15,127,15),255 if i else 0)
        if i==2:
            for x in range(-8,140,7):
                y=16+(x*33)%31
                a=(x*11+t*(1+y%2))%128
                d.line((a,y,a+3+y%5,y),255)
            d.line((0,17,127,17),255)
        else:
            color=255 if i else 0
            for x in range(6,128,11):
                y=17+(x*7)%30
                d.line((x,y,x+2,y),color)
            for x in (0,6,11,14,32,41,77,94,110,118,125):
                h=2+(x*3)%5
                dx=int(sin(t*pi/16+x/8)*1.6)
                d.line((x-2,46,x,47,x+dx,47-h),color)
                d.line((x,47,x+3,44),color)
    elif i==3:
        for y in range(48):
            v=(y-t)%64
            for side in (0,1):
                bank=round(12+4*sin(v*pi/32)+2*cos(v*pi/8))+((v*27)%3)
                if side: d.line((128-bank,y,127,y),0)
                else:d.line((0,y,bank,y),0)
        for x in range(2,128,6):
            y=(x*31+t)%64
            d.line((x,y,x,y+3),0 if 15<x<112 else 255)
    else:
        d.rectangle((0,0,127,19),255)
        for x in range(0,132,5):
            y=(7*x)%13
            d.polygon([(x-6,21),(x,y),(x+6,21)],0)
        d.rectangle((0,21,127,47),0)
        for k in range(35):
            x=(k*53+t*2)%128;y=22+(k*13)%26
            d.line((x,y,x+3+k%6,y),255)
    return im

coords=[(121,42),(117,35),(109,32),(99,26),(88,24),(81,19),(72,16),(64,12),(57,10),(59,25),(50,17),(44,10),(40,25),(33,20),(27,12),(26,4),(15,10),(7,18)]
def chart(focus):
    im=Image.new('L',(128,48),0);d=ImageDraw.Draw(im)
    for x,y in [(5,30),(14,27),(23,31),(52,34),(66,30),(73,33),(91,5),(79,5)]:
        d.line((x,y,x+3,y-4,x+6,y),255)
    for a,b in zip(range(17),range(1,18)):
        if a not in (8,14):d.line([coords[a],coords[b]],255)
    for a,b in [(7,9),(8,10),(14,15),(14,16)]:d.line([coords[a],coords[b]],255)
    for i,(x,y) in enumerate(coords):
        d.rectangle((x-2,y-2,x+2,y+2),0)
        d.rectangle((x-1,y-1,x+1,y+1),255)
    x,y=coords[focus]
    d.rectangle((x-4,y-4,x+4,y+4),0,255)
    d.rectangle((x-2,y-2,x+2,y+2),255)
    return im
def bank():
    return (b''.join(masked(wagon(t)) for t in range(16))+
            b''.join(masked(actor(i,t,f)) for i in range(9) for f in range(2) for t in range(4))+
            b''.join(pages(field(i,t)) for i in range(5) for t in range(64))+
            b''.join(pages(chart(i)) for i in range(18)))

"""A moving, projected camera on the trail. Offline renderer for the FX bank.

Coordinates are in metres. Z increases down the trail, Y is height. The
wagon travels one complete section while the camera swings from shoulder
to shoulder, changing height and focal length. Roadside objects repeat
after one section and the very distant skyline follows the viewing angle.
All shading and silhouette work happens directly on the 128 x 48 grid.
"""
from functools import lru_cache
from math import atan, atan2, cos, hypot, pi, sin, tau
from pathlib import Path
from random import Random

from PIL import Image, ImageDraw, ImageFilter

W, K, EMPTY = 255, 0, 128
SIZE = (128,48)
FRAMES = 192
LENGTH = 48.
CITIES = (0,3,5,9,11,13,15,17)
WEST = (5,6,7,9,10,11,12,13,14,16,17)
WATER = (1,2,8,10,12,13,16,17)
ALPHA = [0 if i == EMPTY else W for i in range(256)]


def pos(x,y):
    return round(x),round(y)


def convex(points):
    # One continuous contour prevents cracks between adjacent faces of
    # the rounded hood as the projected width crosses a pixel boundary.
    pts = sorted(set(points))
    def arc(sequence):
        out = []
        for x,y in sequence:
            while len(out)>1:
                a,b = out[-2]
                c,d = out[-1]
                if (c-a)*(y-b) > (d-b)*(x-a):
                    break
                out.pop()
            out.append((x,y))
        return out[:-1]
    return arc(pts) + arc(reversed(pts))


class Camera:
    def __init__(self, site, frame):
        self.site = site
        self.z = LENGTH*frame/FRAMES
        self.t = t = frame*tau/FRAMES
        self.bend = (2.1,2.5,2.9,2.1,2.7,2.2,2.4,3.4,2.7,2.4,2.8,2.2,
                     3.1,2.2,3.3,2.0,2.9,2.1)[site]
        self.x = self.road(self.z)
        self.heading = atan((self.road(self.z+.5)-self.road(self.z-.5)))
        self.right = cos(self.heading)
        self.forward = sin(self.heading)
        # A dolly-in from the left followed by a crane shot to the right.
        arc = t+site*.47
        swing = .92*sin(arc+1.1)
        distance = 8.0 + 1.35*cos(arc-.7)
        self.cx = self.x-distance*sin(.63*self.heading+swing)
        self.cz = self.z-distance*cos(.63*self.heading+swing)
        self.cy = 2.76+1.35*cos(arc-.3)
        self.f = 57 + 4*sin(arc)
        tx = self.x+2.8*self.forward-self.cx
        tz = self.z+2.8*self.right-self.cz
        self.yaw = atan2(tx,tz)
        self.pitch = atan2(self.cy-1.43,hypot(tx,tz))
        self.c = cos(self.yaw)
        self.s = sin(self.yaw)
        self.up = cos(self.pitch)
        self.down = sin(self.pitch)
        self.horizon = round(24-self.f*self.down/self.up)
        self.image = Image.new("L",SIZE,K)
        self.draw = ImageDraw.Draw(self.image)

    def road(self, z):
        u = z*tau/LENGTH
        return self.bend*(sin(u)+.14*sin(2*u))

    def view(self,x,y,z):
        dx,dy,dz = x-self.cx,y-self.cy,z-self.cz
        ahead = dz*self.c+dx*self.s
        return dx*self.c-dz*self.s, dy*self.up+ahead*self.down, ahead*self.up-dy*self.down

    def screen(self,x,y,z):
        k = self.f/z
        return pos(64+x*k,24-y*k)

    def project(self,x,y,z):
        return self.screen(*self.view(x,y,z))

    def patch(self, color, *points, edge=None):
        # Clip polygons that graze the lens. Long shoulders can reach the
        # near plane even with all four wheels comfortably in view.
        pts = [self.view(*p) for p in points]
        if min(z for x,y,z in pts)<1:
            tmp = []
            a,b,c = pts[-1]
            for x,y,z in pts:
                if (z>=1) != (c>=1):
                    u=(1-c)/(z-c)
                    tmp.append((a+(x-a)*u,b+(y-b)*u,1))
                if z>=1:
                    tmp.append((x,y,z))
                a,b,c = x,y,z
            if len(tmp)<3:
                return
            pts = tmp
        self.draw.polygon([self.screen(*q) for q in pts],fill=color,outline=edge)

    def line(self,color,*pts,width=1):
        v = [self.view(*p) for p in pts]
        if min(z for x,y,z in v)>=1:
            self.draw.line([self.screen(*q) for q in v],fill=color,width=width)

    def layer(self):
        tmp = self.image
        self.image = Image.new("L",SIZE,EMPTY)
        self.draw = ImageDraw.Draw(self.image)
        return tmp

    def finish(self,tmp,rim=True):
        mask = self.image.point(ALPHA)
        if rim:
            # A white separation contour is used only on an outer silhouette.
            tmp.paste(W,(0,0,128,48),mask.filter(ImageFilter.MaxFilter(3)))
        tmp.paste(self.image,(0,0),mask)
        self.image = tmp
        self.draw = ImageDraw.Draw(tmp)

    def sky(self):
        d = self.draw
        h = self.horizon
        high = self.site in WEST
        # Project an angular panorama at infinity. The light stays fixed
        # over a pass even as the camera turns around the wagon.
        def azimuth(a):
            if abs(a-self.yaw)>1.32:
                return -300
            return round(64+self.f*sin(a-self.yaw)/cos(a-self.yaw))
        x=azimuth(.54 if self.site%3 else -.48)
        y=h-8
        if -19<=x<147:
            d.ellipse((x-15,y-15,x+15,y+15),fill=W)
            d.line((x-15,y+2,x+3,y+2),fill=K)
            d.line((x-4,y+5,x+15,y+5),fill=K)
            d.line((x-9,y-5,x+15,y-5),fill=K)
        for n in range(-4,5):
            u=azimuth(n*.49+.07*sin(self.t))
            v=h-6-(n*17%11)
            if -16<u<144:
                d.polygon((u-14,v,u-6,v-1,u-2,v-3,u+4,v-3,
                           u+8,v-1,u+15,v),fill=W)
                d.line((u-1,v+2,u+10,v+2),fill=W)
        d.rectangle((0,h-4,127,h+2),fill=W)
        rng = Random(self.site*1037)
        for n in range(-5,6):
            u=azimuth(n*.52+rng.uniform(-.07,.07))
            a=rng.randint(12,20) if high else rng.randint(3,6)
            w=rng.randint(15,24)
            if u<-2*w or u>128+2*w:
                continue
            if high:
                b=h-a
                d.polygon((u-w,h,u-12,b+a*.52,u-8,b+a*.43,u-6,b+a*.48,
                           u-1,b+2,u,b,u+4,b+4,u+7,b+5,u+10,b+9,
                           u+w,h+1,u-w,h+1),fill=K)
                d.polygon((u-15,h-2,u-7,b+a*.57,u-6,b+a*.6,u,b+3,
                           u-1,b+a*.4,u,b+a*.35,u-6,h-2,u-5,b+a*.68),fill=W)
                d.polygon((u+3,b+5,u+7,b+8,u+8,b+10,u+5,b+9,u+6,b+12),fill=W)
            elif self.site in (4,8):
                d.polygon((u-w,h,u-9,h-a+2,u-7,h-a,u+9,h-a,u+12,h-1,u+w,h),fill=K)
                d.line((u-7,h-a+1,u-1,h-a+1),fill=W)
            else:
                d.polygon((u-w,h,u-5,h-a,u+4,h-a+1,u+w,h),fill=K)
        d.rectangle((0,h,127,48),fill=K)

    def track(self):
        # Two wheel ruts catch the shadow of the bank. The ground marks
        # are keyed to world positions and flow out from the horizon.
        start = int(self.z)-14
        prev = None
        for z in range(start+68,start,-1):
            x = self.road(z)
            if prev is not None:
                self.patch(W,(x-2.5,0,z),(prev-2.5,0,z+1),
                           (prev+2.5,0,z+1),(x+2.5,0,z))
                for sign in (-1,1):
                    if z%6 in (0,1,2,3):
                        self.line(K,(x+sign*1.09,0,z),(prev+sign*1.09,0,z+1))
            prev = x
        if self.site in WATER:
            # The sky is reflected on a winding river beside the trail.
            for z in range(start//2*2+62,start, -2):
                u=z+2
                x=self.road(z)+5.2
                a=self.road(u)+5.2
                self.patch(W,(x,0,z),(a,0,u),(a+14,0,u),(x+14,0,z))
                for i in (2,7,11):
                    b=x+i+sin(self.t*2+i+z*tau/8)
                    self.line(K,(b,0,z),(b+1.6,0,z))
        for k in range(start,start+44):
            z=k+.13
            x=self.road(z)
            for n in (-1,1):
                m=k%48
                a=x+n*(3.1+(m*13%17)*.33)
                if n<0 or self.site not in WATER:
                    if m%4==1:
                        self.line(W,(a,0,z),(a+.85,0,z))
                if m%6==0:
                    a=x+n*(.2+(m*7%9)*.2)
                    self.line(K,(a,0,z),(a+.24,0,z))

    def fir(self, x, y, h):
        d = self.draw
        w = h*.18
        d.line((x,y,x,y-h),fill=K,width=max(1,round(.04*h)))
        for i in range(5):
            a=y-h+i*.14*h
            b=a+h*(.24+.015*i)
            r=w*(.32+i*.17)
            d.polygon((x,a,x-r*.58,b-h*.08,x-r,b,x-r*.34,b-h*.04,
                       x+r*.3,b-h*.05,x+r,b,x+r*.48,b-h*.11),fill=K)
            if h>21 and i>=2:
                d.line((x-r*.6,b-h*.04,x-r*.28,b-h*.06),fill=W)
        d.line((x-w*.7,y,x+w*.7,y),fill=K)

    def oak(self, x, y, h):
        d = self.draw
        w = h*.18
        d.polygon((x-w*.26,y,x,y-h*.71,x+w*.2,y-1,x+w*.42,y),fill=K)
        d.line((x,y-h*.26,x-1.6*w,y-h*.66),fill=K,width=max(1,round(w*.23)))
        d.line((x,y-h*.35,x+1.7*w,y-h*.72),fill=K,width=max(1,round(w*.23)))
        for a,b,r in ((-1.1,.64,.92),(-.5,.78,.88),(.65,.78,1.15),(1.6,.62,.82),(.12,.62,1.16)):
            u,v=x+w*a,y-h*b
            d.ellipse((u-w*r,v-w*r,u+w*r,v+w*r),fill=K)
        if h>20:
            d.line((x-w*.91,y-h*.88,x-w*.4,y-h*.91),fill=W)
            d.line((x+w*.6,y-h*.75,x+w*.94,y-h*.76),fill=W)
            d.line((x-w*1.58,y-h*.69,x-w*1.2,y-h*.72),fill=W)
        d.line((x-w,y,x+w,y),fill=K)

    def rock(self, x, y, h, kind):
        d = self.draw
        def face(c,*p):
            d.polygon([(round(x+a*h),round(y-b*h)) for a,b in zip(p[::2],p[1::2])],fill=c)
        if kind=='spire':
            face(K,-1,0,-.49,.24,-.4,.38,-.21,.46,-.09,.61,-.05,.99,
                 .03,1,.08,.54,.23,.41,.33,.39,.43,.23,1,0)
            face(W,-.59,.12,-.36,.32,-.18,.42,-.04,.53,-.22,.25,-.17,.36)
            face(W,-.05,.53,-.02,.92,-.02,.64)
            face(W,-.17,.1,-.02,.31,-.05,.21,.02,.22,-.03,.13)
        elif kind=='dome':
            face(K,-1.45,0,-1.11,.56,-.78,.83,-.32,.96,.4,.94,
                 .92,.77,1.43,.32,1.6,0)
            face(W,-1.27,.15,-.89,.64,-.59,.79,.4,.86,-.38,.72,-.68,.62,-.64,.56)
            face(W,-.66,.37,-.2,.6,.4,.63,.03,.5,.28,.49)
        else:
            face(K,-1,0,-.7,.66,-.24,1,.56,.87,.92,.4,1.17,0)
            if h>4:
                face(W,-.63,.24,-.23,.79,.24,.7,-.15,.5)


    def cabin(self,x,z,w,tower=False,church=False):
        # Box and gabled roof. Select the two walls facing the camera,
        # then draw the exposed eave and its row of windows.
        h=4.25 if tower else 2.4
        r=1.1 if tower else 1.55
        d=1.63 if tower else 2.0
        s=1 if self.cx>x else -1
        front=1 if self.cz>z else -1
        a=x+s*w
        b=z+front*d
        self.patch(K,(x-w,0,b),(x+w,0,b),(x+w,h,b),(x-w,h,b))
        self.patch(K,(a,0,z-d),(a,0,z+d),(a,h,z+d),(a,h,z-d))
        self.patch(K,(a,h,z-d),(a,h,z+d),(a,h+r,z))
        self.line(W,(a,0,b),(a,h,b),(a,h+r,z))
        self.line(W,(x-w,h,b),(x+w,h,b))
        for n in (-.55,.55):
            u=x+w*n
            self.patch(W,(u-.22,h-1.3,b),(u+.22,h-1.3,b),
                       (u+.22,h-.62,b),(u-.22,h-.62,b))
        for n in (-.58,.58):
            u=z+n*d
            self.line(W,(a,h-1.3,u),(a,h-.62,u))
        self.patch(K,(x-w-.22,h,b),(x+w+.22,h,b),(x+w,h+r,z),(x-w,h+r,z))
        self.line(W,(x-w,h+r,z),(x+w,h+r,z))
        if tower:
            self.line(W,(x-w,h-1.48,b),(x+w,h-1.48,b),(a,h-1.48,z-d))
            self.line(K,(x,h+r,z),(x,h+r+2.6,z))
            lift=.18*sin(self.t*8)
            self.patch(K,(x,h+r+2.6,z),(x+1.9,h+r+2.42+lift,z),
                       (x+1.9,h+r+1.51+lift,z),(x,h+r+1.68,z))
            self.line(W,(x,h+r+2.05,z),(x+1.8,h+r+1.98+lift,z))
        if church:
            self.patch(K,(x-.7,h,b),(x+.7,h,b),(x+.7,h+3,b),(x-.7,h+3,b))
            self.patch(K,(x-1,h+3,b),(x+1,h+3,b),(x,h+4.8,b))
            self.line(W,(x,h+2.5,b),(x,h+1.45,b))
            self.line(K,(x,h+4,b),(x,h+5.8,b))
            self.line(K,(x-.42,h+5.3,b),(x+.42,h+5.3,b))

    def sign(self,x,z):
        self.patch(K,(x-.14,0,z),(x-.14,2.5,z),(x+.14,2.5,z),(x+.14,0,z))
        for dx,y in ((1,2.3),(-1,1.62)):
            self.patch(K,(x-dx*.44,y,z),(x+dx*1.04,y,z),(x+dx*1.34,y-.24,z),
                       (x+dx*1.04,y-.46,z),(x-dx*.44,y-.46,z))
            self.line(W,(x+dx*.16,y-.19,z),(x+dx*.89,y-.19,z))

    def scenery(self):
        objects=[]
        for kind,x,z,h in objects_for(self.site):
            # A section sinks below the horizon with distance so the
            # distant tree line does not pop in on a loop boundary.
            z = (z-self.z+11)%LENGTH+self.z-11
            x += self.road(z)
            a,b,depth = self.view(x,0,z)
            if depth<1 or abs(a)>depth*1.16+h*1.6:
                continue
            u,v=self.screen(a,b,depth)
            top=self.view(x,h,z)
            if top[2]<1:
                continue
            scale = round((v-self.screen(*top)[1])*min(1,(self.z+37-z)*.17))
            if scale<2:
                continue
            objects.append((depth,kind,x,z,h,u,v,scale))
        for depth,kind,x,z,h,u,v,scale in sorted(objects,reverse=True):
            if kind in ('house','church','tower'):
                if depth>3:
                    self.cabin(x,z,1.6 if kind=='tower' else 2.75,
                               kind=='tower',kind=='church')
            elif kind=='sign':
                self.sign(x,z)
            elif kind=='fir':
                self.fir(u,v,scale)
            elif kind=='oak':
                self.oak(u,v,scale)
            else:
                self.rock(u,v,scale,kind)

    def wagon(self):
        # The body sways on the moving axles. The profile is the same
        # canvas bow used by the cinema model, projected in world space.
        t=self.t
        side = -1 if (self.cx-self.x)*self.right-(self.cz-self.z)*self.forward<0 else 1
        bounce = .024*sin(23*t)
        def world(x,y,z):
            return self.x+x*self.right+z*self.forward, y, self.z+z*self.right-x*self.forward
        def pt(x,y,z):
            return self.project(*world(x,y,z))
        d=self.draw
        def poly(c,*pts,edge=None):
            d.polygon([pt(*q) for q in pts],fill=c,outline=edge)
        def line(c,*pts,width=1):
            d.line([pt(*q) for q in pts],fill=c,width=width)

        # Contact shadows below both wheels, separated by light.
        for x in (-1.09,1.09):
            line(K,(x-.15,0,-1.24),(x+.14,0,-1.17),(x+.46,0,-.86))
            line(K,(x-.17,0,1.08),(x+.23,0,1.11))
        def ox(x,phase):
            # Separate shifting shoulders, horns, a tail and four legs.
            t=self.t*17+phase
            b=.05*sin(t*2)
            for i in range(4):
                a=t+pi*i+(i//2)*2
                xx=x+(-.28 if i%2 else .28)
                zz=3.46+(i//2)*1.38
                foot=zz+.34*cos(a)
                line(K,(xx,.87,zz),(xx,.41,(zz+foot)/2-.08),(xx,.16*max(0,sin(a)),foot))
            for y,z,r in ((1.13+b,3.55,.46),(1.15+b,4.12,.47),
                          (1.27+b,4.74,.52),(1.17+b,5.41,.36)):
                u,v=pt(x,y,z)
                a=max(round(abs(v-pt(x,y+r,z)[1])),1)
                d.ellipse((u-a,v-a,u+a,v+a),fill=K)
            line(K,(x-.65,2.03+b,5.49),(x-.53,1.67+b,5.18),
                 (x+.53,1.67+b,5.18),(x+.65,2.03+b,5.49))
            line(W,(x-.31,1.35+b,3.19),(x,1.48+b,3.07),(x+.29,1.38+b,3.19))
            line(W,(x+side*.21,1.59+b,4.72),(x+side*.43,1.37+b,4.66),
                 (x+side*.46,.99+b,4.78))
            line(K,(x,1.23,3.21),(x+.08,.79,3.1),(x+.23*sin(t),.42,3.12))
        ox(-.62*side,0)
        ox(.62*side,.8)
        line(K,(-1.24,1.59,4.68),(1.24,1.59,4.68),width=2)
        line(W,(-1.24,1.62,4.68),(1.24,1.62,4.68))
        line(K,(0,.82,1.12),(0,1.24,4.68))

        # A drover leans into the reins from the front of the box.
        j = .054*sin(13*t)
        poly(K,(0,1.48,1.66),(0,2.23+j,1.92),(0,2.29+j,2.19),
             (0,1.76,2.25),(0,1.45,2.5))
        line(K,(0,2.21+j,2.08),(0,2.58+j,2.15),width=3)
        line(K,(0,2.51+j,1.82),(0,2.51+j,2.51),width=2)
        line(K,(0,2.01,2.16),(0,1.87+j,2.54),(0,2.04,2.81),width=2)
        line(K,(0,2.04,2.81),(.5,1.42,3.84),(1,1.55,4.65))

        def wheel(x,z,r,turns):
            def hub(angle,rad,bias=0):
                return pt(x+bias,r+rad*sin(angle),z+rad*cos(angle))
            # Ground contact moves backward around each wheel.
            ring = [hub(i*tau/24,r) for i in range(24)]
            d.polygon([hub(i*tau/24,r,-side*.14) for i in range(24)],fill=K)
            d.polygon(ring,fill=W,outline=K)
            for i in range(3):
                a=i*pi/3-t*turns
                d.line((hub(a,-r),hub(a,r)),fill=K)
            d.line(ring+ring[:1],fill=K)
            u,v=pt(x,r,z)
            d.ellipse((u-1,v-1,u+1,v+1),fill=K)
            d.point((u,v),fill=W)

        wheel(-side*1.09,1.13,.66,12)
        wheel(-side*1.09,-1.17,.79,10)
        for z in (-1.17,1.13):
            line(K,(-1.12,.78,z),(1.12,.78,z),width=2)
        b=bounce
        poly(K,(-.84,.79,-1.7),(.84,.79,-1.7),(.84,1.67+b,-1.7),(-.84,1.67+b,-1.7))
        a=side*.84
        poly(K,(a,.79,-1.7),(a,.79,1.68),(a,1.67+b,1.68),(a,1.67+b,-1.7))
        for y in (1.02,1.36):
            line(W,(-.72,y,-1.7),(.72,y,-1.7))
            line(W,(a,y,-1.6),(a,y,1.6))
        for z in (-1.3,-.55,.25,1.11):
            line(K,(a,.82,z),(a,1.65,z))
        # Convex canvas cover and sharp black entrance.
        bow = ((-.83,1.59),(-.99,2),(-.99,2.52),(-.74,3.03),
               (-.4,3.25),(.4,3.25),(.74,3.03),(.99,2.52),(.99,2),(.83,1.59))
        def rib(z,r=1):
            return [(x*r,1.59+(y-1.59)*r+b,z) for x,y in bow]
        outer = convex([pt(*q) for q in rib(-1.78)+rib(1.78)])
        d.polygon(outer,fill=W,outline=K)
        for z in (1,.05,-.88):
            path = rib(z)
            line(K,*(path[6:] if side==1 else path[:4]))
            line(K,(side*.85,1.64+b,z-.17),(side*.98,2+b,z))
        poly(W,*rib(-1.78),edge=K)
        poly(K,*rib(-1.78,.68))
        line(W,(-.59,1.65,-1.78),(.59,1.65,-1.78))
        line(K,(0,3.2,-1.78),(0,2.85,-1.78))
        wheel(side*1.09,1.13,.66,12)
        wheel(side*1.09,-1.17,.79,10)

    def frame(self):
        self.sky()
        self.track()
        bg=self.layer()
        self.scenery()
        self.finish(bg)
        bg=self.layer()
        self.wagon()
        self.finish(bg)
        return self.image


@lru_cache(maxsize=18)
def objects_for(site):
    """Populate one repeated section of the trail."""
    rng=Random(site*517+21)
    objects=[]
    tree='fir' if site in WEST else 'oak'
    for side in (-1,1):
        for i in range(7 if tree=='fir' else 4):
            z=rng.uniform(0,LENGTH)
            x=side*rng.uniform(8,15)
            if site in WATER and side>0:
                x+=12
            if site not in (4,6,7,8) or i%3==0:
                objects.append((tree,x,z,rng.uniform(3.5,7)))
        for i in range(2):
            z=rng.uniform(0,LENGTH)
            x=side*rng.uniform(3.5,6)
            objects.append(('stone',x,z,rng.uniform(.25,1.1)))
    if site in CITIES:
        for i in range(6):
            sign=1 if i%2 else -1
            if site in WATER:
                sign=-1
            kind='house'
            if site==0 and i==0:
                kind='church'
            elif site not in (0,17) and i%3==0:
                kind='tower'
            objects.append((kind,8.8*sign,4+i*8,5.))
    if site in (4,6):
        objects.append(('spire' if site==4 else 'dome',-12.,21.,9. if site==4 else 5.))
    if site in (7,14,16):
        objects.append(('sign',-4.1,13.,2.5))
    return tuple(objects)


def chase(site,phase):
    return Camera(site,phase%FRAMES).frame()


def sheet(site,dest='chase.png'):
    out=Path(__file__).resolve().parents[1]/'build'
    out.mkdir(exist_ok=True)
    board=Image.new("L",(3*132+4,6*52+4),95)
    for i in range(18):
        pic=chase(site if site is not None else i,i*11)
        board.paste(pic,(4+i%3*132,4+i//3*52))
    board.resize((board.width*4,board.height*4),0).save(out/dest)


if __name__=="__main__":
    sheet(None)
    sheet(7,'chase-divide.png')

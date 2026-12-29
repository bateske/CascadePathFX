"""The foley stage: what the films are made of, for the ear.

A film's sound is one strip exactly as long as its pictures, 256 samples to a
picture at 8 kHz, and a level for the band every 128 samples. Everything is
made here at 32 kHz from the materials in tools/sounds.py. No recordings.

Every instrument takes a random generator first and returns an array. Stage.at
and Stage.bed bring it to full scale and then multiply by the gain you give, so
a gain of .8 is a loud event and .08 a bed you notice only when it stops.

The console's speaker is the size of a coin and says nothing below 500 Hz.
Weight comes from overtones, distance from losing the top, size from length.
"""
import sys
from pathlib import Path
import numpy as np
from numba import njit
from scipy import signal
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
import sounds
from sounds import (SR,RATE,TAU,span,noise,band,sweep,darken,string,struck,swell,bubble,glide,lay,hard,spray,timber,creaking,hoof,clank)

PICTURE=SR*256//RATE      # samples in one picture
FPS=RATE/256


class Stage:
    def __init__(self,frames,seed):
        self.frames=frames
        self.r=np.random.default_rng(seed)
        self.y=np.zeros(frames*PICTURE)
        self.keys=[]
        self.notes=[]
    def at(self,frame,sound,gain=.6,note=''):
        """One event. Its first sample falls on the picture given, fractions allowed."""
        assert 0<=frame<self.frames,frame
        s=np.asarray(sound,float);s=s/(np.abs(s).max()+1e-9)
        i=round(frame*PICTURE);n=min(len(s),len(self.y)-i)
        self.y[i:i+n]+=gain*s[:n]
        self.notes.append((frame,frame,gain,note))
    def bed(self,first,last,sound,gain=.1,rise=12,fall=12,shape=None,note=''):
        """A stretch from one picture to another. sound(r, seconds) or an array.
        shape is [(picture, share of the gain), ...] when it has to swell or duck."""
        assert 0<=first<last<=self.frames,(first,last)
        seconds=(last-first)*PICTURE/SR
        s=np.asarray(sound(self.r,seconds) if callable(sound) else sound,float)
        n=(last-first)*PICTURE
        if len(s)<n:s=np.pad(s,(0,n-len(s)))
        s=s[:n]/(np.percentile(np.abs(s[:n]),99.7)+1e-9)
        f=first+np.arange(n)/PICTURE
        env=np.clip((f-first)/max(rise,.2),0,1)*np.clip((last-f)/max(fall,.2),0,1)
        env=np.sin(env*np.pi/2)
        if shape:env=env*np.interp(f,*zip(*shape))
        self.y[first*PICTURE:last*PICTURE]+=gain*s*env
        self.notes.append((first,last,gain,note))
    def music(self,*keys):
        """How loud the band plays, 0..1, as (picture, level) points joined by straight lines."""
        self.keys+=list(keys)
    def finish(self):
        y=signal.sosfilt(signal.butter(2,140,'high',fs=SR,output='sos'),self.y)
        a=np.abs(y);y=np.where(a>.8,np.sign(y)*(.8+.18*np.tanh((a-.8)/.18)),y)
        y=signal.resample_poly(y,1,SR//RATE,window=('kaiser',7.))
        y=(y-.18*np.concatenate([[0.],y[:-1]]))*1.1
        y[:16]*=np.linspace(0,1,16);y[-160:]*=np.linspace(1,0,160)
        raw=np.rint(128+127*y).clip(1,255).astype('u1')
        k=sorted(self.keys) or [(0,1.)]
        f=np.arange(self.frames*2)/2
        level=np.interp(f,*zip(*k)).clip(0,1)
        return raw.tobytes(),[int(round(255*v)) for v in level]


# ---- shaping ---------------------------------------------------------------
def drift(r,seconds,rate,low,high):
    """A slow wander between two values, about `rate` turns a second."""
    n=round(seconds*SR);k=max(4,int(seconds*rate*2)+4)
    p=r.uniform(0,1,k);x=np.linspace(0,k-1.001,n);i=x.astype(int);u=x-i;u=u*u*(3-2*u)
    return low+(high-low)*(p[i]*(1-u)+p[np.minimum(i+1,k-1)]*u)
def moving(x,centre,q):
    """Band-pass with a centre given for every sample, steep enough to have a pitch."""
    c=np.asarray(centre,float)[:len(x)]
    y=sounds._sweep(sounds._sweep(x,c,1/q),c,1/q);return y/(np.std(y)+1e-9)
def far(y,how=.5):
    """Push something back into the landscape: 0 at your feet, 1 on the horizon."""
    cut=9000*(700/9000)**how
    z=darken(np.concatenate([y,np.zeros(round(.25*how*SR))]),(cut,cut*.8))
    for at,g in ((.071,.30),(.133,.22),(.211,.15)):
        i=round(at*SR)
        if i<len(z):z[i:]+=how*g*z[:len(z)-i].copy()
    return z/(np.abs(z).max()+1e-9)
def room(r,y,decay=.5,wet=.35,low=400,high=3200):
    """A tail of its own: a gorge, a stockade, a night."""
    t=span(decay*2.2);tail=band(r.standard_normal(len(t)),low,high)*np.exp(-t*2.3/decay);tail[:round(.012*SR)]=0
    y=np.concatenate([y,np.zeros(len(t))]);w=signal.fftconvolve(y,tail)[:len(y)]
    return y/(np.abs(y).max()+1e-9)+wet*w/(np.abs(w).max()+1e-9)
def join(*parts):
    """(seconds, sound, strength) with every sound brought to full scale first."""
    end=max(at+len(s)/SR for at,s,g in parts)
    return lay(end+.01,*((at,s/(np.abs(s).max()+1e-9),g) for at,s,g in parts))
def often(r,seconds,rate,make,wobble=.35,low=.4):
    """make(r) again and again, about `rate` a second, never quite alike."""
    y=np.zeros(round(seconds*SR));t=r.uniform(0,1/rate)
    while t<seconds-.01:
        s=make(r);i=round(t*SR);n=min(len(s),len(y)-i)
        y[i:i+n]+=s[:n]/(np.abs(s).max()+1e-9)*r.uniform(low,1)
        t+=max(.01,r.normal(1,wobble)/rate)
    return y


# ---- air -------------------------------------------------------------------
def wind(r,seconds,low=420,high=1050,howl=.6,gusts=.35):
    """Open country. howl 0 is only air, 1 whistles round something."""
    n=noise(r,seconds);c=drift(r,seconds,.35,low,high)
    y=moving(n,c,8)*howl*.9+moving(noise(r,seconds),c*1.9,8)*howl*.30+moving(noise(r,seconds),c*1.15,.8)*(1.1-howl*.7)
    return y*(1-gusts+gusts*2*drift(r,seconds,.8,0,1)**1.5)
def grass(r,seconds):
    """Dry stems. It comes in breaths."""
    y=band(noise(r,seconds),1900,3800)*drift(r,seconds,26,.25,1)
    return y*drift(r,seconds,.7,.12,1)**1.8
def gale(r,seconds):
    return wind(r,seconds,620,1700,.75,.5)+.45*band(noise(r,seconds),1200,3800)*drift(r,seconds,2.2,.2,1)
def night(r,seconds):
    """Two crickets that do not agree."""
    x=span(seconds);y=np.zeros(len(x))
    for f,rate,g,ph in ((3240,2.35,1.,0.),(3510,2.02,.55,.4)):
        u=(x*rate+ph)%1
        pulses=(u<.42)*np.clip(np.sin(TAU*u*3/.42/1.0),0,1)**1.5
        y+=g*np.sin(TAU*f*x)*pulses
    return y
def rain(r,seconds,weight=.6):
    """Hiss, and single drops on canvas."""
    y=.45*band(noise(r,seconds),2300,3900)*drift(r,seconds,1.5,.6,1)
    def drop(r):
        f=r.uniform(600,1900);return struck(.03,[(f,.0055,1.),(f*1.9,.003,.5)],.5,r)
    return y/3+often(r,seconds,26+70*weight,drop,.8,.15)*.8
def river(r,seconds,force=.3):
    """0 laps at a bank, .5 a wide current, 1 white water."""
    y=np.zeros(round(seconds*SR))
    for c,g in ((520,1.),(860,.9),(1450,.12+.8*force),(2600,.9*force*force)):   # each current on its own time
        y+=g*moving(noise(r,seconds),c*drift(r,seconds,1.4,.8,1.25),1.7)*drift(r,seconds,1.1+3.4*force,.45*force,1)**(2.4-1.6*force)
    def eddy(r):return bubble(r.uniform(420,1500),r.uniform(.03,.10),r.uniform(.4,1.2))
    return y/3+often(r,seconds,7+16*force,eddy,.7,.2)*(1.3-.7*force)
def fall(r,seconds):
    """A waterfall: even, wide, no end to it."""
    return band(noise(r,seconds),900,2300)*drift(r,seconds,5,.85,1)+.8*moving(noise(r,seconds),drift(r,seconds,2,520,680),1.2)
def under(r,seconds):
    """Under the surface. The top is gone and everything is close."""
    y=darken(noise(r,seconds),(900,1100,900));y=y/np.std(y)*drift(r,seconds,.8,.6,1)
    hum=np.sin(TAU*np.cumsum(drift(r,seconds,.4,300,340))/SR)+.5*np.sin(TAU*np.cumsum(drift(r,seconds,.4,452,508))/SR)
    def rising(r):return bubble(r.uniform(480,900),r.uniform(.06,.12),1.4)
    return y+.5*hum+1.6*often(r,seconds,3,rising,.8,.2)
def hearth(r,seconds,size=.5):
    """A fire: breath, flutter and the wood talking."""
    y=moving(noise(r,seconds),drift(r,seconds,3,360,700+400*size),1.2)*drift(r,seconds,11,.1,1)**1.5
    def pop(r):
        f=r.uniform(1100,3500);return struck(.025,[(f,r.uniform(.0012,.0045),1.)],1.2,r)
    return y*(.25+.35*size)+often(r,seconds,7+16*size,pop,.9,.08)*1.6
def roar(r,seconds):
    """The thing itself. A train that does not pass."""
    y=darken(noise(r,seconds),(1500,1900,2300));y=y/np.std(y)
    x=span(seconds);beat=1+.35*np.sin(TAU*np.cumsum(drift(r,seconds,.5,6,9))/SR)
    return hard((y+.7*moving(noise(r,seconds),drift(r,seconds,.6,520,900),5))*beat,1.6)


# ---- the wagon and the team ------------------------------------------------
def wagon(r,seconds,pace=1.,load=.6):
    """Iron tyres on dirt, a hub that wants grease, tin and yoke."""
    grit=moving(noise(r,seconds),drift(r,seconds,3*pace,700,1300),1.3)*drift(r,seconds,9*pace,.05,1)**1.6
    turn=1.15/pace;y=grit*.30;t=r.uniform(0,turn*.3)
    while t<seconds:
        s=creaking(r,min(.34/pace,.5),34*pace,62*pace,(r.uniform(560,640),1120,1880));s=s/np.abs(s).max()
        y+=lay(seconds,(t,s,load*r.uniform(.5,.9)))
        t+=turn*r.normal(1,.07)
    knock=lambda r:timber(r,r.uniform(.6,.95),.8)
    tin=lambda r:clank(r.uniform(900,1250),.10,.8)
    return y+often(r,seconds,1.7*pace,knock,.4)*.55*load+often(r,seconds,.8*pace,tin,.7)*.16
def team(r,seconds,pace=1.,feet=2.6):
    """Oxen walking. Slow, soft and never together."""
    def plod(r):
        y=struck(.10,[(210,.022,.8),(430,.018,1.),(760,.011,.8)],.1,r)
        return y+.45*band(noise(r,.10),700,2300)*swell(.10,.006,.020)
    return often(r,seconds,feet*pace,plod,.28,.45)
def ring(r):
    """The ring on a yoke."""
    return join((0,struck(.12,[(1870,.022,1.),(2960,.018,.8),(3580,.010,.5)],.3,r),1.),(.055,struck(.14,[(1720,.028,1.),(2810,.020,.7)],.2,r),.6))
def snort(r):
    """An ox clears his nose."""
    n=.42;x=span(n);src=band(noise(r,n),250,3600)
    flutter=.55+.45*np.sign(np.sin(TAU*(34-22*x)*x))*np.exp(-x*3)
    return (sweep(src,(900,620),3)+.7*sweep(src,(1900,1300),3))*flutter*swell(n,.025,.11)
def bellow(r,seconds=.9,pitch=1.):
    """Fear or effort, from a large chest."""
    x=span(seconds);u=x/seconds
    f=pitch*(150+70*np.sin(np.pi*np.minimum(u*1.25,1))**.8)*(1+.012*np.sin(TAU*6*x))
    p=TAU*np.cumsum(f)/SR
    src=sum(np.sin(k*p+k*k*.3)/k**.55 for k in range(1,18))+.8*r.standard_normal(len(x))
    y=sum(a*sweep(src,(c*.85,c*1.12,c*.92),5) for c,a in ((560,1.),(1020,.8),(2350,.35)))
    return y*np.sin(np.pi*u**.7)**.8
def gallop(r,seconds,horses=1,rate=2.5,near=1.):
    """A run of horses, a gait of four beats for each."""
    y=np.zeros(round(seconds*SR))
    for h in range(horses):
        k=rate*r.uniform(.94,1.06);t=-r.uniform(0,1/k);g=1/(1+.45*h)
        while t<seconds:
            for d,s in ((0,.75),(.13,.7),(.27,1.),(.39,.4)):
                a=t+d/k*1.05+r.normal(0,.004)
                if 0<=a<seconds:y+=lay(seconds,(a,hoof(r,near),s*g*r.uniform(.8,1)))
            t+=1/k
    return hard(y,1.+near)
def horse(r):
    """A horse blows through his lips."""
    n=.55;x=span(n)
    lips=.5+.5*np.sin(TAU*np.cumsum(27-9*x/n)/SR)
    return band(noise(r,n),500,3300)*lips**2*swell(n,.03,.17)


# ---- people ----------------------------------------------------------------
def footfall(r,ground='grass'):
    if ground=='wood':return timber(r,.62,.9)
    if ground=='snow':
        n=.17;return band(noise(r,n),900,3000)*np.repeat(r.uniform(.2,1,round(n*SR)//80+1),80)[:round(n*SR)]*np.sin(np.pi*span(n)/n)**.8
    low,high,t={'grass':(1100,3300,.030),'gravel':(1300,3800,.022),'dirt':(700,2200,.018),'mud':(500,1500,.030)}[ground]
    grain=np.repeat(r.uniform(.15,1,40),round(.13*SR)//40+1)[:round(.13*SR)]
    return band(noise(r,.13),low,high)*grain*swell(.13,.012,t)+.5*struck(.13,[(310,.014,1.),(620,.010,.7)])
def steps(r,count,every,ground='grass'):
    """every: pictures between two steps."""
    gap=every/FPS
    return join(*((i*gap*r.uniform(.96,1.04),footfall(r,ground),r.uniform(.7,1)) for i in range(count)))
def breath(r,seconds=.8,out=True):
    x=span(seconds);u=x/seconds
    y=sweep(noise(r,seconds),(1500,1150,850) if out else (900,1300,1900),2.2)+.5*band(noise(r,seconds),1900,3500)
    return y*(np.sin(np.pi*u**.55)**1.5 if out else np.sin(np.pi*u**1.5)**1.4)
def heart(r):
    """Heard from inside."""
    beat=lambda f:hard(struck(.16,[(f,.034,1.),(f*2.1,.026,.9),(f*3.3,.016,.6)],.06,r),2.6)
    return join((0,beat(172),1.),(.19,beat(206),.7))
def cloth(r,seconds=.3):
    return band(noise(r,seconds),1100,3500)*drift(r,seconds,18,.1,1)**1.5*np.sin(np.pi*span(seconds)/seconds)


# ---- wings and hides -------------------------------------------------------
def eagle(r,seconds=1.15):
    """One long falling cry with sand in it."""
    x=span(seconds);u=x/seconds
    f=np.interp(u,(0,.08,.3,1),(2500,3250,3050,2050))*(1+.006*np.sin(TAU*31*x))
    p=TAU*np.cumsum(f)/SR;rasp=.62+.38*np.sin(TAU*np.cumsum(118+20*u)/SR)
    return (np.sin(p)+.22*band(noise(r,seconds),2000,3800))*rasp*np.sin(np.pi*u**.6)**.7
def wing(r,size=1.):
    n=.26*size
    return sweep(noise(r,n),(330,900,1250,520),1.1)*np.sin(np.pi*span(n)/n)**1.6
def blow(r):
    """A buck has caught your wind."""
    n=.20;return (band(noise(r,n),900,3300)+sweep(noise(r,n),(1700,1100),3))*swell(n,.006,.045)
def brush(r,seconds=.5):
    """Something large going through small branches."""
    twig=lambda r:struck(.03,[(r.uniform(900,2600),.003,1.)],1.6,r)
    return (.35*band(noise(r,seconds),1200,3700)*drift(r,seconds,14,.1,1)+often(r,seconds,34,twig,.8,.15))*np.sin(np.pi*span(seconds)/seconds)**.6


# ---- cloth, wood, stone, iron ----------------------------------------------
def flap(r):
    """One beat of heavy cloth."""
    n=r.uniform(.09,.16)
    y=band(noise(r,n),420,2100)*swell(n,.010,.030);y[-round(.03*SR):]*=.5
    return y+lay(n,(n*.45,band(noise(r,.02),900,3300)*swell(.02,.0008,.004),2.2*r.uniform(.4,1)))
def canvas(r,seconds,force=.5):
    """The cover, or a flag, worrying in the wind."""
    return often(r,seconds,3.5+8*force,flap,.45,.25)
def tear(r,seconds=.6):
    x=span(seconds);u=x/seconds;y=np.zeros(len(x));t=0.
    while t<seconds:
        y+=lay(seconds,(t,band(noise(r,.012),1500,3900)*swell(.012,.0004,.0025),r.uniform(.5,1)))
        t+=1/(55+190*(t/seconds)**1.4)*r.uniform(.8,1.2)
    return y+.18*band(noise(r,seconds),1400,3700)*u
def tap(r,strength=1.):
    """Steel on granite."""
    grit=band(noise(r,.10),1900,3800)*swell(.10,.012,.022)
    return lay(.14,(0,struck(.10,[(2350,.012,1.),(3080,.010,.9),(3670,.007,.6)],.9,r),strength),(.012,grit,.28*strength))
def chips(r,seconds=.35):
    bit=lambda r:struck(.02,[(r.uniform(1800,3600),.0022,1.)],.7,r)
    return often(r,seconds,42,bit,.8,.1)*np.exp(-span(seconds)/(seconds*.4))
def latch(r):
    return join((0,struck(.05,[(1350,.007,1.),(2440,.006,.8)],.6,r),.8),(.060,struck(.08,[(840,.012,1.),(1790,.010,.8),(2900,.006,.5)],.6,r),1.))
def hinge(r,seconds=.7):
    """A small door in no hurry."""
    return creaking(r,seconds,52,96,(980,1720,2700))
def gate(r,seconds=2.):
    """Two tons of pine on iron."""
    y=creaking(r,seconds,17,31,(410,760,1350));y=y/np.abs(y).max()+.5*creaking(r,seconds,24,20,(540,1180,2050))/1.
    y=y/np.abs(y).max()
    link=lambda r:struck(.05,[(r.uniform(1400,2100),.009,1.),(r.uniform(2500,3300),.007,.8)],.4,r)
    return hard(y,1.8)+.20*often(r,seconds,9,link,.7,.1)
def thud(r,size=1.):
    """Wood meets wood, or a body meets the ground. Larger is deeper."""
    return hard(timber(r,1.25*size,.7),2.8)
def lever(r):
    """A rifle is worked: down, a breath, and home."""
    a=struck(.07,[(1240,.010,1.),(2180,.008,.9),(3240,.005,.7)],.8,r)
    b=struck(.12,[(760,.016,1.),(1690,.013,1.),(2720,.010,.8),(3560,.006,.5)],1.,r)
    slide=band(noise(r,.09),1500,3700)*swell(.09,.055,.012)
    return join((0,a,.8),(.035,slide,.22),(.150,slide,.22),(.235,b,1.))
def splinter(r):
    """A small crack that means a large one."""
    return join((0,band(noise(r,.03),1200,3800)*np.exp(-span(.03)/.0035),1.),(.004,timber(r,.42,1.4),.7),(.036,band(noise(r,.02),1500,3800)*np.exp(-span(.02)/.002),.45))
def collapse(r):
    """The wheel folds and two thousand pounds come down."""
    y=[(0,sounds.split(r),1.),(.09,splinter(r),.8),(.16,splinter(r),.7),(.24,thud(r,1.5),1.),(.27,band(noise(r,.7),600,2600)*swell(.7,.02,.16),.35)]
    for _ in range(7):y.append((r.uniform(.25,.95),timber(r,r.uniform(.5,1.),1.1),r.uniform(.12,.4)))
    return join(*y)
def door(r):
    return join((0,latch(r),.55),(.16,hinge(r,.62),.7),(.80,timber(r,.9,.6),.35))
def bell(r,pitch=700,seconds=1.6):
    """A church, some way off."""
    y=struck(seconds,[(pitch,.55,1.),(pitch*1.19,.30,.5),(pitch*1.5,.22,.35),(pitch*2,.30,.6),(pitch*2.66,.12,.3)],.08,r)
    return y
def glass(r):
    """A jar set down on a sill."""
    return join((0,struck(.05,[(420,.012,.7),(880,.009,.7)],.2,r),.6),(.002,struck(.35,[(2230,.050,1.),(3390,.035,.6),(2790,.040,.4)],.1,r),1.))
def shimmer(r,seconds=1.6,count=9):
    """Stars, if they made a sound. Not of this world, so use it once."""
    y=np.zeros(round(seconds*SR))
    for _ in range(count):
        f=587.33*2**(r.choice([12,14,16,19,21,24,26,28])/12)
        s=struck(.6,[(f,.16,1.),(f*2.01,.06,.25)]);s=s*np.minimum(span(.6)/.012,1)
        y+=lay(seconds,(r.uniform(0,seconds-.6),s,r.uniform(.3,1)))
    return y
def boom(r,seconds=1.1):
    """A cut you feel. Mostly overtones, or this speaker would keep it to itself."""
    x=span(seconds);f=95+130*np.exp(-x*9)
    y=hard(np.sin(TAU*np.cumsum(f)/SR)*np.exp(-x*3.2),4.)
    return y+.35*darken(noise(r,seconds),(1800,500))/.2*np.exp(-x*7)*.3


# ---- water and weather -----------------------------------------------------
def splash(r,size=.5):
    """0 a fly, .5 a trout, 1 a wagon."""
    s=.35+.75*size
    y=spray(r,s,.05+.17*size,1000-500*size,3800,round(8+24*size),.85,(900-450*size,2600-900*size))
    return y+lay(s,(0,struck(.08,[(380-160*size,.018,1.),(760-300*size,.012,.8)],.4,r),.9*size))
def drops(r,seconds=.8,count=10):
    """What falls back."""
    return lay(seconds,*((r.beta(1.2,2.2)*(seconds-.06),bubble(r.uniform(800,2300),r.uniform(.02,.05),.7),r.uniform(.2,1)) for _ in range(count)))
def pull(r,seconds=.6):
    """A line running out against the ratchet."""
    y=np.zeros(round(seconds*SR));t=0.
    while t<seconds:
        y+=lay(seconds,(t,struck(.014,[(1900,.0020,1.),(2900,.0020,.9)],.4,r),r.uniform(.6,1)))
        t+=1/(95-45*t/seconds)
    return y
def strike(r):
    """Lightning so near there is no wait."""
    n=.9;x=span(n);y=np.zeros(len(x))
    for at,g in ((0,1.),(.018,.7),(.052,.95),(.090,.6),(.145,.5)):
        y+=lay(n,(at,noise(r,.10)*np.exp(-span(.10)/.007)*2.2,g))
    body=darken(noise(r,n),(6000,2400,1200,800));body=body/np.std(body)*np.exp(-x/.19)
    return hard(y+body*1.3,2.6)
def thunder(r,seconds=2.2,distance=.5):
    """Later, and lower, the farther off it is."""
    y=darken(noise(r,seconds),(3400-2300*distance,1500-700*distance,800,520));y=y/np.std(y)
    t=np.linspace(0,seconds,30);lump=np.interp(span(seconds),t,r.uniform(.2,1.,30)*np.exp(-t/seconds*2.6))
    lump[:round((.01+.25*distance)*SR)]*=np.linspace(0,1,round((.01+.25*distance)*SR))
    return hard(y*lump,2.)

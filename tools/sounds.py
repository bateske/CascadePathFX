"""Every sound the player's hands set off, made from wood, iron, water and air.

No recordings. A struck thing is a handful of damped partials, a splash is
noise and rising bubbles, a string is a delay line. Each recipe works at 32 kHz
and is mastered to what the console plays: unsigned 8-bit mono at 8 kHz through
a speaker the size of a coin. That speaker has nothing to say below 500 Hz, so
heavy things are heavy through their overtones.

SMALL sounds sit under the fingers and play over the band. LARGE ones belong to
the world, and the band steps back for them. The game knows them as SFX_NAME.

    python tools/sounds.py build/sounds     WAV files, a sound board and an audit
"""
from pathlib import Path
import base64,sys,wave,zlib
import numpy as np
from scipy import signal
from numba import njit

RATE=8000
SR=32000
TAU=2*np.pi


# ---- materials -------------------------------------------------------------
def span(seconds):
    return np.arange(max(1,round(seconds*SR)))/SR

def noise(rng,seconds):
    return rng.standard_normal(round(seconds*SR))

def band(x,low,high,order=2):
    high=min(high,SR*.49)
    if low<=0:sos=signal.butter(order,high,'low',fs=SR,output='sos')
    else:sos=signal.butter(order,[low,high],'band',fs=SR,output='sos')
    y=signal.sosfilt(sos,x)
    return y/(np.std(y)+1e-9)

@njit(cache=True)
def _sweep(x,f,damp):
    """State-variable band-pass whose centre moves with every sample."""
    y=np.empty_like(x);lo=0.;bp=0.
    for i in range(len(x)):
        g=2*np.sin(np.pi*f[i]/32000)
        lo+=g*bp
        hi=x[i]-lo-damp*bp
        bp+=g*hi
        y[i]=bp
    return y
def sweep(x,centres,q):
    f=np.interp(np.linspace(0,1,len(x)),np.linspace(0,1,len(centres)),centres)
    y=_sweep(x,f,1/q)
    return y/(np.std(y)+1e-9)

@njit(cache=True)
def _darken(x,f):
    y=np.empty_like(x);a=b=c=0.
    for i in range(len(x)):
        k=1-np.exp(-2*np.pi*f[i]/32000)
        a+=k*(x[i]-a);b+=k*(a-b);c+=k*(b-c)
        y[i]=c
    return y
def darken(x,corners):
    """Three gentle poles that close as the sound gets farther away."""
    return _darken(x,np.interp(np.linspace(0,1,len(x)),np.linspace(0,1,len(corners)),corners))

@njit(cache=True)
def _string(line,n,keep,bright):
    y=np.empty(n);k=0;last=0.
    for i in range(n):
        v=line[k];y[i]=v
        last=keep*(bright*v+(1-bright)*last)
        line[k]=last;k=(k+1)%len(line)
    return y
def string(rng,freq,seconds,keep=.994,bright=.62):
    """A plucked gut string. The pick is a burst as long as one turn of the wave."""
    line=rng.uniform(-1,1,max(2,round(SR/freq)))
    line-=line.mean()
    return _string(line,round(seconds*SR),keep,bright)

def struck(seconds,partials,click=0.,rng=None):
    """partials: (frequency, time to fall to a third, strength)"""
    x=span(seconds);y=np.zeros(len(x))
    for f,t,a in partials:y+=a*np.sin(TAU*f*x)*np.exp(-x/t)
    if click:y+=click*rng.standard_normal(len(x))*np.exp(-x/.0012)
    return y

def swell(seconds,rise,fall):
    x=span(seconds)
    return np.minimum(x/max(rise,1e-4),1)*np.exp(-np.maximum(x-rise,0)/fall)

def bubble(freq,seconds,rise=.5):
    """A bubble rings higher as it nears the surface."""
    x=span(seconds)
    return np.sin(TAU*freq*(x+rise*x*x/(2*seconds)))*np.exp(-3.4*x/seconds)*np.minimum(x/.002,1)

def glide(a,b,seconds,curve=1.):
    x=span(seconds);u=(x/seconds)**curve
    return np.sin(TAU*np.cumsum(a*(b/a)**u)/SR)

def lay(seconds,*parts):
    """Put (start, sound, strength) on one strip."""
    y=np.zeros(round(seconds*SR))
    for at,s,g in parts:
        i=round(at*SR);n=min(len(s),len(y)-i)
        if n>0:y[i:i+n]+=g*s[:n]
    return y

def hard(y,drive):
    y=y/(np.abs(y).max()+1e-9)
    return np.tanh(drive*y)/np.tanh(drive)

def spray(rng,seconds,fall,low=900,high=3900,drops=14,spread=.6,sizes=(700,2300)):
    """White water: a sheet of noise with drops ringing in it."""
    y=band(noise(rng,seconds),low,high)*swell(seconds,.006,fall)*np.minimum(1,(seconds-span(seconds))/.12)*.55
    for _ in range(drops):
        f=rng.uniform(*sizes);d=rng.uniform(.018,.05)
        at=rng.beta(1.2,2.6)*seconds*spread
        y+=lay(seconds,(at,bubble(f,d,rng.uniform(.3,.9)),rng.uniform(.25,.8)*np.exp(-at/fall/1.6)))
    return y

def timber(rng,size=1.,hardness=1.):
    """A blow on a beam. A larger beam rings lower and longer."""
    p=[(236,.050,1.),(418,.040,.9),(655,.030,.8),(1010,.020,.7),(1580,.012,.55*hardness),(2470,.007,.45*hardness)]
    return struck(.22*size,[(f/size,t*size,a) for f,t,a in p],.7*hardness,rng)

def creaking(rng,seconds,slow,fast,body=(690,1240,2150)):
    """Wood that sticks and slips, quicker as the load comes on."""
    n=round(seconds*SR);x=np.zeros(n);t=0.
    while t<seconds:
        u=t/seconds
        x[int(t*SR)]=rng.uniform(.6,1.)*np.sin(np.pi*min(1,u*1.15+.08))**.6
        t+=rng.normal(1,.09)/(slow*(fast/slow)**u)
    y=np.zeros(n)
    for f,g in zip(body,(1,.8,.55)):
        r=np.exp(-np.pi*150/SR)
        y+=g*signal.lfilter([1-r],[1,-2*r*np.cos(TAU*f/SR),r*r],x)
    return y

def hoof(rng,near):
    y=struck(.075,[(235,.016,.8),(520,.013,1.),(940,.009,.9),(1500,.005,.6*near)],.25*near,rng)
    return y+.55*near*band(noise(rng,.075),900,2900)*swell(.075,.002,.011)

def clank(low,seconds=.32,tone=1.):
    """A bell folded from sheet iron, the kind hung on an ox."""
    return struck(seconds,[(low,.085,1.),(low*1.48,.075,.9),(low*2.31,.05,.6*tone),(low*3.42,.032,.45*tone),(low*4.6,.02,.3*tone)])


# ---- under the fingers -----------------------------------------------------
def tick(r):
    return struck(.030,[(1180,.0050,1.),(2360,.0034,.7),(3300,.0020,.4)],.35,r)
def choose(r):
    return lay(.120,(0,struck(.04,[(930,.007,1.),(1900,.005,.6)],.4,r),.75),
                    (.046,struck(.07,[(1390,.013,1.),(2790,.008,.6),(3480,.004,.3)],.5,r),1.))
def back(r):
    return lay(.120,(0,struck(.04,[(1390,.006,1.),(2790,.004,.5)],.4,r),.7),
                    (.050,struck(.07,[(760,.014,1.),(1530,.009,.6)],.35,r),1.))
def page(r):
    n=.190
    x=span(n)
    leaf=sweep(noise(r,n),(1500,2300,3300,2600),1.1)
    crisp=np.repeat(r.uniform(.35,1.,len(x)//96+1),96)[:len(x)]
    y=leaf*crisp*np.sin(np.pi*np.minimum(x/.135,1))**1.4
    return y+lay(n,(.128,band(noise(r,.05),1300,3800)*swell(.05,.001,.010),1.5))
def coin(r):
    a=struck(.20,[(2010,.040,.9),(2790,.052,1.),(3560,.030,.7)],.4,r)
    b=struck(.24,[(2240,.050,.9),(3110,.066,1.),(3720,.036,.6)],.4,r)
    c=struck(.10,[(2120,.018,.9),(2950,.022,1.)],.2,r)
    return lay(.300,(0,a,.7),(.062,b,1.),(.140,c,.35))
def letter(r):
    n=.070;x=span(n)
    nib=band(noise(r,n),2100,3700)*(.55+.45*np.sign(np.sin(TAU*118*x+r.uniform(0,6))))
    return nib*np.sin(np.pi*x/n)**.7
def reel(r):
    n=.128
    return lay(n,*((i*n/5,struck(.016,[(1750,.0022,.8),(2620,.0022,1.),(3500,.0014,.8)],.5,r),(1.,.72,.84,.7,.8)[i]) for i in range(5)))
def paddle(r):
    n=.300
    y=sweep(noise(r,n),(520,900,1700,1050,600),1.3)*np.sin(np.pi*(span(n)/n)**.7)**1.6
    return lay(n,(0,y,.62),(.15,bubble(860,.05),.55),(.205,bubble(1240,.04),.5),(.245,bubble(1020,.045),.35))
def step(r):
    n=.060
    grass=np.zeros(round(n*SR))
    for _ in range(9):
        at=r.beta(1.5,2.5)*.045
        grass+=lay(n,(at,band(noise(r,.012),1200,3600)*swell(.012,.0008,.003),r.uniform(.4,1)))
    return grass
def cock(r):
    a=struck(.05,[(1540,.0060,1.),(2480,.0050,.9),(3380,.0030,.7)],.6,r)
    b=struck(.09,[(820,.0110,1.),(1930,.0100,.9),(2890,.0080,.8),(3600,.0050,.5)],.8,r)
    slide=band(noise(r,.05),1700,3600)*swell(.05,.030,.008)
    return lay(.190,(0,a,.8),(.040,slide,.20),(.095,b,1.))
def plop(r):
    drop=struck(.02,[(2400,.002,.5)],.5,r)
    return lay(.260,(0,drop,.5),(.012,bubble(560,.095,1.25),1.),(.135,bubble(980,.05,.9),.42),(.190,bubble(1320,.045,.8),.25))
def hoofs(r,near):
    y=hard(lay(.440,(0,hoof(r,near),.8),(.095,hoof(r,near),.72),(.205,hoof(r,near),1.),(.300,hoof(r,near),.35)),2.2)
    return y if near>.5 else band(y,420,1300)
def far(r):return hoofs(r,.35)
def close(r):return hoofs(r,1.)


# ---- out in the world ------------------------------------------------------
def report(r,seconds):
    """Black powder: the crack, the push of air, and the hills handing it back."""
    n=round(seconds*SR);x=span(seconds)
    crack=noise(r,seconds)*np.exp(-x/.0055)*2.4
    crack[:20]+=np.linspace(4,-4,20)
    blast=sweep(noise(r,seconds),(3000,1500,900,650,520,430,380),.9)*np.exp(-x/.075)*1.1
    push=np.sin(TAU*np.cumsum(150+420*np.exp(-x*46))/SR)*np.exp(-x/.060)*1.2
    dry=crack+blast+push
    y=darken(hard(dry,3.2),(9000,3600,1700,1100,800,700,600))
    y=y/np.abs(y).max()
    for at,g,low,high in ((.165,.30,350,2100),(.290,.20,300,1700),(.430,.13,300,1350),(.590,.08,280,1100)):
        i=round(at*SR)
        if i<n:
            smear=np.exp(-span(.040)/.014)*r.standard_normal(round(.040*SR))
            tail=signal.fftconvolve(dry[:round(.12*SR)],smear)
            y+=lay(seconds,(at,band(tail,low,high,3),g*.55))
    return y
def shot(r):return report(r,.860)
def felled(r):
    fall=hard(struck(.17,[(165,.050,1.),(330,.040,1.),(610,.026,.8),(990,.014,.5)],.4,r),2.4)
    brush=band(noise(r,.20),900,3300)*swell(.20,.010,.050)
    return lay(.940,(0,report(r,.900),1.),(.300,fall,.95),(.310,brush,.22),(.415,fall,.42),(.420,brush,.10))
def dry(r):
    tap=struck(.12,[(880,.012,1.),(1980,.010,.9),(2950,.006,.6)],.7,r)
    spring=struck(.24,[(3150,.060,.5),(3420,.050,.35),(2620,.040,.3)])
    return lay(.280,(0,tap,1.),(.004,spring,.34))
def deny(r):
    a=struck(.12,[(286,.022,.7),(590,.024,1.),(905,.018,1.),(1420,.008,.5)],.25,r)
    b=struck(.17,[(226,.028,.6),(452,.032,1.),(705,.026,1.),(1130,.012,.6)],.25,r)
    return hard(lay(.300,(0,a,.85),(.125,b,1.)),1.8)
def good(r):
    """Four strings of the banjo rolled upward, in the key of the camp fire."""
    y=np.zeros(round(.640*SR))
    for i,(note,g) in enumerate(((70,.75),(75,.8),(79,.85),(82,1.))):
        f=440*2**((note-69)/12)
        s=string(r,f,.60-.062*i,.9955 if i==3 else .991,.72)*g
        head=band(noise(r,.014),1200,3600)*swell(.014,.0005,.003)
        y+=lay(.640,(i*.062,s,1.),(i*.062,head,.12*g))
    return band(y,320,3700)
def bad(r):
    """The same banjo, a finger sliding down a string that will not ring."""
    n=.460;x=span(n);out=np.zeros(len(x))
    for at,midi,bend,g in ((0,70,-.4,.9),(.150,66,-3.2,1.)):
        t=span(n-at)
        f=440*2**((midi-69+bend*np.minimum(t/.24,1)**1.6)/12)
        p=TAU*np.cumsum(f)/SR
        s=sum(a*np.sin(k*p)*np.exp(-t*(5.5+2.8*k)) for k,a in ((1,1.),(2,.9),(3,.7),(4,.45),(5,.3),(6,.2)))
        s+=.5*band(noise(r,n-at),700,2400)*np.exp(-t/.006)
        out+=lay(n,(at,s*np.minimum(t/.002,1),g))
    return out
def bite(r):
    tug=string(r,196,.26,.985,.5)
    pull=glide(420,760,.09)*swell(.09,.006,.030)
    return lay(.340,(0,bubble(620,.06,1.4),.9),(.075,bubble(820,.06,1.5),1.),(.080,tug,1.1),(.082,pull,.45),(.200,bubble(1450,.04),.3))
def creak(r):
    return creaking(r,.420,46,128,(820,1490,2480))
def snap(r):
    n=.420;x=span(n)
    crack=noise(r,n)*np.exp(-x/.0032)*2.2
    whip=glide(3300,520,.17,.55)*swell(.17,.002,.055)
    return lay(n,(0,crack,1.),(.004,whip,.75),(.235,bubble(480,.10,1.1),.75),(.300,bubble(1150,.05),.3))
def land(r):
    def slap(g):return band(noise(r,.05),500,2300)*swell(.05,.001,.010)*g+struck(.05,[(330,.012,.9),(720,.009,.7)])*g
    return lay(.720,(0,spray(r,.36,.085,drops=12),.62),(.215,slap(1.),.85),(.330,slap(1.),.95),(.425,slap(1.),.80),(.505,slap(1.),.60),(.575,slap(1.),.42))
def rock(r):
    y=hard(timber(r,1.35,1.2),3.)
    parts=[(0,y,1.)]
    for at,g in ((.032,.6),(.061,.75),(.098,.42),(.150,.30)):parts.append((at,timber(r,r.uniform(.75,1.15),1.),g*.5))
    parts.append((.035,spray(r,.64,.19,drops=26,spread=.8,sizes=(520,2000)),.50))
    return lay(.700,*parts)
def swamp(r):
    n=1.250
    y=[(0,spray(r,.80,.24,600,3600,20,.8,(420,1500)),.62),(0,hard(timber(r,1.5,.8),2.5),.7),(.10,creaking(r,.55,34,70,(420,860,1500)),1.1)]
    at=.42
    while at<1.14:   # it fills and goes down, each breath deeper than the last
        u=(at-.42)/.72
        y.append((at,bubble(r.uniform(560,780)*(1-.42*u),.085,.9),.85*(1-.45*u)))
        at+=r.uniform(.055,.095)
    return lay(n,*y)
def launch(r):
    lap=sweep(noise(r,.55),(480,800,1350,900,560),1.2)*np.sin(np.pi*span(.55)/.55)**1.5
    rope=creaking(r,.36,58,38,(620,1130,1900))
    return lay(.900,(0,rope/np.abs(rope).max(),1.6),(.300,timber(r,1.1,.8),.55),(.320,lap,.30),
               (.52,bubble(610,.07),.4),(.63,bubble(880,.06),.35),(.74,bubble(720,.06),.25))
def landing(r):
    """The hand bell on the landing stage. Pull right."""
    def ding(g):return struck(.50,[(1568,.120,1.),(3136,.070,.55),(2350,.090,.35),(3720,.030,.35)],.35,r)*g
    return lay(1.150,(0,ding(.9),1.),(.190,ding(1.),1.),(.480,ding(.9),.85),(.670,ding(1.),.85))
def toll(r):
    """One stroke for the dead, in the key of the last rose."""
    f=587.33;n=2.300
    y=struck(n,[(f/2,.70,.55),(f,.62,1.),(f*1.189,.40,.62),(f*1.5,.30,.40),(f*2,.34,.70),(f*2.52,.16,.32),(f*3.01,.12,.30),(f*4.07,.07,.24)],.22,r)
    beat=1+.10*np.cos(TAU*2.1*span(n))
    return y*beat*np.minimum(span(n)/.0025,1)
def hammer(r):
    def blow(g):return struck(.17,[(1290,.030,.8),(2130,.036,1.),(3010,.026,.8),(3640,.016,.5)],.7,r)*g+timber(r,.8,1.)[:round(.17*SR)]*g*.8
    return lay(.640,(0,blow(.72),1.),(.170,blow(.8),1.),(.350,blow(1.),1.))
def chisel(r):
    def cut(g):
        grit=band(noise(r,.10),1900,3800)*swell(.10,.012,.022)
        return lay(.12,(0,struck(.06,[(2350,.0090,1.),(3080,.0080,.9),(3670,.0060,.6)],.8,r),g),(.010,grit,.30*g))
    return lay(.620,(0,cut(.7),1.),(.150,cut(.8),1.),(.300,cut(1.),1.))
def sign(r):
    """A decision, in ink."""
    n=.520;y=np.zeros(round(n*SR))
    for at,d,a,b in ((0,.10,2100,3100),(.115,.07,3000,2300),(.200,.21,2000,3400)):
        x=span(d)
        nib=sweep(noise(r,d),(a,b),2.2)*(.6+.4*np.sin(TAU*92*x))
        y+=lay(n,(at,nib*np.sin(np.pi*x/d)**.6,.8))
    return y+lay(n,(.430,struck(.06,[(1240,.009,1.),(2480,.006,.6)],.4,r),2.2))
def heal(r):
    cork=glide(310,1150,.034,.7)*swell(.034,.001,.016)
    y=[(0,cork,1.),(0,struck(.03,[(1500,.004,.7)],.8,r),.7)]
    for i,(at,f) in enumerate(((.130,350),(.235,410),(.340,480))):y+=[(at,bubble(f,.085,.8),.95),(at,bubble(2*f,.085,.8),.45)]
    glass=struck(.36,[(1865,.090,1.),(3110,.070,.7),(3729,.040,.4)])   # the spoon against the glass
    return lay(.860,*y,(.490,glass,.55))
def dawn(r):
    """Morning, and a robin on the wagon bow."""
    def note(a,b,c,d,g):
        x=span(d);u=x/d
        f=np.where(u<.5,a+(b-a)*u*2,b+(c-b)*(u*2-1))
        return np.sin(TAU*np.cumsum(f)/SR)*np.sin(np.pi*u)**.8*g
    return lay(.980,(0,note(2100,2900,2350,.105,.9),1),(.125,note(2700,2250,2850,.095,.8),1),(.240,note(1950,3050,2500,.130,1.),1),
               (.520,note(2300,3200,2600,.095,.8),1),(.630,note(2900,2350,2950,.090,.7),1),(.735,note(2050,3150,2050,.170,.95),1))
def clasp(r):
    """The journal shut and its clasp pressed home."""
    boards=hard(struck(.13,[(260,.026,1.),(520,.022,.9),(870,.014,.7)],.3,r)+.7*band(noise(r,.13),300,1700)*swell(.13,.002,.018),1.8)
    return lay(.340,(0,boards,1.),(.165,struck(.06,[(1620,.006,1.),(2750,.005,.9),(3500,.003,.6)],.6,r),.75),(.200,struck(.09,[(1120,.012,1.),(2240,.009,.7)],.4,r),.6))
def cough(r):
    def one(d,g,pitch):
        x=span(d)
        throat=np.zeros(len(x));t=0.
        while t<d:
            throat[int(t*SR)]=1;t+=r.normal(1,.05)/pitch
        src=band(noise(r,d),200,3800)*.8+throat*7
        y=sum(a*sweep(src,(f,f*.86),6) for f,a in ((640,1.),(1180,.85),(2500,.5)))
        return y*swell(d,.007,.052)*g
    return lay(.560,(0,one(.20,1.,150),1.),(.235,one(.24,.85,128),1.))
def split(r):
    """A spoke, an axle or the tongue lets go, and a corner of the wagon drops."""
    y=[]
    for at,g in ((0,.55),(.070,.45),(.105,1.),(.122,.8),(.150,.5)):
        y.append((at,band(noise(r,.03),1000,3700)*np.exp(-span(.03)/.0050)*1.9+timber(r,.55,1.3)[:round(.03*SR)],g*1.5))
    y.append((.105,timber(r,.8,1.4),1.1));y.append((.330,hard(timber(r,1.3,.9),3.2),.95));y.append((.350,band(noise(r,.16),500,2500)*swell(.16,.008,.040),.22))
    return lay(.640,*y)
def oxbell(r):
    y=[(at,clank(f,.34,t),g) for at,f,t,g in ((0,620,1.,1.),(.215,585,.7,.72),(.360,622,.9,.85),(.640,588,.6,.50),(.800,620,.6,.30))]
    return lay(1.080,*y)
def fire(r):
    n=1.050;x=span(n)
    y=sweep(noise(r,n),(380,720,980,760,560),.9)*np.sin(np.pi*(x/n)**.55)**1.3*.42*(1+.35*np.sin(TAU*9*x+np.sin(TAU*3.1*x)*2))
    for _ in range(38):
        at=r.beta(1.4,1.5)*(n-.05);f=r.uniform(1200,3500)
        y+=lay(n,(at,struck(.02,[(f,r.uniform(.0012,.004),1.)],1.1,r),r.uniform(.25,1.)**2))
    return y
def mud(r):
    n=.560;x=span(n)
    suck=sweep(noise(r,n),(260,330,520,980,1500),4.5)*np.minimum(x/.33,1)**1.6*(x<.36)
    slurp=.6+.4*np.sin(TAU*(17+26*x)*x)
    return lay(n,(0,suck*slurp,.75),(.360,glide(340,980,.05,.7)*swell(.05,.001,.020),2.2),(.400,bubble(470,.08),1.),(.460,bubble(620,.07),.6))
def gust(r):
    n=1.500;x=span(n);u=x/n
    env=np.sin(np.pi*u**.8)**1.4
    howl=sweep(noise(r,n),(520,700,1050,1180,860,600),16)+.6*sweep(noise(r,n),(900,1250,1900,2050,1500,1000),14)
    return (howl*.75+band(noise(r,n),900,3700)*.35*(.6+.4*np.sin(TAU*2.7*x)))*env
def thunder(r):
    n=1.900;x=span(n)
    rip=np.zeros(len(x))
    for at,g in ((0,1.),(.045,.7),(.080,.9),(.150,.6),(.240,.5)):
        rip+=lay(n,(at,sweep(noise(r,.40),(2800,1300,700),.8)*np.exp(-span(.40)/.055),g))
    roll=darken(noise(r,n),(2600,1500,950,700,560,460));roll/=np.std(roll)
    lump=np.interp(x,np.linspace(0,n,24),r.uniform(.25,1.,24)*np.exp(-np.linspace(0,1,24)*2.1))
    lump[:round(.05*SR)]*=np.linspace(0,1,round(.05*SR))
    return darken(hard(rip*1.1+roll*lump*1.7,2.),(12000,5000,2600,1900,1500,1200))
def rain(r):
    n=1.150;y=band(noise(r,n),1500,3900)*np.sin(np.pi*span(n)/n)**1.1*.13
    for _ in range(64):   # on canvas
        at=r.beta(1.9,1.7)*(n-.04);f=r.uniform(620,1700)
        y+=lay(n,(at,struck(.03,[(f,.0055,1.),(f*1.9,.003,.5)],.5,r),r.uniform(.2,.95)))
    return y
def whistle(r):
    """Someone hailing the wagon."""
    def tone(a,b,d):
        x=span(d)
        f=a+(b-a)*np.minimum(x/(d*.8),1)+26*np.sin(TAU*6.2*x)*np.minimum(x*6,1)
        env=np.minimum(x/.022,1)*np.minimum((d-x)/.045,1)
        return (np.sin(TAU*np.cumsum(f)/SR)+.10*band(noise(r,d),1300,3000))*env
    return lay(.700,(0,tone(1480,1980,.20),.9),(.270,tone(2090,1560,.36),1.))
def whip(r):
    n=.900
    hiss=sweep(noise(r,.15),(700,1300,2700),2.)*(span(.15)/.15)**2.2
    crack=noise(r,.09)*np.exp(-span(.09)/.0042)*2.6
    crack[:14]+=np.linspace(4,-4,14)
    back_=band(crack,500,2400)*np.exp(-span(.09)/.05)
    return lay(n,(0,hiss,.42),(.150,hard(crack,2.6),1.),(.285,back_,.10),(.420,back_,.05),
               (.330,clank(604,.30,.8),.32),(.480,creaking(r,.34,30,52,(560,1040,1800)),.55),(.640,clank(588,.24,.6),.20))


# name: (recipe, peak). Peak is a share of the full swing.
SMALL={
    'TICK':(tick,.42),'CHOOSE':(choose,.50),'BACK':(back,.46),'PAGE':(page,.50),'COIN':(coin,.44),'LETTER':(letter,.40),
    'REEL':(reel,.42),'PADDLE':(paddle,.32),'STEP':(step,.24),'COCK':(cock,.66),'PLOP':(plop,.62),'FAR':(far,.50),'NEAR':(close,.80),
}
LARGE={
    'SHOT':(shot,.97),'FELLED':(felled,.97),'DRY':(dry,.82),'DENY':(deny,.86),'GOOD':(good,.80),'BAD':(bad,.78),
    'BITE':(bite,.82),'CREAK':(creak,.76),'SNAP':(snap,.92),'LAND':(land,.84),
    'ROCK':(rock,.97),'SWAMP':(swamp,.90),'LAUNCH':(launch,.74),'LANDING':(landing,.80),
    'TOLL':(toll,.88),'HAMMER':(hammer,.94),'CHISEL':(chisel,.80),'SIGN':(sign,.62),'HEAL':(heal,.80),'DAWN':(dawn,.40),
    'CLASP':(clasp,.80),'COUGH':(cough,.80),'SPLIT':(split,.95),'OXBELL':(oxbell,.76),'FIRE':(fire,.72),'MUD':(mud,.80),
    'RAIN':(rain,.70),'THUNDER':(thunder,.97),'GUST':(gust,.74),'WHISTLE':(whistle,.42),'WHIP':(whip,.92),
}
BANK={**SMALL,**LARGE}


def master(y,peak):
    """From the bench to the chip: 8 kHz, a lift for the top the speaker loses, no clicks."""
    y=signal.sosfilt(signal.butter(2,140,'high',fs=SR,output='sos'),y)
    y=y/np.abs(y).max()
    y=np.tanh(1.35*y)/np.tanh(1.35)   # while there is still room above for what this adds
    y=signal.resample_poly(y,1,SR//RATE,window=('kaiser',7.))
    # A held sample droops by 3 dB at the top of the band. One tap puts it back.
    y=y-.18*np.concatenate([[0.],y[:-1]])
    y=y/np.abs(y).max()
    y=np.concatenate([y,np.zeros(-len(y)%128)])
    y[:4]*=(.25,.5,.75,1.)
    tail=min(120,len(y)//3)
    y[-tail:]*=np.linspace(1,0,tail)
    return np.rint(128+127*peak*y).clip(1,255).astype('u1').tobytes()


def render(name):
    recipe,peak=BANK[name]
    return master(recipe(np.random.default_rng(zlib.crc32(name.encode()))),peak)


def blocks(raw,levels):
    """As the bank keeps it: each 128 samples behind the level the band may play at."""
    assert len(raw)%128==0 and len(levels)==len(raw)//128
    return b''.join(bytes([l])+raw[i*128:i*128+128] for i,l in enumerate(levels))
def packed(name):
    raw=render(name)
    return blocks(raw,[75 if name in LARGE else 255]*(len(raw)//128))


def listen(raw,rate=48000):
    """What reaches the speaker: every sample held until the next one."""
    return np.repeat((np.frombuffer(raw,'u1').astype(float)-128)/127,rate//RATE)


# ---- the sound board -------------------------------------------------------
BOARD={
    'Menus and the store':{'TICK':'move','CHOOSE':'A, yes','BACK':'B, back','PAGE':'turn a page','COIN':'buy or sell','DENY':'cannot do that','LETTER':'write a name','SIGN':'answer a story'},
    'Hunting and raids':{'STEP':'walk in the grass','SHOT':'fire and miss','FELLED':'fire and hit','COCK':'loaded again','DRY':'no bullets left','FAR':'riders, far off','NEAR':'riders, close'},
    'Fishing':{'PLOP':'line in the water','BITE':'a fish takes it','REEL':'reel in','CREAK':'the line strains','SNAP':'the line breaks','LAND':'fish in the boat'},
    'Fords and rapids':{'LAUNCH':'push off','SWAMP':'the wagon goes under','PADDLE':'steer the raft','ROCK':'strike a rock','LANDING':'steer right, the landing is near'},
    'Camp and trail':{'WHIP':'roll out','GOOD':'it went well','BAD':'it went badly','HAMMER':'mend the wagon','HEAL':'give medicine','DAWN':'a night passes','CLASP':'journal saved','CHISEL':'carve the epitaph','TOLL':'a death'},
    'What the road brings':{'COUGH':'someone is ill','SPLIT':'something breaks','OXBELL':'an ox has strayed','FIRE':'fire in the wagon','MUD':'stuck','RAIN':'rain sets in','THUNDER':'a storm','GUST':'snow, or an old grave','WHISTLE':'a neighbor calls'},
}
PAGE_HTML='''<!doctype html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Cascade Path FX sound board</title>
<style>body{background:#000;color:#fff;font:16px/1.4 ui-monospace,Consolas,monospace;margin:0 auto;max-width:980px;padding:24px 16px 48px}h1{font-size:24px;margin:0 0 4px}h2{font-size:16px;margin:28px 0 8px;border-bottom:2px solid #fff;padding-bottom:4px}
p{margin:0 0 12px}label{display:inline-flex;gap:8px;align-items:center;margin-right:24px;min-height:32px}input{width:18px;height:18px;accent-color:#fff}.g{display:grid;grid-template-columns:repeat(auto-fill,minmax(210px,1fr));gap:8px}
button{background:#000;color:#fff;border:2px solid #fff;font:inherit;text-align:left;padding:10px 12px;min-height:44px;cursor:pointer}button:hover,button:focus-visible,button.on{background:#fff;color:#000;outline:0}</style>
<h1>Cascade Path FX sound board</h1><p>Click a sound. These are the exact samples on the cartridge.</p>
<p><label><input type="checkbox" id="band">Play over the music</label><label><input type="checkbox" id="tiny" checked>Imitate a tiny speaker</label></p><main></main>
<script>const S=%s,B=%s,M="%s";let C,out,hp,duck,tune;
function pcm(b){const r=atob(b),n=r.length,a=C.createBuffer(1,n*6,48000),d=a.getChannelData(0);for(let i=0;i<n;i++)d.fill((r.charCodeAt(i)-128)/127,i*6,i*6+6);return a}
function route(){out.disconnect();hp.disconnect();if(tiny.checked){out.connect(hp);hp.connect(C.destination)}else out.connect(C.destination)}
function start(){if(C)return;C=new AudioContext({sampleRate:48000});out=C.createGain();out.gain.value=.7;hp=C.createBiquadFilter();hp.type="highpass";hp.frequency.value=600;duck=C.createGain();duck.connect(out);route()}
const tiny=document.getElementById("tiny"),band=document.getElementById("band");tiny.onchange=()=>{start();route()};
band.onchange=()=>{start();C.resume();if(tune){tune.stop();tune=null}if(band.checked){tune=C.createBufferSource();tune.buffer=pcm(M);tune.loop=true;tune.connect(duck);tune.start()}};
for(const [t,g] of Object.entries(B)){const h=document.createElement("h2"),d=document.createElement("div");h.textContent=t;d.className="g";for(const [k,w] of Object.entries(g)){const b=document.createElement("button");b.textContent=w;b.onclick=()=>{start();C.resume();const s=C.createBufferSource();s.buffer=pcm(S[k][0]);s.connect(out);s.start();b.classList.add("on");s.onended=()=>b.classList.remove("on");
if(S[k][1]){const n=C.currentTime,e=n+s.buffer.duration;duck.gain.cancelScheduledValues(n);duck.gain.setValueAtTime(1,n);duck.gain.linearRampToValueAtTime(.29,n+.008);duck.gain.setValueAtTime(.29,e);duck.gain.linearRampToValueAtTime(1,e+.18)}};d.append(b)}document.querySelector("main").append(h,d)}</script></html>'''

def main():
    import json,music
    assert {n for g in BOARD.values() for n in g}==set(BANK)
    out=Path(sys.argv[1]) if len(sys.argv)>1 else None
    if out:out.mkdir(parents=True,exist_ok=True)
    board={};total=0
    for name in BANK:
        raw=render(name);total+=len(raw)
        board[name]=(base64.b64encode(raw).decode(),name in LARGE)
        x=np.frombuffer(raw,'u1').astype(int)-128
        assert raw[-1]==128 and np.abs(x).max()>25,name
        print(f'{name:8} {len(raw):6,} B  {len(raw)/RATE:5.2f} s  peak {np.abs(x).max()/127:.2f}')
        if out:
            with wave.open(str(out/f'{name.lower()}.wav'),'wb') as f:
                f.setparams((1,1,RATE,0,'NONE','not compressed'));f.writeframes(raw)
    if out:
        band_=base64.b64encode(music.render(3)).decode()
        (out/'index.html').write_text(PAGE_HTML.replace('%s',json.dumps(board),1).replace('%s',json.dumps(BOARD),1).replace('%s',band_,1),encoding='utf-8')
    print(f'{len(BANK)} sounds, {total:,} bytes, {total/RATE:.1f} seconds')
if __name__=='__main__':main()

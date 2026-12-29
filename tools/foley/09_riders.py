"""09 RIDERS. Hooves, and then the place where the hooves were.

Far off, then on top of us with time gone thick, and on the cut to his face
nothing at all. He breathes through the rag, takes one more breath and keeps
it. What answers him is a lever. Every hoof that can be seen is on its picture.
"""
from stage import *

STRIDE=4.7;FEET=((0,1.),(.12,.9),(.43,.8),(.56,1.))   # when in the stride each hoof comes down, from the picture's own gallop
def strikes(phase,where,seconds):
    """(second, how far to the right of the middle, weight) of every hoof of one horse."""
    t=np.arange(0,seconds,.0005);out=[]
    for off,g in FEET:
        for i in np.flatnonzero(np.diff(np.floor(phase(t)-off))>0)+1:out.append((t[i],where(t[i]),g))
    return sorted(out)
def away(y,how):return far(np.pad(y,(0,SR//4)),how)
def slow(y,k):
    """Time goes thick: the same sound, longer and lower."""
    return np.interp(np.arange(0,len(y)-1,k),np.arange(len(y)),y)
def plunge(r,size=.9,k=.66,fall=.17):
    """A hoof into a foot of water, seen slowly."""
    body=struck(.16,[(430,.030,1.),(790,.024,1.),(1260,.014,.7)],.5,r)
    y=hard(join((0,splash(r,size),1.),(0,hard(body,2.4),.9)),2.);y*=np.exp(-span(len(y)/SR)[:len(y)]/fall)   # and it closes again, or the next one could not be heard
    return slow(join((0,y,1.),(.12,drops(r,.6,9),.16)),k)
def rag(r,seconds,out=True):
    """Breath through a cloth tied over the mouth. The cloth is sucked in, or it flutters."""
    x=span(seconds);u=x/seconds
    y=sweep(noise(r,seconds),(1050,860,640) if out else (720,980,1300),1.8)+.14*band(noise(r,seconds),1500,2900)
    flutter=1-.45*np.clip(np.sin(TAU*np.cumsum(25-9*u)/SR),0,1)*np.exp(-((u-.25)/.22)**2)
    return y*(flutter*np.sin(np.pi*u**.5)**1.4 if out else np.sin(np.pi*u**1.3)**1.6)
def leather(r,seconds=.3):
    return creaking(r,seconds,70,44,(620,1050,1720))
def brass(r):
    """An empty shell finds a stone."""
    ting=lambda f,g:struck(.12,[(f,.022,1.),(f*1.41,.014,.6)],.3,r)*g
    return lay(.36,(0,ting(2290,1.),1.),(.105,ting(2410,1.),.5),(.170,ting(2350,1.),.28))

def score(s):
    r=s.r
    def here(at,y,gain,end,note=''):
        """An event that is gone when the shot is."""
        y=np.asarray(y)[:round((end-at)*PICTURE)].copy();y[-96:]*=np.linspace(1,0,96)[-len(y):];s.at(at,y,gain,note)
    # 0-105. The ridge. The moon is empty and they are already coming.
    s.bed(0,106,lambda r,t:wind(r,t,700,1200,.35,.4),.07,rise=6,fall=1,note='night air on the ridge')
    s.bed(0,34,lambda r,t:far(gallop(r,t,4,1.6,.4),.6),.13,rise=8,fall=18,note='behind the hill')
    for i in range(3):
        x0=6.1+3.5*i+.6*np.sin(5*i)
        for t,x,g in strikes(lambda t:(7.2*t+1.9*i)/STRIDE+.481*i,lambda t:x0-7.2*t,2.6):
            if x>6.2 or x<-6.2:continue
            near=np.exp(-(x/3.4)**2)
            s.at(t*FPS,away(hoof(r,.4+.4*near),.60-.36*near),g*(.12+.62*near),f'rider {i+1}')
    for f,g in ((45.2,.12),(47.7,.14),(54.,.20),(56.7,.26),(64.,.55),(68.,.60),(70.8,.72)):s.at(f,away(hoof(r,.7),.30),g,'the last one, reined in')
    s.at(62.5,away(band(noise(r,.30),700,2300)*swell(.30,.05,.08),.3),.12,'dirt')
    s.at(79,away(ring(r),.30),.20,'bridle');s.at(84,away(horse(r),.35),.34,'he goes up, and blows')
    # 106-135. The ford lies still. Each beat sends a ring out over the moon, and each is stronger.
    s.bed(106,136,lambda r,t:river(r,t,.05),.07,rise=1,fall=1,note='hardly moving')
    for f,g in ((113,.32),(120.7,.50),(128.5,.78)):s.at(f,away(join((0,hoof(r,.2),1.),(.045,hoof(r,.2),.7)),.50),g,'through the ground')
    # 136-186. In it.
    s.bed(136,187,lambda r,t:river(r,t,.35),.07,rise=1,fall=.2,note='the ford, cut to pieces')
    for f,g,z in ((135.65,.95,1.),(150.9,.72,.85),(155.,.62,.8),(156.3,.34,.6),(160.8,.42,.7),(176.,.80,.9),(178.5,.40,.6),(180.1,.92,1.),(182.6,.60,.8)):
        here(f,plunge(r,z,fall=.30 if f<136 else .17),g,187,'hoof')
    here(163,slow(horse(r),.8),.34,187,'the second horse, his head in the moon')
    # 187-274. Him.
    s.bed(200,275,night,.042,rise=40,fall=1,note='the crickets try again')
    s.at(196,rag(r,.50,False),.17,'in')
    s.at(212,rag(r,.95),.30,'and out, as he turns');s.at(217,leather(r,.34),.13,'the saddle')
    s.at(251,rag(r,.52,False),.22,'in, and he keeps it')
    # 275-343. Somebody is awake.
    s.bed(275,324,lambda r,t:hearth(r,t,.45),.12,rise=1,fall=18,note='the last of the fire')
    click=struck(.07,[(1240,.010,1.),(2180,.008,.9),(3240,.005,.7)],.8,r)
    down=join((0,struck(.10,[(690,.014,.9),(1010,.020,1.),(1580,.015,1.),(2490,.010,.8),(3340,.006,.6)],1.,r),1.),(.022,click,.35))
    home=join((0,hard(struck(.20,[(590,.036,.9),(810,.032,1.),(1330,.026,1.),(2160,.016,.8),(3180,.009,.6)],1.2,r),2.4),1.),(.030,struck(.10,[(980,.012,1.),(2050,.010,.8)],.6,r),.5))
    slide=lambda t:band(noise(r,t),1500,3700)*swell(t,t*.8,.008)
    s.at(288.3,join((0,click,1.),(.010,slide(.11),.45)),.26,'the lever, thrown');s.at(292.1,room(r,hard(down,2.),.4,.18),.78,'open')
    s.at(298.2,slide(.11),.12);s.at(301.7,room(r,home,.6,.22),.97,'and home')
    s.at(324.5,brass(r),.20,'the empty, on a stone, in the dark')
    for h,(rate,at) in enumerate(((1.62,.10),(1.55,.42),(1.70,.71),(1.50,.88),(1.66,.27),(1.58,.60))):         # and here they come
        for t,_,g in strikes(lambda t:rate*t+at,lambda t:0*t,30/FPS):
            u=t*FPS/30;here(309+30*u,away(hoof(r,.3+.7*u),.62-.45*u),g*(.05+.90*u**1.8)*(1-.07*h),339,'hooves')
    s.music((0,.50),(60,.45),(100,.30),(107,.10),(134,.10),(137,.32),(186,.38),(187,0),(300.5,0),(304.5,.45),(338,.45),(339,0))

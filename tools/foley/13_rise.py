"""13 THE RISE. Two worlds with the roof of a lake between them.

Below, everything is dull and close, and even the band is far away. On picture
94 we are out, in air so clear that there are crickets in it. He breaks the
water, the crickets stop, and as long as he hangs there the world has nothing
to say but the drops he lets fall. The reel starts before we see the boy.
"""
from stage import *

def tail(r,push=1.):
    """One stroke, felt more than heard. push 0 idles, 1 means it."""
    n=.40-.20*push
    y=sweep(noise(r,n),(330,520+300*push,620+420*push,380),2.)*np.sin(np.pi*(span(n)/n)**.7)**1.6
    return darken(y,(1100,1300,1100))
def gulp(r):
    """The fly is gone."""
    return join((0,struck(.06,[(690,.010,1.),(1130,.007,.8),(1720,.003,.3)],.2,r),1.),(.012,bubble(760,.10,-.6),.9),(.070,bubble(520,.05,.9),.5))
def smack(r,size):
    """A wet flank on flat water, and what it throws up."""
    slap=band(noise(r,.09),520,2600)*swell(.09,.0015,.016)+.8*struck(.09,[(430,.018,.8),(780,.014,1.),(1290,.008,.6)])
    return hard(join((0,slap,1.),(.006,splash(r,size),.9)),2.4)
def drip(r,pitch):
    """One drop on still water, near enough to hear it close."""
    y=join((0,struck(.012,[(2500,.0015,.6)],.7,r),.45),(.006,bubble(pitch,.055,.55),1.),(.006+r.uniform(.055,.085),bubble(pitch*1.45,.035,.6),.32))
    return room(r,y,.28,.16,700,2600)
def run(r,seconds,a,b):
    """The ratchet of a reel, a clicks a second to begin with and b at the end."""
    y=np.zeros(round(seconds*SR));t=0.
    while t<seconds-.01:
        u=t/seconds;y+=lay(seconds,(t,struck(.016,[(1720,.0026,1.),(2640,.0022,.9),(3480,.0012,.5)],.45,r),r.uniform(.75,1)))
        t+=r.normal(1,.03)/(a*(b/a)**u)
    return y
def pat(r):
    """A hand on a woollen shoulder."""
    return join((0,struck(.09,[(470,.017,.8),(720,.015,1.),(1060,.011,.8)],.05,r),1.),(0,band(noise(r,.10),650,2100)*swell(.10,.004,.020),.8))

def score(s):
    r=s.r
    # 0-93. Under the lake. His tail beats are the picture's own, and they come faster.
    s.bed(0,94,under,.24,rise=7,fall=.2,shape=[(0,.8),(60,.8),(93,1.)],note='the deep')
    beat=(8.4,25.1,41.8,56.4,65.4,71.8,76.8,81.1,84.7,88.,90.9)
    for i,f in enumerate(beat):
        p=max(0,(f-45)/46);s.at(f-2,tail(r,p),.16+.40*p,'tail' if i else 'he comes in')
    s.at(38,join((0,struck(.03,[(1180,.005,1.),(1840,.003,.5)],.2,r),.7),(.02,bubble(880,.09,.8),1.)),.32,'something small lands on the roof; he turns')
    s.at(90.5,gulp(r),.62,'taken')
    s.y[94*PICTURE-60:94*PICTURE]*=np.linspace(1,0,60);s.y[94*PICTURE:]=0      # and not one sample of it above the water
    # 94-185. The lake, evening. No band.
    s.bed(94,101,night,.10,rise=.2,fall=.4,note='six pictures of air, and crickets')
    s.at(100.5,smack(r,.65),.76,'out')
    s.at(104,drops(r,.55,9),.24,'it falls off him')
    for f,p,g in ((120,1240,.32),(126,860,.30),(134,1480,.25),(143,1020,.24),(153,1290,.18)):s.at(f,drip(r,p),g,'a drop, slow as he is')
    s.at(169,smack(r,.8),.74,'and back');s.at(177,drops(r,.42,7),.24)
    # 186-274. The bank. The reel first, then the picture of it.
    s.at(186,run(r,.80,98,42),.66,'the line runs, eight pictures early')
    s.bed(196,275,night,.07,rise=24,fall=8,note='they have started again')
    s.at(206,creaking(r,.42,34,88,(820,1490,2480)),.26,'the rod, at its lowest')
    s.at(220.5,far(smack(r,.3),.22),.18,'up again, small, or his hand would not be heard')
    s.at(222,pat(r),.72,'his father\'s hand')
    s.at(230,run(r,.55,88,60),.50,'he takes more')
    s.at(258,far(smack(r,.5),.18),.34,'down')
    s.at(261,run(r,.40,46,15),.42,'and slower')
    s.music((0,.32),(60,.28),(90,.10),(93,0),(186,0),(196,.70),(222,.62),(232,.75),(275,.95))

"""04 CHIMNEY ROCK. How big it is, by how little you can hear.

Close to them there is a man's step and a child's step, taking turns. The lens
opens and the hill takes every sound they make. From the ground the eagle is one
far cry. From the top the whole train is one far bell. Between them only air.
"""
from stage import *

def stroke(r):
    """The one beat that carries him: air pushed down, felt more than heard, and the feathers after it."""
    n=.62;x=span(n)
    push=sweep(noise(r,n),(420,760,980,640,430),1.5)*np.sin(np.pi*np.minimum(x/.44,1))**2.2
    deep=np.sin(TAU*np.cumsum(np.interp(x,(0,.2,.45),(170,290,150)))/SR)*np.exp(-((x-.20)/.075)**2)
    vanes=band(noise(r,n),1300,3000)*(.55+.45*np.sin(TAU*31*x))*np.exp(-((x-.30)/.070)**2)
    return hard(push+1.1*deep,2.2)+.13*vanes
def unfold(r):
    """Two wings shaken open, wrist first, then the hands."""
    n=.40;x=span(n)
    air=sweep(noise(r,n),(700,1250,1750,1150),1.2)*np.sin(np.pi*np.minimum(x/.36,1))**1.5
    quill=lambda r:struck(.02,[(r.uniform(900,1900),.0035,1.)],.8,r)
    return air/np.abs(air).max()+.55*often(r,n,52,quill,.5,.3)*np.exp(-((x-.13)/.075)**2)
def talons(r,seconds=.22):
    """Claws finding their hold on clay and stone."""
    grain=lambda r:struck(.02,[(r.uniform(1300,2900),.0028,1.)],1.,r)
    return often(r,seconds,46,grain,.5,.2)*np.sin(np.pi*span(seconds)/seconds)**.6

def cry(r):
    """One falling cry, gone before it is finished."""
    y=eagle(r,1.0);return y*np.exp(-2.1*np.linspace(0,1,len(y)))

def score(s):
    r=s.r
    # 0-84. On the ridge with them. He and she step in turn, 18 pictures to a stride.
    s.bed(0,100,team,.13,rise=8,fall=30,shape=[(0,1),(60,.9),(84,.4),(100,0)],note='the lead oxen')
    for f in (18,36,54):s.at(f,footfall(r,'dirt'),.52,'Jonah')
    for f in (8,26,44.6):s.at(f,footfall(r,'grass'),.40,'Ida, half his weight')
    s.at(63,far(footfall(r,'grass'),.4),.20,'Ida, going');s.at(72,far(footfall(r,'dirt'),.5),.24,'Jonah, going')
    s.at(30,ring(r),.24,'the yoke')
    s.bed(34,118,wagon,.24,rise=24,fall=20,shape=[(34,.3),(70,1),(86,.55),(104,.16),(118,0)],note='the train comes into the picture, and is lost in it')
    # 64-155. The lens opens. The country was there all the time.
    s.bed(0,156,lambda r,t:wind(r,t,700,1250,.8,.3),.13,rise=20,fall=.3,shape=[(0,.35),(58,.4),(112,1),(155,.9)],note='open country')
    s.at(119,far(cry(r),.45),.22,'from the top of it, before we are up there')
    # 156-195. On the ledge. Thinner air, and them, very small.
    s.bed(156,287,lambda r,t:wind(r,t,950,1800,.8,.3),.12,rise=.3,fall=12,
          shape=[(156,.8),(188,.7),(196,.35),(205,0),(221,0),(228,.6),(250,1.),(275,.9),(287,.6)],note='the air up there. It waits while he does')
    s.at(158.5,far(sounds.oxbell(r),.35),.26,'the lead ox. He looks down')
    s.at(185,talons(r,.26),.40,'he settles, he crouches');s.at(193.6,talons(r,.10),.60,'and lets go')
    # 196-240. He opens, he hangs there, and then the one beat.
    s.at(195.6,unfold(r),.44,'both wings')
    s.at(219.6,stroke(r),.95,'one beat')
    s.at(231,wing(r,1.1),.24,'half shut again')
    s.at(250,far(sounds.oxbell(r),.45),.17,'over them, and on')
    s.music((0,.72),(60,.78),(108,1.),(117,.85),(124,.38),(150,.42),(156,.30),(184,.24),(197,0),(221,0),(233,.85),(248,1.),(286,1.))

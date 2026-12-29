"""10 THE COLUMBIA. The river takes them, and it takes the sound with them.

There is roar in every picture until the raft goes behind the wave. Then there
is none at all, no river and no band, for fifty pictures. What comes back first
is the smallest thing on board: the lantern, whose squeak we learned while it
was still day. It squeaks where it hangs farthest out, at 117 and 218, once more at
246 as they go, and at 316, when it is the only light in the world.
"""
from stage import *

def blow(r,size=1.,drive=7.):
    """Logs take a weight. stage.thud lies below 500 Hz; this one gets out of the speaker."""
    p=[(262,.055,.7),(437,.050,.9),(668,.046,1.),(905,.038,1.),(1310,.024,.8),(2060,.011,.6)]
    y=hard(struck(.30*size,[(f/size*r.uniform(.97,1.03),t*size,a) for f,t,a in p],.8,r),drive)
    return y*np.exp(-span(len(y)/SR)/(.075*size))      # driven hard, then stopped short, or it would ring like a drum
def gorge(y):
    """Two walls of basalt hand it back, darker each time."""
    y=np.concatenate([y/np.abs(y).max(),np.zeros(round(1.25*SR))]);out=y.copy()
    for at,g,cut in ((.29,.42,2200),(.55,.28,1500),(.84,.17,1100),(1.15,.10,900)):
        i=round(at*SR);out[i:]+=g*2.2*darken(y,(cut,cut))[:len(y)-i]
    return out
def crutch(r):
    """The long oar turns over in its fork."""
    return join((0,creaking(r,.16,60,95,(720,1290,2150)),.35),(.15,struck(.12,[(610,.020,1.),(980,.016,1.),(1620,.009,.7),(2480,.005,.4)],.6,r),1.))
def squeak(r,seconds,a,b):
    """Wire turning in an iron eye. Quick enough to have a pitch, rough enough not to be a bird."""
    x=np.zeros(round(seconds*SR));at=0.
    while at<seconds:
        u=at/seconds;x[int(at*SR)]=r.uniform(.75,1)*np.sin(np.pi*min(1,u+.06))**.7
        at+=r.normal(1,.025)/(a*(b/a)**u)
    y=np.zeros(len(x))
    for f,g in ((1240,1.),(2080,.85),(2960,.5)):
        k=np.exp(-np.pi*260/SR);y+=g*signal.lfilter([1-k],[1,-2*k*np.cos(TAU*f/SR),k*k],x)
    return y
def lantern(r):
    """The handle, out and back, and a pane that is loose."""
    pane=struck(.09,[(2230,.014,1.),(3390,.010,.5),(1460,.009,.6)],.3,r)
    return join((0,squeak(r,.17,330,470),1.),(.23,squeak(r,.15,430,300),.65),(.37,pane,.30))
def comber(r,seconds):
    """A hill of water that has not fallen yet: more weight than hiss."""
    return moving(noise(r,seconds),drift(r,seconds,1.2,520,760),1.4)+.5*moving(noise(r,seconds),drift(r,seconds,2.,1150,1700),1.1)*drift(r,seconds,7,.4,1)
def white(r,seconds):
    """Inside it."""
    y=band(noise(r,seconds),650,3700)*drift(r,seconds,15,.35,1)
    return hard(y+.6*moving(noise(r,seconds),drift(r,seconds,5,560,1100),1.5),1.5)

def score(s):
    r=s.r
    # 0-99. From the top of the wall. Water a long way down, and one piece of wood.
    s.bed(0,100,lambda r,t:far(river(r,t,.8),.55),.20,rise=8,fall=.2,note='the river, a long way down')
    s.at(36.3,gorge(crutch(r)),.60,'the oar turns over, and the walls hand it back')
    s.at(83.3,gorge(crutch(r))[:round(16.6*PICTURE)],.56,'and again, until the cut')
    # 100-157. On the logs. Everything is wet and next to you.
    s.bed(100,159,lambda r,t:river(r,t,.6),.32,rise=.2,fall=2,shape=[(100,1),(109,.75),(115,.30),(123,.30),(132,.55),(150,.45),(159,.2)],note='rapids, at arm\'s length')
    s.at(107,blow(r,.9,2.5),.38,'the logs knock');s.at(117,lantern(r),.50,'the lantern: remember it')
    s.bed(116,159,comber,.66,rise=20,fall=.6,shape=[(116,.10),(124,.22),(134,.55),(146,.9),(151,1.),(157,.22),(159,.2)],note='it stands up, and holds its breath')
    s.at(137,hard(creaking(r,.75,20,44,(660,1240,2250)),4.),.78,'the bow goes down')
    # 158-230. It falls.
    s.at(159,splash(r,1.),.95,'on the bow');s.at(159.5,blow(r,1.2),.72)
    s.bed(160,210,white,.62,rise=1,fall=14,shape=[(160,1.),(172,.85),(188,.55),(198,.28),(210,.1)],note='it runs the length of her')
    s.at(172,blow(r,1.),.42,'the load');s.at(183,blow(r,.85),.30)
    s.at(197,drops(r,.9,16),.26,'it runs off them');s.at(217.5,lantern(r),.48,'still burning')
    s.bed(208,231,comber,.60,rise=12,fall=.2,shape=[(208,.10),(219,.16),(224,.5),(231,1.)],note='the next one, which is worse')
    s.bed(196,231,lambda r,t:river(r,t,.6),.18,rise=6,fall=.2,shape=[(196,1),(207,.7),(214,.35),(224,.35),(231,.8)])
    # 231-263. From the bank. All of it small, and closing.
    s.bed(231,264,lambda r,t:darken(river(r,t,.9),(1500,1300,800,460)),.28,rise=.2,fall=9,shape=[(231,1.),(243,.85),(247,.6),(251,.9),(264,.5)],note='the river shuts over them')
    s.at(246,far(lantern(r),.16),.31,'the last of her')
    # 264-313. Nothing. Not one sample.
    s.at(315.5,lantern(r),.42,'a light')
    s.at(322,bubble(1180,.06),.17,'water runs off it')
    # 324-386. She comes up through the top of it, and there is a sky.
    s.bed(325,332,lambda r,t:sweep(noise(r,t),(480,700,1500),1.2),.40,rise=7,fall=.6,note='from below')
    s.at(331,splash(r,1.),.92,'out');s.at(332,blow(r,1.),.74)
    s.bed(331,387,lambda r,t:darken(river(r,t,.8),(900,3600,6000,6000)),.42,rise=1,fall=12,shape=[(331,1.),(346,.85),(356,.5),(370,.34),(387,.22)],note='and the whole river is back')
    s.at(341,blow(r,1.),.46,'the logs come down on the back of it');s.at(352,drops(r,.9,16),.30,'the wave runs off her')
    s.at(359.3,gorge(crutch(r)),.50,'he has the oar again')
    s.music((0,.85),(96,.75),(108,.55),(140,.32),(156,.22),(200,.26),(231,.36),(244,.30),(261,0),(332,0),(340,.18),(353,.72),(367,1.),(387,1.))

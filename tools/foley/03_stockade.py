"""03 STOCKADE. The gate is a lid, and the music is on the other side of it.

Outside there is only storm. The band is small and shut in, and it comes out
over the ground with the light. When the last picture goes black it all holds
its breath once more, and the light that crosses Ida's face lets it go.
"""
from stage import *

def swing(t):
    """How far the leaves have turned, 0..1, seconds after the cut. The curve is the picture's own."""
    u=np.clip((t+.10)/3.55,0,1);return u*u*u*(u*(u*6-15)+10)
def leaves(r,seconds,late=0.):
    """Two tons of pine on iron pins. They stick and slip as fast as they turn, and stop when they stop."""
    x=span(seconds)+late;v=np.gradient(swing(x),1/SR)*3.55/1.875      # 0..1, the speed of the leaf
    y=np.zeros(len(x))
    for body,most,g in (((505,880,1460),58,1.),((640,1190,2050),41,.6)):   # two hinges that do not agree
        turn=np.cumsum((5+most*v**1.3)*(1+.10*drift(r,seconds,5,-1,1)))/SR
        hit=np.flatnonzero(np.diff(np.floor(turn))>0);k=np.zeros(len(x));k[hit]=r.uniform(.55,1,len(hit))*(.25+.75*v[hit])
        for f,a in zip(body,(1,.75,.4)):
            q=np.exp(-np.pi*70/SR);y+=g*a*signal.lfilter([1-q],[1,-2*q*np.cos(TAU*f/SR),q*q],k)
    y/=np.abs(y).max()
    snow=moving(noise(r,seconds),560+420*v,1.5)*drift(r,seconds,7,.3,1)*v   # and they push the snow in front of them
    return hard(y+.045*snow,3.4)
def slam(r,size=1.):
    """One heavy blow. The deep part is for good loudspeakers, the rest is what a small one can say of it."""
    planks=struck(.42*size,[(262/size,.080*size,.45),(561/size,.080*size,1.),(822/size,.065*size,1.),(1210/size,.036*size,.7)],.4,r)
    return join((0,hard(planks,3.2),1.),(0,thud(r,.50*size),.7),(.003,band(noise(r,.09),700,2200)*swell(.09,.002,.018),.25))
def bar(r):
    """The beam comes out of its irons and is let fall."""
    iron=struck(.10,[(930,.016,1.),(1840,.012,.8),(2760,.007,.5)],.5,r)
    return join((0,iron,.45),(.045,slam(r,.85),1.),(.125,iron,.18),(.19,slam(r,.7),.38))
def summons(r):
    """The small bell over a fort gate, across half a mile of snow."""
    return far(struck(1.3,[(587.33,.32,.6),(1174.7,.30,1.),(1398,.16,.3),(1762,.14,.45),(2349,.09,.3)],.1,r),.22)

def score(s):
    r=s.r
    # 0-118. Out in it.
    s.bed(0,126,lambda r,t:wind(r,t,700,1500,.55,.45),.13,rise=8,fall=10,shape=[(0,.8),(36,1),(54,.6),(96,.6),(108,1),(126,.7)],note='the storm')
    s.bed(0,119,lambda r,t:wagon(r,t,.62,.75),.11,rise=8,fall=2,note='the wagon, slower than it was')
    s.bed(0,119,lambda r,t:far(canvas(r,t,.45),.30),.10,rise=4,fall=3,note='the flag')
    s.at(57,summons(r),.30,'somebody hangs out a lamp and rings them in')
    s.at(86,summons(r),.26,'and one in the blockhouse')
    s.at(110,far(latch(r),.30),.50,'iron, behind the palings')
    # 119-262. At the gate.
    s.at(121,room(r,bar(r),.35,.22),.88,'the bar is off')
    s.bed(119,215,lambda r,t:wind(r,t,700,1300,.35,.3),.13,rise=1,fall=22,shape=[(119,1),(150,.9),(190,.4),(215,.2)],note='less and less of it')
    s.bed(127,202,lambda r,t:leaves(r,t,8/FPS),.74,rise=6,fall=7,shape=[(127,1),(192,1),(195,0)],note='the leaves')
    s.at(194,hard(room(r,slam(r,1.05),.5,.28),1.8),.96,'home against the posts, as the last lit edge goes')
    s.bed(146,263,lambda r,t:hearth(r,t,.8),.17,rise=50,fall=1,note='the yard fire')
    s.at(203.3,join((0,creaking(r,.16,60,85,(1180,1900,2700)),.7),(.15,clank(1120,.12,.7),1.)),.20,'he holds the lantern up')
    # 263-350. What it does to her face.
    s.at(284,breath(r,.42,False),.20,'the light gets to her')
    s.bed(278,351,lambda r,t:hearth(r,t,.7),.15,rise=16,fall=14,note='the fire, near enough to feel')
    s.at(311,breath(r,.75),.17,'and she lets it out')
    s.music((0,.45),(100,.36),(118,.20),(122,.10),(146,.12),(200,.42),(215,.60),(258,.60),(263,.03),(279,.03),(290,.85),(302,1.),(350,1.))

"""07 EMBERS. The fire falls asleep before she does.

Loud and near at first, then it climbs with the sparks: each crackle is a little
higher and rings a little longer than the last, until they are stars. After that
everything gets softer, the fiddle too, and what is left is a child's breath.
"""
from stage import *

# The notes of the sky, in the key of Auld Lang Syne as the band plays it.
SKY=(1568.,1864.7,2093.,2489.,2793.8,3136.)
def coals(r,seconds,talk=.5,pops=6):
    """New here. A fire you sit beside: more breath than crackle, so it can be soft."""
    y=moving(noise(r,seconds),drift(r,seconds,3,430,900),1.4)*drift(r,seconds,8,.42,1)**1.2
    def pop(r):return struck(.025,[(r.uniform(1100,2900),r.uniform(.0015,.004),1.)],1.1,r)
    return y+2.2*talk*often(r,seconds,pops,pop,.9,.1)
def ascend(r,seconds):
    """New here. Sparks that leave as crackle and arrive as stars."""
    y=np.zeros(round(seconds*SR));t=0.
    while t<seconds-.3:
        u=t/(seconds-.3);f=r.choice(SKY) if r.uniform()<u**1.5 else r.uniform(1100,3000)
        ring=.0018+.060*u**2.4
        s=struck(.02+5*ring,[(f,ring,1.),(f*1.51,ring*.4,.3*(1-u))],1.3*(1-u)**1.5,r)
        y+=lay(seconds,(t,s*np.minimum(np.arange(len(s))/SR/(.0004+.003*u),1),r.uniform(.35,1)*(1-.62*u)))
        t+=r.uniform(.5,1.5)/(34-28*u**.6)
    return y
def flare(r):
    """New here. The fire draws breath when it is stirred."""
    n=1.1;x=span(n)
    return sweep(noise(r,n),(420,760,1240,900,600),1.1)*swell(n,.20,.30)*(1+.4*np.sin(TAU*11*x+np.sin(TAU*3*x)*2))
def knot(r):
    """New here. One knot of pine lets go."""
    return join((0,struck(.05,[(1480,.0065,1.),(2650,.0040,.8)],1.4,r),1.),(.021,struck(.03,[(1120,.005,1.)],1.,r),.45),(.052,struck(.03,[(1900,.004,1.)],1.,r),.22))
def sigh(r,seconds):
    """New here. A small chest, asleep. Darker than the stage's breath, or it would only hiss."""
    u=span(seconds)/seconds
    return (sweep(noise(r,seconds),(1500,1250,960,760),4)+.45*sweep(noise(r,seconds),(2500,2200,1800),3))*np.sin(np.pi*u**.6)**1.6

def score(s):
    r=s.r
    # 0-109. The fire, an arm's length away. He stirs it, and we go up with what flies out.
    s.bed(0,102,lambda r,t:coals(r,t,.9,15),.36,rise=2,fall=24,shape=[(0,.95),(29,.80),(31,.4),(38,1),(52,.8),(84,.16),(102,0)],note='the fire, close')
    s.at(30,thud(r,.75),.85,'the stick goes in and a log gives way')
    s.at(33,flare(r),.42,'it draws breath')
    s.at(31,ascend(r,2.7),.46,'sparks, then stars')
    # 84-262. Nothing up here but the night. Then down to the camp, where the band is a man with a fiddle.
    s.bed(84,286,night,.040,rise=30,fall=24,shape=[(84,1),(140,1),(176,.6),(262,.6),(286,0)],note='two crickets')
    s.bed(138,263,lambda r,t:far(coals(r,t,.5,7),.3),.095,rise=30,fall=1,note='the same fire, across the camp, a little before we see it')
    s.at(213,far(cloth(r,.75),.4),.12,'the child settles, the shawl goes round her')
    # 262-396. Her face.
    s.bed(262,392,lambda r,t:coals(r,t,.35,3),.090,rise=1,fall=24,shape=[(262,1.5),(276,1),(320,.85),(372,.6),(392,.5)],note='the fire, low, and near again on the cut')
    s.at(282,knot(r),.58,'a knot pops, and she looks once more')
    s.at(309,sigh(r,.85),.145,'she lets go')
    s.at(331,far(cloth(r,.50),.25),.13,'her mother bends over her')
    s.at(366,sigh(r,.80),.105,'asleep')
    s.music((0,.45),(60,.45),(104,.60),(150,.70),(184,.84),(240,.76),(262,.58),(316,.44),(364,0),(395,0))

"""14 BUCK. A bird sings until the lock clicks.

One small sound of iron, and the bird, the band and the buck's own breath stop
together. Everything after it is held. He lets the air go instead of the ball,
the buck is over and away, and in the light at the end the bird begins again.
"""
from stage import *

def bird(r,*notes):
    """A robin somewhere up in the timber. notes: (second, from, by way of, to, length)."""
    y=np.zeros(round((notes[-1][0]+notes[-1][4]+.30)*SR))
    for at,a,b,c,d in notes:
        u=span(d)/d;f=np.where(u<.5,a+(b-a)*u*2,b+(c-b)*(u*2-1))
        s=np.sin(TAU*np.cumsum(f)/SR)*np.sin(np.pi*u)**.8;i=round(at*SR);y[i:i+len(s)]+=s*r.uniform(.8,1)
    return far(y,.22)
def steam(r,seconds):
    """A large animal breathes out into the cold."""
    u=span(seconds)/seconds
    return (sweep(noise(r,seconds),(980,800,620),2.)+.22*band(noise(r,seconds),1500,3200))*np.sin(np.pi*u**.45)**1.4
def cocked(r):
    """The lock drawn back one notch. Small, and there is nothing else like it in a wood."""
    return hard(join((0,struck(.05,[(1540,.007,1.),(2480,.006,.9),(3380,.003,.6)],.6,r),.6),(.040,struck(.12,[(870,.014,.8),(1930,.013,1.),(2890,.010,.8),(3560,.006,.5)],.8,r),1.)),2.)
def hooves(r,weight=1.):
    """Two hooves, all of him behind them, into turf."""
    one=lambda k:hard(struck(.24,[(290,.055,.5),(590,.060,1.),(880,.050,1.),(1340,.028,.8)],.4,r),3.2)*k
    turf=band(noise(r,.20),700,2600)*swell(.20,.004,.035)
    return join((0,one(1.),1.),(.035,one(1.),.8*weight),(.004,turf,.45))
def pulse(r):
    """His own heart, from inside, but high enough for this speaker."""
    beat=lambda f:hard(struck(.18,[(f,.040,1.),(f*2.04,.036,1.),(f*3.1,.024,.8)],.08,r),2.6)
    return join((0,beat(236),1.),(.19,beat(282),.7))

def score(s):
    r=s.r
    # 0-111. The clearing. All is well.
    s.bed(0,112,lambda r,t:wind(r,t,700,1000,.25,.35),.055,rise=10,fall=1,shape=[(0,1),(58,1),(62,.65),(112,.65)],note='air in the tops of the trees')
    s.at(4,bird(r,(0,2100,2850,2350,.10),(.13,2650,2250,2800,.09),(.25,1950,2950,2450,.13)),.12,'a robin')
    s.at(27,bird(r,(0,2300,3050,2550,.09),(.12,2800,2350,2850,.09),(.24,2050,3000,2050,.16)),.12)
    s.at(20,brush(r,.62),.10,'what we took for branches');s.at(47,steam(r,13.5/FPS),.30,'his breath')
    s.at(50.5,bird(r,(0,2100,2850,2350,.10),(.13,2650,2250,2800,.09))[:round(9*PICTURE)],.12,'it begins again, and does not finish')
    s.at(59.5,cocked(r),.58,'the lock. An ear goes round to it')
    s.at(77.5,cocked(r),.68,'and the second notch. Now the head')
    s.at(91.5,steam(r,.62),.22,'once more, into the cold')
    # 112-186. Behind the sight, and then inside.
    s.at(114,breath(r,.50,False),.24,'he fills his chest and keeps it')
    s.at(132,pulse(r),.50);s.at(151,pulse(r),.40);s.at(140.5,cloth(r,.28),.16,'the barrel comes down')
    s.at(158,breath(r,.66),.24,'and lets it go')
    s.at(183,blow(r),.95,'the buck has decided first')
    # 187-280. Over, and gone.
    s.at(188,brush(r,.50),.66,'out of the timber')
    s.at(205.5,hooves(r),.86,'he drives off')
    s.at(243.3,hooves(r,.8),.88,'fore feet');s.at(248.4,hooves(r),.97,'and hind, and the turf flies')
    for f,g in ((262.3,.26),(267,.34),(273,.28)):s.at(f,footfall(r,'dirt'),g,'a clod comes down')
    s.at(264.5,far(np.pad(hooves(r),(0,SR//4)),.60),.26,'he is a long way off already')
    s.bed(187,281,lambda r,t:wind(r,t,700,1000,.25,.35),.055,rise=2,fall=12,note='the same air')
    s.at(255,bird(r,(0,2300,3050,2550,.09),(.12,2800,2350,2850,.09),(.24,2050,3000,2050,.16),(.50,2100,2850,2350,.10),(.62,1950,2950,2300,.16)),.12,'the robin')
    s.music((0,.50),(59,.42),(60,0),(186,0),(193,.45),(204,.60),(210,1.),(281,1.))

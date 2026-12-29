"""01 WESTBOUND. The bell of home, every second bar, and each stroke is farther away.

Five strokes: his hat, his eyes, her hand on the flower, the flower lifted, and
the last one quite alone, with the band gone. A sixth is due at 331. It does not
come. The band stands in its place, and from then on the bell they follow is the
tin one on the ox. (The last film can answer: the bell is an A, 880 Hz.)
"""
from stage import *

def home(r,how):
    """The bell of a small church. how is the distance, 0 the yard, 1 the horizon."""
    return far(bell(r,880,2.1),how)
def tin(r):
    """What hangs on an ox: one swing, and the clapper falling back."""
    return join((0,sounds.clank(587.33,.34,1.5),1.),(.20,sounds.clank(561,.26,1.2),.35))
def strain(r,seconds,slow=12,fast=52,body=(560,1090,1830)):
    """Wood under a load that only grows."""
    y=creaking(r,seconds*1.6,slow,fast,body)[:round(seconds*SR)]
    return y/np.abs(y).max()*np.linspace(.4,1,len(y))
def roll(r,seconds):
    """An iron tyre gets going on dirt. Faster is brighter and louder."""
    u=span(seconds)/seconds
    grit=moving(noise(r,seconds),620+680*u,1.4)*drift(r,seconds,13,.15,1)**1.5*(.12+.88*u)
    return .6*grit/np.abs(grit).max()+strain(r,seconds,11,40,(540,1080,1820))
def hoop(r):
    """One rib of the cover, close to the ear."""
    return creaking(r,.30,38,74,(760,1370,2250))
def knock(r,size=.7):
    """A spoke comes round to the bottom and takes the load."""
    return hard(timber(r,size,1.2),2.6)
def passing(r,seconds):
    """The wagon out of the dark, past us and away."""
    return darken(wagon(r,seconds,.95,.7),(1100,5200,9000,5200,2600,1900,1500))

def score(s):
    r=s.r
    # 0-102. Before sunrise. The light finds his hat, then goes round his face.
    s.bed(0,52,night,.055,rise=5,fall=14,note='crickets, until the light is on his cheek')
    s.at(8,home(r,.30),.50,'first stroke, first light on his hat')
    robin=sounds.dawn(r)
    s.at(46,robin[:round(.40*SR)],.055,'one bird, now that he can be seen')
    s.at(58.5,robin[round(.51*SR):round(.72*SR)],.045)
    s.at(72.8,home(r,.42),.42,'second stroke, and he lifts his eyes')
    s.at(82,breath(r,.55,False),.12,'he breathes in')
    # 103-186. The wheel strains, gives at 116, and turns faster and faster.
    s.at(95,strain(r,.68,18,64),.85,'the strain, ahead of the cut')
    s.at(116.4,thud(r,.75),.62,'it gives')
    s.bed(117,188,roll,.52,rise=4,fall=1.5,shape=[(117,.5),(134,.55),(144,.38),(152,.55),(182,1),(188,.9)],note='iron on dirt, getting going')
    s.at(129,cloth(r,.32),.13,'a sleeve')
    s.at(137.5,home(r,.54),.27,'third stroke, her hand closes')
    s.at(147.6,struck(.05,[(980,.007,1.),(2150,.004,.8)],1.1,r),.58,'the stem gives')
    for f,g in ((153.3,.36),(168.7,.42),(180.5,.50)):s.at(f,knock(r),g,'a spoke takes the load')
    # 187-308. Under the hoops. The road is outside now, the wood and the cloth are near.
    s.bed(187,264,lambda r,t:darken(wagon(r,t,.85,.8),(2300,)*2),.18,rise=1,fall=16,shape=[(187,1),(197,.9),(202,.4),(216,.45),(228,.9),(244,.8),(264,.3)],note='the wagon from inside')
    s.bed(187,262,lambda r,t:canvas(r,t,.22),.12,rise=1,fall=16,shape=[(187,1),(198,.9),(203,.3),(214,.5),(226,1),(262,.8)],note='the cover')
    s.at(187.6,hoop(r),.42,'a hoop complains as they settle in');s.at(232,hoop(r),.38,'and again when the bed dips')
    s.at(202.1,home(r,.64),.27,'fourth stroke, she lifts the flower')
    s.at(217,cloth(r,.30),.12)
    s.at(266.8,home(r,.78),.24,'the last one, alone')
    # 309-452. Two people walking, every step where the foot comes down. Then all of it.
    s.bed(300,453,grass,.08,rise=9,fall=12,shape=[(300,.7),(330,1),(380,.8),(452,.7)],note='open country, ahead of the cut')
    for f,g in ((314.5,.36),(328.1,.38),(341.8,.34),(355.5,.26),(369.1,.18)):s.at(f,footfall(r),g,'Ada')
    for f,g in ((319.5,.40),(331.1,.42),(342.7,.38),(354.3,.30),(365.9,.22)):s.at(f,footfall(r,'dirt'),g,'Ida')
    s.bed(366,453,passing,.42,rise=14,fall=12,shape=[(366,.3),(384,.95),(389,1),(395,.40),(400,.45),(407,.9),(414,.75),(432,.48),(452,.40)],note='the wagon comes past and gets small')
    s.at(396.1,tin(r),.62,'where a stroke would have been');s.at(428.4,far(tin(r),.25),.34,'farther')
    s.music((0,.28),(36,.55),(100,.55),(104,.36),(186,.5),(230,.45),(262,0),(300,0),(309,.26),(331,.95),(360,.95),(388,.75),(440,.85),(452,.6))

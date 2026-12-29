"""15 SPOKE. The wood warns three times, and nobody can stop the wheel.

Each crack is nearer the heart than the last, and the band shrinks from them.
When the wagon is down there is only a hoop looking for a place to lie, and then
three small steps in a silence with nothing else in it, not even music.
"""
from stage import *

def strain(r,seconds,slow=16,fast=60,body=(560,1090,1830)):
    """Wood under a load that only grows."""
    y=creaking(r,seconds*1.6,slow,fast,body)[:round(seconds*SR)]
    return y/np.abs(y).max()*np.linspace(.35,1,len(y))
def grind(r,seconds):
    """Iron climbs granite."""
    return moving(noise(r,seconds),np.linspace(1250,1900,round(seconds*SR)),2.2)*drift(r,seconds,34,.05,1)**2
def bucket(r):
    """Tin on its hook."""
    return join((0,sounds.clank(910,.16,1.2),1.),(.11,sounds.clank(870,.13,1.),.5),(.25,sounds.clank(900,.12,.8),.28))
def crack(r,size=.5):
    """The spoke itself: one hard edge, the length of the wood behind it, and the run of the grain."""
    edge=band(noise(r,.05),900,3800)*np.exp(-span(.05)/.0045)
    return hard(join((0,edge,1.),(.002,timber(r,size,1.5),.8),(.030,edge,.55),(.055,tear(r,.12),.35)),3.2)
def drop(r):
    """One wheel back on the ground, with the load on it."""
    return hard(join((0,timber(r,1.3,1.),.8),(0,timber(r,.72,1.),1.),(.003,band(noise(r,.2),650,2300)*swell(.2,.003,.035),.6),(.062,timber(r,.6,1.),.35)),3.2)
def crash(r):
    """Two thousand pounds come down through the wheel. The weight is in the overtones."""
    return hard(join((0,timber(r,1.6,1.2),.8),(0,timber(r,.8,1.2),1.),(.003,band(noise(r,.6),600,2700)*swell(.6,.004,.11),.9),(.070,timber(r,.95,1.2),.7),(.125,timber(r,.7,1.2),.5),(.20,timber(r,.85,1.2),.35)),4.)
def tyre(r,down=0.):
    """The iron hoop, once round its rim. down 0 on edge, 1 flat."""
    n=.34;f=1+.10*down
    y=struck(n,[(630*f,.085,1.),(1110*f,.070,.8),(1720*f,.050,.55),(2480*f,.030,.3)])*np.minimum(span(n)/.014,1)
    return y/np.abs(y).max()+.22*band(noise(r,n),700,2000)*swell(n,.02,.05)

def score(s):
    r=s.r
    # 0-49. The wheel meets a stone at 16, climbs it, hangs, and drops at 43.
    s.bed(0,42,lambda r,t:wagon(r,t,1.1,.9),.22,rise=3,fall=10,shape=[(0,1),(10,.9),(14,.4),(30,.35),(41,.1)],note='the wagon, near')
    s.at(16.2,join((0,tap(r,1.),.6),(0,thud(r,.7),1.)),.62,'iron on stone')
    s.bed(17,37,grind,.20,rise=1,fall=8,note='it climbs')
    s.at(19,strain(r,.56),.70,'the wood takes it all')
    s.at(42.9,drop(r),.86,'down');s.at(43.6,bucket(r),.30,'the bucket')
    # 50-90. One spoke, very close. Every crack on its own picture.
    s.at(50.5,strain(r,.17,24,40,(690,1350,2300)),.34)
    s.at(56.1,splinter(r),.60,'the first')
    s.at(59,strain(r,.17,20,44,(690,1350,2300)),.40)
    s.at(66.3,crack(r,.40),.60,'the second')
    s.at(69.5,strain(r,.17,26,70,(690,1350,2300)),.55,'then it holds its breath')
    s.at(77.6,crack(r,.62),.95,'the third goes all the way')
    s.at(84,tear(r,.20),.30,'the last threads')
    # 91-127. Two pictures of nothing. It folds, six spokes fly, and at 105 all of it lands.
    s.at(92.6,strain(r,.36,30,120,(560,980,1650)),.95,'it starts to go')
    for i,f in enumerate((99.4,100.4,101.3,102.2,103.2,104.1)):s.at(f,splinter(r) if i%2 else timber(r,.40,1.6),.34+.05*i,'a spoke flies')
    s.at(105.4,crash(r),.88,'and down')
    s.at(108.6,bucket(r),.34)
    for f,z,g in ((111.5,.75,.40),(115.5,.55,.30),(121,.62,.20)):s.at(f,hard(timber(r,z,1.),2.),g,'what flew comes down')
    s.bed(105,142,lambda r,t:band(noise(r,t),650,2300),.22,rise=2,fall=20,shape=[(105,1),(112,.75),(124,.32),(142,.12)],note='dust')
    # 128-297. White. The hoop is heard before it is seen: one beat for each quarter turn, quicker as it sinks.
    for f,d,g in ((132.5,0,.22),(140.8,.1,.30),(150.6,.3,.33),(158.3,.5,.31),(165.1,.65,.28),(170.9,.8,.25),(174.6,.9,.22)):s.at(f,tyre(r,d),g,'the hoop')
    s.at(177.8,join((0,tyre(r,1.),1.),(.004,band(noise(r,.09),700,2300)*swell(.09,.003,.02),.5)),.34,'it lies down')
    for f,g in ((147.7,.20),(159.1,.22),(170.5,.24),(181.9,.50),(193.4,.54),(203.8,.50)):s.at(f,footfall(r,'dirt'),g,'Ida')
    s.at(207,cloth(r,.40),.13,'she holds it up')
    s.at(219.4,footfall(r,'gravel'),.34,'he turns');s.at(224.6,footfall(r,'gravel'),.26)
    s.bed(226,298,lambda r,t:wind(r,t,640,1150,.35,.4),.048,rise=26,fall=14,note='air again')
    s.at(238,cloth(r,.34),.12,'he reaches')
    s.at(251.9,hard(timber(r,.45,.8),1.8),.32,'his hand on the wood')
    s.at(264,breath(r,.85),.20,'he lets it go')
    s.music((0,.8),(16,.75),(34,.45),(43,.35),(50,.40),(56,.30),(66,.20),(77,.06),(84,0),(262,0),(286,.38),(297,.42))

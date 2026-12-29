"""08 LIGHTNING. You can hear how far off it is, and then you cannot.

The wait between flash and thunder is the story: 24 pictures, then 8, then none.
In the last dark everything stops, even the band, so that the ear is leaning
forward when the light shows what has been standing there.
"""
from stage import *

def score(s):
    r=s.r
    # 0-83. One wagon, late light, and air going the wrong way.
    s.bed(0,84,wagon,.20,rise=10,fall=20,shape=[(0,1),(50,.8),(83,.2)],note='the wagon, already hurrying')
    s.bed(0,84,team,.16,rise=10,fall=20)
    s.bed(0,96,wind,.26,rise=30,fall=14,shape=[(0,.3),(60,1),(96,.8)],note='wind ahead of the rain')
    s.at(26,thunder(r,2.2,1.),.30,'a long way behind them')
    s.bed(56,134,lambda r,t:rain(r,t,.3),.15,rise=26,fall=4,note='rain walks up')
    # 81-133. Under the hat. Close, small, wet.
    s.bed(81,134,lambda r,t:rain(r,t,.7),.13,rise=2,fall=3,note='on the brim')
    for f in (87,106,118,127):s.at(f,bubble(r.uniform(900,1500),.05),.22,'a drop from the brim')
    s.at(90,heart(r),.30);s.at(112,heart(r),.36);s.at(131,heart(r),.44,'he has seen it')
    s.at(119,thunder(r,1.3,.45),.62,'24 pictures after the flash at 95')
    s.at(133,thunder(r,.9,.15),.72,'8 pictures after the flash at 125')
    # 134-241. No wait any more. Each flash is its own tableau.
    # The gale holds its breath for a few pictures round each stroke, or none of them would land.
    hold=[(134,.5)]
    for f in (139,148,168,178,198,210,241):hold+=[(f-3,.55),(f+4,.35),(f+12,1.)]
    s.bed(134,247,gale,.17,rise=2,fall=5,shape=sorted(hold),note='the full gale')
    s.bed(134,247,lambda r,t:rain(r,t,1.),.11,rise=2,fall=5,shape=sorted(hold))
    s.at(139,strike(r),.95,'the ox goes up');s.at(148,strike(r),.90)
    s.at(149,bellow(r,.7,1.15),.55,'the ox');s.at(156,ring(r),.30,'his yoke')
    s.at(168,strike(r),.85);s.at(170,tear(r,.55),.55,'the cover lets go')
    s.at(178,strike(r),.80);s.bed(178,205,lambda r,t:canvas(r,t,1.),.50,rise=1,fall=12,shape=[(193,1),(196,0),(205,0)],note='the cover, loose')
    s.at(198,strike(r),.70,'Ida');s.at(210,strike(r),.60);s.at(214,breath(r,.45,False),.20,'she breathes in')
    # 241-263. The hill, once, and then nothing at all.
    s.at(241,strike(r),.90,'the hill')
    s.bed(248,264,lambda r,t:wind(r,t,300,420,.2),.05,rise=3,fall=2,note='the wind stops')
    s.at(254,heart(r),.34)
    s.at(259,struck(.03,[(2200,.004,1.)],1.,r),.25,'a flicker, no thunder')
    # 264-312. It.
    s.at(264,strike(r),.98,'it was there all the time')
    s.bed(264,313,roar,.66,rise=3,fall=7,shape=[(264,.55),(300,1.),(312,.9)],note='a train that does not pass')
    s.at(279,splinter(r),.45,'a wheel goes by');s.at(290,hard(timber(r,.7,1.3),2.6),.62);s.at(297,splinter(r),.66)
    s.music((0,.8),(60,.65),(84,.42),(137,.36),(139,.24),(226,.28),(244,.22),(250,0),(263,0),(268,.30),(312,.42))

"""06 THE DIVIDE. The wind takes every sound they have, and at the top it gives them back.

In the trees you can hear the lead ox's bell. Each time it rings there is more
wind and less bell. In the gale there is only wood and effort, and then not even
that. Then the west opens and the wind stops, and the band has stopped too, so
the first thing in the new country is a child running in snow. The bell comes last.
"""
from stage import *

def trees(r,seconds):
    """Wind through black spruce: wide, soft, no whistle in it."""
    return moving(noise(r,seconds),drift(r,seconds,.5,620,980),1.1)*drift(r,seconds,.9,.3,1)
def streaming(r,seconds):
    """Snow coming off a summit. High up, thin, and it does not stop."""
    return moving(noise(r,seconds),drift(r,seconds,.4,1500,2100),7)*drift(r,seconds,1.2,.35,1)
def groan(r,seconds=1.):
    """A trunk that has stood in this for two hundred years."""
    return creaking(r,seconds,30,52,(560,980,1560))
def slide(r,seconds=.42):
    """Iron tyres going the wrong way over frozen rock."""
    x=span(seconds);u=x/seconds
    y=sweep(noise(r,seconds),(900,1500,1250,800),3)*(.55+.45*np.sign(np.sin(TAU*np.cumsum(70-34*u)/SR)))
    link=lambda r:struck(.03,[(r.uniform(1500,2600),.005,1.)],.8,r)
    return (y/np.abs(y).max()+.5*often(r,seconds,38,link,.6,.2))*np.sin(np.pi*u**.8)**.7
def holds(r):
    """Two thousand pounds stop against one man's shoulder."""
    n=.30
    beam=struck(n,[(310,.060,.8),(655,.055,1.),(1010,.040,1.),(1580,.022,.7),(2470,.012,.5)],1.,r)
    stones=band(noise(r,n),750,2500)*swell(n,.002,.050)
    blow=hard(beam+.45*stones,4.5)*np.minimum((n-span(n))/.05,1)
    return join((0,blow,1.),(.085,ring(r),.30),(.14,timber(r,.7),.40))
def crunch(r):
    """A small boot, running, through the crust."""
    n=.15;grain=np.repeat(r.uniform(.25,1,round(n*SR)//70+1),70)[:round(n*SR)]
    return band(noise(r,n),1000,3200)*grain*swell(n,.005,.034)+.5*struck(n,[(420,.012,1.),(790,.009,.8)],.2,r)

def score(s):
    r=s.r
    # 0-124. Up through the trees. The bell gets smaller and the wind does not.
    s.bed(0,126,trees,.15,rise=14,fall=2,shape=[(0,.7),(40,1),(90,.6),(125,.4)],note='wind in the spruces')
    s.bed(26,126,streaming,.12,rise=44,fall=2,shape=[(26,.35),(70,.7),(125,1.)],note='the peaks come up, and what blows off them')
    s.at(8,far(sounds.oxbell(r),.30),.36,'the lead ox');s.at(50,far(sounds.oxbell(r),.45),.24,'the same bell, less of it');s.at(93,far(sounds.oxbell(r),.6),.13,'and hardly any')
    s.at(34,far(hard(groan(r,.8),3.),.15),.34,'the big spruce passes close')
    s.bed(112,125,gale,.20,rise=13,fall=.2,note='the gale leads us into the cut')
    # 125-243. In it. Two yards won, half of one lost, and won back.
    hold=[(125,.75),(134,.58),(165,.52),(175,.45),(179,.28),(190,.26),(198,.45),(214,.75),(228,1.05),(240,2.3),(244,2.5)]
    s.bed(125,244,gale,.34,rise=.5,fall=.2,shape=hold,note='the full gale. It draws breath when he does')
    s.bed(125,232,lambda r,t:canvas(r,t,.9),.26,rise=2,fall=14,shape=[(125,1),(172,.6),(178,.15),(190,.15),(200,.6),(232,.6)],note='the cover')
    s.bed(125,168,lambda r,t:wagon(r,t,.6,1.),.34,rise=3,fall=3,note='uphill, slowly')
    s.at(150,hard(creaking(r,.56,16,58,(560,1040,1820)),3.),.60,'the load comes on')
    s.at(167.5,slide(r),.70,'it goes back');s.at(169.5,snort(r),.40,'the near ox')
    s.at(178.6,holds(r),.95,'he holds it')
    s.at(184.5,breath(r,.42),.34,'Jonah')
    s.at(192,hard(creaking(r,.9,20,46,(480,900,1600)),2.5),.52,'and it moves')
    s.bed(200,236,lambda r,t:wagon(r,t,.8,1.),.30,rise=8,fall=16,note='up, and into the white')
    # 244-413. The top. The cloud goes by, and then it has gone.
    s.bed(244,306,lambda r,t:wind(r,t,520,1050,.85,.4),.30,rise=.5,fall=12,shape=[(244,1),(254,.7),(272,.42),(290,.18),(306,0)],note='the last of it')
    for k,f in enumerate((313.9,321.2,328.5,335.7,343)):s.at(f,crunch(r),(.52,.50,.46,.42,.38)[k],'Ida runs to the edge')
    s.bed(330,413,lambda r,t:wind(r,t,560,800,.35,.3),.055,rise=40,fall=12,note='only air')
    s.at(384,sounds.clank(620,.40),.46,'the lead ox shakes his head. There it is again');s.at(389.5,sounds.clank(588,.34,.7),.28)
    s.music((0,.75),(60,.62),(112,.40),(126,.24),(180,.20),(196,.30),(232,.24),(244,.20),(276,.12),(292,0),(338,0),(360,.75),(374,1.),(412,1.))

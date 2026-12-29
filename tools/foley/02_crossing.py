"""02 THE CROSSING. A wagon with no wheels to be heard, until the far bank.

Crickets are land and the river is everything else. They stay behind on the
first bank, and for the length of the ford there is only water, wood and rope.
Then iron finds stone, first from below and out of sight. It slips once, all
of it stops, and when it bites she comes out pouring. The crickets of the other
side are the last thing we hear.
"""
from stage import *

def wade(r):
    """A chest the size of a barrel pushes the river along."""
    n=r.uniform(.55,.72);y=sweep(noise(r,n),(430,700,1250,760,520),1.5)*np.sin(np.pi*(span(n)/n)**.75)**1.7
    return y/np.abs(y).max()+.35*lay(n,*((r.uniform(.3,.9)*n,bubble(r.uniform(600,1300),.05),r.uniform(.4,1)) for _ in range(4)))
def blow(r,size=1.,drive=7.):
    """Two thousand pounds on a beam. stage.thud lies below 500 Hz; this one gets out of the speaker."""
    p=[(262,.055,.7),(437,.050,.9),(668,.046,1.),(905,.038,1.),(1310,.024,.8),(2060,.011,.6)]
    y=hard(struck(.30*size,[(f/size*r.uniform(.97,1.03),t*size,a) for f,t,a in p],.8,r),drive)
    return y*np.exp(-span(len(y)/SR)/(.075*size))      # driven hard, then stopped short, or it would ring like a drum
def boards(r):
    """The river tries the floor of a box."""
    y=hard(struck(.20,[(268,.040,1.),(505,.034,1.),(790,.022,.8),(1240,.010,.4)],.15,r),1.8)
    return join((0,y,1.),(.03,sweep(noise(r,.34),(900,620,480),1.4)*swell(.34,.03,.09),.45),(.21,bubble(720,.07),.25),(.30,bubble(980,.05),.2))
def taut(r):
    """A wet rope takes two thousand pounds: a crack, one low note, the water shaken out of it."""
    crack=band(noise(r,.05),900,3600)*np.exp(-span(.05)/.006)
    return join((0,crack,1.),(.002,hard(string(r,124,.55,.984,.80),2.),.75),(.012,spray(r,.34,.07,1500,3800,8,.8,(1100,2400)),.35),(.05,creaking(r,.5,58,30,(620,1130,1900)),.55))
def tyre(r,seconds,low=820,high=1500):
    """Iron over wet stones."""
    grit=moving(noise(r,seconds),drift(r,seconds,6,low,high),1.8)*drift(r,seconds,13,.12,1)**1.6
    def stone(r):
        f=r.uniform(1250,2900);return struck(.03,[(f,.0040,1.),(f*1.47,.0025,.6)],.7,r)
    return grit/3+often(r,seconds,21,stone,.7,.15)*1.1
def pour(r,seconds):
    """Water leaving a wagon by every seam."""
    def bead(r):return bubble(r.uniform(750,2100),r.uniform(.025,.05),.6)
    return band(noise(r,seconds),1250,3300)*drift(r,seconds,17,.25,1)**1.4/3+often(r,seconds,26,bead,.7,.2)*1.1

def score(s):
    r=s.r
    # 0-102. The lead ox, coming at us through the moon.
    s.bed(0,96,night,.07,rise=4,fall=30,shape=[(0,1),(60,.6),(96,.3)],note='the bank they are leaving')
    s.bed(0,103,lambda r,t:river(r,t,.25),.10,rise=8,fall=.2,shape=[(0,.7),(70,1),(103,1)],note='the ford')
    for f,g in ((6,.15),(27,.20),(48,.26),(70,.30)):s.at(f,wade(r),g,'he pushes the river along')
    s.at(56,far(hard(creaking(r,.55,30,52,(560,1040,1700)),3.),.35),.46,'behind him she leaves the ground: the ear comes round')
    s.at(91,snort(r),.44,'the eye opens again and he blows')
    # 103-240. A house that floats. No wheels, no hooves.
    s.bed(103,241,lambda r,t:river(r,t,.5),.23,rise=.2,fall=.2,shape=[(103,1.),(118,.75),(140,.7),(152,1.),(175,1.),(215,.65),(241,.6)],note='the middle of the river')
    s.at(104.5,boards(r),.44,'the river tries the floor');s.at(133,boards(r),.34)
    s.at(120,hard(creaking(r,.6,20,34,(560,1010,1750)),3.),.22,'she works')
    s.at(151,taut(r),.80,'the rope comes straight')
    s.at(154,blow(r,1.15),.62,'the current gets under her');s.at(155,splash(r,1.),.46)
    s.at(157,clank(840,.16,.7),.24,'tin, inside');s.at(160,clank(1010,.12,.7),.15)
    s.at(166,hard(creaking(r,1.05,18,42,(620,1130,1900)),2.5),.34,'he holds her')
    s.at(203,hard(creaking(r,.6,36,17,(620,1130,1900)),3.),.22,'and lets her down')
    s.at(217,wade(r),.20)
    s.at(231,join((0,blow(r,1.1,3.),1.),(.05,struck(.05,[(1450,.007,1.),(2300,.005,.6)],.4,r),.30)),.44,'ten pictures early: something under her that is not water')
    # 241-272. Iron, stone. She creeps up, and it lets go.
    s.bed(241,341,lambda r,t:river(r,t,.15),.10,rise=.3,fall=12,shape=[(241,1),(266,.9),(275,.35),(284,.35),(292,.8),(341,.7)],note='the river, from the bank')
    s.bed(241,268,tyre,.46,rise=.3,fall=4,shape=[(241,.8),(250,1),(262,.75),(268,.4)],note='wheels again')
    s.at(241,join((0,struck(.09,[(1240,.013,1.),(2110,.010,.9),(3020,.006,.5)],.8,r),.8),(.01,creaking(r,.5,30,44,(560,1120,1880)),1.)),.38,'iron on a stone, and the hub')
    s.bed(267,274,lambda r,t:tyre(r,t,620,1000),.52,rise=1,fall=.6,note='it slips')
    s.at(273,blow(r,.95),.70,'and is caught')
    # 274-283. Nobody breathes. A rope.
    s.at(276,creaking(r,.32,16,52,(620,1130,1900)),.26,'only the rope')
    # 284-340. She comes.
    s.at(284,join((0,struck(.10,[(1180,.016,.8),(2050,.013,1.),(2980,.008,.7)],.8,r),.55),(.004,blow(r,.85),1.)),.86,'it bites')
    pull=[(284,.45),(292,.8),(300,1.),(307,.8),(313,.45),(319,.12),(323,0)]
    s.bed(284,323,tyre,.46,rise=.5,fall=2,shape=pull,note='two tons, uphill')
    s.bed(284,323,lambda r,t:wagon(r,t,1.7,.9),.30,rise=2,fall=2,shape=pull)
    s.at(296,splash(r,.95),.62,'the hind wheels break the water')
    s.bed(289,336,pour,.36,rise=6,fall=16,shape=[(289,.5),(300,1.),(312,.75),(336,.35)],note='and the river runs out of her')
    s.at(320,blow(r,1.1,3.),.40,'she stands');s.at(322.5,clank(780,.20,.6),.17)
    s.bed(312,341,night,.09,rise=16,fall=5,note='the other bank')
    for f,g in ((327,.22),(331,.17),(336,.19)):s.at(f,bubble(r.uniform(800,1500),.05),g,'the last of it')
    s.music((0,.70),(88,.66),(103,.55),(146,.50),(150,.16),(172,.18),(205,.42),(241,.46),(264,.42),(270,.06),(284,.06),(296,.40),(318,.62),(341,.85))

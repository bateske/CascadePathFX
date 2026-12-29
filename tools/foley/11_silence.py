"""11 A MILE OF SILENCE. Everything that can make a sound goes away.

One stroke of the bell, and no more. The wagon can be heard leaving while her
hand is still at the cross. Then the small boots run after it, the light goes,
the band goes, the wind goes, and one breath of grass is left beside a flower.
"""
from stage import *

def hill(r,seconds):
    """New here. Wind with nothing to blow against: low, no whistle, long swells."""
    return wind(r,seconds,520,860,.25,.45)
def stem(r):
    """New here. A stalk is laid in dry grass. No knock, there is nothing hard here."""
    return join((0,band(noise(r,.16),1300,3000)*swell(.16,.035,.040)*drift(r,.16,40,.2,1),1.),(.050,struck(.06,[(610,.014,1.),(980,.009,.6)],.1,r),.45))
def boot(r):
    """New here. Her brother's boots, too big for her: a soft heel and dry grass."""
    return footfall(r,'grass')+1.1*struck(.13,[(430,.018,1.),(690,.012,.8)],.05,r)
def leaving(r,seconds,every=1.3):
    """New here. A wagon seen from behind: one dry hub that complains at every turn, a loose board, a little grit."""
    y=.10*moving(noise(r,seconds),drift(r,seconds,2,900,1500),1.5)*drift(r,seconds,5,.1,1)**1.6;t=.06
    while t<seconds:
        s=creaking(r,.50,46,74,(760,1230,1910));y+=lay(seconds,(t,s/np.abs(s).max(),r.uniform(.8,1)))
        for d,g in ((.68,.45),(.80,.25)):y+=lay(seconds,(t+d+r.normal(0,.02),timber(r,r.uniform(.6,.75),.6),.4*g))
        t+=every*r.normal(1,.03)
    return y
def catch(r,seconds,out):
    """New here. A small chest. In through the mouth, out through the nose."""
    u=span(seconds)/seconds;c=(1150,1500,1900) if not out else (1450,1150,850)
    return sweep(noise(r,seconds),c,3.5)*(np.sin(np.pi*u**1.6)**1.5 if not out else np.sin(np.pi*u**.6)**1.6)

def score(s):
    r=s.r
    # 0-131. The bell has rung before he moves: it is why he reaches for his hat.
    s.at(4,far(sounds.toll(r),.18),.54,'one stroke, and never another')
    s.bed(0,133,hill,.085,rise=24,fall=2,shape=[(0,.5),(40,.6),(80,1),(131,.9)],note='wind over a bare hill')
    s.at(47,cloth(r,.34),.10,'he lifts his hat')
    # 131-262. On our knees out of the wind. Nothing but what the hand does.
    s.at(166,stem(r),.23,'the flower touches the ground')
    s.at(200,catch(r,.45,False),.085,'she cannot go yet')
    s.at(217,catch(r,.62,True),.095)
    s.at(235,stem(r),.085,'her fingers find it again')
    # The wagon leaves before we see it. She hears it, and so do we.
    s.bed(247,418,lambda r,t:far(leaving(r,t),.30),.25,rise=3,fall=40,shape=[(247,.4),(261,.5),(262,1),(330,.72),(380,.40),(418,.16)],note='the wagon, going')
    s.bed(368,436,hill,.075,rise=34,fall=14,note='the wind again, when there is nobody to talk over it')
    for f,g in ((342.8,.27),(351.2,.24),(360.0,.20),(371.2,.14)):s.at(f,boot(r),g,'she runs')
    # 434. The last light goes, and the wind with it. The star says nothing.
    s.bed(450,471,grass,.052,rise=9,fall=11,note='something stirs beside the flower')
    s.music((0,.28),(40,.30),(96,.52),(128,.52),(140,.36),(200,.36),(250,.42),(290,.56),(360,.52),(400,.34),(434,0),(473,0))

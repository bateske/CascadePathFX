"""05 INDEPENDENCE ROCK. Three blows, and then you can hear a finger.

The steel is at your ear. After the last blow he blows the dust away and
everything stops, the band too, for one small finger going down one letter.
Then the rock is big and the same three blows come from far around it, in the
same time: somebody else is writing. When they stop, the first star has a cricket.
"""
from stage import *

def blow(r,force=1.):
    """Iron maul, steel chisel, granite. The dull weight first, the ring in the steel, the crumbs."""
    n=.66
    steel=struck(n,[(1190,.030,.6),(1870,.070*force,.7),(2350,.050*force,1.),(3080,.034,.8),(3670,.016,.5)],1.,r)
    crush=band(noise(r,n),800,2700)*swell(n,.001,.018)
    y=hard(lay(n,(0,steel,.8),(0,hard(timber(r,.75,.9),2.),1.),(0,crush,.5)),2.6)
    return lay(n,(0,y,1.),(.045,chips(r,.55),.26*force))
def dust(r):
    """He blows out the cut. Air, and what the air carries off."""
    n=.62;x=span(n);u=x/n
    grit=lambda r:struck(.012,[(r.uniform(1700,3500),.0016,1.)],.8,r)
    lips=sweep(noise(r,n),(1300,1900,1600,1000),1.6)*np.sin(np.pi*u**.45)**1.3
    return lips/np.abs(lips).max()+.40*often(r,n,60,grit,.8,.1)*np.sin(np.pi*u)
def finger(r,seconds):
    """Skin on cut granite: grain after grain, fastest half way down."""
    x=span(seconds);u=x/seconds;speed=np.clip(np.sin(np.pi*u),0,1);y=np.zeros(len(x));t=.01
    while t<seconds-.02:
        v=np.sin(np.pi*t/seconds);f=r.uniform(1100,1500)+500*v
        y+=lay(seconds,(t,struck(.016,[(f,.0026,1.),(f*1.83,.0016,.6)],.7,r),r.uniform(.25,1.)*(.35+.65*v)))
        t+=r.normal(1,.25)/(26+62*v)
    skin=moving(noise(r,seconds),1200+700*speed,2.)*drift(r,seconds,18,.2,1)*speed
    return y+.10*skin

def score(s):
    r=s.r
    # 0-73. Three blows, 18.75 pictures apart. He does not hurry them.
    s.at(13.2,blow(r,.8),.74,'one');s.at(32,blow(r,.9),.82,'two');s.at(51,blow(r,1.3),.95,'and that was the last of it')
    s.at(61,dust(r),.30,'he blows the dust away and takes his hand off it')
    # 74-143. Nothing. Then her finger.
    s.at(88,struck(.03,[(620,.006,1.),(1180,.004,.6)],.25,r),.26,'she touches it')
    s.bed(92,127,finger,.26,rise=3,fall=3,note='down the I of her own name')
    # 144-281. Far back. Evening, and the same three blows from somewhere around the rock.
    s.bed(134,282,lambda r,t:wind(r,t,700,1150,.75,.35),.11,rise=14,fall=12,shape=[(134,.25),(143.9,.4),(144,.8),(190,1.),(282,.7)],note='evening, a little ahead of the cut')
    for k,f in enumerate((163,181.8,200.6)):s.at(f,far(blow(r,.7),.5),(.30,.30,.26)[k],'somebody else, writing')
    s.bed(234,282,night,.085,rise=16,fall=12,note='the star is out')
    s.music((0,.70),(49,.70),(54,.35),(60,.20),(70,0),(128,0),(150,.45),(200,.62),(232,1.),(281,1.))

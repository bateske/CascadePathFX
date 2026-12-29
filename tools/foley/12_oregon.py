"""12 OREGON CITY. One after another the sounds of the road stop.

The wheels stop in the dark, before there is anything to see. The wind stops when
the sun comes. The feet stop, because there is a floor, and then the door shuts.
What is left is so quiet that you can hear a jar being put down on a sill.
"""
from stage import *

def coals(r,seconds,talk=.5,pops=6):
    """The camp fire of film 07, note for note. It is indoors now."""
    y=moving(noise(r,seconds),drift(r,seconds,3,430,900),1.4)*drift(r,seconds,8,.42,1)**1.2
    def pop(r):return struck(.025,[(r.uniform(1100,2900),r.uniform(.0015,.004),1.)],1.1,r)
    return y+2.2*talk*often(r,seconds,pops,pop,.9,.1)
def home(r,how):
    """From film 01, note for note. The bell of a small church. how is the distance, 0 the yard, 1 the horizon."""
    return far(bell(r,880,2.1),how)
def halt(r):
    """New here. A wheel turns slower, and slower, and stops, and the box settles on its axle."""
    y=creaking(r,.95,64,15,(620,1120,1880));y=y/np.abs(y).max()
    return join((0,y,1.),(1.02,timber(r,1.05,.7),.75),(1.13,timber(r,.7,.6),.28),(1.16,clank(1010,.10,.7),.10))
def board(r,size,force=1.):
    """New here. A step on a floor. Under it is a room, which the road never had."""
    y=hard(timber(r,size,.55*force)+.45*struck(.22*size,[(540/size,.034*size,1.),(880/size,.020*size,.7)],0,r),2.2)
    return room(r,y,.22,.22,380,1900)
def mill(r):
    """New here. One paddle of the wheel goes under."""
    return join((0,timber(r,1.1,.5),1.),(.02,splash(r,.35),.75),(.16,drops(r,.35,5),.25))
def jar(r):
    """New here. Glass on pine: the edge, then the foot of it, and it rings once in the key of the band."""
    edge=struck(.10,[(2793.8,.016,1.),(3520,.010,.5)],.12,r)
    foot=struck(.70,[(2093,.110,.75),(2793.8,.150,1.),(3520,.060,.35)],.06,r)
    sill=struck(.10,[(523,.022,1.),(890,.015,.8),(1390,.008,.5)],.25,r)
    return join((0,edge,.42),(0,sill,.55),(.042,foot,1.),(.042,sill,.70))

def score(s):
    r=s.r
    # 0-144. Dark. We hear them arrive before we can see them, and then the light comes to look.
    s.bed(0,32,wagon,.26,rise=3,fall=16,note='the last of the road')
    s.at(17,halt(r),.46,'and it stops')
    s.bed(0,112,lambda r,t:wind(r,t,720,1300,.3,.3),.085,rise=26,fall=34,shape=[(0,.3),(50,1),(76,1),(112,.4)],note='wind on the ridge, until the sun is on them')
    s.at(88,sounds.dawn(r),.11,'the bird of every morning on this road')
    # The bell calls from below before we are down there.
    s.at(122,home(r,.62),.26,'far off, the bell they left behind')
    s.bed(144,247,fall,.125,rise=1,fall=2,note='water over the wheel')
    s.at(166,home(r,.25),.44,'near');s.at(210,home(r,.25),.40)
    for f in (160,186.4,212.8,239.2):s.at(f,mill(r),.36,'a paddle goes under')
    # 247-466. Evening. A lock, a hinge, and the same fire as in camp, only now it has walls.
    s.at(249,latch(r),.50,'the latch')
    s.at(251.5,hinge(r,.68),.36,'the door')
    s.bed(251,458,lambda r,t:coals(r,t,.4,5),.080,rise=2,fall=2,shape=[(251,.1),(258,.35),(272,1),(384,1),(396,.6),(418,.6),(428,1),(438,1),(454,.25),(458,0)],note='a fire, indoors')
    s.at(260,footfall(r,'gravel'),.20,'Emmet cannot wait')
    for f,g in ((267.4,.66),(274.7,.60),(282,.40)):s.at(f,board(r,.62,1.2),g)
    for f,g in ((292.3,.24),(301.7,.34),(311.1,.34),(320.6,.25)):s.at(f,board(r,.70,.6),g,'Ada')
    for f,g in ((329.6,.58),(342.8,.58),(356,.48),(369.2,.27)):s.at(f,board(r,.98,.9),g,'Jonah, hat in his hand')
    s.at(365.4,footfall(r,'gravel'),.15)
    for f,g in ((375.4,.32),(384,.24)):s.at(f,board(r,.50,.6),g,'Ida')
    s.bed(388,428,lambda r,t:wind(r,t,1000,1650,.35,.2),.075,rise=14,fall=14,note='the road, once more')
    for f,g in ((426.6,.30),(435.4,.30),(444.7,.19)):s.at(f,board(r,.50,.6),g,'and she goes in')
    s.at(437,far(hinge(r,.56),.2),.17,'the door again')
    s.at(456.5,thud(r,.72),.62,'shut');s.at(460,latch(r),.30)
    # 466-672. Nothing at all, not even the band. Then a jar.
    s.at(492,jar(r),.44,'home. The edge touches here, it stands on 493')
    s.at(611,home(r,.66),.38,'and once more, over the last note of the song')
    s.music((0,.30),(40,.30),(76,.45),(104,.88),(136,.80),(150,.50),(240,.50),(252,.52),(380,.60),(394,.34),(416,.34),(428,.50),(442,.36),(464,0),(500,0),(508,.34),(523,.58),(590,.95),(640,.95),(671,.05))

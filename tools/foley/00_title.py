"""00 TITLE. The whole outfit, heard from the other side of the valley.

One bow of the cover creaks each time the wagon leans, 40 pictures apart, and
the ox bell comes round every second bar, where the bell of home will stand in
the next film. The rest is air. It walks out of nothing and back into it.
"""
from stage import *

def tin(r):
    """What hangs on an ox: one swing, and the clapper falling back."""
    return join((0,sounds.clank(587.33,.34,1.5),1.),(.20,sounds.clank(561,.26,1.2),.35))
def lean(r):
    """The wagon gives to one side."""
    return darken(creaking(r,.34,24,50,(700,1260,2050)),(4200,3200))

def score(s):
    r=s.r
    s.bed(0,240,lambda r,t:wind(r,t,1100,1800,.5,.35),.048,rise=18,fall=24,shape=[(0,.8),(70,.9),(125,1.3),(180,.9),(240,.8)],note='open air, one long gust')
    # The cover leans one way at 20, 100 and 180, and back at 60, 140 and 220. The creak leads into the lean.
    for f,g in ((15.5,.50),(55.5,.52),(95.5,.54),(135.5,.54),(175.5,.50),(215.5,.34)):s.at(f,lean(r),g,'the wagon leans')
    for f,g in ((40.4,.38),(105.1,.42),(169.8,.36)):s.at(f,far(tin(r),.25),g,'the ox bell')
    s.music((0,.7),(20,.85),(212,.85),(239,.4))

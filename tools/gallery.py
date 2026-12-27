"""Build GitHub art directly from the host runner's captured game frames."""
from pathlib import Path
from PIL import Image,ImageDraw
from review import frames,still,sheet
docs=Path('docs')
def gif(fn,strip,scale):
    seq=[]
    for frame in strip:
        im=frame.resize((frame.width*scale,frame.height*scale),0).convert('P',palette=Image.Palette.ADAPTIVE,colors=8)
        seq.append(im)
    seq[0].save(docs/(fn+'.gif'),save_all=True,append_images=seq[1:],duration=[60 if i%5<3 else 70 for i in range(len(seq))],loop=0,disposal=1)
def montage(timeline):
    for name,start,length in timeline:
        for f in frames(name)[start:start+length:2]:
            yield Image.fromarray(f)
def banner():
    title=still('film0',16)
    for shot in montage([('film1',0,64),('road',10,140),('film9',12,58),('film13',96,54),('film8',30,66),('film14',100,52),('film10',100,62)]):
        im=Image.new('L',(262,70),0)
        im.paste(title,(2,3));im.paste(shot,(132,3))
        yield im
def social():
    c=Image.new('RGB',(1280,640),'#0D0C10')
    for i,name in enumerate(['film1','film9']):
        im=still(name,28)
        c.paste('#ef502b',(32+624*i,181,624+624*i,477),im.resize((592,296),0))
    d=ImageDraw.Draw(c)
    d.rectangle((371,180,909,460),'black',outline='#ffedc9',width=4)
    c.paste('#ffedc9',(384,192,896,448),still('film0').resize((512,256),0))
    c.save(docs/'social.png')
if __name__=='__main__':
    gif('banner',banner(),4)
    gif('trail',montage([('road',0,384)]),4)
    gif('play',montage([('plains',20,118),('hunt',0,64),('film13',96,64),('fish',30,125),('fire',0,88),('cross',0,46),('raft',36,142)]),4)
    sheet(['choice','letter','stamps','store','stock','history'],docs/'journal.png',3,3)
    social()

"""The vertical short, cut from genuine framebuffer captures and cartridge audio.
Requires ffmpeg, Pillow and Windows fonts (or equivalent fonts in FONT_DIR)."""
from pathlib import Path
from functools import lru_cache
from math import sin,cos,pi
import os,sys,subprocess,random
import numpy as np
from PIL import Image,ImageDraw,ImageFont
from review import frames
from cinema import team
import music

fonts=Path(os.environ.get("FONT_DIR","C:/Windows/Fonts"))
paper="#ffedc9"
black="#0D0C10"
red="#f44c29"
amber="#ffb449"
fps=30
def track(i):return np.frombuffer(music.render(i),np.uint8).astype(float)-128
# Cut on the beats of the four cartridge arrangements.
b1,b2,b3,b4=(60/music.BOOK[i][1] for i in (0,10,11,4))
a=16*b1
b=a+16*b2
c=b+16*b3
end=c+8*b4
clips=[
(0,"film1",5,"THE YEAR IS","1848.","Independence, Missouri"),
(2*b1,"film1",83,None),
(4*b1,"party",0,"FIVE LIVES","IN YOUR HANDS.","Name your party"),
(8*b1,"film4",112,"1,871 MILES","TO OREGON.","The short route to Oregon City"),
(12*b1,"road",14,None),
(a,"film9",2,"THEY COME","AT NIGHT.","Guard the wagon"),
(a+2*b2,"film9",116,None),
(a+4*b2,"film9",173,None),
(a+5*b2,"raid",0,None),
(a+8*b2,"film14",98,"MAKE EVERY","SHOT COUNT.","Hunt for your next meal"),
(a+10*b2,"hunt",0,None),
(a+12*b2,"film13",97,"OR DROP","A LINE.","Watch the tension"),
(a+14*b2,"fish",28,None),
(b,"film8",72,"WHEN THE","RIVER RISES","Read the water"),
(b+3*b3,"cross",0,None),
(b+6*b3,"film2",53,"DO YOU","RISK IT?","Ford it or ride the ferry"),
(b+8*b3,"film10",60,"HOLD","TIGHT.","Run the Columbia"),
(b+11*b3,"raft",65,None),
(b+14*b3,"film11",121,"","", " "),
(c,"film12",247,"CAN YOU","GET THEM HOME?","18 stops   /   54 stories"),
(c+4*b4,"title",0,"CASCADE","PATH FX","Arduboy FX   /   FX-C   /   Mini")]
@lru_cache(None)
def font(name,size):
    return ImageFont.truetype(str(fonts/name),size)
def center(d,s,y,name,sz,color,maxw=965,x=540):
    f=font(name,sz)
    while f.getlength(s)>maxw:
        sz-=2;f=font(name,sz)
    bb=f.getbbox(s)
    d.text((x-(bb[0]+bb[2])/2,y-(bb[1]+bb[3])/2),s,font=f,fill=color)
def star(d,x,y,r,col):
    d.polygon([(x+sin(i*pi/4)*r*(1 if i%2==0 else .28),y+cos(i*pi/4)*r*(1 if i%2==0 else .28)) for i in range(8)],fill=col)
@lru_cache(None)
def plate(n):
    up,lo,caption=clips[n][3:]
    im=Image.new("RGB",(1080,1920),black);d=ImageDraw.Draw(im)
    if up:
        center(d,"A R D U B O Y    /    F X",136,'consolab.ttf',36,amber)
        for x in (246,834):star(d,x,136,16,red)
        center(d,up,312,'impact.ttf',163,paper,908)
        center(d,lo,523,'impact.ttf',243,red,934)
        if n==len(clips)-1:
            center(d,"github.com/bateske/CascadePathFX",1413,"consolab.ttf",41,amber)
    d.rectangle((18,680,1061,1211),outline=paper,width=3)
    center(d,caption,1310,"georgiab.ttf",57,paper,932)
    return im
@lru_cache(None)
def capture(name):return frames(name)
def footer(t):
    # Separate poster illustration. The 1024 x 512 inset always stays one-bit.
    im=Image.new('RGB',(270,118),black);d=ImageDraw.Draw(im)
    d.ellipse((110,6,223,119),amber)
    for i,col in enumerate(["#c44226","#742727","#361a1e",black]):
        rng=random.Random(190+i)
        knots=[(j*17,43+i*18+rng.randrange(-24,13)) for j in range(52)]
        shift=int((i+1)*t*3)
        d.polygon([(x-shift,y) for x,y in knots]+[(270,118),(0,118)],col)
    d.rectangle((0,98,270,118),black)
    layer=Image.new('L',im.size,128)
    team(layer,158-1.8*t,99,1.46,t,1.27)
    im.paste(black,(0,0,270,118),layer.point([255 if k==0 else 0 for k in range(256)]))
    im.paste(paper,(0,0,270,118),layer.point([255 if k==255 else 0 for k in range(256)]))
    for x in range(0,270,7):
        u=(x+int(8*t))%273
        d.line((u,101,u+1+x%5,101),'#94452e')
    return im.resize((1080,472),Image.Resampling.NEAREST)
def poster(t):
    index=max(i for i,row in enumerate(clips) if t>=row[0])
    at,name,offset,*_=clips[index]
    head=index
    while clips[head][3] is None:head-=1
    im=plate(head).copy()
    feed=capture(name)
    j=min(len(feed)-1,offset+int((t-at)*31.25))
    screen=Image.fromarray(feed[j]).resize((1024,512),Image.Resampling.NEAREST)
    im.paste(screen,(28,690))
    if clips[head][3]:im.paste(footer(t),(0,1448))
    return im
def soundtrack(n):
    audio=np.zeros(round(n/fps*8000))
    def overlay(t,raw,level,fade):
        k=round(t*8000)
        raw=raw[:len(audio)-k].copy()
        f=min(len(raw)//2,int(fade*8000))
        raw[:f]*=np.linspace(0,1,f)
        raw[-f:]*=np.linspace(1,0,f)
        audio[k:k+len(raw)]+=level*raw
    for idx,start,finish in [(0,0,a),(10,a,b),(11,b,c),(4,c,end)]:
        length=round((finish-start)*8000)
        s=track(idx)
        if idx==4:s=s[-length:]
        overlay(start,s[:length],.84,.018 if idx!=4 else .18)
    for at,k in [(b1*2,24),(a,21),(a+4*b2,23),(a+10*b2,21),(a+14*b2,22),(b,21),(b+14*b3,24),(c+4*b4,25)]:
        overlay(at,track(k),.72,.006)
    Path('build/score.pcm').write_bytes(np.clip(audio*276,-32767,32767).astype('<i2').tobytes())
def main():
    n=round(end*fps)
    poster(12*b1+.45).save("docs/trailer.jpg",quality=96,subsampling=0)
    sheet=Image.new('RGB',(5*216,3*384))
    for i,t in enumerate((0,2.5,4.5,6.5,8.5,10.5,11,12.3,14.2,15.98,17.5,19.5,21.5,23.6,26)):
        sheet.paste(poster(t).resize((216,384)),(i%5*216,i//5*384))
    sheet.save('build/trailer-review.png')
    if '--proof' in sys.argv:return
    soundtrack(n)
    proc=subprocess.Popen(['ffmpeg','-loglevel','error','-y','-f','rawvideo','-pix_fmt','rgb24','-s','1080x1920','-r',str(fps),'-i','-','-f','s16le','-ar','8000','-ac','1','-i','build/score.pcm','-c:v','libx264','-crf','15','-preset','fast','-pix_fmt','yuv420p','-af','aresample=48000','-c:a','aac','-b:a','128k','-movflags','+faststart','docs/CascadePathFX.mp4'],stdin=subprocess.PIPE)
    for i in range(n):proc.stdin.write(poster(i/fps).tobytes())
    proc.stdin.close()
    if proc.wait():raise RuntimeError('ffmpeg failed')
if __name__=='__main__':main()

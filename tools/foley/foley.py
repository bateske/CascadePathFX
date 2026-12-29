"""Record, look at and play the sound of the films.

    python tools/foley/foley.py frames 08 --from 40 --to 88 --step 4 --scale 2 --out x.png   pictures, numbered
    python tools/foley/foley.py motion 08                      cuts, flashes and sudden movement, by picture
    python tools/foley/foley.py record 08                      write art/sound/08_*.wav and .json
    python tools/foley/foley.py sheet  08 --out x.png          the pictures over their own sound, to check the timing
    python tools/foley/foley.py onsets 08                      every attack the ear will notice, by picture
    python tools/foley/foley.py play   08 --out x.mp4          the film with the band, as the console mixes them
    python tools/foley/foley.py check                          every strip against its film

A film is one file here, 08_lightning.py, with a function score(s) that lays
its sound on a Stage. See stage.py for the instruments and the rules.
"""
import argparse,importlib.util,json,subprocess,sys,wave,zlib
from pathlib import Path
import numpy as np
from numba import njit
from PIL import Image,ImageDraw
from scipy import signal
HERE=Path(__file__).resolve().parent;ROOT=HERE.parents[1]
sys.path[:0]=[str(HERE),str(HERE.parent)]
import music
from stage import Stage,FPS
SONG=(0,0,6,2,5,8,7,3,9,10,11,12,4,13,14,15)   # what the band plays under each film

def find(which):
    hits=[p for p in sorted((ROOT/'art/films').glob('*.png')) if which in p.stem]
    assert len(hits)==1,f'{which}: {[p.stem for p in hits]}'
    return hits[0].stem
def film(name):
    a=np.asarray(Image.open(ROOT/f'art/films/{name}.png').convert('L'));return a.reshape(-1,64,128)
def make(name):
    spec=importlib.util.spec_from_file_location('film',HERE/f'{name}.py');m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m)
    s=Stage(len(film(name)),zlib.crc32(name.encode()));m.score(s)
    return s
def strip(name):
    """What is in art/: samples and the level of the band."""
    p=ROOT/f'art/sound/{name}.wav'
    with wave.open(str(p)) as f:raw=np.frombuffer(f.readframes(f.getnframes()),'u1')
    return raw,np.array(json.loads(p.with_suffix('.json').read_text()))
def record(name):
    raw,level=make(name).finish()
    p=ROOT/f'art/sound/{name}.wav';p.parent.mkdir(exist_ok=True)
    with wave.open(str(p),'wb') as f:f.setparams((1,1,8000,0,'NONE','not compressed'));f.writeframes(raw)
    p.with_suffix('.json').write_text(json.dumps(level,separators=(',',':')))
    return raw

@njit(cache=True)
def _mix(tune,raw,want):
    """src/machine.h refill(), sample for sample."""
    out=np.empty(len(raw),np.uint8);under=np.empty(len(raw),np.float64);level=255
    for i in range(len(raw)):
        w=want[i//128]
        if level>w:level=level-3 if level-w>3 else w
        elif i&7==0 and level<w:level+=1
        m=((int(tune[i%len(tune)])-128)*level)>>8
        under[i]=m;v=128+m+int(raw[i])-128
        out[i]=0 if v<0 else 255 if v>255 else v
    return out,under
def console(name,raw=None,level=None):
    if raw is None:raw,level=strip(name)
    tune=np.frombuffer(music.render(SONG[int(name[:2])]),'u1')
    return _mix(tune,raw,np.asarray(level,np.int64))
SPEAKER=signal.butter(2,700,'high',fs=8000,output='sos')
def loud(x,w=800):
    y=signal.sosfiltfilt(SPEAKER,x)**2
    return 10*np.log10(np.convolve(y,np.ones(w)/w,'same')+1e-7)
def spectrum(x):
    f,t,Z=signal.stft(np.pad(x,(64,64)),8000,nperseg=128,noverlap=64,nfft=256,boundary=None)
    return 20*np.log10(np.abs(Z)+1e-4)[1:]          # four columns to a picture
def attacks(raw):
    x=(raw.astype(float)-128)/127;m=np.maximum(spectrum(x),-58)
    flux=np.maximum(m[:,1:]-m[:,:-1],0).mean(0);flux=np.concatenate([[0],flux])
    n=min(len(flux),-(-len(x)//64));flux=flux[:n]*np.clip((loud(x)[::64][:n]+52)/20,.1,1)
    base=signal.medfilt(flux,31);score=flux-base
    pk,_=signal.find_peaks(score,height=1.3,distance=6)
    return [(p/4,float(score[p]),float(loud(x)[min(p*64+400,len(x)-1)])) for p in pk]

def frames(a):
    v=film(a.name);last=min(len(v)-1,a.to if a.to is not None else len(v)-1)
    idx=list(range(a.first,last+1,a.step));k=a.scale;c=max(1,1560//(128*k+4))
    im=Image.new('L',(c*(128*k+4),-(-len(idx)//c)*(64*k+14)),90);d=ImageDraw.Draw(im)
    for n,i in enumerate(idx):
        x,y=n%c*(128*k+4),n//c*(64*k+14)
        im.paste(Image.fromarray(v[i]).resize((128*k,64*k),0),(x+2,y+12));d.text((x+3,y),str(i),fill=255)
    im.save(a.out);print(a.out,im.size,f'{len(v)} pictures, {len(v)/FPS:.1f} s')
def motion(a):
    v=film(a.name).astype(int)//255;d=np.abs(np.diff(v,axis=0)).mean((1,2))*100;lit=v.mean((1,2))*100
    base=signal.medfilt(d,15)
    print('picture: share of pixels that changed, share lit before > after')
    for i in np.flatnonzero((d>base+4)&(d>=np.maximum(np.roll(d,1),np.roll(d,-1)))):
        print(f'  {i+1:3d}: {d[i]:4.1f}%  {lit[i]:.0f} > {lit[i+1]:.0f}'+('   CUT or flash' if d[i]>18 else ''))
def sheet(a):
    v=film(a.name);raw,level=strip(a.name);mix,under=console(a.name)
    x=(raw.astype(float)-128)/127;m=spectrum(x);per=6;row=a.step*12
    A=loud(x);B=loud(under/127)
    first=a.first//row*row;last=min(len(v),(a.to or len(v)-1)+1);rows=-(-(last-first)//row);H=64+12+72+44+10
    im=Image.new('RGB',(12*130,rows*H),(60,60,60));d=ImageDraw.Draw(im)
    W=12*130/row                                    # columns to a picture
    for q in range(rows):
        top=q*H
        for n in range(12):
            i=first+q*row+n*a.step
            if i<len(v):
                im.paste(Image.fromarray(v[i]).convert('RGB'),(n*130+1,top+12));d.text((n*130+3,top),str(i),fill=(255,220,0))
        xs=np.arange(12*130);f=first+q*row+xs/W;ok=f<len(v)
        col=np.clip((f*4).astype(int),0,m.shape[1]-1);g=np.clip((m[:,col]+58)/50,0,1)[::-1][np.linspace(0,m.shape[0]-1,72).astype(int)]
        g[:,~ok]=0;im.paste(Image.fromarray((g*255).astype('u1')).convert('RGB'),(0,top+77))
        for z,(curve,c) in enumerate(((A,(255,255,255)),(B,(90,170,255)))):
            y=[(int(X),top+150+42-int(np.clip((curve[min(int(F*256),len(curve)-1)]+55)/50,0,1)*42)) for X,F,O in zip(xs[::3],f[::3],ok[::3]) if O]
            if len(y)>1:d.line(y,fill=c)
        for n in range(13):d.line([(n*130,top+76),(n*130,top+193)],fill=(120,90,0))
    im.save(a.out);print(a.out,im.size,'white line: loudness of the film through the speaker, blue: the band. A picture spans %.1f columns.'%W)
def onsets(a):
    raw,level=strip(a.name);_,under=console(a.name);B=loud(under/127)
    print('picture  strength  loudness  over the band')
    for p,s,l in attacks(raw):print(f'  {p:6.1f}  {s:5.1f}  {l:6.1f} dB  {l-B[min(int(p*256),len(B)-1)]:+5.1f} dB')
def play(a):
    v=film(a.name);mix,_=console(a.name)
    pcm=np.repeat((mix.astype(np.int16)-128)*200,6).astype('<i2');tmp=Path(a.out).with_suffix('.s16');tmp.write_bytes(pcm.tobytes())
    p=subprocess.run(['ffmpeg','-y','-loglevel','error','-f','rawvideo','-pix_fmt','gray','-s','128x64','-r','31.25','-i','-','-f','s16le','-ar','48000','-ac','1','-i',str(tmp),
        '-vf','scale=1024:512:flags=neighbor','-c:v','libx264','-crf','16','-pix_fmt','yuv420p','-c:a','aac','-b:a','192k','-movflags','+faststart',str(a.out)],input=v.tobytes())
    tmp.unlink();assert p.returncode==0;print(a.out)
def check(a):
    total=0
    for p in sorted((ROOT/'art/films').glob('*.png')):
        n=len(film(p.stem));raw,level=strip(p.stem);x=(raw.astype(float)-128)/127;total+=len(raw)
        assert len(raw)==n*256 and len(level)==2*n and level.min()>=0 and level.max()<256,p.stem
        mix,_=console(p.stem);clip=np.mean((mix==0)|(mix==255))*100
        assert np.abs(x).max()>.3 and clip<.5,(p.stem,clip)
        print(f'{p.stem:18} {n:4d} pictures  peak {np.abs(x).max():.2f}  {len(attacks(raw)):3d} attacks  band {level.min()/255:.2f}..{level.max()/255:.2f}  at the limit {clip:.2f}%')
    print(f'{total:,} bytes of film sound')

def main():
    q=argparse.ArgumentParser(description=__doc__,formatter_class=argparse.RawDescriptionHelpFormatter)
    q.add_argument('job',choices=('frames','motion','record','sheet','onsets','play','check'));q.add_argument('name',nargs='?',default='')
    q.add_argument('--from',dest='first',type=int,default=0);q.add_argument('--to',type=int);q.add_argument('--step',type=int,default=8)
    q.add_argument('--scale',type=int,default=2);q.add_argument('--out')
    a=q.parse_args()
    if a.job!='check':a.name=find(a.name)
    if a.job in ('frames','sheet','play'):assert a.out,'--out where?'
    if a.job=='record':raw=record(a.name);print(a.name,len(raw),'bytes')
    else:globals()[a.job](a)
if __name__=='__main__':main()

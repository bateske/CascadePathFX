"""Link the cartridge: type, tables, pictures and sound into one FX bank.

The pictures come from the negatives in art/, one-bit PNG strips with one
frame under the other, so no renderer or graphics card is needed here. In the
C++ source these macros become addresses in the first 64 KiB of the bank:

    T("literal")            a string
    D(1,SFX_PAGE,3)         bytes, which may be the numbers of sounds
    W(1000,2000)            16-bit words
    CARD("x,y ...",...)     a page of type, see src/display.h
    PAGE(MODE,"x,y ...")    the card for one mode, collected in the PAGES table
"""
from pathlib import Path
import argparse,ast,json,re,struct,zlib
import numpy as np
from PIL import Image
from book import tables,font
import wave
import reel,tales,music,sounds

out=Path('build')
FILMS=['Cascade Path','Westbound','The crossing','Lanterns','Chimney Rock','Names in stone','The divide','Embers',
       'Lightning','Night riders','The Columbia','A mile of silence','Oregon City','The rise','The buck','A broken spoke']
data=bytearray(8)
macros={}
bound=[]
symbols={}

def label(name,value=None):
    macros[name]=len(data) if value is None else value
def keep(blob):
    """Put bytes in the bank once, return where."""
    blob=bytes(blob)
    if blob not in symbols:
        symbols[blob]=len(data)
        data.extend(blob)
    return symbols[blob]
def letters(s):
    s=s.upper()
    assert all(32<=ord(c)<96 or c=='\n' for c in s),repr(s)
    return s.encode()+b'\0'
def put(s):
    assert max(map(len,s.split('\n')))<=32,s
    return keep(letters(s))
def table(entries):
    return keep(b''.join(struct.pack('<H',put(s)) for s in entries))
def variable(name):
    if name not in bound:bound.append(name)
    return bound.index(name)
def card(entries):
    blob=bytearray()
    for e in entries:
        if e[0]=='~':
            blob+=bytes([int(e[1])*32,3,0]);continue
        x,y,body=re.fullmatch(r'(\d+),(\d+) (.*)',e,re.S).groups()
        x,y=int(x),int(y)
        assert x<32 and y<8 and (x,y)!=(31,7),e
        body=re.sub(r'\{\*(\w+)(?: (\d+)-(\d+))?\}',lambda m:'\n'.join(tables[m[1]][int(m[2] or 0):int(m[3] or 99)]),body)
        if m:=re.fullmatch(r'\{(.+):(.+)\}',body):
            t=macros[m[1]] if m[1] in macros else table(m[1].split('|'))
            blob+=struct.pack('<BBBH',y*32+x,2,variable(m[2]),t)
        elif m:=re.fullmatch(r'\{([\w.\[\]]+)([+-]\d+)?\}',body):
            blob+=struct.pack('<BBBb',y*32+x,1,variable(m[1]),int(m[2] or 0))
        else:
            assert body and '{' not in body,e
            assert x+max(map(len,body.split('\n')))<=32 and y+body.count('\n')<8,e
            blob+=bytes([y*32+x])+letters(body)
    return keep(blob+b'\xff')

STRING=r'"(?:[^"\\]|\\.)*"'
def strings(s):
    return [json.loads(x) for x in re.findall(STRING,s)]
def link(source,modes):
    pages={}
    def page(m):
        pages[m[1]]=card(strings(m[2] or ''))
        return ''
    source=re.sub(r'^PAGE\((\w+)((?:\s*,\s*'+STRING+r')*)\)\n',page,source,flags=re.M)
    source=re.sub(r'\bCARD\(((?:\s*'+STRING+r'\s*,?)+)\)',lambda m:str(card(strings(m[1]))),source)
    source=re.sub(r'\bT\(('+STRING+r')\)',lambda m:str(put(json.loads(m[1]))),source)
    source=re.sub(r'\bD\(([\w,\s]+)\)',lambda m:str(keep(macros[x] if x in macros else int(x) for x in re.findall(r'\w+',m[1]))),source)
    source=re.sub(r'\bW\(([\d,\s]+)\)',lambda m:str(keep(struct.pack('<%dH'%(m[1].count(',')+1),*ast.literal_eval('('+m[1]+',)')))),source)
    if pages:
        assert set(pages)==set(modes),set(pages)^set(modes)
        label('PAGES',keep(struct.pack('<%dH'%len(modes),*(pages[m] for m in modes))))
    return source

# ---- pictures ------------------------------------------------------------
def strip(path,height):
    """Frames of a negative as (n, height, width) with 255 lit, 0 dark, 128 clear."""
    a=np.asarray(Image.open(path).convert('L'))
    assert a.shape[0]%height==0,(path,a.shape)
    return a.reshape(-1,height,a.shape[1])
def framed(frames):
    """One more dark row at the foot, so the type below never touches the picture."""
    frames=frames.copy();frames[:,-1]=0
    return frames
def pages(frames):
    """OLED bytes, page by page."""
    n,h,w=frames.shape
    return np.packbits(frames.reshape(n,h//8,8,w)>127,axis=2,bitorder='little').tobytes()
used={}
def spool(name,raw,size,standalone):
    blob,starts=reel.encode(raw,size,standalone)
    reel.verify(raw,size,blob,starts,standalone)
    group=name.split('-')[0]
    a=used.setdefault(group,[0,0,0]);a[0]+=len(starts);a[1]+=len(raw);a[2]+=len(blob)
    at=len(data)
    data.extend(blob)
    return at,starts
LOOPS=[]
LENGTH={'chase camera':384,'crossings':240,'incidents':192,'title':240,'book':128,'letters':18,'charts':18,'posters':16,'fire':192}
def loop(name,frames,page=1,length=None):
    """A loop that may be entered at any frame, preceded by its frame index."""
    n,h,w=frames.shape
    assert w==128 and page+h//8<=8,name
    # The game shows a picture every 32 ms. A strip of another length runs at the wrong speed.
    assert n==(length or LENGTH[name]),f'{name}: {n} frames'
    index=len(data)
    data.extend(bytes(3*n))
    at,starts=spool(name,pages(frames),h*16,True)
    for i,s in enumerate(starts):data[index+3*i:index+3*i+3]=int(at+s).to_bytes(3,'little')
    LOOPS.append(struct.pack('<IHBB',index,n,page,h//8))

SPRITES=['hunter']+[a+'-'+b for a in ('rabbit','deer','bison','bear','rider') for b in ('far','near')]+['trout-small','trout','trout-big','angler','raft','rock','dock','splash']
def sprite(name,art):
    """Interleaved mask and light columns. Mid grey in the strip is clear."""
    meta=json.loads((art/'sprites/sprites.json').read_text())[name]
    a=strip(art/'sprites'/(name+'.png'),meta['height'])
    assert len(a)==meta['frames'] and meta['height']%8==0,name
    clear=(a>64)&(a<192)
    mask=np.frombuffer(pages(np.where(clear,0,255)),np.uint8)
    light=np.frombuffer(pages(np.where(clear,0,a)),np.uint8)
    head=struct.pack('<IBBBB',len(data),a.shape[2],meta['height']//8,*meta['anchor'])
    data.extend(np.stack([mask,light],1).tobytes())
    return head

def soundtrack(path,frames):
    """The sound of one film from art/, exactly as long as its pictures."""
    with wave.open(str(path)) as f:
        assert f.getparams()[:3]==(1,1,8000),path
        raw=f.readframes(f.getnframes())
    levels=json.loads(path.with_suffix('.json').read_text())
    assert len(raw)==frames*256,f'{path}: {len(raw)/256} frames of sound for {frames} pictures'
    return sounds.blocks(raw,levels)

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--art',type=Path,default=Path('art'))
    art=parser.parse_args().art
    out.mkdir(exist_ok=True)
    # Firmware only fits the bank it was linked with. Drop the old set, so that a
    # pack that fails half way cannot be built or packaged by mistake.
    for name in ['CascadePathFX.cpp','display.h','assets.h','CascadePathFX-data.bin','CascadePathFX-FX.hex','CascadePathFX-Mini.hex']:
        (out/name).unlink(missing_ok=True)
    films=sorted((art/'films').glob('*.png'))
    assert len(films)==16,'expected sixteen films'
    label('FILMS');data.extend(bytes(16*6))
    count=36+18+12+10+6+4+6
    label('LOOPS');data.extend(bytes(count*8))
    label('SPRITES');data.extend(bytes(len(SPRITES)*8))
    label('MUSIC');data.extend(bytes(8*(len(music.TRACKS)+len(sounds.BANK)+len(FILMS))))
    for i,name in enumerate(sounds.BANK):label('SFX_'+name,len(music.TRACKS)+i)
    label('SFX_FILM',len(music.TRACKS)+len(sounds.BANK))
    # How a thing 0..170 half pixels down river shrinks, and which size to draw.
    scale=[min(255,round(64/(1+(146-i)/30))) for i in range(171)]
    label('SCALE');data.extend(scale)
    label('SIZES');data.extend(min(5,max(0,round((s-14)/10))) for s in scale)
    # Each story is a 512-byte page, its last ten bytes are what the answers cost.
    stories=tales.build()
    label('STORIES')
    for i in range(0,len(stories),512):data.extend(stories[i:i+502].upper()+stories[i+502:i+512])
    tables['SCORENAMES']=music.TRACKS
    tables['FILMNAMES']=FILMS
    for key,entries in tables.items():label(key,table(entries))
    game=(Path('src')/'CascadePathFX.cpp').read_text(encoding='utf-8')
    modes=re.findall(r'\w+',re.search(r'enum Mode : uint8_t \{(.*?)\}',game,re.S)[1])
    linked={name:link((Path('src')/name).read_text(encoding='utf-8'),modes) for name in ['CascadePathFX.cpp','display.h']}
    assert len(data)<65535
    print(f'{len(data):,} of 65,535 bytes for type and tables')
    # Films play in order, each frame drawn over the last.
    posters=[]
    marks=json.loads((art/'films/posters.json').read_text()) if (art/'films/posters.json').exists() else {}
    for i,path in enumerate(films):
        f=strip(path,64)
        at,_=spool('films',pages(f),1024,False)
        struct.pack_into('<IH',data,macros['FILMS']+6*i,at,len(f))
        posters.append(f[min(len(f)-1,marks.get(path.stem,36))])
    names=[f'LOOP_{x}' for x in ('SIDE','CHASE','INCIDENT','FIELD','TITLE','BOOK','LETTER','CHART','POSTER','FIRE','WEATHER','OPEN')]
    for name,at in zip(names,(0,36,54,66,76,77,78,79,80,81,82,86)):label(name,at)
    for i in range(18):
        for kind,n in (('rest',128),('roll',512)):loop('side view',strip(art/f'loops/side-{i:02d}-{kind}.png',48),1,n)
    for i in range(18):loop('chase camera',strip(art/f'loops/chase-{i:02d}.png',48))
    for i in range(12):loop('incidents',framed(strip(art/f'loops/incident-{i:02d}.png',32)),2)
    for name,n in dict(hunt=256,raid=256,lake=256,river=128).items():loop('fields',strip(art/f'loops/field-{name}.png',48),1,n)
    # Three ways over a river, and how each goes wrong.
    for name in ('ferry','swamped','ford','ford-lost','float','float-lost'):loop('crossings',strip(art/f'loops/field-{name}.png',48))
    loop('title',strip(films[0],64),0)
    loop('book',strip(art/'loops/book.png',40),0)
    loop('letters',framed(np.concatenate([strip(art/f'loops/letters-{x}.png',32) for x in ('east','west')])),0)
    loop('charts',strip(art/'loops/charts.png',48))
    loop('posters',np.stack(posters)[:,8:48])
    loop('fire',strip(art/'loops/fire.png',40))
    for name in ('storm','snow'):
        for view,n in (('chase',384),('side',512)):loop('weather',strip(art/f'loops/{view}-{name}.png',48),1,n)
    # The country between landmarks.
    for name in ('prairie','plains','desert'):
        for view,n in (('side',512),('chase',384)):loop('open road',strip(art/f'loops/{view}-{name}.png',48),1,n)
    assert len(LOOPS)==count
    data[macros['LOOPS']:macros['LOOPS']+8*count]=b''.join(LOOPS)
    before=len(data)
    heads=b''.join(sprite(n,art) for n in SPRITES)
    data[macros['SPRITES']:macros['SPRITES']+len(heads)]=heads
    used['sprites']=[sum(json.loads((art/'sprites/sprites.json').read_text())[n]['frames'] for n in SPRITES),len(data)-before,len(data)-before]
    for name,at in dict(HUNTER=0,BEAST=1,FISH=11,ANGLER=14,RAFT=15,ROCK=16,DOCK=17,SPLASH=18).items():label('SPRITE_'+name,at)
    before=len(data)
    tracks=[music.render(i) for i in range(len(music.TRACKS))]+[sounds.packed(n) for n in sounds.BANK]
    for path in films:tracks.append(soundtrack(art/'sound'/(path.stem+'.wav'),len(strip(path,64))))
    for i,samples in enumerate(tracks):
        struct.pack_into('<II',data,macros['MUSIC']+8*i,len(data),len(data)+len(samples))
        data.extend(samples)
    used['sound']=[len(tracks),len(data)-before,len(data)-before]
    data.extend(b'\xff'*(-len(data)%256))
    assert len(data)+8192+65536<16777216
    label('DATA_BYTES')
    label('DATA_PAGE',65536-32-len(data)//256)
    label('ASSET_TAG',zlib.crc32(data))
    struct.pack_into('<I',data,0,macros['ASSET_TAG'])
    lines=[f'#define {k} {v}'+('UL' if v>65535 else 'u') for k,v in macros.items()]
    lines+=['#define GLYPHS '+font(),'#define BOUND '+','.join(f'{{&{v},sizeof({v})}}' for v in bound)]
    for name,source in linked.items():(out/name).write_text(source,encoding='utf-8')
    (out/'assets.h').write_text('#pragma once\n'+'\n'.join(lines)+'\n')
    (out/'CascadePathFX-data.bin').write_bytes(data)
    (out/'CascadePathFX-save.bin').write_bytes(b'\xff'*8192)
    for k,(n,a,b) in used.items():print(f'  {k:13} {n:6,} frames {a:12,} bytes, {b:10,} on the chip')
    print(f'FX {len(data):,} bytes, {16777216-len(data)-8192:,} free after save.')
if __name__=='__main__':main()

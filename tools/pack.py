"""Link the cartridge and replace T("literal") with its 16-bit flash address."""
from pathlib import Path
import json,re,struct,zlib
from field import bank,pages
from book import tables,font
import tales,music,cinema,panorama
out=Path("build")
out.mkdir(exist_ok=True)
data=bytearray(512)
macros={}
def label(name,value=None):
    macros[name]=len(data) if value is None else value
def put(s):
    offset=len(data)
    s=s.upper()
    assert max(map(len,s.splitlines()))<=32,s
    assert all(32<=ord(c)<96 or c=="\n" for c in s),s
    data.extend(s.encode()+b'\0')
    return offset
symbols={}
def token(m):
    s=json.loads(m[1])
    if s not in symbols:symbols[s]=put(s)
    return str(symbols[s])
def link():
    label('STORIES')
    data.extend(tales.build())
    label('COUNTS')
    data.extend(bytes(n for _,n in cinema.FILMS))
    tables['SCORENAMES']=music.TRACKS[:20]
    tables['FILMNAMES']=[s for s,n in cinema.FILMS]
    for key,entries in tables.items():
        offsets=[put(s) for s in entries]
        label(key)
        for p in offsets:data.extend(struct.pack('<H',p))
    for name in ['CascadePathFX.cpp','display.h']:
        source=(Path('src')/name).read_text(encoding='utf-8')
        generated=re.sub(r'T\(("(?:[^"\\]|\\.)*")\)',token,source)
        (out/name).write_text(generated,encoding='utf-8')
    assert len(data)<65535
    label('WAGON')
    label('ACTORS',len(data)+16*384)
    label('FIELDS',macros['ACTORS']+9*8*64)
    label('CHARTS',macros['FIELDS']+320*768)
    data.extend(bank())
    label('FILMS',8)
    for i,(_,n) in enumerate(cinema.FILMS):
        struct.pack_into('<I',data,8+i*4,len(data))
        for t in range(n):data.extend(pages(cinema.movie(i,t)))
    label('LAND')
    for site in range(18):
        for rolling in [False,True]:
            for phase in range(256):
                data.extend(pages(panorama.landscape(site,phase,rolling)))
    label('CHASE')
    from chase import chase
    for site in range(18):
        for phase in range(192):
            frame=pages(chase(site,phase))
            assert len(frame)==768
            data.extend(frame)
    from incidents import incident
    from letters import letter
    label('INCIDENTS')
    for i in range(12):
        for t in range(96):
            image=incident(i,t)
            assert image.size==(128,32)
            data.extend(pages(image))
    label('LETTERS')
    for i in range(18):
        image=letter(i)
        assert image.size==(128,32)
        data.extend(pages(image))
    label('MUSIC',80)
    for i,title in enumerate(music.TRACKS):
        samples=music.render(i)
        assert len(samples)%128==0
        struct.pack_into('<II',data,80+8*i,len(data),len(data)+len(samples))
        data.extend(samples)
    data.extend(b'\xff'*(-len(data)%256))
    assert len(data)+8192+65536<16777216
    label('DATA_BYTES')
    label('DATA_PAGE',65536-32-len(data)//256)
    label('ASSET_TAG',zlib.crc32(data))
    struct.pack_into('<I',data,0,macros['ASSET_TAG'])
    (out/'assets.h').write_text('#pragma once\n'+''.join(f'#define {k} {v}'+('UL' if v>65535 else 'u')+'\n' for k,v in macros.items())+'#define GLYPHS '+font()+'\n')
    (out/'CascadePathFX-data.bin').write_bytes(data)
    (out/'CascadePathFX-save.bin').write_bytes(b'\xff'*8192)
    print(f"FX {len(data):,} bytes, {16777216-len(data)-8192:,} free after save. {sum(n for _,n in cinema.FILMS)} film frames.")
if __name__=='__main__':link()

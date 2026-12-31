"""Create, reopen and audit both .arduboy packages."""
from pathlib import Path
import json,struct,zlib,hashlib
from zipfile import ZipFile,ZIP_DEFLATED
import numpy as np
from PIL import Image
b=Path('build')
data='CascadePathFX-data.bin'
save='CascadePathFX-save.bin'
firmware=[('ArduboyFX','CascadePathFX-FX.hex','Cascade Path FX'),
          ('ArduboyMini','CascadePathFX-Mini.hex','Cascade Path FX (FX-C and Mini)')]
blob=(b/data).read_bytes()
assert len(blob)%256==0 and len(blob)+8192<16777216
assert zlib.crc32(bytes(4)+blob[4:])==struct.unpack_from('<I',blob)[0]
assert (b/save).read_bytes()==b'\xff'*8192
# Cover and screenshots come from the same negatives the bank was packed from.
art=Path('art/films')
marks=json.loads((art/'posters.json').read_text())
screens=[]
for title,index in [('Cascade Path FX',0),('Westbound',1),('The crossing',2),('Night riders',9),('The Columbia',10)]:
    path=sorted(art.glob('%02d_*.png'%index))[0]
    film=np.asarray(Image.open(path).convert('L')).reshape(-1,64,128)
    png='cart.png' if not index else 'scene%d.png'%index
    Image.fromarray(film[min(marks.get(path.stem,36),len(film)-1)]).convert('1').save(b/png)
    if index:screens.append(dict(title=title,filename=png))
info=dict(schemaVersion=4,title="Cascade Path FX",version="1.2.0",author="bateske",
          description="Five travelers, one wagon, 1848. Lead the party to Oregon City. A starts, B opens the guide. Left for films, Right for music. On the trail, wait and watch or hold A to hurry, B camps and Left or Right changes the camera. Uses four fifths of the FX chip. Back up your cart and saves before installation.",
          date="2026-12-29",genre="Adventure",contributors=[],
          sourceUrl="https://github.com/bateske/CascadePathFX",screenshots=screens)
def package(path,targets):
    entries=[dict(device=device,title=title,filename=fn,flashdata=data,flashsave=save,cartimage='cart.png') for device,fn,title in targets]
    with ZipFile(b/path,'w',compression=ZIP_DEFLATED,compresslevel=9) as z:
        z.writestr('info.json',json.dumps(dict(info,binaries=entries),indent=2,ensure_ascii=True))
        for name in [data,save,'cart.png']+[x['filename'] for x in screens+entries]:
            z.write(b/name,name)
        for path_in,name in [('deps/Arduboy2-master/LICENSE.txt','Arduboy2-LICENSE.txt'),('deps/DabFX-LICENSE.txt','DabFX-LICENSE.txt'),('deps/LGPL-2.1.txt','LGPL-2.1.txt'),('deps/GPL-2.txt','GPL-2.txt'),('CREDITS.md','CREDITS.md')]:
            z.write(path_in,name)
    with ZipFile(b/path) as z:
        assert z.testzip() is None
        manifest=json.loads(z.read('info.json'))
        for e in manifest['binaries']:
            assert z.read(e['flashdata'])==blob
            assert z.read(e['flashsave'])==b'\xff'*8192
            for line in z.read(e['filename']).decode().splitlines():
                chunk=bytes.fromhex(line[1:])
                assert line[0]==':' and not sum(chunk)%256 and chunk[0]==len(chunk)-5
    print(path,(b/path).stat().st_size,'bytes')
paths=['CascadePathFX.arduboy','CascadePathFX-FXC-Mini.arduboy']
package(paths[0],firmware)
package(paths[1],firmware[1:])
with (b/'SHA256SUMS.txt').open('w',encoding='ascii',newline='\n') as f:
    for name in paths:
        f.write(hashlib.sha256((b/name).read_bytes()).hexdigest()+'  '+name+'\n')

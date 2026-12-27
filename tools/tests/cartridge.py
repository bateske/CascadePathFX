"""Replay the released files after a simulated cart builder relocates FX data."""
from pathlib import Path
import argparse,os,subprocess,json,struct
from zipfile import ZipFile
from PIL import Image
from io import BytesIO

def vectors(hex_text,data_page):
    lines=hex_text.splitlines()
    for n,line in enumerate(lines):
        record=bytearray.fromhex(line[1:])
        address=int.from_bytes(record[1:3],'big')
        if record[3]==0 and address<=0x14 and address+record[0]>=0x1c:
            start=4+0x14-address
            record[start:start+8]=struct.pack('>HHHH',0x1895,data_page,0x1895,0xffe0)
            record[-1]=(-sum(record[:-1]))%256
            lines[n]=':'+record.hex().upper()
            return '\n'.join(lines)+'\n'
    raise ValueError('interrupt vectors missing from firmware')

def run(folder):
    build=Path('build').resolve()
    driver=build/('ardens-test.exe' if os.name=='nt' else 'ardens-test')
    for board,suffix in [('FX',''),('Mini','-FXC-Mini')]:
        root=build/'relocation'/board
        root.mkdir(exist_ok=True,parents=True)
        with ZipFile(build/('CascadePathFX'+suffix+'.arduboy')) as z:
            e=json.loads(z.read('info.json'))['binaries'][0]
            assert e['device']=='Arduboy'+board
            assert Image.open(BytesIO(z.read(e['cartimage']))).size==(128,64)
            data=z.read(e['flashdata'])+b'\xff'*4096
            page=0xffe0-len(data)//256
            (root/'relocated.hex').write_text(vectors(z.read(e['filename']).decode(),page))
            (root/'data.bin').write_bytes(data)
            (root/'save.bin').write_bytes(z.read(e['flashsave']))
        ref=folder/board/'camp'
        with (root/'replay.log').open('w') as log:
            subprocess.run([driver,board,'relocated.hex','data.bin','save.bin'],cwd=root,
                           text=True,input=(ref/'replay.txt').read_text(),check=True,stdout=log)
        assert (root/'journal.bin').read_bytes()==(ref/'journal.bin').read_bytes()
        print(f'{board}: package replay passed at relocated page 0x{page:04x}')
if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--input',type=Path,default=Path('build/tests'))
    run(parser.parse_args().input)

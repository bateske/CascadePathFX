"""Rebuild the two firmware variants. Run python tools/pack.py first."""
from pathlib import Path
import subprocess,os,shutil,re,sys
def run(*args):
    subprocess.run(args,check=True)
avr=shutil.which('avr-g++')
if avr is None:
    paths=sorted((Path.home()/'AppData/Local/Arduino15/packages/arduino/tools/avr-gcc').glob('*/bin/avr-g++.exe'))
    if not paths:sys.exit('Set PATH to include avr-g++')
    os.environ['PATH']=str(paths[-1].parent)+os.pathsep+os.environ['PATH']
base=Path('deps/ArduinoCore-avr-master')
core=base/'cores/arduino'
ard=Path('deps/Arduboy2-master/src')
# The linker shortens calls (--relax) but can lose count of a jump table that
# lies behind them, and every screen then draws another one. So: no jump tables.
flags=['-mmcu=atmega32u4','-Os','-flto','-mcall-prologues','-ffunction-sections','-fdata-sections','-fno-strict-aliasing',
    '-mrelax','-fno-jump-tables','-fno-inline-small-functions','-fno-split-wide-types','-fno-tree-scev-cprop','-fno-move-loop-invariants','-fno-tree-sra','-mstrict-X','-fno-reorder-blocks','-DF_CPU=16000000L','-DARDUINO=10819','-DARDUINO_AVR_LEONARDO','-DARDUINO_ARCH_AVR','-DUSB_VID=0x2341','-DUSB_PID=0x8036','-DUSB_PRODUCT="Arduboy"']
flags+=['-I'+str(d) for d in [core,base/'variants/leonardo',base/'libraries/EEPROM/src',ard,'build','src']]
common=[core/f for f in 'wiring.c hooks.c wiring_digital.c abi.cpp main.cpp PluggableUSB.cpp CDC.cpp USBCore.cpp Print.cpp Stream.cpp WString.cpp new.cpp'.split()]
common+=[ard/(f+'.cpp') for f in 'Arduboy2 Arduboy2Core Arduboy2Audio Arduboy2Data'.split()]
obj=Path('build/obj')
obj.mkdir(exist_ok=True)
stamp=obj/'flags.txt'
clean='--clean' in sys.argv or not stamp.exists() or stamp.read_text()!=repr(flags)
def compile(f,o,*opts):
    if f.suffix=='.cpp':
        run('avr-g++',*flags,*opts,'-std=gnu++11','-fno-exceptions','-fno-threadsafe-statics','-fno-use-cxa-atexit','-c',f,'-o',o)
    else:run('avr-gcc',*flags,*opts,'-std=gnu11','-c',f,'-o',o)
objects=[]
for f in common:
    o=obj/(f.name+'.o')
    if not o.exists() or o.stat().st_mtime<f.stat().st_mtime or clean:compile(f,o)
    objects.append(o)
stamp.write_text(repr(flags))
targets=[('FX','SDA'),('Mini','HWB')]
for name,cs in targets:Path('build/CascadePathFX-'+name+'.hex').unlink(missing_ok=True)
for name,cs in targets:
    path='build/CascadePathFX-'+name
    compile(Path('build/CascadePathFX.cpp'),path+'.o','-DCART_CS_'+cs)
    run('avr-g++',*flags,'-fuse-linker-plugin','-Wl,--gc-sections,--relax',*objects,path+'.o','-lm','-o',path+'.elf')
    sizes=subprocess.check_output(['avr-size',path+'.elf']).splitlines()[1].split()
    text,data,bss=map(int,sizes[:3])
    print(f'{name}: {text+data} bytes program, {data+bss} bytes static SRAM, {2560-data-bss} bytes for stack.')
    assert text+data<=28672 and data+bss<2200
    code=subprocess.check_output(['avr-objdump','-d',path+'.elf'],text=True)
    assert not re.search(r'\tr?jmp\t.*<__tablejump2__>',code),'jump table in '+path+'.elf'
    # C before A, or the speaker is silent on a real board. The emulator in tools/tests does not notice.
    timer4=[int(x,16) for x in re.findall(r'\bsts\s+0x0*([cC][012]),',code)]
    assert timer4[-3:]==[0xc2,0xc0,0xc1],f'Timer 4 is set up in the wrong order: {[hex(x) for x in timer4]}'
    run('avr-objcopy','-O','ihex','-R','.eeprom',path+'.elf',path+'.hex')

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
flags=['-mmcu=atmega32u4','-Os','-flto','-mcall-prologues','-ffunction-sections','-fdata-sections','-fno-strict-aliasing','-DF_CPU=16000000L','-DARDUINO=10819','-DARDUINO_AVR_LEONARDO','-DARDUINO_ARCH_AVR','-DUSB_VID=0x2341','-DUSB_PID=0x8036','-DUSB_PRODUCT="Arduboy"']
flags+=['-I'+str(d) for d in [core,base/'variants/leonardo',base/'libraries/EEPROM/src',ard,'build','src']]
common=[core/f for f in 'wiring.c hooks.c wiring_digital.c abi.cpp main.cpp PluggableUSB.cpp CDC.cpp USBCore.cpp Print.cpp Stream.cpp WString.cpp new.cpp'.split()]
common+=[ard/(f+'.cpp') for f in 'Arduboy2 Arduboy2Core Arduboy2Audio Arduboy2Data'.split()]
obj=Path('build/obj')
obj.mkdir(exist_ok=True)
def compile(f,o,*opts):
    if f.suffix=='.cpp':
        run('avr-g++',*flags,*opts,'-std=gnu++11','-fno-exceptions','-fno-threadsafe-statics','-fno-use-cxa-atexit','-c',f,'-o',o)
    else:run('avr-gcc',*flags,*opts,'-std=gnu11','-c',f,'-o',o)
objects=[]
for f in common:
    o=obj/(f.name+'.o')
    if not o.exists() or o.stat().st_mtime<f.stat().st_mtime or '--clean' in sys.argv:compile(f,o)
    objects.append(o)
for name,cs in [('FX','SDA'),('Mini','HWB')]:
    path='build/CascadePathFX-'+name
    compile(Path('build/CascadePathFX.cpp'),path+'.o','-DCART_CS_'+cs)
    run('avr-g++','-mmcu=atmega32u4','-Os','-flto','-mcall-prologues','-fuse-linker-plugin','-Wl,--gc-sections,--relax',*objects,path+'.o','-lm','-o',path+'.elf')
    run('avr-objcopy','-O','ihex','-R','.eeprom',path+'.elf',path+'.hex')
    sizes=subprocess.check_output(['avr-size',path+'.elf']).splitlines()[1].split()
    text,data,bss=map(int,sizes[:3])
    print(f'{name}: {text+data} bytes program, {data+bss} bytes static SRAM, {2560-data-bss} bytes for stack.')
    assert text+data<=28672 and data+bss<2200

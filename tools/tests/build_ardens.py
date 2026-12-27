"""Build the headless test driver from local checkouts of Ardens and miniz."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path
import subprocess


ROOT = Path(__file__).resolve().parents[2]
BUILD = ROOT / 'build'
OUT = BUILD / 'ardens-obj'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('ardens', type=Path)
    parser.add_argument('miniz', type=Path)
    parser.add_argument('--zig', type=Path, help='Use zig cc and zig c++')
    args = parser.parse_args()
    src = args.ardens.resolve() / 'src'
    deps = src.parent / 'deps'
    ziplib = args.miniz.resolve()
    for file in (src/'absim.hpp', deps/'yyjson/yyjson.c', ziplib/'miniz.c'):
        if not file.is_file():
            parser.error(f'missing file {file}')
    OUT.mkdir(parents=True, exist_ok=True)
    # A static build needs no DLL annotations. CMake normally writes this.
    (OUT / 'miniz_export.h').write_text('#define MINIZ_EXPORT\n')
    flags = ['-O2', '-DNDEBUG', '-DARDENS_VERSION_MAJOR=0',
             '-DARDENS_VERSION_MINOR=20', '-DARDENS_VERSION_PATCH=0']
    flags.extend(f'-I{d}' for d in (src, deps, deps/'bitsery/include', ziplib, OUT))
    if args.zig:
        os.environ.setdefault('ZIG_GLOBAL_CACHE_DIR', str(BUILD / 'zigcache'))
        cc, cxx = [str(args.zig.resolve()), 'cc'], [str(args.zig.resolve()), 'c++']
    else:
        cc, cxx = [os.environ.get('CC', 'cc')], [os.environ.get('CXX', 'c++')]
    cxx.append('-std=c++17')
    files = [deps/'yyjson/yyjson.c', ROOT/'tools/ardens.cpp']
    files.extend(sorted(ziplib.glob('miniz*.c')))
    files.extend(sorted((src/'boot').glob('boot_*.c')))
    files.extend(f for f in sorted(src.glob('absim_*.cpp')) if 'dwarf' not in f.name)

    def compile_one(source):
        obj = OUT / (source.stem + '.o')
        compiler = cc if source.suffix == '.c' else cxx
        subprocess.run([*compiler, *flags, '-c', source, '-o', obj], check=True)
        return obj

    with ThreadPoolExecutor(max_workers=4) as pool:
        objects = list(pool.map(compile_one, files))
    exe = BUILD / ('ardens-test.exe' if os.name == 'nt' else 'ardens-test')
    subprocess.run([*cxx, *objects, '-o', exe], check=True)
    print(exe)


if __name__ == '__main__':
    main()

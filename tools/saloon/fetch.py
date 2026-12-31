"""Fetch the scanned materials, objects and skies the saloon is built from.

Everything comes from Poly Haven (https://polyhaven.com) and is CC0. The files land in
build/scans, which is not committed: docs/arcade/saloon holds what the page needs.

    python tools/saloon/fetch.py
"""
import concurrent.futures as cf
import hashlib
import json
import pathlib
import urllib.request

HERE = pathlib.Path(__file__).resolve().parent
OUT = HERE.parent.parent / 'build' / 'scans'
AGENT = {'User-Agent': 'saloon-asset-tool/1.0'}
TEXTURES = """weathered_brown_planks wood_peeling_paint_weathered rough_wood weathered_planks dark_wooden_planks
wood_planks_dirt old_planks_02 wood_table_001 lacquered_cherry_wood coated_pine wood_table wood_table_worn
stained_pine brown_leather rusty_metal_04 metal_plate_02 snow_02 dark_wood""".split()
MODELS = ['wooden_stool_01']
SKIES = ['goegap_road', 'rolling_hills', 'rogland_overcast', 'snowy_forest_path_02', 'misty_pines', 'belfast_sunset']


def get(url):
    with urllib.request.urlopen(urllib.request.Request(url, headers=AGENT), timeout=120) as r:
        return r.read()


def save(job):
    path, info = job
    if path.exists() and path.stat().st_size == info['size']:
        return 0
    data = get(info['url'])
    if hashlib.md5(data).hexdigest() != info['md5']:
        raise SystemExit(f'{path.name} arrived damaged')
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(data)
    return len(data)


def files(name):
    return json.loads(get('https://api.polyhaven.com/files/' + name))


def main():
    jobs = []
    with cf.ThreadPoolExecutor(8) as pool:
        for name, tree in zip(TEXTURES, pool.map(files, TEXTURES)):
            for kind in ('Diffuse', 'nor_gl', 'Rough', 'Displacement', 'Mask'):
                if kind in tree:
                    jobs.append((OUT / name / f'{kind}.jpg', tree[kind]['2k']['jpg']))
        for name, tree in zip(MODELS, pool.map(files, MODELS)):
            model = tree['gltf']['1k']['gltf']
            jobs.append((OUT / name / f'{name}.gltf', model))
            jobs += [(OUT / name / k, v) for k, v in model['include'].items()]
        for name, tree in zip(SKIES, pool.map(files, SKIES)):
            jobs.append((OUT / name / 'sky.hdr', tree['hdri']['4k']['hdr']))
        done = sum(pool.map(save, jobs))
    print(f'{len(jobs)} files, {done / 1e6:.0f} MB fetched')


if __name__ == '__main__':
    main()

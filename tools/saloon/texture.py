"""Print the saloon's materials from the scans: one colour picture and one detail picture each.

The detail picture is grey and holds four quarters: normal x, normal y, roughness, height.
Grey WebP keeps all its sharpness, where colour WebP would smear the normals. Along u runs
the grain of every wood.

    python tools/saloon/texture.py [name ...]
"""
import concurrent.futures as cf
import json
import pathlib
import sys

import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = pathlib.Path(__file__).resolve().parents[2]
SCANS = ROOT / 'build' / 'scans'
OUT = ROOT / 'docs' / 'arcade' / 'saloon' / 'tex'
SIZE = 1024
FONT = ROOT / 'tools' / 'arcade' / 'type' / 'CascadeWood.ttf'

lin = lambda x: np.where(x < .04045, x / 12.92, ((x + .055) / 1.055) ** 2.4)
srgb = lambda x: np.where(x < .0031308, x * 12.92, 1.055 * np.maximum(x, 1e-9) ** (1 / 2.4) - .055)
lum = lambda x: x @ np.array([.2126, .7152, .0722])


def read(path, size=SIZE, grey=False):
    im = cv2.imread(str(path), cv2.IMREAD_GRAYSCALE if grey else cv2.IMREAD_COLOR)
    if im is None:
        raise SystemExit(f'{path} is missing. Run tools/saloon/fetch.py first.')
    im = im.astype(np.float32) / 255
    if not grey:
        im = im[..., ::-1]
    return cv2.resize(im, (size, size), interpolation=cv2.INTER_AREA)


def scan(name, turn=False, gain=1, tint=(1, 1, 1), sat=1, rough=(1, 0), bump=1, size=SIZE):
    d = SCANS / name
    a = lin(read(d / 'Diffuse.jpg', size))
    n = read(d / 'nor_gl.jpg', size) * 2 - 1
    r = read(d / 'Rough.jpg', size, True)
    h = read(d / 'Displacement.jpg', size, True)
    if turn:
        a, n, r, h = (np.rot90(x).copy() for x in (a, n, r, h))
        n = np.stack([-n[..., 1], n[..., 0], n[..., 2]], -1)
    g = lum(a)[..., None]
    a = np.maximum(g + (a - g) * sat, 0) * gain * np.array(tint)
    n[..., :2] *= bump
    lo, hi = np.percentile(h, [1, 99])
    return a, n[..., :2], np.clip(r * rough[0] + rough[1], .03, 1), np.clip((h - lo) / max(hi - lo, 1e-3), 0, 1)


def noise(scale, seed, size=SIZE, stretch=1):
    """Tiling noise, about 0 with a spread of 1."""
    r = np.random.default_rng(seed)
    f = np.fft.fft2(r.normal(size=(size, size)))
    ky, kx = np.meshgrid(np.fft.fftfreq(size) * size, np.fft.fftfreq(size) * size, indexing='ij')
    f *= np.exp(-((kx * stretch) ** 2 + ky ** 2) / (2 * scale ** 2))
    x = np.fft.ifft2(f).real
    return ((x - x.mean()) / x.std()).astype(np.float32)


def slope(h, k):
    return np.stack([(np.roll(h, 1, 1) - np.roll(h, -1, 1)) * k, (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * k], -1)


def brass():
    r = np.random.default_rng(4)
    scratch = np.zeros((SIZE * 2, SIZE * 2), np.float32)
    for _ in range(900):
        x, y, a, l = r.uniform(0, SIZE * 2), r.uniform(0, SIZE * 2), r.normal(0, .5), r.exponential(120)
        cv2.line(scratch, (int(x), int(y)), (int(x + l * np.cos(a)), int(y + l * np.sin(a))), float(r.uniform(.2, 1)), 1, cv2.LINE_AA)
    scratch = cv2.resize(scratch, (SIZE, SIZE), interpolation=cv2.INTER_AREA)
    age = np.clip(.5 + .28 * noise(5, 1) + .16 * noise(24, 2) + .1 * noise(90, 3), 0, 1)
    spots = np.clip(noise(60, 5) - 1.9, 0, 1)
    a = np.array([.86, .57, .20]) * (1 - .30 * age[..., None]) * (1 - .55 * spots[..., None])
    a *= np.array([1, 1 - .02, 1]) ** age[..., None]
    rough = .13 + .20 * age ** 1.5 + .12 * scratch + .35 * spots
    h = .5 + .02 * noise(3, 7) - .06 * scratch - .1 * spots
    return a, slope(h, 2.2), rough, np.clip(h, 0, 1)


def paint(colour, wear, seed, bump=.55):
    """Oil paint on boards, gone where hands and weather have been."""
    wood = scan('wood_table_worn')
    mask = read(SCANS / 'wood_peeling_paint_weathered' / 'Mask.jpg', grey=True)
    chips = np.clip(noise(7, seed) * .5 + noise(40, seed + 1) * .5 + noise(130, seed + 2, stretch=.35) * .45, -3, 3)
    bare = np.clip((chips - wear) * 5, 0, 1) * np.clip(.4 + (1 - mask), 0, 1)
    bare = cv2.GaussianBlur(bare.astype(np.float32), (0, 0), .7)[..., None]
    tone = 1 + .10 * noise(4, seed + 3) + .07 * noise(60, seed + 4, stretch=.15) + .35 * (lum(wood[0]) / lum(wood[0]).mean() - 1)
    a = np.array(colour) * np.clip(tone, .45, 1.7)[..., None] * (1 - bare) + wood[0] * 1.6 * bare
    h = .55 - .22 * bare[..., 0] + .03 * noise(70, seed + 5, stretch=.12)
    rough = (.34 + .07 * noise(9, seed + 6) + .05 * noise(80, seed + 7)) * (1 - bare[..., 0]) + .72 * bare[..., 0]
    return a, wood[1] * bump + slope(h.astype(np.float32), 2.5), np.clip(rough, .16, 1), np.clip(h, 0, 1)


def navy():
    """Blue house paint that has given up in places. What shows is bright dry wood."""
    a, n, r, h = scan('wood_peeling_paint_weathered', gain=1.35, sat=1.3, bump=1.2)
    mask = read(SCANS / 'wood_peeling_paint_weathered' / 'Mask.jpg', grey=True)
    bare = np.clip((1 - mask) * 1.5 - .92 + .24 * noise(5, 77) + .12 * noise(22, 78), 0, 1)[..., None]
    tone = np.clip(lum(a) / lum(a).mean(), .5, 1.6)[..., None] * (1 + .12 * noise(3, 79) + .08 * noise(50, 80, stretch=.15))[..., None]
    paint_ = np.array((.036, .072, .150)) * tone ** .7
    wood = np.clip(a * np.array((1.45, 1.40, 1.35)), 0, .8)
    return paint_ * (1 - bare) + wood * bare, n, np.clip(r * .85 + .1 * bare[..., 0], .2, 1), h


def plain():
    h = .5 + .01 * noise(40, 11) + .012 * noise(160, 12)
    a = np.ones((SIZE, SIZE, 3)) * (.82 + .03 * noise(6, 13) + .02 * noise(60, 14))[..., None]
    return a, slope(h, 3), np.clip(.5 + .05 * noise(20, 15), 0, 1), h


def scuff():
    """What happens to furniture: scratches, dents and rubbed places. Red and green slope, blue the scratch, grey the dent."""
    r = np.random.default_rng(17); S = SIZE * 2
    line, dent = np.zeros((S, S), np.float32), np.zeros((SIZE, SIZE), np.float32)

    def stroke(x, y, a, l, k, w):
        n = max(3, int(l / 26)); b = a + r.normal(0, .10); t = np.linspace(0, 1, n)[:, None]
        p = np.array([[x, y]]) + t * l * np.array([[np.cos(a), np.sin(a)]]) + t * t * l * .25 * np.array([[np.cos(b + 1.57), np.sin(b + 1.57)]]) * r.normal()
        for i in range(n - 1):
            q = k * (1 - abs(2 * (i + .5) / n - 1) ** 2.5) * r.uniform(.6, 1)
            for ox in (-S, 0, S):
                for oy in (-S, 0, S):
                    a0, a1 = p[i] + (ox, oy), p[i + 1] + (ox, oy)
                    if max(a0.max(), a1.max()) < -8 or min(a0.min(), a1.min()) > S + 8: continue
                    cv2.line(line, tuple(int(v * 8) for v in a0), tuple(int(v * 8) for v in a1), float(q), w, cv2.LINE_AA, 3)
    for _ in range(150):
        stroke(r.uniform(0, S), r.uniform(0, S), r.normal(0, .75), 30 + r.exponential(150), r.uniform(.12, .75) ** 1.5, 1 if r.random() < .8 else 2)
    for _ in range(16):  # something rough was dragged along
        x, y, a = r.uniform(0, S), r.uniform(0, S), r.normal(0, .5)
        for _ in range(r.integers(7, 18)): stroke(x + r.normal(0, 26), y + r.normal(0, 13), a + r.normal(0, .04), 40 + r.exponential(60), r.uniform(.10, .5), 1)
    line = cv2.resize(line, (SIZE, SIZE), interpolation=cv2.INTER_AREA)
    y, x = np.mgrid[0:SIZE, 0:SIZE].astype(np.float32)
    for _ in range(46):
        cx, cy, a, w, l = r.uniform(0, SIZE), r.uniform(0, SIZE), r.uniform(0, 3.14), 3 + r.exponential(5), 1 + r.exponential(.8)
        dx, dy = (x - cx + SIZE / 2) % SIZE - SIZE / 2, (y - cy + SIZE / 2) % SIZE - SIZE / 2
        u, v = (dx * np.cos(a) + dy * np.sin(a)) / (w * l), (-dx * np.sin(a) + dy * np.cos(a)) / w
        dent = np.maximum(dent, np.clip(1 - u * u - v * v, 0, 1) ** 1.5 * r.uniform(.25, 1))
    h = -.55 * dent * 7 - .35 * line + .02 * noise(50, 61)
    n = slope(h.astype(np.float32), .85)
    return np.full((SIZE, SIZE, 3), .5), np.clip(n, -1, 1), np.clip(line, 0, 1), np.clip(dent, 0, 1)


# ---- the wanted poster: the drawing is art/portrait.png, made by portrait.py
def poster(size=SIZE):
    w, h = 1536, 2048
    ink = 255 - np.asarray(Image.open(ROOT / 'tools' / 'saloon' / 'art' / 'portrait.png').convert('L'))
    sheet = Image.new('L', (w, h), 0); d = ImageDraw.Draw(sheet)
    f = ImageFont.truetype(str(FONT), 372); box = d.textbbox((0, 0), 'WANTED', font=f)
    word = Image.new('L', (box[2] - box[0], box[3] - box[1]), 0); ImageDraw.Draw(word).text((-box[0], -box[1]), 'WANTED', font=f, fill=255)
    word = word.resize((1240, 330), Image.LANCZOS); sheet.paste(word, ((w - 1240) // 2, 130))
    d.rectangle((150, 500, w - 150, 509), fill=255); d.rectangle((150, 522, w - 150, 526), fill=255)
    pic = Image.fromarray(cv2.dilate(ink, np.ones((2, 2), np.uint8))).resize((1150, 1533), Image.LANCZOS); sheet.paste(pic, ((w - 1150) // 2 + 6, 486), pic)
    sheet = cv2.GaussianBlur(np.asarray(sheet).astype(np.float32) / 255, (0, 0), .9)
    sheet = cv2.resize(sheet, (size, size), interpolation=cv2.INTER_AREA)
    press = np.clip(.93 + .14 * noise(120, 21) + .10 * noise(10, 22), 0, 1); sheet *= press
    y, x = np.mgrid[0:size, 0:size] / size
    edge = np.minimum(np.minimum(x, 1 - x), np.minimum(y, 1 - y))
    age = np.clip(.40 * np.exp(-edge * 11) + .10 * noise(5, 23) + .06 * noise(22, 24) + .035 * noise(200, 25, stretch=.4), -.2, 1)
    stain = np.clip(noise(4, 26) - 1.25, 0, 1) * .5
    paper = np.array([.62, .44, .235]) * np.exp(-(age[..., None] + stain[..., None]) * np.array([1.0, 1.35, 1.9]))
    fold = np.exp(-((y - .51) / .0035) ** 2) + .8 * np.exp(-((x - .49) / .003) ** 2)
    paper *= 1 - .22 * fold[..., None]
    a = paper * (1 - sheet[..., None] * .93) + np.array([.018, .012, .008]) * sheet[..., None] * .9
    hgt = .5 + .10 * noise(7, 27) + .03 * noise(40, 28) + .2 * fold
    return a, slope(hgt.astype(np.float32), 5), np.clip(.80 + .05 * noise(30, 29) - .15 * sheet, 0, 1), np.clip(hgt, 0, 1)


def model(name, base):
    d = SCANS / name / 'textures'; b = d / base
    a = lin(read(f'{b}_diff_1k.jpg')); n = read(f'{b}_nor_gl_1k.jpg') * 2 - 1
    r = read(f'{b}_rough_1k.jpg', grey=True)
    return a, n[..., :2], r, np.full((SIZE, SIZE), .5, np.float32)


LAYERS = {
    'siding': lambda: scan('weathered_brown_planks', gain=1.45, tint=(1.22, .94, .68), sat=1.35, bump=1.3),
    'navy': navy,
    'timber': lambda: scan('rough_wood', turn=True, gain=.95, tint=(1.12, .93, .74), bump=1.3),
    'wall': lambda: scan('weathered_planks', turn=True, gain=1.0, tint=(1.18, .92, .72), sat=1.4, bump=1.2),
    'floor': lambda: scan('wood_planks_dirt', turn=True, gain=.75, tint=(1.05, .93, .80), sat=1.0, rough=(.72, .02)),
    'porch': lambda: scan('old_planks_02', turn=True, gain=1.15, tint=(1.16, .93, .72), sat=1.35),
    'mahogany': lambda: scan('wood_table_001', turn=True, gain=.85, tint=(1.05, .95, .9), rough=(.8, .02)),
    'cherry': lambda: scan('lacquered_cherry_wood', gain=1.7, tint=(1.32, .82, .66), rough=(.85, .03)),
    'pine': lambda: scan('coated_pine', gain=1.0, tint=(1.0, .86, 1.0), sat=.85),
    'table': lambda: scan('wood_table', gain=1.7, sat=.85),
    'worn': lambda: scan('wood_table_worn', gain=1.6, sat=.72),
    'stain': lambda: scan('stained_pine', gain=.82, tint=(1.0, .80, .72), sat=1.05, rough=(.9, 0)),
    'leather': lambda: scan('brown_leather', gain=1.05, tint=(1.25, .66, .55), sat=1.05, rough=(.8, 0)),
    'iron': lambda: scan('rusty_metal_04', gain=.32, tint=(.95, .92, .95), sat=.45, rough=(.62, .12)),
    'brass': brass,
    'snow': lambda: scan('snow_02', gain=1.12, sat=.6),
    'crimson': lambda: paint((.150, .0085, .0095), 1.35, 31),
    'green': lambda: paint((.014, .052, .032), 1.55, 51),
    'plain': plain,
    'poster': poster,
    'stool': lambda: model('wooden_stool_01', 'wooden_stool_01'),
    'scuff': scuff,
}


def put(path, im, quality):
    Image.fromarray(np.clip(im * 255 + .5, 0, 255).astype(np.uint8)).save(path, quality=quality, method=6)


def make(name):
    a, n, r, h = LAYERS[name]()
    a = np.clip(a, 0, 1)
    detail = np.block([[n[..., 0] * .5 + .5, n[..., 1] * .5 + .5], [r, h]]).astype(np.float32)
    colour = np.clip(srgb(a), 0, 1).astype(np.float32)
    fine = name == 'poster'
    put(OUT / f'{name}.webp', colour, 86 if fine else 78)
    put(OUT / f'{name}-d.webp', detail, 66)
    half = lambda x, s: cv2.resize(x, (s, s), interpolation=cv2.INTER_AREA)
    put(OUT / 'half' / f'{name}.webp', half(colour, SIZE // 2), 80)
    put(OUT / 'half' / f'{name}-d.webp', half(detail, SIZE), 66)
    return name, [round(float(v), 4) for v in a.reshape(-1, 3).mean(0)]


# ---- skies. Fourteen stops in eight bits, as logarithms.
log = lambda x: (np.log2(np.maximum(x, 2 ** -8)) + 8) / 14
SKIES = {  # which scan, the way the window looks, how high, where its sun is
    'clear': ('rolling_hills', 22, 7), 'rain': ('rogland_overcast', 150, 9), 'snow': ('snowy_forest_path_02', 214, 6),
    'fog': ('misty_pines', 0, 7), 'dust': ('belfast_sunset', 116, 9),
}

# What was not there in 1848, as lines (how thick, then their points) in the large picture: masts, poles with their cable.
MODERN = {'clear': [(5, (2399, 462), (2399, 499)), (5, (2638, 484), (2638, 508)), (5, (2766, 512), (2766, 556)), (5, (2787, 516), (2787, 552)), (5, (2794, 512), (2794, 552)), (5, (2804, 516), (2804, 548)), (4, (2806, 546), (2850, 566), (2902, 578))]}
TANK = np.array([(3266, 428), (3332, 428), (3332, 473), (3318, 469), (3277, 461), (3266, 461)], np.int32)  # and a water tank on the hill in the rain, which gets the sky from above it


def sky(name):
    scan_name, yaw, pitch = SKIES[name]
    h = cv2.imread(str(SCANS / scan_name / 'sky.hdr'), cv2.IMREAD_UNCHANGED)[..., ::-1]
    level = float(np.median(h.mean(2))); h = np.minimum(h / level * .5, 30)
    env = cv2.resize(h, (1024, 512), interpolation=cv2.INTER_AREA)
    put(OUT / f'sky-{name}.webp', np.clip(log(env), 0, 1), 80)
    # all the way round at the full width of the scan, 4096, but only as high as anyone sees it: 50 degrees up, 25 down (BAND in pieces.js)
    # over eleven stops of light instead of fourteen (WIDE in pieces.js), or a clear sky would show the steps between them
    x = np.clip((np.log2(np.maximum(h[int(h.shape[0] * 40 / 180):int(h.shape[0] * 115 / 180)], 2 ** -6)) + 6) / 11, 0, 1).astype(np.float32)
    x = np.clip(x + (x - cv2.GaussianBlur(x, (0, 0), 1.1)) * .5, 0, 1)
    x = np.ascontiguousarray((x * 255 + .5).astype(np.uint8)); gone = np.zeros(x.shape[:2], np.uint8)
    for thick, *line in MODERN.get(name, []):
        cv2.polylines(gone, [np.array(line, np.int32)], False, 255, thick)
    if name == 'rain':
        k = cv2.GaussianBlur(cv2.fillPoly(np.zeros(x.shape[:2], np.float32), [TANK], 1), (0, 0), 1.2)[..., None]; k *= np.clip((np.arange(x.shape[1]) - 3262) / 14, 0, 1)[None, :, None] * np.clip((3336 - np.arange(x.shape[1])) / 14, 0, 1)[None, :, None] * np.clip((np.arange(x.shape[0]) - 424) / 14, 0, 1)[:, None, None]; x = (x * (1 - k) + np.roll(x, 34, 0) * k + .5).astype(np.uint8)
    Image.fromarray(cv2.inpaint(x, gone, 4, cv2.INPAINT_TELEA)).save(OUT / f'wide-{name}.webp', quality=92, method=6, use_sharp_yuv=True)
    H, W = h.shape[:2]; w, hh = 1024, 768; f = .5 * w / np.tan(np.radians(58 / 2))
    x, y = np.meshgrid(np.arange(w) - w / 2 + .5, np.arange(hh) - hh / 2 + .5); p = np.radians(pitch)
    y2, z2 = y * np.cos(p) - f * np.sin(p), y * np.sin(p) + f * np.cos(p)
    lon, lat = np.arctan2(x, z2) + np.radians(yaw), np.arctan2(-y2, np.hypot(x, z2))
    u, v = ((lon / (2 * np.pi) + .5) % 1 * W).astype(np.float32), ((.5 - lat / np.pi) * H).astype(np.float32)
    view = cv2.remap(h, u, v, cv2.INTER_CUBIC, borderMode=cv2.BORDER_WRAP)
    put(OUT / f'view-{name}.webp', np.clip(log(view), 0, 1), 82)
    return name, [round(float(q), 4) for q in env[:256].reshape(-1, 3).mean(0)]


def main():
    want = sys.argv[1:]
    (OUT / 'half').mkdir(parents=True, exist_ok=True)
    book = OUT.parent / 'means.json'
    means = json.loads(book.read_text()) if book.exists() else {}
    with cf.ProcessPoolExecutor(8) as pool:
        jobs = [pool.submit(make, n) for n in LAYERS if not want or n in want]
        jobs += [pool.submit(sky, n) for n in SKIES if not want or 'sky' in want or n in want]
        for j in jobs:
            name, mean = j.result(); means[name] = mean
    book.write_text(json.dumps({'layers': list(LAYERS), **{k: v for k, v in means.items() if k != 'layers'}}, indent=0) + '\n')
    size = sum(p.stat().st_size for p in OUT.glob('*.webp')), sum(p.stat().st_size for p in (OUT / 'half').glob('*.webp'))
    print(f'full {size[0] / 1e6:.1f} MB, half {size[1] / 1e6:.1f} MB')


if __name__ == '__main__':
    main()

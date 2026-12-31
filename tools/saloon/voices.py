"""Real people for the five who sit behind you.

    python tools/saloon/voices.py                    those of FREE below: recordings that belong to everybody
    python tools/saloon/voices.py folder             the same, and yours from that folder with them
    python tools/saloon/voices.py folder --only      yours alone

What a file of yours is for says its name: grunt*, shout*, end*, clap* or cheer* (wav, mp3, flac, m4a, ogg). One file may
hold as many takes as you like, with a breath of silence between them; they are cut apart here. If a name ends in -1 to
-5, that person always sits in that chair; everybody else sits wherever there is room.

    grunt   a small approval, hardly awake:  "mm-hm", "heh", "eh", "hm"
    shout   they rather like it:             "yeah", "hey", "hah"
    end     the song is over:                "well now", "alright", "not bad", "well, I'll be"
    clap    single claps, slow
    cheer   five stars, or the gold:         "woo-hoo", a whistle, a laugh

All of it is brought to one volume (LEVEL below) and put one after the other into docs/arcade/saloon/voices.mp3, and voices.json
says where each begins. Whatever is missing goes on being made up by crowd.js.
"""
import json, pathlib, re, subprocess, sys, urllib.parse, urllib.request
import numpy as np

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT, RAW, RATE = ROOT / 'docs/arcade/saloon', ROOT / 'build/saloon/voices/raw', 32000
KINDS = ['grunt', 'shout', 'end', 'clap', 'cheer']
LEVEL, PEAK = -20.0, .84  # every one of them is this loud (LUFS), and no peak goes above that
LONGEST = {'grunt': 1.4, 'shout': 1.6, 'end': 3.0, 'clap': .5, 'cheer': 5}
SOUND, ARCHIVE = 'https://cdn.freesound.org/previews/', 'https://archive.org/download/Red_Library_'
FREE = {  # all of it CC0, see CREDITS.md. Where it comes from; kind, chair (0: any, -1: any, and there are two of them on it), from, to, how fast (a little slow is an older man)
    'fs427972': (SOUND + '427/427972_4687265-hq.mp3', [
        ('grunt', 1, .55, .90, .96), ('grunt', 1, 3.22, 3.55, .96), ('grunt', 1, 9.18, 9.56, .96), ('grunt', 1, 15.28, 15.60, .96),
        ('grunt', 5, 1.95, 2.27, .85), ('grunt', 5, 4.37, 4.63, .85), ('grunt', 5, 8.11, 8.43, .85), ('grunt', 5, 10.33, 10.76, .85), ('grunt', 5, 11.66, 11.97, .85)]),
    'fs170781': (SOUND + '170/170781_377731-hq.mp3', [
        ('grunt', 2, 6.41, 7.06, .87), ('grunt', 2, 26.97, 27.55, .87), ('grunt', 2, 9.32, 10.06, .87), ('grunt', 4, 22.20, 22.69, .97), ('grunt', 4, 38.37, 39.07, .97),
        ('grunt', 3, 24.42, 24.70, .92), ('end', 2, 3.60, 4.50, .87), ('end', 4, 19.50, 20.18, .95)]),
    'fs818216': (SOUND + '818/818216_5287430-hq.mp3', [('grunt', 3, 0, .42, 1.0), ('grunt', 3, 0, .42, .93)]),
    'fs469603': (SOUND + '469/469603_2927958-hq.mp3', [('end', 3, .14, 1.62, .94)]),
    'fs154399': (SOUND + '154/154399_2592496-hq.mp3', [('clap', 0, a, a + .42, 1.0) for a in (.32, 1.46, 2.505, 3.53, 4.545)]),
    'fs42197': (SOUND + '42/42197_317797-hq.mp3', [('cheer', 0, .02, .92, 1.0)]),
    'ia-cattle': (ARCHIVE + 'Voices_Men_1/R21-22-Cowboy Shouts at Cattle.wav', [
        ('shout', 0, a, b, 1.0) for a, b in ((.08, .64), (9.72, 10.26), (10.78, 11.30), (11.33, 11.80), (16.10, 16.68), (17.88, 18.42), (20.66, 21.30), (3.97, 4.72))] + [('cheer', 0, 3.05, 3.70, 1.0)]),
    'ia-whoop': (ARCHIVE + 'Voices_Men_1/R21-21-Two Cowboys Whoop.wav', [('cheer', -1, .93, 2.51, 1.0), ('cheer', -1, 2.51, 4.88, 1.0), ('cheer', -1, 4.96, 7.48, 1.0)]),
    'ia-laugh': (ARCHIVE + 'Voices_Men_1/R15-32-Man Laughing Heartily.wav', [('end', 0, 8.08, 9.40, 1.0), ('end', 0, 13.95, 15.28, .95), ('cheer', 0, .58, 3.45, 1.0)]),
    'ia-two': (ARCHIVE + 'Crowds_Men/R07-31-Two Men Laughing.wav', [('cheer', -1, .52, 5.30, 1.0)]),
}


def loud(x):
    """How loud it is, in LUFS: as broadcasters measure it (ITU-R BS.1770), the loudest 400 ms of it."""
    f = np.fft.rfftfreq(len(x) + RATE, 1 / RATE)
    z = np.exp(-2j * np.pi * f / RATE)
    y = np.fft.rfft(x, len(x) + RATE)
    # the two filters of the standard, worked out for our rate: a head is in the way, and low notes count for less
    for f0, q, gain in ((1681.974, .7071752, 3.999844), (38.13547, .5003270, None)):
        k = np.tan(np.pi * f0 / RATE)
        a0 = 1 + k / q + k * k
        if gain is None:
            b = (1, -2, 1)
        else:
            v = 10 ** (gain / 20)
            w = v ** .4996667
            b = ((v + w * k / q + k * k) / a0, 2 * (k * k - v) / a0, (v - w * k / q + k * k) / a0)
        y = y * (b[0] + b[1] * z + b[2] * z * z) / (1 + 2 * (k * k - 1) / a0 * z + (1 - k / q + k * k) / a0 * z * z)
    e = np.concatenate([[0], np.cumsum(np.fft.irfft(y) ** 2)])
    w = int(.4 * RATE)
    return -.691 + 10 * np.log10((e[w:] - e[:-w]).max() / w + 1e-12)


def held(y):
    """Keeps the peaks under the ceiling by turning it down for the moment they take, not by cutting them off."""
    w = int(.004 * RATE)
    need = np.minimum(1, PEAK / np.maximum(np.abs(y), 1e-9))
    low = np.lib.stride_tricks.sliding_window_view(np.pad(need, w, constant_values=1), 2 * w + 1).min(1)
    return y * np.convolve(np.pad(low, w, mode='edge'), np.hanning(2 * w + 3)[1:-1] / np.hanning(2 * w + 3).sum(), 'valid')


def trim(y, kind, lead=.012, tail=.09):
    """Soft at both ends, and exactly as loud as all the others."""
    y = y.astype(np.float64).copy()
    i, o = int(RATE * (.002 if kind == 'clap' else lead)), min(len(y) // 2, int(RATE * (.22 if kind == 'clap' else tail)))
    y[:i] *= np.linspace(0, 1, i) ** .5
    y[-o:] *= .5 + .5 * np.cos(np.linspace(0, np.pi, o))
    for _ in range(12):
        y = held(y * 10 ** ((LEVEL - loud(y)) / 20))
    return y


def takes(x, kind):
    """Everything between two silences."""
    w = RATE // 100
    n = len(x) // w
    if n < 4:
        return []
    e = np.sqrt((x[:n * w].reshape(n, w) ** 2).mean(1)) + 1e-7
    floor, top = np.percentile(e, 8), np.percentile(e, 99.5)
    on = e > max(top * 10 ** (-28 / 20), min(floor * 3.2, top * .3))
    gap, out, a, still = 9 if kind == 'clap' else 24, [], None, 0
    for i, k in enumerate(list(on) + [False] * (gap + 1)):
        if k:
            a, still = (i if a is None else a), 0
        elif a is not None:
            still += 1
            if still > gap:
                b = i - still + 1
                if b - a >= (1 if kind == 'clap' else 6) and e[a:b].max() > top * .12:
                    out.append((a, b))
                a, still = None, 0
    lead = 1 if kind == 'clap' else 4
    return [trim(x[max(0, (a - lead) * w):min(len(x), (b + 14) * w, (a - lead) * w + int(LONGEST[kind] * RATE))], kind) for a, b in out]


def read(f, speed=1.0):
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', str(f), '-vn', '-ac', '1', '-af', f'highpass=f=80,highpass=f=80,lowpass=f=11000,aresample={RATE},asetrate={round(RATE * speed)},aresample={RATE}', '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.float32)


def fetch(name, url):
    f = RAW / name / ('a' + pathlib.PurePosixPath(url).suffix)
    if not f.exists():
        f.parent.mkdir(parents=True, exist_ok=True)
        with urllib.request.urlopen(urllib.request.Request(urllib.parse.quote(url, safe=':/'), headers={'User-Agent': 'Mozilla/5.0'}), timeout=60) as r:
            f.write_bytes(r.read(20_000_000))
    return f


def main(folder, free):
    got = []  # kind, chair or -1, sound
    if free:
        for name, (url, rows) in FREE.items():
            f, at = fetch(name, url), {}
            for kind, chair, a, b, speed in rows:
                x = at[speed] = at[speed] if speed in at else read(f, speed)
                got.append((kind, chair - 1, trim(x[int(a / speed * RATE):int(b / speed * RATE)], kind)))
    for f in sorted(pathlib.Path(folder).iterdir()) if folder else []:
        if f.suffix.lower() not in ('.wav', '.mp3', '.flac', '.m4a', '.ogg', '.aac'):
            continue
        kind = next((k for k in KINDS if f.stem.lower().startswith(k)), None)
        if not kind:
            print('  what is', f.name, 'for? Its name should begin with', ', '.join(KINDS))
            continue
        who, cut = re.search(r'-([1-5])$', f.stem), takes(read(f), kind)
        print(f'  {f.name}: {len(cut)} of', kind)
        got += [(kind, int(who[1]) - 1 if who else -1, y) for y in cut]
    rows, tape, at, rest = [], [np.zeros(int(.1 * RATE))], .1, int(.12 * RATE)
    for kind, chair, y in sorted(got, key=lambda g: KINDS.index(g[0])):
        rows.append([KINDS.index(kind), chair, round(at, 3), round(len(y) / RATE, 3)])
        tape += [y, np.zeros(rest)]
        at += (len(y) + rest) / RATE
    (OUT / 'voices.json').write_text(json.dumps({'takes': rows}), encoding='utf-8')
    mp3 = OUT / 'voices.mp3'
    if not rows:
        mp3.unlink(missing_ok=True)
        print('nobody here: they are made up again')
        return
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(RATE), '-ac', '1', '-i', '-', '-c:a', 'libmp3lame', '-b:a', '88k', '-map_metadata', '-1', str(mp3)], input=np.concatenate(tape).astype(np.float32).tobytes(), check=True)
    level = [loud(y) for _, _, y in got]
    print(f'each at {min(level):.1f} to {max(level):.1f} LUFS')
    print(', '.join(f'{sum(r[0] == i for r in rows)} {k}' for i, k in enumerate(KINDS)), f'- {at:.0f} s, {mp3.stat().st_size // 1024} KB')


if __name__ == '__main__':
    args = [a for a in sys.argv[1:] if a != '--only']
    if len(args) > 1 or args and not pathlib.Path(args[0]).is_dir():
        sys.exit(__doc__)
    main(args[0] if args else None, '--only' not in sys.argv)

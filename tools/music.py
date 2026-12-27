"""The Cascade Path FX songbook.

The 19th-century sources and game cue sheet are in docs/MUSIC.md. This is
an offline synthesizer. The ATmega receives one byte per sample, with all
the music, incidental effects and ambience already mixed.

Run python tools/music.py to audit the bank, or add a directory argument to
write individual WAVs. No inputs other than the scores in this file.
"""

from pathlib import Path
import sys
import wave
import numpy as np


RATE = 8000
TRACKS = [
    "Oh! Susanna", "Yankee Doodle", "Hail Columbia", "Auld Lang Syne",
    "Home, Sweet Home", "Philadelphia Gals", "Sailors' Hornpipe",
    "The Blue Bells of Scotland", "Lamplighters' Hornpipe", "Storm Cell",
    "Night Watch", "Columbia Rapids", "The Last Rose of Summer",
    "The Fishing Hole", "Gallopade Quadrille", "Axle Trouble",
    "Hull's Victory", "Hand Organ Hornpipe", "Last Light", "New York Gals",
    "Tick", "Black Powder", "Trout", "Caution", "Snap", "Made It",
]

# Movable do. 1..7 form the scale, 8 is the upper tonic, 9/a/b/c/d/e
# continue upward. J..O span 3..7 below. f is #4, L a lowered 7th
# below. Each character is a sixteenth of a whole note. A hyphen holds
# the last note and a period rests. Spaces group bars for the reader.
# A chord letter covers eight ticks (twelve in a waltz). Keys transpose
# both the top line and the band. The source melodies are excerpted and
# adapted to circular form, with the pickup given at the end of each loop.
SCALE = dict(zip("JKMNLO1234f56789abcde",
                 (-8, -7, -5, -3, -2, -1, 0, 2, 4, 5, 6, 7, 9, 11, 12, 14, 16, 17, 19, 21, 23)))
TRIADS = {
    'C': (0, 4, 7), 'D': (2, 5, 9), 'E': (4, 7, 11),
    'F': (5, 9, 12), 'G': (7, 11, 14), 'A': (9, 12, 16),
    'S': (2, 6, 9), 'B': (10, 14, 17),
}


def tune(key, bpm, band, melody, chords, pickup=0, meter=8):
    melody = ''.join(melody.split())
    chords = ''.join(chords.split())
    assert len(melody) == len(chords) * meter, (melody, len(melody), len(chords)*meter)
    return key, bpm, band, melody, chords, pickup, meter


# Clifton's 1848 dotted rhythm, with the alto taking the refrain.
SUSANNA = tune(62, 116, 'dance',
    '3-5-5--6 53--1-2- 33--2-1- 2---..12 '
    '3-5-5--6 53--1-2- 33--2-2- 1---..12 '
    '3-5-5--6 5-3-1--2 33--2-1- 2---..12 '
    '3-5-5--6 5-3-1--2 33--2-2- 1---.... '
    '4---4--- 6-6---.. 5--53-1- 2---..12 '
    '3--55--6 53--1--2 33--2-2- 1---..12',
    'CCCG CCGC CCCG CCGC FFCG CCGC', 2)

YANKEE = tune(67, 129, 'march',
    '1-1-2-3- 1-3-2-O- 1-1-2-3- 1---O-M- '
    '1-1-2-3- 4-3-2-1- O-M-N-O- 1---1--- '
    '1-1-N-K- N-1-L--- M-N-M-K- J---M--- '
    '1-1-N-K- N-1-L-M- M-N-O-2- 1---1-M-',
    'CCCG CFGC FFCC FFGC', 2)

COLUMBIA = tune(55, 108, 'march',
    '7-----8-9-----8- 7---5---7---.... 9-----a-b-----a- 9-8-7-8-9---..5- '
    '8---8--88---a--- 9-8-9-a-8---5--- a---a--aa---c--- b-a-b-c-a---..a- '
    '9---9--99---c--- 9---9--99---8--- 7---5---7---5--- 8-----------..5-',
    'GG GG GC GG CC GG CC FC GG GG GG CC', 2)

SYNE = tune(63, 108, 'waltz',
    '1-------1--- 1-------3--- 2-------1--- 2-------3--- '
    '1-------1--- 1-----3-5--- 6----------- 8-------6--- '
    '5-------3--- 3-----2-1--- 2-------1--- 2-------3--- '
    '1-------M--- N-------O--- 1----------- 1-------M---',
    'CCGG CCFF CCGG CFGC', 4, 12)

HOME = tune(65, 86, 'anthem',
    '5-----------.... 4-------2---.... 1-------2------- 3-----------..5- '
    '8-----7-6-----5- 5-------3---5--- 5---6---4---2--- 1-----------....',
    'CC FG CG CC FC CC FG CC')

PHILLY = tune(62, 114, 'dance',
    '3--34--4 5-445-3- 4-334-2- 43-33--1 '
    '3--34--4 5-445-6- 5--43-2- 1-----2- '
    '3-4-5-6- 5-445--3 4-334-2- 4344--3- '
    '3-4-5-6- 5-444-6- 5-565456 5-----M-',
    'CCGC CCGC CCGC CCGC', 2)

SAIL = tune(57, 149, 'reel',
    '85354654 35354654 31314242 31312-5- '
    '85354654 35354654 34567897 8-8-8-12 '
    '21M12142 31M13153 2OM12143 21ONM-45 '
    '64146486 53135385 68765432 1-1-1-5-',
    'CCCG CCGC GCGG FCGC', 2)

BLUEBELLS = tune(61, 86, 'hills',
    '8---7-6- 5---6-78 3-3-4-2- 1-----5- '
    '8---7-6- 5---6-78 3-3-4-2- 1-----54 '
    '3-1-3-5- 8---6-78 7-5-6-f- 5-----67 '
    '8---9876 5---6-78 3-3-4-2- 1-----5-',
    'CGCC CGCC CCFG CGCC', 2)

LAMPS = tune(57, 131, 'dance',
    '53535876 53535876 53536543 4-2-2-34 '
    '53535876 53535876 5645312O M-1-1-34 '
    '54345654 32123454 53536543 12345456 '
    '76567676 54345654 38324312 1-1-1-34',
    'CCCG CCGC CGGC CGGC', 2)

ROSE = tune(62, 82, 'lament',
    '3---8---7-6- 5---3---1-2- 3---5-3-2-5- 1-------1-2- '
    '3---8-7-6-5- 5---3---1-2- 3---5-3-4-2- 1-------1-2-',
    'CCGC CCGC', 4, 12)

FISHING = tune(62, 123, 'water',
    '6-------5--- 5-----3-2--- 2-------1--- 2-------8--- '
    '6-------5--- 5-----3-5--- 6----------- 8-------6--- '
    '5-------3--- 3-----2-1--- 2-------1--- 2-------3--- '
    '1-------M--- N-------O--- 1----------- 1-------8---',
    'FCGG FCFF CCGG CFGC', 4, 12)

HUNT = tune(50, 148, 'gallop',
    '9-e-d-c- b-8-9-b- a-6-8-a- b-8-9--- '
    '8-e-d-c- b-8-9-b- a-6-8-a- b-----8- '
    '8-e-d-c- b-8-9-b- a-6-8-a- b-8-9-99 '
    '8-e-d-c- b-8-9-b- a-6-8-a- b-----9-',
    'GFCF GFCF GFCF GFCF', 2)

HULL = tune(55, 125, 'march',
    '858a8589 a9878-ab c-ccdcbb a9ba85-- '
    '858a8589 8-8-8-87 8765f565 1-1-1-1- '
    '65678765 3-1-1-34 54567654 3-1-1-34 '
    '53855385 83885385 87658765 5-8-5-1-',
    'CCFC CCGC FCGC CCGC', 2)

ORGAN = tune(57, 133, 'reed',
    '85351358 642O1-23 46544321 132OM567 '
    '85351358 642O1-23 4654321O 1M321-5- '
    '35353535 46244624 35353535 135313M1 '
    '35353535 46244624 58765432 1-M-1-56',
    'CCFG CCGC CFCG CFGC', 2)

SUNSET = tune(65, 93, 'waltz',
    '8-----7-6-5- 5---3---5-3- 8-----7-6-f- 6-7-8---1-2- '
    '3---8-7-6-5- 5---3---1-2- 3---5-3-4-2- 1-------5-3-',
    'CFSG CCGC', 4, 12)

NEWYORK = tune(64, 106, 'reed',
    '1-3-3--2 1-M-M--- 2-4-4--2 N-----2- '
    '1-3-5--4 3-3-M--N N-1-O-1- M-----M- '
    '2-4-4--2 1-M-M--- 2-4-4--2 N-----2- '
    '1-3-5--4 3-3-M--N N-1-O-1- 1-------',
    'CCGF CCGG GCGF CCGC')

# The alarm scenes shift familiar material into a minor key, use a lower
# register and thin out the top line. The sounds of the crossing and storm
# are synthesized in scene(), once at build time.
STORM = tune(60, 85, 'storm', SYNE[3][:96], 'CCGG CCFF', 4, 12)
WATCH = tune(55, 126, 'alarm', COLUMBIA[3][:128], 'GG GG GC GG CC GG CC GC', 2)
RAPIDS = tune(60, 142, 'whitewater', SAIL[3], SAIL[4], 2)
AXLE = tune(55, 98, 'wood', ORGAN[3][64:], 'CGCG CGGC', 2)

BOOK = [
    SUSANNA, YANKEE, COLUMBIA, SYNE, HOME, PHILLY, SAIL, BLUEBELLS, LAMPS,
    STORM, WATCH, RAPIDS, ROSE, FISHING, HUNT, AXLE, HULL, ORGAN, SUNSET, NEWYORK,
]


# Additive partial levels, attack in seconds, exponential decay, vibrato
# depth and transient pitch scoop in semitones. Oscillators above 3.55 kHz
# are omitted so the 8 kHz output stays clean, even on the highest notes.
VOICES = {
    'banjo': ((1, .56, .56, .19, .28, .08, .13, .08), .002, 5.0, 0, .12),
    'guitar': ((1, .47, .25, .16, .11, .06, .05), .003, 3.6, 0, .06),
    'fiddle': ((1, .48, .33, .26, .22, .13, .10), .022, .28, .17, -.30),
    'bass': ((1, .80, .53, .45, .22, .15, .06), .006, 3.15, 0, .23),
    'whistle': ((1, .23, .22, .04, .096, .042), .024, .35, .10, -.21),
    'reed': ((1, .12, .47, .11, .19, .08, .11), .012, .52, .07, -.07),
    'brass': ((1, .65, .28, .21, .1, .08), .016, .78, .05, -.24),
    'string': ((1, .37, .29, .10, .095, .05), .08, .25, .065, -.08),
    'box': ((1, .25, .04, .41, .22, .06), .003, 7, 0, .09),
}
TAU = 2 * np.pi


def instrument(voice, pitch, duration):
    partials, attack, decay, vib, bend = VOICES[voice]
    freq = 440 * 2**((pitch - 69) / 12)
    x = np.arange(max(1, round(duration * RATE))) / RATE
    drift = bend * np.exp(-65 * x)
    if vib:
        drift += vib * np.minimum(x * 3, 1) * np.sin(TAU * 5.2 * x)
    phase = TAU * freq * np.cumsum(2**(drift / 12)) / RATE
    y = np.sin(phase)
    for n, amp in enumerate(partials[1:], 2):
        if n * freq > 3550:
            break
        y += amp * np.sin(phase * n + n * .63) * np.exp(-decay * n * .31 * x)
    env = np.minimum(x / attack, 1) * np.exp(-decay * x)
    release = min(.035 if vib else .018, duration / 4)
    env *= np.minimum(1, (duration - x) / release)
    return y * env


def impact(rng, high, low, rate, length, grit):
    # Untuned attacks. The residual tap is audible through a small piezo.
    x = np.arange(round(length * RATE)) / RATE
    tone = np.sin(TAU * (low*x + (high-low)*(1 - np.exp(-rate*x))/rate))
    hiss = rng.standard_normal(x.size)
    return (tone + grit * hiss * np.exp(-x * 12)) * np.exp(-6*x / length)


def wind(rng, n, center, width):
    bins = np.fft.rfftfreq(n, 1/RATE)
    band = np.exp(-.5 * ((bins-center) / width)**2)
    band[0] = 0
    y = np.fft.irfft(band * np.fft.rfft(rng.standard_normal(n)), n=n)
    return y / np.std(y)


class Mix:
    def __init__(self, seconds, index):
        self.y = np.zeros(round(seconds * RATE / 256) * 256)
        self.rng = np.random.default_rng(1848 + index)

    def add(self, sample, signal, level):
        out = self.y
        pos = round(sample) % len(out)
        span = min(len(out) - pos, len(signal))
        out[pos:pos+span] += level * signal[:span]
        if span < len(signal):
            out[:len(signal)-span] += level * signal[span:]

    def print_pcm(self, level):
        # Two early reflections and one quieter return, continuous across
        # page zero. Quantize only the final mix.
        y = self.y - np.mean(self.y)
        y += .115*np.roll(y, 307) + .085*np.roll(y, 719) + .056*np.roll(y, 1523)
        y *= level / np.std(y)
        y = 128 + 111*np.tanh(y/111)
        return np.rint(y).astype('u1').tobytes()


LEAD = {
    'dance': ('banjo', 'fiddle'),
    'march': ('whistle', 'brass'),
    'anthem': ('reed', 'fiddle'),
    'waltz': ('fiddle', 'reed'),
    'reel': ('fiddle', 'banjo'),
    'hills': ('whistle', 'fiddle'),
    'gallop': ('banjo', 'fiddle'),
    'water': ('guitar', 'whistle'),
    'reed': ('reed', 'box'),
    'lament': ('whistle', 'string'),
    'storm': ('string', 'reed'),
    'alarm': ('brass', 'fiddle'),
    'whitewater': ('fiddle', 'reed'),
    'wood': ('box', 'guitar'),
}


def scene(mix, style):
    n = mix.y.size
    rng = mix.rng
    p = TAU * np.arange(n) / n
    if style in ('water', 'whitewater', 'storm'):
        river = wind(rng, n, 640, 520) + .33 * wind(rng, n, 2100, 490)
        swell = .7 + .2 * np.cos(3*p) + .1 * np.cos(11*p)
        mix.y += river * swell * (.058 if style == 'water' else .141)
    if style == 'water':
        # Water drops with a rising cavity resonance, paired in the eddies.
        for part in (.015, .029, .267, .55, .56, .878):
            mix.add(n*part, impact(rng, 380, rng.integers(1020, 1480), 48, .14, .06), .32)
    if style == 'storm':
        rumble = wind(rng, n, 188, 96) + .28*wind(rng, n, 410, 130)
        for start in (.028, .57, .63):
            t = ((np.arange(n) - int(n*start)) % n) / RATE
            mix.y += rumble * np.exp(-1.6*t) * (.54 + .22*np.cos(51*t))
            mix.add(n*start, impact(rng, 635, 134, 70, .45, 1.07), .39)
    if style == 'wood':
        for part in (.008, .052, .083, .505, .55):
            mix.add(n*part, impact(rng, 1100, 251, 155, .23, .56), .81)
    if style in ('hills', 'lament'):
        mix.y += .028 * wind(rng, n, 610, 191) * (1 + .74*np.cos(2*p))


def arrange(index):
    key, bpm, style, notes, chords, pickup, meter = BOOK[index]
    mix = Mix(len(notes) * 15 / bpm, index)
    tick = len(mix.y) / len(notes)
    quiet = style in ('hills', 'water', 'lament', 'anthem', 'waltz')
    minor = style in ('storm', 'alarm', 'whitewater', 'wood')
    swing = .12 if style in ('dance', 'reel', 'wood', 'reed') else 0
    pluck = impact(mix.rng, 1410, 670, 220, .051, .32)
    drum = impact(mix.rng, 340, 124, 55, .18, .126)
    snare = impact(mix.rng, 270, 245, 74, .16, .96)

    def beat(t):
        return tick * (t + pickup + (swing if int(t) % 2 else 0))

    def play(when, duration, semitone, voice, loudness):
        if minor and semitone % 12 in (4, 9, 11):
            semitone -= 1
        length = (beat(when + duration) - beat(when)) / RATE
        audio = instrument(voice, key + semitone, length)
        mix.add(beat(when), audio, loudness)

    leads = ('banjo', 'fiddle', 'reed') if index == 0 else LEAD[style]
    for t, ch in enumerate(notes):
        if ch in '.-':
            continue
        end = t + 1
        while end < len(notes) and notes[end] == '-':
            end += 1
        duration = end - t
        lead = leads[t * len(leads) // len(notes)]
        top = SCALE[ch]
        gain = (1.05, .83, .94, .81)[t % 4]
        if lead in ('banjo', 'guitar', 'box'):
            # Let the strings ring across the following beat.
            play(t, duration + 1.3, top, lead, 1.16*gain)
        else:
            play(t, .97*duration, top, lead, gain * (.78 if minor else .94))
        if duration >= 4 and style in ('anthem', 'hills', 'waltz', 'march', 'alarm'):
            play(t+.045, .95*duration, top-12, 'string', .28)
        if lead == 'fiddle' and duration > 1:
            play(t+.05, duration*.91, top+.073, lead, .165)
        # The opening refrain gains a second picked voice. Let the lead
        # fall away first on long notes in the concluding homecoming.
        if index == 0 and t >= 128:
            play(t+.025, duration+1, top+12, 'banjo', .18)
        if style == 'anthem' and t >= 64:
            play(t+.07, duration, top-12, 'brass', .23)

    for i, symbol in enumerate(chords):
        t = meter*i
        root, third, fifth = TRIADS[symbol]
        low = root - 12
        while key+low > 50:
            low -= 12
        while key+low < 39:
            low += 12
        if i % 2 and symbol == chords[i-1] and not quiet:
            low += 7 if key+low < 45 else -5
        harmony = tuple(x-12 if x > 5 else x for x in (root, third, fifth))
        play(t, 7.7 if quiet else 4.3, low, 'bass', .53 if quiet else .61)
        if quiet:
            for a, semi in enumerate(harmony):
                if style != 'water' or not i % 2:
                    play(t+a*.13, meter, semi-12, 'string', .142)
            contour = (0, 2, 1, 2, 0, 2) if i % 2 else (0, 1, 2, 1, 0, 1)
            for step in range(meter // 2):
                if style == 'lament' and step % 2:
                    continue
                pos = contour[step]
                semi = (root, third, fifth)[pos] - 12
                play(t+2*step, 4, semi, 'guitar', .41 if step % 2 else .46)
                if step == 2 and i % 2 and style in ('water', 'waltz', 'hills'):
                    play(t+2*step+.07, 4, semi + 12, 'box', .19)
            continue
        # Off-beat chops from a second instrument and a walking bass.
        for j in range(2, meter, 4):
            for k, semi in enumerate(harmony):
                play(t+j+.037*k, 1.83, semi, 'guitar', .22)
        if style in ('dance', 'reed', 'reel', 'whitewater', 'wood'):
            play(t+4, 3.55, low+7, 'bass', .345)
            play(t+5, 2.6, harmony[1], 'banjo', .164)
            play(t+7, 2.2, harmony[2], 'banjo', .161)
            mix.add(beat(t+2), pluck, .182)
            mix.add(beat(t+6), pluck, .16)
        if style in ('gallop', 'march', 'alarm', 'whitewater', 'storm'):
            mix.add(beat(t), drum, .48)
            if style in ('gallop', 'march', 'alarm'):
                play(t+4, 3.7, low+7, 'bass', .398)
                play(t+.051, 6.7, harmony[2]-12, 'brass', .185)
                if i % 2:
                    play(t+4, 3.8, harmony[1]+12, 'box', .142)
            mix.add(beat(t+4), snare, .21 if style == 'march' else .296)
            if style in ('gallop', 'alarm', 'whitewater'):
                mix.add(beat(t+5), drum, .38)
                mix.add(beat(t+6), pluck, .29)
                mix.add(beat(t+7), pluck, .2)
            if i % 4 == 3 and style in ('alarm', 'march'):
                for j in range(6, 8):
                    mix.add(beat(t+j), snare, .15)
    scene(mix, style)
    # Keep the song continuous. The pickup precedes beat zero on each pass.
    return mix.print_pcm(19.5 if quiet else 23)


def effect(index):
    duration = (.064, .384, .32, .256, .192, .48)[index-20]
    mix = Mix(duration, index)
    if index in (21, 24):
        mix.add(0, impact(mix.rng, 1770, 170, 82, duration*.72, 1.35), .78)
        mix.add(490, impact(mix.rng, 468, 133, 62, duration*.48, .49), .61)
    else:
        notes = {20: (76,), 22: (81, 88), 23: (78, 74), 25: (67, 71, 79)}[index]
        for i, note in enumerate(notes):
            length = duration / len(notes)
            mix.add(i*length*RATE, instrument('box', note, length*.88), .66)
    y = np.frombuffer(mix.print_pcm(22), dtype='u1').astype(float) - 128
    y[:16] *= np.linspace(0, 1, 16)
    y[-96:] *= np.linspace(1, 0, 96)
    return np.rint(y+128).astype('u1').tobytes()


def render(i):
    """Return a page-aligned unsigned mono 8 kHz PCM byte string."""
    if not 0 <= i < len(TRACKS):
        raise IndexError(i)
    return arrange(i) if i < len(BOOK) else effect(i)


if __name__ == '__main__':
    total = 0
    for i, title in enumerate(TRACKS):
        raw = render(i)
        assert len(raw) % 256 == 0 and 0 < min(raw) < 128 < max(raw) < 255
        total += len(raw)
        if len(sys.argv) > 1:
            out = Path(sys.argv[1])
            out.mkdir(parents=True, exist_ok=True)
            with wave.open(str(out / f'{i:02d}.wav'), 'wb') as f:
                f.setparams((1, 1, RATE, 0, 'NONE', 'not compressed'))
                f.writeframes(raw)
        print(f'{i:2d}  {title:<29s} {len(raw):>7,d} B  {len(raw)/RATE:6.3f} s')
    print(f'Bank: {total:,} bytes, {total/RATE:.3f} seconds')

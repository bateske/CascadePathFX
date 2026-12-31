"""The game's songbook, for the saloon's piano.

    python tools/saloon/songs.py

Takes the melodies out of tools/music.py and writes docs/arcade/saloon/songs.json: what is played, when,
and what the sheet of it says. Run it after a change to the music.
"""
from pathlib import Path
import json
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
import music  # noqa: E402

# what stands under the title, how it is to be played, and what they call whoever plays it to the last note
WORDS = [
    ('S. C. Foster, 1848', 'Lively', 'Banjo on Your Knee'),
    ('An old air, author unknown', 'Brisk, as on parade', 'Feather in the Cap'),
    ("The President's March, 1789", 'With dignity', 'Full Dress'),
    ('Scots air, as a waltz', 'Slow, and mean it', 'Old Acquaintance'),
    ('H. R. Bishop, 1823', 'Tenderly', 'Not a Dry Eye'),
    ("From Rudolph's Three Airs, 1846", 'Saucy', 'Belle of the Levee'),
    ('Old hornpipe', 'Fast. Then faster', 'Sea Legs'),
    ('Scots air', 'Easy', 'Highland Heart'),
    ('Old hornpipe', 'Skipping', 'Keeper of the Flame'),
    ('After Auld Lang Syne', 'Dark and heavy', 'Thunder in Both Hands'),
    ('After Hail Columbia', 'Softly, someone sleeps', 'Wide Awake'),
    ("After the Sailors' Hornpipe", 'Hold on to your hat', 'White Knuckles'),
    ('Irish air, words by T. Moore', 'With feeling', 'The Barkeep Wept'),
    ('After Auld Lang Syne', 'Lazily', 'Quiet Water'),
    ("From Bissell's Right and Left", 'At a gallop', 'Dust on the Floor'),
    ('After the Hand Organ Hornpipe', 'Lame in one wheel', 'Grease to the Elbow'),
    ('Contra dance, for Capt. Hull', 'Boldly', 'Old Ironsides'),
    ('Old hornpipe', 'Like clockwork', "The Grinder's Envy"),
    ('After the Last Rose', 'As the sun goes', 'The Long Shadow'),
    ("From Rudolph's Three Airs, 1846", 'With a swagger', 'Bowery Fingers'),
]
SWING, MINOR = ('dance', 'reel', 'wood', 'reed'), ('storm', 'alarm', 'whitewater', 'wood')


def chart(i):
    key, bpm, style, notes, chords, pickup, meter = music.BOOK[i]
    size = round(len(notes) * 15 / bpm * music.RATE / 256) * 256
    flat = style in MINOR
    bend = lambda s: s - 1 if flat and s % 12 in (4, 9, 11) else s
    line = []
    for t, c in enumerate(notes):
        if c in '-.':
            continue
        end = t + 1
        while end < len(notes) and notes[end] == '-':
            end += 1
        line.append([t, end - t, key + bend(music.SCALE[c])])
    under = [sorted({(key + bend(s)) % 12 for s in music.TRIADS[c]}) for c in chords]
    by, how, name = WORDS[i]
    return dict(title=music.TRACKS[i], by=by, how=how, name=name, key=key, minor=flat, bpm=bpm, ticks=len(notes),
                size=size, pickup=pickup, meter=meter, swing=.12 if style in SWING else 0, notes=line, chords=under)


if __name__ == '__main__':
    songs = [chart(i) for i in range(len(music.TRACKS))]
    out = HERE.parents[1] / 'docs/arcade/saloon/songs.json'
    out.write_text('[\n' + ',\n'.join(json.dumps(s, separators=(',', ':')) for s in songs) + '\n]\n', encoding='utf-8', newline='\n')
    print(out.stat().st_size, 'bytes,', sum(len(s['notes']) for s in songs), 'notes')

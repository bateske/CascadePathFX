# The trail songbook

The banjo starts **Oh! Susanna**. A fiddle takes over on the second verse, and a reed carries the refrain above a second set of picked strings. At the river, the **Sailors’ Hornpipe** returns in a minor key when the current turns dangerous. Listen closely while fishing for the answer to **Auld Lang Syne** behind the water drops.

The score draws on 19th-century American sheet music, including imported airs, fiddle tunes, marches and dances. Several printings postdate the wagon’s 1848 departure. The musical choices give each scene its own sound, with no claim that specific travelers played these tunes at those places. Some of the American songs circulated in blackface minstrelsy. The game uses instrumental melodies only. The [Library of Congress discusses that history](https://www.loc.gov/collections/music-of-nineteenth-century-ohio/articles-and-essays/understanding-the-music/).

## Score sources

The following public-domain editions are scans held by the Library of Congress. The arranger names identify the printed versions. The game uses excerpts, transpositions, newly voiced accompaniments, altered rhythms and variations for seamless loops. Track numbers below are zero-based.

| Tracks | Game cue | Printed source |
|---|---|---|
| 00 | Oh! Susanna | Stephen Foster, [William Clifton arrangement, 1848](https://tile.loc.gov/storage-services/public/music/mussm2-sm1848-440920/mussm2-sm1848-440920.pdf#page=2), pp. 4–5, vocal line and refrain |
| 01 | Yankee Doodle | [The National Air of Yankee Doodle](https://tile.loc.gov/storage-services/public/music/musihas-100010483/musihas-100010483.pdf#page=2), Boston, Oliver Ditson, plate 1228. Library copy annotated “after 1845”, see [Ditson’s imprint history](https://imslp.org/wiki/Oliver_Ditson) |
| 02, 10 | Hail Columbia, Night Watch | William Striby, [The Battle of Buena Vista, 1847](https://tile.loc.gov/storage-services/public/music/mussm2-sm1847-072360/mussm2-sm1847-072360.pdf#page=11), p. 12 |
| 03, 09, 13 | Auld Lang Syne, Storm Cell, The Fishing Hole | F. M. Sulzner, [Auld Lang Syne Waltz, 1851](https://tile.loc.gov/storage-services/public/music/mussm2-sm1851-160570/mussm2-sm1851-160570.pdf#page=4), Trio, p. 5 |
| 04 | Home, Sweet Home | Henry Bishop, [James C. Macy arrangement, 1883](https://tile.loc.gov/storage-services/public/music/mussm-sm1883-17251/mussm-sm1883-17251.pdf#page=3), refrain, p. 4 |
| 05, 19 | Philadelphia Gals, New York Gals | G. F. Rudolph, [Three Favorite Airs, 1846](https://tile.loc.gov/storage-services/public/music/mussm2-sm1846-061010/mussm2-sm1846-061010.pdf), nos. 1 and 2 |
| 06, 08, 11, 15, 16, 17 | Sailors’ Hornpipe, Lamplighters’ Hornpipe, Columbia Rapids, Axle Trouble, Hull’s Victory, Hand Organ Hornpipe | W. L. Hayden, [Nine Famous Hornpipes, 1885](https://tile.loc.gov/storage-services/public/music/mussm-sm1885-11881/mussm-sm1885-11881.pdf#page=2), pp. 3–4. Rapids varies Sailors’ Hornpipe. Axle Trouble uses the second strain of Hand Organ Hornpipe. |
| 07 | The Blue Bells of Scotland | H. R. Palmer, [Concert Serial of the Church Choral Union of New York City, 1883](https://tile.loc.gov/storage-services/public/music/mussm-sm1883-07010/mussm-sm1883-07010.pdf#page=33), p. 33 |
| 12, 18 | The Last Rose of Summer, Last Light | A. H. Rosewig, [Last Rose of Summer, 1883](https://tile.loc.gov/storage-services/public/music/mussm-sm1883-24717/mussm-sm1883-24717.pdf#page=2), p. 2 |
| 14 | Gallopade Quadrille | T. Bissell, [Right and Left, 1856](https://tile.loc.gov/storage-services/public/music/mussm2-sm1856-330290/mussm2-sm1856-330290.pdf#page=3), primo, p. 3 |

## Rehearse the whole bank

From the repository root, run `python tools/music.py build/audio` with NumPy installed. This writes numbered WAV files, audits peak levels and checks that every cue fits a whole number of 256-byte FX pages. The command also works without the output directory to print just the audit.

[music.py](../tools/music.py) synthesizes every sample from the notes and envelopes in the source. It uses no external samples or recordings. Picked strings have a sharp attack and faster decay in their upper partials. Sustained notes can bend into tune and grow a little vibrato. A seeded noise generator supplies thunder, spray, wind and percussion. Note tails and short room echoes wrap back across the loop point. The mixer renders at the intended sample rate and quantizes only once.

The 20 loops use 2,839,296 bytes, or 354.912 seconds of unsigned 8-bit mono at 8,000 samples per second. The firmware streams the music and mixes sound effects over it.

## The sounds in your hands

The 44 effects add 228,608 bytes. [sounds.py](../tools/sounds.py) makes them from damped partials, noise, bubbles and plucked strings, again with no recordings. Run `python tools/sounds.py build/sounds` for WAV files and a clickable sound board, `build/sounds/index.html`.

The game has two effect channels. Small sounds, such as a page, a coin or a footstep, play over the music. Large ones, such as the rifle, the rapids or the bell for a death, push the music down to under a third within 10 ms and let it return over a fifth of a second. The console’s speaker says little below 500 Hz, so heavy sounds carry their weight in the overtones.

## The sound of the films

Each of the 16 films has its own soundtrack of wind, water, wood, hooves and bells, made the same way and without recordings. It is one strip of 8,000 samples a second, exactly 256 for each picture, so sound and picture cannot drift apart. A film starts its tune from the first bar, which lets a bell land on the beat.

In the data bank every 128 samples of a film or an effect follow one byte that says how loud the band may play. That is how the music steps back before the first crack of a spoke, and why nothing at all is heard while the raft is behind the wave.

The scores are in [tools/foley](../tools/foley), one file per film. The note at the top of each says what the film should sound like and why. [BUILDING.md](../BUILDING.md#artwork) shows how to record and check one.

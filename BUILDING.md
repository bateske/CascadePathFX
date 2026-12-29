# Building Cascade Path FX

Run the commands from the repository root. The game has no dependency on the CHGame checkout, a microSD card, video clips or downloaded music.

## Tools

- Python 3.10 or later with NumPy, Pillow, Numba and SciPy. Version 1.1 was built with Python 3.13, NumPy 2.5.2, Pillow 12.1.1, Numba 0.67 and SciPy 1.18.
- AVR GCC with avr-libc, avr-size and avr-objcopy on PATH. The release used Arduino’s 7.3.0-atmel3.6.1-arduino7 toolchain. The Windows build helper also checks the Arduino15 folder.
- Arduboy2, the Arduino core and Leonardo variant are under [deps](deps).
- An optional C++11 compiler for the native state machine tests and C++17 for the Ardens tests.
- Windows and a graphics card with OpenGL 4.3, only for re-shooting the artwork. The finished strips are in [art](art), so an ordinary build needs neither.

## Release commands

```sh
python -m pip install -r requirements.txt
python tools/pack.py
python tools/build.py --clean
python tools/package.py
```

The last command writes two installable packages plus SHA256SUMS.txt to the build directory. It reopens the ZIP files, checks the data, validates the HEX checksums and confirms that the save sectors are blank.

| Package | First device | Chip select |
|---|---|---|
| CascadePathFX.arduboy | ArduboyFX, also includes the Mini binary | PD1 |
| CascadePathFX-FXC-Mini.arduboy | ArduboyMini for FX-C and Mini | PE2 |

Re-run the packer after editing the C++ text or graphics. It links the strings in T(...) calls to 16-bit FX offsets and writes generated copies of CascadePathFX.cpp and display.h into build. Edit the originals under src. The shared asset offsets and a bank identifier in build/assets.h tie both firmware files to their matching bank.

## Artwork

Pictures are GLSL scenes under [tools/studio](tools/studio). Shooting one renders it on the graphics card with 64 samples per pixel, cuts every sample to black or white in the shader and prints the result as a one-bit PNG strip in `art`. The packer reads only those strips.

```sh
python tools/studio/studio.py proof westbound
python tools/studio/studio.py shoot westbound
python tools/pack.py
```

| Folder | Holds |
|---|---|
| tools/studio/lib | Shared models: people, faces, animals, wagon, water, weather, buildings, and the light that falls on them |
| tools/studio/films | The 16 films, one file each |
| tools/studio/loops | Road views, roadside scenes, journal engravings, map, fields and rivers |
| tools/studio/sprites | Hunter, animals, boat, fish and raft |

The films have their own sound, one strip in [art/sound](art/sound) for each strip of pictures, 256 samples to a picture. [tools/foley](tools/foley) holds one score per film and the instruments they share. An ordinary build uses the finished strips.

```sh
python tools/foley/foley.py record lightning
python tools/foley/foley.py sheet lightning --out sheet.png
python tools/foley/foley.py play lightning --out lightning.mp4
```

`sheet` prints the pictures above their own sound, which is how the timing is checked. `play` needs FFmpeg.

[The direction notes](tools/studio/DIRECTION.md) explain the look, the lab settings and the strip sizes the game expects.

[The reel packer](tools/reel.py) stores each film as changes from picture to picture. A loop can start anywhere, so its pictures are packed one by one. Both unpack directly into the screen buffer and need no working memory of their own.

## Browser arcade

GitHub Pages serves [the saloon](https://bateske.github.io/CascadePathFX/) from `/docs` on `main`. The page runs the released FX package in Ardens Player. Start a server to try it from a checkout, because the browser will not load the cartridge from a file:

```sh
python -m http.server 8000 --bind 127.0.0.1 --directory docs
```

The room, the doors and the cabinet are models too, lit by lamps and cut into flat tones in the shader. They live in [tools/arcade](tools/arcade) and print to `docs/arcade`:

```sh
python tools/arcade/type/cut.py
python tools/arcade/paint.py proof cabinet --scale .5 --out cabinet.png
python tools/arcade/paint.py print
python tools/arcade/knock.py
```

`cut.py` cuts the wood type, `paint.py` paints the pictures on a Windows graphics card and `knock.py` makes the creaks and knocks of the building. `paint.py` also needs OpenCV and `cut.py` needs fontTools.

[arcade.mjs](tools/tests/arcade.mjs) opens the page in an installed Chrome, Edge or Firefox, presses its buttons and takes pictures. It needs Node 22 or later and nothing else.

```sh
node tools/tests/arcade.mjs --size 1440x900 "ready; click #start; wait 3000; key KeyZ; wait 1000; shot play.png"
```

To publish a new version of the game, copy the tested `build/CascadePathFX.arduboy` to `docs/arcade` and raise the version in the query strings of `docs/index.html` and of `player.html`, `player.js`, `saloon.js` and `saloon.css` beside it. Ardens keeps saves by cartridge, so a changed cartridge starts with a blank journal.

## Memory and timing

| Resource | v1.1.0 |
|---|---:|
| Flash program, each target | 23,442 of 28,672 bytes |
| Static SRAM including 1,024-byte screen and 256-byte audio buffer | 1,819 of 2,560 bytes |
| Available before stack use | 741 bytes |
| Minimum remaining stack margin observed in Ardens | 608 bytes |
| Rolling and stationary landscape frames | 11,520 frames / 3,509,983 bytes |
| Wagon from behind | 6,912 frames / 1,849,119 bytes |
| Storm and snow on the road | 1,792 frames / 629,572 bytes |
| Full-screen films | 5,807 frames / 906,692 bytes |
| Animated roadside decisions | 2,304 frames / 363,474 bytes |
| Camp illustrations | 18 plates / 5,344 bytes |
| 20 loops and 44 sound effects | 3,069,690 bytes |
| Soundtracks of the 16 films | 1,498,206 bytes |
| Entire data bank, including text, maps, fields, masks, tables and padding | 12,390,144 bytes |
| Save space | 8,192 bytes |

At 16 MHz, Timer 3 interrupts at 8,000 Hz and Timer 4 drives PWM. The interrupt reads only the circular PCM buffer. The main loop refills a 128-byte half every 16 ms and runs the game on alternate refills. The screen is a single page-major 128×64 bitmap. Films, road views, roadside scenes and fields all play at one picture per game tick, 31.25 per second. The road uses 768 bytes of the screen with a HUD above and below. Animated actors use separate opacity masks.

For standalone installation the bank ends right below the two save sectors, which start at page 0xffe0. Its first page depends on how well the art packs. Look for DATA_PAGE in build/assets.h. A cart builder can place the data elsewhere by patching the data and save pointers at vector offsets 0x14 and 0x18. The game checks the bank identifier and the save range before entering the title screen. Never upload only a HEX or combine different builds.

[Journal code](src/journal.h) appends a sequence number, 193-byte AVR journal and CRC to one fresh 256-byte page per checkpoint. After 16 writes it switches sectors and erases the older sector. On startup it reads the 32 record headers, checks the newest record and steps back over partially programmed pages. Reinstallation can still erase saves. The supplied save file contains only 0xff bytes.

## Tests and art review

Build a host copy of the linked game and run button-driven journeys and staged cases.

```sh
c++ -std=c++11 -O2 -Ibuild -Isrc tools/voyage.cpp -o build/voyage
./build/voyage
python tools/review.py
python tools/gallery.py
```

The host build uses the same renderer and game logic with an in-memory flash device. It checks both answers to every journal entry, 85 consecutive writes, a damaged save, three careers, both endings at The Dalles and a lost party. Its staged captures let the gallery show places and incidents without relying on a random trip. The native host uses wider integers and may produce a different sequence of events from AVR.

Follow [the Ardens instructions](tools/tests/README.md) to verify the actual AVR programs. After running the two full routes with the default test output folder and building the packages, run:

```sh
python tools/tests/cartridge.py
```

This unpacks the first binary of each downloadable file, patches its flash vectors for a different data location, runs a fixed camp replay and compares all 8 KiB of saves against the original run. No hardware is written by any test.

## Gallery

The gallery script generates the animated header, gameplay GIFs, journal screenshots and a 1280×640 social preview in `docs/`.

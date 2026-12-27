# Building Cascade Path FX

Run the commands from the repository root. The game has no dependency on the CHGame checkout, a microSD card, video clips or downloaded music.

## Tools

- Python 3.10 or later with Pillow and NumPy. The release used Python 3.12, Pillow 13.0.0 and NumPy 2.3.5.
- AVR GCC with avr-libc, avr-size and avr-objcopy on PATH. The release used Arduino’s 7.3.0-atmel3.6.1-arduino7 toolchain. The Windows build helper also checks the Arduino15 folder.
- Arduboy2, the Arduino core and Leonardo variant are under [deps](deps).
- An optional C++11 compiler for the native state machine tests, C++17 for the Ardens tests and FFmpeg for rendering the launch video.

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

## Memory and timing

| Resource | v1.0.0 |
|---|---:|
| Flash program, each target | 25,892 of 28,672 bytes |
| Static SRAM including 1,024-byte screen and 256-byte audio buffer | 1,943 of 2,560 bytes |
| Available before stack use | 617 bytes |
| Minimum remaining stack margin observed in Ardens | 292 bytes |
| Rolling and stationary landscape frames | 9,216 frames / 7,077,888 bytes |
| Projected wagon camera | 3,456 frames / 2,654,208 bytes |
| Full-screen films | 1,965 frames / 2,012,160 bytes |
| Animated roadside decisions | 1,152 frames / 589,824 bytes |
| Camp illustrations | 18 plates / 9,216 bytes |
| 20 loops and six one-shot effects | 2,852,864 bytes |
| Entire data bank, including text, maps, fields, masks, tables and padding | 15,503,360 bytes |
| Save space | 8,192 bytes |

At 16 MHz, Timer 3 interrupts at 8,000 Hz and Timer 4 drives PWM. The interrupt reads only the circular PCM buffer. The main loop refills a 128-byte half every 16 ms and runs the game on alternate refills. The screen is a single page-major 128×64 bitmap. Movies occupy 1,024 bytes per frame. The road uses 768 bytes with a HUD above and below. Pre-rendered perspective scenes play at 15.625 frames per second. The profile panorama steps every four game ticks. Animated actors use separate opacity masks.

For standalone installation the bank starts at page 0x1350. Two save sectors follow at page 0xffe0. A cart builder can place the data elsewhere by patching the data and save pointers at vector offsets 0x14 and 0x18. The game checks the bank identifier and the save range before entering the title screen. Never upload only a HEX or combine different builds.

[Journal code](src/journal.h) appends a sequence number, 193-byte AVR journal and CRC to one fresh 256-byte page per checkpoint. After 16 writes it switches sectors and erases the older sector. On startup it scans both sectors, selects the newest valid record and skips partially programmed pages. Reinstallation can still erase saves. The supplied save file contains only 0xff bytes.

## Tests and art review

Build a host copy of the linked game and run button-driven journeys and staged cases.

```sh
c++ -std=c++11 -O2 -Ibuild -Isrc tools/voyage.cpp -o build/voyage
./build/voyage
python tools/review.py
python tools/gallery.py
```

The host build uses the same renderer and game logic with an in-memory flash device. It checks both answers to every journal entry, 85 consecutive writes, a damaged save, three careers, both endings at The Dalles and a lost party. Its staged captures let the gallery and trailer show places and incidents without relying on a random trip. The native host uses wider integers and may produce a different sequence of events from AVR.

Follow [the Ardens instructions](tools/tests/README.md) to verify the actual AVR programs. After running the two full routes with the default test output folder and building the packages, run:

```sh
python tools/tests/cartridge.py
```

This unpacks the first binary of each downloadable file, patches its flash vectors for a different data location, runs a fixed camp replay and compares all 8 KiB of saves against the original run. No hardware is written by any test.

## Promo material

The generated assets under docs include [a vertical H.264 short](docs/CascadePathFX.mp4), a still, an animated header, gameplay GIFs and a 1280×640 social preview. To regenerate the trailer, run the native capture above and then `python tools/reel.py`. It needs ffmpeg with libx264, plus the local Windows fonts Impact, Georgia Bold and Consolas Bold. Set FONT_DIR for another font folder. The central 1024×512 frame is an integer enlargement of the 128×64 framebuffer. The colored poster around it and the edited mix of in-game cues are presentation elements.

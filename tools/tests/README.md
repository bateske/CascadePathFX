# Replay the AVR releases in Ardens

These tests boot the same HEX files and FX data as the game packages. The headless [Ardens](https://github.com/tiberiusbrown/Ardens) driver emulates the ATmega32U4, OLED, buttons and external flash. It loads the FX build with PD1 chip select and the Mini build with PE2 chip select. Each run starts with two erased save sectors. There is no connection to a physical device.

## Build the driver once

Use Python 3.10 or newer and a C++17 compiler. First build the game so that `build/` contains the data bank, both HEX files and both unstripped ELF files. The driver reads source from these external projects. They are development dependencies only.

* [Ardens at 8237fb9](https://github.com/tiberiusbrown/Ardens/tree/8237fb9ecfe413abcdb2cc865ada80755486dfa9)
* [miniz 3.0.2](https://github.com/richgel999/miniz/tree/3.0.2)

Run these commands in the game repository root. The two clones go into the ignored build directory.

```sh
git clone https://github.com/tiberiusbrown/Ardens.git build/Ardens
git -C build/Ardens checkout 8237fb9ecfe413abcdb2cc865ada80755486dfa9
git clone --depth 1 --branch 3.0.2 https://github.com/richgel999/miniz.git build/miniz
python tools/tests/build_ardens.py build/Ardens build/miniz
```

The builder uses `cc` and `c++` or the executables named by `CC` and `CXX`. On Windows we used Zig 0.13.0 and added `--zig path/to/zig.exe` to the Python command. It builds the debugger core without the GUI or LLVM and links [ardens.cpp](../ardens.cpp) as `build/ardens-test` or `build/ardens-test.exe`.

## Run both journeys

```sh
python tools/tests/replay.py --repeat
```

The first pass follows the road by reading mode and journal fields from emulated SRAM. It uses the matching ELF file to locate them. All game actions come from button presses. Each pass writes its controller sequence to `replay.txt`. The optional `--repeat` starts over with only that sequence, then compares all 8,192 save bytes. Use `--board Mini` or `--board FX` for a single build. Set `--output build/another-run` when running multiple suites concurrently.

| Case | Checks |
|---|---|
| Both camp tests | Opening film, the first miles, field guide, songbook, cinema, name edit, camera, map and history, a story, a hunt and a 21 lb trout. Save manually, reset, load and compare every journal byte. |
| Both interrupted saves | Leave only the first 48 bytes of the third simulated record programmed. Restore the second record, save again and verify the partial page was skipped. |
| FX journey | Take the short route and the Barlow Road, finish at 1,871 miles with all five travelers and record a score. |
| Mini journey | Detour to Fort Bridger and Fort Walla Walla, take the rapids and reach the dock at 2,007 miles with all five travelers. |

Check `build/tests/{FX,Mini}/{camp,journey}/` for native 128×64 PGM screenshots, the save sectors in `journal.bin`, button timings in `replay.txt` and a stack and sound log in `stats.txt`. The driver reports faults from the emulated CPU and measures stack headroom against the end of static SRAM. Minimum headroom applies to the paths exercised. The journeys hold A on the road, press A at every caption and watch each river for its full 7.7 seconds. Rebuild both files in a HEX/ELF pair together whenever you change the program. The test controller knows the game’s journal layout and mode IDs.

## Record a clip

The [driver source](../ardens.cpp) lists all input commands. Each timing line gives milliseconds, buttons held simultaneously or a dash for none, and an optional screenshot name. A complete video example follows for a shell with input redirection, run from `build/`.

```sh
./ardens-test FX CascadePathFX-FX.hex CascadePathFX-data.bin <<'END'
1024 - title.pgm
record opening
1600 -
96 A
1408 -
96 A
1600 -
stop
END
ffmpeg -f rawvideo -pix_fmt gray -s 128x64 -r 125/4 -i opening.gray -f s16le -ar 50000 -ac 1 -i opening.s16 -vf scale=1024:512:flags=neighbor -c:v libx264 -pix_fmt yuv420p -c:a aac -ar 48000 opening.mp4
```

The sound stream here is the emulator’s 50 kHz output. The FX samples themselves are 8 kHz. Movie samples are taken every 32 ms and may catch the OLED during a scan. The game writes sound and display data on the same hardware schedule as usual.

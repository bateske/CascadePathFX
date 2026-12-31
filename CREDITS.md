# Credits and source notes

**Cascade Path FX** adapts the supplied Cascade Path game for CHGame and revisits the earlier Arduboy prototype. The daily simulation and the 54 fictional encounters come from that CHGame project. The CHGame source credits OregonTrailDotNet for route lengths and some game mechanics. The FX port, score arrangements and tests were developed with OpenAI Codex for bateske. The artwork, its renderer and the picture codec of version 1.1 were developed with Claude Code.

The films, camera paths, engravings and sprites are rendered from the GLSL scenes under [tools/studio](tools/studio). The saloon and the wooden cabinet of the [web page](https://bateske.github.io/CascadePathFX/) are made the same way under [tools/arcade](tools/arcade), with a wood type of their own. The lifelike version is modelled and lit under [tools/saloon](tools/saloon). Its postcards, their engraving, colouring and handwriting are drawn by code there as well. The original reference videos, third-party game binaries, recorded music and song lyrics are absent. [Historical sources](docs/HISTORY.md) and [score editions](docs/MUSIC.md) are listed separately.

## Third-party code

| Component | Source and terms |
|---|---|
| Board setup, SPI and timer patterns, build and package structure | Adapted from [bateske/DabFX](https://github.com/bateske/DabFX) under [its MIT license](deps/DabFX-LICENSE.txt) |
| Arduboy2 6.0.0 | [Arduboy2](https://github.com/MLXXXp/Arduboy2/tree/bc460a2cff1a3e116880991aa2f88bae4b2e3160), see [library notices](deps/Arduboy2-master/LICENSE.txt) |
| Arduino AVR core, Leonardo variant and EEPROM library | [ArduinoCore-avr](https://github.com/arduino/ArduinoCore-avr/tree/11b9130371e8447920edb65a75706a6c951e51fc), see notices in each file and [license texts](deps/) |
| Emulator on the web page | [Ardens Player 0.25.16](https://github.com/tiberiusbrown/Ardens/releases/tag/v0.25.16) by Peter Brown under the [MIT license](docs/arcade/vendor/LICENSE.txt) |
| Input and player scripts of the web page | Adapted from the arcades of [bateske/Ardublade](https://github.com/bateske/Ardublade) and [bateske/DabFX](https://github.com/bateske/DabFX) |
| The lifelike saloon | [three.js](https://github.com/mrdoob/three.js) 0.188 and [meshoptimizer](https://github.com/zeux/meshoptimizer) under their [MIT licenses](docs/arcade/saloon/vendor/LICENSE.txt). Its light is baked with [three-mesh-bvh](https://github.com/gkjohnson/three-mesh-bvh), which is not part of the page. The glove follows the pointer of bateske's ArduChef, the Arduboy FX-C on the bar is bateske's own model of it, and bateske supplied the voice from across the street. That voice was placed behind the listener with the head responses that come with Chrome, which derive from the IRCAM Listen recordings |
| The five listeners in the lifelike saloon | Recordings under [CC0](https://creativecommons.org/publicdomain/zero/1.0/): from Freesound [male grunt](https://freesound.org/s/427972/) by lipalearning, [Hmm Ahh](https://freesound.org/s/170781/) by esperar, [Un hum](https://freesound.org/s/818216/) by Sadiquecat, [Voice Male humming](https://freesound.org/s/469603/) by bolkmar, [wolf_whistle](https://freesound.org/s/42197/) by fauxpress and [hand clap](https://freesound.org/s/154399/) by semccab; from the Internet Archive two cowboys whooping, cowboys shouting at cattle and a man laughing in [Red Library: Voices Men 1](https://archive.org/details/Red_Library_Voices_Men_1), and two men laughing in [Red Library: Crowds Men](https://archive.org/details/Red_Library_Crowds_Men) |
| Wood, metal, leather, snow, stool and skies of the lifelike saloon | Scans from [Poly Haven](https://polyhaven.com), released under [CC0](https://polyhaven.com/license) |
| Emulator used for verification | [Ardens](https://github.com/tiberiusbrown/Ardens) by Peter Brown, built separately for tests |

The Arduino and Arduboy2 sources are included so that the game can be rebuilt and relinked with modified libraries. See [BUILDING.md](BUILDING.md). Third-party licenses apply to their respective components. No additional redistribution license is granted here for the supplied Cascade Path material.

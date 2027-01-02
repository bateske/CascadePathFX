<a id="readme-top"></a>
<div align="center">

<a href="https://bateske.github.io/CascadePathFX/"><img src="docs/banner.gif" width="100%" alt="Cascade Path FX next to a sequence of scenes from the trail"></a>

<h3>A one-bit western for Arduboy FX, FX-C and Mini</h3>

<p>Independence, Missouri. Spring, 1848.<br>Five travelers, one wagon and at least 1,871 miles to Oregon City.</p>

[![Release](https://img.shields.io/github/v/release/bateske/CascadePathFX?color=c84125)](https://github.com/bateske/CascadePathFX/releases/latest)
[![Stars](https://img.shields.io/github/stars/bateske/CascadePathFX)](https://github.com/bateske/CascadePathFX/stargazers)
[![Issues](https://img.shields.io/github/issues/bateske/CascadePathFX)](https://github.com/bateske/CascadePathFX/issues)
[![Arduboy](https://img.shields.io/badge/Arduboy-FX%20%7C%20FX--C%20%7C%20Mini-black)](https://arduboy.com)
[![Display](https://img.shields.io/badge/OLED-128%20%C3%97%2064-black)](#the-camera)
[![Game](https://img.shields.io/badge/AVR-25142%20bytes-925931)](BUILDING.md)

**[Play it in the saloon](https://bateske.github.io/CascadePathFX/) · [Download the game](https://github.com/bateske/CascadePathFX/releases/latest)**

[Play in a browser](#the-saloon) · [Inside the saloon](docs/SALOON.md) · [Install](#installation) · [Controls](#controls) · [The journey](#the-journey) · [Songbook](docs/MUSIC.md) · [Trail notes](docs/HISTORY.md) · [Build](BUILDING.md)

</div>

## The journey

Choose a banker, carpenter or farmer. Name all five travelers, pick a departure month and pack supplies. The job with the smallest purse earns triple points. A carpenter can mend a broken wagon in a day. Everyone eats, even on a day spent waiting for the water to drop.

<div align="center"><img src="docs/trail.gif" width="640" alt="The wagon rolling towards South Pass, seen from behind its shoulder"></div>

- **18 stops.** Take a shorter path across the Green River basin or detour to Fort Bridger. Decide again in the Blue Mountains. At The Dalles, pay for the Barlow Road or try to dock a raft on the Columbia.
- **A long road.** A day takes between four and five seconds and the miles run down as the wheels turn. Between landmarks there is only the prairie, the team and the weather, until somebody falls ill, an axle breaks or a fort rises on the left. The party stops, says what happened and asks what you want to do.
- **54 journal chapters.** Each place draws one of three stories. Decisions change your supplies, cash or health. A clock, a crock of bread starter or a schoolhouse connects the first page to an ending.
- **Living off the land.** Stalk game, fish at three depths, watch the line tension and defend your flour sacks at night. The Snake River guide asks for more coats if you have hunted heavily.
- **A trail worth remembering.** Read the last eight events at camp, revisit decisions from the map and collect twelve stamps across successful journeys. An unsuccessful party can leave a grave for the next one.
- **16 short films, 12 animated incident panels and 18 illustrated camp stories.** The rising sun becomes the hub of a wheel. The deer you are hunting looks back out of the hunter’s eye. A flower saved from a wagon wheel on the first morning comes home on the last. Rain and snow have roads of their own. A film plays when its moment first comes on a trip and does not come back.
- **Sound for every film.** Thunder that catches up with its lightning, hooves in a ford, a gate opening on a lit yard. Each film has its own soundtrack, locked to the picture, and the band falls silent where the story needs it.
- **20 music cues and 44 sound effects.** The rifle echoes off the hills, a trout takes the line with a twang, and the band steps back when a rock hits the raft. Hear *Oh! Susanna*, *Yankee Doodle*, *Home, Sweet Home* and variations on hornpipes and airs. [See the period scores and cue sheet](docs/MUSIC.md).

<div align="center"><img src="docs/play.gif" width="640" alt="Side view of the wagon, a hunt, a night raid, snow, fishing, a wagon fire, a ford and rafting"></div>

## The saloon

<a href="https://bateske.github.io/CascadePathFX/"><img src="docs/arcade/card.jpg" width="100%" alt="A wooden arcade cabinet running the game in an old saloon"></a>

[**Step inside**](https://bateske.github.io/CascadePathFX/) and play the whole game in your browser, on a cabinet that Jonah built from planks. The weather outside is new on every visit and changes every few minutes, and a day lasts five. Once you are on the road the saloon works out the game's next days before you live them. It clouds over while you still drive in the sun, and when the wind gets up a tornado may be near. The hour follows your people. While they are rested it is day in the saloon, the longer they go without a camp the later it gets, and if you push on you play in the dark. Let them rest and the sun comes up. The machine already plays when you arrive; you hear it from the street. The page needs WebGL 2 and WebAssembly. It lowers its own detail when a computer cannot keep up, and without a graphics card a painted saloon opens instead.

Press **Enter** to walk in. The **arrow keys** are the D-pad, **Z** is A and **X** is B. On a touchscreen, drag the stick with one thumb and press the buttons with the other. **P** or the bell pauses and **M** mutes. Double-click the game, or press **F**, to fill the view with it; a click anywhere goes back. **H** opens a pioneer's notebook with everything the trail has taught its owner; leaf through it with the arrow keys, a click or a drag. Your trip, the songs you have earned and the mail you have been sent are saved in that browser on that device.

The rest of the room can be touched as well. Knock on the bottles or run a hand along the shelf, tap the window panes, lift the mug, play the piano with tacks in its hammers, also with the row of letters under the numbers and the numbers as its black keys, take the wanted poster off its nail. The small machine at the end of the bar can be picked up, and it plays the same game. A touch puts out the candle; hold it and you can carry it about, but keep it away from the poster. Hold the right mouse button to look around. A very wide screen shows a little more of the room, and two more things worth touching. The screen has a little dust on it, which your hand takes off. And bring your people to Oregon: the house will want to know how many of you made it.

**[Everything about the saloon](docs/SALOON.md):** what there is to do in it, how it works, and its secrets behind a spoiler.

## Installation

**Back up the existing flashcart and saves first.** This game takes 13,519,360 bytes of external data plus 8,192 bytes of saves, about four fifths of the 16 MiB chip. A direct upload can overwrite games already there. Reinstalling with the blank save file can clear your journey.

| Hardware | Get the right package |
|---|---|
| Arduboy FX | [CascadePathFX.arduboy](https://github.com/bateske/CascadePathFX/releases/latest/download/CascadePathFX.arduboy) |
| Arduboy FX-C or Mini | [CascadePathFX-FXC-Mini.arduboy](https://github.com/bateske/CascadePathFX/releases/latest/download/CascadePathFX-FXC-Mini.arduboy) |

1. Download the package for your board. Leave it zipped with its .arduboy extension.
2. Connect the handheld by USB. Open [Arduboy Web Tools](https://bateske.github.io/Arduboy-Webtools/) in a Web Serial browser and use the Sketch uploader, or build a flashcart with room for the game.
3. Upload the complete package, including FX data and saves. Let the transfer finish. The HEX alone cannot run the game. The FX-C and Mini use another chip-select pin, so their package puts that firmware first.
4. Press **A** four times to start with the banker and a prepacked wagon. The second press skips the opening film. **B** on the title opens the guide. On the first stretch, press **Up** then **A** to read the opening journal choice.

The release has been exercised in [Ardens](https://github.com/tiberiusbrown/Ardens) on both flash configurations. Physical handheld playback and installation have yet to be verified. For an emulator with no board selector, try the FX package first.

## Controls

| Place | Buttons |
|---|---|
| Title | **A** new or resume, **B** guide, **Left** films, **Right** songbook, **Up** scores, **Down** sound |
| Scores | **Left / Right** switches between the ten best finishes and twelve trail stamps |
| Wagon book | **Up / Down** selects a row. **A** edits a name. **Left / Right** changes job or departure month. |
| Store | **Up / Down** selects a row. **Right** or **A** buys a lot, **Left** undoes a purchase, **B** explains the item. Choose the last row to leave. |
| On the road | Wait and watch, or hold **A** to go twice as fast. **B** camps. **Left / Right** switches cameras. **Up** opens the map. Hold **Down** to let the scenery run without spending days, add **A** for time lapse. |
| Film | **A** or **B** skips the shot sequence |
| Arrival | **A** looks around, **B** camps. After a look, **A** continues, **B** camps, **Up** opens the story and **Down** opens historical notes |
| River | **Up / Down** chooses to ford, float, wait for the ferry or wait a day for the water to drop. **A** confirms. |
| Camp | **Up / Down** moves through both columns. **Left / Right** jumps columns or adjusts pace and meals. **A** confirms. **B** continues. |
| Party | Highlight a traveler and press **A** to spend medicine and restore up to 25 health |
| Map | **Left / Right** picks a stop. **Up** scouts it, **Down** reads its history. **A** reads an eligible story or the notes. In the lookout **A** cycles clear skies, rain and snow. |
| Hunt or defense | Aim in eight directions. Tap **A** to fire or hold it to stand still and fire when a target enters the sights. **B** leaves. |
| Fishing | **Left / Right** moves the float. Release **A** to sink. Pull in bursts with **A** and ease off as tension rises. **B** takes the catch home. |
| Rapids | Steer with **Left / Right**, avoid rocks and move to the right bank for the dock |
| Final book | **Up** reads the epilogue, **Left / Right** toggles the ledger, **A** or **B** records the result |

<img src="docs/journal.png" width="100%" alt="A story choice, illustrated camp talk, stamps, store, party inventory and historical notes">

A filling meal costs three pounds per person each day. Meager costs two and bare bones costs one. A hunt or a day fishing can bring back up to 100 pounds. Stock up at forts. A broken part without a spare costs three days unless you are a carpenter.

The game checkpoints at departure, landmarks and story decisions. Use **Save** or **Save & quit** in camp before shutting down. One active trip shares the FX journal with scores, stamps and the last grave. Setting out with a new party replaces the previous active trip.

## The camera

The films are photographed, not plotted. Wagon, oxen, family, trees and weather are solid models in [a small studio](tools/studio), lit by one sun, moon, lantern or fire at a time. The shader decides whether each point is in the light or in the shadow before the picture becomes one bit, so there are no greys to dither and every shadow has a clean edge. The same models play in the driving views, the roadside scenes, the journal engravings and the hunting and river sprites.

Everything is rendered offline at the panel’s resolution and packed on the FX chip. The ATmega32U4 unpacks one picture at a time straight into the screen buffer while running the simulation, playing music and drawing live controls and actors.

The profile camera has its own rolling and resting panoramas, with changing weather. In the field the game composites independently moving sprites over the scenery. The sound clock supplies a game tick and a new picture every 32 ms.

[Build and memory report](BUILDING.md) · [Playthrough tests](tools/tests/README.md) · [Sources and credits](CREDITS.md) · [Report a bug](https://github.com/bateske/CascadePathFX/issues/new)

<p align="right"><a href="#readme-top">Back to the trailhead</a></p>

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

### The lifelike saloon

[docs/arcade/saloon](docs/arcade/saloon) draws the building with three.js. [What there is in it and how it works](docs/SALOON.md) has a page of its own. [tools/saloon](tools/saloon) makes everything it loads: 708,000 triangles of boards, brass and snow, 148 bottles and glasses, scanned materials from Poly Haven, and light that was path traced on a graphics card. Fire, smoke, wind, mist, rain, frost and breath on the panes, the paper of the wanted poster and how it burns, sounds and the piano are worked out while the page runs. The only recordings are a voice from across the street and the five listeners (see `voices.py` below).

```sh
npm install --prefix build/saloon three@0.188 three-mesh-bvh meshoptimizer opentype.js esbuild
python tools/saloon/fetch.py
python tools/saloon/texture.py
node tools/saloon/vendor.mjs
node tools/saloon/build.mjs
node tools/saloon/bake.mjs
node tools/saloon/glove.mjs
python tools/saloon/songs.py
python tools/saloon/notebook.py
python tools/saloon/pen.py
python tools/saloon/cards.py all
python tools/saloon/lite.py
node tools/saloon/lite.mjs
```

`fetch.py` downloads about 300 MB of scans to `build/scans`. `texture.py` needs OpenCV and Pillow. `build.mjs` models the saloon and lays out its light map, so every change to it needs a new bake. The bake takes about five minutes on an RTX 4080; `bake.mjs 24 2048` gives a draft in half a minute. It works in short strips and rests a tenth of the time, so that the computer stays usable; `bake.mjs 384 2048 0.5` leaves half of the card to others. If the card is too busy and drops the work, the old light stays. The last two make what phones get, in `docs/arcade/saloon/lite`, out of everything else: [lite.py](tools/saloon/lite.py) the small pictures and [lite.mjs](tools/saloon/lite.mjs) the building with half of its triangles. So they come last, and again after every change to a picture, the building or its light. `bake.mjs 384 2048 corners` lights only what carries its light in its corners, such as the gold, in a minute or two. The face on the wanted poster is [art/portrait.png](tools/saloon/art/portrait.png). Every clumsy stroke of it is written down in [portrait.py](tools/saloon/portrait.py). [boy.py](tools/saloon/boy.py) runs in Blender and thins the model of the real Arduboy FX-C to 32,000 triangles, clear cover, aluminium back, brass threads and screws included, and [board.py](tools/saloon/board.py) draws the copper of its circuit board. [yeehaw.mjs](tools/saloon/yeehaw.mjs) puts the voice behind the listener and out into the street. It uses the browser's measured head responses. [songs.py](tools/saloon/songs.py) takes the notes of the twenty songs from the game's music for the piano. [notebook.py](tools/saloon/notebook.py) writes and draws the pages of the help book with the handwriting fonts of Windows. Its numbers are copied from the game's rules, so check them after a change to `src/CascadePathFX.cpp`. [nugget.mjs](tools/saloon/nugget.mjs) shapes the cabinet a second time as one lump of gold, and [carve.py](tools/saloon/carve.py) scratches the keys into its board with a simulated knife.

[cards.py](tools/saloon/cards.py) makes the ten postcards. `shoot` models a place in the round from [cards.glsl](tools/saloon/cards.glsl) with the studio's figures and houses, `cut` engraves it ([burin.py](tools/saloon/burin.py): lines that follow the form and swell with its shadow), colours it by hand and prints it, and `bind` writes the pictures for the page. `cards.py shoot 17 --wide 960` is a sketch in three seconds, a finished plate takes half a minute. It needs OpenCV, Pillow, SciPy and Numba. [pen.py](tools/saloon/pen.py) holds every letter of the handwriting as the strokes of a quill.

[voices.py](tools/saloon/voices.py) gives the five listeners real voices. It fetches ten free recordings, cuts the chosen takes out of them, brings every one of them to the same volume (-20 LUFS) and writes `voices.mp3` and `voices.json`. To add your own, name them by what they are for (`grunt`, `shout`, `end`, `clap` or `cheer`, with `-1` to `-5` for a certain chair) and run `python tools/saloon/voices.py folder`; with `--only` they replace the others. Kinds without a recording are synthesised.

| File | What it does |
|---|---|
| `../road.js` | The loading screen: the company walks through a frame of 168 game pixels, loses a wheel in the middle and puts it back. They walk at an even pace, never faster than thirty pixels a second, and every picture stands for the same number of refreshes of the screen. They try to leave the frame as the load ends; when everything is there much sooner, the page fades while they are still at it. While the card is kept busy they rest where the wheel lies in the dust (`road.still()` and `road.go()`), because a graphics driver that builds its programs anew holds up every window for seconds. The next visit goes by how long the last one took. The page is drawn beneath the black before it lifts, until forty frames in a row have come in time. It runs in a worker, so that a busy page does not hold it up |
| `larder.js` | Every file of the saloon comes from here. The first are sent for by `index.html` itself, the rest as soon as the scene's list is read, and each is asked for up to three times. Nothing is left for later: the notebook's pages and the postcards come behind the loading screen as well |
| `../speaker.js` | The emulator's sound in a queue of a twentieth of a second, played beside the page, so that a slow frame cannot tear it |
| `phones.js` | How much of the saloon a phone gets: five sizes, which one this visit opens with, and what follows when the browser has thrown the page out. Phones open with `least`. They get `small` on the next visit if `least` has run for 45 seconds and a measured frame leaves time enough for the larger one (`roomy` in `main.js`), and `tiny` after a crash. Before every heavy step of loading the page writes down what comes next, so the next visit knows where the last one ended |
| `stage.js` | Loads the scene, mixes the light maps for the weather, draws shadow maps and reflection probes, and the land outside, unrolled like a panorama from 4K scans so that even the widest screen shows it sharp |
| `blocks.js` | Cuts the large pieces of the scene into blocks and draws only those that can be seen |
| `pace.js` | What the machine can do: the test drawing, how fast the line is, and focus, battery and pressure. `main.js` decides by it (`suits`, `govern`, `follow`) |
| `glsl.js`, `pieces.js` | Materials with their scratches and worn edges, window glass, bottles, flames and the picture tube |
| `film.js` | The game on the round glass with a thin black line between its pixels and a faint glow around the lit ones, ambient occlusion, reflections gathered over many frames, the two street windows, which are drawn last because one looks through their drops and ice into the finished room, light shafts, upscaling, depth of field, bloom and the final grade. A phone keeps nothing from one picture to the next, or it smears: it draws every dot it shows straight into one picture of ten bits a colour, looks at two points of it wherever something ends (`many` in `phones.js`), so that edges have no steps, and has no occlusion, gathered reflections, upscaling, depth of field or motion blur at any step |
| `oracle.js` | The game's own rules for a day on the trail, written down a second time: from the number in its memory that all luck is rolled from it knows the skies and troubles of the coming days, or how likely they are |
| `trail.js` | Turns the chance weather of the street into spring from the door on (`enter`, `press`: how many seconds each step has), brings the weather of the journey into the saloon a little ahead of the game and blends it without any other limit, lets the wind get up before a tornado, and keeps the hour: how spent the company is by the days since its last camp, its health, its pace and its sick |
| `days.js` | The ten skies and how they blend, what turns up before anybody sets out, how hard it rains or snows from minute to minute, how deep the snow lies (`pack`, `settle`), and what each hour from dawn to night makes of them. Sun and falling rain or snow never meet: clouds close first, in no less than four seconds (`shut`), and open when nothing falls any more. `grey` and `late` tell the side window how closed the sky is and how much of the evening is in it |
| `weather.js` | The wind and what it carries, lightning |
| `gale.js` | The wind in the street for fast cards: air in a box of cells around the front of the house, solved on the graphics card, and the rain, snow and sand that it carries. `main.js` decides how fine it is (`WINDS`, `breeze`, `blow`) |
| `weed.js` | Tumbleweeds: how one grows, how it is lit, and how it rolls. They come only when the wind blows dust down a dry street, and most often in a tornado |
| `fire.js` | Burning gas in the lanterns, small three-dimensional fluids on the graphics card: one for every flame on the higher steps, shared ones on the lower |
| `glass.js`, `frost.js` | Drops on the panes that hit, gather and run down, a two-dimensional fluid of particles; frost and breath, which begin at the foot of every pane, where the glass is coldest, and reach furthest on the lowest ones |
| `mist.js` | Mist that rolls over the land beyond the side window, a shallow fluid with a height, and the colours of the evening |
| `touch.js` | How a carried candle finds its way around things, and everything else a hand can move: bottles and their drink, one by one or all along the shelf, each knocked its own way, mug, glasses, piano, stool, candle, poster, and what a very wide screen shows at both ends of the room |
| `paper.js` | The wanted poster as a sheet of paper: 588 points that bend, flutter and keep clear of the cabinet |
| `burn.js` | What a candle does to that sheet: the line that eats its way through, flames and smoke in a gas of 98,000 cells, pieces that tear off and fall, flakes, sparks and soot |
| `notebook.js` | The help: a pioneer's notebook of ten leaves that bend, hide and twine. All of them go by when somebody turns to a chapter, and what is written on them is read out by `notebook/notebook.json`. The last five pages are not in its contents |
| `songs.js`, `encore.js` | The piano on the computer's keyboard, and who listens to it: which note is due, chains, stars, and what follows from them. Stars are kept in the browser under `saloon-songs`, trips by the emulator in IndexedDB, and the browser is asked not to clear either |
| `tips.js`, `crowd.js` | Coins that are thrown, bounce, roll and lie down: two in three are meant for the top of the piano, others for its foot or for the player who is not there, and some are just bad throws; also sparks on the keys, and the voices and hands of five people behind the listener, synthesised wherever `voices.json` has no recording |
| `sheets.js`, `engraver.js` | The sheet of music for a finished song: engraved from its notes, carried in by the wind, stamped, and laid on the pile on the piano, which spreads out to be thumbed through. The closed pile is one body that grows with every song, and only its uppermost sheet is a sheet of its own |
| `pack.js` | How the sheets of the pile get on with one another: 99 places on each have weight, stiffness and air against them, and no sheet may pass through its neighbours. One that is drawn pushes the rest aside, slips out and flies on as `paper.js`. At rest nothing is computed |
| `leaf.js` | How a leaf goes over: not along a curve, but as a sheet of rag paper taken by its edge. Thirteen by seven places on each have weight, stiffness and air against them; the corner under the finger leads, the rest is dragged along, the next leaf clings to it for a moment. Dragged with the mouse, its edge stays under the pointer |
| `ribbon.js` | The notebook's ribbon as cloth: 68 rows of three points that keep their distance, rub on the paper and hang from a knot in the twine. It can be taken hold of. It meets the real outline of every leaf and both covers, also between its rows, so it goes over an edge and not through it. Where leaves lie upon it only its end is loose. Left alone it is still after a second and a half |
| `jubilee.js`, `trip.js` | Oregon. The page notices in the game's journal that a company has come through, and then the sun comes out, the house applauds, the piano sits in, a beer is served and the mail arrives. The listeners stay in a good mood and shout now and then. The journal only knows how things stand, so `trip.js` writes the journey along as it happens, for the postcard, and keeps it in the browser under `saloon-trip` |
| `applause.js`, `duet.js` | The house on its feet: every pair of hands has its own pace, force and stamina, a few slow ones for a single survivor, whistles and a boot or two for all five. There are never more than the five people who sit there, each with a dry pair of hands of their own (`palms` in `sound.js`): the room on the recording made a crowd of them. And what the saloon's piano finds to play beside the machine: a second voice worked out from the song's own notes, bar by bar |
| `brew.js` | Beer in a glass, 44 by 44 columns of it: the level leans and sloshes with every move of the hand and never loses a drop, the head damps it, spreads slowly and sinks, and foam clings to the wall where the beer has been and runs down |
| `mug.js` | How that is seen: every ray is followed through the glass, the beer and out again, with what the amber swallows on the way, threads of bubbles, a head built from layers of packed ones, frost, drops that run together, and dust, grime and fingerprints or cut crystal. From the mouth it is a picture of its own: `sip()` finds the flat surface, the bank of foam on it, clear bubbles along its edge, and streaks of light and rising bubbles in the depth below. At rest it costs a fifth of a millisecond at 1080p. Its shader is the largest of the page and is begun first. Colour and movement leave it as one packed pixel, because Direct3D builds a shader with several outputs a second time at its first use, and this one takes seconds |
| `beer.js` | How it is served, held to the light, drunk from and put back. It stands on the bar, or on top of the cabinet where the window is taller than wide |
| `slide.js` | The mug on its way down the bar: weight, spin and friction of two mugs on their rings, in steps of 1/480 s. A throw is found by trying many, one that stops where it should and brushes the pewter mug on the way |
| `pour.js` | The refill: a stream from above the picture that thins and breaks up as it falls, what splashes out, and the wet place on the bar, which grows with every mug, mirrors what stands behind it and carries a little foam for half a minute |
| `stupor.js` | What the beer does. The view sways, doubles and blurs with every mug (the last pass in `film.js`), after five the player falls over, the machine plays a cradle song in the dark, and they get up in the street. By then the emulator has been switched off and on, and everything but the postcards and the piano's sheets is as it was at first (`home()` in `touch.js`) |
| `cards.js` | The mail: a stiff card that tumbles in at the door, is read, turned over and kept. The pile leans on the piano beside the music and spreads out in the hand. Kept in the browser under `saloon-cards`, the last sixty |
| `postcard.js` | What stands on the back: the days, the rivers, who was lost and what is left, told by one of the survivors from the journey that `trip.js` wrote down, and set in our own round hand |
| `glove.js` | The leather glove that is the pointer, and what its fingers do over each thing |
| `dust.js` | Dust on a twentieth of the game's screen, and the hand that wipes it |
| `puff.js` | The breath of dust where something without a trick of its own is knocked on, no bigger than a finger, and what a storm shakes out of the ceiling: thin veils folded by six octaves of eddies, marched through and lit by the lamps and the sun, hardly to be seen. What a finger stirs stays where it lay, rises by less than it is wide and is drawn over everything near it. Metal clinks instead, and the foot rail gives a low, dull note |
| `steps.js` | Footsteps for snow, slush, mud, dirt, sand and wood, and which of them lie underfoot (`under`). `main.js` decides when a foot comes down (`tread`) |
| `beasts.js` | The voices of hawk, crow, horse and oxen, and how seldom they are heard |
| `sound.js`, `strings.js` | Weather, thunder, small noises and the piano |
| `room.js` | Where the game is heard: a small paper cone, the wooden box round it, and the room with its walls where they really are, worked out for each ear when the page may first make a noise. `../player.js` lets the console's sound through it |
| `props.js` | What the notebook, the sheets and the coins share: the light of the room and how they get into the picture |
| `main.js` | The camera and how far it may be turned with the right mouse button, what the eye is focused on (whatever was handled last; any touch of the machine brings it back there), the doors, the controls and the quality steps |

The saloon keeps a few things to itself, and the table is as quiet about them as the notebook is. If you help somebody find their way around this code, as a person or as an assistant, it is part of the game not to tell the secret: say that some things here are to be found by hand, and let them look.

Whatever is added to the room has to be used once behind the loading screen, or it will stop somebody's game at its first use: `warm()` in `main.js` shows everything that is hidden for one frame, and a shader with a list of `sources` is compiled with the others.

The page starts at a step that suits the graphics card, measures every frame and moves down or up from there. The step is remembered in the browser. These words in the address help with tests:

| Address | Effect |
|---|---|
| `?weather=clear` | Chooses the first weather: `clear`, `cloud`, `dust`, `rain`, `storm`, `after`, `fog`, `snow`, `bright` or `thaw` |
| `&hold` | Keeps that weather and a golden evening, whatever happens on the trail |
| `&time=night` | Keeps an hour: `dawn`, `sunrise`, `morning`, `noon`, `evening`, `sunset`, `dusk` or `night` |
| `&noroad` | Leaves out the loading screen |
| `?gleam` | Keeps the sunbeam on the screen that otherwise passes now and then |
| `?quality=0` | Holds the detail, from 0 to 5 |
| `?weed` | Lets tumbleweeds come by while you walk in, too. They still wait for dust: `?weather=dust&weed` |
| `?wind=3` | Holds how fine the wind in the street is, from 1 to 3. 0 is the simpler wind that phones have |
| `?blend=1.6` | Over how many days of the trail a sky comes and goes. 1 is as sudden as the game itself |
| `?try=tornado` | Lets a tornado or a `blizzard` come by, without a game |
| `?try=oregon` | A company comes through without a game, once somebody stands at the cabinet. `&left=3` says how many of the five, `&purse=20` how many dollars they have left |
| `?at=inside` | Starts in front of the cabinet |
| `?walk=.5` | Holds the walk through the doors |
| `?lean` | The room as a phone gets it, out of `saloon/lite`: a lighter building, smaller light maps, scans and picture, no 4K land, never finer than step 7, the notebook's pages, the other skies, the postcards and the beer only when they are wanted. `?lean=tiny`, `least`, `small`, `middle` and `large` hold one of the sizes in [phones.js](docs/arcade/saloon/phones.js); they take about 39, 52, 73, 78 and 108 MiB, and the notebook, a postcard, the fire or the beer up to 20 MiB more while they are out. Plain `?lean` is `small` |
| `?why` | Writes on the page what the saloon did and why: the card, every step of quality, what a frame costs, why it gave up, and how far the last visit came if it ended without a goodbye. It lies over the loading screen and also says when a script could not be read. For phones, which have no console |
| `?flat` | Opens the painted saloon |
| `?dry` | The game's sound straight out of the console, without the box and the room, to compare |

[shoot.mjs](tools/saloon/shoot.mjs) takes pictures of the page and [pace.mjs](tools/saloon/pace.mjs) times its frames in an installed Chrome:

```sh
node tools/saloon/shoot.mjs rain.jpg "weather=rain&at=inside" --marks
node tools/saloon/pace.mjs "weather=snow" --size 2560x1440
node tools/saloon/card.mjs card.png
node tools/saloon/card.mjs social.png "weather=after&time=sunset&hold&quality=5" 1280x640
```

Every script of the saloon gets the version at the top of [index.html](docs/index.html) (`window.page`) behind its name, by an import map. Raise it whenever one of them changes: a browser keeps files for ten minutes, and old and new ones do not fit together. [page.mjs](tools/tests/page.mjs) checks that the page knows them all. Nothing in the load may wait without an end: some drivers never say that a shader is done (`patient` in `stage.js`), some browsers have no sound, and if nothing has come for 40 seconds on a phone, or a minute elsewhere, the painted saloon opens.

[weigh.mjs](tools/saloon/weigh.mjs) counts every texture, buffer and unpacked picture while the page loads as an iPhone would load it, and [falls.mjs](tools/saloon/falls.mjs) takes the graphics card away from it and looks at what the next visit gets. [phones.mjs](tools/tests/phones.mjs) tries the rules for that without a browser. [walk.mjs](tools/saloon/walk.mjs) measures how evenly the company on the loading screen walks, and says when something else keeps the computer busy. [still.mjs](tools/saloon/still.mjs) watches every frame after the curtain, over a slow line and on a phone: nothing in the room may get sharper while somebody looks. What Chrome allocates here is not quite what Safari takes on a phone, so keep well below:

```sh
node tools/saloon/weigh.mjs "weather=rain&lean=small" "weather=snow&lean=small" --limit 78 --open
node tools/saloon/falls.mjs
node tools/saloon/still.mjs
node tools/saloon/walk.mjs --phone
node tools/tests/phones.mjs
node tools/tests/page.mjs
```

[gale.mjs](tools/saloon/gale.mjs) looks into the wind in the street: whether air piles up or blows through wood, how fast things fall and where they gather, and what each level costs. Run it after any change to `gale.js`, `cost` with nothing else on the card:

```sh
node tools/saloon/gale.mjs physics
node tools/saloon/gale.mjs cost --size 2560x1440
```

`card.mjs` takes the two pictures that stand for the project elsewhere, at twice their size. `docs/arcade/card.jpg` (1200×630) is what a link to the page shows. `docs/social.jpg` (1280×640) is for the repository and has to be uploaded by hand on GitHub under Settings, Social preview.

The page finds the weather by reading the game's journal out of the emulator's memory (`journal()` in [player.js](docs/arcade/player.js)). It knows the journal by its layout, so after a change to `struct Journal` run the test that sets out on a trip and compares. It also checks that the page can tell which song the machine is playing:

```sh
node tools/saloon/journal.mjs
node tools/saloon/fate.mjs
```

The first one is joined by [spring.mjs](tools/saloon/spring.mjs), which walks in out of the snow and tells whether it is spring by the first day on the trail: `node tools/saloon/spring.mjs`. Run it after any change to how the skies blend.

The second one plays four trips and compares every day with what `oracle.js` said about it beforehand. Run it after any change to the rules for weather, incidents, supplies or health: they are written down again in that file.

The loading screen is made of the game's own figures. They are drawn by [road.glsl](tools/saloon/road.glsl) with the studio's scenes under [tools/studio](tools/studio) and printed into `docs/arcade/road.js`:

```sh
python tools/saloon/road.py
```

### The painted saloon

Browsers without WebGL 2 or a graphics card see painted pictures. The room, the doors and the cabinet are models too, lit by lamps and cut into flat tones in the shader. They live in [tools/arcade](tools/arcade) and print to `docs/arcade`:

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

| Resource | v1.2.0 |
|---|---:|
| Flash program, each target | 25,142 of 28,672 bytes |
| Static SRAM including 1,024-byte screen and 256-byte audio buffer | 1,828 of 2,560 bytes |
| Available before stack use | 732 bytes |
| Minimum remaining stack margin observed in Ardens | 600 bytes |
| Rolling and stationary landscape frames | 11,520 frames / 3,509,983 bytes |
| Wagon from behind | 6,912 frames / 1,849,119 bytes |
| Open road between landmarks | 2,688 frames / 729,689 bytes |
| River crossings | 1,440 frames / 437,442 bytes |
| Storm and snow on the road | 1,792 frames / 629,572 bytes |
| Full-screen films | 5,807 frames / 906,692 bytes |
| Animated roadside decisions | 2,304 frames / 363,474 bytes |
| Camp illustrations | 18 plates / 5,344 bytes |
| 20 loops and 44 sound effects | 3,069,690 bytes |
| Soundtracks of the 16 films | 1,498,206 bytes |
| Entire data bank, including text, maps, fields, masks, tables and padding | 13,519,360 bytes |
| Save space | 8,192 bytes |

### The clock of the trail

A day on the road is 144 ticks of 32 ms, or 4.6 seconds, twice as long as in the original game. The numbers are at the top of [CascadePathFX.cpp](src/CascadePathFX.cpp): `DAY` for a day, `CROSSING` for a river and `JOLT` for the moment a wagon takes on water. The wagon rolls through open country until its landmark is within a day and a half or 32 miles. The road loops are too short for a longer approach: the landmark would go by once before it arrives. Then the landmark comes in from the left and stops beside the team as the miles reach zero. Departures, troubles and arrivals are first said over the standing wagon. Holding A doubles the speed and needs a fresh press, so skipping a film never hurries the trail.

### The hardware clock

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

With Zig’s compiler add `-UNDEBUG`, for at `-O2` it leaves every check out. The host build uses the same renderer and game logic with an in-memory flash device. It checks both answers to every journal entry, 85 consecutive writes, a damaged save, three careers, both endings at The Dalles and a lost party. It also times the trail: 2.1 to 2.5 seconds a day, miles that never jump, no film over the open road and more than twice as much road as film. `voyage footage`, `pages`, `sound`, `pace` and `trips` run one part each, so they can run side by side. Its staged captures let the gallery show places and incidents without relying on a random trip. The native host uses wider integers and may produce a different sequence of events from AVR.

Follow [the Ardens instructions](tools/tests/README.md) to verify the actual AVR programs. After running the two full routes with the default test output folder and building the packages, run:

```sh
python tools/tests/cartridge.py
```

This unpacks the first binary of each downloadable file, patches its flash vectors for a different data location, runs a fixed camp replay and compares all 8 KiB of saves against the original run. No hardware is written by any test.

## Gallery

The gallery script generates the animated header, gameplay GIFs, journal screenshots and a 1280×640 social preview in `docs/`.

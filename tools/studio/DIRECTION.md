# Direction for the films of Cascade Path FX

128 × 64 pixels. One bit. Four square centimetres of light. We are making a movie, and people are going to cry at it.

The old films were polygons plotted straight onto the panel grid. Ruler edges, mirror symmetry, perfect circles, everything the same distance away. They looked made by a computer. The new ones are photographed: real sets with weight and weather, one motivated light, a lens that moves like somebody is holding it, and a hand-inked print.

## The look

**Hard edges. No dithering, ever.** This is the producer's rule and it outranks everything below. Every surface is solid black or solid white, and the border between them is a clean, crisp shadow edge. The shader makes that cut (`head.glsl` thresholds every supersample) *before* the picture is converted to 1-bit, so there is no grey left to convert. No stipple, speckle, checkerboard, noise texture, film grain or scatter of dots standing in for a tone. If a surface needs a half-tone, it needs a better light: move the lamp until the shadow edge itself describes the form. Think of Gregg Toland, Conrad Hall and John Ford's horizons, inked by Alex Toth, Mike Mignola and Frank Miller.

1. **Two values.** Paper and ink. Decide which big shape is white and which is black *before* lighting anything. A frame should read as three to five solid shapes at thumbnail size, and every shape inside those should be at least 2 to 3 pixels thick.
2. **One light, and a reason for it.** Sun, moon, fire, lantern, lightning, a door opening. Put it in frame or just out of it. Subjects stand between us and the light: a dark form with a burning edge. Reveal faces by the terminator, not by outline.
3. **Nothing ruled, nothing mirrored.** Horizons roll. Boughs sag. Cloth hangs. Posts lean. Break every long edge with grass, haze, a tear or a shadow. A moon is a circle, so let cloud eat part of it.
4. **Carved marks follow the form.** Detail is a few bold, tapering cuts of solid black or white: a fold round a hoop, a gully down a slope, a muscle, a level bar of light on water. `dry()` lets a brush push the border of a shadow about so it looks cut by hand. It never breaks up the inside of a shape.
5. **Depth in every frame.** Something near and black at the edge of frame, the subject, then a luminous distance. Slide them at different speeds.
6. **Lost and found edges.** Let a black coat melt into a black hill, then catch the hat brim. Only separate what the story needs. Black on black: give it a rim. White on white: give it a keyline.
7. **Stage it big.** The subject of a shot takes at least a third of the frame height. A face takes 40 pixels or more. A tiny wagon is right only when smallness is the point, and then it must be the one moving thing on a clean ground.
8. **Weight and breath.** Overlapping action, anticipation, follow-through. Hips shift before feet. Cloth arrives late. Animals flick an ear. People blink, breathe and look before they turn. Nothing alive is ever perfectly still, nothing moves linearly.
9. **The lens has a cameraman.** Slow push, crane, track, a rack from near to far. `ease()` or `glide()` every move, or let it drift evenly through the whole shot so the cut hides both ends. Add a touch of `shake()`. Hold on the emotion a beat longer than is comfortable.
10. **No boil.** `studio.py stats` prints the share of pixels that flip between frames. Under 2% for a held shot, under 8% for a tracking shot. Rain, fire and rapids may exceed it. Fix boil by simplifying light, making strokes larger or raising `hold`, never by freezing the scene.

### Lessons already paid for

* Tone is cut at .5 in the shader. Aim for lit surfaces above .75 and shadows below .25 so the edge is where the *light* turns, not where noise happens to cross.
* `shadow()` returns 0 or 1. Cast shadows are your best drawing tool: hat brim on a face, bows on canvas, spokes on the ground.
* Glow has no gradient here. A halo is a hard ring or nothing. Mist is a solid white shape with a carved edge. Smoke is a sculpted form with a lit side and a black side.
* Texture finer than 3 pixels prints as speckle, which looks like dithering. Take it out, or make it one bold mark. The lab sweeps up crumbs under five pixels (`crumb=` on the shot line); set `SPECK=1.` only for stars, sparks, rain and spray.
* `gain` and `lift` on the `//@ shot` line expose the plate before the cut. `sharp=.6 to 1.2` helps thin highlights survive.
* Hills between the lake and the snow want to be *black*. Middle distances in middle greys turn into noise.
* A white disc and white cloud merge. Separate them with a dark cloud belly or cut the disc into the cloud.
* Rims narrower than one OLED pixel vanish. Use `RIM=1.` (the lab draws exactly that many pixels towards `key`) or `rimlight()` with `wide=1.2`.
* Everything under about 1.5 OLED pixels wide will flicker in and out while it moves. Thicken ropes, reins, legs, spokes and antlers for the panel, not for reality. Caricature proportions: bigger hats, heads and hands, longer legs, thicker horns.
* Check it as a still at 5× *and* in motion. Look at six consecutive frames (`--at 1.0,1.03,1.06,1.1,1.13,1.16`).

## The company

Five travelers in the spring of 1848. All travel runs **right to left**, west. On screen the wagon faces left.

* **Jonah**, the father. Tall, wide-brimmed hat with a dented crown, long coat, beard. Walks beside the oxen with a goad.
* **Ada**, the mother. Deep slat bonnet, shawl, long full skirt that swings. The strongest person in the picture.
* **Ida**, seven. Two braids, a straw hat hanging down her back on its ribbon, a short dress and boots too big for her. We often see the world from her height. She carries a **wildflower**.
* **Nell**, seventeen, bonnet pushed back, sleeves rolled. **Emmet**, twelve, cap and braces.

**The wildflower** is our thread. Ida picks it in *Westbound*. She lays it on the grave in *A mile of silence*. In the last shot of *Oregon City* a new one stands in a jar in the lit window. Do not explain it. Just make sure the audience sees it each time.

## Storyboard

Times are targets. 31.25 frames per second. Title loops, everything else ends on a cut.

| # | file | beats |
|---|---|---|
| 0 | `00_title` | One 7.68 s seamless loop (240 frames, everything periodic in `U`). The hand-cut wood-type title, `CASCADE` over `PATH` with a small `FX`, lit like carved letters, above a great mountain, cloud and a tiny wagon with its team walking the ridge in front of a huge low sun. Rows 56 to 63 are covered by menu text, so compose for the top 56. |
| 1 | `01_westbound` | **a** 3.2 s. Before sunrise. Jonah's weathered profile, close, hat brim, eyes in shadow. He takes a last look back east. The sun breaks the horizon in front of him and light crawls over his cheekbone. He breathes, blinks, lifts his eyes. **b** 2.0 s. Match cut from the sun's disc to a wheel hub. The wheel strains, then turns, close and low, dust lifting. **c** 4.0 s. Inside the wagon looking *back* through the puckered oval of canvas. Home and a church steeple shrink on the plain. Ida, small and dark against the light, holds the wildflower and slowly raises her hand. **d** 4.0 s. The horizon at dawn, enormous sun. Wagon, oxen and the walking family cross in silhouette. |
| 2 | `02_crossing` | **a** 2.8 s. Camera at the waterline. Oxen push towards us, horns, nostrils, wake. **b** 4.2 s. Side on, mid-river, the wagon afloat and tilting, moon-road glittering beneath it, Jonah hauling the lead rope waist deep. **c** 3.2 s. The far bank. Wheels bite, the wagon heaves up out of the river pouring silver water. |
| 3 | `03_stockade` | **a** 3.2 s. Last light. From behind the wagon's shoulder the fort sits far off under a wall of cloud, one lantern lit, flag whipping. **b** 4.0 s. The great gates part. Light spills through the crack and widens across the ground until it reaches us, and a figure with a lantern stands in it. **c** 2.4 s. Ida's face looking up, light sliding across it, wonder. |
| 4 | `04_chimney` | **a** 4.4 s. Long lens. The spire of Chimney Rock against a vast setting sun, a wagon train threading its foot. Cloud shadow sweeps the plain. **b** 3.6 s. Up at the summit an eagle crosses close to camera; far below, tiny wagons throw long shadows. |
| 5 | `05_independence` | **a** 4.0 s. Raking light on granite. A hand and chisel finish cutting `IDA 1848`; each tap throws chips. Small fingers trace the letters. **b** 4.2 s. Pull back and up: the whale-back rock covered in names, the child sitting on top of it under the first stars. |
| 6 | `06_divide` | **a** 4.0 s. Crane up through black spruces to a wall of peaks, snow streaming off the summits. **b** 3.6 s. A ridge in a gale. Oxen heads down, Jonah leaning on the wagon, snow driving across. **c** 3.8 s. The crest. From behind, the family stands and the cloud opens: shafts of light walk over an endless west. |
| 7 | `07_embers` | **a** 3.4 s. The fire, close. Tilt up with the sparks until they are stars. **b** 5.0 s. The circle at night. Jonah plays a fiddle, Ada holds Ida asleep, the canvas glows and breathes with the firelight, the Milky Way overhead. **c** 2.8 s. Ida's face, firelight moving on it. Her eyes close. |
| 8 | `08_lightning` | **a** 2.6 s. A shelf cloud rolls over the prairie towards one small wagon. **b** 1.6 s. Jonah's eyes under the dripping brim. Flash. **c** 4.6 s. Gale. Canvas tearing, rain sideways, oxen rearing. Each stroke of lightning is a different frozen tableau, and the last one shows the tornado behind them. |
| 9 | `09_riders` | **a** 3.2 s. A monstrous moon. Riders burst over the ridge and gallop across it. **b** 2.4 s. Hooves, close, long lens, water and dust exploding. **c** 2.4 s. The leader's masked face. A slit of moonlight across the eyes. They turn to us. **d** 1.6 s. A rifle is levered by the last of the campfire. |
| 10 | `10_columbia` | **a** 3.4 s. High over the gorge. Black walls, silver river, a raft the size of a seed. **b** 4.4 s. On the raft. Jonah throws his weight on the sweep, the bow drops, white water breaks over the logs. **c** 3.0 s. From the bank: the raft vanishes behind a standing wave. Nothing. Then it climbs into the light. |
| 11 | `11_silence` | **a** 4.2 s. A bare hill, one tree, low sun. The family around a small cross. Jonah takes off his hat. Only the grass moves. **b** 3.6 s. Close. Ida's hand lays the wildflower at the foot of the cross and stays there. **c** 5.6 s. The camera rises. The wagon is leaving. Ida stands, looks back once, runs to catch up. The grave alone, the flower stirring, the first star. Let the light go. |
| 12 | `12_oregon` | **a** 4.2 s. The last ridge. They stop. Morning pours round Mount Hood into the valley. **b** 4.0 s. The town: falls, a turning mill wheel, a church, smoke rising straight up. **c** 5.2 s. Evening. A small cabin. The door opens, a wedge of light, they go in one by one. In the window someone sets down a jar with a wildflower. The stars come out. |
| 13 | `13_rise` | **a** 2.8 s. Under water. Shafts of light, the silver ceiling, a trout slides through and turns at the fly. **b** 3.2 s. It bursts out, twisting, every drop backlit, and falls back. **c** 2.4 s. Jonah and Emmet on the bank in silhouette, the rod bent double. |
| 14 | `14_buck` | **a** 3.4 s. Mist and shafts of light between trunks. A great buck lifts his head, ear turning, breath smoking. **b** 2.0 s. The hunter's eye behind the rifle's sight. **c** 2.8 s. The buck goes, over the windfall and into the light. |
| 15 | `15_spoke` | **a** 2.6 s. Low beside the front wheel, tracking. A crack opens along a spoke. **b** 2.2 s. It lets go. The wheel folds, the wagon drops, splinters and dust. **c** 3.4 s. Afterwards. Jonah stands over it with his hat in his hand, long shadow. Ida holds up the broken spoke. |

## The stage

`python tools/studio/studio.py proof NAME` renders a contact sheet to `build/proofs/NAME.png`. See the top of [studio.py](studio.py) for `light`, `stats`, `play` and `shoot`. It takes about a second. Proof constantly and **look at the picture**.

A film is one file in `films/`:

```glsl
//@ shot 4.0 sharp=.9 gain=1.2 hold=.05 key=-.7,.7
//@ shot 3.0 sharp=.9 key=1,.3
#include "core.glsl"     // noise, strokes, distances, joints, lenses
#include "march.glsl"    // put() / meld(), march(), normal(), shadow(), rimlight()
#include "sky.glsl"      // discs, clouds, banks, stars, shafts
#include "wagon.glsl"    // and any other prop
void scene(vec3 p){ if(SHOT==0){ ... } else ... }   // what is on the set
void shoot(vec2 uv){ ... INK=...; ID=...; RIM=...; DEPTH=...; }
#include "head.glsl"     // always last
```

* `uv.x` runs −1 to 1, `uv.y` −.5 to .5, up is positive. One OLED pixel is `PIX`. `T` is seconds since the cut, `U` runs 0 to 1 over the shot, `SHOT` counts from 0.
* World units are metres. y is up. Props stand on y=0 at the origin and face **+x**. To make one face left, place it with `p.x=-p.x` (or `p.xz=-p.xz` to turn it round).
* `put(d, material, q)` adds a surface. `meld(d, material, q, k)` blends it into what is there. After `march()`, `M` is the material and `Q` the object-space point for texture.
* `footprint(t)` is the world size of one OLED pixel at distance `t`. Pass it to `strokes()`, `rimlight()` and anything that must stay a certain number of pixels wide.
* `ID` separates objects for rims. `RIM=1.` burns a one-pixel edge on the side facing `key`. `RIM=-1.` draws a black keyline all round. `DEPTH` must be filled in for either.
* Material numbers: each prop file owns a block. wagon 1–9, people 10–19, faces 20–29, beasts 30–39, wild 40–49, build 50–59, fire and weather 60–69, films from 80.
* Keep a frame under about 60 ms at 1024 × 512. Give every prop a bounding distance so it costs nothing where it is not.
* `core.glsl`, `march.glsl`, `head.glsl`, `print.glsl`, `lab.py`, `gl.py` and `studio.py` are shared. Do not edit them. Put helpers in your own file.

## Pictures for the game itself

The same props, light and rules, shot as loops and masked sprites. Files live in `loops/` and `sprites/`, one `//@ loop` or `//@ sprite` line per strip, and every studio job works on them (`proof loops/side.glsl --only side-04 --n 6`). `shoot` writes `art/loops/NAME.png` or `art/sprites/NAME.png`. The packer and the firmware expect exactly these names and sizes.

The game shows one picture every 32 ms, so moving loops are shot with fps=31.25. A loop has to be seamless: everything periodic in `U`, scrolling by a whole number of repeats. The panel is 128 wide and the game prints type on row 0 (top 8 pixels) and row 7. Loops 48 high fill the six rows between them. (The title screen uses film 0 as it is.) `stats` prints the packed size. A loop should average under about 300 bytes a frame, a film under 350. Big solid shapes are cheap, speckle is expensive, so this limit and the look want the same thing.

| strip | size | frames | what it is |
|---|---|---|---|
| `book` | 128,40 | 128 | beside the list of names on the party page. Type covers the left 14 cells (56 px), keep that part black. Wagon and family at first light on the right |
| `side-00-rest` .. `side-17-rest` | 128,48 | 128 | arrived. The landmark, the wagon halted, the family about their business |
| `side-00-roll` .. `side-17-roll` | 128,48 | 512 | the last days to that landmark from the side. The game times it so that the landmark comes in from the left and stops beside the team. Wagon, oxen and walkers moving left in the right-hand half, three depths of country sliding past, the landmark itself coming slowly by |
| `chase-00` .. `chase-17` | 128,48 | 384 | the same road from behind the wagon's shoulder, moving |
| `chase-storm`, `chase-snow`, `side-storm`, `side-snow` | 128,48 | 384, 512 | the same two views in rain and snow, for any place. They hide the country, so no landmark |
| `incident-00` .. `incident-11` | 128,32 | 192 | a wide strip between two lines of type. Ill, broken, night theft, lost ox, wagon fire, berries, stuck, a grave, tornado, bad water, blizzard, hungry neighbours |
| `field-hunt` | 128,48 | 256 | open snow or pale grass for black figures to stand on. Horizon at row 15 from the top. Busy only above it |
| `field-raid` | 128,48 | 256 | a clearing at night. The circled wagons and one low fire stand in the dark above row 17, below them pale moonlit ground for the riders and the man to stand on |
| `field-lake` | 128,48 | 256 | under water. Surface at row 13, a rowing boat is drawn there by the game. Fish cross at rows 24, 34 and 44. Shafts of light, weed, a black deep |
| `field-river` | 128,48 | 128 | the Columbia rushing towards us. We stand on the raft looking down river. Vanishing point at the middle, row 12. Banks and cliffs close in on both sides |
| `side-prairie`, `side-plains`, `side-desert`, `chase-prairie`, `chase-plains`, `chase-desert` | 128,48 | 512, 384 | the long road between landmarks in both views, with nothing to arrive at. The player looks at these the most. South Pass and the Blue Mountains lend theirs to the high passes and the woods |
| `field-ferry` | 128,48 | 240 at loop=0 | one crossing from right bank to left, wagon aboard, safe. The near bank leaves the picture, the far one arrives |
| `field-swamped` | 128,48 | 240 at loop=0 | the same until frame 130, then the wagon heels over and floods |
| `field-ford`, `field-float` | 128,48 | 240 at loop=0 | the same river with the team wading, and with the wagon caulked and afloat |
| `field-ford-lost`, `field-float-lost` | 128,48 | 240 at loop=0 | the same until frame 130, then it is swamped |
| `letters-east`, `letters-west` | 128,32 | 9 stills each, landmarks 0 to 8 and 9 to 17 | an illustration above camp talk, like a wood engraving in a journal |
| `charts` | 128,48 | 18, one per landmark | the hand-drawn trail map with that stop marked |
| `fire` | 128,40 | 192 | campfire and fiddler, behind the songbook |

Landmarks, 0 to 17: Independence (courthouse town), Kansas River, Big Blue River, Fort Kearny, Chimney Rock, Fort Laramie, Independence Rock, South Pass, Green River, Fort Bridger, Soda Springs, Fort Hall, Snake River, Fort Boise, Blue Mountains, Fort Walla Walla, The Dalles, Oregon City.

Sprites are lit like everything else and cut out along whatever has a nonzero `ID`. They stand on their `anchor` pixel. They are small, so caricature: one glance must say what it is. Work out the silhouette first and check it at 1× as well as 4×.

| sprite | size about | frames |
|---|---|---|
| `hunter` | 40,32 | 48: eight ways (0 right, then counter-clockwise on screen by 45°) × walk 0-3, aim, fire |
| `rabbit`, `deer`, `bison`, `bear`, `rider`, each `-far` and `-near` | 24,24 to 52,40 | 16: facing left × gallop 0-5, hit, down. Then the same facing right |
| `trout-small`, `trout`, `trout-big` | 20,24 to 44,48 | 6: swim 0-3, then hanging from the hook 4-5 with the mouth on the anchor. Small and big face right, the middle one left |
| `angler` | 40,24 | 4: Emmet in a rowing boat, waiting 0-1, rod bent 2-3. The anchor is the point where his line meets the water |
| `raft` | 72,40 | 12: leaning left, level, right × bob 0-3. Seen from behind and a little above, going away from us |
| `rock` | 40,32 | 18: six sizes from far to near × three frames of white water round it |
| `dock` | 56,48 | 6 sizes from far to near, the landing stage on the right bank with a lantern |
| `splash` | 48,24 | 6: white water over the logs, from the blow to the last drops |

Heights must be a multiple of 8. `edge=1` gives a white outline so black figures hold on black ground.

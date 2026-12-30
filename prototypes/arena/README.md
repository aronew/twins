# Feel arena

Milestone 1 of the [design document](../../docs/GDD.md): simple shapes, finished motion. It exists to find out whether moving and fighting feel good before any more art is made.

## Play

Open this folder in Godot 4.7 and press F5. You start at home. **Stand on the compass to begin a run.** The first one after opening the game begins in Amber Meadow. After that you see all four places, in a shuffled order, before one comes back. Choose how Echo will fight and a super, clear the island, open the chest, pick a card, and choose a way on: stepping stones, a jump pad, a zipline or a sky ray. After the guard at the end of a level, a giant pad takes you home to spend what you found.

- Dash, and you **sprint** until you let go. Hold **Space** to keep dashing. Dash out of a blow at the last moment for 2 seconds of critical hits.
- **F** drinks your healing flask. You have one, and it fills up at home.
- **E** buys things at home. Gems are for this run. Light is for good, and you can pay in a bit at a time.
- **N**, from home or practice, takes you to the test island: how good can one place look? Enemies keep coming and nothing can hurt you. On a gamepad, hold the left bumper and press D-pad down
- **T**, or the balloon, takes you to the practice ground, where nothing can hurt you. It has one island in each of the four places. There, **B brings out the next enemy**, and that one fights back. First come twelve kinds of enemies, then the three guards (Bramble from level 1, Kasa from level 2, Tatsu from level 4), then the three bosses: Tempest from level 3, Vesper from level 5, and Aurelion from level 6. For him you fly to his throne, and the next B brings you back. C tries the rides, V changes the super, G changes your gun, H changes Echo's, and 1 to 6 change how Echo fights. On a run you find all of these instead.
- **Esc** pauses. There are the options, every key and button to change, the list of moves, and the cards you hold.

The first time, **Play** begins with a short lesson. You can have it again from the start screen.

There are three **save slots**, on the start screen. Each one is a game of its own, with its own Light, upgrades and run. Your settings are the same in all of them. **Continue** goes to the one you played last.

Everything is saved all the time, both here and in the browser version: what you own in each slot, your settings, and the run you are on. Close the game in the middle of level 5, and **Continue** brings you back. In a fight, that fight begins again with the hearts you had left.

## Tune

Press Tab. The game waits while you drag the sliders, and your numbers are kept. **Copy changes** gives you a list of what you moved. To make a number permanent, change its start value in `tune.gd`. **Blood** and **Impact frames** can be turned down to nothing. Nobody falls off the islands. If you ever want that back, set **Falling** to 1. **New movement and lens** decides where the sprint, the quick dashes, the gold criticals, the wider lens and the quicker enemies apply: 0 nowhere, 1 on the test island, 2 everywhere (the default).

## Files

| File | Holds |
|---|---|
| `tune.gd` | Every number, with its slider range |
| `arena.gd` | Camera, light, time freezes, waves, input |
| `level.gd` | Draws a new level every time: islands, ways across, who waits where. The same seed gives the same level |
| `run.gd` | One run: six levels with home in between, each in one of four places |
| `world.gd` | Builds the islands from the plan: shapes, colours, plants and rocks |
| `path.gd`, `loot.gd` | Stepping stones, and chests |
| `flight.gd` | The giant pad and the flight through the clouds |
| `roost.gd`, `village.gd`, `npc.gd` | Home: how it works, what stands there, and who lives there |
| `purse.gd` | Gems, Light, prices, the three save slots, and saving |
| `menu.gd`, `brush.gdshader` | The start screen, the save slots, the pause, the options and the keys, and the brush stroke under what you have picked |
| `places/` | The pictures on the save slots: the four places and home, photographed in the game |
| `prefs.gd`, `keys.gd` | Your settings, and which key does what. Every text asks `keys.gd` for the name of a key |
| `lesson.gd` | The first few minutes: the steps, and when each one is done |
| `fonts/` | Potta One, for titles, under the Open Font License |
| `lay.gd` | What the four places share: finding room for the great thing behind a fight, cliffs, water, trees and mist |
| `meadow.gd`, `ruins.gd`, `works.gd`, `dock.gd` | Amber Meadow, Crimson Ruins, Runestone Court and Lantern Wharf: each puts the scenery of its islands together |
| `yard.gd` | Planks and ropes for the Lantern Wharf |
| `isle.gd` | The test island: where everything stands, its water, wind, shadows and what you see in the distance |
| `models/relic.glb`, `models/paint.png` | Its sculpted stones, and the painted picture that covers them |
| `models/meadow.glb`, `ruins.glb`, `works.glb`, `dock.glb`, `land.glb` | The sculpted pieces of the four places, and the cliffs and ledges they share |
| `models/cradle.glb`, `bells.glb`, `sovereign.glb` | The sculpted pieces of the three boss arenas: Tempest's, Vesper's and Aurelion's |
| `models/runes.png` | The eight signs that glow in Runestone Court |
| `models/make/` | The code that sculpts and paints them. `python relic.py` makes all of them, `python relic.py bust gate` only those. `meadow.py`, `ruins.py`, `works.py`, `dock.py` and `land.py` do the same for the four places, `cradle.py`, `bells.py` and `sovereign.py` for the three boss arenas, and `runes.py` paints the signs. Needs numpy, numba, scipy, scikit-image, fast-simplification and Pillow |
| `relic.gdshaderinc`, `relic.gdshader`, `cubes.gdshader`, `afar.gdshader` | The painted stone: shared part, the test island's, the lighter one for the Court's cut cubes, and the cheap one for ruins far away |
| `rune.gdshader` | The signs that glow |
| `window.gdshaderinc`, `*_open.gdshader` | The hole that opens around the hero when something tall covers them, and the same paints with that hole in them |
| `ivy.gdshader`, `water.gdshader`, `fall.gdshader`, `cloth.gdshader`, `shaft.gdshader` | How its stone, creepers, water, waterfalls, cloth and beams of light look |
| `craft.gd` | Builds low-poly shapes: rock, crystals, trees, snowy pines, arches |
| `rides.gd` | The ways between islands: jump pad, zipline, sky ray |
| `deck.gd` | Every card and what it does |
| `family.gd` | The six families and the fusions: lightning, water, flowers, bursts, shades of Echo |
| `cards.gd` | Dealing and picking cards, guns and fighting styles |
| `pics.gd`, `icon.gdshader` | The pictures on them, put together from a few shapes |
| `armory.gd` | The eight guns: how each one shoots |
| `kit.gd` | The hero: running, dashing, blade, slams, guns |
| `echo.gd` | The twin: how Echo picks fights, and the six fighting styles |
| `power.gd` | The three supers, kill bursts, muzzle flashes |
| `bot.gd` | A computer player, for the showreel and the long-play checks |
| `foe.gd` | What all enemies share: daze, launch, knockback. Also the Mite, Bristle Beetle and Shellback |
| `foe_pop.gd`, `foe_mole.gd`, `foe_reed.gd`, `foe_bell.gd`, `foe_toad.gd`, `foe_kite.gd` | The six you meet in levels 1 to 4: Pop Spore, Burrower, Reed Sniper, Bell Monk, Kettle Toad, Paper Kite |
| `bombs.gd` | The Kettle Toad's bombs: in the air, on the floor, and flying back when you cut one |
| `foe_jelly.gd`, `foe_hound.gd`, `foe_prism.gd` | The three you meet in levels 5 and 6: Lantern Jelly, Cog Hound, Prism Eye |
| `foe_boss.gd`, `foe_part.gd` | What every boss shares: the soft core, being hit from both sides, falling over, and the pieces you can hit |
| `foe_guard.gd` | What the three guards share: how they arrive, stagger, get angry and fall |
| `foe_bramble.gd`, `foe_kasa.gd`, `foe_tatsu.gd`, and `bramble_body.gd`, `kasa_body.gd`, `tatsu_body.gd` | The guards of levels 1, 2 and 4: how each one fights, and its body |
| `foe_tempest.gd`, `tempest_body.gd`, `storm.gd` | The first boss: how it fights, its body, and the bed it was chained to |
| `foe_vesper.gd`, `vesper_body.gd`, `belfry.gd`, `flag.gdshader` | The second boss: how it fights, its body, the bell tower and the court round it, and its banners |
| `foe_aurelion.gd`, `aurelion_body.gd` | The final boss: how he fights, and his body |
| `throne.gd`, `sections.gd` | His platform, the empty throne and the islands the storm has taken, and how the platform comes apart, drifts, falls and closes again |
| `shots.gd` | All bullets |
| `hero.gd` | Kit and Echo's body: every pose and swing, worked out in code, and the model's bones that follow it |
| `models/hero.glb`, `models/hero.png`, `clothes.gdshader` | His model, his painted clothes, and how they catch light (or glow, on Echo) |
| `models/make/hero.py` | Makes both from the raw model in `art/hero/`. Needs Blender's Python (`bpy`), numpy, numba, scipy and Pillow |
| `rig.gd` | Shared body parts, and the enemies' bodies. All twelve kinds are sculpted, and those with legs really stand and step |
| `models/beetle`, `mite`, `shell`, `toad`, `pop`, `mole`, `reed`, `bell`, `hound`, `kite`, `jelly`, `prism` (`.glb`, `.png`) | The bodies in brush and ink: the shapes, and the painting that covers them. The picture's alpha is the grain of the brush |
| `models/make/brush.py`, and `beetle.py`, `mite.py`, `shell.py`, `toad.py`, `pop.py`, `mole.py`, `reed.py`, `bell.py`, `hound.py`, `kite.py`, `jelly.py`, `prism.py` beside it | The painter (strokes, ink lines) for every body in this style, and the shapes of the twelve. `python toad.py` makes both files of the toad. Needs `bpy`, numpy, numba, scipy and OpenCV |
| `body.gdshaderinc`, `body.gdshader`, `ink.gdshader` | How bodies catch light: shared part, the plain ones, and the painted ones, whose shadow ends in bristles |
| `outline.gdshader`, `ink_line.gdshader`, `ink_wash.gdshader` | The even line round plain bodies, the brushed one round painted bodies, and their ink shadow on the ground |
| `fx.gd` | Slashes, shockwaves, sparks, blood, scars on the floor, enemies coming apart |
| `sfx.gd`, `sounds/` | Who may make a sound, when and from where, and the sounds themselves |
| `sounds/make/` | The raw takes, and the code that builds the sounds from them |
| `hud.gd` | Screen text |
| `music.gd`, `music/` | Which music plays when, and the music itself |
| `music/make/` | The tracks, and the code that cuts them into layers |
| `floor.gdshaderinc`, `ground.gdshader`, `carpet.gdshader` | The floor: where it is grass, bare earth or stone, and the blades that grow on it |
| `yard.gdshader` | The two floors somebody built: big worn purple slabs, and planks with snow on them |
| `lamp.gdshader`, `drift.gdshader` | Lantern light, and falling snow or rising light |
| `land.gdshader`, `distant.gdshader`, `mist.gdshader` | Rock, trees and stone up close, the cheap version for the cliffs behind, and the mist between them |
| `canopy.gdshader`, `pool.gdshader` | Branches that only show as a shadow, and the light under each twin |
| other `*.gdshader` | The rest of the look: toon light, outlines, slashes, energy, blood, sky, clouds, glass, impact frames |

If a computer can't keep up, the glow, the lens effects, the brush strokes on the rock, the mist, the snow and over half of the grass switch themselves off. If that is not enough, the 3D is drawn a little coarser while text stays sharp. A slider can force the glow and lens effects on or off.

## Sound

Every gun, every enemy, every guard and every boss has its own sounds. Every place has its own wind, birds or water, and its own floor under Kit's feet.

- **Several takes of each.** The same one never comes twice in a row. A sound is built in layers: something sharp to start it, a body with weight, and a tail.
- **Small sounds make room.** In a long burst the hits get softer. Shots and hits also step back for a moment after a warning, after you get hurt, and after a big blow. The music does the same.
- **A super begins with quiet.** Everything sinks while the ball flies, and then it lands.
- **What happens on the left sounds left**, and what is far away is softer. Kit's own sounds stay in the middle.

`Sfx.DIP`, `Sfx.HUSH` and `LOUD` in `sounds/make/make.py` hold the numbers. To change a sound, edit its line in `make.py` and build it again:

```bash
python sounds/make/make.py sounds/make/takes sounds hit
```

It needs numpy, scipy and ffmpeg. [`sounds/make/CREDITS.md`](sounds/make/CREDITS.md) says where the takes come from.

## Music

Every piece has layers of exactly the same length that run side by side. `a` always plays. `b` joins in a fight, or when a guard or boss is angry. `e` is Echo's voice, and you only hear it while Echo is out. `music.gd` decides what plays and how loud.

In a browser, the page plays the music itself (`web/shell.html`), because the game's own mixer would crackle there. `web/build.sh` turns the files into mp3 for that.

Each piece is a finished track, taken apart into layers. `a` and `b` together are that track exactly. To cut it again, or to use another track, take it apart with Demucs. Then name its speed, how many bars to loop, and `boss` for a guard or a boss, or `whole` for home:

```bash
python music/make/layers.py track.wav separated/htdemucs/track meadow 170 64 music
```

The sound of the places themselves (`air0` to `air6`) is mixed from the longer takes in `sounds/make/takes`:

```bash
python music/make/air.py sounds/make/takes music 1 2 3
```

The short pieces for winning and losing are cut from longer takes:

```bash
python music/make/ends.py music/make/takes music
```

These need numpy, scipy, soundfile and ffmpeg. [`music/make/CREDITS.md`](music/make/CREDITS.md) says where the tracks come from. If a piece changes length, change its number in `LONG` in `music.gd` too. The checks tell you if you forget.

## Check

```bash
godot --headless --path . res://tests.tscn
```

An automated player performs every move and checks the result. To run parts side by side, add one after `--`, such as `-- moves _air_and_slams`, `-- play dance`, or `-- journey 1`, where a bot plays from home through a level and back. `demo.tscn` plays the scripted showreel, and ends with a bot playing a real fight.

## Versions to download

```bash
desktop/build.sh
```

It writes `Twins_Windows.zip`, `Twins_Mac.zip` and `Twins_Linux.zip` to `build/desktop`. It needs Godot's export templates for the three, and `zip`. The Mac version is built from a temporary copy, because Apple's own chips want the pictures in a second format.

None of them carries a paid signature, so Windows and macOS ask before they open the game the first time. The `Read me first.txt` in each zip says what to click. A signature costs money every year (99 dollars for Apple).

## Browser version

`web/build.sh` writes it to `build/web`. It needs Godot's Web export template. The engine file is split in two because some hosts limit file size, and the page joins it again while loading.

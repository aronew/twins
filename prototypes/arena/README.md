# Feel arena

Milestone 1 of the [design document](../../docs/GDD.md): simple shapes, finished motion. It exists to find out whether moving and fighting feel good before any more art is made.

## Play

Open this folder in Godot 4.7 and press F5. It starts on a practice ground where nothing can hurt you. **Press T to start a run:** choose a super, clear the island, pick a card, then take a jump pad, a zipline or a sky ray to the next one. Press C to try the rides straight away, V to change the super, and Esc for all the controls and moves.

## Tune

Press Tab. The game waits while you drag the sliders, and your numbers are kept. **Copy changes** gives you a list of what you moved. To make a number permanent, change its start value in `tune.gd`. **Blood** and **Impact frames** can be turned down to nothing.

## Files

| File | Holds |
|---|---|
| `tune.gd` | Every number, with its slider range |
| `arena.gd` | Camera, light, time freezes, waves, input |
| `world.gd` | The four islands: their shapes, colours, plants and rocks |
| `craft.gd` | Builds low-poly shapes: rock, crystals, trees, arches |
| `rides.gd` | The ways between islands: jump pad, zipline, sky ray |
| `deck.gd` | Every card and what it does |
| `cards.gd` | Dealing and picking cards |
| `kit.gd` | The hero: running, dashing, blade, slams, guns |
| `echo.gd` | The twin: how Echo picks fights, and the six fighting styles |
| `power.gd` | The three supers, kill bursts, muzzle flashes |
| `bot.gd` | A computer player, for the showreel and the long-play checks |
| `foe.gd` | The three enemies: daze, launch, knockback, attacks |
| `shots.gd` | All bullets |
| `hero.gd` | Kit and Echo's body: every pose and swing, worked out in code |
| `rig.gd` | Shared body parts, and the enemies' bodies |
| `fx.gd` | Slashes, shockwaves, sparks, blood, scars on the floor, enemies coming apart |
| `sfx.gd`, `hud.gd` | Sounds, and screen text |
| `*.gdshader` | The look: toon light, outlines, slashes, energy, blood, ground, sky, impact frames |

The sounds are made by code as stand-ins. If a computer can't keep up, the glow and lens effects switch themselves off. A slider can force them on or off.

## Check

```bash
godot --headless --path . res://tests.tscn
```

An automated player performs every move and checks the result. To run parts side by side, add one after `--`, such as `-- moves _air_and_slams` or `-- play dance`. `demo.tscn` plays the scripted showreel, and ends with a bot playing a real fight.

## Browser version

`web/build.sh` writes it to `build/web`. It needs Godot's Web export template. The engine file is split in two because some hosts limit file size, and the page joins it again while loading.

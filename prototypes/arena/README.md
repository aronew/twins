# Feel arena

Milestone 1 of the [design document](../../docs/GDD.md): plain shapes, real timing. It exists to find out whether moving and fighting feel good before any more art is made.

## Play

Open this folder in Godot 4.7 and press F5. It starts on a practice ground where nothing can hurt you. Press T for waves of enemies, and Esc for all the controls and moves.

## Tune

Press Tab. The game waits while you drag the sliders, and your numbers are kept. **Copy changes** gives you a list of what you moved. To make a number permanent, change its start value in `tune.gd`.

## Files

| File | Holds |
|---|---|
| `tune.gd` | Every number, with its slider range |
| `arena.gd` | Islands, camera, time freezes, waves, input |
| `kit.gd` | The hero: running, dashing, blade, slams, guns |
| `echo.gd` | The twin and the six fighting styles |
| `foe.gd` | The three enemies: daze, launch, knockback, attacks |
| `shots.gd` | All bullets |
| `rig.gd`, `fx.gd`, `sfx.gd`, `hud.gd` | Bodies, effects, sounds, screen text |

The sounds are made by code as stand-ins.

## Check

```bash
godot --headless --path . res://tests.tscn
```

An automated player performs every move and checks the result. `demo.tscn` plays the scripted showreel.

## Browser version

`web/build.sh` writes it to `build/web`. It needs Godot's Web export template. The engine file is split in two because some hosts limit file size, and the page joins it again while loading.

# TWINS: Game Design Document

*Working title, taken from the repo name. Version 0.1, December 2026.*

> You are half of a pair. Every time you dash, your lost twin steps out of the wind behind you and opens fire.

**In one line:** a fast isometric twin-stick roguelite where you leap between sky islands with two guns and a blade, and every dash leaves your twin behind to catch enemies in a crossfire.

| | |
|---|---|
| Genre | Isometric twin-stick shooter, roguelite |
| Players | Solo first. Local two-player is a planned stretch goal (see [Open decisions](#13-open-decisions)) |
| Platform | PC and Steam Deck first, consoles later |
| Engine | Godot 4, Forward+ renderer |
| Run length | About 45 minutes for a win |
| Look | Painted worlds with cel-shaded 3D characters, like a moving anime panel. See [ART_PIPELINE.md](ART_PIPELINE.md) |

All numbers in this document are starting values to tune by playing. They are here so the first prototype has something concrete to be wrong about.

![Coral Canopy, running in Godot](images/paint_test_coral_canopy.webp)

*Running in Godot: your mockup's painting as the world, with live 3D characters, shadows, and bullets. A test, not final art.*

---

## 1. Pillars

Every feature has to serve at least one of these. If it serves none, we cut it.

1. **Movement is a weapon.** Dashing is how you attack, not only how you escape. Standing still should feel wrong.
2. **Two guns, two bodies.** Positioning yourself and your twin is the skill that separates a new player from a great one.
3. **Clean chaos.** The screen can be full, but you always know what will hurt you. Any paused frame should look like a poster.
4. **Every island is worth landing on.** The next jump should always show you somewhere you want to be.

### What "AAA" means here

A small team can match AAA **feel** and **finish**. It cannot match AAA **volume**. So we make fewer things and polish them much further: three biomes, about ten guns, one hero, and nothing in the game that feels unfinished.

---

## 2. The hook: Echo

Your mockups already show it: dual pistols, and a cyan ghost of the fennec behind the dash. This turns that ghost into the core mechanic.

**You carry two guns, Kit's and Echo's.**

| State | What happens |
|---|---|
| Normal | Kit holds both guns and alternates shots, left and right |
| You dash | Echo appears where the dash **started**, holding the second gun |
| For 1.5 s | Echo fights alongside you: runs, dashes, cuts, and shoots what you shoot |
| Swap (optional) | Press Swap to trade places with Echo, once per Echo |
| Echo fades | The second gun snaps back into Kit's hand |

**Crossfire.** When both guns hit the same enemy within 0.3 s from angles at least 60° apart, the enemy is *Crossfired*. That hit does +50% damage, cracks armour, and plays a sound you will learn to love.

Why this works:

- **It rewards courage.** Dashing away leaves Echo and you on the same side, so there is no Crossfire. Dashing *past* an enemy pins it between you.
- **It makes the second gun a real choice.** A shotgun in Echo's hands means dashing through enemies to leave it at their backs. A sniper means dashing sideways to hold a long angle.
- **It has a low floor and a high ceiling.** A new player dashes, a friend appears, and more bullets come out. An expert uses Swap to place both bodies.
- **It looks like the title.**

A quick search found no other shooter built on this exact idea, but that was one search, not a proper market check.

**The big risk** is that players can't track two bodies in a busy fight. Milestone 1 exists to answer that. If it fails, the fallback is simpler: Echo repeats your last two seconds of movement and shots, with no Swap.

### Fighting styles

You pick one style before each run. A style decides **how Echo fights**. The buttons never change.

| Style | How Echo fights | You hit hardest when | Swap | Status |
|---|---|---|---|---|
| **Crossfire** | Runs round behind whoever you shoot and fires from there. Cuts when you are not shooting | An enemy is caught between you | Trade places | The base design above |
| **Blade Dance** | Your cuts and dash slashes mark enemies. Echo hunts down and marks the ones you missed | You mark a whole crowd first | Echo races back along your path and cuts every marked enemy at once | **In** |
| **Ricochet** | Fights until you aim at them. Then they stand guard and deflect every shot into the nearest enemy | You land trick shots | Trade places to change the angle | In the arena |
| **Thread** | A glowing wire links you both. Echo runs it round the crowd, and it tangles what it sweeps over | You circle a group | The wire pulls tight and yanks them together | In the arena |
| **Encore** | Repeats your last three seconds of moves and attacks | Past you and present you hit the same enemy | Jump back to where you were | In the arena |
| **Relay** | Cuts through the enemy you lifted, then it is your turn. You trade cuts in the air | You keep your turns coming | Both of you cut through it at once | In the arena |

Echo is always **violet** and you are always **cyan**, so you can tell whose cut or bullet it is without looking for the body.

Four ideas would be shared by every style. All are in the arena, none is decided yet:

- **Slipstream.** Dash out of **any** attack at the last moment, not only through bullets, and the world slows for a beat while Echo stays out twice as long. For 2 seconds everything you do hits 1.75 times as hard. Your blade turns gold, and a gold ring at your feet shows how long is left.
- **Ring-outs.** Enemies can be knocked off the island. Heavy ones need their armour cracked first.
- **The super.** Fighting fills a gold bar. For half of it, you jump, the world slows, and something huge grows over your head. You hurl it down where you aim. It splits shields and goes on hurting whoever stays there. Press Blade after the throw to dive in after it. There are three, and you pick them up as cards during a run. In practice, press V to try each:
  - **Twinstar:** Kit's cyan and Echo's violet spinning in one star. It throws everyone outwards and leaves a turning galaxy on the floor.
  - **Cyclone:** a ball of wind. It leaves a twister that drags everyone into the middle.
  - **Crystalfall:** a giant sky crystal. Spikes burst out of the floor and hold everyone still.

  ![The three supers side by side](images/three_supers.jpg)

- **Twin Strike.** The full gold bar buys one huge attack together: the world goes dark and still, both of you vanish, a cut crosses every enemy on screen, and they all come apart at once. Under 1.3 seconds.

---

## 3. Controls

| Action | Gamepad | Keyboard and mouse |
|---|---|---|
| Move | Left stick | WASD |
| Aim | Right stick | Mouse |
| Fire | Right trigger | Left mouse |
| Dash | Left trigger | Space |
| Blade | Right bumper | Right mouse |
| Swap with Echo | Left bumper | Q or Left Shift |
| Super | Y / Triangle, or click the right stick | E |
| Twin Strike | Both bumpers | R |
| Healing flask | X / Square | F |
| Buy, at home | A / Cross | E |

- Both thumbs stay on the sticks, so every combat action is on a trigger, a bumper, or a stick click.
- Gun and blade share one hand, trigger and bumper, so switching between them is a flick of a finger.
- The super took the button the bomb had. You can't be hit during it, so it is also the panic button.
- One of your mockups puts the dash on R. That takes a finger off movement at the worst moment, so it moves to Space.
- Swap is on Q as well as Shift, because pressing Shift five times quickly makes Windows offer Sticky Keys.
- **Every key and button can be changed**, on a page in the options. A key somebody else has makes the two change places, so nothing is ever left without one. Every text in the game then names the new key.
- **Up on the stick is up on the screen**, not up along the isometric grid.

### The start screen, the pause and the options

![The start screen](images/start_screen.jpg)

[Watch the clip](images/the_basics_clip.mp4): the start screen, the lesson, and a run you leave and come back to.

The start screen is home itself, awake, with the twins standing in it. Everything works with the mouse, the keyboard or a gamepad.

- **Continue** stands first and goes straight back into the game you played last. It says which slot that is and where you were. If a run is waiting there, you carry on with it or give it up before you begin a new one.
- **Save slots** opens your three games. [They are described here](#save-slots).
- **The pause** shows the cards you hold and what they do. From there you save and leave, or give up the run. Giving up asks first.
- **A fight waits for you.** Look at another window, or let your gamepad fall asleep, and the game pauses by itself.
- **The options** hold only what a player needs: sounds, music, full screen, detail, camera shake, flashes, blood, rumble, aim help, and the keys. The sliders for tuning the fights stay behind Tab.

### The first few minutes

![The lesson](images/lesson.jpg)

If you have never played, Play begins with a lesson of about three minutes. You learn each thing by doing it: run, shoot, dash, Echo, swap, blade, dodge, flask, super, Twin Strike, and leaping to another island. The next step comes when you have done this one. Nothing there can hurt you, and you can leave at any moment. **Learn the moves** on the start screen brings it back.

What it leaves out is on purpose: launching, juggling, gun-cuts and the rest are for finding out. The list of moves is in the pause menu.

---

## 4. Movement feel

This is the first thing we build and the last thing we stop tuning.

| Setting | Start value | Why |
|---|---|---|
| Run speed | 8 m/s | Quick, with room for a dash to feel quicker |
| Time to full speed | 0.05 s | Feels instant, still has a hint of weight |
| Time to stop | 0.05 s | You stop where you meant to |
| Turning | Instant | Weight belongs in the animation, never in the controls |
| Dash | 5 m in 0.13 s | Longer than any normal enemy is wide |
| Dash charges | 2, each back in 0.35 s | Two lets you go in and get out. Hold the button and you dash again and again |
| Invulnerable during dash | First 0.13 s | Generous, but you can still dash into trouble |
| Sprint after a dash | 1.6x until you let go of the stick, 1.3x while you shoot | You are always on the move. A cut ends it, a dash slash doesn't |
| Input buffer | 0.12 s | A slightly early press still counts |
| Dash cancels | Everything | The player is never locked in an animation |

The sprint, the quick dashes, the gold criticals and the wider lens (31°, much more depth, Kit the same size) were tried on the test island first. They are now in **every level, at home and against every boss**. The slider **New movement and lens** in the Tab menu brings the old ones back: 0 off, 1 on the test island only, 2 everywhere.

**The enemies keep up.** A faster hero alone would have made the game easier. Nobody got more health. They got quicker and cleverer instead:

| What | How it feels |
|---|---|
| **Mites leap** from up to 6.5 m away. A red circle shows where they land | Standing back is no longer safe |
| **They run after you** when you leave them behind, up to 1.7x as fast | A sprint buys you a moment, not the whole fight |
| **They aim where you are going:** beetles, Reed Snipers, Kettle Toads, guards and bosses | Run in a straight line and you get hit. Turn, and they miss |
| **One more may attack at once**, and all of them rest a quarter less | Fewer gaps |
| **A quarter more small enemies** in each wave | More to cut through |
| **Bullets are 1.2x as fast**, warnings a tenth shorter | The same margins as before, at the new speed |
| **Guards and bosses pause less than half as long** between attacks | You have to earn the gold moments |

Each has its own slider under **Enemies** in the Tab menu.

**Isometric correction.** At our camera angle, one metre up the screen covers half as many pixels as one metre sideways. Vertical movement will look slow even when it isn't. We test a 10 to 20% vertical boost to run and dash in Milestone 1 and keep whatever feels even.

### Jumping between islands

![Two of the islands, and the three rides between them](images/islands_and_rides.jpg)

There is no jump button. Movement itself carries you across, in two ways:

1. **Leap.** Dash over an edge and the dash becomes an arc of up to 9 m. You land with a burst that pushes small enemies back. Arenas made of several small islets are built around this. Land up to 42° beside your aim still counts: the dash turns towards it.
2. **Travel.** Clear an island, pick a card, and the ways on open at its edge. One is on foot, over [stepping stones](#a-level). The others are the rides below. Each has something to catch on the way.

**Nobody falls off.** Kit is too fast for that to be fair, and Windblown leaves it out too. A dash with nowhere to land slides along the edge, or stops there. If the ground goes away under you, on a crumbling stone or when Aurelion's platform breaks up, Kit springs to the nearest solid ground at once. On Aurelion's platform, still standing on a piece when it drops costs a heart, because you were warned. Enemies can still be knocked off, and that stays worth trying.

| Ride | How it starts | What you do on it | Takes |
|---|---|---|---|
| **Jump pad** | Step on it | You are fired 12 m up and spin over the gap. Steer to catch the line of gems, then land hard | 2 s |
| **Zipline** | Walk into the post | Two cables side by side, faster and faster, with Echo on the other one. Dash hops across to follow the gems, and you can shoot | 3 s |
| **Sky ray** | It circles past the edge. Dash onto its back when it comes close | You both walk about on a living thing as it flies. Fall off and you are put back on it. Step off when it reaches the far side | 8 s |

Next in line: a wind tunnel between two crystal rings, like the one in your Coral Canopy mockup.

Rules for every ride: nothing can hurt you, you always have something to do, the camera pulls right back so you see both islands, and the sky changes colour on the way. It is the breath between two fights, so none may be longer than about 10 seconds.

Kit is fast, so there is room: the islands you fight on are about 27 m across, and from the middle one dash never reaches the edge.

Leaps are forgiving: if you would land within 1.2 m of solid ground, the game pulls you onto it.

---

## 5. Combat feel

| Event | Response |
|---|---|
| Every shot | A big muzzle blast for 0.085 s, a flash of light on the floor, gun kick, 0.07 m camera nudge backwards, tiny pitch change in the sound |
| Bullet hits enemy | Pale blue flash for 0.05 s, a jolt away from the shot, sparks, a few drops of blood. **No freeze**, because rapid-fire guns would stutter |
| Crossfire | 0.04 s freeze, bright two-note chime, a cyan line joins the two impact points |
| A cut lands | Blood sprays the way the blade was going, and lands on the floor |
| Third cut, or a slam | 0.05 s freeze, a gold arc or glowing cracks, dust and stone thrown outwards |
| Enemy dies | By blade: it splits along the line of your cut, with glowing edges, and big ones blow up a moment later. By gun: it blows up. Gems fly out and home in on you |
| Last enemy in a fight | 0.35 s of slow motion and a gentle zoom |
| You get hit | 0.1 s freeze, nearby bullets are cleared, 1 s of safety, colour drains for a moment |
| Near miss | A bullet passing close makes a soft whoosh, so dodging feels good even when nothing connects |

**Limits that protect the feel**

- No freeze longer than 0.1 s, and never two within 0.25 s.
- Screen shake is a small directional push, capped at 0.25 m, with a slider down to zero.
- Player controls keep working during every freeze and slow-motion moment.
- From button press to visible reaction in 3 frames or fewer at 60 fps.

**Aim help.** Mouse aim is raw. On a gamepad, aim slows near a target and bends up to 8° toward it. Mouse aim is measured at gun height rather than floor height. In an isometric view, that mistake makes shots visibly miss.

### Blade and gun

Melee has to be more than a backup for when enemies get close. The blade and the guns feed each other:

> **Shoot to daze. Cut to charge. Shoot to blast.**

1. **Shoot to daze.** Take 40% of an enemy's health with guns and it is dazed for 1.5 s. Cuts do double damage to it.
2. **Cut to charge.** Every cut that lands charges one shot, up to six.
3. **Shoot to blast.** A charged shot does double damage and throws the enemy back.

While you cut, Echo keeps shooting whatever you are cutting. So a blade on one side and bullets on the other is a Crossfire too.

**The moves.** One button, and what you were doing decides the attack.

| Move | How | What happens |
|---|---|---|
| **Cut** | Tap Blade, up to three times | Two quick slashes, then an upward one that launches the enemy |
| **Air combo** | Keep pressing Blade after the launch | You follow it up: three cuts in the air, then one that drives it into the ground |
| **Dash slash** | Blade during a dash | One long cut through everything in your path |
| **Slam** | Hold Blade | Hop up and crash down where you aim, with a shockwave |
| **Meteor** | Blade while leaping between islands | The slam, much bigger. The longer the leap, the wider the crater |
| **Bullet cut** | Blade as a diamond bullet arrives | Sends it back. Round bullets still have to be dodged |

**The combos.** Nothing to memorise. Each one is two moves that naturally follow each other.

| Combo | Press | What happens |
|---|---|---|
| **Gun-cut** | Blade, Blade, Fire. A dash slash counts as the first Blade | A point-blank blast ends the slashes, throws the enemy, and slides you back to safety |
| **Juggle** | Blade x3, hold Fire | The launch puts it in the air, and your bullets keep it there |
| **Spike** | Juggle, Dash, Blade | You appear above it and smash it down into its friends |
| **Pinball** | Slam, Fire | The shockwave pops small enemies up, and charged shots knock them into each other |
| **Blade Dance** | Dash slash, Dash slash, Swap | In that style: Echo cuts everyone you marked, all at once |

| Setting | Start value | Why |
|---|---|---|
| First cut lands | 0.045 s after the press | Feels instant |
| Three cuts | 30, 30, 50 damage in under 0.5 s | Far more than a gun, because it is riskier |
| Reach | 2.2 m, in a 120° arc | Generous, so near misses still hit |
| Step in | A blink up to 5 m to the enemy you aim at | One press always connects, so a fight never stops to walk |
| Flow | A blade kill gives a dash back and a burst of speed | Killing is how you keep moving |
| Slam | 80 damage, 3 m wide | Clears a space around you |
| Meteor | 80 to 160 damage, 3 to 5 m wide | Rewards arriving in style |

**What it takes to feel good**

- A dash cancels any attack, at any moment.
- Cuts freeze only the enemy and the blade, for 0.05 s. The world freezes for the launch, the slam, and the last cut of a Blade Dance.
- Only small and standard enemies can be launched. Heavy ones must be dazed first.
- A launched enemy keeps its shadow on the floor under it. Without that, height is unreadable from this camera.
- Slash trails are big and bright, and follow the blade exactly. The hero is small on screen, so the slash has to carry the drama. They are never pink.

### Rules for effects

The first version of the arena looked cheesy. These rules came out of fixing that:

- **No words, stars, or comic panels over the action.** The hit has to sell itself.
- **Every effect follows something real:** the blade's path, the push of a hit, the ground breaking.
- **Fast in, slow out.** A slash is at full size on its first frame, then thins away.
- **Never cover a living enemy.** A hit tints it and jolts it, and blood flies away from it. Only kills and supers may fill the screen, and only for a moment.
- **Blood is dark red and never glows,** so it can't be mistaken for hot pink danger. A slider turns it down or off.
- **Impact frames are rare.** One flat two-colour frame, like a manga panel, at most once a second: big blade blasts, broken shields, and supers. A slider turns them off for people who are sensitive to flashes.
- **Cut first, then explode.** The silent beat between the slash and the blast is what makes it hit hard.
- **Colour has meaning.** Cyan is you, violet is Echo, gold is a finisher, pink is danger. A kill bursts in the colour of whoever made it.
- **No fire.** We tried it, realistic and cartoon, and it did not belong. Big moments are made of light, wind and crystal: flat colours, clean edges, spirals and blades.
- **The body leads.** Hips, chest, and arm swing before the blade does. Ears, tail, and scarf arrive last.

### Bullet language

One rule above all others: **hot pink with a white core means danger, everywhere, always.** Nothing else in a play area may use that pink.

I measured your mockups against it and found a problem to design around. A contrast of 1.0 means two colours have identical brightness.

| Floor | White core | Pink ring | Cyan player shot |
|---|---|---|---|
| Coral Canopy | 3.2 | **1.1** | 2.3 |
| Neon Monsoon | 8.3 | 2.4 | 6.1 |
| Sunforge | 3.6 | **1.0** | 2.6 |

On two of the three floors the pink ring vanishes for anyone who relies on brightness, which includes many colour-blind players. So every hostile bullet has **a white core, a pink ring, a white line, and a thin dark rim**, plus a small shadow on the floor. The white line was added for the red island in the arena, where pink alone got lost.

Shape carries meaning too:

- **Round:** dodge it.
- **Diamond:** you can shoot it down.
- **Floor circle:** leave before it fills. It darkens the ground first and has a white edge, so it shows on any floor.

Player shots can be any colour except pink or red.

---

## 6. The run

**A run is one night in the sky.** The sun has gone out. You start in late afternoon, cross the storm at night, and relight the dawn.

**The shape of a run: 3 levels, boss, 2 levels, boss, 1 level, final boss.** You come home between levels. Go down, and the run starts over. A winning run should take about 45 minutes.

| | Levels | Boss | What it asks of you |
|---|---|---|---|
| Act 1 | 1, 2, 3 | Tempest, the Skybreaker (section 10) | Learn to be on both sides at once |
| Act 2 | 4, 5 | Vesper, the Stormbell (section 10) | Everything from act 1, mixed and faster |
| Act 3 | 6 | Aurelion, the Prism Sovereign (section 10) | Everything at once |

**Harder means different, not only tougher.** Later levels send bigger and meaner mixes, and enemies learn new tricks: beetles fire wider fans, mites bite twice, shells come back for a second charge. New kinds of enemies also join as you go: two in level 1, one each in levels 2, 3 and 4, and two each in levels 5 and 6 (section 9). More health alone would only make fights longer.

### A level

![Stepping stones over the clouds](images/stepping_stones.jpg)

About four fights, then a guard or a boss (section 10). **The loop: fight, open the chest, pick a card, choose a way on.**

Levels are drawn new every time, by rules that keep the look of the mockups:

- **Different every run:** where the islands are, their shapes, cover and plants, the ways across, which rewards you are offered, and who is waiting.
- **A run can begin anywhere.** The four places come in a shuffled order, and you see all of them before one comes back.
- **Always the same:** the colours, plants, rocks and light of that world, so it still feels like one place.
- **Each island has a taste:** a swarm, gunners, heavies, or a mix.
- **Always fair:** every jump can be made, and the two ways out of an island are never the same kind.

**On foot** is the newest way across. Stones rise out of the clouds one after another and you dash from one to the next. Some crack and fall under you, some slide, and bigger ones hold enemies. Off to the side there is often a chest over a longer jump. You can't fall: when a stone drops away, you spring to the next solid ground.

**At the end of a level** the compass rises out of the ground. Stand on it and it throws you so high that the whole level shrinks away. The clouds close over you, and you come down at home.

**Fights** come in two or three waves, 40 to 70 seconds in total.

**Later:** special islands to break up the fights, such as a movement challenge, a shrine with a bargain, or the noodle stall from your Monsoon mockup.

### Home

![The home island](images/home_island.jpg)

A round island with a compass in the middle and four smaller ones on rope bridges, after your mockup. A visit should take under a minute.

| Place | Who | What for |
|---|---|---|
| **Workshop** | A rabbit mechanic | Upgrades you keep for good |
| **Glass garden** | A red panda in a white coat | More healing flasks, for good |
| **Market** | A badger with a very full pack | Things for this run only |
| **Balloon dock** | A blue bird in a flying cap | The practice ground |
| **Compass** | | Throws you up to the next level |

Coming home fills your hearts and your flasks.

### Hearts and healing

You start with **five hearts**. Three, as in the mockups, was too few: with three, test bots kept dying on level 1. **Hearts at the start** is a slider in the game (Tab), so it is easy to try another number.

You also start with **one flask**. It gives back two hearts, and fills up again only at home. A second and a third can be bought for good.

### Two kinds of money

| | **Gems** | **Light** |
|---|---|---|
| How much | Plenty, from every fight and chest | Rare, about 10 a level at first |
| Buys | Things for this run | Things you keep for good |
| When you go down | Gone | What you carry is gone. What you paid in is safe |

**Paying in part.** Anything sold for Light can be paid for a bit at a time. With 15 Light and a flask that costs 50, put in 15 and 35 are left to pay, on this run or any later one. Pay the rest, and it is yours on every run.

| For good | Light | For one run | Gems, rising each time |
|---|---|---|---|
| Start with a card | 40 | A card | 140 |
| Second flask | 50 | A gun, one of three | 100 |
| Four cards to choose from | 60 | A lesson: one more way for Echo to fight | 90 |
| Extra heart | 90 | Blade hits 20% harder | 90 |
| Third flask | 120 | Guns hit 20% harder | 90 |
| | | Run 8% faster | 70 |
| | | One more heart | 120 |

### What you keep

| Lost when you go down | Kept for good |
|---|---|
| Cards, supers, guns, what Echo has learnt, gems, anything from the market, Light you were carrying | Everything from the workshop and the garden, and every bit of Light you paid in |

---

## 7. Guns

You always carry two. Order matters: the first is Kit's, the second is Echo's. While Echo is not out, Kit fires both.

**In the arena now: all eight.**

| Gun | How it shoots | Good for |
|---|---|---|
| **Twin Sparks** (starter) | Quick, straight shots | Everything |
| **Thunderclap** | Six shots at once, up close, with a huge kick | Echo, who is always near somebody's back |
| **Longwing** | One heavy shot through everyone in a row, harder with each one it goes through | Lining enemies up |
| **Hummer** | Sprays faster and faster while you hold Fire | Kit |
| **Skipstone** | Shots bounce off walls, enemies and the island's edge | Crowds and small islands |
| **Lantern Lobber** | Throws lanterns that burst where they land | Echo, to hold a spot |
| **Threadneedle** | A beam. With Echo out, it runs between the two of you | Making you move, so the beam sweeps |
| **Boomerang Sun** | Cuts on the way out and on the way back. Catch it to hit harder | Swapping places to meet it |

There is no reloading. Guns differ in rhythm, range, and what they ask of your position. All of them do about the same damage per second, so a new gun is a new way to play, not a bigger number.

**Finding them.** A run starts with Twin Sparks in both hands. Level 1 always has an island with a gun, and most later levels do too. Tully sometimes sells one. Pick one of three, then choose **who takes it**: Kit, Echo, or nobody for 40 gems. Guns come home with you and are lost when you go down.

---

## 8. Builds

Everything you gain on a run is a **card**. A run opens with two choices: **how Echo will fight**, then your **super**. After that, each cleared island deals three cards and you keep one.

**How Echo fights** is one of three of the six styles in section 5. Beating Tempest teaches Echo another, and Tully sometimes sells a lesson. Once Echo knows more than one, you change between them at any moment, even in the middle of a fight.

**In the arena now: 45 cards.** Fifteen of them stand alone:

| Kind | Cards |
|---|---|
| **Supers** | **Twinstar** throws everyone outwards. **Cyclone** drags them into the middle. **Crystalfall** freezes them. Hold two or three and they go off one after the other |
| **Super upgrades** | Echo throws a second Twinstar. Cyclone chases enemies. Crystals blow up at the end |
| **Echo** | Stays twice as long. Leaves with a blast |
| **Dash** | A third dash. A dash leaves a line of light that cuts |
| **Blade and slam** | The third cut flies off. Every slam hits twice |
| **Guns and body** | Shots skip to a second enemy. One more heart. The gold bar fills twice as fast |

### Families

The other 30 build on each other. There are six families of four cards, and **every further card of a family makes the whole family stronger**. Each family has a card for your super.

| Family | Its cards | Every further card |
|---|---|---|
| **Volt**, lightning | **Live wire**: hits build up, then lightning jumps to someone else. **Lightning rod**: it strikes around Echo. **Static**: dash past enemies to charge them, cut one and all go off. **Thunderhead**: after your super it keeps falling | Lightning jumps once more |
| **Tide**, water | **Soaker**: shots soak, and soaked enemies are slow and slide far. **Riptide**: when Echo leaves, a wave drags everyone in. **Wake**: your dash washes bullets away. **Flood**: your super sweeps everyone to the edge | Soaked enemies get slower |
| **Bloom**, flowers | **Seeds**: keep shooting someone and a flower bursts on them. **Flowerpot**: Echo leaves a flower that shoots. **Petals**: dash through bullets, eight petals are a heart. **Garden**: a heart grows where your super lands | Flowers burst wider |
| **Nova**, blasts | **Chain reaction**: whoever you shoot down bursts and can set off the next. **Bound**: Echo ties enemies together, and hurt spreads along the tie. **Billiards**: dash into one to knock it into its friends. **Perpetual**: everyone your super takes down fills the gold bar | Bursts reach further |
| **Swift**, speed | **Run and gun**: guns speed up while you run. **Slingshot**: dash through Echo to fly further and hit twice as hard. **Charged heels**: every dash loads two gold shots. **Overdrive**: after your super, everyone but you is slow | You run faster |
| **Twin**, more Echo | **Stereo**: Echo fires your gun as well. **Stand-in**: enemies go for Echo. **Second twin**: dash again, and the first Echo stays and shoots. **Full cast**: your super calls four more twins | Echo stays longer |

### Fusions

Hold a card of two neighbouring families, and a **fusion** of the two can turn up. It counts for both.

| Fusion | Families | What it does |
|---|---|---|
| **Conductor** | Volt + Tide | Lightning on a soaked enemy hits every soaked enemy |
| **Spring rain** | Tide + Bloom | Soaked enemies leave a flower that bursts and soaks the next ones |
| **Bouquet** | Bloom + Twin | Your flowers shoot Echo's gun |
| **Blur** | Twin + Swift | A twin runs every dash again and cuts who is in the way |
| **Comet** | Swift + Nova | The second dash in a row lands like a slam |
| **Overload** | Nova + Volt | Everyone you take down throws lightning at two others |

**How the deck helps you build.** Ways on say which family waits there. A family you have begun turns up more often. When a fusion is possible, about every second deal has one. The card itself shows how many of that family you will have.

**Rules for cards**

- Each one must change what you *do*, not only a number.
- You should be able to describe your build in one sentence by the end of level 1.
- Every family needs one card that makes people laugh the first time they see it.
- What a card does by itself (lightning, petals, ties) never sets off another card of the same kind, so nothing runs away.
- Family colours never use hot pink. That stays the colour of danger.

### Closing the game in the middle of a run

A run is saved all the time. Come back tomorrow, press Continue, and you fall through the clouds to where you were, with the same cards, guns, gems and hearts, on the same islands.

- **In a fight, you start that fight again**, with the hearts and flasks you had left. So closing the game never saves you from anything.
- **You are offered the same cards again**, and the market has the same goods. So it never gets you a better deal either.
- **Going down still ends the run**, and closing the game the moment before does not bring it back.

### Save slots

![The three save slots](images/save_slots.jpg)

There are three games side by side. A brother, a friend, or a fresh start: none of them touches the others.

- **Each slot has its own** Light, upgrades, runs, wins and waiting run. An empty one begins from nothing, with the short lesson.
- **The settings are shared**: sound, screen and keys are the same in every slot.
- **You see what you are choosing.** The picture is the place where that game waits for you. Below it are the level, the number of runs, the furthest level, the Light you carry and the upgrades you own.
- **Deleting asks first**, and says exactly what goes. The answer that keeps everything stands on top.
- **A deleted game stays deleted.** The browser version is saved in two places, and an older copy cannot bring the game back. The other way round, nothing you have really played is ever lost because one of the two was behind.
- **A save from before there were slots** is slot 1, with everything in it.

### Between runs

- **What you can buy for good** is in [section 6](#home).
- **Unlock variety next**: new guns and cards should join the pool, so there is always something to save for.
- **Raw power stays small**: permanent upgrades should help you last longer and choose better, not win for you.
- **Home** should visibly grow as you rescue people from the storm.
- **Storm Levels** add difficulty in layers for experts.

---

## 9. Enemies

Each enemy teaches one thing. A fight becomes interesting when two lessons conflict.

**In the arena now: twelve kinds.** Mites, Bristle Beetles and Shellbacks from the start, and nine that join later:

| Enemy | You meet it in | What it does | How you turn it around |
|---|---|---|---|
| **Pop Spore** | Level 1 | Drifts in, swells up and bursts | Cut it and it flies into its friends |
| **Burrower** | Level 1 | Digs under the ground, then erupts where you stand | Keep moving, or slam to dig it out dazed |
| **Reed Sniper** | Level 2 | A long line that follows you, then one fast shot | Cut the shot back at it |
| **Bell Monk** | Level 3 | Ties a thread to a friend, who can't be hurt | Dash through the thread. Slams, supers and a Crossfire break it too |
| **Kettle Toad** | Level 3 | Hops about at a distance and lobs bombs where you are going. A circle shows where each one lands and how long you have | Cut the bomb, and it flies back in the toad's face. Three bombs, and it has to sit and refill. Beat it, and the rest roll out among its friends |
| **Paper Kite** | Level 4 | Circles above, then swoops along a marked lane | Shoot it down, or spike it into its friends |
| **Lantern Jelly** | Level 5 | Two chains of bullets curve round and meet where you stand. Each is led by a diamond | Cut the diamond, and the whole chain turns round and flies home |
| **Cog Hound** | Level 5 | Always two. They circle to opposite sides of you and leap together | Dash out late, and they crash into each other |
| **Prism Eye** | Level 6 | Holds a beam that turns after you | Run ahead of it, so it cuts through its friends, or dash through. Rocks stop it |

![The first five, and a fight in level 4 with several at once](images/new_enemies.jpg)

![Lantern Jelly, Cog Hounds, Kettle Toad and Prism Eye](images/late_enemies.jpg)

![The Kettle Toad throws, the bomb is cut and flies back, it bursts in the toad's face, and later on three come in a row](images/kettle_toad.jpg)

**The Kettle Toad's bombs** are the first thing in the game that belongs to whoever touches it last:

- Stand in the circle when one bursts and you lose a heart. Its friends get hurt too.
- Cut it, dash through it with the blade, or let a slam set it off, and it is yours. It turns cyan and hurts only them.
- Shoot it four times and it goes off early, also for you.
- One of yours sets off every bomb near it, all along the row.
- From level 4 on the toad throws three in a row across your path. From level 5 on some of them bounce once more, toward you.
- There are never so many in the air that you have nowhere to stand.

**Three of them are rehearsals.** Tempest, Vesper and Aurelion all mark circles on the floor, and the Kettle Toad teaches you to leave one in time. Vesper sends curved streams of bullets, and the Lantern Jelly teaches you to read a curve. Aurelion sweeps the floor with light, and the Prism Eye teaches you to run ahead of it. When you reach the boss, you already know what to do.

The first time you meet one, its name and a short hint appear at the top. It always comes in the second wave, so there is room to look at it. From then on it can turn up anywhere.

**Two rules for every new enemy.** You must be able to name it from its outline alone, and its best answer must be a move you already have, never only more shooting. All of them get the same [art style](ART_PIPELINE.md#the-style-brush-and-ink), brush and ink. It never hides the signs: amber means calm, hot pink means it is about to strike, ice blue means dazed.

The tables below are the full plan for each world.

### Coral Canopy

| Enemy | Attack | What it teaches |
|---|---|---|
| **Bristle Beetle** (in your mockup) | Stops, glows, fires a fan of 4 | Dash through the gaps |
| **Shellback** | Shield in front, slow charge | Its back is open: use Echo |
| **Pop Spore** | Drifts in and bursts | Shoot it near its friends |
| **Reed Sniper** | Thin aim line, then one fast shot | Break line of sight |
| **Burrower** | Ring on the floor, then erupts | Keep moving |

### Neon Monsoon

| Enemy | Attack | What it teaches |
|---|---|---|
| **Lantern Jelly** (in your mockup, built) | Curving chains of bullets | Read the curve, not the bullet |
| **Puddle Eel** | Electrifies wet ground | Watch the floor |
| **Paper Kite** | Swoops across the arena | Lead your shots |
| **Bell Monk** | Shields allies until its bell breaks | Choose targets |
| **Mirror Carp** | Copies your last dash | Think before dashing |

### Sunforge

| Enemy | Attack | What it teaches |
|---|---|---|
| **Cog Hound** (built) | Bites in pairs from both sides | They crossfire *you* |
| **Kettle Toad** (built, and it comes earlier) | Lobs bombs in a high arc | Leave the spot you stand on, or send it back |
| **Prism Eye** (built) | A beam that turns after you | Lead it across its friends |
| **Mirror Post** | Bends beams around the arena | Turn it and use it yourself |
| **Solar Drone** | Slow, dense rings | Find the gap early |
| **Foundry Golem** | Heavy armour, floor slams | Crossfire cracks armour |

**Fairness**

- Every attack has a warning you can see and hear: at least 0.4 s for bullets, 0.7 s for floor attacks.
- No more than three enemies attack at the same instant. The rest reposition.
- Enemies off-screen never fire.
- Normal bullets travel at about 6 m/s, slower than you run. Snipers are the exception and always show a line first.

### Starting damage maths

A full set of guns does about 100 damage per second alone, 120 with Echo out, and up to 180 while landing Crossfires.

The blade does about 145 up close. Mixing is best: against a beetle, guns alone take 1.8 s, while shooting until it is dazed and then dashing in to cut takes about 1.2 s.

| Target | Health | Time to kill, guns alone |
|---|---|---|
| Small | 60 | 0.6 s |
| Standard (beetle) | 180 | 1.8 s |
| Heavy | 500 | 5 s |
| Elite | 1,400 | 14 s |
| Aurelion, the final boss | 19,500 | About 2 minutes, with armour to break first (section 10) |

---

## 10. Guards and bosses

### The guards *(built, at the end of levels 1, 2 and 4)*

![Bramble twice, Kasa and Tatsu](images/guards.jpg)

Each level ends with somebody worth remembering. Guards are smaller than bosses, and the bot beats them in 25 to 50 seconds. Each belongs to its place, and each teaches the rule every boss keeps: **gold means hit me now.**

| Guard | Who | Attacks | How you beat it |
|---|---|---|---|
| **Bramble, the Walking Island**, level 1 | A giant tortoise with grass and a red tree on its back | A stomp with a ring you dash over, rings of petals from its tree, and a spin that bounces off the edges of the island | Get a rock between you. It hits the rock, lands on its back, and shows a golden belly |
| **Kasa, the Wandering Blade**, level 2 | A tall swordsman under a huge lacquer hat | A dash along a marked line, flying crescents led by diamonds you can cut, and a cut from above | He turns shots away, but can only look one way, so Echo gets him from behind. When his blade glints gold, strike back: the blades clash and his guard breaks |
| **Tatsu, the Dragon Kite**, level 4 | A long paper dragon on a string | It swoops down a marked stripe, coils round you in a shrinking ring, and rains spirals of paper from high up | When the string glows gold, dash or cut through it. The dragon falls out of the sky |

Below half health each one gets angry. Bramble does everything twice, Kasa cuts three times in a row, and the last lanterns of Tatsu break off and fly on as Paper Kites. More of the band joins in too.

Beating one gives you more Light than a chest on the way, though less than a boss does.

### First boss: Tempest, the Skybreaker *(built, playable at the end of level 3)*

![Tempest, enraged](images/tempest.jpg)

A dragon made of machine parts, the size of a house, on the round stone court where it was once chained: a bed of bronze ribs, half of them bent open, and torn chains all round. It drops out of the sky and roars at you. Teal and coral armour, long horns, two storm cannons on its back, and a crystal core in its chest behind closed shutters.

**The one rule:** its armour lets almost nothing through. After every big attack the shutters open and the core blazes gold. **Gold means hit me now.** Stay alive, then run in.

| Attack | You see | You do | Then |
|---|---|---|---|
| **Claw slam** | A claw goes up, a circle fills | Get out of the circle, then dash as the ring reaches you: the dash becomes a leap over it | The claw is stuck in the floor and soft for 2.5 seconds, and the core is open |
| **Storm cannons** | Both mouths glow pink | Go through the gap in the stream. One cannon sweeps at a time, and the second one turns to follow Echo, so a dash can pull its fire away | It is out of breath, core open |
| **Pounce** *(from 78% health)* | It leaps out of sight, and a big circle follows you | Leave the circle at the last moment | Both claws stuck, core open |
| **Tail** | It winds up behind | Only comes if you stand at its back | Nothing: it is there to send you round to the front |

**From both sides.** Five Crossfire hits on the open core, counted by lights round its rim, and the whole beast falls over for almost four seconds. Everything is soft then. It is the trick you have learned for three levels, and here it wins the fight.

**Enraged, below half health.** Its armour bursts off. Six ice-blue crystals circle it with pink lightning between them, and two gaps. Dash through a gap, or smash a crystal: the gap gets wider and the pieces fly into the beast. Smash all six and it falls over. After a while it calls new ones. Both cannons now fire at once, crossing, and its slams come in threes.

**Colours:** pink is only ever danger. The core is gold, not pink, because gold already means "now" for finishers. The crystals are pale ice, so nobody takes them for Kit's own cyan.

**Size:** 12,000 health on level 3. The bot needs about 75 seconds with no cards, and 40 to 70 with a normal hand of cards. A person, who aims worse and looks around more, will need longer. When the beast is between you and the camera, a ring shows where you are.

**Kept for later:** the biggest slams breaking pieces off the edge of the court, if the fight turns out to need more.

### Second boss: Vesper, the Stormbell *(your design, built, playable at the end of level 5)*

![Vesper on its court](images/vesper.jpg)

A giant sky-jellyfish carrying a living thundercloud inside its glass shell, built after [your mockup](images/vesper_mockup.webp). The cloud has one great golden eye that follows you. Crystal spires stand on the bell, a skirt of coral petals hangs under it, and six long arms, cyan and pink, end in crystal stingers. It has a court of its own: dark wet slate with puddles, an old observatory, ropes with small bells, lanterns and coral banners, high over violet clouds. Behind it stands a bell tower with a hole in it, and the hole has exactly its shape. It sinks out of the sky while a bell tolls.

**The one rule:** the golden heart under the eye comes out after each slam, and the whole bell sinks until you can reach it. It is the rule Tempest taught: **gold means hit me now.** The rest of the time it hangs over your head, so you can run right under it, and your shots bend up towards it.

| Attack | You see | You do | Then |
|---|---|---|---|
| **Stinger slams** | Three arms go up one after another, and circles show where they will strike. One always goes for Echo | Get out of the circles, or leave Echo where an arm should land | The stingers are stuck and the heart is out for about 3 seconds. Cut one off, and it stays out longer |
| **Lightning mines** | Four mines circle the court in pairs, with a wall of lightning between each pair. They stay while it does other things | Go through the gaps, or break a mine and its wall is gone | The lightning of a broken mine strikes Vesper. Break them all and the bell rings |
| **Spiral volleys** | Curved streams of bullets wind outwards, and half-way they turn round | Keep moving with the curve | |

**Ring the bell.** Five Crossfire hits on the open heart, counted by the spires turning gold one by one. The bell tolls, every mine goes up, and Vesper hangs there dazed for almost four seconds.

**At half health** cracks run over the glass, it bursts, and the storm is free. The cloud swells up, the spires circle over it, and it roams the whole court. Its heart now hangs in the open all the time. But lightning keeps striking the floor: one bolt where you are going, the next into a puddle. Slams come with five arms, mines come in sixes, and a second spiral turns against the first.

**Colours:** pink and red are only ever danger. Its own harmless lightning is violet, and its arms wear the cyan and pink of your mockup but with crystal tips, so they never look like a warning.

**Size:** 21,000 health. The bot needs 65 to 80 seconds with the cards you usually have by level 5, a little longer than for Tempest on level 3, and is hit 3 to 6 times. With almost no cards it is a long fight.

**After it,** Echo learns another way to fight, as after Tempest.

### Final boss: Aurelion, the Prism Sovereign *(your design, built, playable at the end of level 6)*

![Aurelion over his throne](images/aurelion.jpg)

The ancient ruler who pulls the floating islands into the storm, built after [your mockup](images/aurelion_mockup.webp). White and gold armour floats round a body of dark crystal, a crown of seven coloured crystals hangs over his horned helmet, and a prism glows in his chest. He is so big that he does not stand on the platform at all: he pulls himself up over the far edge, one enormous hand at a time. Behind him stands his own throne, empty and broken, and over it turns the storm that is eating the sky. It pulls in pieces of every place you have walked through.

**The one rule:** break the armour, then hit the core. Shots at his body do very little. Three things wear the armour down, and you can watch its six plates crack and fly off:

- **his hands,** while they are stuck in the floor
- **his crown:** break a crystal, and its shard flies into him and takes a whole plate off
- anything else you hit him with, slowly

| Attack | You see | You do | Then |
|---|---|---|---|
| **Sovereign's Grasp: slam** | A hand goes up and a circle fills where you stand | Get out of the circle | The hand is stuck, and soft |
| **Sovereign's Grasp: sweep** | A long lane lights up right across the platform | Leave the lane, or dash through as the hand comes | It comes to rest at the edge, still in reach |
| **Crown Barrage** | The seven crystals leave the crown, circle over the floor and fire turning patterns | Move with the pattern, and break crystals on the way | One plate off for every crystal broken |
| **Palm beam** *(my addition, from the second phase)* | A strip on the floor lights up in front of his open palm | Step off the strip | |

**Prism Break.** When the last plate goes, everything stops for a moment, his armour bursts, and he sinks onto the edge with his core wide open. The core takes about nine times what his body takes. Five Crossfire hits on it keep it open longer. Then the plates fly back, and it starts again.

**Three phases**

1. **The Sovereign (100 to 66%).** One attack at a time.
2. **The storm answers (66 to 33%).** Both hands sweep at once with one safe strip between them, slams come three in a row, the crystals fly in two rings, and the palm beam joins in.
3. **The platform breaks (33 to 0%).** It splits into seven drifting sections, and you dash across the gaps. His core has become a miniature sun, and nothing covers it any more. Seven Crossfire hits put it out for a moment. Three things are new here, all my additions: rings of light with one way through, slow turning rays, and single sections that glow, get struck and fall out of the sky. A section comes back after a few seconds, never more than two are gone, and the one in the middle always holds.

**The ending.** He breaks apart into light, the storm lets go of the sky, a morning sun stands where it was, right behind the round window of his empty throne. The sections drift back together, and the stolen islands sink slowly back down. Then there is a chest of Light, and the pad home.

**Colours:** the rule from your mockups holds even for him. Pink and red are only ever danger. His sun is golden light without any flames, and gold still means "hit me now".

**Size:** 19,500 health, plus armour. The bot needs 110 to 145 seconds with the cards you usually have by level 6, and about 150 with none, which is roughly two Prism Breaks per phase. It is hit 3 to 11 times.

He takes the place of the Sunkeeper, my earlier idea for the final boss.

---

## 11. World and story

**Kit** is a fennec courier with too much luggage. **Echo**, Kit's twin, was lost when Aurelion, the Prism Sovereign, began to pull the islands into his storm. Now, when Kit moves fast enough, Echo flickers back for a moment and a half. *(Both names are placeholders.)*

Story comes in small pieces: a line from Echo mid-fight, gossip at the noodle stall, a new face at home. Nothing stops the action.

**A twist worth keeping in reserve:** your first win swaps them. Echo comes back, Kit is the one who fades, and you play on as Echo with a different dash and the night running backwards. It pays off the title and gives people a reason to keep going.

### The music *(built: a finished track for every place, guard and boss)*

**When Echo appears, the music gets an echo too:** its melody plays again a moment later, left and right in turn. When Echo fades, so does the echo. You hear the hook of the game, not only see it.

| Where | How it sounds |
|---|---|
| Home | Slow and warm: plucked strings, soft chords, a light beat and a flute |
| Amber Meadow | Fast, bright electronic music. Between fights you hear its chords and melody over wind and birds. The drums and the bass come in when a fight starts |
| Crimson Ruins | Fast, with big Japanese drums, plucked strings and a bold flute melody |
| Runestone Court | A bit slower: a bouncing bass, crystal bells and a mysterious melody |
| Lantern Wharf | Fast but gentle: a winter night with a music box and warm chords |
| The three guards | One piece they share: fast, with heavy drums and a driving bass |
| Tempest, Vesper, Aurelion | One piece each, as big as the fight. The melody opens up when they get angry |
| Winning and losing | A short ending for each |

It sounds far away while the game is paused or you pick a card, sinks when you dodge at the last moment or get hurt, and makes room for the biggest blows. Music has its own volume.

**An idea for later:** one tune of Kit's own that runs through every piece, with only five notes, so that Echo can sing it two or three beats behind. The finished tracks each have a melody of their own.

**Every place also sounds like itself under the music:** wind and birds, water, rain, distant bells. It is loudest when nothing else is going on.

A composer can replace any piece and keep the layers.

### The sounds *(built)*

The first version had one burst of static for every bullet that hit. You hated it, and it could play thirty times a second. The rules now:

- **What you hear all the time is short, round and soft.** Shots and hits have no hiss, no ringing and no metal in them.
- **Every sound has weight and a shape:** something sharp to start it, a body, a tail. There are several takes of each, so nothing repeats itself exactly.
- **Loud things are rare.** An ordinary hit is about 20 dB below the super. Small enemies pop, big ones break.
- **Quiet makes loud.** Just before a super lands, everything else sinks away.
- **You always hear danger.** Warnings and your own pain push the rest aside.
- **You can hear where things are:** left, right, near and far.

The first fight came first, and the rest follows its rules:

- **Places:** you hear grass, stone or planks under Kit's feet.
- **Guns:** every gun has a voice of its own. The shotgun booms, the rifle cracks, the beam hums for as long as you hold it.
- **Guards and bosses:** each has a voice nobody else has. You hear it when they arrive, when they get angry and when they fall. The great bells belong to Vesper and Aurelion, the thunder to Vesper alone.

### The islands are alive

Wind crosses every island in gusts you can follow with your eyes. Plants lean away as you run past, and hardest when you dash. Birds scatter, fallen leaves whirl up, and a kill sends a ring through the grass. When a big hit freezes time, the wind freezes with it.

None of it may hide a bullet, so the busy parts stay at the rim. How it's done is in [ART_PIPELINE.md](ART_PIPELINE.md#a-living-island).

---

## 12. Plan

Each milestone ends with a test. We don't move on until it passes.

### Milestone 0: Prove the look. *Done, first pass*

Two Coral Canopy scenes in Godot: one all 3D, one painted. The painted one matches the mockup's environment, so that is the direction. [ART_PIPELINE.md](ART_PIPELINE.md) lists what is still open.

### Milestone 1: Prove the feel. *Built, waiting for players*

Simple shapes, finished motion: [`prototypes/arena`](../prototypes/arena/README.md). It has running, dashing, leaping, Echo, eight guns, the blade, every combo in section 5, all six fighting styles, three supers, 45 cards with six fusions, Twin Strike, twelve kinds of enemies, three guards, three bosses, music for every place and boss, a practice ground, and live sliders for the numbers in sections 4 and 5. **It now has a whole run too:** levels drawn new each time in four looks, stepping stones and three rides, chests, the giant pad, the home island with its shops, healing flasks, both kinds of money, and saving.

[Watch the clip](images/arena_clip.mp4), with sound. A bot plays it. It shows the pace, not how it feels in your hands.

**What building it changed:**
- The slam also pops standard enemies, only lower than small ones, so it always has a visible result.
- The super replaced the bomb. It clears bullets too, and it is a much bigger moment.
- A third, small enemy was added, because slams and Pinball need a crowd.
- The first version looked cheesy in places and had dead time between moves. The hero, animation, effects, camera, sounds, and pacing were rebuilt, and section 5 now has rules for effects.
- One press of Blade now carries you to an enemy up to 5 m away, and a blade kill gives back a dash. Fights no longer stop to walk.
- Tag Team became Relay. Kicking an enemy back and forth read as volleyball, so you now take turns cutting through it.

- Echo used to stand still. Now Echo picks a target and fights, differently in each style.
- Blood, explosions, big muzzle blasts, and impact frames were added after the first round of play notes.
- Fire came out after the second round. Every blast, kill and flash was redrawn.
- The three supers were meant to be cut down to one. All three stay, as cards you find on a run.
- The grey floor became floating islands, built from your two newer mockups: rock, grass, crystals, waterfalls and sky are real lit 3D made in code.
- One flight between islands became a choice of three rides, and then of stepping stones too.
- The endless string of islands became a run with levels and a home to come back to.
- Fighting styles moved from the number keys into the run: you choose one, and earn more.
- 15 cards became 45, in families that build on each other.
- Three kinds of enemies became eight, and then twelve. Each new one is beaten by a move you already have, and the last four get you ready for the last two bosses.
- The levels got a second pass after you compared them with Windblown: a real carpet of grass, big shadows sweeping over it, light at the twins' feet, painted rock, and cliffs and trees in the haze below.
- The first boss was going to be a stag with a shadow of its own. You wanted something large, so it became Tempest.
- The second boss had no design at all until you sent Vesper, the Stormbell. It was built from your mockup, court and all.
- Levels 1, 2 and 4 used to end with a huge version of a normal enemy. They got guards of their own: Bramble, Kasa and Tatsu.
- The game was silent apart from its sound effects. Now it has music that knows where you are, whether you fight, and whether Echo is there.
- The final boss was going to be the Sunkeeper, a guardian that drank the sun. You sent Aurelion, the Prism Sovereign, and he is much better: he is the reason for the storm, so beating him is the end of the story and not only of the run.

- You asked for a look that can stand next to Windblown, so there is now a [test island](ART_PIPELINE.md#the-test-island): sculpted ruins, a fallen guardian, water and wind. You liked it, so [Runestone Court](ART_PIPELINE.md#runestone-court-rebuilt) got the same treatment as a sample, and then [the other three places](ART_PIPELINE.md#the-other-three-places-rebuilt) did.
- The sounds of the first fight were made from simple tones. Now every sound in the game is a real one with several takes, and every place, guard and boss has a finished track.
- The game had no beginning. It now has a [start screen, options](#the-start-screen-the-pause-and-the-options) and [a lesson](#the-first-few-minutes), it keeps [a run you leave](#closing-the-game-in-the-middle-of-a-run), and there is [a version to download](../prototypes/arena/README.md#versions-to-download) for Windows, Mac and Linux. So it can be handed to people now.
- The enemies were good, but they looked made in code. You picked **brush and ink** out of five styles: a heavy, torn ink line, brush strokes you can see, and shadows of ink. All twelve enemies are drawn that way now. The hero comes later. [How it works, and what comes next](ART_PIPELINE.md#the-style-brush-and-ink).

**What stands in for something better:** the hero, Echo, home, and the bodies of the guards and bosses. They have not had the last art pass yet. The [boss arenas](ART_PIPELINE.md#the-boss-arenas-rebuilt) have.

**Still to decide by playing:** which styles to keep. Six was right for trying, and probably too many to finish.

**Pass when** (none of this has been tested with people yet):
- Five people who have never seen it play for ten minutes, and at least four ask for another go.
- They dash *toward* enemies without being told to.
- They can say where Echo is when you pause the game and ask.
- They mix gun and blade in the same fight without being told to.

**If it fails,** change the hook here, while it costs nothing.

### Milestone 2: One beautiful minute

One Coral Canopy island at final quality: finished hero and animation, two enemies, sound, HUD.

**Pass when** a 15-second clip shown with no explanation makes people ask what the game is.

### Milestone 3: Vertical slice

All of Coral Canopy: 6 islands, 5 enemies, 4 guns, 27 cards, 3 fusions, a mini-boss, all three rides, the home island.

**Pass when** strangers finish a run and start another without being asked. This is also the demo.

### Milestone 4: The full night

Neon Monsoon, Sunforge, Aurelion at final quality, the remaining guns and cards, story, Storm Levels.

### Milestone 5: Finish

Balance, performance on Steam Deck, accessibility, and a lot of small fixes. This is where "AAA feel" is really won.

### Biggest risks

| Risk | What we do |
|---|---|
| Two bodies are confusing | Milestone 1 tests exactly this, with a simpler fallback ready |
| The art takes too long | Paint a kit of about 40 reusable pieces per biome, and finish one before starting the next |
| People say "it's just Windblown" | Melee makes this more likely. Lead every trailer with gun and blade combos and Echo, not dashing |
| Players use only the gun, or only the blade | The daze and charge loop makes mixing fastest. Milestone 1 checks it |
| Pretty but unreadable | Bullet contrast is checked on every floor before a biome is approved |
| Scope grows | Anything new has to replace something on this list |

**On Windblown.** Its full release is set for [March 4, 2027](https://store.steampowered.com/app/1911610/Windblown/), so players will compare the two. Learn from its clarity and pace, and differ on guns, Echo, and tone. Its developers have also said that a co-op penalty they shipped was ["a bit too punishing"](https://www.pcgamesn.com/windblown/too-extreme), a useful warning about harsh failure states.

---

## 13. Open decisions

These are yours. My suggestion comes first.

1. **Is Echo the hook?** I'd say yes, and let Milestone 1 prove it. Everything else here can survive changing it, but the name and the builds would shift.
2. **Solo or co-op?** Solo first. Then local two-player where player two *is* Echo, which fits the title perfectly. Online play is a major cost at every stage, so it should be a deliberate choice made after the slice.
3. **How hard?** Five hearts and one flask, with a gentle first level and Storm Levels for experts.
4. **Which three looks?** Four now run in the arena as real, lit 3D: Amber Meadow and Crimson Ruins from your mockups, Runestone Court and Lantern Wharf from your Windblown screenshots ([side by side](ART_PIPELINE.md#the-four-places)). The plan pays for three finished biomes. I'd take the meadow, the court and the wharf, because they differ the most: bright day, purple stone, and lanterns in the snow. The ruins would stay as the place where Tempest waits.
5. **What pays for melee and styles?** Each needs its own animation and balancing. I'd cut to about six guns and add two more blades later: a hammer built for slams, and a fast pair of daggers.
6. **Names.** TWINS, Kit, and Echo are placeholders. The title needs a trademark and store search before anything goes public.

### Idea pool

Not in the plan. Parked here so they aren't lost.

- A cat captain who ferries you to secret islands
- Weather that changes a whole run: high wind lengthens leaps, thunder strikes tall things
- Photo mode with manga panel frames
- A daily run where everyone gets the same islands
- Scarves as the main cosmetic, since the scarf is always on screen
- A rival pair of twins who hunt you mid-run

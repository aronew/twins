# Art pipeline: how we get the mockup look

**Can the game look exactly like the mockups? The environments can. The characters can get very close.**

The camera never turns, so the player only ever sees each rock, tree, and wall from one side. That means we can put real painted art on them instead of asking shaders to imitate paint.

![Mockup above, Godot below](images/mockup_vs_paint_test.webp)

*Top: your mockup. Bottom: a live Godot scene. The background is your own painting projected onto simple geometry. The fennec, beetles, bullets, shadows, and effects are live 3D. Watch the [7-second clip](images/alive_test_clip.mp4) to see the island move.*

---

## 1. The approach

**Paint the world. Model the characters.**

| Layer | How it's made | Why |
|---|---|---|
| **Environment** | Simple 3D shapes, painted over from the game camera, with the paint projected back on | Looks exactly as painted, because it *is* the painting |
| **Characters** | Full 3D with flat shading and ink outlines | They turn, aim, and animate in every direction |
| **Motion** | The painting is cut into pieces, and each piece moves by itself | Makes the island feel alive. See [section 5](#a-living-island) |
| **Light and shadow** | Live. Characters cast shadows on the paint, and gunfire lights it up | Glues the two halves together |

This is a proven method. [Disco Elysium](https://discoelysium.com/devblog/2016/08/18/tiling-of-the-world) paints over 3D renders and projects them back from the camera, and so does [Lunarium](https://80.lv/articles/how-lunarium-blends-hand-painted-2d-art-with-3d-environments), a Hades-inspired action game.

**I tried full 3D first,** with shaders imitating paint everywhere. It got the colours and mood right but still looked like a 3D game copying a painting:

![The all-3D version](images/look_test_coral_canopy.webp)

**Why characters stay 3D.** One hero drawn in 8 directions, with 14 animations of 8 frames each, is about 900 drawings, and again for every outfit. A 3D hero needs 14 animations and gets Echo's ghost for free.

| Tool | Used for |
|---|---|
| **Blender** | Rough shapes for the world, full models and animation for characters |
| **Krita** | Painting the environment, effect frames, portraits, icons |
| **Godot** | Projecting the paint, live shadows and light, wind, water, glow |

### What the tests prove, and what they don't

**Proven:**

- **The match.** Across the two thirds of the frame with no characters or HUD, the still version differs from the mockup by 8 out of 255 on average. The moving version differs by 15, because its leaves, water, and light are never in exactly the painted place.
- **A moving camera.** The camera zooms in and follows the hero, and the ruins, floor, and far islands slide past each other like real objects.
- **Living surroundings.** Wind, water, birds, leaves, and plants that react to the hero.

**Not proven yet:**

- **Reuse.** This background is one finished picture. We can't paint a whole new picture for each of 36 islands. The plan is a **painted kit** of about 40 pieces per biome (arches, walls, crystals, bushes, ground patches), arranged into many islands. Since the camera never turns, each piece only needs painting from one side.
- **A long camera move.** The test moves about a sixth of a screen. Further than that, it would run out of painting.
- **Frame rate.** The machine I rendered on has no graphics card.

---

## 2. The camera

You were right that the mockups are isometric. I measured the four floor circles in the mockup with the sun-faced boss: their proportions give camera angles of 28° to 34°, averaging 31°. The classic "2:1" isometric angle is 30°.

The far circles are also smaller than the near ones. A strict isometric camera has no perspective at all, so the mockups are really **isometric through a long lens**. That's the version we want, because it lets distant islands shrink into the clouds.

| Setting | Value |
|---|---|
| Pitch | 30° |
| Field of view | 31°, about what Windblown uses. It began at 15°, a very long lens. The wider one gives much more depth, and Kit is just as big on screen |
| Rotation | Fixed, never turns |
| World grid | Turned 45° to the camera |
| Hero height on screen | About 14%, as in the Coral Canopy mockup |

**The 45° rule matters most.** Walls, gates, bridges, and stairs run along the screen's diagonals. My first test had the right materials but faced the ruins straight on, and it didn't look like your game. Changing only the camera and layout fixed that.

*The look test is still zoomed in: its hero fills about 21% of the screen. The real game should pull back to 14%.*

**Tall objects near the camera** will hide the player. Keep them on the far sides of the island, and cut a soft hole in anything that does overlap. Godot's stencil buffer supports this.

---

## 3. What creates the look

In order of how much each one matters. Numbers 1 to 5 now apply mainly to characters, and to anything in the world that moves.

| # | Ingredient | How | Status |
|---|---|---|---|
| 1 | **Shadows are violet, never black** | Shaded areas multiply their colour by a violet tint shared by the whole game | Working |
| 2 | **Two or three flat tones** | The light is cut into hard steps, with a slightly wobbly edge so it looks brushed | Working |
| 3 | **Light painted edges** | Every block has a bevelled edge coloured lighter than its faces. This is the trick that makes stone look hand-painted | Working |
| 4 | **Coloured ink outlines** | A slightly larger dark copy of each model behind it, thinner with distance, tinted by the object | Working |
| 5 | **Soft, clumped leaves** | Leaves borrow their lighting from a smooth dome, so a bush shades as one shape | Working |
| 6 | **Glow only on what matters** | Only bullets, magic, and gems are bright enough to glow | Working |
| 7 | **Layered depth** | Crisp play area, then trees and broken stone just below it, then three rows of cliffs with mist between them, each paler and larger, then clouds | Working |
| 8 | **One carpet, no clutter** | Grass covers the whole floor, but short, even, and in the colours of the paint under it. Tall plants stay at the rim, so bullets read | Working |
| 9 | **Painted surfaces** | Real paint, projected from the game camera | Working |
| 10 | **Hand-drawn effects** | Slashes, smoke, and impacts painted frame by frame, played at 12 fps | **To do** |

**Colour correction stays off.** The "filmic" setting common in 3D games turns this palette grey. We use Godot's Linear tonemapper, and one light grade of our own at the very end: a little more contrast, warm haze from the sunny corner, violet in the others.

### The floor and the light on it

The playable arena got this after you compared it with Windblown. The parts, in the order they changed the picture most:

| Part | How | Rule |
|---|---|---|
| **Grass carpet** | About 500 short blades on every 4 by 4 m, each coloured by the paint it grows from. Gusts you can follow run over it, and it bends away from the twins | Danger marks, blood and cracks always lie on top of it |
| **Worn patches** | Bare earth where feet have been, old flagstones near the edges, broken rings of paving in the ruins | Most of the middle stays grass |
| **Big shadows** | Branches high above that you never see. Only their shadow falls on the floor, and it stirs in the wind. In the ruins one of them is a broken wheel | They come in from the sides. Enemies are lit a little even in the shade, so nobody gets lost there |
| **Pools of light** | A soft round light under each twin, blue for Kit and violet for Echo | Your eye finds both twins at once |
| **Painted rock** | Brush strokes down the walls and across the tops, a few cracks, darker just under the lip | |
| **Deeper colours** | Floors are darker than before, so slashes, bullets and the twins stand out | Enemies stay a different colour from the floor, not only a different brightness |

### The four places

A level is in one of four places. You see all four before one comes back.

![The four places, from the game](images/four_places.jpg)

| | Amber Meadow | Crimson Ruins | Runestone Court | Lantern Wharf |
|---|---|---|---|---|
| From | your yellow-green mockup | your crimson mockup | your third Windblown screenshot | your second Windblown screenshot |
| Floor | dark golden grass, a stream across it | deep red grass, broken paving | big worn violet slabs with a faint carved gear | dark planks, snow near the edge |
| Opposite | violet rock, pink and yellow leaves | pale mauve stone, orange trees | coral grass and moss, copper gears, teal trees | icy blue ice and pines, magenta sails |
| Light | lanterns in warm yellow | low red sun | carvings that glow violet | warm lanterns, each with its own pool of light |
| Shadow on the floor | leaves and branches | branches and a broken wheel | a great gear, and cubes hanging in the air | pines, sails and ropes |
| In the air | golden motes | orange motes | small lights that rise | snow |
| Sky | blue | violet going down to rose | violet blue going down to rose | deep violet blue |

Rules they follow:

- **A dark floor needs brighter edges.** Enemies and Echo get a stronger, paler outline of light in all four.
- **Warm light means a lantern.** It is orange and soft. Gold stays for gems and finishers, and hot pink for danger.
- **Tall things stand behind.** At the front edge, nothing is high enough to hide anyone. A check measures it.
- **Something must break the main colour.** The purple court needs its rust and coral grass, and the blue wharf needs its lanterns and magenta cloth.

### The test island

One island built to answer one question: can our game stand next to Windblown? You reach it from home or practice with **N**. It is not part of a run yet.

![The test island, from the game](images/test_island.jpg)

[Watch 14 seconds of it](images/test_island_clip.mp4), with sound: a sprint along the edge, then a fight with a dodge at the last moment and gold criticals. A bot plays.

**What it tells without a word.** A giant guardian with long ears stood here. Somebody cut him in two with one stroke, and the same straight line runs on through the wall, the gate, the stairs and the floor. That is Kasa, the guard of level 2. Cloth, leaves, trees and loose stones all pull the same way: up and to the right, to Aurelion's storm.

**The eight things that changed the picture**, in the order they mattered:

| | Before | Now |
|---|---|---|
| **Height** | The floor filled the picture | Walls, a gate with stairs, a statue and trees rise behind the fight. The camera sits lower and farther back, and comes closer when enemies arrive |
| **Shapes** | Straight blocks | Few, big, sculpted blocks with soft edges, each set a little askew. Nine stones in the arch, eight big steps, trees made of three smooth domes |
| **A calm floor** | Bright red, full of detail | Dark plum. The bright things are the twins, the enemies and what stands behind |
| **Two colours** | Red on red | Coral and rust against pale blue stone and teal water |
| **Air** | Everything equally clear | Each layer behind is paler than the one in front, with waterfalls far away |
| **One direction** | Things stood around | Everything leans with the storm |
| **A wider lens** | 15° | 31°, moved closer so Kit stays the same size. What is near looks near, and what is far looks far |
| **A second light** | One sun, soft violet shade | A strong blue light from behind on the right, low enough to miss the floor. Every block has a warm side and a blue side |

**Measured** on whole pictures, scaled to the same size. Light and colour strength in percent, busyness is how much fine detail there is:

| | Floor: light | Floor: colour | Behind it: light | Behind it: busyness |
|---|---|---|---|---|
| Your Windblown arch picture | 19 | 73 | 62 | 2.2 |
| Crimson Ruins | 30 | 72 | 35 | 3.4 |
| The test island, first version | 17 | 73 | 47 | 4.9 |
| **The test island now** | 18 | 70 | 51 | 3.8 |

The floor matches. Behind it, bigger and simpler shapes and the wider lens closed about 40% of the gap in fine detail. It is still darker and busier than Windblown there.

**How it is made.** No model was drawn by hand or bought:

1. A script ([`models/make/relic.py`](../prototypes/arena/models/make/relic.py)) describes each piece as a mathematical shape, chips and carves it, and turns it into a model. All 30 pieces take about half a minute.
2. The sculpt also stores where a corner is open, where an edge is, where the cut is fresh, and where rain would run.
3. One painted picture that repeats ([`models/paint.png`](../prototypes/arena/models/paint.png)) gives brush strokes, carved lines and patches. The surface puts moss on whatever faces up, light on the edges and violet in the corners.

So a new gate or statue costs a few lines and half a minute, and all of it stays in one style. **This picture can be replaced by a better one**, painted by you or by a generator, and every stone in the game changes with it.

**What it costs to draw:** 760,000 triangles and about 310 draw calls, inside the budget in [section 7](#7-technical-setup). It is about twice as heavy as Crimson Ruins on a machine without a graphics card. Nobody has measured it on a real one yet.

### Runestone Court, rebuilt

The first of the four places brought up to the test island's quality. [The other three](#the-other-three-places-rebuilt) followed. Fights, enemies, controls and the routes that change every time stay as they were.

![Runestone Court, from the game](images/runestone_court.jpg)

[Watch a walk and three fights in it](images/runestone_court_clip.mp4), with sound. A bot plays.

**What it tells without a word.** One huge machine held the islands in place, and then it broke:

| Where | What you see | What happened |
|---|---|---|
| Where you land | A wall with two copper gears that stand still | The heart of the machine has stopped |
| Behind a fight | A broken wall with a giant gear stuck in it | The gear tore loose and rolled right through |
| Behind a fight | Arches with water on top, and gears that still turn | A mill keeps working, for nobody |
| Behind a fight | A tower whose upper half hangs in the air, block over block | The storm is taking it apart. Everything rises up and to the right, towards Aurelion |
| The last island | A great door with steps, not quite shut, light in the gap | The builders left through it. Its two halves carry the sign for two who belong together |

**How a level is put together.** The computer still draws a new level every time. For each island it picks one great thing for behind the fight, then walls and trees beside it, low stones in front, and a waterfall. Checks measure on 65 islands that nothing stands across a way, that nothing in front hides anyone, that every island has its great thing, and that everything you can bump into is as wide as it looks.

**What makes it look like the test island:**

- **43 sculpted pieces** from one script ([`models/make/works.py`](../prototypes/arena/models/make/works.py)): cut cubes, each a little askew, with chipped corners, plus gears, walls, the door, cliffs and stepping stones. No bought models and no generator.
- **A calm, dark floor.** The bright violet is gone. Hero, enemies and bullets are the brightest things on it.
- **Two lights:** low warm sun from the left, blue light from behind on the right.
- **Eight glowing signs** on the stones, always the same few, so they read as writing.
- **Three depths of ruins** behind and below, each paler than the one in front, with mist between.
- **The camera sits a little lower**, and moves back when nobody is left to fight, so you see where you are.

**Measured** the same way as the test island, on the four pictures above:

| | Floor: light | Floor: colour | Behind it: light | Behind it: busyness |
|---|---|---|---|---|
| Your Windblown arch picture | 19 | 73 | 62 | 2.2 |
| The test island | 18 | 70 | 51 | 3.8 |
| Runestone Court | 16 to 17 | 81 to 82 | 44 to 54 | 2.6 to 3.4 |

The floor is about as dark as Windblown's. What stands behind the fight is as bright as on the test island and calmer, so the eye stays on the fight. The floor's colour is a little stronger than Windblown's, because the purple is what makes this place itself.

**What it costs.** Without a graphics card, a picture takes 1.4 times as long as in the Crimson Ruins of that time, and three quarters of the test island's time (about 165 draws and 243,000 triangles on the practice island). Building a level got quicker: under a quarter of a second in all, spread over many pictures. A real graphics card still has to confirm that it runs smoothly.

**What did not change then.** The other three places, the test island, home and the three boss arenas were compared with the version before, pixel by pixel. There is no difference.

### The other three places, rebuilt

After the Court, the same recipe went into Amber Meadow, Crimson Ruins and Lantern Wharf. Fights, enemies, controls and the routes that change every time stay as they were. The boss arenas, home and the test island stay as they are.

[Watch a walk and fights in all three](images/three_places_clip.mp4), with sound. A bot plays.

**Amber Meadow.** People lived here once, and the forest has taken it back.

![Amber Meadow, from the game](images/amber_meadow.jpg)

| Where | What you see | What happened |
|---|---|---|
| Where you land, and behind some fights | A giant old tree grows up through a watchtower. A lantern hangs from one of its branches | Nobody has kept watch for a very long time |
| Behind a fight | Water comes out of rocks as big as carts and becomes a stream. It crosses the field and falls over the front edge | This is where the first people settled |
| Where there is little room | A small lookout with half its wall gone | The storm took the other half |
| The last island | The stump of the oldest tree. Somebody has cut a door in it, and light comes out | Somebody still lives here |

The stream is only for looks. You run through it as fast as over grass, and it makes rings around your feet.

**Crimson Ruins.** The test island's world: guardians held the bridge, and they lost.

![Crimson Ruins, from the game](images/crimson_ruins.jpg)

| Where | What you see | What happened |
|---|---|---|
| Where you land, and behind some fights | A guardian of stone, broken off at the chest, with their sword beside them | They were the last one standing |
| Behind a fight | Broken arches and rows of columns, overgrown with red leaves | This was the guardians' hall |
| Behind a fight | A stone guardian, cut off clean at the waist | Something went through them in one stroke. What is loose drifts off towards the storm |
| The last island | A gate with steps. Its arch is broken, and the pieces hang in the air | Whoever broke it came from the other side |

**Lantern Wharf.** A harbour in the sky, on the night it froze.

![Lantern Wharf, from the game](images/lantern_wharf.jpg)

| Where | What you see | What happened |
|---|---|---|
| Where you land, and behind some fights | A ship lies frozen into the rock. Its magenta sails still move, and there is light in its windows | It wanted to leave and was one day too late |
| Behind a fight | A waterfall, frozen as it fell | The cold came within one night |
| Where there is little room | A crane with a crate still on its rope | Everyone dropped what they were doing |
| The last island | A lighthouse whose beam still turns | Somebody keeps it lit, for ships that might come back |

**How they are made.** 64 new sculpted pieces, from four scripts of ours: [`meadow.py`](../prototypes/arena/models/make/meadow.py), [`ruins.py`](../prototypes/arena/models/make/ruins.py), [`dock.py`](../prototypes/arena/models/make/dock.py), and [`land.py`](../prototypes/arena/models/make/land.py) for the cliffs and ledges they share. No bought models, no generator, no credits. Whatever the Court taught us about finding room for a great thing, hanging cliffs and letting water fall is now in one place ([`lay.gd`](../prototypes/arena/lay.gd)), so a fifth place would take much less work.

**Measured** the same way as the Court, in the fights:

| | Floor: light | Floor: colour | Behind it: light | Behind it: busyness |
|---|---|---|---|---|
| Your Windblown arch picture | 19 | 73 | 62 | 2.2 |
| Amber Meadow, before | 55 to 56 | 81 to 83 | 58 to 59 | 3.3 to 3.6 |
| Amber Meadow, now | 27 to 31 | 81 to 85 | 51 to 57 | 2.4 to 3.2 |
| Crimson Ruins, before | 31 to 36 | 65 to 70 | 45 to 47 | 2.9 to 3.2 |
| Crimson Ruins, now | 16 to 19 | 75 to 80 | 46 to 53 | 2.7 to 2.9 |
| Lantern Wharf, before | 19 to 20 | 76 to 77 | 34 to 37 | 3.1 |
| Lantern Wharf, now | 17 to 20 | 72 to 76 | 46 to 55 | 2.2 to 3.4 |

What counts is the step between the two. The floors of the meadow and the ruins got about half as bright, and in the ruins and on the Wharf what lies behind the fight got brighter. So the fight stands out and you still see far. The Wharf's floor was dark already. The meadow stays the brightest of the four on purpose: its gold is what makes it this place, and violet enemies stand out against it.

**What the checks look at.** Many hundred islands of each place: every one has its great thing, nothing stands across a way, nothing in front hides anyone, and everything you can bump into is as wide as it looks. Islands are built in small steps while you play. The longest step took 34 thousandths of a second, with three other checks running beside it.

**You always see the hero.** The great things stand behind the fight, but on the way to the next island you run behind them. There, whatever covers the hero opens up around them, with manga dots at the edge of the hole. It is only switched on between islands, because in a fight nothing stands in front of anyone and the plain paint is quicker to draw.

**What it costs.** Without a graphics card, a picture takes 0.42 to 0.50 seconds in all four places. They weigh about the same: 165 to 194 draws and 221,000 to 385,000 triangles on the practice islands. A real graphics card still has to confirm that it runs smoothly.

**No pause when you arrive.** The first time a new paint is drawn, the browser stops to prepare it. In a test browser without a graphics card, flying into Amber Meadow stood still for about 4 seconds, twice. Now every paint is prepared behind the first loading screen, and the longest stop on the way in is 0.4 seconds. The price is a longer first loading screen: 57 seconds instead of 44 in that browser. With a graphics card both should be far shorter, but that is not measured yet.

**What did not change.** Home, the test island and the three boss arenas were compared with the version before, pixel by pixel. Only what is random every time differs, such as the speed lines when Tempest appears.

**Seeing it.** The first run after opening the game begins in Amber Meadow. After that, all four places come in a shuffled order before one comes back. All four are on the practice ground, too.

### The boss arenas, rebuilt

The three places where a boss waits were the last ones built out of simple blocks. They now use the same recipe as the four places: sculpted pieces, a calm dark floor, one great thing behind the fight, and a story told without words. The bosses, their attacks and the size of the floor are the same as before.

[Watch all three, and the end of the last fight](images/boss_arenas_clip.mp4), with sound. A bot plays.

**Tempest: where the beast was chained.** Somebody built the beast, and built it a bed: ribs of bronze that closed over it, and a chain to each of four posts.

![Tempest breaks out, from the game](images/tempest.jpg)

| Where | What you see | What happened |
|---|---|---|
| Behind the fight | The bed, as high as a house. On the left the ribs still stand. On the right they are snapped and bent open | Something pulled the beast out |
| All round | Chains as thick as a leg. The torn ends hang in the air, pulled tight, up and to the right | The storm still pulls at them |
| The floor, and its edge | Three long scratches run from the bed into the middle, and there are marks of claws in the stones round it | It did not walk away. It was dragged |

**Vesper: the empty bell tower.** People hung a bell of glass here, to catch the storm in it.

![Vesper on its court, from the game](images/vesper.jpg)

| Where | What you see | What happened |
|---|---|---|
| Behind the fight | A bell tower with a hole in it. The hole has exactly Vesper's shape, with its three spikes | Then the storm was in the bell, and the bell got up and left |
| The left side | A round house with rings that turn on its roof | From here they watched the sky |
| Over the court | Ropes with small bells, coral banners with a storm cloud, and lanterns. The wet floor mirrors the lanterns, and Vesper too | The small bells said when the storm was coming. The lanterns still burn |

**Aurelion: the storm takes everything.**

![The Prism Throne, from the game](images/prism_throne.jpg)

| Where | What you see | What happened |
|---|---|---|
| Behind him | A throne as high as a house of six floors. It is empty, and the storm has torn off half of its back | He had a seat, and he got up to take more |
| On both sides, up into the eye of the storm | The old tree and the watchtower of Amber Meadow, the gate of the Ruins, a wheel of the Court, the ship and the lighthouse of the Wharf, a rib of Tempest's cage, Vesper's bell tower | Everything you have walked through is on its way into the storm |
| After the fight | The sun comes up behind the round window of the empty throne, and the islands sink slowly back | You stopped it |

The floor still comes apart into seven sections. Each has its own frame of stone and gold, and the clasps that held the seams part in the middle.

**The picture in the fight.** While checking the edges I found an old mistake: at the front and at the sides of a boss arena, the hero could run right out of the picture. Now the camera steps back and comes along. In a run along the edge at full speed, the hero used to be out of the picture, or right at its border, for about half of the time. Now it is 0 to 3 percent. A check looks at twelve places on the edge of each arena.

**Speed.** The three arenas now cost as much to draw as the four places, and they build faster than before. The slowest single step went from 40 thousandths of a second to 12.

**What did not change.** Home, the four places and the test island were compared with the version before, pixel by pixel. Only the brushed edge of the enemies' shadows differs, and that is random for every enemy.


---

## 4. Palette

Sampled from your mockups. Each biome gets one main colour, one opposite, and one light source.

| | Coral Canopy | Neon Monsoon | Sunforge |
|---|---|---|---|
| Floor | `#f86b65` coral | `#5f4479` wet plum | `#b473a6` lilac stone |
| Opposite | `#03697f` teal leaves | `#0499a3` glowing water | `#299fc4` solar panels |
| Accent | `#8ff3ec` crystal | `#fdd899` lantern light | `#f8d659` light cables |
| Structure | `#fab793` sandstone | dark violet timber | `#b69a5f` bronze |
| Sky | `#ccadfb` lilac | `#276899` storm blue | `#fae3bf` cream |

**Reserved everywhere:** hot pink `#ff2e9a` is only ever enemy danger. The measurements behind that rule are in the [GDD](GDD.md#bullet-language).

---

## 5. How each kind of asset gets made

### Environment pieces: ruins, crystals, trees, ground

1. **Block out** the piece in Blender with simple shapes at the right size.
2. **Render** it from the game camera.
3. **Paint over** that render in Krita. This is where the beauty comes from, so spend the time here.
4. **Keep what moves on its own Krita layer:** each tree crown, banner, vine, and far island. Paint what is behind it too.
5. **Paint past the edges** by about 10%, so nothing blank shows when the camera scrolls.
6. **Mark the small movers** in a second image: how far plants bend in red, falling water in green, glass in blue.
7. **Project** the painting back onto the shape in Godot. It now blocks, hides, and takes shadows like a real object.

In the test a script cut the finished mockup apart and guessed what was behind each piece. Painting in layers from the start is less work and looks better.

Light comes from the same side in every painting, or the pieces won't sit together.

### The hero

The most important asset in the game. Budget more care here than anywhere else.

**Where it stands: he is in the game.** You picked number 10, "Street Ninja", from twelve concept pictures. Echo is the same model in night colours.

![The hero standing and running, and Echo, as the game draws them](reference/hero_in_game.webp)

How he was made, and how the next character can be:

1. **Pictures:** twelve ideas in Higgsfield (12 credits). Numbers 1 to 6 are the fox from your mockups, 7 to 12 the white fox with wide ninja trousers.
2. **Model:** the picked picture became a 3D model in one go (19.75 credits). It is kept untouched in [`art/hero/`](../art/hero/).
3. **Our own script** ([`models/make/hero.py`](../prototypes/arena/models/make/hero.py)) turns it into a game character in about 15 seconds. It halves the triangles to 9,500, makes head and hands bigger, closes the hands round the guns, and gives him 25 bones. Higgsfield's skeleton (5 credits) was not needed, and would not have had the springy parts.
4. **Colours:** every spot becomes one of eight colours from our palette, flat. Thin glowing lines and the eyes are marked, so Echo's can shine.
5. **Movement:** all the moves from before work on him, because the new bones follow the old joints. Only the run had to be made new. The old one ran in reverse: feet went forward on the floor and back through the air. A small body in a poncho hid that, and long trousers and big shoes did not.

**The run now.** A foot that is down stays exactly where it is while he runs over it. Then the heel kicks up behind, and the knee drives forward. Steps get longer with speed, not only faster. When he shoots to one side, hips and feet turn to where he runs while his chest keeps aiming. When he backs off, he runs backward. *Rule for every walker we make: measure the foot against the floor. If it slides, the walk is wrong, however good a single picture looks.*

**What makes his clothes look like cloth.** Real weave would only shimmer at the size he has on screen. So it is done the way anime does it:

- Nothing shines. Light falls on him in two flat steps.
- Folds are drawn on: dark wedges that hang from the belt and rise from the gathered calves and cuffs, each with a light edge.
- The wide part of each trouser leg and sleeve has a bone of its own. It stays behind when he dashes, swings past when he stops, and fills with air when he is fast.
- The two ends of the scarf are real cloth.

### The enemies: the plan

*Where it stands: you chose the art style, **brush and ink**, on December 29, 2026. All twelve enemies have it in the game now. The hero is next.*

![All twelve enemies as they were before, with the rough shape of the new Kettle Toad](images/enemy_plan.jpg)

**Why.** The hero and the four places have rounded, carved shapes. The enemies were still flat facets and straight spikes. On the new dark floors two things got worse: the Mite and everybody's dark legs almost vanished in Runestone Court and on Lantern Wharf, and the red Bristle Beetle sank into the red grass of Crimson Ruins.

**What stays.** Every outline, size, move, warning and sound. You still know who it is from the shape alone. The guards and the bosses stay as they are.

**Rules for all of them**

1. Rounded, heavy main shapes with a few big details. Nothing that needs a close look.
2. Pale feet, claws or edges, so legs can be seen on every floor.
3. Amber eyes stay the sign of an enemy. Hot pink stays the sign of danger.
4. No body is mainly red, dark violet or dark brown, because those are our floors.
5. Everything that moves today still moves. The model is cut at the joints, so legs, jaws, wings and shields hang on the same bones, and it still breaks into pieces.

| | What it becomes |
|---|---|
| **Mite**, done | A little armoured bug, all shell and pincers. Slate blue with pale claws and three fins on its back, and a dark face with big slanted eyes |
| **Bristle Beetle**, done | A broad beetle with a shield over its neck, a curved horn and a crown of amber crystals on its back. It rears its head before it fires |
| **Shellback**, done | A hulking tortoise that pushes half a broken castle gate in front of it and peers over the broken edge. The glowing core on its back stays open |
| **Kettle Toad**, done | A fat green toad with warts and heavy eyelids. On its back it carries a striped pot full of blue bombs, tied on with a strap |
| **Pop Spore**, done | A floating seed pod, ribbed like a pumpkin and full of pale thorns, with an angry face cut into it. Light shows through slits all round, and two leaves flap on top |
| **Burrower**, done | A mole built like a miner: rust-red fur, armour like roof tiles down its back, hands like shovels and a drill for a nose that really turns. Under the floor you see broken slabs and the tip of the drill, like a fin |
| **Reed Sniper**, done | A grasshopper grown from bamboo. It walks on four canes, has leaves for wings, and one big eye that squints down a long blowpipe |
| **Bell Monk**, done | A pleated robe with nobody in it: two eyes in the dark of a violet hood, a gold bell in each sleeve, a rope belt with paper charms. Its halo is one stroke of a brush, a circle left open |
| **Cog Hound**, done | A clockwork wolf: blue iron plates with brass edges, a spring for a waist, a gear in each shoulder, a jaw like a trap and a wind-up key in its back. Key and gears spin up before it leaps |
| **Paper Kite**, done | A paper swallow on bamboo sticks, with feathers painted in one pull of a wide brush and a tail of bows. Hit it, and scraps of paper fly instead of blood |
| **Lantern Jelly**, done | A jellyfish that is a paper lantern: violet silk on hoops, a band of light above a torn frill, one round eye like a ship's lamp, and arms like strings of glass beads |
| **Prism Eye**, done | A cut stone set in gold, with one eye. It looks bored, its lids half shut, and opens wide for its beam. Round it turns a gold hoop with four points, like an old star globe |

The last three are small cousins of the bosses at the end of their levels: Tatsu, Vesper and Aurelion.

**The Gauntlet goes.** You called it dumb, and it is out: no new model, and it leaves level 6. Aurelion keeps his two hands, they come from your mockup.

**The Kettle Toad takes over its job**, which was making you leave the spot you stand on. It does that earlier and from far away:

- It **hops**, as no other enemy does. Its throat swells, and it lobs a bomb in a high arc. A pink circle shows where it lands and how long you have.
- The bomb lies there for a moment before it bursts. **Cut it, and it flies back**, into the toad or its friends. A burst hurts them too.
- After three bombs the kettle is empty, and it has to sit and refill. That is your moment.
- When it dies, the kettle tips over and the bombs that are left roll out among its friends.
- The burst is splinters of light. No fire.
- Later levels: three bombs in a row across your path, then bombs that bounce once.
- You meet it from level 3 on. A Bell Monk guarding a toad is a good fight, and falling circles get you ready for the bosses.

**The first sixteen pictures** showed that the designs were fine and the style was not: smooth, shiny and without charm, like something made in code. So the enemies stay who they are, and the style came first.

![Pictures 1 to 8: four Mites and four Bristle Beetles](images/enemy_picks_1.jpg)

![Pictures 9 to 16: four Shellbacks and four Kettle Toads](images/enemy_picks_2.jpg)

#### The style: brush and ink

![The same fight in five styles. Number 1, brush and ink, is the one](images/five_styles.jpg)

You picked number 1. This is what makes it what it is:

1. **A heavy ink line round everything.** Never even: thick on the shadow side and where shapes overlap, thin where the light falls, with a torn, dry edge.
2. **Every flat plane is painted with strokes you can see.** Big wet ones first, small dry ones on top, and a few pale dabs along the edges that catch the light.
3. **Few colours, far apart.** Light side pink, middle plum, shadow indigo. Never grey, never a smooth blend.
4. **Shadows are ink too.** The dark side of a body ends in bristles, and on the ground lies a wash of ink that shows every leg.
5. **Only eyes, crystals and danger glow.** Amber means calm, hot pink means it is about to strike, ice blue means dazed.

![Left: the old beetle. Right: in brush and ink. Each time calm, about to shoot, and dazed](images/brush_beetle.jpg)

![The Mite, the Shellback and the Kettle Toad. Left: the old bodies. Right: in brush and ink. Each time calm, about to strike, and dazed](images/brush_three.jpg)

![The Pop Spore, the Burrower, the Reed Sniper and the Bell Monk. Left: the old bodies. Right: in brush and ink. Each time calm, about to strike, and dazed](images/brush_four.jpg)

![The Cog Hound, the Paper Kite, the Lantern Jelly and the Prism Eye. Left: the old bodies. Right: in brush and ink. Each time calm, about to strike, and dazed](images/brush_last.jpg)

**How it is made.** All in our own code, with no credits:

- `models/make/` has one small file for each body (`beetle.py`, `toad.py`, `bell.py` and so on). It sculpts the body from a few big, slanted planes. The toad and the spore are soft, so theirs is one smooth skin, and the strokes run on across it.
- `models/make/brush.py` is the painter. It lays thousands of strokes on those planes, each inside its own plane and along the shape, then inks the edges and draws in cracks, warts and seams. What comes out is one picture for the whole body.
- `ink.gdshader` lights it. The grain of the brush is stored in the picture, so the shadow ends in bristles wherever the light comes from.
- `ink_line.gdshader` draws the line round it, and `ink_wash.gdshader` the shadow on the ground.
- Their feet really stand on the ground and take steps: three and three for the beetle and the Shellback, crosswise for the Mite and the Reed Sniper. The sniper crouches to aim without moving a foot. Before, the legs only waved. The toad hops, and each foot casts its own shadow. The hound trots on crossed pairs of legs, and at full speed it gallops. While it circles you, its body points where it runs and its eyes stay on you.
- A warning soaks into the paint itself. Pink light alone would have made the green toad beige.

A full fight takes fewer draw calls than before (twelve Mites: 711 instead of 867, twelve Cog Hounds: 1,090 instead of 1,990). Only the Lantern Jelly takes more, 1,281 instead of 885, because of its beaded arms. Twelve of one kind at once take up to a quarter longer to draw on our test machine, which has no graphics card. We have not measured it on a real one. The twelve bodies together add about 9 MB to the download.

**In which order**

1. **Done.** The Gauntlet is out, and the Kettle Toad's fight is in the game with a rough body.
2. **Done.** Five pictures of one fight in five styles. 3.75 credits.
3. **Done.** The Bristle Beetle in brush and ink, in the game.
4. **Done.** The Mite, the Shellback and the Kettle Toad.
5. **Done.** The Pop Spore, the Burrower, the Reed Sniper and the Bell Monk.
6. **Done, for you to look at.** The Cog Hound, the Paper Kite, the Lantern Jelly and the Prism Eye. That was the last of the twelve.
7. **Next:** the hero and Echo, so they belong to the same drawing, then the guards and bosses, then the islands. The rocks and trees need the line and the strokes too, but much quieter, so that whoever moves stands out.

If one of them does not work in our own sculpting, a model from Higgsfield can take its place and be painted the same way. It costs 6.75 credits unpainted, and we ask you first.

The twelve ideas, for later outfits or a second player:

![Pictures 1 to 6, the fox from your mockups](reference/hero_concepts_1_to_6.webp)

![Pictures 7 to 12, the white fox with ninja trousers](reference/hero_concepts_7_to_12.webp)

If a character ever has to be made by hand instead:

1. **Krita:** front, side, and back drawings, plus five expressions.
2. **Blender:** model by hand with clean, even geometry. Big head, big ears, small body, and hands large enough to read.
3. **Face:** eyes and brows are separate flat shapes that swap between expressions, like stickers.
4. **Rig:** legs and upper body move separately, so Kit can run one way and shoot another.
5. **Ears, scarf, and tail** move by themselves using Godot's spring bones. This gives a lot of life for very little animation work.
6. **Animate in strong poses:** fast in, brief hold, stretch the body on the dash.

First animation set: idle, run (8 directions), aim (blended on top), shoot left, shoot right, dash, leap, land, throw, hurt, fall, victory.

### Enemies

- Must be identifiable **by silhouette alone**.
- One glowing part shows where the attack comes from.
- Body colours stay darker than the floor, so they never compete with bullets.

### A living island

Every island needs all three kinds of motion. The third matters most, because it makes the world feel like it knows you're there.

| Kind | In the test | How it works |
|---|---|---|
| **Always moving** | Tree crowns billow, banners ripple, vines swing | Each is its own cut-out that bends from where it is held |
| | Grass, corals, and ferns sway | They bend from the root: nothing at the foot, everything at the tip |
| | Gusts cross the island | One wind for everything, so a gust visibly travels from left to right |
| | Waterfalls | Drawn strokes run down over the painted water |
| | Far islands and sky | Islands bob slowly, the sky drifts |
| **Now and then** | Crystals glint, light runs round the gate, a cloud's shadow passes, leaves fall | Timed, so the eye always finds something new |
| **Reacting to you** | Plants lean away as the hero passes, and hardest on a dash | The hero's last few steps push the plants aside |
| | Fallen leaves whirl up around the hero | |
| | Birds peck, then burst into the air when the hero comes close | |
| | A kill sends a ring through the grass | |

**Rules:**

- **Hold every drawing for two frames** (12 a second) in the surroundings, while the hero and camera stay perfectly smooth. This is what makes it feel drawn.
- **Quiet in the middle, busy at the rim.** Motion on the fighting floor must never hide a bullet.
- **When a hit freezes time, the wind and water freeze too.**

### What we learned from Dead Sols

Dead Sols rebuilds its mockups so well because of five habits. We use the first four.

| Habit in Dead Sols | What it means here |
|---|---|
| **Everything is a separate object.** Nothing is a flat backdrop, so anything can move | The painting is cut into pieces |
| **Its places are planned from the picture as numbers:** where each thing stands, how tall, how deep | The floor and back walls of the test are measured from the mockup the same way |
| **Drawings are held, never smooth.** Water, leaves, and strokes move in steps | The 12-a-second rule above |
| **The world reacts.** Its pigeons scatter and its leaves whirl up | Both are in the test, using its bird and leaf drawings |
| **Colour comes from a table, not a painting.** Each material has a lit, shaded, underside, and ink colour | We don't copy this one |

**Why not copy it completely?** Dead Sols' mockups are flat colour with thin ink, so flat colours match them closely. The Coral Canopy mockup has brushwork on every stone and leaf, and flat colour would lose it. That is what my first all-3D test got wrong.

Dead Sols' plants stand still, apart from falling leaves. The swaying here is new, and could go back the other way.

**Also worth borrowing later:** Dead Sols plays every room as a plain grid until it's fun, and only then builds the art. We should do the same with islands.

### Effects

Drawn in Krita on a small canvas, 6 to 10 frames, played at 12 fps while the game runs at 60. That slight choppiness is what reads as anime.

### Interface

Your three mockups use three different HUD styles. I suggest the octagon frames from Neon Monsoon, tinted per biome, with the hearts at top left and the map at top right staying constant.

**The start screen and the menus are built** ([picture](images/start_screen.jpg)). They follow the brush and ink style of the enemies:

- **Titles** are set in Potta One, a free font that looks painted with a thick brush. Longer text stays in a plain, quiet font, because it has to be read quickly.
- **What you have picked** lies on a stroke of blue ink that is painted across when you get there.
- **There are no boxes.** The text stands on the game itself, which goes dark behind it.
- **The icon** shows Kit in front and Echo behind, with the ink line, on two strokes of the brush.

### AI-generated assets

**Higgsfield** can take a character or a piece of the world from a picture to a model. Prices looked up on December 28, 2026. So far it made the hero's twelve pictures and his model, 31.75 credits in all:

| Step | Credits |
|---|---|
| Four concept pictures | 4 |
| One light, painted 3D model from a picture | 20 |
| The same in high detail | 38 |
| A skeleton, so it can move | 5 |
| New paint on a model we already have | 10. We may not need it: flat colours from our own palette suit this look |

The way I'd use it:

1. **Picture first.** Concepts in our colours, next to each other, until one is right. This is the cheapest step, so this is where to be picky.
2. **Places:** keep our own sculpting, because it gives clean pieces that fit together. Use the generator for the paint on them, and for special pieces that are hard to describe, such as faces and creatures.
3. **Characters and enemies:** picture, then light model, then our own bones, flat colours and folds. Then our own movement, timing and effects on top, because that is what makes them feel good.
4. **One before many.** One character goes the whole way and moves in the game. That was Kit, and he is done: always on screen, and first on the list in [section 6](#6-what-still-separates-us-from-the-mockups). Twelve pictures and one model came to 31.75 credits. Bones, colours and cloth came from our own script. The next characters can go the same way.

Two cautions:

- Generated 3D models often have messy geometry, which breaks ink outlines and is hard to animate. One test tells us how bad it is.
- Steam requires you to disclose AI-generated content that [players see or hear in the game](https://www.pcgamer.com/software/ai/steam-updates-ai-disclosure-form-to-specify-that-its-focused-on-ai-generated-content-that-is-consumed-by-players-not-efficiency-tools-used-behind-the-scenes/). Behind-the-scenes tool use is exempt.

---

## 6. What still separates us from the mockups

In the order I'd close them:

1. **The hero.** Done for the game: he is now a real model with painted clothes. The look test still shows the old one.
2. **Hand-drawn effects.** Muzzle flashes, impacts, and the dash streaks are simple shapes. The mockup's are drawn.
3. **Beetle detail.** The shape is right. It needs painted panels and highlights.
4. **A real run cycle.** The clip swings the legs with code. Proper animation will change how the whole game feels.

---

## 7. Technical setup

**Engine version.** The look test runs on Godot 4.7.2. [Godot 4.8](https://godotengine.org/releases/4.8/) came out on December 10, 2026 and adds a built-in trail node that suits bullets and dashes. Start the real project on 4.8, rerun the look test there first, then stay on that version until the vertical slice is done.

**Consoles.** Godot's console tools were [donated to the Godot Foundation](https://godotengine.org/article/godot-foundation-receives-donation-of-console-porting-technology-from-w4-games) this month and are due to become free for approved developers. That removes a big worry, but the timing isn't settled, so PC and Steam Deck come first.

**Performance budget** (Steam Deck, 60 fps):

| | Budget | All-3D look test |
|---|---|---|
| Triangles per frame | 1.0 million | 1.4 million |
| Draw calls | 800 | 308 |
| Enemy bullets on screen | 600, drawn in one batch | 12 |

The all-3D scene is over on triangles, with clouds alone at more than 40% of the total. Painting the world mostly removes this problem: the whole painted background is a few dozen triangles. The cost moves to texture memory instead, which is why the kit is shared between islands. **Frame rate has not been measured**, because the machine I rendered on has no graphics card. That needs a real PC and a Deck.

**Blender export settings that matter**

- Name the colour layer `Col` and export it **by name**, with "export all vertex colours" off. The default settings wrote blank white colours into the slot Godot reads, and every model turned white.
- Name materials `toon`, `flat`, `leaf`, `crystal`, `cloud`, `water`, or `glow_*`. The name picks the shader in Godot.
- Shaders read one shared game clock, not the engine's. Hit-freezes and slow motion then stop the wind and water too.
- Models with hard edges need a second, smoothed set of normals or the ink lines split at corners. The look test builds these on load. The real project should do it at import.

---

## 8. Run the tests

All three live in `prototypes/look_test`. They are throwaway proofs, so delete the folder whenever you like. The shaders are the part worth keeping.

Import the project once first:

```bash
godot --headless --path prototypes/look_test --import
```

The living island, which plays in a loop:

```bash
godot --path prototypes/look_test res://alive_test.tscn
```

The still painted version:

```bash
godot --path prototypes/look_test res://paint_test.tscn
```

The all-3D version:

```bash
godot --path prototypes/look_test
```

| File | What it does |
|---|---|
| `alive_test.gd` | The living island: wind, birds, leaves, moving camera |
| `shaders/place.gdshader` | Floor, walls, and cliff, with bending plants, water strokes, and glints |
| `shaders/piece.gdshader` | A cut-out piece that moves: crown, banner, vine, far island, sky |
| `painted/cut_pieces.py` | Cuts a clean painting into those pieces |
| `dead_sols_shapes.gd` | The bird and leaf drawings from Dead Sols |
| `shaders/painted.gdshader` | Projects a painting onto geometry, with live shadow, light, wind, and water |
| `shaders/toon.gdshader` | Flat shading for characters |
| `shaders/ghost.gdshader` | Echo's see-through body |
| `painted/clean_plate.py` | Erases characters and HUD from a mockup |
| `painted/cut_layers.py` | Cuts out the HUD and marks what moves |
| `blender/build_kit.py` | Builds every 3D model (needs `pip install bpy`) |

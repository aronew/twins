extends Node3D
## The islands. Practice has four fixed places. A level is built new each time, a slice at a time, while clouds cover the screen or you are still at home.

const Craft := preload("res://craft.gd"); const Level := preload("res://level.gd"); const Village := preload("res://village.gd"); const Yard := preload("res://yard.gd"); const YARD := preload("res://yard.gdshader"); const LAND := preload("res://land.gdshader"); const GROUND := preload("res://ground.gdshader"); const GRASS := preload("res://grass.gdshader"); const CARPET := preload("res://carpet.gdshader"); const MIST := preload("res://mist.gdshader"); const DISTANT := preload("res://distant.gdshader"); var distant: Array = []   # [material, look]
const FLUID := preload("res://fluid.gdshader"); const Lay := preload("res://lay.gd"); const Works := preload("res://works.gd")
## Colours read from the mockups. The last two have floors that somebody built (yard.gd): floor, joint and carved are theirs, and the first six colours are the grass beside them.
const COURT := 3; const WHARF := 4; const BELL := 5; const Belfry := preload("res://belfry.gd"); const THRONE := 6; const Throne := preload("res://throne.gd"); const RELIC := 7; const Isle := preload("res://isle.gd"); const STORM := 8   # BELL: where Vesper waits. THRONE: where it ends. RELIC: the test island. STORM: where Tempest waits
## The places put together from sculpted pieces, and the script that knows how. See lay.gd.
const SITES := {0: preload("res://meadow.gd"), 1: preload("res://ruins.gd"), STORM: preload("res://storm.gd"), BELL: Belfry, THRONE: Throne, COURT: preload("res://works.gd"), WHARF: preload("res://dock.gd")}
static func dark(l: int) -> bool: return SITES.has(l) or l >= COURT   # is the floor dark? Then everyone gets a paler edge
static func laid(l: int) -> bool: return l == COURT or l == WHARF   # a floor of slabs or planks
const FIELDS := [0, 1, COURT, WHARF]   # the looks a level can have; 2 is home
const LOOKS := [
	{"name": "Amber Meadow", "base": Color("433813"), "lit": Color("674e15"), "deep": Color("20322f"), "soil": Color("3b2c26"), "blade": Color("7a5e18"), "blade2": Color("463f18"), "leaf": Color("c9a62a"), "leaf2": Color("d0406e"), "bark": Color("5b3d5e"), "plant": Color("d0246e"), "stone": Color("7d6690"), "seam": Color("3c2c52"), "inlay": Color("e8a33a"), "carved": Color("ffd257"), "water": [Color("0d587c"), Color("2fb0cc"), Color("daf8f6")],
		"lid": Color("7f6296"), "rock": Color("6a4a83"), "low": Color("33244f"), "gem": Color("f08a14"), "fluid": Color("f0288c"), "haze": Color("a9bdf6"), "top": Color("4f97f0"), "bottom": Color("b9c9f8"), "cloud": Color("f0eefb"), "shade": Color("a4b6f2"), "sun": Color(1.0, .91, .74), "sun_k": .92, "sky": Color(.74, .72, 1.0), "sky_k": .38},
	{"name": "Crimson Ruins", "base": Color("431a33"), "lit": Color("5e2236"), "deep": Color("2a1234"), "soil": Color("402a42"), "blade": Color("762a3c"), "blade2": Color("461a38"), "leaf": Color("d8404a"), "leaf2": Color("f2843e"), "bark": Color("4c3048"), "plant": Color("f07a70"), "stone": Color("8d7a92"), "seam": Color("2c1838"), "inlay": Color("ecd2c4"),
		"lid": Color("bda2a4"), "rock": Color("7c6288"), "low": Color("3c2a62"), "gem": Color("b9f2ea"), "fluid": Color("2fded0"), "haze": Color("bf9cee"), "carved": Color("ff9a78"), "top": Color("8a62da"), "bottom": Color("ffb0b8"), "cloud": Color("ffd6d2"), "shade": Color("cd94e0"), "sun": Color(1.0, .81, .60), "sun_k": 1.20, "sky": Color(.60, .57, 1.0), "sky_k": .48,
		"water": [Color("0c5a70"), Color("35b9bd"), Color("d6fbf4")]},
	{"name": "Home", "base": Color("4b7a2a"), "lit": Color("6a942f"), "deep": Color("2f6030"), "soil": Color("66683a"), "blade": Color("74a03a"), "blade2": Color("35773a"), "leaf": Color("5f9f3a"), "leaf2": Color("d98aa8"), "bark": Color("5e4a52"), "plant": Color("d9cfe6"), "stone": Color("90838e"), "seam": Color("62536a"), "inlay": Color("d08d40"),
		"lid": Color("a3959a"), "rock": Color("8a7d90"), "low": Color("484a70"), "gem": Color("c08cff"), "fluid": Color("5ccdf0"), "haze": Color("a9cdf7"), "top": Color("3f88e8"), "bottom": Color("cfe5fd"), "cloud": Color("ffffff"), "shade": Color("a8cbf8"), "sun": Color(1.0, .95, .84), "sun_k": .84, "sky": Color(.74, .80, 1.0), "sky_k": .44},
	{"name": "Runestone Court", "base": Color("5c2450"), "lit": Color("96405f"), "deep": Color("3a1a46"), "soil": Color("7a4a4a"), "blade": Color("c4585c"), "blade2": Color("8a3060"), "leaf": Color("2f9f9a"), "leaf2": Color("4cae5e"), "bark": Color("4e3350"), "plant": Color("f0a090"), "stone": Color("a79fbe"), "seam": Color("5c4e80"), "inlay": Color("d9ccff"),
		"floor": Color("33235f"), "joint": Color("140b34"), "carved": Color("a994ff"), "lid": Color("5f50b8"), "rock": Color("43349a"), "low": Color("1e1354"), "gem": Color("b9a4ff"), "fluid": Color("8f74ff"), "haze": Color("a48fe6"), "top": Color("7d74e2"), "bottom": Color("ffb9b4"), "cloud": Color("ffdcd8"), "shade": Color("bb93e2"), "sun": Color(1.0, .80, .60), "sun_k": 1.14, "sky": Color(.60, .56, 1.0), "sky_k": .46},
	{"name": "Lantern Wharf", "base": Color("7488d6"), "lit": Color("a3b5f4"), "deep": Color("4f5fbc"), "soil": Color("c0cdfb"), "blade": Color("8ba1ea"), "blade2": Color("667cce"), "leaf": Color("4bb6e6"), "leaf2": Color("7a78f2"), "bark": Color("4a3242"), "plant": Color("c9d6ff"), "stone": Color("8c96dc"), "seam": Color("3c3a86"), "inlay": Color("b4c4ff"),
		"water": [Color("1c56b4"), Color("58aeee"), Color("e8f7ff")], "floor": Color("33223f"), "joint": Color("120a2a"), "carved": Color("7485d8"), "snow": Color("97aaf6"), "lid": Color("7f92ee"), "rock": Color("5148bc"), "low": Color("262072"), "gem": Color("8fd8ff"), "fluid": Color("7fc4ff"), "haze": Color("7f8cf6"), "top": Color("4a48d6"), "bottom": Color("8fa6fb"), "cloud": Color("b6c2ff"), "shade": Color("7880f0"), "sun": Color(.90, .84, 1.0), "sun_k": .86, "sky": Color(.58, .58, 1.0), "sky_k": .46},
	{"name": "The Stormbell", "base": Color("4c5a3f"), "lit": Color("6f7d52"), "deep": Color("2e3a3c"), "soil": Color("5a4c5e"), "blade": Color("6b8a5c"), "blade2": Color("4a6c58"), "leaf": Color("5d8f56"), "leaf2": Color("8f6fc0"), "bark": Color("5a3f4a"), "plant": Color("6f8fd8"), "stone": Color("a08fae"), "seam": Color("1b2a3c"), "inlay": Color("8a6a58"),
		"slate": Color("36475c"), "carved": Color("c9a6ff"), "lid": Color("a08cb0"), "rock": Color("6f4f9c"), "low": Color("35245f"), "gem": Color("9a6cff"), "fluid": Color("62dff2"), "haze": Color("c493d6"), "top": Color("6a55c4"), "bottom": Color("ff9aa8"), "cloud": Color("f2b9d2"), "shade": Color("9674d0"), "sun": Color(1.0, .84, .76), "sun_k": .90, "sky": Color(.70, .64, 1.0), "sky_k": .44},
	{"name": "The Prism Throne", "base": Color("6a5a84"), "lit": Color("8a78a4"), "deep": Color("463a68"), "soil": Color("6a5a80"), "blade": Color("8a6ac0"), "blade2": Color("5e4a94"), "leaf": Color("8f5fc8"), "leaf2": Color("d880c8"), "bark": Color("5a3f5a"), "plant": Color("e87ac8"), "stone": Color("877783"), "floor": Color("5d5078"), "seam": Color("2c2142"), "inlay": Color("c98a34"),
		"lid": Color("a08cb8"), "rock": Color("6a5290"), "low": Color("34225f"), "gem": Color("9a62ff"), "fluid": Color("7fe0f6"), "haze": Color("b28ae8"), "carved": Color("d0a8ff"), "top": Color("5a52cc"), "bottom": Color("ff9cc0"), "cloud": Color("f2b0dc"), "shade": Color("a06cd8"), "sun": Color(1.0, .88, .80), "sun_k": .92, "sky": Color(.72, .66, 1.0), "sky_k": .44},
	{"name": "The Cut Guardian", "base": Color("3c1e38"), "lit": Color("55283a"), "deep": Color("281634"), "soil": Color("382842"), "blade": Color("66303c"), "blade2": Color("3e1c38"), "leaf": Color("d63e44"), "leaf2": Color("f0813e"), "bark": Color("4c3048"), "plant": Color("e8586a"), "stone": Color("6f7ca6"), "seam": Color("281c40"), "inlay": Color("ecd9d2"),
		"lid": Color("a9b2cc"), "rock": Color("6f7ba6"), "low": Color("3a3470"), "gem": Color("b9e8ff"), "fluid": Color("46c6d0"), "haze": Color("b698ee"), "carved": Color("f2603e"), "top": Color("7a60dc"), "bottom": Color("ffb2c6"), "cloud": Color("ffd4da"), "shade": Color("c496e8"), "sun": Color(1.0, .79, .56), "sun_k": 1.22, "sky": Color(.56, .56, 1.0), "sky_k": .50},
	{"name": "Crimson Ruins", "base": Color("431a33"), "lit": Color("5e2236"), "deep": Color("2a1234"), "soil": Color("402a42"), "blade": Color("8a2440"), "blade2": Color("4e1a3a"), "leaf": Color("1f8f8e"), "leaf2": Color("35b39c"), "bark": Color("4a2c44"), "plant": Color("f07a86"), "stone": Color("8d7a92"), "floor": Color("4b3a66"), "seam": Color("1d1234"), "inlay": Color("b0793e"),
		"lid": Color("bda2a4"), "rock": Color("6c5486"), "low": Color("34245c"), "gem": Color("8fe4ff"), "fluid": Color("2fded0"), "haze": Color("a88be2"), "carved": Color("d8485e"), "top": Color("5a48b8"), "bottom": Color("ffa6b0"), "cloud": Color("f6c4d6"), "shade": Color("a87ad4"), "sun": Color(1.0, .82, .64), "sun_k": 1.14, "sky": Color(.60, .57, 1.0), "sky_k": .48,
		"water": [Color("0c5a70"), Color("35b9bd"), Color("d6fbf4")]},
]
## The same place once he has fallen: the storm is gone and the sun is back.
const DAWN := {"top": Color("58acf6"), "bottom": Color("ffc4b0"), "cloud": Color("fff0d8"), "shade": Color("f0b8b0"), "sun": Color(1.0, .92, .72), "sun_k": 1.0, "sky": Color(.86, .80, 1.0), "sky_k": .46}
## isles: middle, half width, half depth, turn. The first is where the fight is. The four diagonals stay clear: that is where the rides leave and arrive.
const PLANS := [
	{"look": 0, "isles": [[Vector2(0, 0), 11.5, 10.5, .0], [Vector2(19.5, -3.5), 4.2, 4.4, .3], [Vector2(-19.5, 2.5), 4.4, 4.2, .1], [Vector2(3.5, -18.2), 4.8, 4.0, .2], [Vector2(-6.0, 18.6), 4.6, 4.2, .4]], "blocks": [[Vector3(-4.6, 0, -4.2), .95], [Vector3(5.4, 0, 3.6), .95], [Vector3(4.2, 0, -5.6), .7]]},
	{"look": 1, "isles": [[Vector2(0, 0), 12.2, 9.6, .5], [Vector2(20.4, 2.0), 4.6, 4.0, .2], [Vector2(-20.6, -1.0), 4.2, 4.6, .5], [Vector2(-3.0, -17.6), 5.2, 3.8, .1], [Vector2(5.5, 17.4), 4.6, 4.2, .3]], "blocks": [[Vector3(-6.4, 0, 3.4), .85], [Vector3(6.6, 0, -3.2), .85], [Vector3(-1.2, 0, -6.0), .85], [Vector3(2.0, 0, 6.4), .7]]},
	{"look": COURT, "isles": [[Vector2(0, 0), 10.6, 10.8, .8], [Vector2(18.8, -1.0), 4.2, 4.6, .6], [Vector2(-18.8, .5), 4.4, 4.4, .2], [Vector2(.5, 19.0), 5.0, 4.2, .2]], "blocks": [[Vector3(-5.4, 0, 2.6), .95], [Vector3(3.6, 0, -4.4), .95]]},
	{"look": WHARF, "isles": [[Vector2(0, 0), 11.4, 10.2, .2], [Vector2(19.6, 3.0), 4.4, 4.2, .1], [Vector2(-19.4, 3.6), 4.6, 4.0, .4], [Vector2(-1.0, -18.4), 5.0, 4.2, .6]], "blocks": [[Vector3(5.8, 0, 1.8), .85], [Vector3(-5.2, 0, -2.4), .85], [Vector3(.6, 0, 5.8), .7], [Vector3(-2.2, 0, -7.0), .7]]},
]
var pools: Array = []; var _glow: ShaderMaterial; var drift_: MeshInstance3D
## A pool of light at the feet of each twin, so you never lose them in the grass.
func _light_up() -> void:
	for c: Color in [Color(.10, .36, 1.0), Color(.50, .22, 1.0)]: var n := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(3.6, 3.6); q.orientation = PlaneMesh.FACE_Y; n.mesh = q; var m := ShaderMaterial.new(); m.shader = preload("res://pool.gdshader"); m.set_shader_parameter("tint", c); m.render_priority = -5; n.material_override = m; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); pools.append([n, m, 0.0])
var A; var areas: Array = []; var places: Array = []; var jobs: Array = []; var level := {}; var stones := {}; var hub := {}; var here := {}; var land: Array = []; var blades: Array = []; var fluids: Array = []; var flows: Array = []; var look := 0; var tint := {}; var far_: Array = []; var storm := 0.0; var maw := 0.0; var morning := 0.0; var dawn := false   # maw: the great storm over the throne. dawn: he is gone, and so is it

func setup(arena) -> void:
	A = arena; var rng := RandomNumberGenerator.new(); rng.seed = 3; var raw := PackedByteArray(); raw.resize(65536); for i in 65536: raw[i] = rng.randi() & 255
	var dots := ImageTexture.create_from_image(Image.create_from_data(256, 256, false, Image.FORMAT_R8, raw)); for s: Shader in [LAND, GROUND, CARPET, MIST, DISTANT, YARD, Isle.WATER, Isle.FALL]: s.set_default_texture_parameter("dots", dots)
	_glow = ShaderMaterial.new(); _glow.shader = preload("res://lamp.gdshader"); _glow.render_priority = -6
	for i in LOOKS.size():
		var L: Dictionary = LOOKS[i]; var m := ShaderMaterial.new(); m.shader = LAND; m.set_shader_parameter("haze", L.haze); land.append(m); if i == RELIC: m.set_shader_parameter("cool", .12)
		var f := ShaderMaterial.new(); f.shader = FLUID; f.set_shader_parameter("color", L.fluid); f.set_shader_parameter("haze", L.haze); fluids.append(f); if i != RELIC: _far(i)   # the test island has its own
	for i in 2: var g := ShaderMaterial.new(); g.shader = GRASS; blades.append(g)
	for i in PLANS.size(): areas.append(_area(i))
	_light_up(); _bits(); tint = (LOOKS[0] as Dictionary).duplicate(); home()

## What home never shows is drawn once behind the first cover, so arriving in a new place does not stutter: every paint there is, lantern light, and what floats in the air.
## [many at once, throws a shadow].
const PAINTS := {"yard": [false, true], "cubes": [true, true], "ivy": [false, true], "cloth": [false, true], "water": [false, false], "fall": [false, false], "shaft": [false, false], "ray": [false, false], "rune": [true, false], "afar": [false, false], "flag": [false, true],
	"relic_open": [true, true], "cubes_open": [true, true], "land_open": [false, true], "ivy_open": [false, true]}
var _warmed: Node3D
func warm(at: Vector3, on: bool) -> void:
	drift_.visible = on
	if on:
		_warmed = stone(WHARF, 5); add_child(_warmed); _warmed.position = at - Vector3(0, 1, 0); (drift_.material_override as ShaderMaterial).set_shader_parameter("focus", at)
		for k: String in PAINTS:
			var m := ShaderMaterial.new(); m.shader = load("res://%s.gdshader" % k); var b := BoxMesh.new(); b.size = Vector3.ONE * .1; b.material = m; var n: GeometryInstance3D
			if PAINTS[k][0]: var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = b; mm.instance_count = 1; mm.set_instance_transform(0, Transform3D()); n = MultiMeshInstance3D.new(); n.multimesh = mm
			else: n = MeshInstance3D.new(); n.mesh = b
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if PAINTS[k][1] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _warmed.add_child(n)
	elif _warmed: _warmed.queue_free(); _warmed = null

## On the way between islands something tall can stand in front of the hero. Then it opens up around them (window.gdshaderinc).
## In a fight nothing does, and paint without a window is quicker to draw, so it is swapped.
const OPEN := {preload("res://relic.gdshader"): preload("res://relic_open.gdshader"), preload("res://cubes.gdshader"): preload("res://cubes_open.gdshader"), preload("res://land.gdshader"): preload("res://land_open.gdshader"), preload("res://ivy.gdshader"): preload("res://ivy_open.gdshader")}
var opened := 0.0   # how much longer
func _see_through(dt: float) -> void:
	var p: Vector3 = A.kit.pos; var was := opened > 0; opened = .6 if _between(p) else maxf(0.0, opened - dt)
	if opened > 0: RenderingServer.global_shader_parameter_set("hero_at", Vector4(p.x, p.y, p.z, 2.6 if A.kit.visible else 0.0))
	if was == (opened > 0): return
	for m: ShaderMaterial in land + Works._skins.values() + Lay._skins.values():
		for q: Shader in OPEN: if m.shader == (q if opened > 0 else OPEN[q]): m.shader = OPEN[q] if opened > 0 else q; break
func _between(p: Vector3) -> bool:
	if not SITES.has(look) or A.flight.busy(): return false
	for a: Dictionary in places if A.run_.on else [here]: if Geometry2D.is_point_in_polygon(Vector2(p.x, p.z) - a.at, a.polys[0]): return false
	return true

## Snow in the wharf, light rising from the stones of the court.
var dusk := 0.0; var drift_much := 0.0; var drift_look := 0
func _bits() -> void:
	var g := RandomNumberGenerator.new(); g.seed = 5; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 150: var col := Color(g.randf(), g.randf(), g.randf(), g.randf()); for v: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]: st.set_color(col); st.set_uv(v); st.add_vertex(Vector3(v.x - .5, v.y - .5, 0))
	drift_ = MeshInstance3D.new(); drift_.mesh = st.commit(); drift_.custom_aabb = AABB(Vector3.ONE * -9999, Vector3.ONE * 19998); var m := ShaderMaterial.new(); m.shader = preload("res://drift.gdshader"); m.render_priority = -4; drift_.material_override = m; drift_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; drift_.visible = false; add_child(drift_)

## The practice ground.
func home() -> void:
	hide_all()
	place(areas[0], Vector2.ZERO); enter(areas[0]); tint = (LOOKS[0] as Dictionary).duplicate()

## Aurelion's throne on its own, for practice. It is built behind the clouds the first time somebody asks for it.
var alone := {}
func throne() -> void:
	if alone.is_empty(): alone = _begin(Level._court("aurelion"), 91); jobs.append_array(alone.todo); alone.erase("todo")
	hide_all(); place(alone, Vector2.ZERO); enter(alone)

## The test island: how good can one place look? Built the same way, the first time.
var relic := {}
func isle() -> void:
	if relic.is_empty(): relic = _begin(Isle.plan(RELIC), 77); jobs.append_array(relic.todo); relic.erase("todo")
	hide_all(); place(relic, Vector2.ZERO); enter(relic)

func place(a: Dictionary, at: Vector2) -> void: a.at = at; a.node.position = Vector3(at.x, 0, at.y); a.node.visible = true

## Stand here from now on: this is the ground, these are the edges, these are the things in the way.
func enter(a: Dictionary) -> void:
	here = a; look = a.look; dawn = false; if A.echo and A.echo.rig: for m: ShaderMaterial in A.echo.rig.mats.values(): m.set_shader_parameter("rim", Color(.70, .72, 1.0) if dark(look) else A.echo.rig.rim)   # Echo is dark: on a dark floor they need a paler edge
	var deep: bool = look == RELIC; A.sun.rotation_degrees = sun_of(look); A.Rig.daylight = sun_of(look); var pair := two(look); A.sun2.light_energy = NIGHT; if pair.size(): A.sun2.rotation_degrees = pair[1]; A.sun2.light_color = pair[2]; A.sun2.light_energy = pair[3]
	A.cam.far = 330.0 if deep else 260.0 if SITES.has(look) else 180.0; A.sky.position.z = -310.0 if deep else -240.0 if SITES.has(look) else -160.0; fit_sky()   # you see much farther there
	A.islands.clear(); A.outline.clear(); A.blocks.clear(); A.home = Vector3(a.at.x, 0, a.at.y)
	A.boxes.clear()
	for q: Array in a.lobes + a.isles.slice(1): A.outline.append([q[0] + a.at, q[1], q[2], q[3]])
	for p: PackedVector2Array in a.polys: A.add_island(Level.moved(p, a.at))
	for b: Array in a.blocks: A.blocks.append([b[0] + A.home, b[1]])

## The painted sky always fills the picture, whatever the lens.
func fit_sky() -> void: A.sky.scale = Vector3.ONE * (1.95 if look == RELIC else 1.5 if SITES.has(look) else 1.0) / A.nearer()

## The places with two lights: where the low warm sun stands, and where the cool one comes from on the other side, its colour and its strength.
static func two(l: int) -> Array:
	if l == RELIC: return [Isle.SUN, Isle.SUN2, Isle.SUN2_C, Isle.SUN2_K]
	if SITES.has(l): var s: GDScript = SITES[l]; return [s.SUN, s.SUN2, s.SUN2_C, s.SUN2_K]
	return []
static func sun_of(l: int) -> Vector3: var q := two(l); return q[0] if q.size() else Vector3(-44, -38, 0)
const NIGHT := .0001   # as good as dark
func second() -> float: var q := two(look); return q[3] if q.size() else NIGHT

func only(a: Dictionary) -> void: for o in areas: if o != a: o.node.visible = false
## Two places to go next, never the one you are in, and never two that look alike.
func ahead() -> Array:
	var out: Array = areas.filter(func(a: Dictionary) -> bool: return a != here); out.shuffle(); return [out[0], out[1] if out[1].look != out[0].look else out[2]]

## Where the edge of a place's big island is, going out from its middle.
func rim(a: Dictionary, d: Vector3) -> Vector3:
	var p: Vector2 = a.at + Vector2(d.x, d.z) * Level.reach(a.polys[0], Vector2(d.x, d.z).angle()); return Vector3(p.x, 0, p.y)
## A spot over there with nothing standing on it.
func push_clear(a: Dictionary, p: Vector3) -> Vector3:
	for b: Array in a.blocks: var c: Vector3 = b[0] + Vector3(a.at.x, 0, a.at.y); var d := p - c; if d.length() < b[1] + 1.4: p = c + d.normalized() * (b[1] + 1.4)
	return p

static func shape(c: Vector2, rx: float, rz: float, turn: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in 8: var a := TAU * (i + .5) / 8 + turn * .3; p.append(c + Vector2(cos(a) * rx, sin(a) * rz))
	return p

# --- building

func _area(i: int) -> Dictionary:
	var a := _begin(Level.wider(PLANS[i]), 11 + i * 7); while a.todo.size(): a.todo.pop_front().call()
	return a

## Everything it takes to build one place, as a list of small jobs.
func _begin(P: Dictionary, seed_: int) -> Dictionary:
	var L: Dictionary = LOOKS[P.look]; var node := Node3D.new(); node.visible = false; add_child(node); var c := Craft.new(seed_); var grass: Array = []; var polys: Array = []; var todo: Array = []; var pieces: Array = []
	for k in P.isles.size(): var q: Array = P.isles[k]; polys.append(P.main if k == 0 and P.has("main") else shape(q[0], q[1], q[2], q[3]))
	if P.look == THRONE: todo = Throne.jobs(self, node, L, land[THRONE], pieces); return {"look": P.look, "isles": P.isles, "lobes": P.lobes, "polys": polys, "blocks": P.blocks, "node": node, "at": Vector2.ZERO, "todo": todo, "pieces": pieces}
	if P.look == RELIC: return {"look": P.look, "isles": P.isles, "lobes": P.lobes, "polys": polys, "blocks": P.blocks, "node": node, "at": Vector2.ZERO, "todo": Isle.jobs(self, node, L, RELIC)}
	for k in P.isles.size():
		var q: Array = P.isles[k]; var poly: PackedVector2Array = polys[k]; todo.append(func() -> void: _top(node, poly, q[0], P.look, k == 0, P.get("court", Vector2.ZERO)); if k > 0 or P.look in [2, STORM]: _tufts(c, poly, q[0], grass, L, k == 0 and not P.has("home"), P.blocks, P.has("court"))); todo.append(func() -> void: _rock(c, poly, q[0], L, k == 0 or P.has("home"), 1.0, WHARF if P.look == WHARF and k == 0 else COURT if SITES.has(P.look) else 0))
	if SITES.has(P.look): todo.append_array(SITES[P.look].jobs(self, c, node, P, L, polys[0], grass, seed_)); todo.append(_finish.bind(c, node, grass, P.look, polys)); return {"look": P.look, "isles": P.isles, "lobes": P.get("lobes", [P.isles[0]]), "polys": polys, "blocks": P.blocks, "node": node, "at": Vector2.ZERO, "todo": todo}
	for q: Array in P.bridges: polys.append(Village.bridge_poly(q))   # home
	todo.append_array(Village.jobs(self, c, node, P, L))
	todo.append(_finish.bind(c, node, grass, P.look, polys))
	return {"look": P.look, "isles": P.isles, "lobes": P.get("lobes", [P.isles[0]]), "polys": polys, "blocks": P.blocks, "node": node, "at": Vector2.ZERO, "todo": todo}

## All of it becomes one thing to draw, with its grass and its lights.
func _finish(c: RefCounted, node: Node3D, grass: Array, l: int, polys: Array) -> void:
	var m := MeshInstance3D.new(); m.mesh = c.done(); m.material_override = land[l]; node.add_child(m); if grass.size(): _grass(node, grass)
	Yard.shine(node, c.lamps, polys, _glow)

# --- a level

## Start building a level. The one before it goes away.
func begin(plan: Dictionary) -> void:
	leave_level(); level = plan; for i in Level.STONES.size(): jobs.append(_stock.bind(plan.look, i))
	for q: Dictionary in plan.nodes: var a := _begin(q.plan, plan.seed + q.i * 31); place(a, q.at); a.node.visible = false; q.area = a; places.append(a); jobs.append_array(a.todo); a.erase("todo")
func leave_level() -> void:
	jobs.clear(); level = {}
	for a in places: a.node.queue_free()
	places.clear()
## Do some of the building. Says when all of it is done.
func work(ms: float) -> bool:
	var until := Time.get_ticks_usec() + ms * 1000.0
	while jobs.size() and Time.get_ticks_usec() < until: jobs.pop_front().call()
	return jobs.is_empty()
func show_level() -> void: hide_all(); for a in places: a.node.visible = true
func hide_all() -> void: for a in areas + places + ([hub] if hub.size() else []) + ([alone] if alone.size() else []): a.node.visible = false

## Eight stepping stones in the colours of a place, built once and used again and again.
func _stock(l: int, i: int) -> void:
	if stones.has([l, i]): return
	var L: Dictionary = LOOKS[l]; var q: Array = Level.STONES[i]; var poly := shape(Vector2.ZERO, q[0], q[1], q[2]); var c := Craft.new(200 + l * 20 + i); var grass: Array = []; var n := Node3D.new(); _top(n, poly, Vector2.ZERO, l, false, Vector2.ZERO, true); _rock(c, poly, Vector2.ZERO, L, false, .62 if i < 5 else .85, l if laid(l) else 0) if not SITES.has(l) else null; if not laid(l): _tufts(c, poly, Vector2.ZERO, grass, L, false, [])
	if SITES.has(l): SITES[l].stone(c, n, i, q, L)
	if i >= 5 and not SITES.has(l): c.cluster(Vector3(-q[0] * .62, 0, -q[2] * .3 - q[1] * .55), .9, L.gem, 4)
	_finish(c, n, grass, l, [poly]); stones[[l, i]] = n
func _notification(what: int) -> void: if what == NOTIFICATION_PREDELETE: for n: Node3D in stones.values(): if is_instance_valid(n): n.free()   # the patterns stand in nobody's scene
func stone(l: int, v: int) -> Node3D:
	_stock(l, v); return stones[[l, v]].duplicate()

## built: a floor of slabs or planks, where the look has one. Otherwise it is a meadow.
func _top(node: Node3D, poly: PackedVector2Array, mid: Vector2, l: int, main: bool, court := Vector2.ZERO, built := false) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in poly.size():
		var a := poly[i]; var b := poly[(i + 1) % poly.size()]
		for v: Vector2 in [mid, a, b]: st.set_normal(Vector3.UP); st.set_uv(Vector2(0.0 if v == mid else 1.0, 0)); st.add_vertex(Vector3(v.x - mid.x, 0, v.y - mid.y))
	var n := MeshInstance3D.new(); n.mesh = st.commit(); var m := ShaderMaterial.new(); m.shader = GROUND; built = laid(l) and (main or built)
	for k in ["base", "lit", "deep", "soil", "stone", "seam", "inlay"]: m.set_shader_parameter(k, LOOKS[l][k])
	m.set_shader_parameter("kind", 2 if court.x > 0 else SITES[l].FLOOR if SITES.has(l) and main else 0); if court.x > 0: m.set_shader_parameter("court", court); m.set_shader_parameter("stone", LOOKS[l].get("floor", LOOKS[l].stone)); m.set_shader_parameter("seam", LOOKS[l].seam); m.set_shader_parameter("inlay", LOOKS[l].inlay)
	if l == BELL: m.set_shader_parameter("kind", 5); m.set_shader_parameter("stone", LOOKS[l].slate); m.set_shader_parameter("seam", LOOKS[l].seam); m.set_shader_parameter("inlay", LOOKS[l].inlay); m.set_shader_parameter("wet", Level.PUDDLES)
	if built: m = ShaderMaterial.new(); m.shader = YARD; m.set_shader_parameter("kind", l); m.set_shader_parameter("stone", LOOKS[l].floor); m.set_shader_parameter("seam", LOOKS[l].joint); m.set_shader_parameter("inlay", LOOKS[l].carved); for k in ["base", "lit", "deep"]: m.set_shader_parameter(k, LOOKS[l][k])
	if built: m.set_shader_parameter("turn", Yard.turn(poly, l)); m.set_shader_parameter("sign_", 1.0 if main else 0.0)
	n.material_override = m; n.position = Vector3(mid.x, 0, mid.y); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(n)
	if court.x <= 0 and not built: _carpet(node, poly, mid, l, main)
	if SITES.has(l) and main and court.x > 0: m.set_shader_parameter("paint", Isle.paint()); node.set_meta("floor", [m])
	elif SITES.has(l) and main and not built: m.set_shader_parameter("paint", Isle.paint()); m.set_shader_parameter("bare", .55); node.set_meta("floor", [m, carpets[-1][1]]); carpets[-1][1].set_shader_parameter("bare", .55); if SITES[l].FLOOR == 10: carpets[-1].append(m)   # rings in the stream, where somebody stands
	if main: _shade(node, poly, l)

## The rock under an island: rings that jut in and out and narrow to a point, with cut columns standing along the rim.
func _rock(c: RefCounted, poly: PackedVector2Array, mid: Vector2, L: Dictionary, main: bool, deep := 1.0, yard := 0) -> void:
	var rim: Array = []
	for i in poly.size(): var a := poly[i]; var b := poly[(i + 1) % poly.size()]; var per := maxi(1, roundi(a.distance_to(b) / (1.75 if main else 1.2))); for k in per: rim.append(a.lerp(b, float(k) / per))
	var n := rim.size(); var size_ := (poly[0] - mid).length(); var levels := [[.004, 1.0], [-.16, 1.045], [-1.5, 1.05], [-4.2, .94], [-7.6, .70], [-11.0, .38], [-14.5, .06]] if main else [[.004, 1.0], [-.14, 1.07], [-1.2, 1.08], [-3.0, .92], [-5.4 * deep, .60], [-8.4 * deep, .08]]; var rows: Array = []
	if yard == WHARF: levels = [[-1.25, .72], [-1.40, 1.10], [-2.5, 1.13], [-5.2, .98], [-8.6, .70], [-12.0, .36], [-15.0, .06]] if main else [[-.62, .5], [-.74, .92], [-1.6, .94], [-3.0, .80], [-5.0 * deep, .52], [-7.6 * deep, .08]]   # under a deck the rock is lower and wider, with snow on it
	if yard == COURT: levels = [[.004, 1.0], [-.12, 1.008], [-.75, .985], [-1.0, .86], [-7.0, .60], [-11.0, .34], [-14.5, .06]] if main else [[.004, 1.0], [-.12, 1.01], [-.7, .98], [-.9, .78], [-5.0, .50], [-7.4, .08]]   # only the thickness of the floor: the cubes round it are the rock (works.gd)
	for j in levels.size():
		var row: Array = []
		for i in n: var o: Vector2 = rim[i] - mid; var jag: float = 0.0 if j == 0 or yard == COURT and j < 4 else c.r(-.045, .055) * (1.0 + j * .5) + (.05 if (i / 2) % 2 == 0 and j > 1 and j < 5 else 0.0); var q: Vector2 = mid + o * (levels[j][1] + jag) + o.normalized() * (c.r(.1, .5) if j == 1 and yard != COURT else 0.0); row.append(Vector3(q.x, levels[j][0] + (0.0 if j == 0 else c.r(-.16, .16) * size_ * .05 * j), q.y))
		rows.append(row)
	for j in levels.size() - 1:
		for i in n:
			var k := (i + 1) % n; var a: Vector3 = rows[j][i]; var out := Vector3(a.x - mid.x, 0, a.z - mid.y).normalized(); var col: Color = L.lid if j == 0 else (L.rock as Color).lerp(L.low, clampf((j - 1) * .24, 0, 1)); out += Vector3.UP * (3.0 if j == 0 else 0.0)
			if yard == COURT and j == 0: col = (L.get("floor", L.soil) as Color).lightened(.10)
			if j > 0: col = col.lightened(.12) if (i / 2) % 2 == 0 else col.darkened(.10)
			c.tri(a, rows[j][k], rows[j + 1][i], c.tone(col, .08), out, 0.0, Vector3.ONE); c.tri(rows[j][k], rows[j + 1][k], rows[j + 1][i], c.tone(col, .08), out, 0.0, Vector3.ONE)
	if yard == COURT: return
	if yard == WHARF and not main: return
	# the columns. Low in front, so they never hide anyone; taller at the back
	var step := 1 if main else 2
	for i in range(0, n, step):
		if c.r(0, 1) < .22: continue
		var o: Vector2 = (rim[i] - mid).normalized(); var back := o.y < -.35; var rad: float = c.r(.55, 1.05) * (1.0 if main else .8); var p: Vector2 = rim[i] + o * rad * .72; var top: float = c.r(.10, .75) if back else c.r(-.75, -.06); if yard: p = rim[i] * 1.10; top = c.r(-2.0, -1.0)
		c.column(Vector3(p.x, 0, p.y), rad, top, c.r(-4.6, -2.4), 5 + c.rng.randi() % 3, c.r(.62, .9), L.lid, L.rock, L.low)
		if c.r(0, 1) < .5 and not yard: var p2: Vector2 = rim[i] + o * rad * 1.9 + o.orthogonal() * c.r(-.6, .6); c.column(Vector3(p2.x, 0, p2.y), rad * .7, top - c.r(.5, 1.6), -5.0, 6, .7, L.lid.lerp(L.rock, .4), L.rock, L.low)

func _tufts(c: RefCounted, poly: PackedVector2Array, mid: Vector2, out: Array, L: Dictionary, main: bool, blocks: Array, court := false) -> void:
	if court:   # only outside the stones
		for k in 420: var a: float = c.r(0, TAU); var p: Vector2 = Vector2.from_angle(a) * Level.reach(poly, a) * float(c.r(1.055, 1.13)); var s: float = c.r(.8, 1.5) * (1.0 if p.y < 3 else .7); out.append([Vector3(p.x, -.22, p.y), s, L.blade if c.r(0, 1) < .6 else L.blade2 if c.r(0, 1) < .85 else L.plant])
		return
	for i in poly.size():   # a thick, uneven fringe along the edge
		var a := poly[i]; var b := poly[(i + 1) % poly.size()]; var n := int(a.distance_to(b) / .34)
		for k in n:
			if sin(k * .55 + i * 2.0) > -.25 or c.r(0, 1) < .3: continue
			var p := a.lerp(b, (k + c.r(-.4, .4)) / n); p = mid + (p - mid) * c.r(.945, 1.01); var s: float = c.r(.75, 1.35) * (1.0 if (p - mid).y < 2 else .72); out.append([Vector3(p.x, -.02, p.y), s, L.blade if c.r(0, 1) < .6 else L.blade2])
			if c.r(0, 1) < .06: out.append([Vector3(p.x, -.02, p.y), s * 1.15, L.plant])
	if not main: return
	for k in 7:   # and a few low clumps inside, where they are not in the way
		var a: float = c.r(0, TAU); var d: float = c.r(.42, .88); var q := mid + Vector2.from_angle(a) * (Level.reach(poly, a) - 1.2) * d
		for j in 5: var p := q + Vector2(c.r(-.8, .8), c.r(-.5, .5)); out.append([Vector3(p.x, -.02, p.y), c.r(.40, .66), L.plant if k % 3 == 0 else L.blade if c.r(0, 1) < .5 else L.blade2])
	for b: Array in blocks:
		for j in 9: var a: float = TAU * j / 9 + c.r(-.2, .2); out.append([b[0] + Vector3(cos(a), 0, sin(a)) * b[1] * c.r(1.0, 1.25), c.r(.5, .85), L.blade if j % 3 else L.plant])

## The shadow of big trees, and in the ruins of a great broken wheel. Drawn flat, high up toward the sun, so what falls on the floor has exactly the shape laid out here. It comes in from two sides and leaves most of the middle in the light.
func _shade(node: Node3D, poly: PackedVector2Array, l: int) -> void:
	var g := RandomNumberGenerator.new(); g.seed = hash(poly.size()) + int(absf(poly[0].x) * 977.0) + int(absf(poly[0].y) * 131.0); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var up: Vector3 = Basis.from_euler(sun_of(l) * PI / 180.0).z; var tall := 11.0; var off := Vector3(up.x, up.y, up.z) * (tall / up.y); var n := [0]
	var patch := func(p: Vector2, r: float, sway: float) -> void:
		var k := 8 + g.randi() % 4; var pts: Array = []; var turn_ := g.randf() * TAU; var long := g.randf_range(.72, 1.0); for i in k * 2: pts.append(p + (Vector2.from_angle(TAU * i / (k * 2.0) + g.randf_range(-.13, .13)) * r * (g.randf_range(.88, 1.10) if i % 2 == 0 else g.randf_range(.76, .94)) * Vector2(1, long)).rotated(turn_))
		for i in pts.size(): for v: Vector2 in [p, pts[i], pts[(i + 1) % pts.size()]]: st.set_uv(Vector2(sway, p.x)); st.add_vertex(Vector3(v.x, 0, v.y))
		n[0] += 1
	var bar := func(a: Vector2, b: Vector2, w0: float, w1: float) -> void:
		var o := (b - a).normalized().orthogonal(); for v: Vector2 in [a - o * w0, a + o * w0, b + o * w1, a - o * w0, b + o * w1, b - o * w1]: st.set_uv(Vector2(0, 0)); st.add_vertex(Vector3(v.x, 0, v.y))
	var first := g.randf_range(2.2, 3.6)
	for t in 3:
		var a: float = first + [0.0, 2.3, 4.0][t] + g.randf_range(-.3, .3); var R := Level.reach(poly, a); var d := Vector2.from_angle(a); var root := d * (R + 2.5); var top := d * R * ([.62, .74, .80][t] as float); var side := d.orthogonal()
		if l == COURT and t == 0:   # one great gear, somewhere above, that you never see
			var c := d * R * .74; var rad := R * .56; var turn := g.randf() * TAU
			for i in 36: var p := Vector2.from_angle(turn + TAU * i / 36.0); var q := Vector2.from_angle(turn + TAU * (i + 1) / 36.0); bar.call(c + p * rad, c + q * rad, rad * .13, rad * .13)
			for i in 14: if not i in [4, 5]: var p := Vector2.from_angle(turn + TAU * i / 14.0); bar.call(c + p * rad * 1.08, c + p * rad * 1.30, rad * .115, rad * .075)
			for i in 6: if i != 1: var p := Vector2.from_angle(turn + TAU * i / 6.0); bar.call(c + p * rad * .2, c + p * rad * .92, rad * .10, rad * .07)
			patch.call(c, rad * .27, 0.0); continue
		if l == COURT and t == 1:   # blocks in the air
			var u := Vector2.from_angle(PI * .25 + g.randf_range(-.12, .12)); for i in 4: var s := g.randf_range(.6, 1.5); var e := d * R * .80 + (side * g.randf_range(-.42, .42) + d * g.randf_range(-.26, .20)) * R; bar.call(e - u * s, e + u * s, s * .72, s * .72)
			continue
		if l == WHARF and t < 2:   # pines, and a rope of flags
			for i in 2:
				var foot := d * (R + 1.0) + side * (i * 4.4 - 2.2); var to := (-d + side * g.randf_range(-.25, .25)).normalized(); var h := R * g.randf_range(.62, .86); for m in 6: bar.call(foot + to * h * m / 6.4, foot + to * h * (m + 1.5) / 6.4, h * .27 * (1.06 - m / 6.4), h * .27 * (.62 - m / 11.0))
			continue
		if l == WHARF:
			var a0 := d * R + side * R * .9; var a1 := d * R * .55 - side * R * .8; var last := a0
			for i in 15:
				var u := (i + 1) / 15.0; var p := a0.lerp(a1, u) - d * sin(u * PI) * 1.6; bar.call(last, p, .05, .05); if i % 2 == 0: var o := (p - last).normalized().orthogonal(); bar.call(p, p + o * .95, .34, .02)
				last = p
			continue
		if l in [1, STORM] and t == 1:   # the wheel
			var c := d * R * .80; var rad := R * .42; var turn := g.randf_range(0, TAU)
			for i in 26:
				if i in [9, 10, 11]: continue
				var p := Vector2.from_angle(turn + TAU * i / 26.0); var q := Vector2.from_angle(turn + TAU * (i + 1) / 26.0); bar.call(c + p * rad, c + q * rad, .34, .34)
				if i % 2 == 0: bar.call(c + p * rad, c + p * (rad + .75), .36, .28)
			for i in 6: if i != 2: bar.call(c, c + Vector2.from_angle(turn + TAU * i / 6.0) * rad, .20, .13)
			patch.call(c, .75, 0.0); continue
		bar.call(root, top, .55, .22)
		for i in [15, 11, 8][t]:
			var e: Vector2 = top + d * g.randf_range(-.24, .42) * R + side * g.randf_range(-.48, .48) * R; var r := g.randf_range(.75, 1.75); patch.call(e, r, 1.0); if i % 3 == 0: bar.call(top + d * R * .1, e, .16, .06)
			for m in 2: patch.call(e + Vector2.from_angle(g.randf() * TAU) * r * g.randf_range(1.1, 1.6), g.randf_range(.22, .5), 1.6)
	var node_ := MeshInstance3D.new(); node_.mesh = st.commit(); if not _leafy: _leafy = ShaderMaterial.new(); _leafy.shader = preload("res://canopy.gdshader")
	node_.material_override = _leafy; node_.position = off; node_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; node.add_child(node_)
var _leafy: ShaderMaterial

## A square of grass, four by four: about five hundred blades, the ones at the back first. Every island is covered with copies of it.
const TILE := 4.0
static var _square: Array = []
static func _grass_square(thin := false) -> Mesh:
	if _square.size(): return _square[1 if thin else 0]
	var rng := RandomNumberGenerator.new(); rng.seed = 8
	for step: float in [.165, .25]:
		var v := PackedVector3Array(); var a := PackedVector2Array(); var b := PackedVector2Array(); var ix := PackedInt32Array(); var n := int(TILE / step)
		for j in n:
			for i in n:
				var root := Vector2((i + rng.randf()) * TILE / n, (j + rng.randf()) * TILE / n) - Vector2.ONE * TILE * .5; var tall := rng.randf_range(.24, .46) * (1.0 if step < .2 else 1.25); var w := rng.randf_range(.036, .060) * (1.0 if step < .2 else 1.4); var lean := rng.randf_range(-.16, .16); var cut := rng.randf_range(.66, .84); var k := rng.randf(); var o := v.size()
				for q: Vector3 in [Vector3(-w, 0, 0), Vector3(w, 0, 0), Vector3(lean + w * .75, tall * (cut if lean < 0 else 1.0), .04), Vector3(lean - w * .75, tall * (1.0 if lean < 0 else cut), .04)]: v.append(Vector3(root.x, 0, root.y) + q); a.append(root); b.append(Vector2(0.0 if q.y == 0 else 1.0, k))
				ix.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
		var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_TEX_UV] = a; arr[Mesh.ARRAY_TEX_UV2] = b; arr[Mesh.ARRAY_INDEX] = ix; var up := PackedVector3Array(); up.resize(v.size()); up.fill(Vector3.UP); arr[Mesh.ARRAY_NORMAL] = up
		var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); _square.append(m)
	return _square[1 if thin else 0]

## Grass all over an island. The blades themselves know where the edge is, where the paving lies and where the ground is worn.
var carpets: Array = []; var thin := false
func _carpet(node: Node3D, poly: PackedVector2Array, mid: Vector2, l: int, main: bool) -> void:
	var L: Dictionary = LOOKS[l]; var own := PackedVector2Array(); for v in poly: own.append(v - mid)
	var edge := PackedFloat32Array(); for i in 64: edge.append(Level.reach(own, TAU * i / 64.0))
	var box := Rect2(own[0], Vector2.ZERO); for v in own: box = box.expand(v)
	box = box.grow(.4); var at: Array = []; var nx := ceili(box.size.x / TILE); var nz := ceili(box.size.y / TILE); var c0 := box.get_center() - Vector2(nx - 1, nz - 1) * TILE * .5
	for j in nz: for i in nx: var q := c0 + Vector2(i, j) * TILE; var far := maxf(0, q.length() - TILE * .71); if far < Level.reach(own, q.angle()) + 1.0: at.append(q)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = _grass_square(thin); mm.instance_count = at.size()
	for i in at.size(): mm.set_instance_transform(i, Transform3D(Basis(), Vector3(at[i].x, 0, at[i].y))); mm.set_instance_custom_data(i, Color(at[i].x, at[i].y, 0, 0))
	var m := ShaderMaterial.new(); m.shader = CARPET; m.set_shader_parameter("edge", edge); m.set_shader_parameter("kind", SITES[l].FLOOR if SITES.has(l) and main else 0); m.set_shader_parameter("tall", 1.0 if main else .8)
	for k in ["base", "lit", "deep", "soil", "blade", "blade2"]: m.set_shader_parameter(k, L[k])
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = m; n.position = Vector3(mid.x, 0, mid.y); n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(n); carpets.append([weakref(n), m, mm])

static var _tuft: Mesh
func _blade_mesh() -> Mesh:
	if _tuft: return _tuft
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rng := RandomNumberGenerator.new(); rng.seed = 4
	for i in 7:
		var a := -1.15 + 2.3 * i / 6.0 + rng.randf_range(-.12, .12); var h := (.92 - absf(a) * .32) * rng.randf_range(.8, 1.1); var tip := Vector3(sin(a) * h * .75, cos(a) * h, rng.randf_range(-.18, .22)); var root := Vector3(sin(a) * .14, 0, tip.z * .3); var w := Vector3(.062, 0, 0); var mid := root.lerp(tip, .55) + Vector3(-sin(a) * .05, .05, 0); var k := rng.randf_range(.88, 1.08)
		for v: Array in [[root - w, 0], [mid - w * .8, .55], [mid + w * .8, .55], [root - w, 0], [mid + w * .8, .55], [root + w, 0], [mid - w * .8, .55], [tip, 1], [mid + w * .8, .55]]: st.set_color(Color(k, k, k)); st.set_uv(Vector2(0, v[1])); st.set_normal(Vector3.UP); st.add_vertex(v[0])
	_tuft = st.commit(); return _tuft

func _grass(node: Node3D, list: Array) -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = _blade_mesh(); mm.instance_count = list.size(); var i := 0
	for q: Array in list: var s: float = q[1]; mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, sin(i * 12.9) * .5).scaled(Vector3(s, s, s)), q[0])); mm.set_instance_color(i, q[2]); i += 1
	var n := MultiMeshInstance3D.new(); n.multimesh = mm; n.material_override = blades[0]; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(n)

func _crate(c: RefCounted, p: Vector3, s: float, turn: float) -> void:
	var b := Basis(Vector3.UP, turn); var teal := Color("3f8291"); var dark := Color("4a3c5c"); c.slab(p, Vector3(s * .94, s * .90, s * .94), b, dark, .0, .06); c.slab(p + Vector3(0, s * .47, 0), Vector3(s * .82, s * .10, s * .82), b, teal, .0, .25)
	for x: float in [-1, 1]: for z: float in [-1, 1]: c.slab(p + b * Vector3(x, 0, z) * s * .45, Vector3(s * .16, s * 1.04, s * .16), b, Color("6b5a80"), .0, .2)
	for y: float in [-1, 1]: for k: float in [-1, 1]: c.slab(p + b * Vector3(0, y * s * .46, k * s * .46), Vector3(s * .84, s * .12, s * .12), b, Color("6b5a80"), .0, .2); c.slab(p + b * Vector3(k * s * .46, y * s * .46, 0), Vector3(s * .12, s * .12, s * .84), b, Color("6b5a80"), .0, .2)
	for k: float in [0, 1]: c.slab(p + b * Vector3(k * s * .485, -s * .02, (1 - k) * s * .485), Vector3(s * (.62 - .58 * k), s * .10, s * (.04 + .58 * k)), b, Color("ffb52e"), .0, .1, .75)

## A ledge outside the edge, standing on its own columns. Gives the place on top of it.
func _ledge(c: RefCounted, main: PackedVector2Array, a: float, out: float, rad: float, top: float, L: Dictionary) -> Vector3:
	var p := Vector2.from_angle(a) * (Level.reach(main, a) + out + (.7 if L.has("floor") else 0.0))
	c.column(Vector3(p.x, 0, p.y), rad, top, -7.5, 9, .45, L.snow if L.has("snow") else L.lid.lerp(L.base, .55), L.rock, L.low, .10)
	for i in 7: var b: float = TAU * i / 7.0 + c.r(-.2, .2); c.column(Vector3(p.x + cos(b) * rad * .92, 0, p.y + sin(b) * rad * .92), c.r(.5, .95), top + (c.r(.0, .5) if sin(b) < .2 else c.r(-.6, -.1)), c.r(-5, -3), 6, .7, L.lid, L.rock, L.low)
	return Vector3(p.x, top, p.y)





func _tank(c: RefCounted, p: Vector3, s: float, L: Dictionary) -> void:
	var teal := Color("3a7f90"); var lit := Color("5fb0bd"); var dark := Color("37435e"); var amber := Color("e8820c"); var hot := Color("ffb52a")
	c.turned(p, [[0, 0, dark], [2.25 * s, 0, dark], [2.3 * s, .55, teal], [1.95 * s, .85, lit], [1.95 * s, 1.0, dark], [1.62 * s, 1.05, dark], [1.60 * s, 1.1, amber, .22], [1.66 * s, 1.8, hot, .22], [1.60 * s, 2.6, amber, .22], [1.68 * s, 3.4, hot, .22], [1.60 * s, 4.1, dark], [1.95 * s, 4.2, dark], [2.05 * s, 4.75, teal], [1.7 * s, 5.1, lit], [.9 * s, 5.25, teal], [0, 5.3, teal]], 10, .2)
	for i in 5: var a := .3 + TAU * i / 5; var o := Vector3(cos(a), 0, sin(a)); c.slab(p + o * 1.72 * s + Vector3(0, 2.6, 0), Vector3(.24, 3.2, .24), Basis(Vector3.UP, -a), dark, .0, .2); c.slab(p + o * 2.12 * s + Vector3(0, .40, 0), Vector3(.40, .92, .95), Basis(Vector3.UP, -a), teal, .0, .15); c.slab(p + o * 2.36 * s + Vector3(0, .36, 0), Vector3(.06, .14, .6), Basis(Vector3.UP, -a), Color("ffb52e"), .0, .1, .8); c.slab(p + o * 1.95 * s + Vector3(0, 4.55, 0), Vector3(.42, .8, .9), Basis(Vector3.UP, -a), teal, .0, .15)
	for side: float in [-1, 1]:
		c.pipe([p + Vector3(side * 1.9, .9, .6), p + Vector3(side * 2.9, .95, .9), p + Vector3(side * 3.25, .55, 1.0), p + Vector3(side * 3.35, -1.8, 1.1)], [.34, .34, .34, .34], teal, 8); c.turned(p + Vector3(side * 3.32, -.35, 1.06), [[.35, -.16, dark], [.44, -.12, Color("ffb52e"), .8], [.44, .12, Color("ffb52e"), .8], [.35, .16, dark]], 8)



func _fall(node: Node3D, p: Vector3, wide: float, l: int) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var rows: Array = []
	for i in 9: var k := i / 8.0; var out := 1.15 + sin(minf(k * 5, 1) * PI * .5) * .75; rows.append([Vector3(0, -.05 - 14.0 * k * k - .4 * k, out if i else .30), k])
	for i in 8: for v: Array in [[i, 0], [i + 1, 0], [i + 1, 1], [i, 0], [i + 1, 1], [i, 1]]: var q: Array = rows[v[0]]; st.set_uv(Vector2(v[1], q[1])); st.set_normal(Vector3.BACK); st.add_vertex(q[0] + Vector3((v[1] - .5) * wide * (1.0 + q[1] * .25), 0, 0))
	var n := MeshInstance3D.new(); n.mesh = st.commit(); n.material_override = fluids[l]; n.position = p; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.add_child(n)

## The world behind and below, in three depths: cliffs with trees and ruins close by, larger and paler ones under them, and great pale shapes at the bottom, with mist between. They repeat for ever, so wherever you go there is always something in view.
## [things, how high their tops are, how far they repeat, how pale]
func _far(l: int) -> void:
	var L: Dictionary = LOOKS[l]
	if SITES.has(l):   # more of the same place
		for depth in 3:
			var wide: float = [96.0, 130.0, 190.0][depth]; var g := RandomNumberGenerator.new(); g.seed = 23 + depth; var n: int = [7, 8, 7][depth]
			for i in n: var x := fmod(i * .618034 + .13 * depth, 1.0) * wide; var z := (i + g.randf_range(-.25, .25)) / n * wide; var r: Array = SITES[l].far(self, depth, i + depth, L); var node: Node3D = r[0]; node.rotation.y = g.randf_range(-.6, .6); node.scale = Vector3.ONE * ([.95, 2.1, 4.0][depth] as float) * g.randf_range(.85, 1.15); add_child(node); far_.append([node, Vector3(x, [-15.0, -27.0, -46.0][depth] + g.randf_range(-2.0, 2.0) * (depth + 1) - r[1] * node.scale.y, z), l, wide, [22.0, 44.0, 78.0][depth]])
		for q: Array in [[-13.0, .40, 24.0], [-26.0, .55, 46.0]]:
			var mist := MeshInstance3D.new(); var z := QuadMesh.new(); z.size = Vector2(260, 170); z.orientation = PlaneMesh.FACE_Y; mist.mesh = z; var mm := ShaderMaterial.new(); mm.shader = MIST; mm.set_shader_parameter("tint", (L.haze as Color).lerp(L.cloud, .45)); mm.set_shader_parameter("much", q[1]); mm.render_priority = -20 if q[0] > -20 else -21; mist.material_override = mm; mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mist); far_.append([mist, Vector3(0, q[0], 0), l, 0.0, q[2]])
		for depth in 3: distant.append([SITES[l].skin("far%d" % depth, L), l])
		return
	var set_: Array = []; for i in 4: set_.append(_cliff(Craft.new(90 + i + l * 10), L, i, 1.0))   # home
	for depth in 3:
		var m := ShaderMaterial.new(); m.shader = DISTANT; distant.append([m, l]); m.set_shader_parameter("sun_way", Basis.from_euler(sun_of(l) * PI / 180.0).z); m.set_shader_parameter("haze", (L.haze as Color).lerp(L.bottom, .25 * depth)); m.set_shader_parameter("foot", [30.0, 46.0, 74.0][depth]); m.set_shader_parameter("far", [.26, .50, .70][depth])
		var n: int = [9, 9, 8][depth]; var wide: float = [78.0, 104.0, 150.0][depth]; var g := RandomNumberGenerator.new(); g.seed = 7 + l * 3 + depth
		for i in n:   # spread evenly, then nudged, so there is never a heap in one place and nothing in another
			var x := fmod(i * .618034 + .13 * depth, 1.0) * wide; var z := (i + g.randf_range(-.25, .25)) / n * wide; var node := MeshInstance3D.new(); node.mesh = set_[i % 4]; node.material_override = m; node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; node.rotation.y = g.randf_range(-.7, .7); node.scale = Vector3.ONE * ([1.0, 1.9, 3.4][depth] as float) * g.randf_range(.88, 1.12); add_child(node)
			far_.append([node, Vector3(x, ([-9.5, -20.0, -36.0][depth] as float) + g.randf_range(-2.5, 1.5) * (depth + 1), z), l, wide, [14.0, 26.0, 48.0][depth]])
		if depth < 2:
			var mist := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(190, 150); q.orientation = PlaneMesh.FACE_Y; mist.mesh = q; var mm := ShaderMaterial.new(); mm.shader = MIST; mm.set_shader_parameter("tint", (L.haze as Color).lerp(L.cloud, .45)); mm.set_shader_parameter("much", [.42, .60][depth]); mm.render_priority = -20 - depth; mist.material_override = mm; mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mist); far_.append([mist, Vector3(0, [-13.0, -25.0][depth], 0), l, 0.0, [20.0, 36.0][depth]])

## A tall cliff with something on top. s: how big.
func _cliff(c: RefCounted, L: Dictionary, i: int, s: float) -> ArrayMesh:
	var top: Color = (L.lid as Color).lerp(L.blade, .72); c.rough = true
	for k in 6:
		var a: float = TAU * k / 6.0 + c.r(-.3, .3); var d: float = c.r(1.2, 3.2) * s if k else 0.0
		c.column(Vector3(cos(a) * d, 0, sin(a) * d), c.r(1.5, 2.6) * s, c.r(-3.6, -.6) * s if k else 0.0, -30.0 * s, 7, .75, top, L.rock, L.low, .14)
	match i:
		0: c.tree(Vector3.ZERO, 5.0 * s, L.bark, L.leaf); c.tree(Vector3(2.0, -1.5, .8) * s, 3.4 * s, L.bark, L.leaf2)
		1:
			c.at = Transform3D(Basis().scaled(Vector3.ONE * s), Vector3.ZERO); _tank(c, Vector3.ZERO, .9, L); c.at = Transform3D()
			c.leaves(Vector3(1.7, .3, 1.0) * s, 1.1 * s, .7, L.leaf)
		2: c.tree(Vector3(-.6, 0, 0) * s, 4.2 * s, L.bark, L.leaf2); c.leaves(Vector3(1.2, .2, .9) * s, 1.2 * s, .7, L.leaf); c.leaves(Vector3(-1.4, -.6, 1.4) * s, .9 * s, .7, L.leaf)
		_:
			_hoop(c, Vector3(0, -.2, 0), 3.0 * s, Color("e8549a"), .3); c.cluster(Vector3(.4, 0, .5) * s, 2.4 * s, L.gem, 5)
			c.leaves(Vector3(-1.5, .2, .9) * s, 1.0 * s, .7, L.leaf)
	return c.done()

func _hoop(c: RefCounted, p: Vector3, rad: float, col: Color, glow := 0.0) -> void:
	var pts: Array = []; var w: Array = []
	for i in 13: var a := PI * i / 12; pts.append(p + Vector3(cos(a) * rad, sin(a) * rad, 0)); w.append(.24)
	c.pipe(pts, w, col, 5)

## Every frame: the sky goes over to the colours of the place you are in, far islands keep up, and grass knows where the twins are.
func breathe(dt: float) -> void:
	var L: Dictionary = LOOKS[look]; var k := 1.0 - exp(-dt * 2.2)
	if look == THRONE and dawn: L = DAWN
	for key: String in ["top", "bottom", "cloud", "shade", "sun", "sky"]: tint[key] = (tint[key] as Color).lerp(L[key], k)
	for key: String in ["sun_k", "sky_k"]: tint[key] = lerpf(tint[key], L[key], k)
	var s := A.sky.material_override as ShaderMaterial; s.set_shader_parameter("top", tint.top); s.set_shader_parameter("low", tint.bottom); s.set_shader_parameter("cloud", tint.cloud); s.set_shader_parameter("shade", tint.shade); storm = lerpf(storm, .74 if look == STORM else 1.0 if look == 2 and not A.roost.won or look != THRONE and is_instance_valid(A.boss) and not A.boss.idle and not A.boss.kind in ["bramble", "kasa", "tatsu"] else 0.0, k); s.set_shader_parameter("swirl", storm); s.set_shader_parameter("eye", Vector3(1.02, .42, .80) if look == STORM else Vector3(.12, .70, 1.0)); maw = lerpf(maw, 1.0 if look == THRONE and not dawn else 0.0, k * (.5 if dawn else 1.0)); s.set_shader_parameter("maw", maw); morning = lerpf(morning, 1.0 if look == THRONE and dawn else 0.0, k * (.6 if dawn else 1.0)); s.set_shader_parameter("sunup", morning); A.sun.light_color = tint.sun; A.env.ambient_light_color = tint.sky; var c: Vector3 = A.focus
	_see_through(dt)
	if SITES.has(look): SITES[look].breathe(c)
	if look == THRONE: Throne.turn(self, dt)
	if look == BELL and not A.simple: Belfry.mirror(here.node, A.boss)
	dusk = lerpf(dusk, 1.0 if look == BELL else 0.0, k); s.set_shader_parameter("dusk", dusk)
	for q: Array in distant: if q[1] == look: q[0].set_shader_parameter("sun", tint.sun); q[0].set_shader_parameter("sky", tint.sky); q[0].set_shader_parameter("much", Vector2(A.sun.light_energy, A.env.ambient_light_energy))
	for q: Array in far_:
		q[0].visible = q[2] == look and not (thin and q[3] == 0); if not q[0].visible: continue
		var b: Vector3 = q[1]; var wide: float = q[3]; var back: float = q[4]
		if wide == 0: q[0].position = Vector3(c.x, b.y, c.z - back)
		else: q[0].position = Vector3(c.x + wrapf(b.x - c.x, -wide * .5, wide * .5), b.y, c.z - back + wrapf(b.z - c.z + back, -wide * .5, wide * .5))
	var two_: Vector3 = A.echo.pos if A.echo.on else Vector3(0, -99, 0); blades[0].set_shader_parameter("who", A.kit.pos); blades[0].set_shader_parameter("who2", two_); var gone := false
	for q: Array in carpets:
		var n: Node3D = q[0].get_ref()
		if not n: gone = true
		elif n.is_visible_in_tree():
			q[1].set_shader_parameter("who", A.kit.pos); q[1].set_shader_parameter("who2", two_)
			if q.size() > 3: q[3].set_shader_parameter("who", A.kit.pos - n.global_position); q[3].set_shader_parameter("who2", two_ - n.global_position)
	if gone: carpets = carpets.filter(func(q: Array) -> bool: return q[0].get_ref() != null)
	if A.simple and not thin:   # a slow machine: fewer blades, no brush strokes on the rock, no mist
		thin = true; for q: Array in carpets: q[2].mesh = _grass_square(true)
		for m: ShaderMaterial in land: m.set_shader_parameter("paint", 0.0)
	for i in 2:
		var who: Node3D = A.kit if i == 0 else A.echo; var on: bool = who.visible and (i == 0 or A.echo.on) and A.ground(who.pos) >= 0; var q: Array = pools[i]; if i == 0: (q[0].material_override as ShaderMaterial).set_shader_parameter("tint", Color(.10, .36, 1.0).lerp(Color(1.0, .52, .06), smoothstep(0.0, .35, A.crit_t)))
		q[2] = move_toward(q[2], clampf(1.0 - who.pos.y * .22, 0, 1) if on else 0.0, dt * 6)
		q[0].visible = q[2] > .01; q[0].position = Vector3(who.pos.x, .035, who.pos.z); q[1].set_shader_parameter("much", q[2])
	for f: ShaderMaterial in fluids + flows + [_glow]: f.set_shader_parameter("dim", A.dim)
	drift_much = lerpf(drift_much, 1.0 if dark(look) and not A.simple else 0.0, k); drift_.visible = drift_much > .03
	if drift_.visible:
		var m := drift_.material_override as ShaderMaterial; m.set_shader_parameter("focus", c); m.set_shader_parameter("much", drift_much * (.80 if drift_look == WHARF else 1.0 if drift_look == RELIC else .62)); if dark(look) and look != drift_look: drift_look = look; m.set_shader_parameter("tint", LOOKS[look].carved.lightened(.35 if look != RELIC else 0.0)); m.set_shader_parameter("way", Vector3(-.75, -1.05, .2) if look == WHARF else Vector3(3.2, -.30, -.6) if look == RELIC else Vector3(.10, .42, 0)); m.set_shader_parameter("size", .085 if look == WHARF else .34 if look == RELIC else .06); m.set_shader_parameter("leaf", 1.0 if look == RELIC else 0.0)

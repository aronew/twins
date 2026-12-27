extends Control
## Three cards, or four once you have bought that at home. Pick one. The world waits while you choose. Click, press its number, or left and right and Fire.

const Fx := preload("res://fx.gd"); const Deck := preload("res://deck.gd"); const PIC := preload("res://card.gdshader")
const W := 300.0; const H := 428.0; const ART := Vector2(276, 214)
var A
var open := false; var ids: Array = []; var sel := 1; var t := 0.0; var out := -1.0; var got := 0; var title := ""; var pushed := false; var over := true
var arts: Array[ColorRect] = []; var lift: Array = [0.0, 0.0, 0.0, 0.0]; var small: Array[ColorRect] = []; var then := Callable()

static func picture(id: String, tint: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = PIC; m.set_shader_parameter("pic", Deck.LIST.keys().find(id)); m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b)); return m

func _ready() -> void: set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE

func deal(list: Array, words: String, after := Callable()) -> void:
	if list.is_empty():   # you have them all: gems instead
		A.fx.pay(A.kit.pos + Vector3(0, 0, .5), 40, 0); A.hud.say("You have every card. Have some gems")
		if after.is_valid(): after.call()
		return
	close(); ids = list; title = words; then = after; open = true; t = 0; out = -1; sel = mini(1, ids.size() - 1); pushed = true; lift = [0.0, 0.0, 0.0, 0.0]; A.tapped.clear(); A.sfx.play("draw", .8, 1.2)
	for id: String in ids:
		var r := ColorRect.new(); r.size = ART; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.material = picture(id, A.deck.tint(id)); r.material.set_shader_parameter("asp", ART.x / ART.y); add_child(r); arts.append(r)
	_place()

func close() -> void:
	for a in arts: a.queue_free()
	arts.clear(); open = false; out = -1

func pick(i: int) -> void:
	if not open or i < 0 or i >= ids.size() or t < .5: return
	open = false; out = 0; got = i; A.deck.take(ids[i]); A.sfx.play("full", 1.0, 1.1); A.sfx.play("cut", .5, 1.6); A.kit.b_fire = 0; A.kit.b_dash = 0; show_held(); var a := then; then = Callable(); if a.is_valid(): a.call()

## The world is stopped; only this moves.
func step(dt: float, it: Dictionary) -> void:
	var was := t; t += dt
	for i in ids.size(): if was < i * .08 + .02 and t >= i * .08 + .02: A.sfx.play("swing", .7, 1.1 + i * .12)
	if A.auto and not A.pad:
		over = false; var m := get_local_mouse_position()
		for i in ids.size(): if Rect2(_spot(i) - Vector2(W, H) * .5, Vector2(W, H)).grow(14).has_point(m): over = true; if sel != i: sel = i; A.sfx.play("tick", .5, 1.6)
	else: over = true
	if absf(it.move.x) > .5:
		if not pushed: sel = clampi(sel + int(signf(it.move.x)), 0, ids.size() - 1); A.sfx.play("tick", .5, 1.6)
		pushed = true
	else: pushed = false
	if it.fire_p and over or it.dash_p: pick(sel)

func _process(d: float) -> void: if A and A.auto: tick(d)
func tick(d: float) -> void:
	visible = not A.hud.menu and not A.hud.panel.visible
	if out >= 0:
		out += d
		if out > .55: close()
	if open or out >= 0: _place(); queue_redraw()
	elif visible_cards: queue_redraw(); visible_cards = false
var visible_cards := false

func _spot(i: int) -> Vector2: return Vector2(size.x * .5 + (i - (ids.size() - 1) * .5) * (W + (44 if ids.size() < 4 else 26)), size.y * .53)
func _ease(k: float) -> float: k = clampf(k, 0, 1); return 1.0 + 2.2 * pow(k - 1, 3) + 1.2 * pow(k - 1, 2)   # a little past, then back
func _at(i: int) -> Vector2:
	var p := _spot(i); p.y += (1.0 - _ease((t - i * .08) / .38)) * 700
	if out >= 0:
		if i == got: p = p.lerp(Vector2(60 + 52 * maxi(0, A.deck.all().size() - 1), 150), smoothstep(.16, .5, out))
		else: p.y += 900 * pow(clampf(out / .35, 0, 1), 2.0)
	return p
func _big(i: int) -> float: return (1.0 + .07 * lift[i]) * (1.0 if out < 0 or i != got else 1.0 + .10 * (1.0 - clampf(out / .16, 0, 1)) - .86 * smoothstep(.16, .5, out))

func _place() -> void:
	visible_cards = true
	for i in arts.size():
		lift[i] = lerpf(lift[i], 1.0 if i == sel and out < 0 and t > .4 or out >= 0 and i == got else 0.0, .25); var k := _big(i); var p := _at(i) - Vector2(0, 12 * lift[i]); arts[i].scale = Vector2(k, k); arts[i].position = p + Vector2(-ART.x * .5, -H * .5 + 12) * k
		var m := arts[i].material as ShaderMaterial; m.set_shader_parameter("live", lift[i]); m.set_shader_parameter("gone", (1.0 - clampf(out / .14, 0, 1)) if out >= 0 and i == got else 0.0)

func _plate(p: Vector2, w: float, h: float, c: float) -> PackedVector2Array:
	return PackedVector2Array([p + Vector2(-w, -h), p + Vector2(w - c, -h), p + Vector2(w, -h + c), p + Vector2(w, h), p + Vector2(-w + c, h), p + Vector2(-w, h - c)])

func _draw() -> void:
	if not open and out < 0: return
	var hud = A.hud; var fade := clampf(t / .2, 0, 1) if out < 0 else 1.0 - clampf(out / .3, 0, 1); draw_rect(Rect2(Vector2.ZERO, size), Color(.03, .03, .10, .62 * fade)); var paper: Color = hud.PAPER
	hud_text(Vector2(size.x * .5, size.y * .53 - H * .5 - 62), title, 40, Color(paper, fade), hud.slant, 8, 1)
	for i in ids.size():
		var id: String = ids[i]; var q: Array = Deck.LIST[id]; var tint: Color = A.deck.tint(id); var k := _big(i); var p := _at(i) - Vector2(0, 12 * lift[i]); draw_set_transform(p, 0, Vector2(k, k)); var on: float = lift[i]
		draw_colored_polygon(_plate(Vector2(0, 9), W * .5 + 5, H * .5 + 5, 27), Color(.01, .01, .05, .55))
		draw_colored_polygon(_plate(Vector2.ZERO, W * .5 + 4, H * .5 + 4, 26), tint.lerp(Color.WHITE, .55 * on) if on > .02 else tint.darkened(.25)); draw_colored_polygon(_plate(Vector2.ZERO, W * .5, H * .5, 24), Color(.055, .065, .155))
		var y := -H * .5 + 12 + ART.y; draw_rect(Rect2(-ART.x * .5, y, ART.x, 4), tint)
		var x := -W * .5 + 20; hud_text(Vector2(x, y + 32), q[0] + ("  %d of %d" % [A.deck.n(id) + 1, q[3]] if q[3] > 1 and open else ""), 17, tint.lightened(.25), hud.font, 0); hud_text(Vector2(x, y + 66), q[1], 30, paper, hud.slant, 0)
		draw_multiline_string(hud.font, Vector2(x, y + 98), _words(id), HORIZONTAL_ALIGNMENT_LEFT, W - 40, 19, 4, Color(.80, .85, .96))
		if not A.pad: hud_text(Vector2(W * .5 - 20, H * .5 - 14), str(i + 1), 18, Color(.55, .60, .78), hud.font, 0, 2)
	draw_set_transform(Vector2.ZERO)
	hud_text(Vector2(size.x * .5, size.y * .53 + H * .5 + 62), "Left stick to choose, A to take" if A.pad else "Click one, or press 1 to %d" % ids.size(), 19, Color(hud.SOFT, fade), hud.font, 5, 1)

func _words(id: String) -> String:
	if id in Deck.SUPERS and A.deck.supers.size() and (open or A.deck.supers.size() > 1): return Deck.LIST[id][2] + " Goes off right after your " + A.power.NAMES[A.deck.supers[0]] + "."
	return Deck.LIST[id][2]

func hud_text(p: Vector2, s: String, size_: int, c: Color, f: Font, line := 4, align := 0) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_).x; if align == 1: p.x -= w * .5
	if align == 2: p.x -= w
	if line > 0: draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, line, Color(.02, .04, .10, c.a * .75))
	draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size_, c)

## The cards you hold, small, under the hearts.
func show_held() -> void:
	for s in small: s.queue_free()
	small.clear()
	if A.mode != "fight" and not (A.mode == "home" and A.run_.on): return
	for id: String in A.deck.all():
		var r := ColorRect.new(); r.size = Vector2(44, 44); r.position = Vector2(32 + 52 * (small.size() % 9), 116 + 52 * (small.size() / 9)); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.material = picture(id, A.deck.tint(id)); add_child(r); small.append(r)

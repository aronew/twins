extends RefCounted
## Every number you can feel, in one place. The panel in the game (Tab) shows these as sliders.
## Row: key, label, start value, lowest, highest, step.

const GROUPS := {
	"Running": [
		["run", "Run speed", 8.0, 4.0, 12.0, 0.1],
		["run_up", "Time to full speed", 0.05, 0.0, 0.3, 0.01],
		["run_down", "Time to stop", 0.05, 0.0, 0.3, 0.01],
		["iso_up", "Boost for up and down", 1.15, 1.0, 1.5, 0.01],
	],
	"Dash and leap": [
		["dash_len", "Dash length", 5.0, 2.0, 9.0, 0.1],
		["dash_time", "Dash time", 0.13, 0.06, 0.4, 0.01],
		["dash_charges", "Dashes in a row", 2, 1, 5, 1],
		["dash_back", "Time to get one back", 0.9, 0.2, 2.0, 0.05],
		["dash_safe", "Safe time in a dash", 0.13, 0.0, 0.3, 0.01],
		["dash_after", "Speed kept after a dash", 1.4, 1.0, 2.0, 0.05],
		["leap_len", "Longest leap", 9.0, 5.0, 14.0, 0.5],
		["leap_speed", "Leap speed", 22.0, 8.0, 30.0, 0.5],
		["leap_high", "Leap height", 2.6, 0.5, 5.0, 0.1],
		["falling", "Falling: 0 never, 1 dashes, 2 always", 0, 0, 2, 1],
		["catch", "Edge help: a dash this far over still stops", 3.0, 0.0, 5.0, 0.1],
	],
	"New movement": [
		["quick", "New movement and lens: 0 off, 1 on the test island, 2 everywhere", 2, 0, 2, 1],
		["quick_back", "Time to get a dash back", 0.35, 0.1, 1.5, 0.05],
		["sprint", "Sprint after a dash, until you let go", 1.6, 1.0, 2.2, 0.05],
		["sprint_gun", "Sprint while you shoot", 1.3, 1.0, 2.2, 0.05],
		["late", "A blow you left this long ago still counts as dodged", 0.20, 0.0, 0.5, 0.01],
		["crit", "Critical hits after a dodge: damage", 1.75, 1.0, 4.0, 0.05],
		["crit_time", "Critical hits after a dodge: seconds", 2.0, 0.0, 6.0, 0.1],
		["crit_slow", "Slow motion after a dodge: seconds", 0.3, 0.0, 1.5, 0.05],
		["lens", "Lens: 15 is flat, 31 is deep", 31, 15, 50, 1],
	],
	"Guns": [
		["spark_dmg", "Twin Sparks damage", 7, 2, 40, 1],
		["spark_rate", "Twin Sparks shots a second", 7.0, 1.0, 12.0, 0.5],
		["clap_dmg", "Thunderclap damage per pellet", 6, 2, 30, 1],
		["clap_rate", "Thunderclap shots a second", 1.6, 0.4, 4.0, 0.1],
		["long_dmg", "Longwing damage", 46, 10, 150, 1],
		["long_rate", "Longwing shots a second", 1.1, 0.3, 3.0, 0.1],
		["long_more", "Longwing: more damage for each one it goes through", 0.25, 0.0, 1.0, 0.05],
		["hum_dmg", "Hummer damage", 4, 1, 15, 0.5],
		["hum_rate", "Hummer shots a second, on average", 13.0, 4.0, 25.0, 0.5],
		["stone_dmg", "Skipstone damage", 14, 2, 50, 1],
		["stone_rate", "Skipstone shots a second", 3.4, 0.5, 8.0, 0.1],
		["stone_hops", "Skipstone: how often it bounces", 4, 0, 10, 1],
		["stone_more", "Skipstone: more damage after each bounce", 0.3, 0.0, 1.0, 0.05],
		["lob_dmg", "Lantern Lobber damage", 34, 5, 120, 1],
		["lob_rate", "Lantern Lobber shots a second", 1.4, 0.3, 4.0, 0.1],
		["lob_size", "Lantern Lobber: size of the burst", 2.2, 1.0, 5.0, 0.1],
		["beam_dmg", "Threadneedle damage per tick", 4.5, 1, 20, 0.5],
		["beam_rate", "Threadneedle ticks a second", 10.0, 4.0, 20.0, 1.0],
		["beam_link", "Threadneedle: stronger between the two of you", 1.7, 1.0, 4.0, 0.1],
		["disc_dmg", "Boomerang Sun damage each way", 15, 5, 100, 1],
		["disc_rate", "Boomerang Sun throws a second, at most", 3.0, 0.5, 6.0, 0.1],
		["shot_speed", "Shot speed", 38.0, 10.0, 60.0, 1.0],
		["aim_help", "Gamepad aim help (degrees)", 8.0, 0.0, 25.0, 1.0],
		["kick", "Camera kick", 0.07, 0.0, 0.3, 0.01],
	],
	"Blade": [
		["cut_wind", "First cut lands after", 0.045, 0.0, 0.3, 0.01],
		["cut_gap", "Time between cuts", 0.165, 0.1, 0.5, 0.01],
		["cut_rest", "Rest after the third", 0.08, 0.0, 0.6, 0.01],
		["cut_dmg", "Cut damage", 30, 5, 100, 1],
		["cut_dmg3", "Third cut damage", 50, 5, 150, 1],
		["cut_reach", "Reach", 2.2, 1.0, 4.0, 0.1],
		["cut_arc", "Arc (degrees)", 120, 40, 360, 5],
		["cut_step", "Step toward the enemy", 3.2, 0.0, 4.0, 0.1],
		["slash_dmg", "Dash slash damage", 50, 10, 150, 5],
		["flow", "Dash back for each blade kill", 1.0, 0.0, 2.0, 0.25],
		["launch", "Launch speed", 8.2, 3.0, 14.0, 0.2],
		["juggle", "Lift from each shot", 2.4, 0.0, 6.0, 0.1],
	],
	"Slam": [
		["slam_hold", "Hold time for a slam", 0.2, 0.15, 0.6, 0.01],
		["slam_time", "Slam time", 0.27, 0.15, 0.6, 0.01],
		["slam_dmg", "Slam damage", 80, 10, 250, 5],
		["slam_size", "Slam size", 3.0, 1.0, 6.0, 0.1],
		["meteor_dmg", "Meteor damage, longest leap", 160, 40, 400, 5],
		["meteor_size", "Meteor size, longest leap", 5.0, 2.0, 9.0, 0.1],
	],
	"Gun and blade loop": [
		["daze_at", "Gun damage that dazes (share of health)", 0.4, 0.1, 1.0, 0.05],
		["daze_time", "Daze time", 1.5, 0.3, 4.0, 0.1],
		["daze_cut", "Cuts on a dazed enemy", 2.0, 1.0, 4.0, 0.1],
		["load_max", "Most charged shots", 6, 0, 12, 1],
		["load_dmg", "Charged shot damage", 2.0, 1.0, 5.0, 0.1],
		["load_push", "Charged shot push", 9.0, 0.0, 25.0, 0.5],
	],
	"Echo": [
		["echo_time", "Echo stays (Crossfire, Blade Dance)", 1.5, 0.5, 5.0, 0.1],
		["echo_long", "Echo stays (other styles)", 3.0, 0.5, 8.0, 0.1],
		["echo_moves", "Echo fights alone: 1 on, 0 off", 1, 0, 1, 1],
		["echo_run", "Echo run speed", 12.0, 4.0, 20.0, 0.5],
		["echo_cut", "Echo's own cut damage", 14, 0, 60, 1],
		["echo_rate", "Shooting speed while Echo is out", 1.2, 1.0, 2.0, 0.05],
		["cross_dmg", "Crossfire damage", 1.5, 1.0, 3.0, 0.1],
		["cross_angle", "Crossfire angle", 60, 20, 170, 5],
		["dance_dmg", "Blade Dance damage per mark", 50, 10, 200, 5],
		["bounce_dmg", "Ricochet damage", 2.0, 1.0, 5.0, 0.1],
		["thread_dmg", "Thread: yank damage", 60, 10, 200, 5],
		["encore_back", "Encore: seconds repeated", 3.0, 1.0, 5.0, 0.5],
		["rally_dmg", "Relay: damage per cut", 30, 5, 100, 5],
	],
	"Super": [
		["nova_cost", "Share of the gold bar it costs", 0.5, 0.0, 1.0, 0.05],
		["nova_dmg", "Blast damage", 170, 20, 600, 10],
		["nova_size", "Blast size", 4.4, 2.0, 9.0, 0.1],
		["nova_last", "How long it stays on the floor", 2.2, 0.0, 6.0, 0.1],
		["nova_hurt", "Damage a second while it stays", 28, 0, 120, 2],
		["nova_slow", "Speed of the world while Kit is up", 0.12, 0.0, 1.0, 0.02],
	],
	"Shared ideas": [
		["ringouts", "Ring-outs: 1 on, 0 off", 1, 0, 1, 1],
		["slip", "Slipstream: 1 on, 0 off", 1, 0, 1, 1],
		["slip_time", "Slipstream time", 0.6, 0.1, 1.5, 0.05],
		["slip_slow", "Slipstream speed of the world", 0.3, 0.05, 1.0, 0.05],
		["twin_dmg", "Twin Strike damage", 260, 50, 800, 10],
		["twin_need", "Gold bar: points to fill", 30, 5, 100, 1],
		["gem", "Gold bar: points for each spark you collect", 0.5, 0.0, 2.0, 0.05],
	],
	"Impact": [
		["freeze", "Hit freeze", 1.0, 0.0, 3.0, 0.1],
		["blood", "Blood: 0 none, 1 normal, 2 a lot", 1, 0, 2, 0.25],
		["frames", "Impact frames and speed lines: 1 on, 0 off", 1, 0, 1, 1],
		["shake", "Camera shake", 1.0, 0.0, 3.0, 0.1],
		["sound", "Sounds: how loud", 0.8, 0.0, 1.0, 0.05],
		["hits", "Bullet hits: how loud", 1.0, 0.0, 2.0, 0.05],
		["music", "Music: how loud", 0.7, 0.0, 1.0, 0.05],
		["fancy", "Glow and lens: 0 off, 1 on, 2 auto", 2, 0, 2, 1],
		["zoom", "Camera distance", 39.0, 28.0, 60.0, 1.0],
	],
	"Staying alive": [
		["hearts", "Hearts at the start", 5, 1, 10, 1],
	],
	"Enemies": [
		["foe_speed", "Enemy speed", 1.25, 0.0, 2.0, 0.1],
		["foe_hp", "Enemy health", 1.0, 0.2, 4.0, 0.1],
		["bullet", "Enemy bullet speed", 7.0, 2.0, 14.0, 0.5],
		["warn", "Warning before an attack", 0.85, 0.3, 2.0, 0.1],
		["chase", "New movement: how much faster they run when you leave them behind", 1.7, 1.0, 3.0, 0.1],
		["lead", "New movement: they aim where you are going (0 not, 1 exactly there)", 0.7, 0.0, 1.0, 0.05],
		["crowd", "New movement: this many more may attack at once", 1, 0, 4, 1],
		["boss_rest", "New movement: a boss's breather between attacks, as a part of the old one", 0.4, 0.2, 1.0, 0.05],
		["more", "New movement: this many more small ones in a wave, as a part of it", 0.25, 0.0, 1.0, 0.05],
		["foe_rest", "New movement: how long enemies rest after an attack, as a part of the old time", 0.75, 0.2, 1.5, 0.05],
		["boss_lead", "New movement: how much further ahead of you a boss aims", 1.6, 0.0, 3.0, 0.1],
		["warn_new", "New movement: how long warnings are, as a part of the old ones", 0.9, 0.5, 1.2, 0.05],
		["bullet_new", "New movement: how fast enemy bullets are, as a part of the old speed", 1.2, 0.5, 2.0, 0.05],
		["pounce", "New movement: Mites leap at you from this far", 6.5, 0.0, 10.0, 0.5],
	],
}
const FILE := "user://feel.cfg"; const REV := 2

static var v: Dictionary = fresh()

static func fresh() -> Dictionary:
	var d := {}
	for g: String in GROUPS:
		for r: Array in GROUPS[g]: d[r[0]] = float(r[2])
	return d

static func save() -> void:
	var c := ConfigFile.new(); var f := fresh()
	for k: String in v:
		if not is_equal_approx(v[k], f[k]): c.set_value("feel", k, v[k])
	c.set_value("made", "rev", REV); c.save(FILE)

static func load_saved() -> void:
	var c := ConfigFile.new()
	if c.load(FILE) != OK or not c.has_section("feel"): return
	var old := int(c.get_value("made", "rev", 1)) < REV   # saved when the new movement was only on the test island: that one starts afresh
	for k: String in c.get_section_keys("feel"):
		if v.has(k) and not (old and k == "quick"): v[k] = float(c.get_value("feel", k))

## The numbers that were changed, as text to paste to someone.
static func changed() -> String:
	var out := ""; var f := fresh()
	for g: String in GROUPS:
		for r: Array in GROUPS[g]:
			if not is_equal_approx(v[r[0]], f[r[0]]): out += "%s: %s (was %s)\n" % [r[1], String.num(v[r[0]], 2), String.num(f[r[0]], 2)]
	return out if out != "" else "Nothing changed yet."

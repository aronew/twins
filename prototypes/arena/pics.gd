extends RefCounted
## What is on the pictures: shapes laid over each other, the first one at the back. icon.gdshader draws them.
## [shape, x, y, size, turn in degrees, colour, extra, how it moves]

enum {DISC, BOLT, STREAK, RING, DAISY, DROP, WAVE, TWIN, STAR, DASH, HEART, BOX, FOE, SEA, LINK, _B, ARC}
enum {TINT, OTHER, WHITE, DARK, PALE, RED, GOLD, KIT, ECHO, PINK, SHADE}
enum {STILL, BOB, SPIN, PULSE, SLIDE, FLICKER}
const P := {
	# Volt
	"wire": [[BOLT, 0, .05, 1.1, 8, TINT, .06, STILL], [FOE, -.66, -.10, .52, 0, 0, 0, BOB], [FOE, .66, .14, .52, 0, 0, 0, BOB], [STAR, .30, .10, .16, 0, WHITE, 6, FLICKER]],
	"rod": [[BOLT, -.80, .30, 1.35, 78, TINT, .07, STILL], [BOLT, .80, .22, 1.45, 100, TINT, .07, STILL], [TWIN, 0, -.12, 1.25, 0, ECHO, 0, BOB], [STAR, -.93, -.50, .20, 0, PALE, 7, FLICKER], [STAR, .94, -.55, .20, 0, PALE, 7, FLICKER]],
	"static": [[DASH, -.95, 0, .34, 0, KIT, 0, SLIDE], [DASH, -.62, 0, .34, 0, KIT, 0, SLIDE], [FOE, .10, .42, .50, 0, 0, 0, BOB], [FOE, .72, -.38, .50, 0, 0, 0, BOB], [BOLT, .42, .02, .85, -52, TINT, .055, STILL], [BOLT, .10, .86, .5, 12, TINT, .035, FLICKER], [BOLT, .78, -.88, .5, -8, TINT, .035, FLICKER]],
	"storm": [[BOLT, -.55, -.35, 1.2, 82, TINT, .065, STILL], [BOLT, .02, -.45, 1.15, 96, TINT, .075, STILL], [BOLT, .60, -.30, 1.1, 78, TINT, .065, STILL], [DISC, -.52, .52, .32, 0, DARK, 0, BOB], [DISC, .52, .52, .34, 0, DARK, 0, BOB], [DISC, 0, .60, .42, 0, DARK, 0, BOB]],
	# Tide
	"soaker": [[STREAK, -.72, .36, .95, 0, KIT, .06, SLIDE], [STREAK, -.72, -.36, .95, 0, KIT, .06, SLIDE], [FOE, .52, -.10, .78, 0, 0, 0, BOB], [DROP, .05, .32, .28, 0, TINT, 0, BOB], [DROP, .95, .40, .24, 0, TINT, 0, BOB], [DROP, -.02, -.55, .22, 0, TINT, 0, BOB], [DROP, .55, .74, .20, 0, PALE, 0, BOB]],
	"rip": [[RING, 0, 0, .90, 0, TINT, .055, PULSE], [RING, 0, 0, .60, 0, PALE, .05, PULSE], [RING, 0, 0, .30, 0, TINT, .05, PULSE], [FOE, -.92, .30, .40, 0, 0, 0, STILL], [FOE, .92, -.26, .40, 0, 0, 0, STILL], [DASH, -.44, .14, .20, -16, WHITE, 0, SLIDE], [DASH, .44, -.12, .20, 164, WHITE, 0, SLIDE], [TWIN, 0, 0, .50, 0, ECHO, 0, BOB]],
	"wake": [[WAVE, .05, .10, .86, 62, TINT, .30, STILL], [WAVE, .05, -.10, .86, -62, TINT, .30, STILL], [DASH, -.36, 0, .30, 0, KIT, 0, SLIDE], [DASH, 0, 0, .30, 0, KIT, 0, SLIDE], [DASH, .36, 0, .30, 0, WHITE, 0, SLIDE], [DISC, -.92, .62, .13, 0, PINK, 0, BOB], [DISC, .98, .70, .13, 0, PINK, 0, BOB], [DISC, -.88, -.66, .13, 0, PINK, 0, BOB]],
	"flood": [[DROP, -.84, .70, .17, 0, PALE, 0, BOB], [DROP, .10, .84, .15, 0, PALE, 0, BOB], [DROP, .96, .74, .17, 0, PALE, 0, BOB], [SEA, 0, .02, .62, 0, TINT, 1.6, STILL], [FOE, .34, .06, .56, -24, 0, 0, BOB], [FOE, -.74, -.12, .46, 20, 0, 0, BOB], [SEA, .4, -.46, .58, 0, TINT, 2.0, STILL]],
	# Bloom
	"seeds": [[STREAK, -.85, -.32, .8, 0, KIT, .055, SLIDE], [FOE, .20, -.36, .85, 0, 0, 0, BOB], [DAISY, .20, .42, .52, 10, TINT, 0, SPIN], [DAISY, .92, -.10, .22, 0, TINT, 0, SPIN], [DAISY, -.58, .56, .20, 0, TINT, 0, SPIN]],
	"pot": [[BOX, -.28, -.52, .035, 0, TINT, 12, STILL], [DROP, -.50, -.62, .20, 62, TINT, 0, STILL], [DROP, -.06, -.62, .20, -62, TINT, 0, STILL], [DAISY, -.28, .22, .62, 0, TINT, 0, SPIN], [STREAK, .56, .30, .5, 0, TINT, .07, SLIDE], [STREAK, .92, .12, .5, -8, PALE, .07, SLIDE], [STREAK, .70, -.10, .4, -16, TINT, .06, SLIDE]],
	"petals": [[RING, 0, 0, .66, 0, TINT, .012, STILL], [DROP, 0, .68, .24, 180, WHITE, 0, BOB], [DROP, .60, .34, .24, 120, WHITE, 0, BOB], [DROP, .60, -.34, .24, 60, WHITE, 0, BOB], [DROP, 0, -.68, .24, 0, TINT, 0, BOB], [DROP, -.60, -.34, .24, -60, TINT, 0, BOB], [DROP, -.60, .34, .24, -120, WHITE, 0, BOB], [HEART, 0, 0, .26, 0, RED, 0, PULSE]],
	"garden": [[DAISY, 0, .04, .92, 0, TINT, 0, SPIN], [HEART, 0, .02, .34, 0, RED, 0, PULSE], [DAISY, -.98, -.66, .24, 0, TINT, 0, SPIN], [DAISY, .98, -.62, .26, 0, TINT, 0, SPIN]],
	# Nova
	"chain": [[STAR, -.62, -.14, .60, 0, TINT, 11, PULSE], [STAR, .18, .26, .50, 14, PALE, 10, PULSE], [STAR, .78, -.20, .40, 0, TINT, 9, PULSE], [DISC, -.62, -.14, .16, 0, WHITE, 0, STILL], [DISC, .18, .26, .13, 0, WHITE, 0, STILL], [DISC, .78, -.20, .10, 0, WHITE, 0, STILL]],
	"bound": [[RING, -.36, -.04, .115, 0, TINT, .035, STILL], [RING, -.12, -.01, .115, 0, TINT, .035, STILL], [RING, .12, .03, .115, 0, TINT, .035, STILL], [RING, .36, .06, .115, 0, TINT, .035, STILL], [FOE, -.86, -.12, .56, 0, 0, 0, BOB], [FOE, .88, .14, .56, 0, 0, 0, BOB], [STAR, -.52, .52, .20, 0, WHITE, 6, FLICKER], [STAR, .50, .72, .20, 0, WHITE, 6, FLICKER]],
	"billiards": [[STREAK, -.70, -.30, .9, 14, KIT, .09, SLIDE], [FOE, .02, -.10, .66, -14, 0, 0, STILL], [STAR, .42, .02, .34, 0, WHITE, 8, PULSE], [FOE, .82, .44, .46, 24, 0, 0, BOB], [FOE, .90, -.44, .46, -30, 0, 0, BOB]],
	"perpetual": [[STAR, 0, 0, .52, 0, TINT, 12, SPIN], [ARC, 0, 0, .74, 40, GOLD, .10, SPIN], [ARC, 0, 0, .74, 220, GOLD, .10, SPIN], [DISC, 0, 0, .20, 0, GOLD, 0, PULSE]],
	# Swift
	"rungun": [[DASH, -.92, -.10, .40, 0, TINT, 0, SLIDE], [DASH, -.56, -.10, .40, 0, TINT, 0, SLIDE], [DASH, -.20, -.10, .40, 0, PALE, 0, SLIDE], [STREAK, .55, .34, .8, 0, KIT, .06, SLIDE], [STREAK, .72, 0, .8, 0, KIT, .06, SLIDE], [STREAK, .50, -.34, .8, 0, KIT, .06, SLIDE]],
	"sling": [[STREAK, 0, -.05, 2.3, 12, TINT, .16, SLIDE], [TWIN, -.12, -.02, 1.05, 0, ECHO, 0, BOB], [DASH, .62, .10, .28, 12, WHITE, 0, SLIDE], [DASH, .90, .16, .28, 12, WHITE, 0, SLIDE], [STAR, -.78, .56, .16, 0, GOLD, 6, FLICKER]],
	"heels": [[DASH, -.84, 0, .52, 0, TINT, 0, SLIDE], [DASH, -.42, 0, .52, 0, PALE, 0, SLIDE], [STREAK, .48, .28, .95, 0, GOLD, .13, SLIDE], [STREAK, .48, -.28, .95, 0, GOLD, .13, SLIDE]],
	"over": [[RING, 0, 0, .74, 0, TINT, .07, STILL], [STREAK, 0, .24, .5, 90, WHITE, .05, STILL], [STREAK, .14, -.06, .4, -28, WHITE, .05, SPIN], [DISC, 0, 0, .09, 0, WHITE, 0, STILL], [DASH, -.98, 0, .22, 180, PALE, 0, SLIDE], [DASH, .98, 0, .22, 0, PALE, 0, SLIDE]],
	# Twin
	"stereo": [[STREAK, .66, .30, .85, 14, KIT, .08, SLIDE], [STREAK, .70, -.34, .85, -14, ECHO, .08, SLIDE], [STREAK, -.66, .30, .85, 166, KIT, .08, SLIDE], [STREAK, -.70, -.34, .85, 194, ECHO, .08, SLIDE], [TWIN, 0, -.10, 1.15, 0, TINT, 0, BOB]],
	"standin": [[FOE, -.86, .30, .46, 0, 0, 0, BOB], [FOE, .86, .30, .46, 0, 0, 0, BOB], [FOE, -.74, -.60, .42, 0, 0, 0, BOB], [FOE, .74, -.60, .42, 0, 0, 0, BOB], [RING, 0, -.05, .56, 0, WHITE, .02, PULSE], [TWIN, 0, -.12, 1.15, 0, TINT, 0, BOB]],
	"second": [[TWIN, -.50, -.06, 1.0, 0, SHADE, 0, BOB], [TWIN, .06, -.10, 1.15, 0, TINT, 0, BOB], [STREAK, .92, .18, .5, 8, ECHO, .06, SLIDE], [STREAK, .98, -.14, .5, -4, ECHO, .06, SLIDE], [STREAK, -.95, .42, .5, 172, ECHO, .05, SLIDE]],
	"cast": [[STAR, 0, 0, .78, 0, DARK, 14, SPIN], [TWIN, -.72, .28, .70, 0, TINT, 0, BOB], [TWIN, .72, .28, .70, 0, TINT, 0, BOB], [TWIN, -.40, -.50, .70, 0, TINT, 0, BOB], [TWIN, .40, -.50, .70, 0, TINT, 0, BOB], [STAR, 0, .10, .26, 0, WHITE, 8, PULSE]],
	# fusions
	"conductor": [[DROP, 0, .02, .92, 0, OTHER, 0, BOB], [BOLT, 0, -.12, 1.5, 62, TINT, .085, STILL], [DROP, -.92, -.40, .28, 0, OTHER, 0, BOB], [DROP, .92, -.36, .28, 0, OTHER, 0, BOB], [BOLT, -.52, -.40, .7, 6, TINT, .035, FLICKER], [BOLT, .52, -.36, .7, -6, TINT, .035, FLICKER]],
	"rain": [[DROP, -.80, .50, .24, 0, TINT, 0, BOB], [DROP, -.24, .72, .22, 0, TINT, 0, BOB], [DROP, .36, .60, .24, 0, TINT, 0, BOB], [DROP, .92, .44, .22, 0, TINT, 0, BOB], [DAISY, 0, -.30, .60, 0, OTHER, 0, SPIN], [DAISY, -.82, -.52, .30, 0, OTHER, 0, SPIN], [DAISY, .82, -.52, .30, 0, OTHER, 0, SPIN]],
	"bouquet": [[STREAK, -.88, .40, .6, 160, OTHER, .07, SLIDE], [STREAK, .88, .40, .6, 20, OTHER, .07, SLIDE], [STREAK, 0, .86, .5, 90, OTHER, .07, SLIDE], [BOX, -.18, -.58, .03, -18, TINT, 11, STILL], [BOX, .18, -.58, .03, 18, TINT, 11, STILL], [BOX, 0, -.62, .03, 0, TINT, 11, STILL], [DAISY, -.42, .02, .42, 0, TINT, 0, SPIN], [DAISY, .42, .02, .42, 0, TINT, 0, SPIN], [DAISY, 0, .24, .48, 0, TINT, 0, SPIN]],
	"blur": [[STREAK, -.10, -.44, 2.1, 0, OTHER, .05, SLIDE], [STREAK, -.10, .44, 2.1, 0, OTHER, .05, SLIDE], [TWIN, -.72, 0, .85, 0, SHADE, 0, STILL], [TWIN, -.28, 0, .95, 0, TINT, 0, STILL], [TWIN, .26, 0, 1.1, 0, KIT, 0, STILL], [DASH, .96, 0, .32, 0, WHITE, 0, SLIDE]],
	"comet": [[STREAK, -.42, .44, 1.5, 135, TINT, .12, STILL], [STREAK, -.16, .52, 1.3, 135, PALE, .09, STILL], [STREAK, -.60, .24, 1.2, 135, TINT, .08, STILL], [STAR, .28, -.30, .56, 0, OTHER, 12, SPIN], [DISC, .28, -.30, .28, 0, WHITE, 0, PULSE], [RING, .28, -.30, .72, 0, OTHER, .02, PULSE]],
	"overload": [[BOLT, -.62, -.16, 1.1, 200, OTHER, .065, STILL], [BOLT, .62, -.16, 1.1, -20, OTHER, .065, STILL], [STAR, 0, .10, .66, 0, TINT, 12, PULSE], [DISC, 0, .10, .22, 0, WHITE, 0, STILL], [FOE, -1.0, -.46, .36, 0, 0, 0, BOB], [FOE, 1.0, -.46, .36, 0, 0, 0, BOB]],
	# the guns: how each one shoots
	"spark": [[STREAK, -.40, .26, .95, 0, TINT, .10, SLIDE], [STREAK, .50, .26, .95, 0, TINT, .10, SLIDE], [STREAK, -.60, -.26, .95, 0, TINT, .10, SLIDE], [STREAK, .30, -.26, .95, 0, TINT, .10, SLIDE]],
	"clap": [[STREAK, .06, .62, 1.2, 38, TINT, .09, SLIDE], [STREAK, .20, .36, 1.3, 22, TINT, .09, SLIDE], [STREAK, .28, .12, 1.4, 7, PALE, .10, SLIDE], [STREAK, .28, -.12, 1.4, -7, PALE, .10, SLIDE], [STREAK, .20, -.36, 1.3, -22, TINT, .09, SLIDE], [STREAK, .06, -.62, 1.2, -38, TINT, .09, SLIDE], [STAR, -.72, 0, .36, 0, WHITE, 8, PULSE]],
	"long": [[FOE, -.30, .02, .50, 0, 0, 0, STILL], [FOE, .26, .02, .50, 0, 0, 0, STILL], [FOE, .80, .02, .50, 0, 0, 0, STILL], [STREAK, 0, 0, 2.5, 0, TINT, .11, SLIDE], [STAR, -.30, 0, .15, 0, WHITE, 6, FLICKER], [STAR, .26, 0, .19, 0, WHITE, 6, FLICKER], [STAR, .80, 0, .24, 0, WHITE, 6, FLICKER]],
	"hum": [[STREAK, -.70, .10, .5, 0, TINT, .055, SLIDE], [STREAK, -.30, -.12, .5, -3, TINT, .055, SLIDE], [STREAK, 0, .20, .5, 5, PALE, .055, SLIDE], [STREAK, .26, -.24, .5, -7, TINT, .055, SLIDE], [STREAK, .44, .02, .5, 1, TINT, .055, SLIDE], [STREAK, .60, .40, .5, 11, PALE, .055, SLIDE], [STREAK, .80, -.46, .5, -13, TINT, .055, SLIDE], [STREAK, .95, .14, .5, 4, TINT, .055, SLIDE], [STREAK, .92, -.16, .5, -4, PALE, .055, SLIDE]],
	"stone": [[STREAK, -.72, .10, 1.2, -45, TINT, .05, STILL], [STREAK, -.02, -.02, 1.3, 52, TINT, .06, STILL], [STREAK, .58, .16, 1.1, -48, PALE, .07, STILL], [BOX, 0, .82, 1.3, 0, DARK, .10, STILL], [BOX, 0, -.82, 1.3, 0, DARK, .10, STILL], [STAR, -.34, -.62, .20, 0, WHITE, 7, FLICKER], [STAR, .32, .58, .20, 0, WHITE, 7, FLICKER], [DISC, .86, -.20, .19, 0, TINT, 0, PULSE]],
	"lob": [[DISC, -.86, -.40, .05, 0, PALE, 0, STILL], [DISC, -.64, .02, .05, 0, PALE, 0, STILL], [DISC, -.34, .36, .05, 0, PALE, 0, STILL], [STAR, .62, -.42, .52, 0, TINT, 11, PULSE], [RING, .62, -.42, .64, 0, PALE, .02, PULSE], [BOX, .10, .46, .20, -14, TINT, 1.1, BOB], [BOX, .10, .46, .10, -14, WHITE, 1.4, BOB]],
	"beam": [[FOE, 0, .06, .62, 0, 0, 0, STILL], [STREAK, .12, -.02, 1.9, 0, TINT, .10, STILL], [STREAK, -.12, -.02, 1.9, 180, ECHO, .10, STILL], [STAR, 0, 0, .22, 0, WHITE, 8, FLICKER], [TWIN, -.86, -.04, .72, 0, KIT, 0, BOB], [TWIN, .86, -.04, .72, 0, ECHO, 0, BOB]],
	"disc": [[ARC, .02, 0, .66, 150, PALE, .07, STILL], [ARC, .02, 0, .66, -30, TINT, .07, STILL], [STAR, .58, .32, .40, 0, TINT, 8, SPIN], [RING, .58, .32, .17, 0, WHITE, .035, STILL], [DASH, -.58, -.34, .24, 60, WHITE, 0, STILL]],
	# who takes the gun
	"who0": [[STAR, 0, 0, 1.05, 0, SHADE, 16, SPIN], [STREAK, .84, .10, .9, 0, KIT, .09, SLIDE], [STREAK, .84, -.24, .9, 0, KIT, .09, SLIDE], [TWIN, -.14, -.06, 1.45, 0, KIT, 0, BOB]],
	"who1": [[STAR, 0, 0, 1.05, 0, SHADE, 16, SPIN], [STREAK, .84, .10, .9, 0, ECHO, .09, SLIDE], [STREAK, .84, -.24, .9, 0, ECHO, .09, SLIDE], [TWIN, -.14, -.06, 1.45, 0, ECHO, 0, BOB]],
	"who2": [[BOX, -.50, -.22, .24, 45, GOLD, 1, BOB], [BOX, .52, -.26, .22, 45, GOLD, 1, BOB], [BOX, 0, .10, .36, 45, GOLD, 1, PULSE], [STAR, -.62, .48, .16, 0, WHITE, 6, FLICKER], [STAR, .60, .50, .20, 0, WHITE, 6, FLICKER]],
	# how Echo fights
	"cross": [[FOE, 0, .30, .82, 0, 0, 0, BOB], [STREAK, -.46, -.04, 1.0, 36, KIT, .09, SLIDE], [STREAK, .46, -.04, 1.0, 144, ECHO, .09, SLIDE], [STAR, 0, .24, .28, 0, WHITE, 8, PULSE], [TWIN, -.84, -.50, .72, 0, KIT, 0, BOB], [TWIN, .84, -.50, .72, 0, ECHO, 0, BOB]],
	"dance": [[ARC, -.10, -.05, .82, 30, ECHO, .14, STILL], [ARC, .10, .05, .82, 200, PALE, .14, STILL], [TWIN, 0, -.10, 1.0, 0, ECHO, 0, BOB], [STAR, -.86, .46, .15, 0, WHITE, 6, FLICKER], [STAR, .30, .82, .15, 0, WHITE, 6, FLICKER], [STAR, .92, -.42, .15, 0, WHITE, 6, FLICKER]],
	"bounce": [[STREAK, 0, .34, 1.4, 12, ECHO, .07, STILL], [STREAK, 0, -.24, 1.4, 172, KIT, .07, STILL], [TWIN, -.82, -.04, .74, 0, KIT, 0, BOB], [TWIN, .82, -.04, .74, 0, ECHO, 0, BOB], [DISC, .06, .30, .17, 0, PINK, 0, PULSE]],
	"thread": [[FOE, -.24, .06, .54, 0, 0, 0, STILL], [FOE, .26, .06, .54, 0, 0, 0, STILL], [STREAK, .20, -.04, 2.0, 0, KIT, .055, STILL], [STREAK, -.20, -.04, 2.0, 180, ECHO, .055, STILL], [STAR, -.24, -.04, .17, 0, WHITE, 6, FLICKER], [STAR, .26, -.04, .17, 0, WHITE, 6, FLICKER], [TWIN, -.92, -.04, .62, 0, KIT, 0, BOB], [TWIN, .92, -.04, .62, 0, ECHO, 0, BOB]],
	"encore": [[TWIN, -.68, 0, .72, 0, SHADE, 0, STILL], [TWIN, -.24, 0, .85, 0, ECHO, 0, STILL], [TWIN, .26, 0, 1.0, 0, KIT, 0, BOB], [ARC, 0, 0, .84, 60, PALE, .07, SPIN]],
	"tag": [[ARC, 0, 0, .74, 30, KIT, .12, SPIN], [ARC, 0, 0, .74, 210, ECHO, .12, SPIN], [TWIN, -.36, .16, .74, 0, KIT, 0, BOB], [TWIN, .36, -.22, .74, 0, ECHO, 0, BOB]],
}

static func has(id: String) -> bool: return P.has(id)
static func material(id: String, tint: Color, tint2: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = preload("res://icon.gdshader"); var a := PackedVector4Array(); var b := PackedVector4Array(); a.resize(16); b.resize(16); var i := 0
	for q: Array in P[id]: a[i] = Vector4(q[0], q[1], q[2], q[3]); b[i] = Vector4(deg_to_rad(q[4]), q[5], q[6], q[7]); i += 1
	m.set_shader_parameter("pa", a); m.set_shader_parameter("pb", b); m.set_shader_parameter("many", i); m.set_shader_parameter("tint", Vector3(tint.r, tint.g, tint.b)); m.set_shader_parameter("tint2", Vector3(tint2.r, tint2.g, tint2.b)); return m

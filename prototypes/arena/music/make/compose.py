"""The music of Twins. python compose.py [piece ...]  writes ../<piece>_<layer>.ogg

One tune runs through all of it. It has five notes, so it can be sung against itself: Echo's voice (layer e) is Kit's voice again, two or
three beats later, and the game only lets you hear it while Echo is out. Layer a always plays. Layer b joins in a fight, or when a boss is angry."""
import sys, os
from sound import *

HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.environ.get("OUT", HERE + "/..")
KOTO, SHAM, FLUTE, SHAKU, TAIKO, MARIMBA, VIBES, CELESTA, BOX, BELLS, HARP, RHODES, TREM, STR, CHOIR, OOH, BRASS, HORN, TROMB, PIZZ, TIMP, ORGAN, GUIT, GLOCK, CELLO, HIT, NYLON = 107, 106, 73, 77, 116, 12, 11, 8, 10, 14, 46, 4, 44, 48, 52, 53, 61, 60, 57, 45, 47, 19, 30, 9, 42, 55, 24
# The tune, in A minor over F G Am C F G Em Am
TUNE = "A4:.5 E5:1.5! D5:.5 E5:.5 G5:1 | E5:1.5 D5:.5 r:2 | A4:.5 E5:1.5! D5:.5 C5:.5 D5:1 | A4:2 r:2 | C5:.5 D5:.5 E5:1 G5:1 A5:1! | G5:1.5 E5:.5 D5:1 r:1 | E5:.5 D5:.5 E5:1 D5:1 A4:.5 G4:.5 | A4:3 r:1"
UNDER = "F G Am C F G Em Am"

def names(p, up=0):
    keys = ["C", "Db", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]; out = []
    for c in p.split(): k = 2 if len(c) > 1 and c[1] in "#b" else 1; out.append(keys[(pitch(c[:k]) + up) % 12] + c[k:])
    return out
def held(p, near=60, many=4, beats=4, v=.7, long_=1.0):
    out = []; last = None
    for i, c in enumerate(p): last = voiced(c, near, many, last); out += [(i * beats, beats * long_, n, v) for n in last]
    return out
def stabs(p, row, near=64, many=3, beats=4, long_=.4, v=.8):
    out = []; last = None; st = beats * 4
    for i, c in enumerate(p):
        last = voiced(c, near, many, last); r = row[(i * st) % len(row):][:st]
        for k, q in enumerate(r):
            if q in "Xx": out += [(i * beats + k / 4, long_, n, v * (1.15 if q == "X" else .85)) for n in last]
    return out
def arp(p, order, near=64, many=4, beats=4, step=.5, long_=.9, v=.7, top=None):
    """order: which note of the chord, counted up over the octaves; None is a rest"""
    out = []; last = None; k = 0
    for i, c in enumerate(p):
        last = voiced(c, near, many, last); m = len(last)
        for j in range(int(beats / step)):
            o = order[k % len(order)]; k += 1
            if o is not None: out.append((i * beats + j * step, step * long_, last[o % m] + 12 * (o // m), v * (1.12 if j == 0 else .9 + .1 * (j % 2 == 0))))
    return out
def low(p, row, at=36, beats=4, v=.9, long_=.95):
    """The bass: 0 root, 5 fifth, 8 octave, 7 seventh, 3 third, 2 a half step above; _ holds, . is silent"""
    out = []; st = int(beats * 4); row = row.replace("|", "").replace(" ", "")
    for i, c in enumerate(p):
        r, ns = chord(c); base = at + (r - at) % 12; base -= 12 if base > at + 7 else 0; bar = row[(i * st) % len(row):][:st]; up = {"0": 0, "5": 7 if 6 not in ns else 6, "8": 12, "7": 10, "3": ns[1] if len(ns) > 1 else 7, "2": 1, "4": 5}
        for k, q in enumerate(bar):
            if q in up:
                m = 1
                while k + m < st and bar[k + m] == "_": m += 1
                out.append((i * beats + k / 4, m / 4 * long_, base + up[q], v))
    return out
def seq(*parts, bars=8, beats=4):
    out = []
    for i, p in enumerate(parts): out += shift(p, i * bars * beats)
    return out
def until(notes, t): return [n for n in notes if n[0] < t]
def later(s, notes, beats, up, p):
    """The same tune, some beats later. Where a long note would rub against the chord that has come by then, it gives way by a step."""
    out = []
    for t, d, n, v in notes:
        t = (t + beats) % s.total; r, ns = chord(p[int(t // s.beats) % len(p)]); tones = [q % 12 for q in ns]; rub = lambda m: any((m - r - q) % 12 in (1, 11) for q in tones)
        if d >= 1 and rub(n): n = min((m for m in (n - 1, n + 1, n - 2, n + 2) if (m - r) % 12 in tones), key=lambda m: abs(m - n), default=n)
        out.append((t, d, n + up, v))
    return out
def rows(*r): return "".join(r)
Z = "." * 16

def voice_e(s, notes, beats, up, p, prog=SHAKU):
    """Echo: the same tune, later, darker, from further away."""
    n = later(s, notes, beats, up, p); x = s.play(n, prog) * .9 + lp(s.lead(n, 3, 14, .8, .5, .02, .16, .2, .03), 2600) * .8; return s.room(s.echo(bell(hp(x, 220), 2400, 5), .75, .45, .45), 2.2, .5)

# ------------------------------------------------------------------ home

def home():
    s = Song("home", 86, 16, swing=.16); p = names("BbM7 C6 Am7 Dm7 Gm7 C7 FM7 FM7 BbM7 C Dm7 F BbM7 C Am7 Dm9"); tune = mel(TUNE, -7)
    calm = mel("r:1 A5:.5 C6:.5 D6:1 C6:1 | A5:1.5 G5:.5 r:2 | r:1 G5:.5 A5:.5 C6:1 A5:1 | F5:2 r:2 | r:1 D5:.5 F5:.5 G5:1 A5:1 | C6:1.5 A5:.5 G5:1 r:1 | A5:3 r:1 | r:2 C5:.5 D5:.5 F5:.5 G5:.5")
    koto = arp(p, [0, 2, 3, 4, 6, 4, 3, 2], 57, 4, v=.55); ep = s.play(stabs(p, "x.....x...x.....", 58, 4, long_=1.3, v=.55), RHODES, "fr"); pad = s.pad(held(p, 55, 4, v=.6), 1100, .8, 1.2)
    x = mix((s.room(s.echo(s.play(koto, KOTO, pan=-.25), .75, .35, .22), 1.8, .28), -21), (s.room(ep, 1.6, .2), -22), (s.room(pad, 2.5, .3), -25), (s.room(s.play(shift(tune, 32), SHAKU, "fr"), 2.4, .42), -16.5), (s.room(s.play(shift(tune, 32, 12, .5), FLUTE), 2.4, .4), -25), (s.room(s.echo(s.play(calm, CELESTA, pan=.25), .75, .4, .35), 2.4, .4), -18.5),
            (s.room(s.play(shift(mel("r:2 F5:.5 G5:.5 A5:1 | r:4 | r:2 D5:.5 F5:.5 G5:1 | C5:.5 D5:.5 F5:1 r:2 | r:4 | r:3 A5:.5 G5:.5 | r:4 | F5:1 D5:1 A4:2", 0), 32, 0, .75), KOTO, pan=.3), 2.0, .35), -21))
    b = s.beat_("soft", {"kick": "X......x..x.....", "rim": "....x.......x..-", "shaker": "x.-.x.-.x.-.x.--", "wood": ("." * 14 + "x.") + "." * 16}, {"kick": .8, "rim": .55, "shaker": .5, "wood": .35}); sub = s.bass(low(p, "0______.0_5_____", 34, v=.75), 420, sub=1.0, release=.12)
    s.add("a", finish(mix((s.duck(x, "X......x..x.....", .22), -15), (s.room(b, .9, .12), -22), (sub, -24)), -16.5)); s.add("e", finish(voice_e(s, shift(tune, 32) + shift(calm, 0, -12), 2, 0, p, OOH), -22, k=0)); return s

# ------------------------------------------------------------------ the four places

def meadow():
    """Level look 0. Bright, quick, a little cheeky: koto, marimba and flute over a bouncing beat, in D."""
    s = Song("meadow", 150, 32); A = names("G A F#m7 Bm7 G A D D"); B = names("Em7 F#m7 G A Em7 F#m7 G A"); T = names(UNDER, 2); p = A + A + B + T; tune = mel(TUNE, 2)
    a1 = mel("F#5:.75! A5:.75 B5:.5 A5:.5 F#5:.5 E5:1 | E5:.5 F#5:.5 E5:.5 D5:.5 B4:1 r:1 | D5:.75! E5:.75 F#5:.5 E5:.5 D5:.5 A4:1 | B4:2.5 r:1.5 | B4:.75 D5:.75 E5:.5 F#5:.5 E5:.5 D5:1 | E5:.75 F#5:.75 A5:.5 B5:.5! A5:.5 F#5:1 | F#5:1.5 E5:.5 D5:2 | r:2 A4:.5 B4:.5 D5:.5 E5:.5")
    a2 = until(a1, 24) + shift(mel("F#5:1.5 A5:.5 B5:1 D6:1! | A5:3 r:1"), 24); b1 = mel("G5:1.5 F#5:.5 E5:1.5 D5:.5 | A5:1.5 F#5:.5 E5:2 | B5:1.5! A5:.5 F#5:1 A5:1 | E5:.5 F#5:.5 E5:.5 D5:.5 E5:2 | G5:1.5 F#5:.5 E5:1.5 D5:.5 | A5:1.5 F#5:.5 E5:1 F#5:1 | B5:.75! A5:.75 B5:.5 D6:.75 B5:.75 A5:.5 | E5:1 A5:1 E5:.5 D5:.5 B4:1"); top = a1 + shift(a2, 32) + shift(b1, 64) + shift(tune, 96)
    # always there
    mar = s.play(arp(p, [0, 3, 2, 4, 3, 2, 4, 5], 62, 3, v=.62), MARIMBA, pan=-.3); plk = s.duck(s.echo(s.pluck(arp(p, [None, 5, None, 4, None, 6, 5, None], 62, 3, v=.5), 1.1, .16, .35), .75, .4, .35), "X.......X.......", .3)
    bits = mel("r:4 | r:2 F#5:.5 E5:.5 D5:1 | r:4 | r:1 B4:.5 D5:.5 E5:.5 F#5:.5 A5:1 | r:4 | r:2 A5:.5 F#5:.5 E5:1 | r:4 | r:1 A5:.5 B5:.5 A5:.5 F#5:.5 E5:1"); koto = s.play(bits + shift(bits, 32) + shift(bits, 64, 0) + shift(mel("B4:2 r:2 | r:4 | B4:2 r:2 | r:2 F#4:.5 A4:.5 B4:1 | r:4 | r:4 | r:4 | r:1 B4:.5 D5:.5 F#5:1 B5:1"), 96), KOTO, pan=.2)
    pad = s.pad(held(p, 57, 4, v=.6), 1500, .35, .7); a = mix((s.room(mar, 1.2, .18), -18.5), (plk, -22), (s.room(koto, 1.8, .3), -17.5), (s.room(pad, 2, .25), -23), (s.bass(low(p, "0_____0_____0_5_", 38, v=.7), 500, release=.1), -23),
            (s.room(s.beat_("soft", {"shaker": "x-x-X-x-x-x-X-x-", "wood": "x..x..x...x.x...", "rim": "....x.......x..."}, {"shaker": .55, "wood": .4, "rim": .4}), .8, .15), -24))
    # in a fight
    kick = rows("X.....x...X.....", "X.....x...X..x..") ; full = rows(*[kick] * 3, "X.....x...X.....", "X...X...X.X.X.X."); drums = s.beat_("std", {"kick": full, "snare": rows(*["....X..-.-..X..-"] * 7, "....X..-x.x.X.xX"), "hat": "x-X-x-X-x-X-x-X-", "open": "..x...x...x...x.", "taiko": rows("X...............", Z, "X.........x.....", Z, "X...............", Z, "X.........x.....", "........x.x.x.X."), "crash": rows("X...............", *[Z] * 7), "clap": "............X..."}, {"hat": .55, "open": .35, "clap": .35, "taiko": .8, "crash": .8})
    bas = s.bass(low(p, "0.80.80.0.80.857", 38, v=.95), 900, sub=.8, decay=.22); stb = s.play(stabs(p, "..x...x...x..x..", 66, 3, long_=.28, v=.75), STR, "ms") + s.play(stabs(p, "X.....x...X.....", 60, 3, long_=.35, v=.7), BRASS, "fr") * .30
    ld = s.lead(top, 5, 11, .4, .9, sub=0) * .75 + s.play(top, FLUTE, "fr") * .7 + s.play(top, KOTO) * .55; hi = s.play(shift(held(T, 74, 3, v=.55), 96) + shift(held(B, 74, 3, v=.5), 64), STR, "ms"); gl = s.play(shift(tune, 96, 12, .6), GLOCK, "fr") * .3
    m = s.duck(mix((bas, -19.5), (s.wide(s.room(stb, 1.2, .2)), -20.5), (s.room(hi, 2, .3), -24)), full, .4); s.add("a", finish(a, -19)); s.add("b", finish(m + mix((s.room(drums, .7, .07), -16.5), (s.room(s.echo(hp(ld, 200), .75, .3, .18), 1.6, .22), -14.5), (s.room(gl, 2, .3), -26)), -14.5)); s.add("e", finish(voice_e(s, top, 2, -12, p), -20, k=0)); return s

def ruins():
    """Level look 1. Red grass and old stone: shakuhachi, shamisen and big drums, in E minor with a dark F."""
    s = Song("ruins", 138, 32); A = names("Em Em FM7 Em Em Em C D"); B = names("Am7 Bm7 C D Am7 Bm7 C B7"); T = names(UNDER, -5); p = A + A + B + T; tune = mel(TUNE, 7)
    a1 = mel("E5:2.5! D5:.5 E5:.5 G5:.5 | E5:1.5 D5:.5 B4:2 | A4:1.5 B4:.5 D5:1.5 B4:.5 | B4:3 r:1 | E5:1.5! G5:.5 A5:1.5 G5:.5 | B5:1.5 A5:.5 G5:1 E5:1 | G5:1 E5:1 D5:1 B4:1 | A4:1 B4:1 D5:2"); a2 = until(a1, 24) + shift(mel("G5:1 A5:1 B5:1 D6:1! | B5:1 A5:.5 G5:.5 E5:2"), 24)
    b1 = mel("A5:1.5! G5:.5 E5:1 D5:1 | B4:1 D5:1 E5:2 | G5:1.5! E5:.5 D5:1 B4:1 | D5:1 E5:.5 D5:.5 B4:2 | A5:1.5! G5:.5 E5:1 G5:1 | B5:2 A5:1 F#5:1 | E5:1 G5:1 A5:1 G5:1 | B5:3 r:1"); top = a1 + shift(a2, 32) + shift(b1, 64) + shift(tune, 96)
    sh = mel("r:2 E5:2 | D5:.5 E5:.5 B4:3 | r:4 | r:1 A4:.5 B4:.5 E4:2 | r:2 G5:1 E5:1 | D5:1 B4:3 | r:4 | r:2 D5:1 B4:1"); drone = s.pad([(i * 8, 8, n, .7) for i in range(16) for n in (40, 47, 52)], 700, 1.0, 1.5); ko = s.play(arp(p, [0, None, 3, 2, None, 4, 3, None], 57, 3, v=.6), KOTO, pan=-.3)
    a = mix((s.room(drone, 3, .4), -23), (s.room(s.play(sh + shift(sh, 32) + shift(sh, 64, 0, .8), SHAKU, "fr"), 3, .5), -16), (s.room(s.echo(ko, .75, .35, .25), 2.2, .35), -18.5), (s.room(s.play(held(p, 55, 3, v=.45), STR), 2.5, .4), -23), (s.bass(low(p, "0_______0_____5_", 34, v=.7), 380, release=.12), -24),
            (s.room(s.beat_("deep", {"taiko": rows("X.....x...x.....", "X.........x.x..."), "wood": "..x...x...x.x...", "shaker": "x-.-x-.-x-.-x-.-"}, {"taiko": .8, "wood": .35, "shaker": .4}), 2.2, .3), -21))
    kick = rows("X..x..X...X.....", "X..x..X...X..x.."); drums = s.beat_("deep", {"kick": kick, "snare": rows(*["....X.......X..-"] * 3, "....X..-..x.X.x."), "hat": "x-x-X-x-x-x-X-x-", "taiko": rows("X..x..x.X..x..x.", "X..x..x.X.x.x.xX"), "tomhi": rows("......x.......x.", "....x...x.x.x.x."), "tomlo": rows("...x.......x....", "..x...x....x...."), "crash": rows("X...............", *[Z] * 7), "clap": "....x.......x..."}, {"hat": .4, "taiko": .95, "tomhi": .5, "tomlo": .6, "clap": .45, "crash": .8})
    r = {"E": "E3 E3 G3 E3 A3 E3 B3 A3 E3 E3 D4 B3 A3 G3 A3 B3"}; line = []
    for i, c in enumerate(p): rt = chord(c)[0]; pat = [0, 0, 3, 0, 5, 0, 7, 5, 0, 0, 10, 7, 5, 3, 5, 7] if "m" in c else [0, 0, 4, 0, 7, 0, 9, 7, 0, 0, 12, 9, 7, 4, 7, 9]; b0 = 52 + (rt - 4) % 12; b0 -= 12 if b0 > 59 else 0; line += [(i * 4 + k / 4, .22, b0 + q, 1.0 if k % 4 == 0 else .7) for k, q in enumerate(pat)]
    sham = s.play(line, SHAM, "fr", pan=.25) + s.pluck(line, .9, .10, .25) * .25; spic = s.play(arp(p, [0, 0, 2, 0, 1, 0, 2, 1], 52, 3, step=.25, long_=.5, v=.75) , STR, "ms", loose=.003); bas = s.bass(low(p, "0..0..0.0..0..57", 34, v=.95), 800, sub=.85, decay=.25)
    ld = s.play(top, SHAKU, "fr") * 1.0 + s.lead(top, 5, 12, .5, .8, .012) * .7 + s.play(shift(top, 0, -12, .8), CELLO, "ms") * .45; cho = s.play(shift(held(B + T, 62, 3, v=.65), 64), CHOIR)
    m = s.duck(mix((bas, -20), (s.room(spic, 1.5, .25), -21), (s.room(cho, 2.8, .4), -22.5)), kick, .35); s.add("a", finish(a, -19.5)); s.add("b", finish(m + mix((s.room(drums, 1.1, .13), -16), (s.room(sham, 1.0, .16), -20), (s.room(s.echo(hp(ld, 180), .75, .3, .16), 2.0, .28), -14.5)), -14.5)); s.add("e", finish(voice_e(s, top, 3, -12, p, OOH), -20, k=0)); return s

def court():
    """Level look 3. Purple stone and glowing cubes: glassy runs, bells and a choir over a slow, heavy beat, in F# minor."""
    s = Song("court", 126, 24); A = names("F#m9 F#m9 DM7 E AM7 F#m9 DM7 E"); B = names("Bm7 C#m7 DM7 E Bm7 A D C#7"); T = names(UNDER, -3); p = A + B + T; tune = mel(TUNE, 9 - 12)
    a1 = mel("r:.5 C#5:.5 E5:.5 F#5:1.5! E5:1 | C#5:1.5 B4:.5 A4:2 | r:.5 F#4:.5 A4:.5 B4:1.5! C#5:1 | E5:3 r:1 | r:.5 C#5:.5 E5:.5 F#5:1.5! A5:1 | B5:1.5 A5:.5 F#5:2 | r:.5 E5:.5 F#5:.5 A5:1.5! F#5:1 | E5:2 C#5:1 B4:1"); b1 = mel("F#5:2! E5:1 C#5:1 | E5:2 C#5:1 B4:1 | A4:.5 B4:.5 C#5:1 E5:1 F#5:1 | E5:3 r:1 | F#5:2! E5:1 F#5:1 | A5:2 F#5:1 E5:1 | F#5:.75 A5:.75 B5:.5 C#6:2! | B5:1 G#5:1 F5:1 C#5:1"); top = a1 + shift(b1, 32) + shift(tune, 64)
    run = s.pluck(arp(p, [0, 2, 4, 5, 7, 5, 4, 2, 1, 3, 5, 6, 8, 6, 5, 3], 57, 4, step=.25, v=.6), 1.2, .14, [-.5, 0, .5, 0]); bel = s.play(mel("F#6:4 | r:2 C#6:2 | r:4 | B5:2 E6:2 | r:4 | A5:4 | r:2 F#6:2 | r:4") + shift(mel("r:4 | E6:4 | r:4 | B5:2 C#6:2 | r:4 | r:2 A5:2 | r:4 | C#6:4"), 32) + shift(mel("r:2 C#6:2 | r:4 | r:2 F#6:2 | r:4 | r:4 | r:2 E6:2 | r:4 | F#6:4"), 64), VIBES, pan=.3)
    a = mix((s.room(s.echo(run, .75, .5, .4), 2.2, .3), -18.5), (s.room(s.echo(bel, 1.5, .5, .4), 3.2, .5), -17.5), (s.room(s.play(held(p, 58, 4, v=.55), CHOIR), 3, .4), -21.5), (s.room(s.pad(held(p, 54, 4, v=.6), 1000, .8, 1.2), 3, .4), -24), (s.bass(low(p, "0_________0_____", 32, v=.8), 300, release=.15), -23),
            (s.room(s.beat_("deep", {"kick": rows("X.........x.....", "X..............."), "rim": "........x.....-.", "shaker": "x.-.x.-.x.-.x.-.", "wood": rows(Z, "......x..x......")}, {"kick": .7, "rim": .5, "shaker": .4, "wood": .35}), 1.8, .28), -23))
    kick = rows("X.....x..xX.....", "X..x......X..x.."); drums = s.beat_("deep", {"kick": kick, "snare": rows(*["........X......."] * 3, "........X..x.xXx"), "clap": "........X.......", "hat": rows("x-x-x-xxx-x-x-x-", "x-x-xxx-x-x-xxxx"), "open": "....x.......x...", "tomlo": rows(Z, "............x.x."), "crash": rows("X...............", *[Z] * 7), "taiko": rows("X...............", Z)}, {"hat": .5, "open": .3, "clap": .6, "crash": .8, "taiko": .8, "snare": 1.1})
    bas = s.bass(low(p, "0__0__0_..0_5_7_", 32, v=.95), 1000, .35, .9); sync = s.pluck(stabs(p, "x..x..x...x..x..", 64, 3, long_=.2, v=.7), 1.3, .12, -.2, 10, True); ld = s.lead(top, 7, 14, .35, 1.0, .01, .12, .2, .03) * 1.0 + s.play(shift(top, 0, 12, .45), CELESTA) * .4; hi = s.play(held(p, 73, 3, v=.5), STR, "ms")
    m = s.duck(mix((bas, -19.5), (s.room(sync, 1.4, .25), -21), (s.room(hi, 2.5, .35), -24)), kick, .45); s.add("a", finish(a, -19)); s.add("b", finish(m + mix((s.room(drums, .9, .1), -16), (s.room(s.echo(hp(ld, 200), .75, .35, .22), 2.0, .28), -14.5)), -14.5)); s.add("e", finish(voice_e(s, top, 2, -12, p, OOH), -20, k=0)); return s

def wharf():
    """Level look 4. Snow and lanterns at night: a music box and warm chords, and a very fast beat under them, in C minor."""
    s = Song("wharf", 172, 32); A = names("AbM7 Bb Gm7 Cm9 AbM7 Bb Cm7 Cm7"); B = names("Fm7 Gm7 AbM7 Bb Fm7 Gm7 AbM7 G7"); T = names(UNDER, 3); p = A + A + B + T; tune = mel(TUNE, 3)
    a1 = mel("G5:1.5! F5:.5 Eb5:1 C5:1 | F5:1.5 Eb5:.5 C5:2 | Bb4:1 C5:1 D5:1 F5:1 | G5:3 r:1 | G5:1.5! F5:.5 Eb5:1 G5:1 | Bb5:1.5 G5:.5 F5:2 | Eb5:1 F5:1 G5:1 Bb5:1 | C6:3! r:1"); a2 = until(a1, 16) + shift(mel("C6:1.5! Bb5:.5 G5:1 F5:1 | F5:1.5 Eb5:.5 D5:2 | C5:1 Eb5:1 F5:1 G5:1 | C5:3 r:1"), 16); b1 = mel("C6:2! Bb5:1 G5:1 | F5:2 G5:2 | Eb5:1 F5:1 G5:1 Bb5:1 | F5:3 D5:1 | C6:2! Bb5:1 C6:1 | D6:2 Bb5:2 | G5:1.5 F5:.5 Eb5:1 C5:1 | F5:2 G5:2"); top = a1 + shift(a2, 32) + shift(b1, 64) + shift(tune, 96)
    box = s.play(arp(p, [0, 4, 2, 5, 3, 6, 5, 4], 64, 4, v=.55), BOX, pan=.25) * .8 + s.play(arp(p, [None, None, 3, None, None, 5, None, None], 64, 4, v=.5), CELESTA, pan=-.3) * .9; ep = s.play(stabs(p, "x.........x.....", 59, 4, long_=1.6, v=.55), RHODES, "fr"); pad = s.pad(held(p, 56, 4, v=.6), 1100, .6, 1.0)
    ko = mel("r:4 | r:2 C5:1 Eb5:1 | r:4 | G4:1 Bb4:1 C5:2 | r:4 | r:2 G5:1 F5:1 | r:4 | r:1 C5:1 Eb5:1 G5:1"); a = mix((s.room(s.echo(box, .75, .4, .28), 2.4, .38), -17.5), (s.room(ep, 1.8, .25), -20.5), (s.room(pad, 2.6, .35), -23.5), (s.room(s.play(ko + shift(ko, 32) + shift(ko, 64) + shift(ko, 96, 0, .6), KOTO, pan=.15), 2.2, .35), -18), (s.bass(low(p, "0_______0_______", 34, v=.75), 380, release=.15), -23.5),
            (s.room(s.beat_("soft", {"kick": rows("X.........x.....", "X...............",), "rim": "........x.......", "shaker": "x.x-x.x-x.x-x.x-", "ride": "x...x...x...x..."}, {"kick": .7, "rim": .55, "shaker": .45, "ride": .3}), 1.2, .2), -24))
    kick = rows("X.........X.....", "X.x.......X....."); fill = rows(*[rows("....X..-.-..X..-", "....X..-.-..X.--")] * 3, "....X..-.-..X..-", "....X.x-x.x.XxXx"); drums = s.beat_("std", {"kick": kick, "snare": fill, "hat": "x-x-x-x-x-x-x-x-", "ride": "X...x...X...x...", "open": "......x.......x.", "crash": rows("X...............", *[Z] * 7), "taiko": rows("X...............", *[Z] * 3), "tomhi": rows(*[Z] * 3, "..........x...x.")}, {"hat": .42, "ride": .5, "open": .3, "crash": .75, "tomhi": .5})
    bas = s.bass(low(p, rows("0________.0__.0_", "0_____5_..7_8_5_"), 34, v=.95), 750, .5, 1.0, .06); sh = s.play(stabs(p, "x..x....x..x..x.", 60, 2, long_=.2, v=.8), SHAM, "fr", pan=-.25); ld = s.lead(top, 7, 12, .3, .95, .008, .1, .18) * .95 + s.play(top, VIBES) * .55 + s.play(shift(top, 0, 0, .7), FLUTE, "fr") * .4; hi = s.play(held(p, 76, 3, v=.5), STR, "ms")
    m = s.duck(mix((bas, -19), (s.room(hi, 2.5, .35), -23.5), (s.room(sh, 1.2, .2), -22.5)), kick, .4); s.add("a", finish(a, -19)); s.add("b", finish(m + mix((s.room(drums, .8, .08), -16), (s.room(s.echo(hp(ld, 220), .75, .35, .2), 2.0, .28), -14.5)), -14.5)); s.add("e", finish(voice_e(s, top, 2, -12, p), -20, k=0)); return s

# ------------------------------------------------------------------ guards and bosses

def riff(p, minor, major, at=45, v=(1.0, .72), long_=.23):
    out = []
    for i, c in enumerate(p):
        rt = chord(c)[0]; b0 = at + (rt - at) % 12; b0 -= 12 if b0 > at + 7 else 0; pat = minor if "m" in c else major; out += [(i * 4 + k / 4, long_, b0 + q, v[0] if k % 4 == 0 else v[1]) for k, q in enumerate(pat) if q is not None]
    return out

def guard():
    """Bramble, Kasa, Tatsu. Shamisen, taiko and a driving beat, in A minor."""
    s = Song("guard", 160, 32); A = names("Am Am F G Am Am F E7"); B = names("Dm Em F G Dm Em F E7"); T = names(UNDER); p = A + A + B + T; tune = mel(TUNE)
    a1 = mel("A4:.75! C5:.75 D5:.5 E5:1.5 D5:.5 | E5:.5 G5:.5 E5:1 r:2 | C5:.75! D5:.75 E5:.5 G5:1.5 E5:.5 | D5:3 r:1 | A4:.75! C5:.75 D5:.5 E5:1.5 G5:.5 | A5:.5 G5:.5 E5:1 r:2 | C5:.5 D5:.5 E5:.5 D5:.5 C5:1 A4:1 | B4:2 E5:2"); a2 = until(a1, 24) + shift(mel("A5:.5! G5:.5 E5:.5 G5:.5 A5:1 C6:1 | B5:2 E5:2"), 24); b1 = mel("D5:1.5! E5:.5 G5:1 A5:1 | G5:1.5 E5:.5 D5:2 | C5:1.5! D5:.5 E5:1 G5:1 | D5:3 r:1 | D5:1.5! E5:.5 G5:1 A5:1 | B5:1.5 A5:.5 G5:2 | A5:.75 G5:.75 E5:.5 D5:1 C5:1 | E5:3 r:1"); top = a1 + shift(a2, 32) + shift(b1, 64) + shift(tune, 96)
    kick = rows("X..x..X.X..x..X.", "X..x..X.X..x.xX."); drums = s.beat_("std", {"kick": kick, "snare": rows(*["....X.......X..."] * 7, "....X.x.X.X.XxXX"), "hat": "x-x-x-x-x-x-x-x-", "taiko": rows("X..x..x.X..x..x.", "X..x..x.X..xx.xx"), "tomhi": rows(Z, "......x.x....x.."), "crash": rows("X...............", *[Z] * 7), "open": "..x...x...x...x."}, {"hat": .42, "taiko": .9, "crash": .8, "tomhi": .5, "open": .3})
    sham = riff(p, [0, 0, 3, 0, 5, 3, 0, 7, 0, 0, 10, 7, 5, 3, 5, 0], [0, 0, 4, 0, 7, 4, 0, 7, 0, 0, 12, 7, 9, 7, 4, 0], 57); sh = s.play(sham, SHAM, "fr", pan=.3) + s.pluck(sham, 1.0, .09, .3) * .25; gt = s.play(stabs([c.rstrip("m7") + "5" if c != "E7" else "E5" for c in p], "X..x..X.X..x..X.", 45, 2, long_=.22, v=.8), GUIT, "fr", pan=-.3); br = s.play(stabs(p, rows("X.....X.........", Z), 60, 3, long_=.5, v=.85), BRASS, "fr"); bas = s.bass(low(p, "0.00.00.0.00.057", 33, v=.95), 900, sub=.85, decay=.2)
    ld = s.lead(top, 5, 11, .45, 1.0) * .9 + s.play(top, SHAKU, "fr") * .55 + s.play(shift(top, 0, -12, .85), HORN) * .5; m = s.duck(mix((bas, -20), (s.room(gt, .8, .12), -21.5), (s.room(br, 1.4, .25), -20.5)), kick, .3)
    s.add("a", finish(m + mix((s.room(drums, .9, .1), -16), (s.room(sh, .9, .14), -19.5), (s.room(s.echo(hp(ld, 190), .75, .3, .16), 1.7, .24), -14.5)), -14.5))
    run = s.play(arp(p, [0, 1, 2, 3, 4, 3, 2, 1], 69, 3, step=.25, long_=.6, v=.75), STR, "ms", loose=.003); cho = s.play(held(p, 64, 4, v=.85), CHOIR); more = s.beat_("std", {"hat": "xxxxXxxxxxxxXxxx", "tomlo": rows("..x..x....x..x..", "..x..x..x.x.x.x."), "clap": "....X.......X...", "taiko": "X.X...X.X.X...X."}, {"hat": .4, "tomlo": .6, "clap": .5, "taiko": .6}); s.add("b", finish(s.duck(mix((s.room(run, 1.6, .25), -18.5), (s.room(cho, 2.4, .35), -18), (s.play(shift(top, 0, 12, .6), GLOCK, "fr"), -26)), kick, .3) + mix((s.room(more, .9, .12), -21)), -18.5, k=.3)); s.add("e", finish(voice_e(s, top, 2, -12, p), -20, k=0)); return s

def tempest():
    """The Shardback. A thunderstorm: low brass, drums from all sides, in C minor with a tritone in its bones."""
    s = Song("tempest", 168, 32); A = names("Cm Cm Ab G Cm Cm Db G7"); B = names("Fm Gm Ab Bb Fm Gm Ab G7"); C = names("Cm Bb Ab Gm Fm Eb Db G7"); p = A + A + B + C
    a1 = mel("C5:1.5! Eb5:.5 C5:1 F#5:1 | F5:1.5 Eb5:.5 C5:2 | Ab4:1 C5:1 Eb5:1.5 D5:.5 | B4:2 G4:2 | C5:1.5! Eb5:.5 C5:1 G5:1 | Ab5:1.5 G5:.5 Eb5:2 | F5:1 Ab5:1 F5:1 Db5:1 | D5:2 G5:2", -12); b1 = mel("C5:2! F5:1 Ab5:1 | G5:2 D5:2 | Eb5:2! Ab5:1 C6:1 | Bb5:3 r:1 | C6:2! Ab5:1 F5:1 | D5:2 G5:2 | Ab5:1.5 G5:.5 F5:1 Eb5:1 | D5:2 B4:2"); c1 = mel("G5:.5 C6:1.5! Bb5:.5 G5:.5 Eb5:1 | D5:1.5 F5:.5 r:2 | Eb5:.5 Ab5:1.5! G5:.5 Eb5:.5 C5:1 | D5:2 r:2 | F5:.5 Ab5:1.5! G5:.5 F5:.5 C5:1 | Eb5:1.5 G5:.5 r:2 | F5:.5 Db6:1.5! C6:.5 Ab5:.5 F5:1 | G5:3 r:1"); top = shift(a1, 0, 12) + shift(a1, 32, 12) + shift(b1, 64) + shift(c1, 96)
    kick = rows("X..X..X...X..X..", "X..X..X...X.X.X."); drums = s.beat_("deep", {"kick": kick, "snare": rows(*["....X.......X..."] * 3, "....X...X.x.XxXx"), "hat": "x-x-x-x-x-x-x-x-", "taiko": rows("X.xx..X.X.xx..X.", "X.xx..X.X.x.x.xx"), "tomlo": rows("......x...x.....", "..x...x...x.x.x."), "crash": rows("X...............", *[Z] * 3)}, {"hat": .36, "taiko": 1.0, "tomlo": .7, "crash": .7})
    r = riff(p, [0, None, 0, 3, None, 0, 6, 5, 0, None, 0, 3, None, 5, 3, 0], [0, None, 0, 4, None, 0, 7, 7, 0, None, 0, 4, None, 7, 4, 0], 36, long_=.3); br = s.play(r, TROMB, "ms") + s.play(shift(r, 0, 12, .8), HORN, "ms") * .6; ost = s.play(riff(p, [0, 7, 3, 7, 0, 7, 3, 7, 0, 8, 3, 8, 0, 7, 3, 7], [0, 7, 4, 7, 0, 7, 4, 7, 0, 9, 4, 9, 0, 7, 4, 7], 60, (.9, .65)), STR, "ms", loose=.003); bas = s.bass(low(p, "0_.00_.00_.0_.30", 36 - 12 + 0, v=.95), 1100, .4, 1.0)
    ld = s.play(top, BRASS, "ms") * .8 + s.play(shift(top, 0, -12), HORN) * .7 + s.lead(top, 5, 13, .4, .8, .012) * .7; tim = s.play([(i * 4 + t, .5, 36 + (chord(c)[0]) % 12, v) for i, c in enumerate(p) for t, v in ((0, 1.0), (2.5, .7), (3, .8), (3.5, .9))], TIMP); m = s.duck(mix((bas, -20.5), (s.room(br, 1.4, .22), -17.5), (s.room(ost, 1.6, .25), -20)), kick, .3)
    s.add("a", finish(m + mix((s.room(drums, 1.3, .14), -16), (s.room(tim, 1.8, .25), -23), (s.room(hp(ld, 160), 2.0, .28), -14.5)), -14))
    bolt = s.pluck(arp(p, [0, 3, 5, 7, 6, 4, 2, 1], 66, 4, step=.25, v=.8), 1.4, .10, [-.6, .2, .6, -.2], 12, True); cho = s.play(held(p, 63, 4, v=.95), CHOIR) + s.play(held(p, 51, 3, v=.8), CHOIR) * .7; more = s.beat_("deep", {"hat": "xxxxXxxxxxxxXxxx", "tomhi": rows("x..x..x.x..x..x.", "x.xx..x.xxx.x.xx"), "clap": "....X.......X...", "crash": rows("........x.......", Z)}, {"hat": .4, "tomhi": .6, "clap": .5, "crash": .4}); trem = s.play(held(p, 79, 3, v=.7), TREM, "ms")
    s.add("b", finish(s.duck(mix((s.room(s.echo(bolt, .75, .35, .25), 1.6, .25), -19), (s.room(cho, 2.6, .35), -17), (s.room(trem, 2.2, .3), -21)), kick, .3) + mix((s.room(more, 1.0, .14), -21)), -17.5, k=.3)); s.add("e", finish(voice_e(s, top, 2, -12, p, OOH), -20, k=0)); return s

def vesper():
    """The Stormbell. A waltz: a music box and bells far up, a choir under water, and a storm that turns with them, in G minor."""
    s = Song("vesper", 174, 48, 3); A = names("Gm Gm Eb Eb Cm Cm D7 D7 Gm Gm Eb Eb Ab Ab D7 D7"); B = names("Cm Cm Dm Dm Eb Eb F F Cm Cm Dm Dm Eb Eb D7 D7"); C = names("Eb Eb F F Gm Gm Bb Bb Eb Eb F F D7 D7 Gm Gm"); p = A + B + C; bt = 3
    a1 = mel("D6:3! | Bb5:2 A5:1 | G5:3 | r:1 Bb5:1 C6:1 | Eb6:2! D6:1 | C6:2 G5:1 | A5:3 | r:3 | D6:3! | Bb5:2 C6:1 | G5:3 | r:1 G5:1 Bb5:1 | C6:2 Ab5:1 | Eb6:2 C6:1 | D6:3 | r:3", 0, 3); b1 = mel("G5:1 C6:2! | Eb6:2 D6:1 | A5:1 D6:2! | F6:2 D6:1 | G5:1 Eb6:2! | G6:2 F6:1 | F6:2 C6:1 | A5:3 | G5:1 C6:2! | Eb6:2 D6:1 | A5:1 D6:2! | F6:2 A6:1 | G6:2! F6:1 | Eb6:2 C6:1 | D6:3 | F#6:3", 0, 3)
    # the tune of the twins, as a waltz
    c1 = mel("G5:1 D6:2! | C6:1 D6:1 F6:1 | D6:2 C6:1 | r:3 | G5:1 D6:2! | C6:1 Bb5:1 C6:1 | G5:3 | r:3 | Bb5:1 C6:1 D6:1 | F6:1 G6:2! | F6:2 D6:1 | C6:3 | D6:1 C6:1 D6:1 | C6:1 A5:1 F#5:1 | G5:3 | r:3", 0, 3); top = seq(a1, b1, c1, bars=16, beats=3)
    box = s.play(top, BOX) * 1.0 + s.play(top, CELESTA) * .7 + s.play(shift([n for n in top if n[1] >= 2], 0, -12, .7), BELLS) * .35; harp = s.play(arp(p, [0, 2, 3, 4, 3, 2], 57, 3, 3, v=.7), HARP, pan=-.2); cho = s.play(held(p, 58, 4, 3, v=.65, long_=1.05), CHOIR); piz = s.play([(i * 3, .8, 36 + (chord(c)[0] - 0) % 12, .95) for i, c in enumerate(p)] + [n for n in stabs(p, "....x...x...", 60, 3, 3, .3, .6)], PIZZ)
    vl = s.play(shift([n for n in top], 0, -12, .8), STR, "ms"); kick = "X...........X.......x..."; drums = s.beat_("deep", {"kick": kick, "snare": rows("............X...........", "............X......-..x."), "hat": "x.-.x.-.x.-.", "ride": "X...x...x...", "taiko": rows("X.......x...........x...", "X.......x.......x...x.x."), "crash": rows("X" + "." * 23, *["." * 24] * 3)}, {"hat": .4, "ride": .4, "taiko": .9, "crash": .6}); bas = s.bass(low(p, "0_______0_5_", 31, 3, v=.9), 600, .25, 1.0, .08)
    m = s.duck(mix((bas, -21), (s.room(cho, 3.0, .4), -19.5), (s.room(harp, 2.0, .3), -20), (s.room(vl, 2.2, .3), -19)), kick, .25); s.add("a", finish(m + mix((s.room(drums, 1.5, .18), -17.5), (s.room(piz, 1.4, .25), -21), (s.room(s.echo(box, 1.0, .4, .3), 2.8, .42), -14.5)), -14.5))
    run = s.play(arp(p, [0, 1, 2, 3, 4, 5, 6, 5, 4, 3, 2, 1], 67, 3, 3, .25, .6, .8), STR, "ms", loose=.003); ld = s.lead(shift(top, 0, -12), 5, 14, .3, .9, .012, .12, .2) * .8 + s.play(shift(top, 0, -12), BRASS, "ms") * .5; more = s.beat_("deep", {"kick": "....X...X.......X...X...", "hat": "xxxxxxxxxxxx", "tomhi": rows("..x..x..x.....x..x..x...", "..x..x..x.x.x.x..x..x.xx"), "clap": "............X..........."}, {"hat": .4, "tomhi": .6, "clap": .5, "kick": .7}); org = s.play(held(p, 55, 4, 3, v=.6), ORGAN, "fr")
    s.add("b", finish(s.duck(mix((s.room(run, 1.8, .28), -19), (s.room(org, 2.6, .35), -21.5)), kick, .3) + mix((s.room(more, 1.0, .14), -20), (s.room(s.echo(hp(ld, 220), 1.0, .3, .2), 2.0, .28), -17)), -17, k=.4)); s.add("e", finish(voice_e(s, top, 3, -12, p, OOH), -20, k=0)); return s

def aurelion():
    """The Prism Sovereign. Organ, choir and brass for a king; and at the end the twins' tune, louder than all of it. D minor."""
    s = Song("aurelion", 156, 32); A = names("Dm Dm Bb C Dm Dm Gm A7"); B = names("Bb C Dm F Gm Dm Em A7"); B[6] = "Eb"; T = names(UNDER, 5); p = A + A + B + T; tune = mel(TUNE, 5)
    a1 = mel("D5:2! A5:2 | F5:1.5 E5:.5 D5:2 | F5:1.5 G5:.5 A5:1 Bb5:1 | G5:3 r:1 | D5:2! A5:2 | C6:1.5 Bb5:.5 A5:2 | Bb5:1 A5:1 G5:1 F5:1 | E5:2 A5:2"); a2 = until(a1, 20) + shift(mel("D6:2! A5:1 C6:1 | Bb5:1 A5:1 G5:1 Bb5:1 | A5:2 C#6:2"), 20)
    b1 = mel("D6:2! C6:1 Bb5:1 | C6:2 G5:2 | A5:2! D6:1 F6:1 | C6:3 r:1 | Bb5:2! A5:1 G5:1 | A5:2 D5:2 | Eb5:1 G5:1 Bb5:1 Eb6:1 | C#6:2 A5:2"); top = a1 + shift(a2, 32) + shift(b1, 64) + shift(tune, 96)
    kick = rows("X.....X...X...X.", "X.....X...X.X.X."); drums = s.beat_("deep", {"kick": kick, "snare": rows(*["....X.......X..."] * 7, "....X.x.X.X.XXXX"), "hat": "x-x-x-x-x-x-x-x-", "taiko": rows("X...x.x.X...x.x.", "X...x.x.X.x.x.xx"), "crash": rows("X...............", *[Z] * 3), "tomlo": rows(Z, "..........x.x.x.")}, {"hat": .36, "taiko": 1.0, "crash": .7, "tomlo": .6})
    ost = s.play(riff(p, [0, 0, 7, 0, 3, 0, 7, 0, 0, 0, 7, 0, 5, 3, 2, 3], [0, 0, 7, 0, 4, 0, 7, 0, 0, 0, 7, 0, 5, 4, 2, 4], 50, (1.0, .7)), STR, "ms", loose=.003); org = s.play(held(p, 57, 4, v=.75), ORGAN, "fr") + s.play([(i * 4, 4, 38 + (chord(c)[0] - 2) % 12, .8) for i, c in enumerate(p)], ORGAN, "fr") * .7; cho = s.play(held(p, 62, 4, v=.85), CHOIR); br = s.play(stabs(p, "X.....X...X.....", 60, 3, long_=.45, v=.9), BRASS, "ms"); bas = s.bass(low(p, "0_.0_.0_0_.0_.5_", 38 - 12, v=.95), 900, .2, 1.0)
    ld = s.play(top, BRASS, "ms") * .85 + s.play(shift(top, 0, -12), HORN) * .8 + s.play(top, STR, "ms") * .5; bel = s.play([(i * 4, 3, 62 + (chord(c)[0] - 2) % 12, .8) for i, c in enumerate(p) if i % 2 == 0], BELLS); m = s.duck(mix((bas, -21), (s.room(ost, 1.6, .25), -19.5), (s.room(org, 2.8, .35), -21.5), (s.room(cho, 2.8, .38), -18.5), (s.room(br, 1.6, .25), -20.5)), kick, .28)
    s.add("a", finish(m + mix((s.room(drums, 1.3, .14), -16.5), (s.room(bel, 3.2, .45), -23), (s.room(hp(ld, 160), 2.2, .3), -14.5)), -14))
    arpg = s.pluck(arp(p, [0, 2, 4, 5, 7, 5, 4, 2], 62, 3, step=.25, v=.7), 1.3, .12, [-.5, .1, .5, -.1], 10); ld2 = s.lead(top, 7, 13, .35, 1.0, .008, .12, .2); gl = s.play(shift(top, 0, 12, .7), GLOCK, "fr"); more = s.beat_("std", {"hat": "xxxxXxxxxxxxXxxx", "clap": "....X.......X...", "tomhi": rows("..x..x....x..x..", "..x..x..x.x.x.xx"), "open": "..x...x...x...x."}, {"hat": .4, "clap": .55, "tomhi": .55, "open": .35}); hi = s.play(held(p, 77, 3, v=.65), STR, "ms")
    s.add("b", finish(s.duck(mix((s.room(s.echo(arpg, .75, .35, .25), 1.6, .25), -20), (s.room(hi, 2.4, .32), -22)), kick, .3) + mix((s.room(more, .9, .12), -20.5), (s.room(s.echo(hp(ld2, 200), .75, .3, .2), 1.8, .26), -16), (s.room(gl, 2.2, .35), -25)), -17, k=.4)); s.add("e", finish(voice_e(s, top, 2, -12, p, OOH), -20, k=0)); return s

# ------------------------------------------------------------------ moments: they do not loop, so they end in silence

def fade(s, x, sec=1.2): n = int(sec * SR); x = x.copy(); x[-n:] *= np.linspace(1, 0, n)[:, None] ** 1.5; return x
def won():
    s = Song("won", 132, 4); p = ["Bb", "C", "D", "D"]; run = [(i * .25, .3, n, .7 + .02 * i) for i, n in enumerate((62, 64, 67, 69, 72, 74, 76, 79, 81, 84, 86))]; t = shift(mel("D5:.5 A5:1! G5:.5 A5:.5 C6:.5 A5:1 | G5:.5 A5:.5 C6:.5 E6:.5 D6:.5 C6:.5 A5:1 | F#5:.5 A5:.5 D6:2! r:1 | r:4"), 0)
    x = s.play(run, KOTO) * .8 + s.play(t, FLUTE, "fr") * .8 + s.play(t, BRASS, "ms") * .7 + s.lead(t, 5, 12, .3) * .5 + s.play(held(p[:3], 62, 4, v=.8) + [(8, 5, n, .8) for n in (62, 66, 69, 74)], STR) * .7 + s.play([(8, 5, n, .8) for n in (62, 66, 69)], CHOIR) * .6 + s.play([(8, 4, 86, .8), (8.25, 4, 90, .7), (8.5, 4, 93, .7)], GLOCK, "fr") * .4
    d = s.beat_("deep", {"taiko": "X.....x.X.....x.X.x.x.xxX......." + "." * 0 + "." * 32, "crash": Z + Z + "X..............." + Z}, {"taiko": 1.0}); d = np.concatenate([d[:len(d) * 13 // 16], np.zeros((len(d) - len(d) * 13 // 16, 2))]); s.add("a", fade(s, finish(mix((s.room(x, 2.4, .35), -15), (s.room(d, 1.8, .25), -19)), -15.5))); return s
def lost():
    s = Song("lost", 72, 2); t = mel("A5:.5 E5:1 D5:.5 C5:.5 A4:1.5 | r:4"); x = s.play(t, SHAKU, "fr") * 1.0 + s.play([(0, 4, n, .6) for n in (45, 52, 57, 60)], STR) * .7 + s.play([(0, 1, 45, .8), (.25, 1, 52, .6), (.5, 1, 57, .6), (3, 2, 45, .7), (3, 2, 57, .5)], KOTO) * .8 + s.pad([(0, 4, n, .6) for n in (45, 52, 57)], 700, .3, 1.5) * .6
    d = s.beat_("deep", {"taiko": "X..........x...." + Z}, {"taiko": 1.0}); s.add("a", fade(s, finish(mix((s.room(x, 2.8, .45), -16), (s.room(d, 2.2, .35), -21)), -17), 2.0)); return s

ALL = [home, ruins, court, wharf, guard, tempest, vesper, aurelion, won, lost]
OLD = [meadow]   # the meadow has a finished track now, cut into layers by layers.py. This was its first piece
if __name__ == "__main__":
    want = sys.argv[1:] or [f.__name__ for f in ALL]
    for f in ALL + OLD:
        if f.__name__ not in want: continue
        s = f()
        for k, x in s.layers.items():   # Echo is one voice, so one channel is enough
            if k == "e": x = x.mean(1, keepdims=True) 
            save(x, f"{OUT}/{s.name}_{k}.ogg", 2 if k == "e" else 4)
        print(s.name, "%.3f s" % (s.n / SR), {k: "%.1f LUFS" % loud(x) for k, x in s.layers.items()}, "together at most %.2f" % np.abs(sum(s.layers.values())).max(), flush=True)

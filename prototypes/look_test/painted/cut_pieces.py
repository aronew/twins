"""Cut the clean painting into separate pieces, so each one can move by itself (the way Dead Sols builds its places).
Run: python cut_pieces.py coral_plate.png        (needs opencv-contrib-python-headless)
Writes into pieces/: main.png (the island, sky cut away), behind.png (the same without what stands in front), sky.png,
one picture per moving piece, motion.png (R how much it sways, G falling water, B glass that glints) and pieces.json."""
import cv2, json, numpy as np, os, sys
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "pieces"); os.makedirs(OUT, exist_ok=True)
src = cv2.imread(sys.argv[1]); H, W = src.shape[:2]; h, s, v = cv2.split(cv2.cvtColor(src, cv2.COLOR_BGR2HSV))
def area(*ps):
    m = np.zeros((H, W), np.uint8)
    for p in ps: cv2.fillPoly(m, [np.array(p, np.int32)], 255)          # one by one: in a single call, overlaps would cancel out
    return m
def tidy(m, close=5, least=60):
    m = cv2.morphologyEx(m, cv2.MORPH_CLOSE, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (close, close)))
    n, lab, st, _ = cv2.connectedComponentsWithStats(m); keep = np.zeros(n, bool); keep[1:] = st[1:, 4] >= least; return np.where(keep[lab], 255, 0).astype(np.uint8)
def soft(m, r=.8): return cv2.GaussianBlur(m, (0, 0), r)
def grow(m, k): return cv2.dilate(m, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2*k+1, 2*k+1)))
def nearest(im, hole):
    """Every pixel of the hole takes the colour of the nearest one outside it, a little blurred."""
    _, lab = cv2.distanceTransformWithLabels(np.where(hole > 0, 255, 0).astype(np.uint8), cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    ys, xs = np.nonzero(hole == 0); at = np.zeros(lab.max()+1, np.int64); at[lab[ys, xs]] = ys*W+xs; o = im.reshape(-1, im.shape[2])[at[lab]].reshape(im.shape)
    return np.where(hole[..., None] > 0, cv2.GaussianBlur(o, (0, 0), 2.0).reshape(im.shape), im)
def pyramid(im, hole):
    """Smooth fill for sky: from far away to close by."""
    a = (hole == 0).astype(np.float32); c = im.astype(np.float32)*a[..., None]; L = [(c, a)]
    while min(L[-1][1].shape) > 1: L.append((cv2.pyrDown(L[-1][0]), cv2.pyrDown(L[-1][1])))
    o = L[-1][0]/np.maximum(L[-1][1], 1e-4)[..., None]
    for c, a in L[-2::-1]: k = np.clip(a, 0, 1)[..., None]; o = cv2.pyrUp(o, dstsize=a.shape[::-1]); o = np.where(k > .02, c/np.maximum(k, 1e-4), o)*k + o*(1-k)
    return np.clip(o, 0, 255).astype(np.uint8)

# ---- what stands far away, and the sky
FAR = {"castle": [(1052,45),(1090,40),(1100,0),(1150,-5),(1215,-5),(1255,40),(1262,8),(1320,2),(1330,35),(1370,5),(1484,-5),(1484,186),(1448,190),(1442,125),(1420,125),(1398,160),(1360,186),(1340,206),(1310,212),(1290,236),(1262,222),(1230,206),(1192,166),(1240,128),(1266,150),(1246,72),(1206,84),(1182,124),(1160,142),(1136,112),(1110,126),(1082,114),(1062,88)],
       "lone": [(1546,792),(1580,772),(1615,772),(1620,745),(1640,728),(1680,728),(1680,850),(1640,868),(1622,912),(1595,916),(1565,900),(1575,862),(1550,826)]}
far = area(*FAR.values()); dup = area([(1484,-5),(1680,-5),(1680,215),(1484,215)])      # what was painted under the map
skyish = ((h > 116) & (h < 168) & (s < 125) & (v > 165)).astype(np.uint8)*255
room = area([(0,80),(330,95),(330,235),(250,240),(180,290),(180,250),(90,200),(0,240)], [(560,0),(690,0),(690,150),(560,110)], [(775,0),(1680,0),(1680,1000),(1180,1000),(1290,880),(1440,690),(1530,690),(1625,640),(1672,480),(1560,480),(1545,260),(1400,310),(1230,250),(1060,215),(775,175)], [(1300,770),(1680,560),(1680,1000),(1180,1000)], [(565,140),(605,160),(605,200),(560,200)])
bg = tidy(cv2.bitwise_and(skyish, room), 3, 90)
solid = area([(1410,268),(1565,262),(1565,480),(1410,480)], [(1535,395),(1600,232),(1665,240),(1665,470),(1535,470)], [(1110,125),(1200,125),(1200,275),(1060,275),(1060,185)], [(880,82),(1075,82),(1075,235),(880,235)], [(1210,740),(1306,740),(1306,960),(1210,960)], [(1425,600),(1504,600),(1504,868),(1425,868)])
glass = ((h > 82) & (h < 106) & (s > 60) & (v > 110)).astype(np.uint8)*255
stone = ((h < 22) & (s > 25)).astype(np.uint8)*255
bg = cv2.bitwise_or(bg, cv2.bitwise_or(far, dup)); bg[(solid > 0) & ((glass > 0) | (stone > 0))] = 0
bg[area([(1500,640),(1610,612),(1612,680),(1562,742),(1520,786),(1502,786)]) > 0] = 0              # pale rock, not sky
water = area([(1214,745),(1304,745),(1304,960),(1212,960)], [(1428,640),(1502,640),(1498,870),(1430,870)]); bg[water > 0] = 0
bg = 255 - tidy(255 - bg, 3, 400)                                   # no crumbs of the island left in the air
sky = pyramid(src, grow(cv2.bitwise_or(255 - bg, cv2.bitwise_or(far, dup)), 4)); cv2.imwrite(f"{OUT}/sky.png", sky)

# ---- the moving pieces: outline in pixels, how to cut, kind of motion, pivot, how far it moves, foot on the floor
teal = ((h > 78) & (h < 104) & (s > 95)).astype(np.uint8)*255; pink = (((h > 160) | (h < 4)) & (s > 118)).astype(np.uint8)*255
P = [("canopy_big", [(-9,-9),(610,-9),(590,95),(545,128),(395,128),(300,120),(290,150),(190,165),(70,150),(-9,110)], teal, "billow", (260,150), 5.5, 445),
     ("canopy_mid", [(770,-9),(985,-9),(985,95),(900,95),(850,55),(770,30)], teal, "billow", (870,60), 5.0, 300),
     ("canopy_low", [(-9,270),(60,270),(170,315),(285,370),(285,440),(215,445),(140,430),(-9,425)], teal, "billow", (110,430), 5.0, 470),
     ("banner_left", [(369,205),(424,196),(432,308),(413,350),(378,310)], None, "cloth", (396,200), 7.0, 400),
     ("banner_mid", [(707,92),(754,80),(757,190),(745,226),(714,192)], None, "cloth", (731,86), 7.0, 325),
     ("vine_gate", [(388,128),(462,126),(466,205),(452,255),(440,250),(428,180),(388,155)], pink, "hang", (425,140), 5.0, 395),
     ("vine_pillar", [(603,0),(700,-9),(706,60),(694,165),(676,165),(668,110),(640,118),(603,80)], pink, "hang", (665,10), 5.0, 330),
     ("vine_wall", [(296,250),(345,250),(356,320),(345,352),(312,350),(298,300)], pink, "hang", (320,255), 4.0, 410)]
main = src.copy(); alpha = 255 - bg; out = []; small_ones = []; gone = np.zeros((H, W), np.uint8)
def save(name, m, im=src):
    ys, xs = np.nonzero(m > 8); x0, y0, x1, y1 = max(xs.min()-8, 0), max(ys.min()-8, 0), min(xs.max()+9, W), min(ys.max()+9, H)
    c = nearest(im, 255 - (m > 200).astype(np.uint8)*255); cv2.imwrite(f"{OUT}/{name}.png", np.dstack([c, m])[y0:y1, x0:x1]); return [int(x0), int(y0), int(x1), int(y1)]
for name, poly, tone, kind, pivot, much, foot in P:
    m = area(poly)
    if tone is not None: m = tidy(cv2.bitwise_and(m, tone), 5, 120); f = 255 - m; n, lab, st, _ = cv2.connectedComponentsWithStats(f); small = np.isin(lab, [i for i in range(1, n) if st[i, 4] < 90]); m[small] = 255
    out.append(dict(name=name, rect=save(name, soft(m)), kind=kind, pivot=pivot, move=much, foot=foot)); big = kind == "billow"; gone = cv2.bitwise_or(gone, grow(m, 2 if big else 4))
    if not big: small_ones.append((name, grow(m, 4)))
for name, poly in FAR.items():
    m = area(poly); m[(solid > 0) & ((glass > 0) | (stone > 0))] = 0; out.append(dict(name=name, rect=save(name, soft(m, 2.0)), kind="float", pivot=(0,0), move=5.0, foot=0))
def patch(im, hole, pad=70):
    """Fills a hole with pieces of what is around it."""
    ys, xs = np.nonzero(hole); x0, y0, x1, y1 = max(xs.min()-pad, 0), max(ys.min()-pad, 0), min(xs.max()+pad, W), min(ys.max()+pad, H); c = cv2.cvtColor(im[y0:y1, x0:x1], cv2.COLOR_BGR2Lab); q = c.copy()
    cv2.xphoto.inpaint(c, 255 - hole[y0:y1, x0:x1], q, cv2.xphoto.INPAINT_SHIFTMAP); r = cv2.cvtColor(q, cv2.COLOR_Lab2BGR); o = im.copy(); k = hole[y0:y1, x0:x1] > 0; o[y0:y1, x0:x1][k] = r[k]
    t = o.astype(int); bad = ((t[..., 0] > 150) & (t[..., 2] < 40) & (t[..., 1] < 100) & (hole > 0)).astype(np.uint8)*255; return nearest(o, grow(bad, 3)) if bad.any() else o
main = nearest(np.dstack([src, alpha]), gone); paint = src.copy()
for name, hole in small_ones: paint = patch(paint, hole)
crowns = gone.copy()
for name, hole in small_ones: crowns[hole > 0] = 0; main[..., :3][hole > 0] = paint[hole > 0]
main[..., 3] = np.where(gone > 0, (main[..., 3] > 127)*255, main[..., 3]); a = soft(main[..., 3], .7)
cv2.imwrite(f"{OUT}/main.png", np.dstack([nearest(main[..., :3], (main[..., 3] < 128).astype(np.uint8)*255), a]))

# ---- what is behind the ruins in front, for when the camera moves
front = grow(area([(0,445),(45,436),(78,447),(88,480),(103,462),(166,466),(166,500),(157,512),(157,600),(152,745),(163,770),(163,805),(110,830),(28,815),(28,765),(48,750),(44,600),(28,580),(28,556),(0,545)],
        [(905,820),(905,780),(926,775),(926,735),(970,725),(1013,742),(1025,735),(1075,714),(1172,752),(1172,800),(1140,830)], [(1402,455),(1402,428),(1418,415),(1418,300),(1440,272),(1500,268),(1560,288),(1556,320),(1540,330),(1540,415),(1568,440),(1568,480)]), 5)
b = main[..., :3].copy(); lab3 = cv2.cvtColor(b, cv2.COLOR_BGR2Lab); d = lab3.copy(); x = (front > 0)
for x0, y0, x1, y1 in ((0,380,480,941), (780,620,1300,941), (1230,240,1672,620)):
    c = lab3[y0:y1, x0:x1].copy(); q = c.copy(); cv2.xphoto.inpaint(c, 255 - front[y0:y1, x0:x1], q, cv2.xphoto.INPAINT_SHIFTMAP); r = cv2.cvtColor(q, cv2.COLOR_Lab2BGR); k = front[y0:y1, x0:x1] > 0; b[y0:y1, x0:x1][k] = r[k]
t = b.astype(int); b = nearest(b, grow(((t[..., 0] > 150) & (t[..., 2] < 40) & (t[..., 1] < 100)).astype(np.uint8)*255, 4))
cv2.imwrite(f"{OUT}/behind.png", np.dstack([b, a]))

# ---- how each spot moves. Plants bend from their root: nothing at the foot, all of it at the tip
sway = np.zeros((H, W), np.float32); yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
for cx, foot, wide, high, much in [(385,440,170,105,1),(502,390,50,38,.8),(410,432,46,32,.8),(765,295,110,62,.9),(865,250,120,120,.9),(1118,270,70,38,.8),(1228,305,66,48,.8),(1335,315,140,95,.9),(1555,450,70,62,.8),(1625,455,80,50,.8),(225,600,190,130,1),(562,835,90,110,1),
        (475,835,150,110,1),(322,430,70,50,.9),(262,475,80,30,.8),(1392,410,70,40,.8),(1450,605,76,48,.9),(1370,612,56,42,.8),(1520,620,70,30,.7),(1625,545,90,50,.8),(780,635,100,40,.9),(1082,635,64,44,.9),(1322,640,80,44,.9),(50,250,110,85,.7),(85,960,240,110,.8),(330,960,220,100,.8),(545,960,160,100,.8),(935,850,120,60,.8),(1040,900,90,60,.6),(1380,735,190,90,.6),(1540,650,120,40,.6),(1090,840,120,95,.6)]:
    sway = np.maximum(sway, much*np.clip((foot - yy)/high, 0, 1)**1.3*np.clip(1.6 - 1.6*np.abs(xx - cx)/(wide*.5), 0, 1)*np.clip((yy - (foot - high*1.5))/(high*.35), 0, 1))
for cx, top, wide, high, much in [(1458,300,90,120,.55),(1043,108,60,90,.6)]:          # and what hangs moves most at its lower end
    sway = np.maximum(sway, much*np.clip((yy - top)/high, 0, 1)**1.3*np.clip(1.6 - 1.6*np.abs(xx - cx)/(wide*.5), 0, 1)*np.clip((top + high*1.25 - yy)/(high*.2), 0, 1))
leafy = (((h < 14) | (h > 158)) & (s > 120)) | ((h > 78) & (h < 104) & (s > 95)); sway = np.maximum(sway*.95, .30*leafy*((yy > 250) | (xx > 780)))
hard = ((h > 3) & (h < 20) & (s < 118) & (v > 120)).astype(np.uint8)*255; hard = cv2.morphologyEx(hard, cv2.MORPH_OPEN, np.ones((5, 5), np.uint8)); ice = tidy(cv2.bitwise_and(glass, area([(150,630),(268,630),(268,775),(150,775)], [(1065,120),(1200,120),(1200,270),(1065,270)], [(1535,230),(1672,230),(1672,470),(1535,470)], [(1505,470),(1595,470),(1595,590),(1505,590)])), 7, 300)
ring = tidy(cv2.bitwise_and(cv2.bitwise_and(glass, 255 - gone), area([(445,90),(670,90),(670,300),(445,300)])), 5, 150)
still = cv2.GaussianBlur(grow(cv2.bitwise_or(cv2.bitwise_or(hard, ice), cv2.bitwise_or(ring, water)), 2).astype(np.float32)/255, (0, 0), 2.0)
fall = cv2.bitwise_and(water, tidy(((h > 84) & (h < 125) & (v > 120)).astype(np.uint8)*255, 9, 300)); far_fall = np.zeros_like(fall)
m = np.zeros((H, W, 3), np.uint8); m[..., 2] = np.clip(cv2.GaussianBlur(sway, (0, 0), 3)*(1 - still), 0, 1)*255; m[..., 1] = soft(fall, 1.5); m[..., 0] = np.maximum(soft(ice, 1)//2, soft(ring, 1))
cv2.imwrite(f"{OUT}/motion.png", m); json.dump(out, open(f"{OUT}/pieces.json", "w"), indent=0)

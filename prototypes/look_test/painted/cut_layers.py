"""Cut the HUD out of the mockup and paint the motion mask.
Run: python cut_layers.py mockup.webp coral_plate.png     (needs opencv-contrib-python-headless)
Writes hud.png and motion_mask.png (R = leaves sway, G = water falls, B = clouds drift) next to this file."""
import cv2, numpy as np, os, sys
L = os.path.join(os.path.dirname(os.path.abspath(__file__)), ""); src = cv2.imread(sys.argv[1]); pl = cv2.imread(sys.argv[2]); H, W = src.shape[:2]
a = np.zeros((H, W), np.uint8)
def poly(p): cv2.fillPoly(a, [np.array(p, np.int32)], 255, cv2.LINE_AA)
for cx in (59, 114, 169):                                   # hearts
    x0, y0 = cx-30, 26; c = src[y0:y0+56, x0:x0+60]; m = np.full(c.shape[:2], cv2.GC_PR_BGD, np.uint8)
    cv2.circle(m, (30,26), 24, cv2.GC_PR_FGD, -1); cv2.circle(m, (30,24), 12, cv2.GC_FGD, -1); m[:2] = m[-2:] = 0; m[:,:2] = m[:,-2:] = 0
    cv2.grabCut(c, m, None, np.zeros((1,65)), np.zeros((1,65)), 4, cv2.GC_INIT_WITH_MASK); a[y0:y0+56, x0:x0+60] = np.where((m == 1) | (m == 3), 255, 0)
poly([(1513,17),(1634,17),(1658,42),(1658,166),(1634,190),(1513,190),(1490,166),(1490,42)])                                                  # map
for cx, r in ((722,55),(833,49),(941,49)): h = int(r*.8); poly([(cx-r,853),(cx-r//2,853-h),(cx+r//2,853-h),(cx+r,853),(cx+r//2,853+h),(cx-r//2,853+h)])   # skills
r = np.zeros_like(a); r[901:917, 698:960] = 255; r[cv2.cvtColor(src, cv2.COLOR_BGR2GRAY) < 165] = 0; a = np.maximum(a, cv2.dilate(r, np.ones((2,2), np.uint8)))
poly([(26,868),(262,868),(284,889),(262,914),(26,914)])                                                                                      # biome name
cv2.imwrite(L+"hud.png", np.dstack([src, cv2.GaussianBlur(a, (3,3), 0)]))

h, s, v = cv2.split(cv2.cvtColor(pl, cv2.COLOR_BGR2HSV)); m = np.zeros((H, W, 3), np.uint8)
def region(ps): return cv2.fillPoly(np.zeros((H, W), np.uint8), [np.array(p, np.int32) for p in ps], 255)
leaves = region([[(0,0),(580,0),(580,130),(300,170),(0,190)], [(0,270),(275,330),(275,450),(0,430)], [(600,0),(980,0),(980,80),(700,110),(600,110)], [(150,470),(300,470),(300,600),(150,600)],
    [(330,330),(520,330),(500,440),(330,440)], [(400,720),(610,720),(610,840),(400,840)], [(0,760),(360,860),(360,941),(0,941)], [(780,130),(900,130),(900,250),(780,250)], [(1290,220),(1400,220),(1400,330),(1290,330)],
    [(1540,390),(1672,390),(1672,560),(1560,560)], [(1020,740),(1220,740),(1160,941),(1020,941)], [(1270,640),(1450,640),(1360,760),(1270,760)], [(860,820),(1080,820),(1080,941),(860,941)], [(450,860),(700,860),(700,941),(450,941)]])
stone = ((h > 5) & (h < 18) & (s < 125) & (v > 150)).astype(np.uint8)*255; m[...,2] = cv2.GaussianBlur(cv2.bitwise_and(leaves, 255-stone), (0,0), 5)
falls = region([[(1214,790),(1304,790),(1302,941),(1218,941)], [(1432,660),(1498,660),(1492,870),(1436,870)], [(1300,105),(1332,105),(1328,165),(1302,165)], [(1452,105),(1474,105),(1472,180),(1454,180)]])
m[...,1] = cv2.GaussianBlur(cv2.erode(falls, np.ones((5,5), np.uint8)), (0,0), 2)
sky = ((h > 120) & (h < 150) & (s < 110) & (v > 165)).astype(np.uint8)*255; sky[:, :800] = 0; m[...,0] = cv2.GaussianBlur(cv2.erode(sky, np.ones((5,5), np.uint8)), (0,0), 3)
cv2.imwrite(L+"motion_mask.png", m)

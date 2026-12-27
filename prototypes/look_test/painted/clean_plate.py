"""Erase characters, bullets and HUD from a mockup, leaving a clean painted background plate."""
import cv2, numpy as np, sys
from concurrent.futures import ProcessPoolExecutor
SRC, OUT = sys.argv[1], sys.argv[2]
P = {  # name: (crop x0,y0,x1,y1), hole polygons
 'hero': ((230,400,900,720), [[(278,520),(330,482),(400,480),(480,485),(520,500),(545,440),(640,440),(700,480),(735,484),(852,470),(856,500),(760,522),(690,545),(648,560),(650,590),(600,606),(540,612),(445,636),(395,630),(392,612),(272,612)]]),
 'e1': ((700,215,1200,520), [[(905,300),(925,250),(960,224),(1022,236),(1024,258),(1010,290),(1040,322),(1036,338),(990,356),(960,345),(952,400),(925,402),(880,442),(850,440),(800,418),(765,388),(766,364),(830,342),(905,322)]]),
 'e2': ((850,340,1420,600), [[(975,462),(985,438),(1060,436),(1085,390),(1125,360),(1155,362),(1160,395),(1200,378),(1235,382),(1262,382),(1270,425),(1312,430),(1316,480),(1295,524),(1225,528),(1190,502),(1140,496),(1092,488),(1080,470),(1040,470)], [(890,466),(980,466),(980,488),(890,488)]]),
 'e3': ((820,500,1330,745), [[(885,640),(900,590),(925,545),(950,543),(1000,575),(1080,600),(1120,565),(1160,545),(1200,570),(1192,600),(1204,672),(1150,704),(1118,690),(1050,680),(1010,668),(1016,655),(960,672),(930,696),(905,692)]]),
 'hearts': ((0,0,420,190), [[(26,20),(205,20),(205,86),(26,86)]]),
 'map': ((1330,0,1672,330), [[(1484,12),(1664,12),(1664,196),(1484,196)]]),
 'skills': ((560,640,1130,941), [[(658,800),(998,800),(998,924),(658,924)]]),
 'label': ((0,780,420,941), [[(12,858),(296,858),(296,918),(12,918)]]),
}
def job(a):
    name, ((x0,y0,x1,y1), polys) = a; im = cv2.imread(SRC)[y0:y1, x0:x1]
    hole = np.zeros(im.shape[:2], np.uint8)
    for p in polys: cv2.fillPoly(hole, [np.array(p, np.int32)-[x0,y0]], 255)
    hole = cv2.dilate(hole, np.ones((5,5), np.uint8)); lab = cv2.cvtColor(im, cv2.COLOR_BGR2Lab); dst = lab.copy()
    cv2.xphoto.inpaint(lab, 255-hole, dst, cv2.xphoto.INPAINT_SHIFTMAP); out = cv2.cvtColor(dst, cv2.COLOR_Lab2BGR)
    a = cv2.GaussianBlur(hole, (0,0), 1.6)[..., None]/255.; a = np.where(hole[...,None] > 0, 1, a)
    return x0, y0, (out*a + im*(1-a)).astype(np.uint8), hole
if __name__ == '__main__':
    full = cv2.imread(SRC)
    with ProcessPoolExecutor(4) as ex:
        for x, y, o, h in ex.map(job, P.items()):
            r = full[y:y+o.shape[0], x:x+o.shape[1]]; m = cv2.dilate(h, np.ones((9,9), np.uint8)) > 0; r[m] = o[m]
    cv2.imwrite(OUT, full)
    # second pass: anything the first pass could not fill, plus leftover specks
    im = cv2.imread(OUT); b = im.astype(int); bad = ((b[...,0] > 150) & (b[...,2] < 40) & (b[...,1] < 100)).astype(np.uint8)*255
    bad[:430] = 0; bad = cv2.dilate(bad, np.ones((9,9), np.uint8))
    for x0, y0, x1, y1 in ((425,508,628,592),(325,528,432,562),(560,462,662,520),(828,862,900,924),(745,840,800,872)): bad[y0:y1, x0:x1] = 255
    for x, y in ((896,318),(873,409),(1163,386),(1186,376),(1078,482),(1100,692),(1301,411),(690,498),(980,384)): cv2.circle(bad, (x,y), 15, 255, -1)
    for x0, y0, x1, y1 in ((300,430,1000,700),(560,640,900,941),(850,300,1420,740)):
        c = im[y0:y1, x0:x1]; h = bad[y0:y1, x0:x1]; lab = cv2.cvtColor(c, cv2.COLOR_BGR2Lab); d = lab.copy()
        cv2.xphoto.inpaint(lab, 255-h, d, cv2.xphoto.INPAINT_SHIFTMAP); o = cv2.cvtColor(d, cv2.COLOR_Lab2BGR); c[h > 0] = o[h > 0]; bad[y0:y1, x0:x1] = 0
    src = im[792:941, 470:640].copy(); src = np.hstack([src, src[:, ::-1]]); m = np.zeros(src.shape[:2], np.uint8)
    cv2.fillPoly(m, [np.array([(6,20),(60,8),(130,14),(150,28),(152,146),(6,146)], np.int32)], 255)
    im = cv2.seamlessClone(src, im, m, (926, 868), cv2.NORMAL_CLONE)
    cv2.imwrite(OUT, im)

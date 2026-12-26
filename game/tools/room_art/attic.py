"""The Attic's furniture and decor, built with kit.py (sizes and what each shows: rooms.json, descriptions/attic.json)."""
from kit import *
from PIL import ImageDraw, ImageFilter
pi = math.pi
BRASS = '#DBA544'


def brass(): return mat(BRASS, 'metal')
def arc(cx, cy, r, a0, a1, n, sx=1, sy=1): return [(cx + r*sx*math.cos(t), cy + r*sy*math.sin(t)) for t in np.linspace(a0, a1, n)]


def night(w, h, stars=40, moon=True, seed=1):
    rnd = random.Random(seed); a = np.linspace(0, 1, h)[:, None, None]
    im = Image.fromarray(((np.array([28, 34, 84])*(1-a) + np.array([92, 108, 170])*a) * np.ones((h, w, 1))).astype(np.uint8)); d = ImageDraw.Draw(im)
    for _ in range(stars):
        x, y, r = rnd.randrange(w), rnd.randrange(int(h*.9)), rnd.choice([1.5, 2, 3])*w/400; d.ellipse([x-r, y-r, x+r, y+r], fill=(255, 246, 210))
    if moon:
        x, y, r = w*.66, h*.28, w*.09; d.ellipse([x-r, y-r, x+r, y+r], fill=(255, 240, 196)); x -= r*.5; d.ellipse([x-r, y-r*1.05, x+r, y+r*.95], fill=(44, 52, 108))
    return im


def window():
    w = mat('#8A5E3C', 'wood', 'z'); dk = mat('#6B432A', 'wood', 'x'); cx, cz = .8, .8
    disc = arc(cx, cz, .5, 0, 2*pi, 41)[:-1]
    prism(disc, 'y', 0, .05, mat('#30407A'))
    im = night(500, 500, 45, seed=4).convert('RGBA'); al = Image.new('L', (500, 500)); ImageDraw.Draw(al).ellipse([4, 4, 496, 496], fill=255); im.putalpha(al)
    picture(im, [(cx-.5, .06, cz+.5), (cx+.5, .06, cz+.5), (cx+.5, .06, cz-.5), (cx-.5, .06, cz-.5)], .6, alpha=True)
    tube([(x, .09, z) for x, z in arc(cx, cz, .53, 0, 2*pi, 33)[:-1]], .07, w, 12, 2, closed=True)
    tube([(x, .13, z) for x, z in arc(cx, cz, .47, 0, 2*pi, 33)[:-1]], .025, brass(), 8, 2, closed=True)
    box(cx-.02, .06, cz-.47, cx+.02, .12, cz+.47, w, .008); box(cx-.47, .06, cz-.02, cx+.47, .12, cz+.02, dk, .008)
    ring_ = [(x, .1, z) for x, z in arc(cx, cz, .2, 0, 2*pi, 25)[:-1]]; tube(ring_, .02, w, 8, 2, closed=True)
    box(cx-.42, 0, .1, cx+.42, .2, .19, dk, .02)
    for s in (0, 1):
        x0, x1 = (0, .27) if s == 0 else (1.33, 1.6)
        box(x0, .02, .22, x1, .1, 1.38, w, .015)
        for i in range(11): box(x0+.05, .08, .32+i*.09, x1-.05, .135, .375+i*.09, dk, .012)
        for z in (.45, 1.15): box((x1-.02) if s == 0 else x0-.08, .06, z, (x1+.08) if s == 0 else x0+.02, .12, z+.05, brass(), .01)
    prism([(cx-.3, 1.26), (cx-.3, 1.36), (cx-.16, 1.44), (cx, 1.56), (cx+.16, 1.44), (cx+.3, 1.36), (cx+.3, 1.26)], 'y', 0, .12, w)


def trunk():
    l = mat('#B27A42', 'cloth'); wd = mat('#5E3820', 'wood', 'y'); wx = mat('#5E3820', 'wood', 'x'); b = brass()
    lid = lambda r: [(.5-r, .6)] + arc(.5, .6, 1, pi, 0, 16, r, .27+(r-.45))[1:-1] + [(.5+r, .6)]
    box(.04, .04, .03, .95, 1.56, .6, l, .02); prism(lid(.45), 'y', .04, 1.56, l, .01)
    for y in (.0, .5, 1.02, 1.52):
        box(.015, y, .0, .975, y+.08, .6, wx, .012); prism(lid(.475), 'y', y, y+.08, wd, .012)
    for z in (0, .5, .605): box(.02, .01, z, .985, 1.59, z+.075, wd, .012)
    for y in (0, 1.49):
        for z in (0, .47): box(.88, y, z, 1.0, y+.11, z+.13, b, .03)
        for z in (.05, .53): ball(1.0, y+.055, z, .018, b, seg=8)
    box(.95, .69, .44, 1.0, .91, .73, b, .03); ball(1.0, .8, .52, .03, mat('#5A3A18', 'metal'), sz=1.5)
    for y in (.3, 1.24):
        for z in (.12, .56): box(.97, y-.035, z, 1.0, y+.035, z+.08, b, .01)
        box(.965, y-.028, .1, .992, y+.028, .7, mat('#7A4A24', 'cloth'), .008)
    tube([(.45, 1.58, .42), (.42, 1.63, .32), (.5, 1.64, .27), (.58, 1.63, .32), (.55, 1.58, .42)], .025, mat('#7A4A24', 'cloth'))
    for i in range(7):
        for y in (.045, 1.555): ball(.985, .1+i*.233, .55, .013, b, seg=8)


def music_box():
    w = mat('#8C3F38', 'wood', 'y'); g = brass()
    box(.06, .02, 0, .48, .48, .15, w, .02); box(.09, .05, .14, .45, .45, .155, mat('#E9A9B5', 'cloth'), .005)
    box(.475, .02, .02, .487, .48, .035, g, .003); box(.475, .02, .12, .487, .48, .135, g, .003)
    ball(.485, .25, .078, .02, g, seg=10)
    for y in (.12, .38): tube([(.488, y-.06, .08), (.49, y, .105), (.488, y+.06, .08), (.49, y, .055)], .006, g, 6, closed=True)
    box(.02, .02, .14, .07, .48, .4, w, .02); box(.065, .05, .17, .078, .45, .375, mat('#F0C6CC', 'cloth'), .005)
    for x, y in ((.08, .04), (.46, .04), (.08, .46), (.46, .46)): ball(x, y, .0, .022, g, seg=10)
    c = mat('#F4D3BE'); p = mat('#F27FA2', 'cloth'); x, y = .27, .25
    lathe(x, y, [(.05, .155), (.05, .165), (.01, .17)], g, 16, smoothp=False)
    tube([(x, y, .17), (x, y, .25)], .008, c, 8); lathe(x, y, [(.075, .245), (.06, .258), (.018, .272)], p, 28, flute=.12, nf=9)
    lathe(x, y, [(.017, .265), (.022, .3), (.01, .32)], p, 12); ball(x, y, .338, .021, c, seg=12); ball(x-.008, y, .352, .017, mat('#6B3D22'), seg=10)
    for s in (-1, 1): tube([(x, y+s*.018, .308), (x+.012, y+s*.045, .34), (x+.006, y+s*.012, .372)], .006, c, 6)


STY = {1: ('#8B5630', '#6A3E22', BRASS), 2: ('#F5E7D8', '#F0B9BE', '#DDA848'), 3: ('#B5CDE3', '#8FAED0', '#C9D2DC')}


def desk(st):
    a, b, m = STY[st]; k = 'wood' if st == 1 else 'paint'; W = mat(a, k, 'x'); Z = mat(a, k, 'z'); E = mat(b, k, 'x'); g = mat(m, 'metal')
    for x in (.12, 1.68):
        for y in (.1, .8): lathe(x, y, [(.028, 0), (.04, .03), (.022, .07), (.03, .3), (.052, .6), (.035, .66), (.06, .7), (.06, .88)], Z, 16)
    box(.05, .04, .7, 1.75, .85, .92, W, .02); box(0, 0, .92, 1.8, .9, 1.0, W, .03); box(.08, .07, .998, 1.72, .83, 1.004, E, .002)
    box(.55, .84, .735, 1.25, .885, .885, E if st > 1 else W, .015); box(.6, .88, .765, 1.2, .892, .86, W, .008)
    ball(.78, .905, .81, .025, g, seg=12); ball(1.02, .905, .81, .025, g, seg=12)
    for x0, x1 in ((.17, .5), (1.3, 1.63)): box(x0, .845, .75, x1, .862, .87, E, .006)
    box(1.745, .16, .75, 1.76, .74, .87, E, .006); box(0, .885, .93, 1.8, .906, .945, g, .003); box(1.795, 0, .93, 1.806, .9, .945, g, .003)
    if st == 2:
        for x in (.33, 1.46): rose(x, .87, .81, .035, '#E58FA0', (0, 1, 0))


def diary():
    c = mat('#8E2A36', 'cloth'); pg = mat('#EFE0BE'); g = brass(); r = mat('#EDA6B2', 'cloth')
    box(.02, .02, 0, .58, .48, .022, c, .01); box(.04, .03, .02, .56, .465, .085, pg, .01); box(.02, .02, .083, .58, .48, .108, c, .012); box(.01, .02, 0, .05, .48, .108, c, .02)
    for x, y in ((.54, .06), (.54, .44)): box(x-.03, y-.03, .1, x+.035, y+.035, .113, g, .008)
    box(.0, .22, .105, .585, .265, .115, r, .004); box(.58, .22, 0, .59, .265, .11, r, .003); box(.2, .485, 0, .245, .49, .1, r, .003); box(.2, .02, .108, .245, .485, .117, r, .003)
    for s in (-1, 1): tube([(.22, .243, .12), (.22+.07*s, .243-.05, .135), (.22+.09*s, .243+.01, .125), (.22, .243, .12)], .009, r, 8)
    tube([(.3, .4, .12), (.4, .3, .125), (.47, .2, .13)], .006, mat('#6A7A45'), 6); rose(.47, .18, .135, .05, '#B5525E', (.5, .3, .8))
    for q in ((.4, .3), (.36, .35)): leaf((q[0], q[1], .125), (.7, .6, .2), .08, .025, mat('#7C8A50'))


def sepia(w, h, n, seed):
    rnd = random.Random(seed); im = Image.new('RGB', (w, h), (214, 184, 140)); d = ImageDraw.Draw(im)
    d.rectangle([0, h*.72, w, h], fill=(172, 134, 92)); d.ellipse([w*.1, -h*.2, w*.9, h*.8], fill=(188, 150, 106))
    for i in range(n):
        x = w*(i+.75)/(n+.5); H = h*rnd.uniform(.5, .66); r = h*.085; y = h*.97-H
        c = rnd.choice([(88, 58, 40), (120, 84, 58), (238, 222, 190)])
        d.polygon([(x-r*1.1, y+r*2.2), (x+r*1.1, y+r*2.2), (x+r*2.2, h), (x-r*2.2, h)], fill=c); d.ellipse([x-r, y, x+r, y+2.3*r], fill=(236, 206, 166)); d.pieslice([x-r*1.15, y-r*.3, x+r*1.15, y+r*1.7], 180, 360, fill=(74, 46, 32))
    return im.filter(ImageFilter.GaussianBlur(w/170))


def frame(x0, z0, x1, z1, m, img, oval=False, y=0, t=.045):
    cx, cz, a, b = (x0+x1)/2, (z0+z1)/2, (x1-x0)/2, (z1-z0)/2
    if oval:
        prism(arc(cx, cz, 1, 0, 2*pi, 33, a-.02, b-.02)[:-1], 'y', y, y+.05, m); al = Image.new('L', img.size); ImageDraw.Draw(al).ellipse([2, 2, img.width-2, img.height-2], fill=255); img = img.convert('RGBA'); img.putalpha(al)
        tube([(x, y+.06, z) for x, z in arc(cx, cz, 1, 0, 2*pi, 29, a-t*.6, b-t*.6)[:-1]], t*.75, m, 10, 2, closed=True)
    else:
        box(x0, y, z0, x1, y+.05, z1, m, .01)
        for q in ((x0, z0, x1, z0+t), (x0, z1-t, x1, z1), (x0, z0, x0+t, z1), (x1-t, z0, x1, z1)): box(q[0], y+.03, q[1], q[2], y+.1, q[3], m, .015)
    k = t*.8; picture(img, [(x0+k, y+.055, z1-k), (x1-k, y+.055, z1-k), (x1-k, y+.055, z0+k), (x0+k, y+.055, z0+k)], .3, alpha=oval)


def photos():
    g = brass(); w = mat('#7A4A2A', 'wood', 'x'); w2 = mat('#4E2E1E', 'wood', 'x')
    frame(.02, .3, .5, .98, g, sepia(200, 290, 1, 1), True); frame(.56, .5, 1.24, .98, w, sepia(300, 210, 3, 2)); frame(1.3, .42, 1.62, .9, w2, sepia(150, 220, 1, 3)); frame(1.66, .5, 1.99, .99, g, sepia(150, 230, 1, 5), True)
    frame(.14, .0, .6, .27, w2, sepia(260, 150, 2, 6)); frame(.66, .0, 1.0, .45, g, sepia(170, 220, 2, 7), True); frame(1.06, .02, 1.3, .37, w, sepia(130, 190, 1, 8)); frame(1.36, 0, 1.92, .37, w, sepia(290, 190, 4, 9))


def mirror(st):
    col, k, ac = {1: ('#8B5630', 'wood', BRASS), 2: ('#E0AC4A', 'metal', '#E58FA0'), 3: ('#C3CDDA', 'metal', '#EAF2FA')}[st]; F = mat(col, k, 'z'); g = mat(ac, 'metal')
    cy, cz = .6, 1.3
    for y in (.06, 1.14):
        lathe(.15, y, [(.04, .1), (.05, .2), (.03, .3), (.035, 1.2), (.05, 1.3), (.03, 1.38), (.045, 1.43), (.015, 1.5)], F, 14); tube([(.0, y, .02), (.06, y, .1), (.15, y, .15), (.24, y, .1), (.3, y, .02)], .035, F)
        ball(.15, y+(.06 if y < .5 else -.06), 1.3, .04, g if st != 2 else brass(), seg=12)
    tube([(.15, .06, .22), (.15, .6, .26), (.15, 1.14, .22)], .035, F)
    e = arc(cy, cz, 1, 0, 2*pi, 41, .43, .99)[:-1]; prism(e, 'x', .1, .17, F)
    n = 256; yy, xx = np.mgrid[0:n*2, 0:n]; t = np.clip(yy/(2*n)*.7 + xx/n*.3, 0, 1)[..., None]; im = np.array([206, 226, 238])*(1-t) + np.array([128, 152, 186])*t
    band = (((xx+yy*.6) % 300) < 45) | ((((xx+yy*.6) % 300) > 65) & (((xx+yy*.6) % 300) < 80)); im[band] = im[band]*.55 + 255*.45
    im = Image.fromarray(im.astype(np.uint8)).convert('RGBA'); al = Image.new('L', im.size); ImageDraw.Draw(al).ellipse([1, 1, n-1, 2*n-1], fill=255); im.putalpha(al)
    picture(im, [(.18, cy+.4, cz+.95), (.18, cy-.4, cz+.95), (.18, cy-.4, cz-.95), (.18, cy+.4, cz-.95)], .5, .2, alpha=True)
    tube([(.18, y, z) for y, z in arc(cy, cz, 1, 0, 2*pi, 41, .43, .99)[:-1]], .055, F, 12, 2, closed=True)
    for a in ([-.35, 0, .35] if st == 2 else [-.5, 0, .5] if st == 3 else []):
        for q in (pi/2+a, -pi/2+a):
            y, z = cy+.43*math.cos(q), cz+.98*math.sin(q)
            if st == 2: rose(.23, y, min(z, 2.28), .075, '#E58FA0', (1, .1, .2))
            else: prism([(y+.085*(.42 if i % 2 else 1)*math.sin(i*pi/5), z+.085*(.42 if i % 2 else 1)*math.cos(i*pi/5)) for i in range(10)], 'x', .2, .27, g, .005)


def dress_form():
    w = mat('#7A4A2A', 'wood', 'z'); s = mat('#F2E6CC', 'cloth'); l = mat('#FFF8EA', 'cloth'); c = .4
    for i in range(3):
        a = 2*pi*i/3+.8; tube([(c, c, .25), (c+.2*math.cos(a), c+.2*math.sin(a), .12), (c+.33*math.cos(a), c+.33*math.sin(a), .02)], .028, w)
    tube([(c, c, .1), (c, c, .5)], .03, w)
    lathe(c, c, [(.385, .42), (.37, .47), (.3, .75), (.2, 1.0), (.115, 1.17)], s, 64, flute=.055, nf=13)
    for z, r in ((.44, .385), (.6, .35), (.76, .31)): lathe(c, c, [(r, z-.02), (r+.02, z+.02), (r-.02, z+.06)], l, 64, flute=.07, nf=22, smoothp=False)
    lathe(c, c, [(.115, 1.15), (.14, 1.28), (.19, 1.42), (.185, 1.52), (.12, 1.6), (.06, 1.64), (.055, 1.74)], s, 32, sx=.88)
    lathe(c, c, [(.125, 1.14), (.128, 1.2)], mat('#E7A9B4', 'cloth'), 32, smoothp=False); lathe(c, c, [(.19, 1.5), (.205, 1.53), (.15, 1.57)], l, 48, flute=.06, nf=16, smoothp=False)
    lathe(c, c, [(.062, 1.73), (.07, 1.76), (.03, 1.79), (.035, 1.83), (.045, 1.86), (.005, 1.9)], w, 16)
    for q in (-.18, .18): ball(c+.02, c+q, 1.5, .075, l, sz=1.1)
    rose(c+.14, c+.1, 1.17, .055, '#E58FA0', (1, .8, 0)); tube([(c+.14, c+.1, 1.15), (c+.22, c+.18, .95), (c+.27, c+.2, .75)], .02, mat('#E7A9B4', 'cloth'), flat=.4)
    for q in ((.17, .05, 1.4), (.05, .17, 1.36), (.15, .1, 1.3)): ball(c+q[0], c+q[1], q[2], .012, mat('#C4313F'), seg=8)


def lantern(st):
    m, gl = {1: (BRASS, '#FFE9B8'), 2: ('#E0AC4A', '#FFB6BF'), 3: ('#BCC7D4', '#BFE2FF')}[st]; g = mat(m, 'metal'); c = .35
    for i, z in enumerate((.77, .71, .65)): tube([(c+.022*math.cos(t)*(i % 2), c+.022*math.cos(t)*(1-i % 2), z+.036*math.sin(t)) for t in np.linspace(0, 2*pi, 9)[:-1]], .009, g, 6, 3, closed=True)
    lathe(c, c, [(.02, .62), (.05, .6), (.045, .56), (.12, .53), (.24, .45), (.27, .42)], g, 6, smoothp=False, phase=0); lathe(c, c, [(.27, .39), (.28, .42)], g, 6, smoothp=False)
    lathe(c, c, [(.2, .1), (.235, .39)], mat(gl, 'glass', emit=.55), 6, smoothp=False)
    for i in range(6): a = 2*pi*i/6; tube([(c+.205*math.cos(a), c+.205*math.sin(a), .1), (c+.24*math.cos(a), c+.24*math.sin(a), .4)], .015, g, 8)
    lathe(c, c, [(.05, .0), (.1, .03), (.23, .05), (.24, .1), (.2, .11)], g, 6, smoothp=False); candle(c, c, .1, .12, .045)


def rocking_chair():
    w = mat('#C98B4A', 'wood', 'z'); wy = mat('#C98B4A', 'wood', 'y'); wx = mat('#C98B4A', 'wood', 'x')
    # faces +y; x is its width
    for x in (.12, .88):
        tube([(x, .0, .13), (x, .25, .045), (x, .6, .02), (x, .95, .05), (x, 1.18, .14)], .032, wy)
        lathe(x, .98, [(.03, .06), (.04, .2), (.028, .28), (.04, .45), (.03, .55), (.035, .72)], w, 14); lathe(x, .32, [(.03, .05), (.04, .2), (.03, .42)], w, 14)
        tube([(x, .32, .4), (x, .2, .75), (x, .06, 1.12)], .034, w); tube([(x, .2, .74), (x, .6, .74), (x, .98, .73), (x, 1.05, .69)], .036, wy)
        ball(x, .05, 1.15, .042, w, seg=12)
    box(.06, .3, .4, .94, 1.05, .46, wx, .025); cushion(.12, .36, .42, .88, .98, .54, mat('#C9606A', 'cloth'))
    for z, y in ((.62, .245), (1.06, .085)): tube([(.12, y, z), (.5, y-.05, z+.02), (.88, y, z)], .04, wx)
    prism([(.14, 1.04), (.2, 1.13), (.5, 1.19), (.8, 1.13), (.86, 1.04)], 'y', .03, .09, wx)
    for i in range(6): x = .22+i*.112; tube([(x, .32, .44), (x, .2, .75), (x, .08, 1.08)], .018, w, 8)
    tube([(.12, .98, .25), (.88, .98, .25)], .02, wx); tube([(.12, .32, .25), (.88, .32, .25)], .02, wx)
    cols = ['#F6E8D4', '#EDAAB6', '#F6E8D4', '#D9828F', '#F6E8D4', '#EDAAB6']
    for i, cc in enumerate(cols):
        y0 = .4+i*.075
        grid(lambda u, v, y0=y0: ((.80, .83, .88, .935, .945, .95, .955)[round(u*6)]+.004*math.sin(v*9), y0+.077*v+.015*math.sin(u*5), (.6, .74, .785, .75, .6, .42, .28+.02*math.sin(y0*30))[round(u*6)]), 7, 4, mat(cc, 'cloth'), .025)
        tube([(.955, y0+.04, .29), (.96, y0+.045, .22)], .012, mat(cc, 'cloth'), 6)


def telescope():
    w = mat('#6B4028', 'wood', 'z'); g = brass(); c = .45; P = np.array([c, c, 1.12]); D = np.array([.42, -.42, .52]); D /= np.linalg.norm(D)
    for i in range(3):
        a = 2*pi*i/3+.79; e = (c+.4*math.cos(a), c+.4*math.sin(a), .02); tube([(c+.05*math.cos(a), c+.05*math.sin(a), 1.0), e], [.035, .025], w, 10); ball(*e, .035, g, seg=10)
        m = (c+.22*math.cos(a), c+.22*math.sin(a), .5); tube([(c, c, .5), m], .012, g, 8); ball(*m, .04, g, seg=10)
    lathe(c, c, [(.05, .45), (.05, .52)], g, 14, smoothp=False); lathe(c, c, [(.09, .95), (.1, 1.0), (.05, 1.04), (.04, 1.1)], g, 18)
    def seg(a, b, r0, r1, m): tube([tuple(P+D*a), tuple(P+D*b)], [r0, r1], m, 24)
    seg(-.52, -.2, .055, .055, g); seg(-.22, .2, .078, .082, mat('#7A3B2A', 'cloth')); seg(.18, .62, .1, .108, g); seg(.6, .7, .125, .13, g)
    for a in (-.22, .18): seg(a-.02, a+.02, .115, .115, g)
    seg(-.6, -.52, .075, .07, g); seg(-.62, -.6, .05, .06, mat('#3A2A24')); seg(.695, .702, .1, .1, mat('#BFE0F0', emit=.4))
    ball(c, c, 1.12, .1, g)
    s = P+np.array([0, 0, .13]); tube([tuple(s-D*.15), tuple(s+D*.12)], .022, g)


def rug(st):
    pal = {1: ['#A9523C', '#D9B88A', '#7A4A32', '#EBD9B4', '#C98B4A', '#8A3A34'], 2: ['#EDA9B4', '#F7E6D2', '#D9828F', '#F3CBC8', '#E9B9A0', '#C9707F'], 3: ['#8FAED0', '#EFE9DC', '#5F80AE', '#C5D6E8', '#A9BCD0', '#48638F']}[st]
    W, H = 1040, 880; rnd = random.Random(7); im = Image.new('RGB', (W, H), pal[5]); d = ImageDraw.Draw(im); n, k = 8, 6; b = 40; cw, chh = (W-2*b)/n, (H-2*b)/k; prev = {}
    for i in range(n):
        for j in range(k):
            c = rnd.choice([p for p in pal if p not in (prev.get((i-1, j)), prev.get((i, j-1)))]); prev[i, j] = c; o = rnd.choice([p for p in pal if p != c]); x0, y0, x1, y1 = b+i*cw, b+j*chh, b+(i+1)*cw, b+(j+1)*chh
            d.rectangle([x0, y0, x1, y1], fill=c); t = rnd.randrange(5); cx, cy = (x0+x1)/2, (y0+y1)/2
            if t == 0:
                for q in range(1, 6, 2): d.rectangle([x0+cw*q/6, y0, x0+cw*(q+1)/6, y1], fill=o)
            if t == 1:
                for u in range(4):
                    for v in range(4): d.ellipse([x0+cw*(u+.5)/4-8, y0+chh*(v+.5)/4-8, x0+cw*(u+.5)/4+8, y0+chh*(v+.5)/4+8], fill=o)
            if t == 2: d.polygon([(cx, y0+14), (x1-14, cy), (cx, y1-14), (x0+14, cy)], fill=o); d.ellipse([cx-16, cy-16, cx+16, cy+16], fill=c)
            if t == 3: d.polygon([(x0, y0), (x1, y0), (x0, y1)], fill=o)
            if t == 4:
                for a in range(5): q = 2*pi*a/5; d.ellipse([cx+24*math.cos(q)-19, cy+24*math.sin(q)-19, cx+24*math.cos(q)+19, cy+24*math.sin(q)+19], fill=o)
                d.ellipse([cx-13, cy-13, cx+13, cy+13], fill=pal[3])
            for q in range(int(x0)+8, int(x1)-6, 18):
                for yy in (y0+7, y1-7): d.line([q, yy, q+9, yy], fill='#FFF6E4', width=3)
            for q in range(int(y0)+8, int(y1)-6, 18):
                for xx in (x0+7, x1-7): d.line([xx, q, xx, q+9], fill='#FFF6E4', width=3)
            d.rectangle([x0, y0, x1, y1], outline='#4A2A22', width=3)
    d.rectangle([10, 10, W-10, H-10], outline=pal[3], width=8)
    a = np.asarray(im).astype(float); a *= (1 + .07*ndimage.gaussian_filter(np.random.default_rng(1).normal(size=(H, W)), 2)[..., None]*4).clip(.85, 1.1); im = Image.fromarray(a.clip(0, 255).astype(np.uint8))
    box(.05, .02, 0, 2.55, 2.18, .035, mat(pal[5], 'cloth'), .02); picture(im, [(.05, .02, .042), (2.55, .02, .042), (2.55, 2.18, .042), (.05, 2.18, .042)], .15)
    for i in range(44):
        y = .06+i*.0475
        for x, s in ((2.54, 1), (.06, -1)): tube([(x, y, .02), (x+.045*s, y+.006*(i % 3-1), .008)], .012, mat(pal[3], 'cloth'), 5)


def hatboxes():
    def hb(x, y, z, r, h, a, b, stripes, bow):
        n = 36; A, B = mat(a, 'cloth'), mat(b, 'cloth')
        lathe(x, y, [(r, 0), (r, h)], A, n, smoothp=False, cz=z)
        for i in range(n):
            if stripes and i % 3 == 0:
                t = 2*pi*i/n; q = 2*pi/n*.55; prism([(x+rr*math.cos(t+s), y+rr*math.sin(t+s)) for rr, s in ((r*.98, -q), (r*1.012, -q), (r*1.012, q), (r*.98, q))], 'z', z+.01, z+h, B, .002)
        if not stripes:
            for i in range(9):
                t = -.5+i*.33; ball(x+r*math.cos(t), y+r*math.sin(t), z+h*(.35+.3*(i % 2)), .028, B, seg=8)
        lathe(x, y, [(r+.02, 0), (r+.02, .075), (r+.005, .09), (.001, .095)], B, n, smoothp=False, cz=z+h-.03)
        R = mat(bow, 'cloth')
        lathe(x, y, [(r+.028, .015), (r+.028, .05)], R, n, smoothp=False, cz=z+h-.03)
    hb(.35, .35, 0, .32, .25, '#F3D9D2', '#D98C98', True, '#A9505E'); hb(.35, .35, .32, .27, .2, '#BFD8CF', '#F6EEDC', False, '#5F8F80'); hb(.35, .35, .58, .21, .16, '#F5E8CC', '#A9B8DC', True, '#6A7DB0')
    R = mat('#D9707F', 'cloth')
    for s in (-1, 1): tube([(.35, .35, .815), (.35+.06*s, .35-.1*s, .87), (.35+.13*s, .35-.12*s, .84), (.35+.08*s, .35-.04*s, .82), (.35, .35, .815)], .02, R, 8, flat=.6)
    ball(.35, .35, .83, .03, R); 


def suitcases():
    def sc(x0, z0, x1, z1, y0, y1, c, s):
        C, S, g = mat(c, 'cloth'), mat(s, 'cloth'), brass(); box(x0, y0, z0, x1, y1, z1, C, .035, seg=3); zm = z0+(z1-z0)*.6
        box(x0-.004, y0-.004, zm, x1+.004, y1+.004, zm+.018, mat('#4A2A1E'), .003)
        for x in (x0, x1-.1):
            for z in (z0, z1-.09): box(x-.005, y1-.05, z, x+.105, y1+.01, z+.095, g, .02)
        for x in (x0+.2, x1-.26): box(x, y0-.008, z0-.004, x+.06, y1+.012, z1+.006, S, .008); box(x-.012, y1+.004, zm-.05, x+.072, y1+.02, zm+.04, g, .008)
        xm = (x0+x1)/2; tube([(xm-.1, y1, zm-.03), (xm-.09, y1+.045, zm-.05), (xm+.09, y1+.045, zm-.05), (xm+.1, y1, zm-.03)], .017, S)
        return zm
    sc(.0, 0, .98, .42, .02, .53, '#9A5F34', '#5E3820'); sc(.09, .425, .88, .78, .05, .5, '#C99A5E', '#7A4A2A')
    for x, z, c, r in ((.62, .12, '#7FA9A0', .06), (.3, .13, '#D98C6A', .055), (.62, .52, '#B5525E', .05)): prism([(x+r*math.cos(t), z+r*math.sin(t)) for t in np.linspace(0, 2*pi, 17)[:-1]], 'y', .5, .537 if z < .4 else .507, mat(c), .001)


def birdcage():
    g = brass(); c = .3
    lathe(c, c, [(.22, 0), (.23, .03), (.12, .07), (.04, .12), (.03, .3), (.05, .42), (.03, .5), (.03, .68), (.07, .72)], g, 24)
    lathe(c, c, [(.24, .72), (.27, .75), (.27, .79), (.25, .81)], g, 32, smoothp=False)
    prof = [(.245, .8), (.25, 1.0), (.25, 1.15), (.22, 1.3), (.14, 1.42), (.03, 1.48)]
    for i in range(16):
        a = 2*pi*i/16
        if i in (1, 2, 3): pts = [(r, z) for r, z in prof if z > 1.1]
        else: pts = prof
        tube([(c+r*math.cos(a), c+r*math.sin(a), z) for r, z in pts], .008, g, 6)
    for z, r in ((.98, .25), (1.13, .252), (1.3, .22)): ring(c, c, z, r, .011, g)
    ball(c, c, 1.49, .035, g); tube([(c+.03*math.cos(t), c, 1.55+.035*math.sin(t)) for t in np.linspace(0, 2*pi, 9)[:-1]], .009, g, 6, 3, closed=True)
    # little door, swung open
    a = 2*pi*.5/16+.02; o = np.array([c+.25*math.cos(a), c+.25*math.sin(a), .82]); u = np.array([.75, -.35, 0])*.22
    for t in (0, .25, .5, .75, 1): tube([tuple(o+u*t), tuple(o+u*t+[0, 0, .3])], .008, g, 6)
    for z in (0, .15, .3): tube([tuple(o+[0, 0, z]), tuple(o+u+[0, 0, z])], .01, g, 6)
    for s in (-.06, .06): tube([(c+s, c-s, 1.0), (c+s*.3, c-s*.3, 1.42)], .005, g, 6)
    tube([(c+.08, c-.08, 1.0), (c-.08, c+.08, 1.0)], .012, mat('#8A5630', 'wood'), 8)


def stool():
    w = mat('#C08545', 'wood', 'z'); c = .25
    for i in range(3):
        a = 2*pi*i/3+.79; tube([(c+.1*math.cos(a), c+.1*math.sin(a), .52), (c+.15*math.cos(a), c+.15*math.sin(a), .3), (c+.21*math.cos(a), c+.21*math.sin(a), .0)], [.026, .036, .024], w)
        b = a+2*pi/3; tube([(c+.17*math.cos(a), c+.17*math.sin(a), .2), (c+.17*math.cos(b), c+.17*math.sin(b), .2)], .014, w)
    lathe(c, c, [(.21, .5), (.24, .52), (.24, .57), (.225, .6), (.001, .59)], mat('#CF9552', 'wood', 'x'), 32, smoothp=False)


def cham(): 
    g = brass(); c = .15; lathe(c, c, [(.09, .0), (.13, .02), (.145, .05), (.13, .045), (.05, .04), (.045, .1), (.055, .15), (.03, .15)], g, 28)
    candle(c, c, .12, .17, .03); tube([(c+.12, c, .05), (c+.15, c-.02, .09), (c+.13, c-.02, .12), (c+.1, c, .06)], .011, g)
    ball(c+.03, c+.012, .27, .014, mat('#F6E8C8', emit=.25), sz=2, seg=8)


def wicker(cx, cy, r0, r1, h, sx=1, sy=1):
    m1, m2 = mat('#C48F50', 'cloth'), mat('#9A6A38', 'cloth'); n = 6
    lathe(cx, cy, [(r0*.96, .02), (r1*.95, h)], mat('#6E4826'), 32, sx, sy, False)
    for i in range(n):
        z = h*(i+.5)/n; r = r0+(r1-r0)*(i+.5)/n; lathe(cx, cy, [(r*.97, z-h*.5/n), (r+.012, z), (r*.97, z+h*.5/n)], m1 if i % 2 else m2, 60, sx, sy, flute=.03, nf=15, phase=pi*(i % 2), smoothp=False)
    tube([(cx+(r1+.01)*sx*math.cos(t), cy+(r1+.01)*sy*math.sin(t), h) for t in np.linspace(0, 2*pi, 25)[:-1]], .024, m1, 8, 2, closed=True)


def spool(x, y, z, c, r=.035, h=.09):
    w = mat('#D9B27A'); lathe(x, y, [(r, 0), (r, .012)], w, 14, smoothp=False, cz=z); lathe(x, y, [(r*.85, .012), (r*.9, h/2), (r*.85, h-.012)], mat(c, 'cloth'), 14, cz=z); lathe(x, y, [(r, h-.012), (r, h)], w, 14, smoothp=False, cz=z)


def sewing_basket():
    wicker(.32, .25, .2, .25, .24, 1.02, .9); box(.1, .06, .2, .54, .45, .235, mat('#F0C8C8', 'cloth'), .02)
    with place(.02, .0, .0):
        lathe(.3, .02, [(.001, 0), (.25, .0), (.25, .03), (.001, .045)], mat('#C48F50', 'cloth'), 32, smoothp=False, axis='y', cz=.27, sy=.62)
    for x, y, c in ((.16, .2, '#C4313F'), (.26, .13, '#5F8FC0'), (.38, .13, '#E3B23C'), (.18, .33, '#6B9A4C'), (.27, .24, '#9A6AB0')): spool(x, y, .23, c, .038, .1)
    ball(.4, .28, .27, .075, mat('#D9505A', 'cloth'), sz=.75); leaf((.4, .28, .325), (1, .5, .1), .05, .015, mat('#5F8A45'))
    for q in ((.42, .3), (.38, .31), (.44, .26)): tube([(q[0], q[1], .3), (q[0]+.01, q[1]+.01, .37)], .004, mat('#C9D2DC', 'metal'), 5); ball(q[0]+.01, q[1]+.01, .37, .01, mat('#F6EEDC'), seg=8)
    grid(lambda u, v: (.25+.1*u+.006*math.sin(v*20), .37+.13*min(1, v*2), (.27+.02*math.sin(v*6) if v < .5 else .27-.36*(v-.5))+.004*math.sin(v*40)), 5, 16, mat('#FFF8EA', 'cloth'), .012)


def knitting():
    wicker(.27, .25, .19, .235, .2)
    for x, y, z, r, c in ((.2, .17, .24, .1, '#A9DCC8'), (.36, .19, .24, .095, '#F6E8D4'), (.27, .32, .25, .105, '#EDA0B0')):
        m, k = mat(c, 'cloth'), mat(c, 'cloth', dark='#7A4050'); ball(x, y, z, r*.96, k)
        for i in range(9):
            q = (i-4)*.21*r; rr = math.sqrt(max(0, r*r-q*q)); ax = np.array([.5, .3, .8]) if i % 2 else np.array([.5, .3, .8]); ax = ax/np.linalg.norm(ax); a = np.cross(ax, [1, 0, 0]); a /= np.linalg.norm(a); b = np.cross(ax, a)
            tube([tuple(np.array([x, y, z])+ax*q+rr*(math.cos(t)*a+math.sin(t)*b)) for t in np.linspace(0, 2*pi, 13)[:-1]], .012, m, 6, 2, closed=True)
    for a, b in (((.2, .3, .27), (.06, .42, .44)), ((.3, .34, .27), (.42, .16, .44))): tube([a, b], .009, mat('#D9B27A'), 8); ball(*b, .018, mat('#C4313F'), seg=8)
    tube([(.36, .4, .26), (.4, .47, .18), (.38, .48, .06), (.46, .47, .015), (.5, .4, .012)], .009, mat('#EDA0B0', 'cloth'), 6)


def sewing_machine():
    # front faces +x, y is its length
    w = mat('#7A4628', 'wood', 'y'); i_ = mat('#3A3540', 'metal'); g = brass(); bk = mat('#2C2A38', 'metal')
    box(.02, .0, .58, .7, 1.1, .64, w, .02); box(.1, .3, .5, .66, .8, .58, w, .015); ball(.67, .55, .54, .02, g, seg=8)
    for y in (.1, 1.0):
        for x0, x1 in ((.12, .6), (.6, .12)): tube([(x0, y, .02), (x0+(x1-x0)*.25, y, .22), (x0+(x1-x0)*.6, y, .36), (x1, y, .57)], .02, i_)
        tube([(.06, y, .02), (.35, y, .05), (.66, y, .02)], .024, i_); ring_ = [(.36+.07*math.cos(t), y, .3+.07*math.sin(t)) for t in np.linspace(0, 2*pi, 17)[:-1]]; tube(ring_, .014, i_, 8, 2, closed=True)
    tube([(.34, .1, .12), (.34, 1.0, .12)], .018, i_)
    for j in range(6): box(.24, .35+j*.065, .1, .56, .385+j*.065, .12, i_, .005)
    for t in (0, .33, .66): pass
    tube([(.16+.17*math.cos(t), .92, .32+.17*math.sin(t)) for t in np.linspace(0, 2*pi, 25)[:-1]], .016, i_, 8, 2, closed=True)
    box(.22, .2, .64, .5, .86, .69, bk, .02); box(.499, .22, .655, .506, .84, .672, g, .002)
    tube([(.36, .8, .68), (.36, .8, .85), (.36, .76, .95), (.36, .6, .98), (.36, .4, .97), (.36, .3, .92)], [.075, .06, .062, .055, .055, .06], bk, 16)
    box(.31, .24, .76, .41, .34, .98, bk, .025); tube([(.36, .29, .69), (.36, .29, .78)], .01, mat('#C9D2DC', 'metal'), 8)
    lathe(.36, .84, [(.09, 0), (.1, .02), (.09, .045)], g, 24, axis='y', cz=.93); lathe(.36, .88, [(.03, 0), (.02, .03)], bk, 12, axis='y', cz=.93)
    spool(.36, .55, 1.02, '#C4313F', .03, .075)
    for y in (.42, .55, .68): ball(.415, y, .97, .016, g, seg=8)
    grid(lambda u, v: (.2+.45*u, .02+.34*v, .655+.012*math.sin(u*9+v*5) if u < .97 else .56), 24, 6, mat('#EDA9B4', 'cloth'), .012)


def star_table():
    w = mat('#6B4028', 'wood', 'x'); wz = mat('#6B4028', 'wood', 'z'); c = .4
    lathe(c, c, [(.05, .1), (.07, .2), (.035, .3), (.05, .5), (.09, .68)], wz, 20)
    for i in range(3): a = 2*pi*i/3+.79; tube([(c, c, .22), (c+.16*math.cos(a), c+.16*math.sin(a), .17), (c+.28*math.cos(a), c+.28*math.sin(a), .03), (c+.33*math.cos(a), c+.33*math.sin(a), .025)], [.045, .04, .03, .03], wz)
    lathe(c, c, [(.37, .68), (.39, .7), (.39, .73), (.37, .75), (.001, .75)], w, 40, smoothp=False)
    im = Image.new('RGB', (420, 420), '#EBD8AC'); d = ImageDraw.Draw(im); rnd = random.Random(5); d.rectangle([8, 8, 411, 411], outline='#A9805A', width=5); d.ellipse([40, 40, 380, 380], outline='#7A6FA0', width=5); d.ellipse([110, 110, 310, 310], outline='#C9A070', width=4)
    P = [(90, 130), (150, 90), (210, 120), (260, 90), (300, 160), (250, 220), (180, 200), (130, 270), (200, 310), (290, 290)]; d.line(P[:7], fill='#3E4C86', width=5); d.line(P[6:], fill='#3E4C86', width=5)
    for p in P: d.ellipse([p[0]-11, p[1]-11, p[0]+11, p[1]+11], fill='#3E4C86')
    picture(im, [(.12, .16, .757), (.62, .08, .757), (.72, .58, .757), (.2, .68, .757)], .2)
    im2 = Image.new('RGB', (300, 300), '#33427C'); d = ImageDraw.Draw(im2); d.rectangle([8, 8, 291, 291], outline='#E3C27A', width=6)
    for _ in range(22): x, y = rnd.randrange(24, 276), rnd.randrange(24, 276); d.ellipse([x-6, y-6, x+6, y+6], fill='#FFF0C0')
    picture(im2, [(.42, .36, .764), (.72, .3, .764), (.76, .6, .764), (.48, .66, .764)], .2)
    tube([(.14, .5, .785), (.42, .72, .785)], .03, mat('#F0DFB6'), 12); lathe(.6, .24, [(.055, 0), (.06, .02), (.05, .03)], brass(), 20, cz=.76); lathe(.6, .24, [(.045, .0), (.001, .002)], mat('#F6EEDC'), 20, cz=.79, smoothp=False)
    prism([(.57, .27), (.595, .235), (.63, .21), (.605, .245)], 'z', .792, .796, mat('#C4313F'), .001)
    lathe(.24, .27, [(.06, 0), (.07, .015), (.025, .02), (.03, .04)], brass(), 18, cz=.757); candle(.24, .27, .785, .1, .025)


def sampler():
    im = Image.new('RGB', (400, 400), '#F3E6CB'); d = ImageDraw.Draw(im)
    for i in range(0, 400, 10): d.line([i, 0, i, 400], fill='#E8D8B8'); d.line([0, i, 400, i], fill='#E8D8B8')
    def st(x, y, c): d.rectangle([x*13+7, y*13+7, x*13+18, y*13+18], fill=c)
    for i in range(1, 29):
        for a, b in ((i, 1), (i, 28), (1, i), (28, i)): st(a, b, '#C4313F' if i % 3 else '#5F8A45')
    for y in range(14, 23):
        for x in range(10, 20): st(x, y, '#5A86B8')
    for k in range(6):
        for x in range(9+k, 21-k): st(x, 13-k, '#C4553D')
    for y in range(18, 23):
        for x in (14, 15): st(x, y, '#7A3B2A')
    for x, y in ((11, 16), (12, 16), (17, 16), (18, 16), (11, 17), (12, 17), (17, 17), (18, 17)): st(x, y, '#F7D98A')
    for cx in (5, 24):
        for y in range(18, 24): st(cx, y, '#5F8A45')
        for a, b in ((0, 17), (-1, 16), (1, 16), (0, 15), (0, 16), (-1, 19), (1, 20)): st(cx+a, b, '#D9707F' if b < 18 else '#5F8A45')
    for x in range(3, 27): st(x, 24, '#6B9A4C')
    for a, b in ((6, 5), (8, 5), (5, 6), (6, 6), (7, 6), (8, 6), (9, 6), (6, 7), (7, 7), (8, 7), (7, 8)): st(a, b, '#C4313F'); st(a+14, b, '#C4313F')
    with place(0, 0, 0, swap=True): frame(0, 0, .8, .8, mat('#A8713C', 'wood', 'x'), im.transpose(Image.FLIP_LEFT_RIGHT), t=.075)


MODELS = {'attic_window_1': ((1.6, .2, 1.6), window), 'attic_trunk_1': ((1, 1.6, .9), trunk), 'attic_music_box_1': ((.5, .5, .4), music_box),
          'attic_diary_1': ((.6, .5, .15), diary), 'attic_photos_1': ((2, .15, 1), photos), 'attic_dress_form_1': ((.8, .8, 1.9), dress_form),
          'attic_rocking_chair_1': ((1, 1.2, 1.2), rocking_chair), 'attic_telescope_1': ((.9, .9, 1.8), telescope),
          'attic_hatboxes': ((.7, .7, .9), hatboxes), 'attic_suitcases': ((1, .6, .8), suitcases), 'attic_birdcage': ((.6, .6, 1.6), birdcage),
          'attic_stool': ((.5, .5, .6), stool), 'attic_candle': ((.3, .3, .45), cham), 'attic_sewing_basket': ((.6, .5, .45), sewing_basket),
          'attic_sewing_machine': ((.7, 1.1, 1.1), sewing_machine), 'attic_knitting': ((.55, .5, .45), knitting),
          'attic_star_table': ((.8, .8, 1.0), star_table), 'attic_sampler': ((.12, .8, .8), sampler)}
for n, size, fn in (('desk', (1.8, .9, 1), desk), ('mirror', (.3, 1.2, 2.4), mirror), ('lantern', (.7, .7, .8), lantern), ('rug', (2.6, 2.2, .05), rug)):
    for st in (1, 2, 3): MODELS[f'attic_{n}_{st}'] = (size, lambda fn=fn, st=st: fn(st))

"""The Ballroom's furniture and decor, built with kit.py (sizes and what each shows: rooms.json, descriptions/ballroom.json)."""
from kit import *
from attic import arc, night, frame, spool, brass
from PIL import ImageDraw, ImageFilter
pi = math.pi
GOLD, SILVER = '#E0AC4A', '#C9D2DC'
ROSES = ['#E58FA0', '#F8E8D2', '#EDA9B4', '#F6D3CF']


def wood(c='#8B5630', ax='x'): return mat(c, 'wood', ax)


def chair(frame_c, seat, w=.8, h=1.2):
    """Faces +x: depth along x, width along y."""
    g = mat(frame_c, 'metal'); r = mat(seat, 'cloth'); a, b = .08, w-.08
    for x in (a+.05, .68):
        for y in (a+.05, b-.05): lathe(x, y, [(.022, 0), (.034, .04), (.02, .09), (.04, .36), (.03, .4), (.045, .43), (.045, .48)], g, 14)
    box(.08, a, .43, .74, b, .53, g, .03); cushion(.1, a+.02, .47, .72, b-.02, .645, r)
    for y in np.linspace(a+.06, b-.06, 6): ball(.745, y, .48, .014, g, seg=8)
    c = w/2; q = (b-a)/2
    tube([(.13, c-q+.03, .5), (.1, c-q, .72), (.08, c-q+.02, .95), (.07, c-q*.55, 1.07), (.07, c, 1.12), (.07, c+q*.55, 1.07), (.08, c+q-.02, .95), (.1, c+q, .72), (.13, c+q-.03, .5)], .034, g)
    cushion(.05, c-q*.68, .62, .155, c+q*.68, 1.04, r, 2.6); tube([(.155, c+q*.7*math.cos(t), .83+.22*math.sin(t)) for t in np.linspace(0, 2*pi, 25)[:-1]], .02, g, 8, 2, closed=True)
    tube([(.1, c-.1, 1.11), (.1, c-.05, 1.16), (.1, c, 1.13), (.1, c+.05, 1.16), (.1, c+.1, 1.11)], .02, g); ball(.1, c, 1.155, .032, g, seg=12)


def gilt_chair(): chair(GOLD, '#A8242E')
def band_chairs():
    for x in (.02, .62):
        with place(x, 0, 0, swap=True, s=.74): chair(GOLD, '#A8242E', .76)
def guest_chairs(st):
    f, s = {1: (GOLD, '#B0252F'), 2: (GOLD, '#E58FA0'), 3: (SILVER, '#4A68A8')}[st]
    for i in range(4):
        with place(.02+i*.8, .02, 0, swap=True, s=.86): chair(f, s, .9)


def swag(y0, y1, z, drop, m, x=.12, n=3):
    for k in range(n):
        t = k/n; grid(lambda u, v, t=t: (x+.05*math.sin(pi*u)+.02*k, y0+(y1-y0)*u, z-.1*t*0-(drop*(.35+.65*v))*4*u*(1-u)-.12*v-.0*k+.012*math.sin(v*18)), 20, 14, m, .015); break


def drape(y0, y1, z0, z1, m, pull, x=.09, tie=.42, waist=.38):
    """A tied-back curtain; pull = which side (0: y0, 1: y1) it is tied to."""
    n = 46
    def fn(u, v):
        z = z1-(z1-z0)*v; w = 1-(1-waist)*math.exp(-((v-(1-tie))/.17)**2) - .22*v
        a, b = (y0, y0+(y1-y0)*w) if pull == 0 else (y1-(y1-y0)*w, y1)
        return (x+.035*math.sin(u*pi*9)*(.5+.5*w), a+(b-a)*u, z)
    grid(fn, n, 24, m, .012)


def windows():
    p = mat('#F3E9D6'); g = mat(GOLD, 'metal'); c = mat('#F0BC50', 'cloth', dark='#B0742A', emit=.18); c2 = mat('#E0A038', 'cloth', dark='#9A5E20', emit=.15)
    for k in range(2):
        a, b = .06+1.47*k, 1.47+1.47*k; m = (a+b)/2; r = (b-a)/2; top = 3.3-r
        out = [(a, 0.02), (b, 0.02)] + arc(m, top, r, 0, pi, 20); prism(out, 'x', 0, .07, p)
        inn = [(a+.12, .16), (b-.12, .16)] + arc(m, top, r-.12, 0, pi, 20); prism(inn, 'x', .0, .078, mat('#33407C'))
        W, H = 460, 1000; im = night(W, H, 60, k == 1, 3+k).convert('RGBA'); al = Image.new('L', (W, H)); d = ImageDraw.Draw(al); hh = H*(r-.12)/(top+r-.12-.16); d.ellipse([0, 0, W, 2*hh], fill=255); d.rectangle([0, hh, W, H], fill=255); im.putalpha(al)
        picture(im, [(.085, b-.12, top+r-.12), (.085, a+.12, top+r-.12), (.085, a+.12, .16), (.085, b-.12, .16)], .6, alpha=True)
        for y in (m-(r-.12)/3, m+(r-.12)/3): box(.08, y-.016, .16, .11, y+.016, top+(r-.12)*.9, p, .006)
        for i in range(1, 7): z = .16+i*(top-.16)/6; box(.08, a+.1, z-.016, .11, b-.1, z+.016, p, .006)
        for t in (pi/3, 2*pi/3): tube([(.095, m+(r-.12)*.35*math.cos(t), top+(r-.12)*.35*math.sin(t)), (.095, m+(r-.12)*math.cos(t), top+(r-.12)*math.sin(t))], .016, p, 8)
        tube([(.095, y, z) for y, z in arc(m, top, (r-.12)*.36, 0, pi, 9)], .014, p, 8)
        tube([(.08, y, z) for y, z in out[1:]+[(a, .02)]], .035, g, 8, 1, smoothp=False)
        box(0, a-.05, 0, .19, b+.05, .07, p, .02)
        prism([(m-.09, 3.22), (m+.09, 3.22), (m+.06, 3.4), (m-.06, 3.4)], 'x', .05, .14, g)
        for s in (0, 1):
            drape(a-.03 if s == 0 else m+.13, m-.13 if s == 0 else b+.03, .1, 2.98, c, s, .13); yy = a+.13 if s == 0 else b-.13
            tube([(.17, yy-.17, 1.38), (.19, yy, 1.3), (.17, yy+.17, 1.38)], .028, g); lathe(.19, yy, [(.012, 1.3), (.03, 1.24), (.022, 1.2), (.045, 1.02)], g, 12)
        for q0, q1 in ((a, m+.08), (m-.08, b)):
            grid(lambda u, v, q0=q0, q1=q1: (.17+.03*math.sin(pi*u)+.014*math.sin(v*22), q0+(q1-q0)*u, 3.02-.12*v-(.12+.36*v)*4*u*(1-u)*.8), 22, 16, c2, .012)
            tube([(.2+.03*math.sin(pi*u), q0+(q1-q0)*u, 2.89-.48*4*u*(1-u)*.8) for u in np.linspace(0, 1, 10)], .016, g, 6)
        tube([(.17, a-.05, 3.04), (.17, b+.05, 3.04)], .032, g); ball(.17, b+.05, 3.04, .05, g, seg=12); ball(.17, a-.05, 3.04, .05, g, seg=12)


def doors(st):
    a, b, m = {1: ('#F6EDDC', '#EADCC2', GOLD), 2: ('#C9626F', '#B24A5A', GOLD), 3: ('#B9D0E8', '#9DBADA', SILVER)}[st]; p = mat(a); q = mat(b); g = mat(m, 'metal'); w = 2.6
    for x0 in (.0, w-.24):
        box(x0, 0, 0, x0+.24, .24, .32, p, .02); box(x0+.02, 0, .3, x0+.22, .2, 2.72, p, .015); box(x0, 0, 2.66, x0+.24, .25, 2.82, p, .02)
        box(x0+.0, 0, .3, x0+.24, .225, .335, g, .008); box(x0, 0, 2.63, x0+.24, .23, 2.665, g, .008)
        for i in range(3): box(x0+.06+i*.045, .195, .42, x0+.082+i*.045, .212, 2.55, g, .006)
    box(0, 0, 2.8, w, .26, 2.92, p, .02); box(0, 0, 2.91, w, .3, 2.97, g, .02)
    for i in range(24): box(.05+i*.106, .25, 2.83, .1+i*.106, .275, 2.875, g, .008)
    for k, x0 in enumerate((.24, w/2+.005)):
        x1 = x0+w/2-.245; box(x0, 0, .02, x1, .1, 2.68, p, .012)
        for z0, z1 in ((.14, .74), (.86, 1.66), (1.78, 2.58)):
            o = .11
            for f in ((x0+o, z0, x1-o, z0+.03), (x0+o, z1-.03, x1-o, z1), (x0+o, z0, x0+o+.03, z1), (x1-o-.03, z0, x1-o, z1)): box(f[0], .09, f[1], f[2], .13, f[3], g, .01)
            box(x0+o+.03, .08, z0+.03, x1-o-.03, .108, z1-.03, q, .005); box(x0+o+.09, .1, z0+.09, x1-o-.09, .135, z1-.09, p, .02)
            cx, cz = (x0+x1)/2, (z0+z1)/2; s = min(.13, (z1-z0)*.2)
            tube([(cx+s*.95*math.cos(t), .14, cz+s*1.25*math.sin(t)) for t in np.linspace(0, 2*pi, 25)[:-1]], .013, g, 8, 2, closed=True)
            for t in range(6): ball(cx+s*.42*math.cos(t*pi/3), .14, cz+s*.42*math.sin(t*pi/3), s*.2, g, seg=10)   # a round flower medallion
            ball(cx, .15, cz, .028, g, seg=10)
        for z in (.35, 1.3, 2.3): lathe(x0+.012 if k == 0 else x1-.012, .11, [(.018, z-.07), (.018, z+.07)], g, 10, smoothp=False)
    for s in (-1, 1):
        box(w/2+s*.062-.03, .09, 1.02, w/2+s*.062+.03, .125, 1.42, g, .012); tube([(w/2+s*.062, .12, 1.28), (w/2+s*.062, .18, 1.28), (w/2+s*.13, .19, 1.27), (w/2+s*.19, .185, 1.285)], .018, g)
    pts = [(.45, 2.96), (.62, 3.03), (.85, 3.07), (.98, 3.2), (1.12, 3.33), (1.3, 3.4), (1.48, 3.33), (1.62, 3.2), (1.75, 3.07), (1.98, 3.03), (2.15, 2.96)]
    prism(pts, 'y', .02, .18, p, .02); tube([(x, .19, z-.02) for x, z in pts], .03, g)
    for s in (-1, 1): tube([(1.3+s*.13, .2, 3.05), (1.3+s*.26, .2, 3.13), (1.3+s*.4, .2, 3.06), (1.3+s*.33, .2, 3.02), (1.3+s*.3, .2, 3.07)], .018, g)
    if st == 2: rose(1.3, .2, 3.18, .11, '#F6D3CF', (0, 1, .1))
    elif st == 3: prism([(1.3+.13*(1 if i % 2 == 0 else .45)*math.sin(i*pi/5), 3.17+.13*(1 if i % 2 == 0 else .45)*math.cos(i*pi/5)) for i in range(10)], 'y', .17, .25, g, .01)
    else: lathe(1.3, .17, [(.12, 0), (.13, .03), (.07, .05), (.05, .07), (.001, .08)], g, 24, axis='y', cz=3.17, flute=.06, nf=10)


def heart(x, z, r): return [(x+r*.062*16*math.sin(t)**3, z+r*.062*(13*math.cos(t)-5*math.cos(2*t)-2*math.cos(3*t)-math.cos(4*t))) for t in np.linspace(0, 2*pi, 29)[:-1]]


def bow(x, y, z, s, m, ax='y'):
    P = (lambda a, o, h: (x+a*s, y+o*s, z+h*s)) if ax == 'y' else (lambda a, o, h: (x+o*s, y+a*s, z+h*s))
    for k in (-1, 1):
        tube([P(0, .05, 0), P(k*.5, .15, .42), P(k*.95, .1, .3), P(k*.85, .1, -.12), P(k*.4, .15, -.1), P(0, .05, 0)], .11*s, m, 8, flat=.6)
        tube([P(0, .05, -.05), P(k*.25, .1, -.6), P(k*.5, .08, -1.15)], [.08*s, .11*s, .14*s], m, 8, flat=.35)
    ball(*P(0, .2, 0), .17*s, m, seg=12)


def banner():
    c = mat('#F8ECD2', 'cloth'); pk = mat('#E58FA0', 'cloth'); g = mat(GOLD, 'metal'); w = 2.8
    top = lambda u: .74-.16*4*u*(1-u); X = lambda u: .2+2.4*u
    fn = lambda u, v: (X(u), .06+.02*math.sin(u*pi*8)*v, top(u)-.44*v); grid(fn, 60, 10, c, .02)
    for v, m in ((.03, g), (.97, pk), (.9, g)): tube([(X(u), .085+.02*math.sin(u*pi*8)*v, top(u)-.44*v) for u in np.linspace(0, 1, 30)], .016 if m is g else .024, m, 8, 1)
    for i in range(7):
        u = .1+i*.8/6; x, z = X(u), top(u)-.2; r = .105
        if i % 2 == 0: prism(heart(x, z, r), 'y', .07, .115, mat('#D9606F', 'cloth'), .008)
        else: prism([(x+r*1.1*(1 if k % 2 == 0 else .46)*math.sin(k*pi/5), z+r*1.1*(1 if k % 2 == 0 else .46)*math.cos(k*pi/5)) for k in range(10)], 'y', .07, .115, g, .008)
    for i in range(20): u = (i+.5)/20; lathe(X(u), .07, [(.006, top(u)-.44), (.02, top(u)-.47), (.014, top(u)-.52)], g, 8)
    for x in (.2, 2.6): bow(x, .07, .62, .2, pk)


def lady_picture():
    W, H = 640, 820; S = 1; yy, xx = np.mgrid[0:H, 0:W]; q = np.exp(-(((xx-250)/330)**2+((yy-300)/380)**2))[..., None]
    bg = np.array([62, 40, 38])*(1-q)+np.array([150, 104, 66])*q; im = Image.fromarray(bg.astype(np.uint8))
    def lay(fn, col, blur, off=(0, 0)):
        l = Image.new('L', (W, H)); fn(ImageDraw.Draw(l)); l = l.filter(ImageFilter.GaussianBlur(blur)); im.paste(Image.new('RGB', (W, H), col), off, l)
    soft = lay
    def lay(fn, col, blur, line=False):
        if line:   # a warm brown outline, like the rest of the game's art
            l = Image.new('L', (W, H)); fn(ImageDraw.Draw(l)); l = l.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(1.5)); im.paste(Image.new('RGB', (W, H), '#4A2418'), (0, 0), l); blur = 1.5
        soft(fn, col, blur)
    P = lambda *p: (lambda d: d.polygon(p, fill=255)); E = lambda *b: (lambda d: d.ellipse(b, fill=255))
    skin, sh = '#F2CDAE', '#D9A184'; cx = 320
    lay(E(cx-128, 118, cx+128, 370), '#3A221C', 5, True); lay(E(cx-72, 62, cx+72, 190), '#43281F', 4, True); lay(E(cx-45, 76, cx+15, 130), '#6B4430', 12)   # hair
    lay(P((cx-120, 860), (cx-250, 820), (cx-215, 610), (cx-150, 540), (cx+150, 540), (cx+215, 610), (cx+250, 820)), '#D9A648', 6, True)            # gown
    lay(P((cx-46, 370), (cx+46, 370), (cx+60, 500), (cx+190, 555), (cx+150, 640), (cx-150, 640), (cx-190, 555), (cx-62, 500)), skin, 6, True)      # neck, shoulders
    lay(P((cx-50, 400), (cx+50, 400), (cx+56, 452), (cx-10, 470), (cx-54, 440)), sh, 12)
    lay(P((cx-205, 575), (cx-150, 548), (cx-75, 625), (cx, 650), (cx+75, 625), (cx+150, 548), (cx+205, 575), (cx+170, 690), (cx, 725), (cx-170, 690)), '#F3D998', 6, True)
    for i in range(-5, 6): lay(E(cx+i*36-24, 640-abs(i)*17-14, cx+i*36+24, 640-abs(i)*17+26), '#FBEBC0' if i % 2 else '#F0CC80', 4)
    for x in (-140, -60, 30, 120): lay(P((cx+x, 700), (cx+x+22, 700), (cx+x*1.35+34, 830), (cx+x*1.35, 830)), '#B9812F', 9)
    lay(E(cx-90, 180, cx+90, 420), skin, 3, True); lay(E(cx+30, 230, cx+96, 390), '#E3B291', 18)                                                # face
    lay(lambda d: d.pieslice([cx-104, 150, cx+104, 330], 180, 360, fill=255), '#3A221C', 4); lay(E(cx-62, 208, cx+62, 300), skin, 8)
    for s in (-1, 1):
        lay(E(cx+s*58-26, 318, cx+s*58+26, 352), '#E79A8A', 12); lay(E(cx+s*38-19, 280, cx+s*38+19, 304), '#FBF3EA', 1.5); lay(E(cx+s*38-11, 279, cx+s*38+11, 304), '#4A2E22', 1.2); lay(E(cx+s*38-7, 283, cx+s*38, 290), '#FFFFFF', .8)
        lay(lambda d, s=s: d.arc([cx+s*38-24, 274, cx+s*38+24, 312], 200, 340, fill=255, width=6), '#3A221C', 1.2); lay(lambda d, s=s: d.arc([cx+s*40-28, 252, cx+s*40+28, 290], 215, 325, fill=255, width=6), '#5A3626', 1.8)
        lay(E(cx+s*92-8, 340, cx+s*92+8, 364), '#FFF6E4', 1)
    lay(lambda d: d.arc([cx-14, 312, cx+14, 340], 30, 150, fill=255, width=5), '#C98A6E', 2); lay(E(cx-26, 356, cx+26, 376), '#C4505A', 2); lay(lambda d: d.arc([cx-34, 335, cx+34, 372], 35, 145, fill=255, width=5), '#8E2F3C', 1.4)
    for i in range(-6, 7): lay(E(cx+i*13-7, 474-abs(i)*7+int(.0*i)-7, cx+i*13+7, 474-abs(i)*7+7), '#FFF8EA', 1)
    lay(E(cx-10, 482, cx+10, 508), '#D9A640', 1); lay(E(cx+62, 120, cx+118, 176), '#E58FA0', 3); lay(E(cx+78, 134, cx+104, 160), '#C95A70', 4)
    return im


def ornate(y0, y1, z0, z1, m):
    for a, b, c, d in ((y0, z0, y1, z0+.12), (y0, z1-.12, y1, z1), (y0, z0, y0+.12, z1), (y1-.12, z0, y1, z1)): box(0, a, b, .08, c, d, m, .03)
    for k in (.03, .135):
        P = [(y0+k, z0+k), (y1-k, z0+k), (y1-k, z1-k), (y0+k, z1-k), (y0+k, z0+k)]
        for (a, b), (c, d) in zip(P, P[1:]): tube([(.085, a, b), (.085, c, d)], .017, m, 8)
    for y in (y0+.09, y1-.09):
        for z in (z0+.09, z1-.09):
            lathe(.07, y, [(.1, 0), (.09, .03), (.05, .04), (.03, .06), (.001, .065)], m, 20, axis='x', cz=z, flute=.12, nf=8)
    for y, z, h in ((((y0+y1)/2), z1-.05, 1), ((y0+y1)/2, z0+.06, 0), (y0+.06, (z0+z1)/2, 0), (y1-.06, (z0+z1)/2, 0)): lathe(.07, y, [(.08, 0), (.06, .04), (.03, .055), (.001, .06)], m, 16, axis='x', cz=z, flute=.15, nf=6)
    n = 9
    for i in range(1, n): ball(.085, y0+(y1-y0)*i/n, z0+.08, .018, m, seg=8); ball(.085, y0+(y1-y0)*i/n, z1-.08, .018, m, seg=8)
    for i in range(1, 12): ball(.085, y0+.08, z0+(z1-z0)*i/12, .018, m, seg=8); ball(.085, y1-.08, z0+(z1-z0)*i/12, .018, m, seg=8)


def portrait():
    g = mat(GOLD, 'metal'); ornate(0, 1.6, 0, 2.0, g); picture(lady_picture(), [(.05, 1.47, 1.87), (.05, .13, 1.87), (.05, .13, .13), (.05, 1.47, .13)], .45)


def crystal(x, y, z, r, m): lathe(x, y, [(.001, 0), (r, -r*1.3), (r*.75, -r*2), (.001, -r*3.1)], m, 6, smoothp=False, cz=z)


def chandelier(st):
    m, cr = {1: (GOLD, '#EAF6FC'), 2: (GOLD, '#FFB3C2'), 3: (SILVER, '#A9D4FA')}[st]; g = mat(m, 'metal'); k = mat(cr, 'glass', emit=.38); c = 1.1
    for i in range(5): z = 2.35-i*.075; tube([(c+.03*math.cos(t)*(i % 2), c+.03*math.cos(t)*(1-i % 2), z+.05*math.sin(t)) for t in np.linspace(0, 2*pi, 9)[:-1]], .012, g, 6, 3, closed=True)
    lathe(c, c, [(.03, 2.0), (.12, 1.96), (.16, 1.9), (.05, 1.85), (.05, 1.7), (.1, 1.62), (.045, 1.5), (.05, 1.3), (.13, 1.15), (.05, 1.02), (.06, .8), (.16, .62), (.2, .5), (.1, .36), (.05, .28)], g, 28)
    lathe(c, c, [(.055, 1.52), (.11, 1.62), (.055, 1.72)], k, 14); lathe(c, c, [(.06, .82), (.13, .92), (.06, 1.0)], k, 14)
    crystal(c, c, .3, .07, k)
    for n, R, z, off, h in ((12, .98, .52, 0, .24), (8, .66, 1.02, .2, .22), (5, .36, 1.45, .1, .2)):
        for i in range(n):
            a = 2*pi*i/n+off; ca, sa = math.cos(a), math.sin(a); P = lambda r, zz: (c+r*ca, c+r*sa, zz)
            tube([P(.08, z+.12), P(R*.4, z-.06), P(R*.75, z-.1), P(R*.98, z+.0), P(R, z+.1)], [.03, .024, .02, .018, .018], g, 8, 5)
            tube([P(R*.42, z-.05), P(R*.5, z+.06), P(R*.62, z+.04), P(R*.58, z-.03)], .012, g, 6, 4)
            lathe(c+R*ca, c+R*sa, [(.015, 0), (.075, .03), (.08, .045), (.03, .05), (.03, .08)], g, 16, cz=z+.08); candle(c+R*ca, c+R*sa, z+.15, h*.75, .027)
            crystal(c+R*ca, c+R*sa, z+.07, .032, k); crystal(c+R*.7*ca, c+R*.7*sa, z-.12, .028, k)
            b = a+2*pi/n
            for j in range(1, 8): t = j/8; aa = a+(b-a)*t; rr = R*(1-.06*4*t*(1-t)); ball(c+rr*math.cos(aa), c+rr*math.sin(aa), z+.09-.2*4*t*(1-t), .02, k, seg=8)
            crystal(c+R*.94*math.cos((a+b)/2), c+R*.94*math.sin((a+b)/2), z-.12, .03, k)
    for i in range(10):
        a = 2*pi*i/10
        for j in range(12): t = j/11; r = .14+.5*t**1.6; ball(c+r*math.cos(a), c+r*math.sin(a), 1.9-.78*t, .016, k, seg=8)


def stage():
    w = mat('#C98B4A', 'wood', 'x'); d = mat('#9A5F34', 'wood', 'x'); r = mat('#A3262C', 'cloth'); g = mat(GOLD, 'metal'); W, D = 3.2, 2.6
    box(.05, .05, 0, W-.06, D-.46, .4, mat('#6B2024', 'cloth'), .005)
    for i in range(9): box(.0, i*.24, .42, W-.02, i*.24+.236, .5, w if i % 2 else mat('#BD7E40', 'wood', 'x'), .01)
    box(0, 2.12, .4, W, 2.2, .5, d, .015); box(W-.02, 0, .4, W+.015, 2.2, .503, mat('#9A5F34', 'wood', 'y'), .008)
    def skirt(fn, L):
        n = int(L*24); grid(lambda u, v: fn(u*L, .018*math.sin(u*L*22), .4-.38*v), n*2, 4, r, .008)
        k = int(L*9)
        for i in range(k): p = fn((i+.5)*L/k, .03, .38); lathe(p[0], p[1], [(.012, .36), (.028, .32), (.02, .26)], g, 8)
        for i in range(int(L/.4)):
            s = L/int(L/.4); tube([fn(i*s+s*t, .035, .385-.09*4*t*(1-t)) for t in np.linspace(0, 1, 7)], .014, g, 6)
    skirt(lambda t, o, z: (t, 2.17+o, z), W); skirt(lambda t, o, z: (W-.03+o, t, z), 2.17)
    tube([(0, 2.2, .4), (W, 2.2, .4)], .02, g); tube([(W, 0, .4), (W, 2.2, .4)], .02, g)
    box(1.0, 2.2, 0, 2.2, 2.58, .2, d, .015); box(.97, 2.2, .2, 2.23, 2.6, .25, w, .015); box(1.2, 2.2, .245, 2.0, 2.61, .258, r, .004); box(1.2, 2.59, .0, 2.0, 2.605, .25, r, .003)


def harpsichord():
    # keyboard end faces +y (lower left), the long body runs back along y; x is the width
    p = mat('#F3EAD2'); gn = mat('#A9C4A0'); g = mat(GOLD, 'metal'); W, D = 1.4, 1.8
    body = [(.06, 1.62), (1.34, 1.62), (1.34, 1.0), (1.2, .7), (.95, .42), (.7, .2), (.45, .08), (.06, .08)]
    prism(body, 'z', .42, .66, p, .015); prism([(x*.97+.02, y*.985+.01) for x, y in body], 'z', .47, .61, gn, .004) if 0 else None
    inn = [(.12, 1.3), (1.26, 1.3), (1.26, 1.02), (1.13, .75), (.9, .48), (.66, .27), (.43, .15), (.12, .15)]
    prism(inn, 'z', .655, .668, mat('#C98B4A', 'wood', 'y'), .002); tube([(x, y, .665) for x, y in body]+[(.06, 1.62, .665)], .014, g, 8, 1, smoothp=False); tube([(x, y, .43) for x, y in body]+[(.06, 1.62, .43)], .016, g, 8, 1, smoothp=False)
    for i in range(14):
        x = .17+i*.078; y0 = max(.17, .17+max(0, x-.42)*1.03); tube([(x, y0+.05, .676), (x, 1.26, .676)], .003, g, 5)
    lathe(.42, .9, [(.09, .668), (.09, .672)], mat('#5A3A2A'), 20, smoothp=False); ring(.42, .9, .674, .095, .012, g)
    # side panels
    box(.16, 1.6, .47, 1.24, 1.63, .52, gn, .004)
    # keyboard
    box(.06, 1.58, .42, 1.34, 1.8, .5, p, .015); box(.06, 1.58, .5, .13, 1.8, .6, p, .012); box(1.27, 1.58, .5, 1.34, 1.8, .6, p, .012)
    for i in range(22): x = .135+i*.0514; box(x, 1.6, .5, x+.047, 1.785, .522, mat('#3A2A28'), .003)
    for i in range(21):
        if i % 7 not in (2, 6): x = .135+i*.0514+.036; box(x, 1.6, .52, x+.028, 1.7, .54, mat('#F8F0DC'), .003)
    box(1.335, 1.02, .47, 1.352, 1.56, .61, gn, .004); tube([(1.355, 1.05, .5), (1.355, 1.53, .5), (1.355, 1.53, .59), (1.355, 1.05, .59)], .007, g, 6, 1, smoothp=False, closed=True)
    for x, y in ((.14, 1.66), (1.26, 1.66), (.2, .2), (.98, .56)):
        lathe(x, y, [(.03, 0), (.045, .03), (.025, .07), (.05, .3), (.06, .36), (.045, .42)], p, 14); lathe(x, y, [(.047, .32), (.066, .345), (.05, .37)], g, 14, smoothp=False)
    # lid, hinged on the long left side (x = .06), landscape inside
    n = 260; im = Image.new('RGB', (int(n*1.55), n), '#BFDCE8'); d = ImageDraw.Draw(im); Wd = im.width
    d.ellipse([Wd*.62, 20, Wd*.62+44, 64], fill='#FBE6B0')
    for cx, r in ((70, 26), (100, 34), (134, 24), (280, 22), (305, 30)): d.ellipse([cx-r, 60-r*.6, cx+r, 60+r*.6], fill='#F8F4EA')
    d.polygon([(0, 150), (80, 105), (170, 145), (260, 100), (Wd, 140), (Wd, n), (0, n)], fill='#9DBBA8'); d.polygon([(0, 180), (130, 150), (270, 185), (Wd, 155), (Wd, n), (0, n)], fill='#86A868'); d.polygon([(0, 215), (180, 195), (Wd, 220), (Wd, n), (0, n)], fill='#6B8F4E')
    d.polygon([(200, 160), (228, 162), (180, 200), (240, 230), (200, n), (130, n), (190, 232), (150, 200)], fill='#A9D0E0')
    for x, y, r in ((50, 165, 26), (80, 175, 22), (330, 165, 30), (365, 178, 24)): d.rectangle([x-3, y, x+3, y+34], fill='#6B4A30'); d.ellipse([x-r, y-r, x+r, y+r*.7], fill='#4F7D45'); d.ellipse([x-r*.7, y-r*.9, x+r*.3, y], fill='#6FA05A')
    d.rectangle([262, 150, 290, 172], fill='#F3E3C8'); d.polygon([(256, 151), (276, 134), (296, 151)], fill='#B5563F')
    im = im.filter(ImageFilter.GaussianBlur(1.2)); d = ImageDraw.Draw(im); d.rectangle([4, 4, Wd-5, n-5], outline='#D9A640', width=7)
    a = [(.06, .09, .67), (.06, 1.58, .67), (.02, 1.58, 1.0), (.02, .09, 1.0)]
    mesh([(.045, .08, .66), (.045, 1.6, .66), (.012, 1.6, 1.0), (.012, .08, 1.0), (.015, .08, .66), (.015, 1.6, .66), (-.0, 1.6, 1.0), (-.0, .08, 1.0)], [(0, 1, 2, 3), (4, 5, 6, 7), (0, 1, 5, 4), (2, 3, 7, 6), (1, 2, 6, 5), (0, 3, 7, 4)], p, smooth=False)
    picture(im, [(.0165, 1.57, .985), (.0165, .11, .985), (.049, .11, .675), (.049, 1.57, .675)], .3)


def candelabra():
    g = mat(GOLD, 'metal'); c = .3
    lathe(c, c, [(.25, .05), (.24, .08), (.15, .11), (.07, .16), (.05, .22), (.085, .28), (.045, .34), (.034, .62), (.055, .78), (.075, .84), (.04, .9), (.032, 1.12), (.06, 1.22), (.075, 1.27), (.03, 1.34), (.03, 1.5)], g, 28)
    for i in range(3): a = 2*pi*i/3+.79; tube([(c+.08*math.cos(a), c+.08*math.sin(a), .15), (c+.2*math.cos(a), c+.2*math.sin(a), .12), (c+.27*math.cos(a), c+.27*math.sin(a), .03)], [.03, .035, .045], g)
    P = [(c, c, 1.52)]
    for i in range(6):
        a = 2*pi*i/6+.26; R = .265; ca, sa = math.cos(a), math.sin(a)
        tube([(c, c, 1.28), (c+.1*ca, c+.1*sa, 1.16), (c+.22*ca, c+.22*sa, 1.2), (c+R*ca, c+R*sa, 1.36)], .017, g); tube([(c+.1*ca, c+.1*sa, 1.16), (c+.15*ca, c+.15*sa, 1.25), (c+.1*ca, c+.1*sa, 1.28)], .01, g, 6); P.append((c+R*ca, c+R*sa, 1.36))
    for x, y, z in P: lathe(x, y, [(.012, 0), (.055, .03), (.06, .045), (.028, .05), (.028, .08)], g, 16, cz=z-.02); candle(x, y, z+.05, .24, .024)


def buffet(st):
    a, sh, m = {1: ('#F8F2E4', '#CDBFA6', GOLD), 2: ('#F3C6CB', '#C98C98', GOLD), 3: ('#C5D9EE', '#8CA6C8', SILVER)}[st]; c = mat(a, 'cloth', dark=sh); g = mat(m, 'metal'); W, D = 1.2, 3.2; o = .05
    box(o, o, .9, W-o, D-o, .985, c, .03)
    per = 2*((W-2*o)+(D-2*o))
    def at(s, off):
        s %= per; w, d = W-2*o, D-2*o; q = off
        if s < d: return (W-o+q, D-o-s)
        s -= d
        if s < w: return (W-o-s, o-q)
        s -= w
        if s < d: return (o-q, o+s)
        s -= d; return (o+s, D-o+q)
    grid(lambda u, v: (*at(u*per, .004+(.012+.028*v)*math.sin(u*per*11)*v-.0), .96-.955*v), 420, 6, c, .008)
    for z, r in ((.05, .014), (.13, .007)): tube([(*at(s, .02+.03*math.sin(s*11)*(1-z)), z) for s in np.linspace(0, per, 300)], r, g, 6, 1, smoothp=False)
    # over-cloth with scalloped hem and tassels
    n = 11
    for base, L, fn in ((0, D-.02, lambda t, z, q: (W-o+.03+q, t+.01, z)), (1, W-.02, lambda t, z, q: (t+.01, D-o+.03+q, z))):
        k = round(L/.4); s = L/k
        for i in range(k):
            grid(lambda u, v, i=i: fn((i+u)*s, .975-v*(.12+.2*math.sin(pi*u)), .006*math.sin(v*9)), 12, 8, c, .012)
            tube([fn((i+u)*s, .975-(.12+.2*math.sin(pi*u)), .012) for u in np.linspace(0, 1, 9)], .013, g, 6, 1)
            p = fn((i)*s, .84, .015); lathe(p[0], p[1], [(.008, .86), (.024, .83), (.014, .81), (.026, .73)], g, 8)
    box(o-.0, o, .98, W-o+.03, D-o+.03, .997, c, .02)
    for z in (.988,): tube([(W-o+.032, .03, z), (W-o+.032, D-.03, z)], .008, g, 6, smoothp=False); tube([(.03, D-o+.032, z), (W-.03, D-o+.032, z)], .008, g, 6, smoothp=False)


def cake():
    w = mat('#FBF4EA'); pk = mat('#EE9DB0'); g = mat(GOLD, 'metal'); c = .4
    lathe(c, c, [(.1, 0), (.12, .015), (.05, .05), (.05, .07), (.37, .09), (.38, .11), (.001, .11)], g, 40, smoothp=False)
    for z, r, h in ((.11, .31, .22), (.33, .225, .19), (.52, .145, .15)):
        lathe(c, c, [(r, 0), (r, h-.03), (r-.012, h-.008), (r-.035, h), (.001, h)], w, 48, smoothp=False, cz=z); k = int(r*62)
        for i in range(k): a = 2*pi*i/k; ball(c+r*math.cos(a), c+r*math.sin(a), z+.018, .024, w if i % 2 else pk, seg=8)
        n = max(5, int(r*26))
        for i in range(n):
            a, b = 2*pi*i/n, 2*pi*(i+1)/n; tube([(c+(r+.006)*math.cos(a+(b-a)*t), c+(r+.006)*math.sin(a+(b-a)*t), z+h-.03-.07*4*t*(1-t)) for t in np.linspace(0, 1, 6)], .011, pk, 6, 3); ball(c+(r+.008)*math.cos(a), c+(r+.008)*math.sin(a), z+h-.03, .014, g, seg=8)
    for r, z, A in ((.27, .345, (.1, .85, 1.5, 2.3)), (.19, .535, (.45, 1.2, 5.9))):
        for a in A: rose(c+r*math.cos(a), c+r*math.sin(a), z+.02, .052, '#EE8FA4', (math.cos(a)*.7, math.sin(a)*.7, 1)); leaf((c+r*math.cos(a+.2), c+r*math.sin(a+.2), z+.01), (math.cos(a+.7), math.sin(a+.7), .1), .07, .025, mat('#7FAE6A'))
    q = [((x-z2*0), z2) for x, z2 in heart(0, .775, .085)]
    prism([(x, z) for x, z in q], 'y', -.02, .02, mat('#E0475C'), .012) if 0 else mesh([(c+x*.7+s*.018, c-x*.7+s*.018, z) for s in (-1, 1) for x, z in q], [tuple(range(len(q))), tuple(range(len(q), 2*len(q)))]+[(i, (i+1) % len(q), len(q)+(i+1) % len(q), len(q)+i) for i in range(len(q))], mat('#E0475C'), bevel=.01)


def urn_roses():
    s = mat('#CFC7B8'); random.seed(3)
    box(.16, .16, 0, .84, .84, .1, s); box(.24, .24, .1, .76, .76, .34, s); box(.29, .755, .15, .71, .775, .29, s, .01); box(.755, .29, .15, .775, .71, .29, s, .01); box(.18, .18, .34, .82, .82, .4, s)
    lathe(.5, .5, [(.18, .4), (.1, .46), (.12, .52), (.3, .66), (.34, .78), (.31, .84), (.38, .88), (.36, .9)], s, 48, flute=.018, nf=16)
    ball(.5, .5, 1.05, .3, mat('#35592E'), sz=.95); L = [mat('#4E7D3C'), mat('#6B9A4C'), mat('#3A6431')]
    for i in range(120):
        z = random.uniform(-.35, 1); a = random.uniform(0, 2*pi); q = math.sqrt(1-z*z); n = (q*math.cos(a), q*math.sin(a), z); leaf((.5+.3*n[0], .5+.3*n[1], 1.05+.27*n[2]), (n[0], n[1], n[2]+.1), .17, .06, random.choice(L))
    P = []
    for i in range(900):
        z = random.uniform(-.3, 1); a = random.uniform(0, 2*pi); q = math.sqrt(1-z*z); n = np.array((q*math.cos(a), q*math.sin(a), z))
        if n[0]+n[1]+n[2]*.8 > -.2 and all(np.linalg.norm(n-m) > .52 for m in P): P.append(n)
    for i, n in enumerate(P): rose(.5+.36*n[0], .5+.36*n[1], 1.05+.32*n[2], .125, ['#E58FA0', '#F8E8D2', '#C93A48', '#F0B5BF'][i % 4], n)


def double_bass():
    # front faces +y; tall, leaning a touch back
    w = mat('#B5622C', 'wood', 'z', dark='#6B2E14'); e = mat('#7A3A1C', 'wood', 'z'); b = mat('#2E2024'); g = brass(); c = .25
    half = [(0, .1), (.1, .11), (.19, .17), (.235, .3), (.23, .45), (.17, .57), (.125, .66), (.14, .76), (.19, .86), (.19, .97), (.13, 1.08), (.045, 1.16), (0, 1.17)]
    pts = [(p[0], p[1]) for p in spline([(x, z, 0) for x, z in half], 3)]; out = [(c+x, z) for x, z in pts]+[(c-x, z) for x, z in reversed(pts[1:-1])]
    prism(out, 'y', .1, .3, w, .03); 
    for y in (.1, .3): tube([(x, y, z) for x, z in out], .013, e, 8, 1, smoothp=False, closed=True)
    tube([(c, .25, 1.12), (c, .24, 1.78)], .024, w, 12); prism([(c-.026, .62), (c+.026, .62), (c+.018, 1.74), (c-.018, 1.74)], 'y', .315, .34, b, .005)
    tube([(c, .24, 1.76), (c, .22, 1.87), (c, .27, 1.94), (c, .32, 1.91), (c, .29, 1.86), (c, .26, 1.89)], [.034, .034, .032, .028, .02, .014], w, 10)
    for s in (-1, 1):
        for z in (1.8, 1.86): tube([(c, .23, z), (c+s*.075, .23, z)], .008, g, 6); ball(c+s*.085, .23, z, .016, g, seg=8)
        tube([(c+s*.1, .335, .7), (c+s*.07, .335, .66), (c+s*.105, .335, .56), (c+s*.135, .335, .46), (c+s*.1, .335, .43)], .009, b, 6)
    prism([(c-.06, .53), (c+.06, .53), (c+.04, .6), (c-.04, .6)], 'y', .33, .355, mat('#E0B880'), .005); prism([(c-.03, .2), (c+.03, .2), (c+.045, .45), (c-.045, .45)], 'y', .33, .35, b, .006)
    for x in (-.018, -.006, .006, .018): tube([(c+x, .357, .44), (c+x, .368, .6), (c+x*.7, .345, 1.74)], .0025, mat('#F0E0C0'), 4, 1, smoothp=False)
    lathe(c, .2, [(.012, 0), (.012, .1)], g, 8, smoothp=False); ball(c, .2, .01, .02, g, seg=8)
    tube([(.44, .42, .0), (.42, .37, .5), (.4, .33, 1.0)], .012, mat('#5A2E1A', 'wood', 'z'), 8); tube([(.465, .44, .04), (.425, .35, .98)], .006, mat('#F0E6D0'), 6)


def punch_bowl():
    gl = mat('#DCEFFA', 'glass'); p = mat('#EE4F78', emit=.25); sv = mat(SILVER, 'metal'); c = .3
    lathe(c, c, [(.27, 0), (.28, .015), (.001, .02)], sv, 36, smoothp=False)
    lathe(c, c, [(.09, .02), (.05, .05), (.06, .08), (.14, .12), (.185, .2), (.195, .29)], gl, 40, flute=.02, nf=14); lathe(c, c, [(.05, .1), (.13, .13), (.172, .2), (.178, .255), (.001, .256)], p, 36, smoothp=False); ring(c, c, .29, .196, .01, gl)
    for x, y, m in ((.22, .28, '#F6C04A'), (.36, .34, '#E8485E'), (.3, .2, '#F6C04A'), (.27, .4, '#E8485E')): lathe(x, y, [(.034, .255), (.036, .266), (.001, .268)], mat(m), 14, smoothp=False)
    tube([(.33, .26, .24), (.41, .2, .34), (.5, .13, .43), (.53, .11, .42)], .009, sv, 8)
    for x, y in ((.5, .42), (.4, .52), (.16, .52), (.54, .28)): lathe(x, y, [(.03, .02), (.045, .06), (.05, .1)], gl, 16); lathe(x, y, [(.03, .03), (.043, .07), (.001, .071)], p, 14, smoothp=False); ring(x, y, .1, .05, .005, gl, n=14)


def cupcakes():
    sv = mat(SILVER, 'metal'); c = .3; lathe(c, c, [(.09, 0), (.1, .015), (.03, .04), (.02, .06), (.02, .6), (.035, .62), (.012, .65)], sv, 20); tube([(c+.03*math.cos(t), c-.03*math.cos(t), .67+.028*math.sin(t)) for t in np.linspace(0, 2*pi, 9)[:-1]], .008, sv, 6, 3, closed=True)
    ic = ['#F5A3B5', '#A9DCC8', '#F8E08A', '#F8EEDC', '#C9B6E8']; k = 0
    for z, r, n in ((.07, .27, 9), (.27, .2, 7), (.45, .125, 4)):
        lathe(c, c, [(r, 0), (r+.015, .02), (r-.005, .014), (.001, .012)], sv, 40, smoothp=False, cz=z)
        for i in range(n):
            a = 2*pi*i/n+z*3; x, y = c+(r-.055)*math.cos(a), c+(r-.055)*math.sin(a); m = mat(ic[k % 5]); k += 1
            if i % 3 == 2: lathe(x, y, [(.04, .015), (.048, .035), (.04, .045)], m, 14, cz=z); lathe(x, y, [(.04, .045), (.042, .055)], mat('#FFF6E4'), 14, cz=z, smoothp=False); lathe(x, y, [(.04, .055), (.048, .068), (.03, .09), (.001, .095)], m, 14, cz=z)
            else: lathe(x, y, [(.03, .014), (.043, .06)], mat('#B5703C'), 16, cz=z, smoothp=False, flute=.05, nf=8); lathe(x, y, [(.05, .055), (.052, .075), (.036, .085), (.038, .1), (.018, .115), (.001, .13)], m, 14, cz=z); ball(x, y, z+.135, .014, mat('#D9384A'), seg=8)


def palm():
    b = mat('#D9A03C', 'metal'); c = .4; random.seed(4)
    lathe(c, c, [(.17, 0), (.18, .03), (.1, .08), (.12, .12), (.25, .3), (.27, .42), (.22, .52), (.27, .57), (.25, .58)], b, 40); lathe(c, c, [(.22, .55), (.001, .56)], mat('#4A3024'), 24, smoothp=False)
    for a in (.79, -.79, 2.36): x, y = c+.27*math.cos(a), c+.27*math.sin(a); ball(x, y, .4, .055, b, seg=14); tube([(x+.03*math.cos(a)+.05*math.cos(t)*-math.sin(a), y+.03*math.sin(a)+.05*math.cos(t)*math.cos(a), .33+.055*math.sin(t)) for t in np.linspace(0, 2*pi, 13)[:-1]], .011, b, 6, 2, closed=True)
    G = [mat('#4C8A48', dark='#23502C'), mat('#6BA653', dark='#2F6634'), mat('#3A7340', dark='#1D4428')]; st = mat('#7C9A4E')
    for i in range(5): a = i*1.26; tube([(c+.05*math.cos(a), c+.05*math.sin(a), .55), (c+.06*math.cos(a), c+.06*math.sin(a), 1.1)], .018, st, 8)
    F = [(i*2.4+.3, .36+.05*(i % 3), 1.35+.08*(i % 10)) for i in range(17)]
    for a, R, top in F:
        ca, sa = math.cos(a), math.sin(a); hh = min(2.12, top+.22)
        P = spline([(c+.03*ca, c+.03*sa, .9), (c+R*.3*ca, c+R*.3*sa, hh-.12), (c+R*.65*ca, c+R*.65*sa, hh), (c+R*.98*ca, c+R*.98*sa, hh-.42)], 9); tube(P, .009, st, 6, 1, smoothp=False); g = G[int(a) % 3]
        for j in range(9, len(P)-1):
            t = np.array(P[j+1])-np.array(P[j]); t /= np.linalg.norm(t); s = np.array([-sa, ca, 0]); L = .24*math.sin(pi*min(1, (j-7)/(len(P)-7)*.8+.18))
            for k in (-1, 1): leaf(P[j], s*k*.8+t*.75+np.array([0, 0, -.3]), L, .022, g, .25)


def statue():
    m = mat('#EDEAE4', dark='#8C8AA0'); c = .35
    lathe(c, c, [(.33, 0), (.34, .06), (.29, .1), (.27, .14), (.26, .5), (.3, .55), (.33, .6), (.33, .65), (.001, .65)], m, 40, smoothp=False); lathe(c, c, [(.268, .18), (.285, .2), (.268, .22)], mat(GOLD, 'metal'), 40, smoothp=False)
    n = 56; 
    def gown(u, v):   # hem swirls, waist is slim
        a = 2*pi*u; r = .06+.215*v**1.7; f = 1+.12*v*math.sin(9*a+3*v)
        return (c+.02-.05*v+r*f*math.cos(a), c-.02+.05*v+r*f*math.sin(a), 1.42-.76*v+.03*v*math.sin(3*a))
    grid(gown, n, 18, m, .01)
    lathe(c+.02, c-.02, [(.058, 1.4), (.06, 1.46), (.085, 1.58), (.078, 1.66), (.032, 1.71), (.028, 1.78)], m, 24, sx=1, sy=.95); hx, hy = c+.03, c-.015
    ball(hx, hy, 1.85, .068, m, sz=1.18); ball(hx-.045, hy-.02, 1.91, .05, m); ball(hx-.02, hy-.01, 1.88, .072, m)
    tube([(c+.0, c+.06, 1.64), (c-.02, c+.17, 1.72), (c+.04, c+.24, 1.9), (c+.09, c+.2, 2.08)], [.03, .026, .021, .016], m); ball(c+.095, c+.195, 2.1, .024, m, sz=1.5, seg=10)
    tube([(c+.04, c-.09, 1.64), (c+.13, c-.17, 1.52), (c+.23, c-.2, 1.46), (c+.31, c-.23, 1.52)], [.03, .026, .021, .015], m); ball(c+.325, c-.235, 1.53, .022, m, seg=10)
    tube([(c+.09, c+.2, 2.06), (c-.06, c+.2, 1.86), (c-.12, c+.08, 1.6), (c+.0, c-.12, 1.36), (c+.2, c-.2, 1.25), (c+.31, c-.22, 1.5)], .026, m, 8, flat=.35)
    tube([(c+.07, c+.09, .7), (c+.13, c+.15, .67)], [.03, .02], m)


def garland():
    random.seed(8); L = [mat('#4E7D3C'), mat('#6B9A4C'), mat('#3A6431')]; r = mat('#E3B04A', 'cloth'); D = 3.2; Z = lambda t: .5-.3*4*t*(1-t)
    S = [(0, D/2), (D/2, D)]
    for a, b in S:
        tube([(.05, a+.05+(b-a-.1)*t, Z(t)) for t in np.linspace(0, 1, 12)], .03, L[2], 8, 2)
        for i in range(110): t = random.random(); y = a+.05+(b-a-.1)*t; leaf((.06, y, Z(t)), (random.uniform(.15, .7), random.uniform(-1, 1), random.uniform(-1, .8)), random.uniform(.1, .15), .038, random.choice(L))
        for i in range(8): t = .1+i*.8/7; rose(.09, a+.05+(b-a-.1)*t, Z(t)+.02*(-1)**i, .075 if i % 2 else .09, ROSES[i % 4], (1, .15*(-1)**i, .25))
    for y in (.1, D/2, D-.1): bow(.06, y, .46, .15, r, 'x')


def chaise():
    # faces +y, head rest at x = 0
    v = mat('#D08C96', 'cloth', dark='#8A4656'); g = mat(GOLD, 'metal'); W, D = 2.0, .9
    for x, y in ((.12, .1), (.12, .8), (1.86, .1), (1.86, .8)): lathe(x, y, [(.028, 0), (.05, .035), (.03, .08), (.055, .16), (.05, .22)], g, 14)
    box(.05, .05, .2, 1.95, .86, .3, g, .035); cushion(.06, .06, .26, 1.96, .87, .52, v, 4.5)
    back = [(.0, .3), (.0, .96), (.06, 1.0), (.2, .98), (.42, .84), (.7, .7), (1.05, .6), (1.45, .55), (1.45, .3)]; prism([p[:2] for p in spline([(x, z, 0) for x, z in back[1:-1]], 4)]+[(1.45, .3), (.0, .3)], 'y', .03, .2, v, .04)
    tube([(x, .12, z+.01) for x, z in back[1:-1]]+[(1.5, .12, .48)], .034, g)
    tube([(.1, .1, .84), (.09, .5, .86), (.1, .84, .84)], .12, v, 18); lathe(.1, .84, [(.125, 0), (.12, .025), (.05, .03), (.03, .05), (.001, .055)], g, 22, axis='y', cz=.84); cushion(.02, .08, .4, .24, .84, .84, v, 5)
    for x in (.35, .6, .85, 1.1): ball(x, .205, .62-.05*(x > .7), .018, g, seg=8)
    tube([(.3, .55, .62), (.42, .52, .6), (.42, .52, .6)], .001, v); 
    with place(.0, 0, 0): lathe(.36, .2, [(.001, 0), (.1, .02), (.115, .12), (.115, .4), (.1, .5), (.001, .52)], mat('#F3E2C6', 'cloth'), 20, axis='y', cz=.6)
    for y in (.2, .72): lathe(.36, y-.015, [(.05, 0), (.05, .03)], g, 14, axis='y', cz=.6, smoothp=False)
    for i in range(13): ball(.2+i*.135, .865, .27, .014, g, seg=8)


def lemonade():
    c = .35; cl = mat('#F8F4EA', 'cloth', dark='#BFB4C4'); sv = mat(SILVER, 'metal'); gl = mat('#E6F3FA', 'glass'); le = mat('#F8DC6A', emit=.2)
    def cloth(u, v): a = 2*pi*u; r = .29+.05*v; return (c+r*(1+.05*v*math.sin(11*a))*math.cos(a), c+r*(1+.05*v*math.sin(11*a))*math.sin(a), .68-.66*v)
    grid(cloth, 90, 8, cl, .008); lathe(c, c, [(.295, .67), (.29, .685), (.001, .69)], cl, 48, smoothp=False)
    tube([(c+.348*(1+.05*math.sin(11*a))*math.cos(a), c+.348*(1+.05*math.sin(11*a))*math.sin(a), .06) for a in np.linspace(0, 2*pi, 91)[:-1]], .009, mat(GOLD, 'metal'), 6, 1, smoothp=False, closed=True)
    lathe(c, c, [(.235, .69), (.25, .71), (.235, .702), (.001, .7)], sv, 40, smoothp=False)
    for x, y in ((.26, .22), (.44, .24), (.24, .4), (.47, .42), (.35, .5)):
        lathe(x, y, [(.03, .705), (.042, .86)], gl, 18, smoothp=False); lathe(x, y, [(.028, .715), (.038, .82), (.001, .821)], le, 16, smoothp=False); ring(x, y, .86, .042, .005, gl, n=14); tube([(x-.01, y, .8), (x+.02, y-.02, .93)], .006, mat('#E58FA0'), 6)
        lathe(x+.035, y+.012, [(.026, -.006), (.026, .006)], mat('#F6D040'), 12, axis='y', cz=.865, smoothp=False)


MODELS = {'ballroom_windows_1': ((.2, 3, 3.4), windows), 'ballroom_banner_1': ((2.8, .15, .8), banner), 'ballroom_portrait_1': ((.15, 1.6, 2), portrait),
          'ballroom_stage_1': ((3.2, 2.6, .5), stage), 'ballroom_band_chairs_1': ((1.2, .8, .9), band_chairs), 'ballroom_harpsichord_1': ((1.4, 1.8, 1), harpsichord),
          'ballroom_candelabras_1': ((.6, .6, 2), candelabra), 'ballroom_cake_1': ((.8, .8, .9), cake), 'ballroom_roses_1': ((1, 1, 1.5), urn_roses),
          'ballroom_double_bass': ((.5, .5, 2), double_bass), 'ballroom_punch_bowl': ((.6, .6, .5), punch_bowl), 'ballroom_cupcakes': ((.6, .6, .7), cupcakes),
          'ballroom_gilt_chair': ((.8, .8, 1.2), gilt_chair), 'ballroom_palm': ((.8, .8, 2.2), palm), 'ballroom_statue': ((.7, .7, 2.3), statue),
          'ballroom_garland': ((.15, 3.2, .6), garland), 'ballroom_chaise': ((2, .9, 1), chaise), 'ballroom_lemonade': ((.7, .7, .95), lemonade)}
for n, size, fn in (('doors', (2.6, .3, 3.4), doors), ('chandelier', (2.2, 2.2, 2.4), chandelier), ('buffet', (1.2, 3.2, 1), buffet), ('guest_chairs', (3.2, .8, 1), guest_chairs)):
    for st in (1, 2, 3): MODELS[f'ballroom_{n}_{st}'] = (size, lambda fn=fn, st=st: fn(st))

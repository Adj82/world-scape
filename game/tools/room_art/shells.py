"""The empty Attic and Ballroom: haunted, and restored in 3 wall colours. Flat surfaces are painted
textures (PIL, numpy) with ink lines; posts, beams, mouldings and the base are real geometry."""
from kit import *
from PIL import ImageDraw, ImageFilter
pi = math.pi
SLAB = .45
K = 170   # texture px per tile
RND = np.random.default_rng(3)


def noise(h, w, s, seed=0):
    r = np.random.default_rng(seed); q = r.normal(size=(max(2, int(h/s)+2), max(2, int(w/s)+2)))
    a = np.asarray(Image.fromarray(q.astype(np.float32)).resize((w, h), Image.BICUBIC)); return a / (a.std()+1e-6)


def rgb(h): h = h.lstrip('#'); return np.array([int(h[i:i+2], 16) for i in (0, 2, 4)], float)


def planks(W, D, cols, haunted, seed=1):
    """Floorboards along x."""
    w, h = int(W*K), int(D*K); a = np.zeros((h, w, 3)); rnd = random.Random(seed); bh = K*.3; n = int(math.ceil(h/bh)); lines = []; holes = []
    for j in range(n):
        y0, y1 = int(j*bh), min(h, int((j+1)*bh)); x = -rnd.uniform(0, 3)*K
        while x < w:
            L = rnd.uniform(1.8, 3.8)*K; x0, x1 = max(0, int(x)), min(w, int(x+L))
            if x1 > x0:
                c = rgb(rnd.choice(cols)) * rnd.uniform(.93, 1.06); g = noise(y1-y0, x1-x0, 1, rnd.randrange(9**6)); g = ndimage.gaussian_filter(g, (1.6, 60)); g /= g.std()+1e-6
                a[y0:y1, x0:x1] = c * (1 + .055*g[..., None]); lines.append((x0, y0, x1, y1))
                if haunted and rnd.random() < .06 and 1.5*K < x0 < w-2.5*K and y1 < h-K: holes.append((x0, y0, min(x1, x0+int(rnd.uniform(.5, 1.0)*K)), y1))
            x += L
    im = Image.fromarray(a.clip(0, 255).astype(np.uint8)); d = ImageDraw.Draw(im); ink = '#1E1A26' if haunted else '#5A2E18'
    for x0, y0, x1, y1 in lines:
        d.line([x0, y0, x1, y0], fill=ink, width=4); d.line([x0, y0, x0, y1], fill=ink, width=4); d.line([x0+4, y0+4, x1-2, y0+4], fill=tuple((rgb(cols[0])*1.13).clip(0, 255).astype(int)), width=2)
        for x in (x0+13, x1-13): d.ellipse([x-3, y0+12, x+3, y0+18], fill=ink); d.ellipse([x-3, y1-16, x+3, y1-10], fill=ink)
        if haunted and rnd.random() < .5: xx = rnd.uniform(x0, x1); yy = rnd.uniform(y0+8, y1-8); d.line([xx, yy, xx+rnd.uniform(30, 120), yy+rnd.uniform(-4, 4)], fill=ink, width=2)
    for x0, y0, x1, y1 in holes:
        d.polygon([(x0+4, y0+4), (x1-10, y0+4), (x1-26, (y0*2+y1)/3), (x1-4, (y0+y1)/2), (x1-22, y1-3), (x0+18, y1-3), (x0+2, (y0+y1)/2)], fill='#0F0B16'); d.line([x0+4, y0+8, x1-14, y0+8], fill='#060409', width=6)
    return np.asarray(im).astype(float)


def parquet(W, D, haunted):
    """Squares of 5 slats turned by turns, light frames between them, a dark border and a star in the middle."""
    w, h = int(W*K), int(D*K); im = Image.new('RGB', (w, h)); a = np.zeros((h, w, 3)); rnd = random.Random(2)
    pal = ['#8B8494', '#7F788A', '#958D9A', '#777084'] if haunted else ['#D9954A', '#CC8438', '#E3A558', '#C27A34']; dk = '#4A4354' if haunted else '#7A3F1E'; ink = (38, 30, 46) if haunted else (110, 58, 26)
    gx = ndimage.gaussian_filter(noise(h, w, 1, 5), (1.4, 45)); gy = ndimage.gaussian_filter(noise(h, w, 1, 6), (45, 1.4)); gx /= gx.std(); gy /= gy.std(); L = []
    q = K; n = 5
    for i in range(int(W)):
        for j in range(int(D)):
            for s in range(n):
                t0, t1 = int(s*q/n), int((s+1)*q/n); hor = (i+j) % 2 == 0
                x0, y0, x1, y1 = (i*q, j*q+t0, (i+1)*q, j*q+t1) if hor else (i*q+t0, j*q, i*q+t1, (j+1)*q)
                c = rgb(rnd.choice(pal))*rnd.uniform(.95, 1.05); a[y0:y1, x0:x1] = c*(1+.045*(gx if hor else gy)[y0:y1, x0:x1, None]); L.append((x0, y0, x1, y1))
    b = int(.62*K); m = np.zeros((h, w), bool); m[:b] = m[-b:] = True; m[:, :b] = m[:, -b:] = True; a[m] = rgb(dk)*(1+.05*gx[m][:, None])
    im = Image.fromarray(a.clip(0, 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    for x0, y0, x1, y1 in L:
        if x0 >= b and y0 >= b and x1 <= w-b and y1 <= h-b: d.rectangle([x0, y0, x1, y1], outline=ink, width=3)
        elif x1 > b and y1 > b and x0 < w-b and y0 < h-b: d.rectangle([max(x0, b), max(y0, b), min(x1, w-b), min(y1, h-b)], outline=ink, width=3)
    lt = '#B0A8B4' if haunted else '#F0C47C'
    for o, wd in ((b, 12), (int(b*.45), 8)): d.rectangle([o, o, w-o, h-o], outline=lt, width=wd); d.rectangle([o-4, o-4, w-o+4, h-o+4], outline=ink, width=3); d.rectangle([o+wd, o+wd, w-o-wd, h-o-wd], outline=ink, width=3)
    k = b*.72
    for t in range(1, int((w-2*b)/k)):   # diamonds along the border
        for x, y in ((b+t*k, b*.72), (b+t*k, h-b*.72), (b*.72, b+t*k), (w-b*.72, b+t*k)): r = b*.16; d.polygon([(x-r, y), (x, y-r), (x+r, y), (x, y+r)], fill=lt, outline=ink)
    cx, cy = w/2, h/2; R = 1.75*K; d.ellipse([cx-R, cy-R, cx+R, cy+R], fill=dk, outline=ink, width=5); d.ellipse([cx-R*.93, cy-R*.93, cx+R*.93, cy+R*.93], fill='#8D8696' if haunted else '#DDA050', outline=ink, width=4)
    for o, r, c in ((pi/8, .84, '#6B6478' if haunted else '#A85A2A'), (0, .9, lt)):
        for i in range(8):
            t = o+i*pi/4; r2 = R*r; f = lambda q, z: (cx+z*math.cos(q), cy+z*math.sin(q)); c2 = tuple((rgb(c)*.82).astype(int)); d.polygon([(cx, cy), f(t-pi/8, r2*.42), f(t, r2)], fill=c, outline=ink); d.polygon([(cx, cy), f(t+pi/8, r2*.42), f(t, r2)], fill=c2, outline=ink)
    a = np.asarray(im).astype(float)
    if haunted:
        n1 = noise(h, w, 260, 9); a *= (1-.10*np.clip(n1, 0, 2))[..., None]; im = Image.fromarray(a.clip(0, 255).astype(np.uint8)); d = ImageDraw.Draw(im)
        for _ in range(70):
            x, y = rnd.uniform(0, w), rnd.uniform(0, h); t = rnd.uniform(0, 2*pi); l = rnd.uniform(30, 150); d.line([x, y, x+l*math.cos(t), y+l*math.sin(t)], fill=(58, 50, 66), width=2)
        for i, j, s in ((3, 7, 1), (8, 3, 3), (7, 9, 2), (4, 3, 0)):   # lifted slats
            hor = (i+j) % 2 == 0; x0, y0 = (i*K, j*K+s*K/5) if hor else (i*K+s*K/5, j*K); d.rectangle([x0, y0, x0+(K if hor else K/5), y0+(K/5 if hor else K)], fill='#120E1A')
        a = np.asarray(im).astype(float)
    return a


def plaster(L, H, col, haunted, seed):
    w, h = int(L*K), int(H*K); c = rgb(col); n = .6*noise(h, w, 150, seed)+.4*noise(h, w, 40, seed+1); f = ndimage.gaussian_filter(noise(h, w, 1, seed+2), (2, 7)); f /= f.std()
    a = c*(1+(.05 if haunted else .02)*n+.012*f)[..., None]
    if haunted:
        st = np.clip(noise(h, w, 230, seed+5)-.9, 0, 1); a = a*(1-.28*st[..., None]); im = Image.fromarray(a.clip(0, 255).astype(np.uint8)); d = ImageDraw.Draw(im); r = random.Random(seed)
        for _ in range(int(L*.7)):   # cracks
            x, y = r.uniform(0, w), r.uniform(0, h*.55); t = r.uniform(.9, 2.2); p = [(x, y)]
            for _ in range(r.randrange(4, 9)): t += r.uniform(-.7, .7); x += 26*math.cos(t); y += 26*abs(math.sin(t)); p.append((x, y))
            d.line(p, fill=(34, 28, 42), width=3); d.line([(q[0]+3, q[1]+1) for q in p], fill=tuple((c*1.2).clip(0, 255).astype(int)), width=2)
        for _ in range(int(L*.4)):   # fallen plaster
            x, y, rr = r.uniform(.1*w, .9*w), r.uniform(.12*h, .8*h), r.uniform(26, 62); p = [(x+rr*r.uniform(.6, 1.3)*math.cos(t), y+rr*r.uniform(.6, 1.3)*math.sin(t)) for t in np.linspace(0, 2*pi, 13)[:-1]]
            d.polygon(p, fill=(96, 84, 88)); d.line(p+[p[0]], fill=(34, 28, 42), width=4)
            for q in range(-2, 3): d.line([x-rr*.5, y+q*11, x+rr*.5, y+q*11], fill=(72, 60, 66), width=3)
        a = np.asarray(im).astype(float)
    return a


def light(a, spots):
    """Pools of light painted onto a surface: (polygon in tiles, colour, strength, blur)."""
    h, w = a.shape[:2]
    for poly, col, s, bl in spots:
        q = 4; m = Image.new('L', (w//q, h//q)); ImageDraw.Draw(m).polygon([(x*K/q, y*K/q) for x, y in poly], fill=255); m = np.asarray(m.filter(ImageFilter.GaussianBlur(bl*K/q)).resize((w, h), Image.BILINEAR)).astype(float)[..., None]/255*s
        a = a*(1-m*.35)+a*(m*.35)*1.0+rgb(col)*m*(a/255*.75+.12)
    return a


def edge_dark(a, top=.0, left=.0, amt=.35, span=1.0):
    h, w = a.shape[:2]; y = np.arange(h)[:, None]/K; x = np.arange(w)[None]/K
    return a*(1-amt*np.exp(-x/span)*left-amt*np.exp(-y/span)*top)[..., None]


def surf(a, corners, e=.1): picture(Image.fromarray(a.clip(0, 255).astype(np.uint8)), corners, e, .75)


def base(W, D, haunted):
    c = '#3A3448' if haunted else '#5E3422'
    for (x0, y0, x1, y1), ax in (((0, D-.12, W, D), 'x'), ((W-.12, 0, W, D), 'y')):
        box(x0, y0, -SLAB, x1, y1, -.07, mat(c, 'wood', ax), .01); box(x0, y0, -.09, x1, y1, -.002, mat('#4A4358' if haunted else '#7A4528', 'wood', ax), .015)


def relight(haunted): lights(2.0, .62, ('#D3DDE6', '#8D86A2'), soft=.3) if haunted else lights(2.35, .62, ('#FFE9CC', '#D6C2C4'), soft=.3)


def attic(st):
    W, D, H = 10, 9, 3.2; ha = st == 0; T = .14
    wall = '#77738C' if ha else ['#F6EEDD', '#F0CDC8', '#BFCEDC'][st-1]; post = '#40394C' if ha else '#7A4526'; pz, px, py = (mat(post, 'wood', a) for a in 'zxy')
    fl = planks(W, D, ['#6E6779', '#655E72', '#787083', '#5E586B'] if ha else ['#D49A52', '#C98C44', '#DDA862', '#C28240'], ha)
    fl = edge_dark(fl, 1, 1, .38, .7); beam = [(2.6, 1.6), (4.6, .9), (7.0, 5.4), (4.4, 6.9)]
    fl = light(fl, [(beam, '#A8E6EC', .45, .16)] if ha else [([(1.5, 2), (6, 1), (8, 5), (4, 7.5)], '#FFD98A', .22, .9), (beam, '#FFE9A8', .2, .22)])
    surf(fl, [(0, 0, 0), (W, 0, 0), (W, D, 0), (0, D, 0)])
    r = light(edge_dark(plaster(W, H, wall, ha, 11), .8, .7, .3, .8), [([(2.4, .3), (4.6, .3), (6.6, 3.2), (4.0, 3.2)], '#A8E6EC' if ha else '#FFE3A0', .25 if ha else .22, .3)])
    l = edge_dark(plaster(D, H, wall, ha, 21), .8, .7, .3, .8)*np.array([.96, .92, .98] if not ha else [.8, .8, .88])
    surf(r, [(T, T, H), (W, T, H), (W, T, 0), (T, T, 0)], .16); surf(l, [(T, T, H), (T, D, H), (T, D, 0), (T, T, 0)], .16)
    for x0, y0, x1, y1, ax in ((0, 0, W, T, px), (0, 0, T, D, py)): box(x0, y0, H-.09, x1, y1, H, ax, .015)
    box(W-.1, 0, 0, W, T+.02, H, pz, .015); box(0, D-.1, 0, T+.02, D, H, pz, .015)
    o = .1
    for x in (2.75, 6.25, 9.0) if 0 else (3.6, 6.2, 9.05): box(x, T, 0, x+.24, T+o, 2.75, pz, .02)
    for y in (2.75, 4.3+1.6, 8.5): box(T, y, 0, T+o, y+.24, 2.75, pz, .02)
    box(T, T, 0, T+.17, T+.17, H-.1, pz, .02)
    box(T, T, 2.72, W, T+o+.04, 2.94, px, .02); box(T, T, 2.72, T+o+.04, D, 2.94, py, .02)
    box(T, T, 0, W, T+.05, .2, px, .01); box(T, T, 0, T+.05, D, .2, py, .01)
    for x in (3.6, 6.2, 9.05):   # short braces from post to beam
        prism([(x+.24, 2.2), (x+.24, 2.36), (x+.62, 2.74), (x+.78, 2.74)], 'y', T, T+.08, px, .01) if x < 9 else None
        ball(x+.12, T+o+.04, 2.83, .035, mat('#2C2836' if ha else '#4A3226', 'metal'), seg=10)
    for y in (2.75, 5.9): prism([(y+.24, 2.2), (y+.24, 2.36), (y+.62, 2.74), (y+.78, 2.74)], 'x', T, T+.08, py, .01); ball(T+o+.04, y+.12, 2.83, .035, mat('#2C2836' if ha else '#4A3226', 'metal'), seg=10)
    base(W, D, ha); relight(ha); return W, D, H


def ballroom(st):
    W, D, H = 12, 12, 5.5; ha = st == 0; T = .16
    col, tr, g = [('#6F6B86', '#8A8598', '#8E867E'), ('#F3E6C8', '#FBF4E4', '#DDA848'), ('#EDBFC0', '#FAE9E2', '#DDA848'), ('#BCD5DC', '#EAF2F4', '#BEC8D2')][st]; gm = mat(g, 'paint' if ha else 'metal'); t = mat(tr)
    fl = edge_dark(parquet(W, D, ha), 1, 1, .4, .9); beam = [(2.2, 1.4), (5.4, .9), (9.0, 7.0), (5.4, 8.4)]
    fl = light(fl, [(beam, '#A8E6EC', .42, .18)] if ha else [([(2, 2), (9, 1.5), (10.5, 8), (4, 10.5)], '#FFD98A', .22, 1.2), (beam, '#FFF0B8', .2, .3)])
    surf(fl, [(0, 0, 0), (W, 0, 0), (W, D, 0), (0, D, 0)])
    z0, z1 = 1.12, 4.85; r = light(edge_dark(plaster(W, H, col, ha, 31), .7, .7, .3, 1.0), [([(3, .4), (5.6, .4), (8.8, 5.5), (5.6, 5.5)], '#A8E6EC' if ha else '#FFE3A0', .22, .4)])
    l = edge_dark(plaster(D, H, col, ha, 41), .7, .7, .3, 1.0)*np.array([.8, .8, .88] if ha else [.96, .92, .98])
    surf(r, [(T, T, H), (W, T, H), (W, T, 0), (T, T, 0)], .16); surf(l, [(T, T, H), (T, D, H), (T, D, 0), (T, T, 0)], .16)
    for sw in (False, True):   # the same mouldings on both walls (swap mirrors them onto the left one)
        with place(swap=sw):
            ax = 'x'; box(0, 0, H-.1, W, T, H, t, .02)
            box(T, T, H-.42, W, T+.07, H-.09, t, .02); box(T, T, H-.24, W, T+.16, H-.1, t, .03); box(T, T, H-.47, W, T+.1, H-.41, gm, .015)
            for i in range(int(W/.24)): box(T+.1+i*.24, T+.05, H-.37, T+.2+i*.24, T+.13, H-.27, t, .012)
            box(T, T, 0, W, T+.09, .26, t, .02); box(T, T, .24, W, T+.11, .3, gm, .012); box(T, T, z0-.06, W, T+.09, z0+.04, t, .02); box(T, T, z0+.03, W, T+.11, z0+.065, gm, .01)
            n = 7; s = (W-T)/n
            for i in range(n):
                a, b = T+i*s+.2, T+(i+1)*s-.2
                def fr(z0, z1, k, m, o): 
                    for q in ((a+o, z0+o, b-o, z0+o+k), (a+o, z1-o-k, b-o, z1-o), (a+o, z0+o, a+o+k, z1-o), (b-o-k, z0+o, b-o, z1-o)): box(q[0], T-.01, q[1], q[2], T+.05, q[3], m, .012)
                fr(z0+.22, H-.66, .055, gm, 0); fr(z0+.22, H-.66, .03, t, .11); fr(.4, z0-.16, .045, gm, 0)
                c = (a+b)/2
                for z, k in ((H-.66, 1), (z0+.22, -1)): lathe(c, T+.0, [(.13, 0), (.12, .05), (.05, .075), (.001, .08)], gm, 18, axis='y', cz=z-.02*k, flute=.14, nf=8)
            box(W-.1, 0, 0, W, T+.02, H, t, .015)
    base(W, D, ha); relight(ha); return W, D, H


SHELLS = {f'{n}_shell_{s}': (fn, i) for n, fn in (('attic', attic), ('ballroom', ballroom)) for i, s in enumerate(('haunted', 'restored_1', 'restored_2', 'restored_3'))}


def rect(W, D, H): return -D*64, -H*78.38, W*64, (W+D)*32+SLAB*78.38

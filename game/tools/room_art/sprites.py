"""Straight-on sprites built with kit.py: the Mischiefs and Hobs (docs/MISCHIEFS.md), the HUD icons, the
mini-game pieces and the three backdrops (docs/prompts/minigame_art.md). Creatures use the units of
MischiefArt's placeholders (1 = the creature's height, feet at 0), so ART_BOX still fits them."""
from kit import *
from PIL import ImageDraw, ImageFilter
pi = math.pi
MINT = '#A8F0E0'


def soft(ob): ob.pass_index += 20000; return ob
def oval(cx, cz, rx, rz, n=28): return [(cx+rx*math.cos(t), cz+rz*math.sin(t)) for t in np.linspace(0, 2*pi, n+1)[:-1]]


def eyes(x, y, z, gap, r, hob, smile=True, closed=False):
    if closed:
        for s in (-1, 1): tube([(x+s*gap-r*1.5, y, z+r*.2), (x+s*gap, y+.01, z-r*.5), (x+s*gap+r*1.5, y, z+r*.2)], r*.38, mat(MINT, emit=.9))
        return
    for s in (-1, 1):
        if hob: ball(x+s*gap, y, z, r*1.15, mat('#2E1E18'), sy=.6, sz=1.25, seg=16); ball(x+s*gap-r*.35, y+r*.62, z+r*.5, r*.36, mat('#FFE3A0', emit=1), seg=8)
        else: ball(x+s*gap, y, z, r*1.2, mat(MINT, emit=1.0), sy=.6, seg=16)
    if hob and smile: tube([(x-r*1.1, y+.012, z-r*2.1), (x, y+.02, z-r*2.75), (x+r*1.1, y+.012, z-r*2.1)], r*.26, mat('#4A2A22'), 8)
    if not hob and smile: tube([(x-r*.9, y+.012, z-r*2.4), (x+r*.2, y+.02, z-r*2.6), (x+r*1.2, y+.012, z-r*2.0)], r*.22, mat('#2A2236'), 8)


def fluff(x, z, r, m, y=0, n=46, k=.3, seed=1, sz=1):
    rnd = random.Random(seed); soft(ball(x, y, z, r, m, sz=sz))
    for i in range(n):
        q = 1-2*(i+.5)/n; a = i*2.4; s = math.sqrt(1-q*q); d = r*rnd.uniform(.8, .9); soft(ball(x+d*s*math.cos(a), y+d*s*math.sin(a), z+d*q*sz, r*k*rnd.uniform(.85, 1.15), m, seg=10))


def dustling(hob):
    m = mat('#FBF3E2' if hob else '#A99FB8', 'cloth', dark='#C9A98A' if hob else '#5E5476')
    for x, z, r, s in ((0, .4, .33, 1), (-.31, .34, .21, 2), (.31, .34, .21, 3), (-.15, .6, .2, 4), (.16, .62, .19, 5)): fluff(x, z, r, m, 0 if r > .3 else -.04, 40, .32, s, .92)
    e = mat('#F0E2CC' if hob else '#94889F', 'cloth')
    for s in (-1, 1):
        if hob: soft(tube([(s*.26, -.05, .68), (s*.36, -.05, .84), (s*.43, -.05, .97)], [.06, .1, .035], e))
        else: soft(tube([(s*.24, -.05, .72), (s*.4, -.03, .8), (s*.52, 0, .68), (s*.54, .02, .52)], [.05, .08, .09, .04], e))
    eyes(0, .36, .46, .13, .046, hob)
    if hob:
        tube([(.34, .2, .3), (.62, .2, .72)], .022, mat('#8A5A34', 'wood', 'z')); g = mat('#F0BC50', 'cloth', dark='#A86E20')
        for i in range(14): a = -.9+i*.13; tube([(.6, .2, .7), (.64+.08*math.cos(a), .2+.05*math.sin(i*2.1), .8+.04*math.sin(a)), (.68+.12*math.cos(a+.6), .2+.07*math.sin(i*2.1), .92+.1*math.sin(a+.6))], [.02, .032, .014], g, 8)
    else:
        for i in range(3): fluff(-.6-i*.22, .13+i*.05, .085*(1-i*.25), m, 0, 14, .4, i)


def crumblin(hob):
    c = '#E3A657' if hob else '#86592F'; m = mat(c, 'paint', dark='#A8642A' if hob else '#4A2C18', scale=3); t = mat('#C67A34' if hob else '#5E3A20', scale=3); rnd = random.Random(2)
    for x in (-.32, -.12, .12, .32): lathe(x, .1 if abs(x) > .2 else -.05, [(.055, 0), (.065, .03), (.06, .2)], t, 14)
    box(-.44, -.3, .18, .44, .3, .84, m, .1, seg=4); box(-.46, -.32, .72, .46, .32, .87, t, .07, seg=3)
    for i in range(26):
        x, z = rnd.uniform(-.38, .38), rnd.uniform(.24, .7)
        if abs(x) > .25 or not .38 < z < .7: ball(x, .3, z, rnd.uniform(.014, .034), t if i % 3 else mat('#FFE0A8' if hob else '#B5834E'), sy=.35, seg=8)
    for s in (-1, 1): ball(s*.27, .29, .46, .085, mat('#F08C74' if hob else '#A85E4A'), sy=.35, sz=.8)
    eyes(0, .31, .6, .15, .052, hob)
    if hob:
        w = mat('#FDF8EE', 'cloth', dark='#CDBBA8'); lathe(-.0, 0, [(.31, .86), (.32, .9), (.31, .97)], w, 36, sy=.8, smoothp=False)
        for x, z, r in ((-.16, 1.03, .17), (.05, 1.08, .19), (.24, 1.02, .16), (.36, .96, .11)): ball(x, .02, z, r, w, sz=.75)
        ball(.02, .33, .49, .04, w, sy=.4); ball(.55, .15, .3, .1, mat('#D22E3C')); ball(.52, .24, .34, .022, mat('#FFFFFF', emit=.5), seg=8); tube([(.55, .15, .39), (.57, .15, .5), (.64, .15, .57)], .014, mat('#5A7A3A')); leaf((.6, .15, .54), (1, .1, -.2), .13, .04, mat('#6B9A4C'), up=(0, 1, 0))
    else: mesh([(x, y, z) for y, s in ((-.16, .85), (.16, 1)) for x, z in [(p[0]*s, 1.14+(p[1]-1.14)*s) for p in ((-.2, 1.32), (.16, 1.36), (.3, 1.12), (.04, .92), (-.26, 1.04))]], [(0, 1, 2, 3, 4), (5, 6, 7, 8, 9)]+[(i, (i+1) % 5, 5+(i+1) % 5, 5+i) for i in range(5)], mat('#D9A05A', dark='#9A6230', scale=4), bevel=.05, seg=3)


def inkmite(hob):
    m = mat('#9A5F38' if hob else '#2C3A7C', dark='#6B3A20' if hob else '#161C48'); m.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = .12
    lathe(0, 0, [(.001, .0), (.16, .02), (.28, .13), (.33, .3), (.3, .47), (.2, .64), (.1, .8), (.03, .94), (.002, 1.0)], m, 40)
    ball(-.14, .28, .54, .055, mat('#FFFFFF', emit=.6), sy=.35, sz=1.8, seg=12); ball(-.2, .24, .39, .024, mat('#FFFFFF', emit=.6), sy=.4, seg=8)
    prism([(.2, .16), (.34, .1), (.45, .02), (.31, .02), (.18, .05)], 'y', -.04, .04, mat('#C9A24A' if hob else '#4A5490', 'metal'), .015); tube([(.27, .045, .09), (.42, .045, .03)], .006, mat('#2A1E1C'), 6)
    eyes(0, .3, .35, .12, .046, hob)
    if hob:
        g = mat('#E3B04A', 'metal')
        for s in (-1, 1): tube([(x, .36, z) for x, z in oval(s*.12, .35, .092, .092, 20)], .013, g, 8, 2, closed=True)
        tube([(-.03, .36, .36), (0, .37, .375), (.03, .36, .36)], .011, g, 8); r = mat('#D2323E', 'cloth')
        lathe(0, 0, [(.27, .1), (.325, .13), (.33, .18), (.3, .2)], r, 40); prism([(.12, .16), (.22, .15), (.27, -.06), (.2, -.02), (.13, -.08)], 'y', .29, .33, r, .012)


def hushling(hob):
    m = mat('#DB93B0' if hob else '#7A5580', 'cloth', dark='#A85A7C' if hob else '#4A2E52'); s = mat('#EFC250' if hob else '#94804A', 'metal', dark='#9A6418' if hob else '#4E4224')
    tube([(-.56, 0, .06), (-.3, 0, .1), (.1, 0, .13), (.4, .02, .15), (.52, .03, .28)], [.03, .1, .13, .13, .12], m, 18); ball(.54, .04, .32, .17, m)
    for q in (-1, 1): tube([(.54+q*.06, .02, .46), (.56+q*.1, .02, .58)], .018, m, 8); ball(.56+q*.1, .02, .59, .032, m, seg=10)
    P = [(-.08+.27*(1-i/30)*math.cos(i*.5+2.2), .0+.012*i*.6, .5+.26*(1-i/30)*math.sin(i*.5+2.2)) for i in range(27)]
    tube([(-.5, -.02, .86), (-.42, -.02, .76)]+P, [.13, .125]+[.125*(1-i/40) for i in range(27)], s, 18, 3); ball(-.08, .12, .5, .07, s)
    d = np.array([-.66, .25, .72]); d /= np.linalg.norm(d); o = np.array([-.42, .0, .74])
    a = np.cross(d, [0, 1, 0]); a /= np.linalg.norm(a); b = np.cross(d, a)
    def bell(u, v): r = .07+.13*v**2.2; return tuple(o+d*(.2*v)+r*(math.cos(2*pi*u)*a+math.sin(2*pi*u)*b))
    grid(bell, 28, 9, s, .015); tube([bell(t, 1) for t in np.linspace(0, 1, 25)[:-1]], .018, s, 8, 2, closed=True); soft(ball(*(o+d*.09), .1, mat('#5A3E18' if hob else '#2E2818')))
    eyes(.57, .2, .34, .07, .034, hob, closed=not hob)
    if hob: g = mat('#F8CC62', 'metal'); ball(-.66, .1, 1.14, .065, g, sz=.8); tube([(-.61, .1, 1.15), (-.61, .1, 1.37)], .014, g, 8, smoothp=False); tube([(-.61, .1, 1.37), (-.54, .1, 1.31), (-.52, .1, 1.24)], .017, g, 8)
    else:
        for x, z in ((-.24, .66), (.1, .42)): ball(x, .14, z, .035, mat('#5E5230'), sy=.4, seg=8)


def button(x, z, r, col, holes, y=0):
    m = mat(col); d = mat(col, dark='#3A2A30')
    lathe(x, y-.06, [(.001, 0), (r*.93, 0), (r, .025), (r, .07), (r*.93, .1), (r*.8, .1), (r*.76, .075), (.001, .075)], m, 40, axis='y', cz=z, smoothp=False)
    for i in range(holes): a = 2*pi*i/holes+pi/4; lathe(x+r*.3*math.cos(a), y+.01, [(.026, 0), (.026, .01), (.001, .011)], mat('#3A2430'), 12, axis='y', cz=z+r*.3*math.sin(a), smoothp=False)


def button_imp(hob):
    c = ['#E04A48', '#3F9FD6', '#F7C84A'] if hob else ['#C49498', '#98AEC4', '#D2C9A0']; yarn = mat('#EE8A9C' if hob else '#9C8CA2', 'cloth')
    button(0, .2, .2, c[0], 4, -.05); button(0, .52, .172, c[1], 2, 0); button(0, .8, .155, c[2], 0, .05)
    for P in ([(-.15, 0, .53), (-.28, .03, .6), (-.38, .03, .55), (-.36, .03, .41)], [(.15, 0, .53), (.27, .03, .5), (.36, .03, .6), (.4, .05, .77)]): tube(P, .026, yarn, 10); ball(*P[-1], .04, yarn, seg=12)
    eyes(0, .12, .81, .068, .036, hob)
    if hob:
        s = mat('#CDD3DE', 'metal'); lathe(0, .02, [(.15, .91), (.155, .93), (.135, .95), (.11, 1.08), (.07, 1.13), (.001, 1.14)], s, 32)
        for i in range(3):
            for j in range(9): a = j*pi/8; ball(.128*math.cos(a)*(1-.07*i), .02+.128*math.sin(a)*(1-.07*i), .98+i*.04, .011, mat('#8E96A6'), seg=6)
        tube([(.38, .08, .62), (.41, .08, .95), (.45, .08, 1.26)], [.014, .013, .002], s, 8); 
    else:
        l, w = mat('#B9A0CC', 'cloth'), mat('#EDE4F2', 'cloth')
        for i in range(4): lathe(0, .02, [(.145-.006*i, .9+i*.035), (.152-.006*i, .918+i*.035), (.145-.006*i, .935+i*.035)], w if i % 2 else l, 36, flute=.03, nf=18)
        tube([(0, .02, 1.02), (.06, .03, 1.09), (.14, .04, 1.05)], [.11, .07, .04], l); ball(.16, .05, 1.03, .045, w)


def thistlewick(hob):
    m = mat('#F6C648' if hob else '#A28FC4', 'cloth', dark='#C07E1E' if hob else '#5E4C86'); t = mat('#FFE08A' if hob else '#C4B4DE', 'cloth'); l = mat('#6FA04C' if hob else '#7E9078', dark='#3A6430' if hob else '#4A5A4A')
    for s in (-1, 1): tube([(s*.06, 0, .58), (s*.085, .01, .3), (s*.12, 0, .02)], .02, l, 10); ball(s*.085, .01, .3, .028, l, seg=10); leaf((s*.09, .0, .015), (s*1, .5, 0), .17, .055, l, .1)
    rnd = random.Random(3)
    for i in range(150):
        q = 1-2*(i+.5)/150; a = i*2.4; s = math.sqrt(1-q*q); d = np.array([s*math.cos(a), s*math.sin(a), q]); c = np.array([0, 0, .78])
        if d[1] > .72 and abs(d[2]) < .5: continue
        if d[2] < -.75: continue
        L = rnd.uniform(.22, .27); soft(tube([tuple(c+d*.12), tuple(c+d*.2+[0, 0, .01]), tuple(c+d*L)], [.03, .026, .006], t if i % 3 == 0 else m, 6))
    soft(ball(0, .02, .78, .185, m))
    if hob:
        for z in (.635, .945): soft(tube([(.178*math.cos(a)*math.cos(math.asin((z-.78)/.19)), .02+.19*math.sin(a)*math.cos(math.asin((z-.78)/.19)), z) for a in np.linspace(0, pi, 11)], .018, mat('#7A4E24', 'cloth')))
        for s in (-1, 1): ball(s*.25, -.1, .98, .14, mat('#EAF6FF', 'glass'), sx=.95, sy=.15, sz=.7)
    for i in range(7): a = i*2*pi/7+.2; leaf((.03*math.cos(a), .03*math.sin(a), .52), (math.cos(a), math.sin(a), .75), .2, .055, l, -.2)
    eyes(0, .2, .79, .07, .037, hob)


def mothkin(hob):
    c = '#B4F3E0' if hob else '#9A95A2'; m = mat(c, 'cloth', dark='#6FC4B0' if hob else '#5C5866'); e = mat('#F2FFF4' if hob else '#6E6A78', 'cloth'); b = mat('#F4FFF8' if hob else '#BDB8C2', 'cloth')
    W = [(.03, .52), (.16, .69), (.34, .76), (.5, .7), (.51, .57), (.4, .44), (.2, .4), (.04, .42)]; L = [(.03, .42), (.2, .41), (.33, .35), (.36, .24), (.27, .17), (.15, .2), (.05, .32)]
    for s in (-1, 1):
        for k, (P, y) in enumerate(((L, -.05), (W, -.02))):
            Q = [(p[0]*s, p[1]) for p in spline([(x, z, 0) for x, z in P+[P[0]]], 5)][:-1]; prism(Q, 'y', y-.012, y+.012, m, .006); n = len(Q)
            tube([(x, y+.01, z) for x, z in Q[2:-3]], .012, e, 6, 1, smoothp=False)
            cx, cz = np.mean(Q, 0); 
            for p in Q[4:-6:5]: tube([(s*.04, y+.014, .46-.06*(1-k)), ((s*.04+p[0])/2, y+.016, (.46+p[1])/2+.01), (p[0]*.93+cx*.07, y+.014, p[1]*.93+cz*.07)], .005, e, 5)
            if hob: lathe(cx*1.2, y+.01, [(.045*(1+.4*k), 0), (.03, .01), (.001, .012)], mat('#F7E08A', emit=.2), 20, axis='y', cz=cz+.02*k); lathe(cx*1.2, y+.022, [(.018, 0), (.001, .003)], mat('#4A7A70'), 12, axis='y', cz=cz+.02*k, smoothp=False)
        if not hob:
            for x, z, r in ((.26, .55, .035), (.4, .62, .028), (.17, .28, .028), (.34, .49, .022), (.28, .27, .02), (.46, .55, .018)): lathe(s*x, .0, [(r, 0), (r, .012), (.001, .013)], mat('#2A2634'), 14, axis='y', cz=z, smoothp=False)
        P = [(s*.03, .03, .6), (s*.07, .03, .72), (s*.15, .03, .8)]; tube(P, .008, b, 6)
        for i in range(9):
            t = .25+i*.09; x, z = s*(.03+.12*t**1.2), .6+.2*t; d = .042*(1-abs(t-.6))
            for q in (-1, 1): tube([(x, .03, z), (x+q*d*.8, .03, z+d*.7)], .0055, b, 5, smoothp=False)
    for i, (z, r) in enumerate(((.27, .06), (.36, .082), (.45, .092))): fluff(0, z, r, b, .02, 24, .35, i)
    fluff(0, .55, .082, b, .04, 26, .3, 9); eyes(0, .125, .555, .038, .022, hob)


def shadow(hob):
    if hob:
        r = mat('#C06A28', 'wood'); g = mat('#8A4A24', 'wood')
        for x, z, a, h in ((-.18, .42, .185, .32), (.18, .46, .16, .34)):
            p = mat('#F7A650' if x < 0 else '#F2B45A', 'cloth', dark='#E0762A', emit=.42); wide = .035 if x < 0 else 0
            lathe(x, 0, [(.07, z-h+.02), (a*.75+wide, z-h+.08), (a+wide*.6, z-.08), (a, z+.06), (a*.75, z+h-.09), (.06, z+h-.02)], p, 40, flute=.012, nf=20)
            for q in np.linspace(-.24, .24, 6): R = (a+wide*.5)*math.sqrt(max(.1, 1-(q/h)**2*.95)); ring(x, 0, z+q, R+.004, .007, r)
            for zz in (z-h+.01, z+h-.03): lathe(x, 0, [(.075, 0), (.08, .015), (.075, .03)], g, 24, cz=zz)
            hz = z+h+.1; ball(x, .02, hz, .1, p); ring(x, .02, hz+.045, .09, .005, r); ring(x, .02, hz-.045, .09, .005, r); lathe(x, .02, [(.03, 0), (.02, .03)], g, 12, cz=hz+.09); eyes(x, .115, hz+.005, .036, .021, True)
        tube([(-.05, .1, .62), (0, .14, .57), (.06, .1, .63)], .02, g, 8)
        for x in (-.18, .18): tube([(x, 0, .1), (x, 0, .03)], .012, g, 6); ball(x, 0, .1, .025, mat('#D2323E'), seg=8)
        return
    m = mat('#3A3170', 'cloth', dark='#221B4A')
    def lay(P, y0=0, y1=.05): prism(P, 'y', y0, y1, m, .02)
    G = [(p[0], p[1]) for p in spline([(-.24, .7, 0), (-.23, .6, 0), (-.27, .42, 0), (-.38, .14, 0), (-.46, .02, 0)], 4)]+[(-.34, .0), (-.25, .03), (-.15, .0), (-.05, .03), (.04, .02)]+[(p[0], p[1]) for p in spline([(.04, .02, 0), (-.05, .24, 0), (-.12, .46, 0), (-.13, .6, 0), (-.11, .72, 0)], 4)][1:]+[(-.17, .75)]
    lay(G); lay([(.08, .8), (.28, .8), (.3, .6), (.27, .42), (.33, .2), (.26, .24), (.2, .34), (.1, .32), (.08, .5)], -.02, .06)
    tube([(.13, .02, .36), (.12, .02, .16), (.1, .02, .02)], [.04, .032, .03], m); tube([(.23, .02, .36), (.26, .02, .16), (.29, .02, .02)], [.04, .032, .03], m); ball(.075, .04, .02, .035, m, sx=1.5); ball(.32, .04, .02, .035, m, sx=1.5)
    tube([(-.12, .05, .68), (-.02, .08, .63), (.1, .06, .72)], .024, m); tube([(-.22, .03, .68), (-.3, .05, .76), (-.24, .05, .86), (.06, .0, .78)] if 0 else [(.26, .03, .74), (.36, .05, .64), (.32, .05, .54)], .026, m); tube([(-.22, .03, .68), (-.34, .05, .62), (-.38, .05, .74)], .02, m)
    for x, z in ((-.18, .85), (.18, .91)): ball(x, .02, z, .09, m); tube([(x, .02, z-.06), (x, .02, z-.14)], .032, m)
    ball(-.22, -.02, .94, .055, m); lathe(.18, .02, [(.1, .955), (.1, .965)], m, 24, smoothp=False); lathe(.18, .02, [(.062, .96), (.068, 1.0)], m, 24, smoothp=False)
    for x, z in ((-.18, .86), (.18, .92)): eyes(x, .11, z, .034, .02, False, False)


def star():
    P = [(math.sin(i*pi/5)*(1 if i % 2 == 0 else .53), math.cos(i*pi/5)*(1 if i % 2 == 0 else .53)) for i in range(10)]; S = spline([(x, z, 0) for x, z in P+[P[0]]], 6)[:-1]; S = [(p[0], p[1]) for p in S]
    g = mat('#FFC94E', 'metal', dark='#F0A834', emit=.22); n = len(S); lv = [(1.0, -.12), (1.03, 0), (.97, .1), (.8, .17), (.45, .25), (.01, .28)]
    mesh([(x*s, y, z*s) for s, y in lv for x, z in S], [(j*n+i, j*n+(i+1) % n, (j+1)*n+(i+1) % n, (j+1)*n+i) for j in range(len(lv)-1) for i in range(n)]+[tuple(range(n))], g)
    tube([(x*.99, .06, z*.99) for x, z in S], .045, mat('#D9952E', 'metal'), 10, 1, smoothp=False, closed=True)
    ball(-.27, .22, .34, .085, mat('#FFFBE6', emit=.8), sy=.25, sz=.55); ball(-.4, .18, .22, .035, mat('#FFFBE6', emit=.8), sy=.25)


def coin():
    g = mat('#F2BE52', 'metal', dark='#D9962E'); d = mat('#D08E2E', 'metal'); lathe(0, -.1, [(.001, 0), (.97, 0), (1.0, .04), (1.0, .14), (.96, .19), (.84, .19), (.8, .13), (.001, .13)], g, 72, axis='y', smoothp=False)
    ring_ = oval(0, 0, .72, .72, 48); tube([(x, .035, z) for x, z in ring_], .022, d, 8, 1, closed=True)
    for i in range(28): a = i*2*pi/28; ball(.9*math.cos(a), .095, .9*math.sin(a), .026, d, seg=8)
    G = [(-.33, -.34), (-.33, .1)]+[(.33*math.cos(t), .12+.33*math.sin(t)) for t in np.linspace(pi, 0, 15)]+[(.33, -.34), (.22, -.44), (.11, -.34), (0, -.44), (-.11, -.34), (-.22, -.44)]; prism(G, 'y', .03, .12, mat('#E3A53C', 'metal'), .04)
    for s in (-1, 1): ball(s*.12, .12, .12, .055, mat('#8A5418'), sy=.4, sz=1.35)
    tube([(-.07, .125, -.04), (0, .13, -.085), (.07, .125, -.04)], .016, mat('#8A5418'), 8)
    tube([(.9*math.cos(t), .11, .9*math.sin(t)) for t in np.linspace(1.9, 2.9, 9)], [.01, .035, .035, .01], mat('#FFF6D0', emit=.7), 8)


def bottle(x, z0, h, r, col, fill, cork=True, y=0):
    gl = mat('#DCEBFA', 'glass'); L = mat(col, emit=.35); lathe(x, y, [(r*.9, .0), (r, .04*h), (r, .62*h), (r*.8, .72*h), (r*.42, .78*h), (r*.4, .9*h), (r*.52, .915*h), (r*.52, .95*h)], gl, 36, cz=z0)
    lathe(x, y, [(r*.82, .03*h), (r*.9, .07*h), (r*.9, fill*h), (.001, fill*h+.002)], L, 32, cz=z0, smoothp=False); tube([(x+r*.9*math.cos(t), y+r*.9*math.sin(t), z0+fill*h) for t in np.linspace(0, pi, 12)], r*.05, mat(col, dark='#FFFFFF', emit=.6), 6)
    if cork: lathe(x, y, [(r*.36, .88*h), (r*.42, 1.0*h), (r*.38, 1.01*h), (.001, 1.01*h)], mat('#B98350', scale=6), 20, cz=z0, smoothp=False)
    tube([(x-r*.62, y+r*.82, z0+h*.12), (x-r*.62, y+r*.82, z0+h*.56)], r*.07, mat('#FFFFFF', emit=.7), 8, smoothp=False)
    for i in range(4): ball(x+r*(-.2+.22*(i % 3)), y+r*.86, z0+h*(.12+.09*i), r*.07, mat('#FFFFFF', emit=.4), seg=8)


def potion_icon():
    for x, z, h, c, f, y in ((-.62, 0, 1.5, '#E8404E', .42, -.05), (.62, 0, 1.55, '#6FC24A', .55, -.05), (0, -.06, 1.78, '#3F86E8', .5, .2)): bottle(x, z, h, .32, c, f, y=y)


def tiles(cols, y=0):
    w = mat('#4A3042', 'wood', 'x'); box(-1, -.12, -1, 1, .04, 1, w, .06); 
    for q in ((-1, .9, 1, 1), (-1, -1, 1, -.9), (-1, -1, -.9, 1), (.9, -1, 1, 1)): box(q[0], .0, q[1], q[2], .13, q[3], w, .04)
    for i in range(9): x, z = -.87+(i % 3)*.585, .29-(i//3)*.585; box(x+.012, .0, z+.012, x+.572, .09, z+.572, mat(cols[i], emit=.08), .05, seg=3)


def ghost(x, z, s, y=.2):
    m = mat('#F6FCFA', dark='#A9D9D0', emit=.12); G = lambda u, v: (x+s*(.34+.05*v**3)*math.sin(min(1, v*2.2)*pi/2)*math.cos(2*pi*u)*(1), y+s*.28*math.sin(min(1, v*2.2)*pi/2)*math.sin(2*pi*u), z+s*(.45-(.95*v**1.35)+(.07*math.sin(2*pi*u*7) if v > .9 else 0)))
    grid(G, 60, 22, m)
    for q in (-1, 1): ball(x+q*s*.12, y+s*.27, z+s*.1, s*.05, mat('#3A2450'), sy=.4, sz=1.5); ball(x+q*s*.22, y+s*.24, z-s*.03, s*.045, mat('#F2A9B8'), sy=.3, sz=.7)
    tube([(x-s*.05, y+s*.3, z-s*.03), (x, y+s*.305, z-s*.065), (x+s*.05, y+s*.3, z-s*.03)], s*.014, mat('#3A2450'), 6)


def seance_icon(): tiles(['#F2B98C', '#8FBCEE', '#A6DDB0', '#C9B6F2', '#F2B98C', '#8FBCEE', '#A6DDB0', '#C9B6F2', '#F2B98C']); ghost(0, .02, .95)


def vines_icon():
    G, D = '#F0BC58', '#4A3444'; tiles([G, G, D, G, D, D, D, D, D]); g = mat('#62AC48', dark='#2F6A30'); lf = mat('#8CCB5E')
    P = [(-.7, .2, -.58), (-.2, .2, -.6), (-.02, .2, -.42), (-.02, .2, -.05), (.1, .2, .06), (.42, .2, .06)] if 0 else [(-.72, .2, -.56), (-.3, .2, -.6), (-.03, .22, -.42), (-.06, .22, -.1), (.14, .22, .04), (.5, .2, .02)]
    tube(P, [.085, .1, .1, .1, .1, .095], g, 16); ball(*P[0], .09, g)
    prism([(.44, .24), (.92, .02), (.44, -.2), (.54, .02)], 'y', .13, .27, lf, .04)
    for p, d in (((-.45, .26, -.52), (-.3, .3, 1)), ((-.2, .26, -.64), (.7, .3, -.7)), ((.03, .28, -.3), (1, .3, .2)), ((-.1, .28, -.15), (-1, .3, .5)), ((.2, .28, .1), (-.1, .3, 1))): leaf(p, d, .3, .1, lf, .1, up=(0, 1, 0))


def candle_piece():
    b = mat('#D9A441', 'metal'); w = mat('#F4E6C6', dark='#D9BE94', emit=.06)
    lathe(0, 0, [(.2, 0), (.42, .02), (.5, .1), (.46, .12), (.3, .1), (.27, .2), (.27, .26)], b, 40); lathe(0, 0, [(.21, .12), (.215, 1.2), (.21, 1.76), (.19, 1.82), (.12, 1.79), (.001, 1.78)], w, 32, smoothp=False)
    tube([(.42, .1, .1), (.62, .1, .16), (.62, .1, .3), (.44, .1, .28)], .035, b)
    for x, z0, r in ((-.1, 1.45, .045), (.08, 1.25, .05), (.16, 1.55, .035)): y = math.sqrt(.2*.2-x*x)+.005 if abs(x) < .2 else 0; tube([(x, y*.9, 1.8), (x, y+.01, 1.7), (x, y+.012, z0)], [r*.7, r*.8, r*1.1], w); ball(x, y+.012, z0, r*1.15, w, seg=12)
    tube([(0, 0, 1.76), (.01, 0, 1.9), (.03, 0, 1.97)], .02, mat('#3A2A28'), 8)


def table_piece():
    # seen from above: the cloth lies in the x-z plane, facing the viewer
    v = mat('#5A2F74', 'cloth', dark='#41215A', scale=.3); g = mat('#DDA848', 'metal'); R = 2.0; K = .94
    def cloth(u, q): a = 2*pi*u; r = R*q; w = .035*math.sin(17*a+math.sin(3*a))*max(0, q-.72)/.28; return (r*math.cos(a), .35-1.0*max(0, q-.8)**2*4+w, r*K*math.sin(a))
    grid(cloth, 220, 26, v)
    for i in range(150): a = 2*pi*i/150; c, s = math.cos(a), math.sin(a); tube([(R*c*.99, .2, R*K*s*.99), (R*c*1.03, .16, R*K*s*1.03), (R*c*1.065, .1, R*K*s*1.065)], [.014, .022, .014], g, 6)
    P = lambda r, y=.27: [(r*math.cos(a), y, r*K*math.sin(a)) for a in np.linspace(0, 2*pi, 121)[:-1]]
    tube(P(R*.995, .2), .03, g, 8, 1, closed=True); tube(P(R*.86, .355), .016, g, 8, 1, closed=True); tube(P(R*.8, .355), .01, g, 8, 1, closed=True)
    for i in range(36):
        a = 2*pi*i/36; x, z = R*.83*math.cos(a), R*K*.83*math.sin(a)
        if i % 3 == 0: prism([(x+.05*(1 if k % 2 == 0 else .42)*math.sin(k*pi/4), z+.05*(1 if k % 2 == 0 else .42)*math.cos(k*pi/4)) for k in range(8)], 'y', .34, .365, g, .004)
        else: ball(x, .355, z, .016, g, seg=8)


# ---------------------------------------------------------------- backdrops: 1 unit = 100 px, z up from the bottom of a 1920x1080 picture
def Z(py): return (1080-py)/100


def stones(z0, z1, bh, cols, rnd, w=(1.5, 2.3), skip=None):
    M = [mat(c, dark=dk, scale=1.4) for c, dk in cols]; mortar = mat('#17121F'); box(-.5, -.5, z0-.5, 19.7, -.12, z1, mortar, .01); r = 0; z = z1
    while z > z0-.2:
        x = -rnd.uniform(0, 1.2)-(.6 if r % 2 else 0)
        while x < 19.4:
            ww = rnd.uniform(*w); d = rnd.uniform(-.03, .05)
            if not (skip and skip(x, x+ww, z-bh, z)): box(x+.025, -.3, z-bh+.025, x+ww-.025, d, z-.025, rnd.choice(M), .06, seg=3)
            x += ww
        z -= bh; r += 1


def arch(x0, x1, z0, z1, k=20): r = (x1-x0)/2; return [(x0, z0), (x1, z0)]+[((x0+x1)/2+r*math.cos(t), z1-r+r*math.sin(t)) for t in np.linspace(0, pi, k)]


def lab_bg():
    rnd = random.Random(11); stones(0, 10.9, .84, [('#5A5074', '#352C4C'), ('#544A6C', '#30284A'), ('#625A7C', '#3A3252'), ('#4E4666', '#2C2542')], rnd)
    s = mat('#6E6488', dark='#3E3658'); sky = Image.new('RGB', (500, 840)); a = np.linspace(0, 1, 840)[:, None, None]; sky = Image.fromarray(((np.array([22, 34, 78])*(1-a)+np.array([58, 88, 142])*a)*np.ones((840, 500, 1))).astype(np.uint8)); d = ImageDraw.Draw(sky)
    for q in range(8, 0, -1): d.ellipse([330-76-q*11, 240-76-q*11, 330+76+q*11, 240+76+q*11], fill=tuple(int(v) for v in np.array([44, 66, 116])+(8-q)*np.array([7, 7, 4])))
    d.ellipse([254, 164, 406, 316], fill='#F2F1D8'); d.ellipse([285, 200, 318, 230], fill='#DCDDC2'); d.ellipse([340, 250, 366, 274], fill='#DCDDC2'); d.ellipse([350, 195, 368, 211], fill='#E2E2C8')
    for x, y in ((80, 330), (150, 520), (90, 640), (360, 480), (430, 600), (300, 400), (200, 260), (60, 480)): d.ellipse([x-4, y-4, x+4, y+4], fill='#F4F0D0')
    for x, y, r in ((40, 830, 90), (170, 850, 110), (320, 840, 100), (460, 860, 120)): d.ellipse([x-r, y-r*.8, x+r, y+r*.8], fill='#14203E')
    x0, x1, z0, z1 = .7, 3.2, Z(600), Z(180); sky = sky.convert('RGBA'); al = Image.new('L', sky.size); q = ImageDraw.Draw(al); q.ellipse([0, 0, 500, 500], fill=255); q.rectangle([0, 250, 500, 840], fill=255); sky.putalpha(al)
    prism(arch(x0-.22, x1+.22, z0, z1+.22), 'y', -.1, .12, mat('#2A2238')); picture(sky, [(x0, .13, z1), (x1, .13, z1), (x1, .13, z0), (x0, .13, z0)], .75, alpha=True)
    rr = (x1-x0)/2; cx, cz = (x0+x1)/2, z1-rr
    for i in range(9): t0, t1 = pi*i/9+.012, pi*(i+1)/9-.012; prism([(cx+q*math.cos(t), cz+q*math.sin(t)) for q, t in ((rr, t0), (rr+.36, t0), (rr+.36, (t0+t1)/2), (rr+.36, t1), (rr, t1))], 'y', -.05, .3 if i != 4 else .36, s, .04)
    for x in (x0-.36, x1):
        for i in range(4): box(x, -.05, z0+i*(cz-z0)/4+.015, x+.36, .28, z0+(i+1)*(cz-z0)/4-.015, s, .04)
    w = mat('#5A4232', 'wood', 'z'); box(cx-.05, .1, z0, cx+.05, .2, z1, w, .015); box(x0, .1, z0+1.9, x1, .2, z0+2.0, w, .015); sl = mat('#6B4A34', 'wood', 'x'); box(x0-.35, 0, Z(622), x1+.35, .5, Z(600), sl, .03); box(x0-.2, 0, Z(645), x1+.2, .3, Z(622), sl, .03)
    # shelf, upper right
    y = Z(300); x = 14.5; box(x, 0, y-.18, x+4.4, .55, y, sl, .03)
    for b in (.5, 3.7): prism([(x+b, y-.18), (x+b+.14, y-.18), (x+b+.14, y-.52), (x+b, y-.52)], 'y', 0, .35, sl, .03)
    cs = ['#4F8FE6', '#7CC35A', '#E66FD2', '#F4C77B', '#E8505B']; X = x+.28
    for k in range(7):
        if k in (2, 5):
            for b, c in enumerate(('#7A3F58', '#4A5A84', '#5A7A5E')):
                h = .74-.07*b; bw = .19+.03*b; box(X, .05, y, X+bw, .42, y+h, mat(c, 'cloth'), .02)
                for q in (.14, h-.18): box(X-.003, .06, y+q, X+bw+.003, .425, y+q+.04, mat('#D9A640', 'metal'), .004)
                X += bw+.02
            X += .16; continue
        h = .62+.09*(k % 3); r = .19+.02*(k % 2); bottle(X+r, y, h, r, cs[k % 5], .4+.06*(k % 3), y=.26); X += 2*r+.13
    lights(1.5, .5, ('#CFE0F4', '#7A6C9C'), sun=(-.7, .8, .8))


def lab_post(im):
    m = Image.new('L', im.size); ImageDraw.Draw(m).polygon([(320, 215), (70, 330), (860, 1080), (1420, 1080)], fill=255); a = np.asarray(m.filter(ImageFilter.GaussianBlur(34))).astype(float)/255; f = np.clip(1.15-np.arange(im.height)/im.height, .1, 1)[:, None]
    b = np.asarray(im).astype(float); b += (a*f)[..., None]*np.array([26, 40, 42]); return Image.fromarray(dusk(b, .86, .76))


def dusk(b, mid, edge):
    """Quiet the picture for the board: darker overall, darker still towards the corners."""
    h, w = b.shape[:2]; y, x = np.mgrid[0:h, 0:w]; r = np.sqrt(((x/w-.5)*1.7)**2+((y/h-.5)*1.7)**2); k = (mid+(edge-mid)*np.clip(r, 0, 1.2)**2)[..., None]; return (b*k).clip(0, 255).astype(np.uint8)


def seance_bg():
    W, H = 1920, 1080; wy = int(1080*.72); a = np.linspace(0, 1, wy)[:, None, None]; im = Image.fromarray(((np.array([74, 42, 88])*(1-a)+np.array([52, 28, 64])*a)*np.ones((wy, W, 1))).astype(np.uint8)); d = ImageDraw.Draw(im); lt, dk = (92, 56, 106), (58, 32, 70)
    for r in range(-1, wy//140+2):
        for c in range(-1, W//120+2):
            x, y = c*120+(60 if r % 2 else 0), r*140; D = lambda k: [(x, y-62*k), (x+44*k, y), (x, y+62*k), (x-44*k, y)]
            d.line(D(1)+[D(1)[0]], fill=lt, width=3); d.polygon(D(.52), fill=lt); d.polygon(D(.3), fill=dk); d.ellipse([x-5, y-5, x+5, y+5], fill=lt)
            for s in (-1, 1): d.arc([x+s*30-16, y-58, x+s*30+16, y-26], 0, 360, fill=lt, width=3); d.arc([x+s*30-16, y+26, x+s*30+16, y+58], 0, 360, fill=lt, width=3)
            d.ellipse([x-7, y-82, x+7, y-64], fill=lt)
    im = im.filter(ImageFilter.GaussianBlur(1)); picture(im, [(0, 0, 10.8), (19.2, 0, 10.8), (19.2, 0, Z(wy)), (0, 0, Z(wy))], .22)
    w, l = mat('#5A3344', 'wood', 'x'), mat('#6E4152', 'wood', 'x'); z = Z(wy); box(-.2, -.1, -.2, 19.4, .1, z, w, .01); box(-.2, 0, z-.1, 19.4, .4, z+.1, l, .04); box(-.2, 0, z-.26, 19.4, .24, z-.1, w, .03); box(-.2, 0, -.1, 19.4, .3, .32, l, .04)
    for k in range(9):
        x = k*2.4-.2; box(x, .1, .3, x+.3, .2, z-.24, l, .02)
        x0, x1, a0, a1 = x+.5, x+2.2, .55, z-.5
        for q in ((x0, a0, x1, a0+.1), (x0, a1-.1, x1, a1), (x0, a0, x0+.1, a1), (x1-.1, a0, x1, a1)): box(q[0], .08, q[1], q[2], .2, q[3], l, .035)
        box(x0+.26, .08, a0+.26, x1-.26, .19, a1-.26, w, .06)
    v = mat('#7A2F56', 'cloth', dark='#431632'); g = mat('#C99A44', 'metal')
    for s in (0, 1):
        def f(u, q): ww = 1.75-.75*math.exp(-((q-.62)/.2)**2); x = u*ww-.15; return ((x if s == 0 else 19.2-x), .55+.16*math.sin(u*26+q*2)*(.4+.6*ww/1.75), 10.95-10.7*q)
        grid(f, 90, 40, v); X = lambda x: x if s == 0 else 19.2-x; tube([(X(-.1), .8, 4.75), (X(.5), .86, 4.35), (X(1.0), .8, 4.75)], .1, g); lathe(X(.55), .9, [(.06, 4.35), (.14, 4.15), (.1, 4.0), (.2, 3.2)], g, 20)
    lights(1.35, .5, ('#F2D9D0', '#7E628E'), sun=(-.6, .9, .8))


def garden_bg():
    rnd = random.Random(5); top = Z(324); W, H = 1920, 420; a = np.linspace(0, 1, H)[:, None, None]; im = Image.fromarray(((np.array([18, 28, 68])*(1-a)+np.array([62, 84, 132])*a)*np.ones((H, W, 1))).astype(np.uint8)); d = ImageDraw.Draw(im)
    base = np.array(im.getpixel((1670, 130)))
    for q in range(20, 0, -1): r = 54+q*6; c = base+(20-q)**1.5*np.array([.75, .75, .5]); d.ellipse([1670-r, 130-r, 1670+r, 130+r], fill=tuple(c.astype(int)))
    im = im.filter(ImageFilter.GaussianBlur(5)); d = ImageDraw.Draw(im)
    for _ in range(90): x, y, r = rnd.uniform(0, W), rnd.uniform(0, 300), rnd.choice([1.2, 1.8, 2.6]); d.ellipse([x-r, y-r, x+r, y+r], fill=(236, 238, 216))
    d.ellipse([1616, 76, 1724, 184], fill='#F6F4DC')
    for x, y, r in ((1650, 116, 13), (1690, 150, 9), (1688, 108, 7), (1660, 156, 6)): d.ellipse([x-r, y-r, x+r, y+r], fill='#DFE0C6')
    for lay, c in ((0, (30, 46, 84)), (1, (20, 34, 62))):
        for k in range(16):
            x = k*130+rnd.uniform(-50, 50); r = rnd.uniform(80, 130)
            for _ in range(10): q = rnd.uniform(.3, .55)*r; xx, yy = x+rnd.uniform(-.8, .8)*r, (352 if lay else 318)-rnd.uniform(0, .62)*r; d.ellipse([xx-q, yy-q, xx+q, yy+q], fill=c)
    picture(im, [(0, -1, 10.8), (19.2, -1, 10.8), (19.2, -1, 6.6), (0, -1, 6.6)], .7)
    stones(0, top, .7, [('#646684', '#3A3A56'), ('#5C5E7C', '#34344E'), ('#6C6E8A', '#42425E'), ('#5A6278', '#364048')], rnd, (1.2, 1.9)); cp = mat('#7C7E98', dark='#4A4A66')
    x = -.4
    while x < 19.3: w = rnd.uniform(1.5, 2.1); box(x+.015, -.4, top-.06, x+w-.015, .28, top+.2, cp, .05, seg=3); x += w
    ms = [mat('#5E8248', 'cloth', dark='#35502C'), mat('#4E7040', 'cloth', dark='#2C4426')]
    for _ in range(34):
        x, r = rnd.uniform(0, 19.2), rnd.randrange(0, 9); z = top-r*.7-(0 if r else -.2)
        for _ in range(9): soft(ball(x+rnd.gauss(0, .24), .05 if r else .2, z+rnd.uniform(-.05, .02), rnd.uniform(.05, .11), rnd.choice(ms), sy=.6, sz=.6, seg=10))
    lf = [mat('#4F8A50', dark='#28502F'), mat('#6BA558', dark='#36663A'), mat('#3E7046', dark='#1F4028')]; st = mat('#3E4A2E')
    for k in range(22):
        x = rnd.uniform(-.05, 1.15); x = x if k % 2 else 19.2-x; L = rnd.uniform(1.6, 5.6)*(1.1-abs(x if x < 9 else 19.2-x)*.5); P = [(x+.1*math.sin(q*.9+k), .16, top+.2-q*.25) for q in range(int(L/.25)+1)]; tube(P, .022, st, 6, 2)
        for j, p in enumerate(P):
            for q in (-1, 1): leaf((p[0], .2, p[2]), (q*rnd.uniform(.5, 1), .35, rnd.uniform(-.9, .1)), rnd.uniform(.2, .33)*(1-.35*j/len(P)), .1, rnd.choice(lf), .15, up=(0, 1, 0))
    gr = [mat('#3F6B3A', dark='#1F3A22'), mat('#558A46', dark='#2A4E2A'), mat('#2F5432', dark='#182E1C')]
    for i in range(620): x = rnd.uniform(-.1, 19.3); h = rnd.uniform(.35, .85); b = rnd.uniform(-.2, .2); tube([(x, .4+rnd.uniform(0, .4), -.1), (x+b*.4, .5, h*.55), (x+b, .6, h)], [.035, .026, .004], rnd.choice(gr), 5, 3)
    lights(1.6, .52, ('#DCE8F6', '#7480A8'), sun=(-.7, .85, .8))


KINDS = {'dustling': dustling, 'crumblin': crumblin, 'inkmite': inkmite, 'hushling': hushling, 'button_imp': button_imp, 'thistlewick': thistlewick, 'mothkin': mothkin, 'shadow': shadow}
# name -> (folder, model, view rectangle x0 z0 x1 z1, camera tilt, longest side)
SPRITES = {f'{k}_{f}': ('mischiefs', (lambda fn=fn, f=f: fn(f == 'hob')), (-1.25, -.2, 1.0, 1.55), 9, 512) for k, fn in KINDS.items() for f in ('mischief', 'hob')}
SPRITES.update({'star': ('ui', star, (-1.2, -1.2, 1.2, 1.2), 0, 512), 'coin': ('ui', coin, (-1.2, -1.2, 1.2, 1.2), 0, 512), 'potion_sort_icon': ('ui', potion_icon, (-1.2, -.3, 1.2, 2.1), 12, 512),
                'seance_icon': ('ui', seance_icon, (-1.2, -1.2, 1.2, 1.2), 0, 512), 'cursed_vines_icon': ('ui', vines_icon, (-1.2, -1.2, 1.2, 1.2), 0, 512),
                'candle': ('minigames', candle_piece, (-.8, -.2, .8, 2.2), 12, 512), 'seance_table': ('minigames', table_piece, (-2.3, -2.2, 2.3, 2.2), 0, 1024)})
BACKDROPS = {'lab_bg': (lab_bg, lab_post), 'seance_bg': (seance_bg, lambda im: Image.fromarray(dusk(np.asarray(im).astype(float), 1.0, .85))), 'garden_bg': (garden_bg, lambda im: Image.fromarray(dusk(np.asarray(im).astype(float), .95, .82)))}


def paint(name, out, quick=1):
    """Build and render one sprite or backdrop into <out>/<folder>/<name>.png."""
    reset(); fine = 1
    if name in BACKDROPS:
        fn, post = BACKDROPS[name]; FRONT[0] = 0; fn(); p = os.path.join(out, 'minigames', name+'.png'); os.makedirs(os.path.dirname(p), exist_ok=True)
        render((0, -10.8*PX, 19.2*PX, 0), (1920//quick, 1080//quick), p, spp=16//quick, k=1, line=1.3, paint=2, sat=1.0); im = Image.open(p).convert('RGBA'); bg = Image.new('RGBA', im.size, '#1A1626'); bg.alpha_composite(im); post(bg.convert('RGB')).save(p); return
    folder, fn, (x0, z0, x1, z1), tilt, side = SPRITES[name]; FRONT[0] = tilt; fn(); lights(2.6, .72, ('#FFF0D8', '#CDBCD4'), sun=(-.55, .8, .75))
    s = side*1.7/quick; w, h = int(s*(x1-x0)/max(x1-x0, z1-z0))//2*2, int(s*(z1-z0)/max(x1-x0, z1-z0))//2*2; p = os.path.join(out, folder, name+'.png'); os.makedirs(os.path.dirname(p), exist_ok=True)
    render((x0*PX, -z1*PX, x1*PX, -z0*PX), (w, h), p, spp=32//quick, k=1, line=2.4/quick, paint=2)
    im = Image.open(p); l, t, r, b = im.getchannel('A').point(lambda v: 255 if v > 8 else 0).getbbox()
    if name == 'candle': m = max(im.width/2-l, r-im.width/2); l, r = round(im.width/2-m), round(im.width/2+m)   # the wick stays in the middle: the game puts the flame there
    im = im.crop((l, t, r, b)); k = side/quick/max(im.size); im.resize((round(im.width*k), round(im.height*k)), Image.LANCZOS).save(p)

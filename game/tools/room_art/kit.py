"""Small modelling kit: game room-space geometry -> painted-looking sprites (Blender Cycles + ink lines)."""
import math, os, random
import bpy, bmesh
import numpy as np
from scipy import ndimage
from PIL import Image
import OpenEXR

PX = 128 / math.sqrt(2)      # px per tile at 1x, orthographic, 30 deg down (mansion/iso.gd)
_n = [0]
MATS = {}
_place = [None]

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear(); _n[0] = 0

def hexc(h):
    h = h.lstrip('#'); c = [int(h[i:i+2], 16) / 255 for i in (0, 2, 4)]
    return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c)

def mix(a, b, t): return tuple(x * (1 - t) + y * t for x, y in zip(a, b))

def mat(color, kind='paint', axis='x', dark=None, scale=1.0, emit=0):
    key = (color, kind, axis, dark, scale, emit)
    if key in MATS: return MATS[key]
    m = bpy.data.materials.new('m'); m.use_nodes = True
    nt = m.node_tree; N = nt.nodes; L = nt.links; b = N['Principled BSDF']
    c = hexc(color) if isinstance(color, str) else color
    d = hexc(dark) if dark else mix(c, (0.03, 0.01, 0.02), .42)
    co = N.new('ShaderNodeTexCoord'); mp = N.new('ShaderNodeMapping'); L.new(co.outputs['Object'], mp.inputs[0])
    nz = N.new('ShaderNodeTexNoise'); L.new(mp.outputs[0], nz.inputs['Vector']); rp = N.new('ShaderNodeValToRGB')
    L.new(nz.outputs['Fac'], rp.inputs[0]); L.new(rp.outputs[0], b.inputs['Base Color'])
    e = rp.color_ramp.elements
    b.inputs['Specular IOR Level'].default_value = .3
    if kind == 'wood':
        s = {'y': (1.2, 14, 14), 'x': (14, 1.2, 14), 'z': (14, 14, 1.2)}[{'x': 'y', 'y': 'x', 'z': 'z'}[axis]]
        mp.inputs['Scale'].default_value = tuple(v * scale for v in s)
        nz.inputs['Scale'].default_value = 1.6; nz.inputs['Detail'].default_value = 4; nz.inputs['Distortion'].default_value = .8
        e[0].position, e[0].color = .32, (*mix(c, d, .75), 1); e[1].position, e[1].color = .62, (*c, 1)
        b.inputs['Roughness'].default_value = .42
    elif kind == 'metal':
        nz.inputs['Scale'].default_value = 5
        e[0].position, e[0].color = .3, (*mix(c, d, .45), 1); e[1].position, e[1].color = .62, (*mix(c, (1, .9, .6), .12), 1)
        b.inputs['Metallic'].default_value = .4; b.inputs['Roughness'].default_value = .28
    elif kind == 'cloth':
        nz.inputs['Scale'].default_value = 3 * scale; nz.inputs['Detail'].default_value = 3
        e[0].position, e[0].color = .3, (*mix(c, d, .4), 1); e[1].position, e[1].color = .7, (*mix(c, (1, 1, 1), .06), 1)
        b.inputs['Roughness'].default_value = .85; b.inputs['Sheen Weight'].default_value = .25
    elif kind == 'glass':
        e[0].color = e[1].color = (*c, 1); b.inputs['Roughness'].default_value = .08; b.inputs['Alpha'].default_value = .32
        b.inputs['Specular IOR Level'].default_value = .9; m['glass'] = 1
    else:
        nz.inputs['Scale'].default_value = 2.5 * scale; nz.inputs['Detail'].default_value = 5
        e[0].position, e[0].color = .3, (*mix(c, d, .28), 1); e[1].position, e[1].color = .65, (*c, 1)
        b.inputs['Roughness'].default_value = .5
    if emit:
        L.new(rp.outputs[0], b.inputs['Emission Color']); b.inputs['Emission Strength'].default_value = emit
    MATS[key] = m
    return m

class place:
    """with place(x, y, z): moves what's built inside; swap=True turns a thing facing +x to face +y."""
    def __init__(self, x=0, y=0, z=0, swap=False, s=1): self.a = (x, y, z, swap, s)
    def __enter__(self): self.old, _place[0] = _place[0], (self.a, _place[0])
    def __exit__(self, *_): _place[0] = self.old

def _put(v):
    p = _place[0]
    while p:
        (x, y, z, sw, s), p = p
        v = (x + s*(v[1] if sw else v[0]), y + s*(v[0] if sw else v[1]), z + s*v[2])
    return v

def picture(img, corners, emit=.35, rough=.6, alpha=False):
    """A flat painted picture (PIL image) on a quad; corners = top-left, top-right, bottom-right, bottom-left."""
    path = f'/tmp/art_tex_{os.getpid()}_{_n[0]}.png'; img.save(path)
    m = bpy.data.materials.new('p'); m.use_nodes = True; N, L = m.node_tree.nodes, m.node_tree.links; b = N['Principled BSDF']
    t = N.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(path); L.new(t.outputs[0], b.inputs['Base Color']); L.new(t.outputs[0], b.inputs['Emission Color'])
    b.inputs['Emission Strength'].default_value = emit; b.inputs['Roughness'].default_value = rough; b.inputs['Specular IOR Level'].default_value = .15
    if alpha: L.new(t.outputs[1], b.inputs['Alpha'])
    ob = mesh(corners, [(0, 1, 2, 3)], m, smooth=False); uv = ob.data.uv_layers.new(); want = [(0, 1), (1, 1), (1, 0), (0, 0)]
    for lp in ob.data.loops: uv.data[lp.index].uv = want[lp.vertex_index]
    return ob

def mesh(verts, faces, m, smooth=True, bevel=0, sub=0, angle=35, seg=2):
    me = bpy.data.meshes.new('o')
    me.from_pydata([(v[1], v[0], v[2]) for v in map(_put, verts)], [], [tuple(reversed(f)) for f in faces]); me.update()
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    ob = bpy.data.objects.new('o', me); bpy.context.scene.collection.objects.link(ob)
    _n[0] += 1; ob.pass_index = _n[0]
    ob.data.materials.append(m)
    if smooth:
        for p in me.polygons: p.use_smooth = True
    if bevel:
        b = ob.modifiers.new('b', 'BEVEL'); b.width = bevel; b.segments = seg; b.limit_method = 'ANGLE'; b.angle_limit = .6; b.harden_normals = True
    if sub:
        s = ob.modifiers.new('s', 'SUBSURF'); s.levels = s.render_levels = sub
    return ob

def box(x0, y0, z0, x1, y1, z1, m, bevel=.02, **k):
    j = .0006 * (_n[0] % 7); x0, y0, z0, x1, y1, z1 = x0 - j, y0 - j, z0 - j, x1 + j, y1 + j, z1 + j   # no two faces ever coincide
    v = [(x, y, z) for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    b = min(bevel, .45 * min(abs(x1 - x0), abs(y1 - y0), abs(z1 - z0)))
    return mesh(v, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], m, bevel=b, **k)

def lathe(cx, cy, prof, m, seg=32, sx=1, sy=1, smoothp=True, axis='z', cz=0, flute=0, nf=8, phase=0):
    """prof = [(r, z)]; axis lets the same shape lie along x or y (then cz is the axis height)."""
    if smoothp: prof = spline([(r, z, 0) for r, z in prof], 4); prof = [(max(0, p[0]), p[1]) for p in prof]
    v, f = [], []
    for r, z in prof:
        for i in range(seg):
            a = 2 * math.pi * i / seg; q = r * (1 + flute * math.cos(nf * a + phase))
            u, w = q * math.cos(a) * sx, q * math.sin(a) * sy
            v.append((cx + u, cy + w, cz + z) if axis == 'z' else (cx + z, cy + u, cz + w) if axis == 'x' else (cx + u, cy + z, cz + w))
    n = len(prof)
    for j in range(n - 1):
        for i in range(seg):
            f.append((j * seg + i, j * seg + (i + 1) % seg, (j + 1) * seg + (i + 1) % seg, (j + 1) * seg + i))
    f += [tuple(range(seg)), tuple((n - 1) * seg + i for i in range(seg))]
    return mesh(v, f, m)

def spline(pts, k=6):
    P = [np.array(p, float) for p in pts]
    if len(P) < 3: return [tuple(p) for p in P]
    P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; out = []
    for i in range(1, len(P) - 2):
        for j in range(k):
            t = j / k; a, b, c, d = P[i-1:i+3]
            out.append(tuple(.5 * (2*b + (c-a)*t + (2*a-5*b+4*c-d)*t*t + (3*b-a-3*c+d)*t**3)))
    return out + [tuple(P[-2])]

def tube(pts, r, m, seg=10, k=6, smoothp=True, closed=False, flat=1):
    """r is a number or a list of radii along the points."""
    n0 = len(pts); rs = r if isinstance(r, (list, tuple)) else [r] * n0
    if closed: pts = list(pts) + [pts[0]]; rs = list(rs) + [rs[0]]
    P = spline(pts, k) if smoothp and len(pts) > 2 else [tuple(map(float, p)) for p in pts]
    R = np.interp(np.linspace(0, 1, len(P)), np.linspace(0, 1, len(rs)), rs)
    P = np.array(P, float); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1)[:, None] + 1e-9
    up = np.array([0, 0, 1.]) if abs(T[0][2]) < .9 else np.array([1., 0, 0]); v, f = [], []
    for p, t, rr in zip(P, T, R):
        s = np.cross(t, up); s /= np.linalg.norm(s) + 1e-9; up = np.cross(s, t)
        for i in range(seg):
            a = 2 * math.pi * i / seg; v.append(tuple(p + rr * (math.cos(a) * s + flat * math.sin(a) * up)))
    for j in range(len(P) - 1):
        for i in range(seg): f.append((j*seg+i, j*seg+(i+1) % seg, (j+1)*seg+(i+1) % seg, (j+1)*seg+i))
    f += [tuple(range(seg)), tuple((len(P)-1)*seg+i for i in range(seg))]
    return mesh(v, f, m)

def ball(x, y, z, r, m, sx=1, sy=1, sz=1, seg=20):
    return lathe(x, y, [(r * math.sin(math.pi * i / 12) + 1e-4, -r * sz * math.cos(math.pi * i / 12)) for i in range(13)], m, seg, sx, sy, False, cz=z)

def cushion(x0, y0, z0, x1, y1, z1, m, p=3.2, seg=28, tuft=0, axis='z'):
    """Superellipsoid pillow, optional button tufts on its +z (or +x / +y) side."""
    c = [(x0+x1)/2, (y0+y1)/2, (z0+z1)/2]; h = [(x1-x0)/2, (y1-y0)/2, (z1-z0)/2]; v, f = [], []
    sp = lambda a, q: math.copysign(abs(a) ** q, a); q = 2 / p
    for j in range(seg + 1):
        t = -math.pi/2 + math.pi * j / seg
        for i in range(seg * 2):
            a = math.pi * i / seg
            v.append([c[0] + h[0]*sp(math.cos(t), q)*sp(math.cos(a), q), c[1] + h[1]*sp(math.cos(t), q)*sp(math.sin(a), q), c[2] + h[2]*sp(math.sin(t), q)])
    s2 = seg * 2
    for j in range(seg):
        for i in range(s2): f.append((j*s2+i, j*s2+(i+1) % s2, (j+1)*s2+(i+1) % s2, (j+1)*s2+i))
    return mesh(v, f, m)

def prism(poly, axis, a0, a1, m, bevel=.015, smooth=True):
    """2D polygon extruded along an axis: 'x' -> poly is (y,z); 'y' -> (x,z); 'z' -> (x,y)."""
    P = lambda p, a: (a, p[0], p[1]) if axis == 'x' else (p[0], a, p[1]) if axis == 'y' else (p[0], p[1], a)
    n = len(poly); v = [P(p, a0) for p in poly] + [P(p, a1) for p in poly]
    return mesh(v, [tuple(range(n)), tuple(range(n, 2*n))] + [(i, (i+1) % n, n+(i+1) % n, n+i) for i in range(n)], m, bevel=bevel, smooth=smooth)

def grid(fn, nu, nv, m, thick=0, soft=False):
    """Surface fn(u,v)->(x,y,z), u,v in 0..1."""
    v = [fn(i/(nu-1), j/(nv-1)) for j in range(nv) for i in range(nu)]
    f = [(j*nu+i, j*nu+i+1, (j+1)*nu+i+1, (j+1)*nu+i) for j in range(nv-1) for i in range(nu-1)]
    ob = mesh(v, f, m)
    if soft: ob.pass_index += 20000   # petals and leaves get lighter ink lines
    if thick: s = ob.modifiers.new('t', 'SOLIDIFY'); s.thickness = thick; s.offset = 0
    return ob

def flame(x, y, z, s=1):
    lathe(x, y, [(.004*s, 0), (.03*s, .025*s), (.026*s, .06*s), (.002*s, .13*s)], mat('#FF8A24', emit=.9), 12, cz=z)
    lathe(x, y + .0, [(.002*s, .005*s), (.032*s, .028*s), (.002*s, .085*s)], mat('#FFD978', emit=.95), 10, cz=z)

def candle(x, y, z, h=.25, r=.032, lit=True):
    lathe(x, y, [(r, 0), (r, h*.95), (r*.8, h)], mat('#F6E8C8', emit=.25), 16, smoothp=False, cz=z)
    if lit: flame(x, y, z + h, r / .032)

def ring(cx, cy, z, R, r, m, sx=1, sy=1, n=28):
    return tube([(cx + R*sx*math.cos(2*math.pi*i/n), cy + R*sy*math.sin(2*math.pi*i/n), z) for i in range(n)], r, m, 8, 2, closed=True)

def rose(x, y, z, r, color, d=(0, 0, 1)):
    """A rose facing direction d: overlapping spiral petals round a bud."""
    d = np.array(d, float); d /= np.linalg.norm(d); a = np.cross(d, [0, 0, 1.] if abs(d[2]) < .9 else [1., 0, 0]); a /= np.linalg.norm(a); b = np.cross(d, a)
    o = np.array([x, y, z]); m = mat(color, 'cloth'); m2 = mat(color, 'cloth', dark='#a03048')
    for ly, (n, rr, hh, op) in enumerate([(5, 1.0, .42, .95), (4, .72, .6, .6), (3, .45, .72, .35)]):
        for i in range(n):
            t0 = 2*math.pi*(i/n) + ly*.7
            def fn(u, v, t0=t0, n=n, rr=rr, hh=hh, op=op):
                t = t0 + (u-.5)*2*math.pi/n*1.45; q = r*(.22 + (rr-.22)*v**.8)*(1-.12*(2*u-1)**2); h = r*(hh*v**.6 - .45*op*v**3)
                return tuple(o + q*(math.cos(t)*a + math.sin(t)*b) + d*h)
            grid(fn, 7, 6, m if ly < 2 else m2, soft=True)
    ball(*(o + d*r*.3), r*.3, m2, seg=10)

def leaf(p, d, L, w, m, bend=.3, up=(0, 0, 1)):
    d = np.array(d, float); d /= np.linalg.norm(d)+1e-9; s = np.cross(d, up); s /= np.linalg.norm(s)+1e-9; n = np.cross(s, d); p = np.array(p, float)
    def fn(u, v):
        ww = w * math.sin(math.pi*min(1, v*.96+.04))**.8; k = 2*u-1
        return tuple(p + d*L*v + s*ww*k + n*(abs(k)*ww*.35 - bend*L*v*v))
    return grid(fn, 5, 7, m, soft=True)

# ---------------------------------------------------------------- render
FRONT = [None]   # None = the game's isometric camera; a number = straight-on view, looking down that many degrees

def _setup(rect, w, h, k):
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'
    sc.render.resolution_x, sc.render.resolution_y, sc.render.resolution_percentage = int(w*k), int(h*k), 100
    sc.render.film_transparent = True; sc.view_settings.view_transform = 'Standard'
    cx, cy = (rect[0]+rect[2])/2, (rect[1]+rect[3])/2
    e = math.radians(30); s = math.sqrt(.5)
    fwd = np.array([-s*math.cos(e), -s*math.cos(e), -math.sin(e)]); right = np.array([-s, s, 0]); up = np.cross(right, fwd)
    if FRONT[0] is not None:
        q = math.radians(FRONT[0]); fwd = np.array([-math.cos(q), 0, -math.sin(q)]); right = np.array([0, 1, 0]); up = np.cross(right, fwd)
    c = right*(cx/PX) - up*(cy/PX) - fwd*60
    if sc.camera is None:
        cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam
        import mathutils
        M = mathutils.Matrix((( right[0], up[0], -fwd[0]), (right[1], up[1], -fwd[1]), (right[2], up[2], -fwd[2]))).to_4x4()
        M.translation = mathutils.Vector(c); cam.matrix_world = M; cam.data.type = 'ORTHO'; cam.data.clip_end = 200
        cam.data.ortho_scale = max(rect[2]-rect[0], rect[3]-rect[1]) / PX
    return sc

def lights(key=3.7, fill=.62, warm=('#FFEBCB', '#CDB6C8'), sun=(-.22, .62, .9), soft=.25):
    import mathutils
    l = bpy.data.lights.new('k', 'SUN'); l.energy = key; l.color = hexc(warm[0]); l.angle = soft
    o = bpy.data.objects.new('k', l); o.rotation_euler = mathutils.Vector((sun[1], sun[0], sun[2])).to_track_quat('Z', 'Y').to_euler()
    bpy.context.scene.collection.objects.link(o)
    w = bpy.data.worlds.new('w'); bpy.context.scene.world = w; w.use_nodes = True
    bg = w.node_tree.nodes.get('Background') or w.node_tree.nodes.new('ShaderNodeBackground'); bg.inputs[0].default_value = (*hexc(warm[1]), 1); bg.inputs[1].default_value = fill

def _exr(p):
    ch = {}
    with OpenEXR.File(p, separate_channels=True) as f:
        for part in f.parts:
            for k, v in part.channels.items(): ch[k.replace('ViewLayer.', '')] = v.pixels.astype(np.float32)
    return ch

def kuwahara(a, r):
    """Painterly smoothing: each pixel takes the calmest of its 4 neighbouring quadrants."""
    lum = a[..., :3].mean(2); best = None; out = a.copy(); s = r + 1
    m1 = ndimage.uniform_filter(lum, s); m2 = ndimage.uniform_filter(lum*lum, s); var = m2 - m1*m1
    mc = np.dstack([ndimage.uniform_filter(a[..., i], s) for i in range(a.shape[2])]); h = (r+1)//2
    for dy in (-h, h):
        for dx in (-h, h):
            v = ndimage.shift(var, (dy, dx), order=0, mode='nearest'); c = np.dstack([ndimage.shift(mc[..., i], (dy, dx), order=0, mode='nearest') for i in range(a.shape[2])])
            if best is None: best, out = v.copy(), c
            else: t = v < best; best[t] = v[t]; out[t] = c[t]
    return out

def render(rect, size, path, spp=48, k=2, ink=1.0, line=2.1, paint=3, contrast=1.08, sat=1.12, gridkey=None):
    """rect = the on-screen rectangle at 1x; size = the output pixels."""
    w, h = size; tmp = f'/tmp/room_art_{os.getpid()}'
    sc = _setup(rect, w, h, k)
    if sc.world is None: lights()
    sc.cycles.samples = spp; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 5
    sc.render.image_settings.file_format = 'PNG'; sc.render.image_settings.color_depth = '8'; sc.render.image_settings.color_mode = 'RGBA'
    sc.render.filepath = tmp + '.png'; bpy.ops.render.render(write_still=True)
    im = np.asarray(Image.open(tmp + '.png').convert('RGBA')).astype(np.float32) / 255
    # line pass: one clean sample per pixel (glass counts as solid, or its lines turn to noise)
    for m in MATS.values():
        if m.get('glass'): m.node_tree.nodes['Principled BSDF'].inputs['Alpha'].default_value = 1
    vl = sc.view_layers[0]; vl.use_pass_normal = vl.use_pass_z = vl.use_pass_object_index = True
    sc.cycles.samples = 1; sc.cycles.use_denoising = False; sc.cycles.filter_width = .01; sc.cycles.pixel_filter_type = 'BOX'; sc.cycles.max_bounces = 0
    if hasattr(sc.render.image_settings, 'media_type'): sc.render.image_settings.media_type = 'MULTI_LAYER_IMAGE'
    sc.render.image_settings.file_format = 'OPEN_EXR_MULTILAYER'; sc.render.image_settings.color_depth = '32'
    sc.render.filepath = tmp + '.exr'; bpy.ops.render.render(write_still=True)
    ch = _exr(tmp + '.exr'); g = lambda *n: ch[n[0]]
    nx = np.dstack([g('Normal.X'), g('Normal.Y'), g('Normal.Z')]); z = np.minimum(g('Depth.Z'), 200); ix = g('Object Index.X')
    e = np.zeros_like(z)
    for ax in (0, 1):
        n2 = np.roll(nx, 1, ax); z2 = np.roll(z, 1, ax); i2 = np.roll(ix, 1, ax)
        crease = np.clip((1 - (nx*n2).sum(2) - .35) * 1.6, 0, .8)
        zj = np.clip((np.abs(z - z2) - .05) * 12, 0, 1)
        o = (ix != i2) * np.maximum(.55, zj)
        e = np.maximum(e, np.maximum(np.maximum(crease, zj), o))
    sil = (z >= 199); sile = ndimage.binary_dilation(sil, iterations=1) & ~sil
    e = np.maximum(e, sile * 1.0)
    e = ndimage.gaussian_filter(ndimage.grey_dilation(e, footprint=np.ones((2, 2))), .75) * line
    e = np.clip(e, 0, 1) * ink * (1 - .5 * ndimage.gaussian_filter(((ix >= 20000) & ~sil).astype(np.float32), 1))
    a = im[..., 3:4]; rgb = im[..., :3]
    pm = np.dstack([rgb * a, a])
    if paint: pm = np.where(np.dstack([a]*4) > .02, .35*pm + .65*kuwahara(pm, paint), pm)
    rgb = pm[..., :3] / np.maximum(pm[..., 3:4], 1e-3); a = im[..., 3:4]
    l = rgb.mean(2, keepdims=True); rgb = l + (rgb - l) * sat; rgb = (rgb - .5) * contrast + .5
    line_c = np.clip(rgb * .30 + np.array([.07, .025, .02]), 0, 1); e = e[..., None]
    rgb = np.clip(rgb * (1 - e) + line_c * e, 0, 1)
    out = Image.fromarray((np.dstack([rgb, a]) * 255).clip(0, 255).astype(np.uint8), 'RGBA')
    # premultiplied downsample
    p = np.asarray(out).astype(np.float32) / 255; q = np.dstack([p[..., :3]*p[..., 3:], p[..., 3:]])
    q = q.reshape(h, k, w, k, 4).mean((1, 3)); q[..., :3] /= np.maximum(q[..., 3:], 1e-4)
    Image.fromarray((q * 255).clip(0, 255).astype(np.uint8), 'RGBA').save(path)

def box_rect(s):
    pts = [((x-y)*64, (x+y)*32 - z*78.38) for x in (0, s[0]) for y in (0, s[1]) for z in (0, s[2])]
    xs, ys = zip(*pts); return min(xs), min(ys), max(xs), max(ys)

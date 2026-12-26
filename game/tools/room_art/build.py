"""Render the code-modelled art for the Attic and Ballroom into assets/art/rooms/.

    pip install bpy OpenEXR scipy pillow
    python game/tools/make_art_guides.py            # once: art_guides/manifest.json has the sizes
    python game/tools/room_art/build.py             # everything
    python game/tools/room_art/build.py attic_desk --out /tmp/x   # names containing the text, elsewhere
"""
import json, os, subprocess, sys, time
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, HERE); sys.path.insert(0, os.path.dirname(HERE))


def models():
    import attic, ballroom
    import shells
    import sprites
    return {**shells.SHELLS, **attic.MODELS, **ballroom.MODELS, **sprites.BACKDROPS, **sprites.SPRITES}


def one(names, out):
    import bpy, kit, shells, sprites
    bpy.context.scene.render.threads_mode = 'FIXED'
    files = json.load(open(os.path.join(ROOT, 'art_guides', 'manifest.json')))['files']; M = models()
    for n in names:
        t = time.time(); kit.reset(); q = 3 if os.environ.get('QUICK') else 1; bpy.context.scene.render.threads_mode = 'FIXED'; bpy.context.scene.render.threads = int(os.environ.get('THREADS', 1))
        kit.FRONT[0] = None
        if n in sprites.SPRITES or n in sprites.BACKDROPS:
            sprites.paint(n, os.path.dirname(out) if os.path.basename(out) == 'rooms' else out, q); print('DONE', n, round(time.time() - t, 1), flush=True); continue
        if n in shells.SHELLS:
            fn, st = shells.SHELLS[n]; r = shells.rect(*fn(st)); kit.render(r, [v // q for v in files[n + '.png']['size']], os.path.join(out, n + '.png'), spp=14 // min(q, 2), k=1, line=1.35, paint=2, sat=1.0); print('DONE', n, round(time.time() - t, 1), flush=True); continue
        size, fn = M[n]; fn(); kit.render(kit.box_rect(size), [v // q for v in files[n + '.png']['size']], os.path.join(out, n + '.png'), spp=32 // q); print('DONE', n, round(time.time() - t, 1), flush=True)


if __name__ == '__main__':
    a = sys.argv[1:]
    if '--quick' in a: a.remove('--quick'); os.environ['QUICK'] = '1'   # small, rough previews
    out = os.path.join(ROOT, 'game', 'assets', 'art', 'rooms')
    if '--out' in a: i = a.index('--out'); out = a[i + 1]; del a[i:i + 2]
    os.makedirs(out, exist_ok=True)
    if a and a[0] == '--worker': one(a[1:], out); sys.exit()
    names = [n for n in models() if not a or any(x in n for x in a)]; k = os.cpu_count() or 4
    big = [n for n in names if '_shell_' in n or n.endswith('_bg')]; rest = [n for n in names if n not in big]   # the big ones take 3 GB each: one at a time

    def run(groups, threads):
        env = {**os.environ, 'THREADS': str(threads)}
        return max([p.wait() for p in [subprocess.Popen([sys.executable, __file__, '--worker', *g, '--out', out], env=env) for g in groups if g]] or [0])

    sys.exit(max(run([big], k), run([rest[i::k] for i in range(k)], 1)))

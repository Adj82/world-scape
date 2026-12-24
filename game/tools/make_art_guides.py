"""Render AI-art guide images for every mansion item and room shell.

Each guide shows the placeholder box (or empty room) at the game's exact camera
angle (docs/ART_STYLE.md), at 2x the on-screen size, cropped to exactly the
rectangle the game stretches the art over (RoomView: item art fills the
bounding rect of its box; shell art fills the room's bounding rect).
Give the guide to the image tool as "Image 1" (see docs/prompts/), then run
tools/cutout.py on the result.

    python game/tools/make_art_guides.py            # all rooms
    python game/tools/make_art_guides.py foyer      # one room

Output (outside game/, so it never ships): art_guides/<room>/...
    <room>_shell.png          empty room: floor, two walls, base slab
    <task_id>.png             one per item task (all styles share the guide)
    <task_id>_context.png     the room with this item highlighted (for scale)
    ai/<name>_<W>x<H>.png     the guide on flat magenta, padded to a standard aspect
                              ratio and upscaled: the file to upload to the image tool
and art_guides/manifest.json: for each art file the game looks for, its
target pixel size, the guide, and the task's name/room/styles.
Keep these constants in sync with mansion/iso.gd and mansion/room_view.gd.
"""
import json
import os
import sys

from PIL import Image, ImageDraw

TILE_W, TILE_H, Z_PX = 128.0, 64.0, 78.38   # mansion/iso.gd
SLAB = 0.45                                 # mansion/room_view.gd
SCALE = 2                                   # ART_STYLE: export at 2x on-screen size
SS = 4                                      # supersampling for smooth edges

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))          # game/
ROOMS_JSON = os.path.join(ROOT, "mansion", "data", "rooms.json")
OUT = os.path.join(os.path.dirname(ROOT), "art_guides")

BG = (232, 228, 240)
TOP, LEFT, RIGHT = (205, 205, 210), (150, 150, 160), (105, 105, 118)  # light from upper left
EDGE = (40, 40, 50)
FLOOR, WALL_L, WALL_R, SLAB_C = (190, 170, 140), (120, 110, 130), (165, 150, 170), (80, 72, 90)
HILITE = (255, 120, 60)
MAGENTA = (255, 0, 255)
ASPECTS = [("1x1", 1.0), ("3x4", 3 / 4), ("4x3", 4 / 3), ("9x16", 9 / 16), ("16x9", 16 / 9)]


def ai_version(render, out_dir, name):
    """Render with a magenta backdrop, pad to the nearest standard aspect, upscale."""
    global BG
    old, BG = BG, MAGENTA
    try:
        img = render()
    finally:
        BG = old
    w, h = img.size
    tag, aspect = min(ASPECTS, key=lambda a: abs(a[1] - w / h) / a[1])
    if w / h < aspect:
        cw, ch = round(h * aspect), h
    else:
        cw, ch = w, round(w / aspect)
    cw, ch = int(cw * 1.10), int(ch * 1.10)   # margin, so the subject never sits in a corner
    c = Image.new("RGB", (cw, ch), MAGENTA)
    c.paste(img, ((cw - w) // 2, (ch - h) // 2))
    k = 1920 / max(cw, ch)
    c = c.resize((round(cw * k), round(ch * k)), Image.LANCZOS)
    os.makedirs(out_dir, exist_ok=True)
    c.save(os.path.join(out_dir, f"{name}_{tag}.png"))
    return tag


def to_screen(x, y, z):
    return ((x - y) * TILE_W * 0.5, (x + y) * TILE_H * 0.5 - z * Z_PX)


def bounds(points):
    xs = [p[0] for p in points]
    ys = [p[1] for p in points]
    return min(xs), min(ys), max(xs), max(ys)


def box_corners(at, size):
    return [to_screen(at[0] + dx, at[1] + dy, at[2] + dz)
            for dx in (0, size[0]) for dy in (0, size[1]) for dz in (0, size[2])]


def shell_rect(W, D, H):
    # Same points as RoomView._bounds.
    return bounds([to_screen(0, 0, H), to_screen(W, 0, H), to_screen(0, D, H),
                   to_screen(W, D, -SLAB), to_screen(W, 0, -SLAB), to_screen(0, D, -SLAB)])


class Canvas:
    """Draws world-px polygons into an image covering `rect`, at SCALE*SS, then downsamples."""

    def __init__(self, rect):
        self.rect = rect
        self.k = SCALE * SS
        w = max(1, round((rect[2] - rect[0]) * SCALE))
        h = max(1, round((rect[3] - rect[1]) * SCALE))
        self.size = (w, h)
        self.img = Image.new("RGB", (w * SS, h * SS), BG)
        self.d = ImageDraw.Draw(self.img)

    def pt(self, p):
        return ((p[0] - self.rect[0]) * self.k, (p[1] - self.rect[1]) * self.k)

    def poly(self, pts3, fill, outline=EDGE, width=1.0):
        pts = [self.pt(to_screen(*p)) for p in pts3]
        self.d.polygon(pts, fill=fill)
        if outline:
            self.d.line(pts + [pts[0]], fill=outline, width=max(1, round(width * self.k)), joint="curve")

    def line(self, a3, b3, fill, width=0.6):
        self.d.line([self.pt(to_screen(*a3)), self.pt(to_screen(*b3))], fill=fill,
                    width=max(1, round(width * self.k)))

    def final(self):
        return self.img.resize(self.size, Image.LANCZOS)

    def save(self, path):
        self.final().save(path)


def draw_box(c, at, size, colors=(TOP, LEFT, RIGHT), outline=EDGE, ticks=True):
    x0, y0, z0 = at
    x1, y1, z1 = at[0] + size[0], at[1] + size[1], at[2] + size[2]
    top, left, right = colors
    if size[2] > 0.001:
        c.poly([(x0, y1, z0), (x1, y1, z0), (x1, y1, z1), (x0, y1, z1)], left, outline)   # +y face (faces lower-left)
        c.poly([(x1, y0, z0), (x1, y1, z0), (x1, y1, z1), (x1, y0, z1)], right, outline)  # +x face (faces lower-right)
    c.poly([(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)], top, outline)        # top
    if ticks:   # faint 1-tile grid on the top face, so the tool sees scale and angle
        tick = tuple(max(0, v - 25) for v in top)
        gx = x0 + 1
        while gx < x1 - 0.01:
            c.line((gx, y0, z1), (gx, y1, z1), tick, 0.4)
            gx += 1
        gy = y0 + 1
        while gy < y1 - 0.01:
            c.line((x0, gy, z1), (x1, gy, z1), tick, 0.4)
            gy += 1


def draw_shell(c, W, D, H, grid=True):
    # Base slab, floor, back walls (left wall in shade, right wall lit).
    c.poly([(W, 0, 0), (W, D, 0), (W, D, -SLAB), (W, 0, -SLAB)], SLAB_C)
    c.poly([(0, D, 0), (W, D, 0), (W, D, -SLAB), (0, D, -SLAB)], SLAB_C)
    c.poly([(0, 0, 0), (W, 0, 0), (W, D, 0), (0, D, 0)], FLOOR)
    if grid:
        for i in range(1, int(W)):
            c.line((i, 0, 0), (i, D, 0), (170, 150, 120), 0.5)
        for j in range(1, int(D)):
            c.line((0, j, 0), (W, j, 0), (170, 150, 120), 0.5)
    c.poly([(0, 0, 0), (0, D, 0), (0, D, H), (0, 0, H)], WALL_L)   # left back wall (x = 0)
    c.poly([(0, 0, 0), (W, 0, 0), (W, 0, H), (0, 0, H)], WALL_R)   # right back wall (y = 0)


def main():
    only = set(sys.argv[1:])
    data = json.load(open(ROOMS_JSON, encoding="utf-8"))
    os.makedirs(OUT, exist_ok=True)
    manifest = {"_doc": "Generated by game/tools/make_art_guides.py. For each art file the game "
                        "looks for: target size in px (2x), the guide image, and what it is.",
                "files": {}}
    for room in data["rooms"]:
        if only and room["id"] not in only:
            continue
        rid = room["id"]
        W, D = float(room["size"][0]), float(room["size"][1])
        H = float(room.get("wall_height", 4.5))
        rdir = os.path.join(OUT, rid)
        os.makedirs(rdir, exist_ok=True)

        srect = shell_rect(W, D, H)
        c = Canvas(srect)
        draw_shell(c, W, D, H)
        shell_png = os.path.join(rdir, f"{rid}_shell.png")
        c.save(shell_png)
        def shell_render():
            cc = Canvas(srect)
            draw_shell(cc, W, D, H)
            return cc.final()
        tag = ai_version(shell_render, os.path.join(rdir, "ai"), f"{rid}_shell")
        wall = next((t for t in room["tasks"] if t.get("kind") == "wall"), None)
        wall_styles = int(wall.get("styles", 0)) if wall else 0
        names = [(f"{rid}_shell_haunted.png", "haunted", 0)]
        if wall_styles:
            names += [(f"{rid}_shell_restored_{s}.png", "restored", s) for s in range(1, wall_styles + 1)]
        else:
            names += [(f"{rid}_shell_restored.png", "restored", 0)]
        for fname, state, style in names:
            manifest["files"][fname] = {
                "room": rid, "kind": "shell", "state": state, "style": style, "size": list(c.size),
                "guide": os.path.relpath(shell_png, os.path.dirname(OUT)).replace("\\", "/"),
                "ai_guide": f"art_guides/{rid}/ai/{rid}_shell_{tag}.png",
                "outdoor": bool(room.get("outdoor", False))}

        items = [t for t in room["tasks"] if t.get("kind") == "item"]
        for t in items:
            at, size = t["at"], t["size"]
            rect = bounds(box_corners(at, size))
            c = Canvas(rect)
            draw_box(c, at, size)
            guide = os.path.join(rdir, f"{t['id']}.png")
            c.save(guide)

            def item_render(t=t, rect=rect):
                cc = Canvas(rect)
                draw_box(cc, t["at"], t["size"])
                return cc.final()
            tag = ai_version(item_render, os.path.join(rdir, "ai"), t["id"])

            # Context: the room with this item highlighted (scale and placement reference).
            ctx = Canvas(srect)
            draw_shell(ctx, W, D, H, grid=False)
            for o in sorted(items, key=lambda o: (o["at"][0] + o["at"][1], o["at"][2])):
                hi = o["id"] == t["id"]
                cols = (HILITE, tuple(int(v * 0.8) for v in HILITE), tuple(int(v * 0.62) for v in HILITE)) if hi \
                    else ((200, 196, 210), (165, 160, 178), (135, 130, 150))
                draw_box(ctx, o["at"], o["size"], cols, EDGE if hi else (110, 105, 125), ticks=False)
            ctx.save(os.path.join(rdir, f"{t['id']}_context.png"))

            n = max(1, int(t.get("styles", 0)))
            for s in range(1, n + 1):
                manifest["files"][f"{t['id']}_{s}.png"] = {
                    "room": rid, "kind": "item", "task": t["id"], "name": t["name"],
                    "style": s, "styles": int(t.get("styles", 0)),
                    "size": list(c.size), "box_tiles": size, "at_tiles": at,
                    "guide": os.path.relpath(guide, os.path.dirname(OUT)).replace("\\", "/"),
                    "ai_guide": f"art_guides/{rid}/ai/{t['id']}_{tag}.png", "aspect": tag}
        # Decor props with their own art (copies reuse another file and need nothing).
        props = [p for p in room.get("props", []) if "art" not in p]
        for p in props:
            rect = bounds(box_corners(p["at"], p["size"]))
            manifest["files"][f"{p['id']}.png"] = {
                "room": rid, "kind": "prop", "task": p["id"], "name": p["name"], "style": 0, "styles": 0,
                "size": [max(1, round((rect[2] - rect[0]) * SCALE)), max(1, round((rect[3] - rect[1]) * SCALE))],
                "box_tiles": p["size"], "at_tiles": p["at"]}
        print(f"{rid}: shell + {len(items)} items + {len(props)} props")
    mpath = os.path.join(OUT, "manifest.json")
    if only and os.path.exists(mpath):   # merge with the existing manifest
        old = json.load(open(mpath, encoding="utf-8"))
        old["files"].update(manifest["files"])
        manifest = old
    json.dump(manifest, open(mpath, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
    print(f"{len(manifest['files'])} art files listed in {mpath}")


if __name__ == "__main__":
    main()

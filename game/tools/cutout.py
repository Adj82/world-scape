"""Turn an AI image on a plain background into a game-ready transparent PNG.

    python game/tools/cutout.py <generated.png> <art file name> [--keep-bg]
    python game/tools/cutout.py ~/Downloads/clock.png foyer_clock_1.png
    python game/tools/cutout.py ~/Downloads/hall.png foyer_shell_haunted.png --keep-bg

What it does:
1. Finds the background colour from the image border (ask the tool for a flat
   solid background, e.g. pure magenta #FF00FF; see docs/prompts/).
2. Removes it by flood-filling from the edges, so the same colour INSIDE the
   object survives, with soft anti-aliased edges and colour-spill cleanup.
3. Deletes small stray islands (watermark sparkles, specks) and keeps the
   object (the largest pieces).
4. Trims to the object and fits it into the exact size the game stretches the
   art over (from art_guides/manifest.json, made by make_art_guides.py),
   keeping its proportions and anchoring it to the bottom centre. A warning is
   printed when the proportions differ a lot from the guide box.
5. Writes game/assets/art/<rooms|characters>/<art file name>.

Room shells (<room>_shell_haunted/restored.png) get the background removed
too (the corners around the diorama must be transparent), then the trimmed
room is STRETCHED to the exact target size so its corners line up with the
game's floor and walls. --keep-bg skips background removal entirely. Character portraits (wisp_happy.png etc.)
are fitted into 1024x1024.
"""
import json
import os
import sys
from collections import deque

from PIL import Image, ImageFilter

GAME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MANIFEST = os.path.join(os.path.dirname(GAME), "art_guides", "manifest.json")
CHARACTERS = ("wisp", "doorkeeper", "cook", "scholar", "musician", "child", "gardener", "lady")
HARD, SOFT = 38.0, 90.0      # colour distance: <= HARD is background, >= SOFT is object
MIN_ISLAND = 0.02            # pieces smaller than 2% of the biggest piece are removed


def dist(a, b):
    return ((a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2 + (a[2] - b[2]) ** 2) ** 0.5


def border_colour(img):
    w, h = img.size
    px = img.load()
    samples = []
    for x in range(0, w, max(1, w // 64)):
        samples += [px[x, 0][:3], px[x, h - 1][:3]]
    for y in range(0, h, max(1, h // 64)):
        samples += [px[0, y][:3], px[w - 1, y][:3]]
    return tuple(sorted(s[i] for s in samples)[len(samples) // 2] for i in range(3))


def remove_background(img):
    img = img.convert("RGBA")
    w, h = img.size
    px = img.load()
    bg = border_colour(img)
    alpha = [[255] * w for _ in range(h)]
    seen = [[False] * w for _ in range(h)]
    q = deque()
    for x in range(w):
        q.extend([(x, 0), (x, h - 1)])
    for y in range(h):
        q.extend([(0, y), (w - 1, y)])
    while q:   # flood fill through background-like pixels connected to the border
        x, y = q.popleft()
        if x < 0 or y < 0 or x >= w or y >= h or seen[y][x]:
            continue
        seen[y][x] = True
        d = dist(px[x, y][:3], bg)
        if d >= SOFT:
            continue
        alpha[y][x] = 0 if d <= HARD else int(255 * (d - HARD) / (SOFT - HARD))
        if d <= HARD:
            q.extend([(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)])
    for y in range(h):
        for x in range(w):
            a = alpha[y][x]
            r, g, b, _ = px[x, y]
            if 0 < a < 255:   # un-mix the background colour from edge pixels (despill)
                t = a / 255.0
                r, g, b = (max(0, min(255, int((c - bg[i] * (1 - t)) / t))) for i, c in enumerate((r, g, b)))
            px[x, y] = (r, g, b, a)
    return img, bg


def drop_islands(img):
    w, h = img.size
    a = img.getchannel("A").load()
    label = [[0] * w for _ in range(h)]
    sizes = {}
    n = 0
    for y in range(h):
        for x in range(w):
            if a[x, y] < 128 or label[y][x]:
                continue
            n += 1
            size = 0
            q = deque([(x, y)])
            label[y][x] = n
            while q:
                cx, cy = q.popleft()
                size += 1
                for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
                    if 0 <= nx < w and 0 <= ny < h and not label[ny][nx] and a[nx, ny] >= 128:
                        label[ny][nx] = n
                        q.append((nx, ny))
            sizes[n] = size
    if not sizes:
        return img, 0
    biggest = max(sizes.values())
    keep = {k for k, s in sizes.items() if s >= biggest * MIN_ISLAND}
    removed = len(sizes) - len(keep)
    mask = Image.new("L", (w, h), 0)
    mp = mask.load()
    for y in range(h):
        for x in range(w):
            if label[y][x] in keep:
                mp[x, y] = 255
    mask = mask.filter(ImageFilter.MaxFilter(5))   # keep the soft edge around kept pieces
    out_a = Image.composite(img.getchannel("A"), Image.new("L", (w, h), 0), mask)
    img.putalpha(out_a)
    return img, removed


def clean_edges(img, bg):
    """Shave 1 px off the outline and remove background-colour spill in a thin band
    along it, so no magenta fringe shows in game. Pixels deeper inside are untouched
    (purple wallpaper stays purple)."""
    a = img.getchannel("A")
    a = a.filter(ImageFilter.MinFilter(3))
    img.putalpha(a)
    band = a.point(lambda v: 255 if v > 0 else 0).filter(ImageFilter.MinFilter(9))   # interior
    px = img.load()
    bp = band.load()
    w, h = img.size
    # Spill is the background's dominant channels exceeding the rest; for magenta, r & b over g.
    hi = [i for i in range(3) if bg[i] > 128]
    lo = [i for i in range(3) if bg[i] <= 128]
    if not hi or not lo:
        return img
    for y in range(h):
        for x in range(w):
            r, g, b, al = px[x, y]
            if al == 0 or bp[x, y]:
                continue
            c = [r, g, b]
            m = min(c[i] for i in hi)
            ref = max(c[i] for i in lo)
            if m > ref:
                for i in hi:
                    c[i] -= (m - ref)
            px[x, y] = (c[0], c[1], c[2], al)
    return img


def fit(img, size, keep_bg, stretch=False):
    tw, th = size
    if keep_bg:
        return img.convert("RGB").resize((tw, th), Image.LANCZOS), 1.0
    box = img.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
    if box:
        img = img.crop(box)
    if stretch:
        ratio = (img.width / img.height) / (tw / th)
        return img.resize((tw, th), Image.LANCZOS), ratio
    w, h = img.size
    ratio = (w / h) / (tw / th)
    k = min(tw / w, th / h)
    img = img.resize((max(1, round(w * k)), max(1, round(h * k))), Image.LANCZOS)
    canvas = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    canvas.paste(img, ((tw - img.width) // 2, th - img.height), img)   # bottom centre
    return canvas, ratio


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    keep_bg = "--keep-bg" in sys.argv
    if len(args) != 2:
        print(__doc__)
        sys.exit(1)
    src, name = args
    if not name.endswith(".png"):
        name += ".png"
    if name.split("_")[0] in CHARACTERS:
        size, folder = (1024, 1024), "characters"
    else:
        files = json.load(open(MANIFEST, encoding="utf-8"))["files"] if os.path.exists(MANIFEST) else {}
        if name not in files:
            print(f"'{name}' isn't in {MANIFEST}. Run make_art_guides.py, and check the name "
                  "(e.g. foyer_clock_1.png, foyer_shell_haunted.png).")
            sys.exit(1)
        size, folder = tuple(files[name]["size"]), "rooms"
    stretch = name.split(".")[0].endswith(("_shell_haunted", "_shell_restored"))

    img = Image.open(src)
    if not keep_bg:
        img, bg = remove_background(img)
        img, removed = drop_islands(img)
        img = clean_edges(img, bg)
        print(f"background #{bg[0]:02x}{bg[1]:02x}{bg[2]:02x} removed; {removed} stray piece(s) dropped")
    out, ratio = fit(img, size, keep_bg, stretch)
    if stretch and not 0.9 <= ratio <= 1.1:
        print(f"WARNING: the room's proportions are {ratio:.2f}x the guide's, so stretching distorts it. "
              "Regenerate with the guide's exact framing (the room must touch all four edges).")
    elif not keep_bg and not stretch and not 0.8 <= ratio <= 1.25:
        print(f"WARNING: the object's proportions are {ratio:.2f}x the guide box's. It will look "
              "smaller than its box. Regenerate closer to the guide, or adjust the box in rooms.json.")
    dest_dir = os.path.join(GAME, "assets", "art", folder)
    os.makedirs(dest_dir, exist_ok=True)
    dest = os.path.join(dest_dir, name)
    out.save(dest)
    print(f"saved {dest} ({size[0]}x{size[1]})")


if __name__ == "__main__":
    main()

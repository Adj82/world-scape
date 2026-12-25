"""Turn an AI image on a plain background into a game-ready transparent PNG.

    python game/tools/cutout.py <generated.png> <art file name> [--keep-bg]
    python game/tools/cutout.py art_inbox/clock.png foyer_clock_1.png
    python game/tools/cutout.py art_inbox/hall.png foyer_shell_haunted.png

(For 4-objects-per-image sheets use split_batch.py, which shares this code.)

What it does:
1. Finds the background colour from the image border (prompts ask for a flat
   solid magenta #FF00FF; see docs/prompts/).
2. Removes it where it connects to the border, plus any enclosed patch of it
   bigger than a few pixels (gaps between chandelier arms, banisters, leaves),
   with soft anti-aliased edges and colour un-mixing.
3. Deletes small stray pieces: specks, and the AI tool's watermark sparkle in
   the bottom-right corner.
4. Shaves 1 px off the outline and removes background-colour spill along it;
   on items (not shells) it also fades strongly magenta-tinted pixels anywhere.
5. Trims to the object and fits it into the exact size the game stretches the
   art over (art_guides/manifest.json, from make_art_guides.py), keeping its
   proportions, anchored bottom centre. Room shells
   (<room>_shell_haunted/restored[_N].png) are stretched instead, so their
   corners line up with the game's floor and walls.
6. Writes game/assets/art/<folder>/<art file name>, and sets its Godot import
   to lossy WebP (quality LOSSY_QUALITY): about 14x smaller in the APK, and it looks the
   same at game size. `cutout.py --lossy-all` applies that to every art file already there.
Sprites aren't fitted into a box, only trimmed and scaled so their longer side is
SPRITE_SIDE[folder]: characters/ (full-body <id>_full_<state>.png are trimmed to the
figure, portraits keep their framing: split_batch.py crops them to the design box first),
mischiefs/ (<kind>_mischief.png, <kind>_hob.png), ui/ (star, coin, <game>_icon) and the
mini-game pieces in minigames/ (candle, seance_table).
Mini-game backdrops (minigames/<lab|seance|garden>_bg.png) keep their background: the
sparkle mark is painted out of the corner and the picture is cropped to 1920x1080.
--keep-bg skips background removal and only resizes.
"""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageOps
from scipy import ndimage

GAME = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MANIFEST = os.path.join(os.path.dirname(GAME), "art_guides", "manifest.json")
CHARACTERS = ("wisp", "doorkeeper", "cook", "scholar", "musician", "child", "gardener", "lady")
MISCHIEFS = ("dustling", "crumblin", "inkmite", "hushling", "button_imp", "thistlewick", "mothkin", "shadow")
UI_ICONS = ("star", "coin", "potion_sort_icon", "seance_icon", "cursed_vines_icon")
PIECES = ("candle", "seance_table")
BACKDROPS = ("lab", "seance", "garden")
SPRITE_SIDE = {"characters": 1024, "mischiefs": 512, "ui": 512, "minigames": 1024}
SCREEN = (1920, 1080)
HARD, SOFT = 38.0, 90.0      # colour distance: <= HARD is background, >= SOFT is object
MIN_PIECE = 0.02             # pieces smaller than 2% of the biggest piece are dropped
MIN_SPRITE_PIECE = 0.005     # ...0.5% for creatures, icons and pieces (a Dustling's dust puffs, a Hummer's note)
CORNER = (0.74, 0.72)        # watermark zone: right 26%, bottom 28% of the picture
LOSSY_QUALITY = 0.8         # Godot import of all game art: lossy WebP at this quality
HOLE = 6                     # enclosed background patches at least this big are holes, not paint


def load_rgb(path):
    return np.asarray(Image.open(path).convert("RGB")).astype(np.float32)


def border_colour(rgb):
    b = np.concatenate([rgb[0], rgb[-1], rgb[:, 0], rgb[:, -1]])
    return np.median(b, axis=0)


def remove_background(rgb):
    """-> (RGBA uint8 array, background colour)."""
    h, w, _ = rgb.shape
    bg = border_colour(rgb)
    d = np.sqrt(((rgb - bg) ** 2).sum(axis=2))
    lab, n = ndimage.label(d <= HARD)
    edge = np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))
    sizes = ndimage.sum(np.ones_like(d), lab, np.arange(1, n + 1)) if n else np.array([])
    holes = np.nonzero(sizes >= HOLE)[0] + 1
    hard = np.isin(lab, np.union1d(edge[edge > 0], holes))
    near = ndimage.binary_dilation(hard, iterations=3)
    soft = near & ~hard & (d < SOFT)
    alpha = np.full((h, w), 255.0, np.float32)
    alpha[hard] = 0
    alpha[soft] = 255 * (d[soft] - HARD) / (SOFT - HARD)
    out = rgb.copy()
    t = (alpha / 255.0)[..., None]
    semi = (alpha > 0) & (alpha < 255)
    out[semi] = np.clip((rgb[semi] - bg * (1 - t[semi])) / np.maximum(t[semi], 1e-3), 0, 255)
    rgba = np.dstack([out, alpha]).clip(0, 255).astype(np.uint8)
    return rgba, bg


def pieces(alpha, merge=2):
    """Label the opaque pieces (pieces closer than `merge` px count as one)."""
    solid = alpha >= 128
    grown = ndimage.binary_dilation(solid, iterations=merge) if merge else solid
    lab, n = ndimage.label(grown)
    lab[~solid] = 0
    idx = np.arange(1, n + 1)
    sizes = ndimage.sum(solid, lab, idx) if n else np.array([])
    return lab, n, sizes


def is_watermark(lab, i, h, w):
    ys, xs = np.nonzero(lab == i)
    return xs.min() > w * CORNER[0] and ys.min() > h * CORNER[1] and len(xs) < 0.01 * w * h


def keep_mask(lab, keep_ids):
    return ndimage.binary_dilation(np.isin(lab, list(keep_ids)), iterations=3)


def drop_strays(rgba):
    """Keeps the object; drops specks and the corner watermark. -> (rgba, dropped)."""
    h, w = rgba.shape[:2]
    lab, n, sizes = pieces(rgba[..., 3])
    if n == 0:
        return rgba, 0
    big = sizes.max()
    keep = {i + 1 for i in range(n) if sizes[i] >= big * MIN_PIECE and not is_watermark(lab, i + 1, h, w)}
    rgba = rgba.copy()
    rgba[..., 3] = np.where(keep_mask(lab, keep), rgba[..., 3], 0)
    return rgba, n - len(keep)


def clean_edges(rgba, bg):
    """Shave 1 px off the outline and remove background spill in a thin band along it."""
    rgba = rgba.copy()
    a = ndimage.minimum_filter(rgba[..., 3], size=3)
    rgba[..., 3] = a
    interior = ndimage.binary_erosion(a > 0, iterations=4)
    band = (a > 0) & ~interior
    hi = [i for i in range(3) if bg[i] > 128]
    lo = [i for i in range(3) if bg[i] <= 128]
    if hi and lo:
        c = rgba[..., :3].astype(np.int16)
        m = c[..., hi].min(axis=2)
        ref = c[..., lo].max(axis=2)
        spill = np.where(band & (m > ref), m - ref, 0)
        for i in hi:
            c[..., i] -= spill
        rgba[..., :3] = c.clip(0, 255).astype(np.uint8)
    return rgba


def fade_tint(rgba, bg, lo=50, hi=170):
    """Items only: fade out pixels strongly tinted by the background colour anywhere in the
    object (half-see-through leaves the AI blended with magenta). Mild tints, like pink
    crystals or plum cloth, are below `lo` and stay as they are."""
    hi_ch = [i for i in range(3) if bg[i] > 128]
    lo_ch = [i for i in range(3) if bg[i] <= 128]
    if not hi_ch or not lo_ch:
        return rgba
    rgba = rgba.copy()
    c = rgba[..., :3].astype(np.float32)
    s = c[..., hi_ch].min(axis=2) - c[..., lo_ch].max(axis=2)
    k = np.clip((s - lo) / (hi - lo), 0, 1)
    rgba[..., 3] = (rgba[..., 3] * (1 - k)).astype(np.uint8)
    cut = np.clip(s - lo, 0, None)
    for i in hi_ch:
        c[..., i] -= cut
    rgba[..., :3] = c.clip(0, 255).astype(np.uint8)
    return rgba


def fit(img, size, stretch=False):
    """Trim to the object, then fit (bottom centre) or stretch into size. -> (image, ratio)."""
    tw, th = size
    box = img.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
    if box:
        img = img.crop(box)
    ratio = (img.width / img.height) / (tw / th)
    if stretch:
        return img.resize((tw, th), Image.LANCZOS), ratio
    k = min(tw / img.width, th / img.height)
    img = img.resize((max(1, round(img.width * k)), max(1, round(img.height * k))), Image.LANCZOS)
    canvas = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
    canvas.paste(img, ((tw - img.width) // 2, th - img.height), img)
    return canvas, ratio


def manifest():
    return json.load(open(MANIFEST, encoding="utf-8"))["files"] if os.path.exists(MANIFEST) else {}


def is_backdrop(name):
    stem = name.removesuffix(".png")
    return stem.endswith("_bg") and stem[:-3] in BACKDROPS


def min_piece(name):
    t = target_for(name, {})
    return MIN_SPRITE_PIECE if t and t[1] in ("mischiefs", "ui", "minigames") else MIN_PIECE


def target_for(name, files=None):
    """-> (size, folder, stretch) for an art file name, or None if unknown."""
    stem = name.removesuffix(".png")
    if stem.split("_")[0] in CHARACTERS:
        return (1024, 1024), "characters", False
    kind, _, form = stem.rpartition("_")
    if kind in MISCHIEFS and form in ("mischief", "hob"):
        return (512, 512), "mischiefs", False
    if stem in UI_ICONS:
        return (512, 512), "ui", False
    if stem in PIECES:
        return (1024, 1024), "minigames", False
    if is_backdrop(name):
        return SCREEN, "minigames", True
    files = files if files is not None else manifest()
    if name not in files:
        return None
    stretch = "_shell_" in name
    return tuple(files[name]["size"]), "rooms", stretch


def set_lossy(png):
    """Make Godot import this art file as lossy WebP. Writes the .import file before
    Godot's first import if needed (Godot keeps the [params] it finds there)."""
    imp = png + ".import"
    want = {"compress/mode": "1", "compress/lossy_quality": str(LOSSY_QUALITY)}
    if not os.path.exists(imp):
        lines = ['[remap]', '', 'importer="texture"', 'type="CompressedTexture2D"', '', '[params]', '']
        lines += [f"{k}={v}" for k, v in want.items()]
        open(imp, "w", encoding="utf-8", newline="\n").write("\n".join(lines) + "\n")
        return
    out = []
    for line in open(imp, encoding="utf-8").read().splitlines():
        k = line.split("=", 1)[0]
        out.append(f"{k}={want[k]}" if k in want else line)
    open(imp, "w", encoding="utf-8", newline="\n").write("\n".join(out) + "\n")


def save_sprite(img, name, folder, trim):
    if trim:
        box = img.getchannel("A").point(lambda v: 255 if v > 8 else 0).getbbox()
        if box:
            img = img.crop(box)
    k = SPRITE_SIDE[folder] / max(img.width, img.height)
    img = img.resize((max(1, round(img.width * k)), max(1, round(img.height * k))), Image.LANCZOS)
    dest_dir = os.path.join(GAME, "assets", "art", folder)
    os.makedirs(dest_dir, exist_ok=True)
    dest = os.path.join(dest_dir, name)
    img.save(dest)
    set_lossy(dest)
    return dest, ""


def remove_sparkle(img):
    """Full pictures (backdrops): the AI tool stamps a small light sparkle in the
    bottom-right corner. Covers it with the picture just to its left (real texture, not
    a smudge), blended in with a soft edge. -> (image, found)."""
    a = np.asarray(img.convert("RGB")).astype(np.float32)
    h, w = a.shape[:2]
    y0, x0 = int(h * CORNER[1]), int(w * CORNER[0])
    lum = a[y0:, x0:].mean(axis=2)
    bright = (lum - ndimage.gaussian_filter(lum, w * 0.02)) > 24
    lab, n = ndimage.label(bright)
    best, best_size = 0, 0
    for i, sl in enumerate(ndimage.find_objects(lab), 1):
        bh, bw = sl[0].stop - sl[0].start, sl[1].stop - sl[1].start
        size = int((lab[sl] == i).sum())
        if max(bh, bw) < w * 0.08 and size > best_size:   # sparkle-sized, not a long highlight
            best, best_size = i, size
    if best_size < 40:
        return img, False
    m = np.zeros((h, w), bool)
    m[y0:, x0:] = ndimage.binary_dilation(lab == best, iterations=max(3, int(w * 0.004)))
    xs = np.nonzero(m.any(axis=0))[0]
    dx = int(xs[-1] - xs[0] + 1 + w * 0.01)
    src = np.roll(a, dx, axis=1)                       # the picture shifted right: pixel x shows x - dx
    soft = np.maximum(ndimage.gaussian_filter(m.astype(np.float32), w * 0.003), m)[..., None]
    a = a * (1 - soft) + src * soft
    return Image.fromarray(a.clip(0, 255).astype(np.uint8), "RGB"), True


def save_backdrop(src, name):
    img, found = remove_sparkle(Image.open(src))
    img = ImageOps.fit(img, SCREEN, Image.LANCZOS)
    dest_dir = os.path.join(GAME, "assets", "art", "minigames")
    os.makedirs(dest_dir, exist_ok=True)
    dest = os.path.join(dest_dir, name)
    img.save(dest)
    set_lossy(dest)
    return dest, "" if found else f"NOTE {name}: no sparkle mark found in the corner; check it by eye."


def save_art(img, name, size, folder, stretch, ratio_check=True, trim=None):
    if folder in SPRITE_SIDE and not stretch:
        if folder == "characters" and trim is None:
            trim = "_full_" in name
        return save_sprite(img, name, folder, True if trim is None else trim)
    out, ratio = fit(img, size, stretch)
    warn = ""
    if ratio_check and stretch and not 0.9 <= ratio <= 1.1:
        warn = (f"WARNING {name}: the room's proportions are {ratio:.2f}x the guide's; stretching distorts "
                "it. Regenerate with the guide's exact framing.")
    elif ratio_check and not stretch and not 0.8 <= ratio <= 1.25:
        warn = (f"WARNING {name}: the object's proportions are {ratio:.2f}x its box's, so it will look "
                "smaller than its box. Regenerate closer to the guide, or adjust the box in rooms.json.")
    dest_dir = os.path.join(GAME, "assets", "art", folder)
    os.makedirs(dest_dir, exist_ok=True)
    dest = os.path.join(dest_dir, name)
    out.save(dest)
    set_lossy(dest)
    return dest, warn


def main():
    if sys.argv[1:] == ["--lossy-all"]:
        n = 0
        for folder in ("rooms", "characters", "mischiefs", "ui", "minigames"):
            d = os.path.join(GAME, "assets", "art", folder)
            for f in sorted(os.listdir(d)) if os.path.isdir(d) else []:
                if f.endswith(".png"):
                    set_lossy(os.path.join(d, f))
                    n += 1
        print(f"{n} art files set to lossy WebP; run godot --path game --headless --import to apply")
        return
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    keep_bg = "--keep-bg" in sys.argv
    if len(args) != 2:
        print(__doc__)
        sys.exit(1)
    src, name = args
    if not name.endswith(".png"):
        name += ".png"
    t = target_for(name)
    if t is None:
        print(f"'{name}' isn't in {MANIFEST}. Run make_art_guides.py, and check the name "
              "(e.g. foyer_clock_1.png, foyer_shell_haunted.png).")
        sys.exit(1)
    size, folder, stretch = t
    if is_backdrop(name):
        dest, note = save_backdrop(src, name)
        print(note or f"sparkle mark painted out of the corner")
        print(f"saved {dest} ({size[0]}x{size[1]})")
        return
    if keep_bg:
        img = Image.open(src).convert("RGB").resize(size, Image.LANCZOS)
        dest = os.path.join(GAME, "assets", "art", folder, name)
        os.makedirs(os.path.dirname(dest), exist_ok=True)
        img.save(dest)
        set_lossy(dest)
        print(f"saved {dest}")
        return
    rgba, bg = remove_background(load_rgb(src))
    rgba, dropped = drop_strays(rgba)
    rgba = clean_edges(rgba, bg)
    if not stretch and folder != "characters":
        rgba = fade_tint(rgba, bg)
    print(f"background #{int(bg[0]):02x}{int(bg[1]):02x}{int(bg[2]):02x} removed; {dropped} stray piece(s) dropped")
    dest, warn = save_art(Image.fromarray(rgba, "RGBA"), name, size, folder, stretch)
    if warn:
        print(warn)
    print(f"saved {dest} ({size[0]}x{size[1]})")


if __name__ == "__main__":
    main()

"""Cut a generated batch sheet (up to 6 objects or cast drawings) into the separate game art files.

    python game/tools/split_batch.py art_inbox/foyer_b1.png
    python game/tools/split_batch.py art_inbox/my_download.png foyer_b1

The batch id comes from the file name unless given. Layouts are in
art_guides/batches.json (written by make_batches.py). Each opaque piece goes to
the object whose cell contains its centre, so objects that drift a little or
touch a neighbour's cell still land in the right file. Then the usual cut-out
cleanup and fitting runs (cutout.py), and the files go to game/assets/art/rooms/.
"""
import json
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cutout   # noqa: E402

BATCHES = os.path.join(os.path.dirname(cutout.MANIFEST), "batches.json")


def main():
    args = sys.argv[1:]
    if not args or len(args) > 2:
        print(__doc__)
        sys.exit(1)
    src = args[0]
    bid = args[1] if len(args) == 2 else os.path.splitext(os.path.basename(src))[0]
    batches = json.load(open(BATCHES, encoding="utf-8"))
    if bid not in batches:
        print(f"Unknown batch '{bid}'. Known: {', '.join(sorted(batches))}")
        sys.exit(1)
    b = batches[bid]
    files = cutout.manifest()
    rgb = cutout.load_rgb(src)
    h, w = rgb.shape[:2]
    want = b["sheet"][0] / b["sheet"][1]
    if abs((w / h) / want - 1) > 0.08:
        print(f"WARNING: the image is {w}x{h} but batch {bid} was laid out for aspect {b['aspect']}. "
              "Positions may not match: regenerate with the right aspect ratio.")
    rgba, bg = cutout.remove_background(rgb)
    lab, n, sizes = cutout.pieces(rgba[..., 3], merge=2)
    cells = b["cells"]
    names = list(cells)
    owner = {}   # piece id -> art name
    centres = {}
    for i in range(1, n + 1):
        if sizes[i - 1] < 30:
            continue
        if cutout.is_watermark(lab, i, h, w):
            continue
        ys, xs = np.nonzero(lab == i)
        cx, cy = xs.mean() / w, ys.mean() / h
        centres[i] = (cx, cy)
        best, bd = None, 9e9
        for name, (x0, y0, cw, ch) in cells.items():
            inside = x0 <= cx <= x0 + cw and y0 <= cy <= y0 + ch
            dx, dy = cx - (x0 + cw / 2), cy - (y0 + ch / 2)
            d = (0 if inside else 10) + dx * dx + dy * dy
            if d < bd:
                best, bd = name, d
        owner[i] = best
    problems = []
    for name in names:
        ids = [i for i, o in owner.items() if o == name]
        if not ids:
            problems.append(f"{name}: nothing found in its spot. Regenerate this one.")
            continue
        biggest = max(sizes[i - 1] for i in ids)
        ids = [i for i in ids if sizes[i - 1] >= biggest * cutout.min_piece(name)]
        mask = cutout.keep_mask(lab, ids)
        one = rgba.copy()
        one[..., 3] = np.where(mask, one[..., 3], 0)
        one = cutout.clean_edges(one, bg)
        t = cutout.target_for(name, files)
        if t is None:
            problems.append(f"{name}: not in the manifest (run make_art_guides.py).")
            continue
        size, folder, stretch = t
        if not stretch and folder != "characters":   # character colours (Pip's pinks) are meant
            one = cutout.fade_tint(one, bg)
        img = Image.fromarray(one, "RGBA")
        box = b.get("boxes", {}).get(name)          # a portrait: keep its framing (the design box)
        if box:
            img = img.crop((round(box[0] * w), round(box[1] * h), round((box[0] + box[2]) * w), round((box[1] + box[3]) * h)))
        dest, warn = cutout.save_art(img, name, size, folder, stretch, trim=not box)
        with Image.open(dest) as done:
            print(f"saved {name} ({done.width}x{done.height})")
        if warn:
            problems.append(warn)
    for p in problems:
        print(p)
    if not problems:
        print(f"{bid}: all {len(names)} objects saved.")


if __name__ == "__main__":
    main()

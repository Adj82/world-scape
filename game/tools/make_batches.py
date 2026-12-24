"""Group a room's item art 4 per image ("batches"), so each AI generation makes 4 objects.

    python game/tools/make_batches.py foyer          # items whose art doesn't exist yet
    python game/tools/make_batches.py foyer --all    # every item, even ones already done

Needs art_guides/manifest.json (make_art_guides.py) and
docs/prompts/descriptions/<room>.json. Writes:
  art_guides/<room>/batches/<batch id>.png   the guide sheet to upload as Image 1
  art_guides/batches.json                    where each object sits on each sheet
  docs/prompts/<room>_batches.md             one ready-to-paste prompt per sheet
Then: python game/tools/split_batch.py art_inbox/<batch id>.png
Grouping: the 3 style variants of an item always share a sheet (consistent
look); similar shapes are grouped; each sheet gets the layout that gives its
smallest object the most pixels. Room shells are never batched.
"""
import json
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_art_guides as guides   # noqa: E402

ROOT = os.path.dirname(guides.ROOT)
DESC = os.path.join(ROOT, "docs", "prompts", "descriptions")
BATCHES = os.path.join(guides.OUT, "batches.json")
ART = os.path.join(guides.ROOT, "assets", "art", "rooms")
STYLE_REF = "docs/prompts/style_refs/item_style_clock.jpg"

# Pixel sizes Google's image models return for each aspect ratio (observed).
SHEETS = {"1:1": (2048, 2048), "16:9": (2720, 1530), "9:16": (1530, 2720)}
LAYOUTS = [  # name, aspect, cols, rows, position names (reading order)
    ("2x2", "1:1", 2, 2, ["top-left", "top-right", "bottom-left", "bottom-right"]),
    ("4x1", "16:9", 4, 1, ["far left", "second from the left", "second from the right", "far right"]),
    ("3x1", "16:9", 3, 1, ["left", "middle", "right"]),
    ("2x2w", "16:9", 2, 2, ["top-left", "top-right", "bottom-left", "bottom-right"]),
    ("2x1", "16:9", 2, 1, ["left", "right"]),
    ("1x2", "9:16", 1, 2, ["top", "bottom"]),
    ("2x2t", "9:16", 2, 2, ["top-left", "top-right", "bottom-left", "bottom-right"]),
    ("3x2", "16:9", 3, 2, ["top-left", "top-middle", "top-right", "bottom-left", "bottom-middle", "bottom-right"]),
    ("2x3", "9:16", 2, 3, ["top-left", "top-right", "middle-left", "middle-right", "bottom-left", "bottom-right"]),
]
ARRANGEMENT = {"2x2": "in a 2x2 grid", "2x2w": "in a 2x2 grid", "2x2t": "in a 2x2 grid",
               "4x1": "in one row of 4", "3x1": "in one row of 3", "2x1": "side by side",
               "1x2": "one above the other", "3x2": "in 2 rows of 3", "2x3": "in 3 rows of 2"}
FILL = 0.80          # an object may use 80% of its cell
CORNER_NUDGE = 0.07  # the bottom-right cell's object moves up-left: the watermark lives there

FRONT = {
    "right_wall": "It stands against a back-right wall: its FRONT faces the lower left, painted on the block's left-hand face.",
    "left_wall": "It sits flat on a back-left wall: its FRONT faces the lower right, painted on the block's right-hand face; the left face is only a thin edge.",
    "left_wall_stairs": "It runs along a back-left wall: the steps face the lower left and rise towards the back; the banister runs along the open right-hand side.",
    "free": "It stands freely on the floor and fills the block's outline.",
    "floor": "It lies completely flat on the floor and fills the thin slab's top face exactly.",
    "left_wall_stand": "It stands on the floor against a back-left wall: its FRONT faces the lower right, painted on the block's right-hand face.",
    "faces_left": "It stands freely on the floor, turned so its FRONT faces the lower left (the block's left-hand face).",
    "faces_right": "It stands freely on the floor, turned so its FRONT faces the lower right (the block's right-hand face).",
    "on_top": "It stands on top of another piece of furniture (not shown): paint only the object itself, filling the block.",
    "hanging": "It hangs from the ceiling on a short chain: the chain's top end touches the top of the block and the body fills the rest. No ceiling, no floor.",
}

PROMPT = """Image 1 is a sheet of {n} grey placeholder blocks on a flat magenta background, arranged {arrangement}. Each block shows the exact position, size and viewing angle of one game object. Image 2 shows the art style to match exactly: the same painterly rendering, soft warm-brown outlines, level of detail and lighting.

Repaint EVERY block as the object listed for its position below. Each object must exactly fill its own block's outline, in the same isometric game view as the blocks (2:1 isometric, orthographic, no perspective: looking down about 30 degrees, turned 45 degrees). Keep each object in its own place, separate from the others, with clear magenta space between them.{empty}

{lines}

All objects are freshly restored: clean, warm and loved. Style: 2D painted game assets for a cozy-spooky casual mobile game, soft painterly shading, slightly chunky rounded shapes, clean edges, storybook warmth, readable at small size. Light comes from the upper left: tops lightest, left-facing sides mid-tone, right-facing sides darkest.

Background: one perfectly flat solid magenta colour (#FF00FF) everywhere between and around the objects, with no floor, no walls, no shadows and nothing else. Keep the bottom-right corner of the picture empty.

Avoid: perspective distortion, objects touching or overlapping, swapping positions, a different angle, a front-on view, text, labels, numbers, a signature, a border around the picture, extra objects, a room, cast shadows, a photorealistic look, a 3D render look, pixel art."""


def units_for(room, files, desc, redo_all):
    """Items still to make, grouped per task (its style variants together)."""
    by_task = {}
    for name, v in files.items():
        if v["room"] != room or v["kind"] != "item":
            continue
        if not redo_all and os.path.exists(os.path.join(ART, name)):
            continue
        by_task.setdefault(v["task"], []).append(name)
    units = []
    for task, names in by_task.items():
        names.sort()
        w, h = files[names[0]]["size"]
        units.append({"task": task, "names": names, "tall": h / w})
    units.sort(key=lambda u: (-len(u["names"]), -u["tall"]))
    return units


def pack(units, most=4):
    """First-fit: groups of up to `most` images, variants never split, similar shapes together."""
    groups = []
    for u in sorted(units, key=lambda u: -u["tall"]):
        for g in groups:
            if sum(len(x["names"]) for x in g) + len(u["names"]) <= most:
                g.append(u)
                break
        else:
            groups.append([u])
    return groups


def score(layout, sizes):
    _, aspect, cols, rows, _ = layout
    if cols * rows < len(sizes):
        return -1, None
    sw, sh = SHEETS[aspect]
    cw, ch = sw / cols, sh / rows
    worst = 9e9
    for (w, h) in sizes:
        k = min(cw * FILL / w, ch * FILL / h)
        worst = min(worst, k)
    # Prefer layouts without empty cells when the scores are close.
    return worst - 0.02 * (cols * rows - len(sizes)), (sw, sh, cw, ch)


def render_box(files, name):
    v = files[name]
    at, size = v["at_tiles"], v["box_tiles"]
    old, guides.BG = guides.BG, guides.MAGENTA
    try:
        c = guides.Canvas(guides.bounds(guides.box_corners(at, size)))
        guides.draw_box(c, at, size)
        return c.final()
    finally:
        guides.BG = old


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if len(args) != 1:
        print(__doc__)
        sys.exit(1)
    room = args[0]
    redo_all = "--all" in sys.argv
    files = json.load(open(os.path.join(guides.OUT, "manifest.json"), encoding="utf-8"))["files"]
    desc = json.load(open(os.path.join(DESC, room + ".json"), encoding="utf-8"))
    groups = pack(units_for(room, files, desc, redo_all))
    all_batches = json.load(open(BATCHES, encoding="utf-8")) if os.path.exists(BATCHES) else {}
    # Batches that already came back (art_inbox/<id>.png) stay: split_batch.py needs their layout.
    inbox = os.path.join(ROOT, "art_inbox")
    for k in [k for k in all_batches if all_batches[k]["room"] == room]:
        if not os.path.exists(os.path.join(inbox, k + ".png")):
            del all_batches[k]
    first = 1 + max([int(k.rsplit("_b", 1)[1]) for k in all_batches
                     if all_batches[k]["room"] == room and k.rsplit("_b", 1)[-1].isdigit()] or [0])
    out_dir = os.path.join(guides.OUT, room, "batches")
    os.makedirs(out_dir, exist_ok=True)

    md = [f"# {desc['room_name']}: batched image prompts (4 objects per image)", "",
          f"Generated by `python game/tools/make_batches.py {room}`. Each prompt makes up to 4 objects at once.",
          "For each batch: attach the two files, set the aspect ratio, paste the prompt, generate, and save the best result as",
          "`art_inbox/<batch id>.png`. Then tell Claude, or run `python game/tools/split_batch.py art_inbox/<batch id>.png`,",
          "which cuts it into the separate game files and puts them in the game.",
          "If one object comes out wrong, regenerate just that one with its single prompt in "
          f"`docs/prompts/{room}.md` (or redo the batch).", "",
          f"Room shells are not batched: see `docs/prompts/{room}.md`.", ""]
    if not groups:
        md.append("_Every item in this room already has art. Use `--all` to batch them again._")
    for gi, g in enumerate(groups, first):
        names = [n for u in g for n in u["names"]]
        sizes = [tuple(files[n]["size"]) for n in names]
        best, geo, lay = -1, None, None
        for layout in LAYOUTS:
            s, gg = score(layout, sizes)
            if s > best:
                best, geo, lay = s, gg, layout
        lname, aspect, cols, rows, posnames = lay
        sw, sh, cw, ch = geo
        sheet = Image.new("RGB", (sw, sh), guides.MAGENTA)
        cells = {}
        lines = []
        for i, name in enumerate(names):
            col, row = i % cols, i // cols
            box = render_box(files, name)
            w, h = files[name]["size"]
            k = min(cw * FILL / w, ch * FILL / h)
            img = box.resize((max(1, round(w * k)), max(1, round(h * k))), Image.LANCZOS)
            x = col * cw + (cw - img.width) / 2
            y = row * ch + (ch - img.height) / 2
            if col == cols - 1 and row == rows - 1:
                x -= cw * CORNER_NUDGE
                y -= ch * CORNER_NUDGE
            sheet.paste(img, (round(x), round(y)))
            cells[name] = [col * cw / sw, row * ch / sh, cw / sw, ch / sh]
            v = files[name]
            t = desc["items"].get(v["task"])
            if t is None:
                look, subject, front = "(no description yet)", v["name"], "free"
            else:
                subject, front = t["subject"], t["front"]
                look = t["styles"][v["style"] - 1].split(": ", 1)[-1] if v["styles"] else t["look"]
            lines.append(f"- {posnames[i].upper()}: {subject}. {FRONT[front]} Look: {look}.")
        bid = f"{room}_b{gi}"
        path = os.path.join(out_dir, bid + ".png")
        sheet.save(path)
        empty = len(names) < cols * rows
        all_batches[bid] = {"room": room, "aspect": aspect, "layout": lname, "cols": cols, "rows": rows,
                            "sheet": [sw, sh], "cells": cells}
        arrangement = ARRANGEMENT[lname]
        prompt = PROMPT.format(n=len(names), arrangement=arrangement, lines="\n".join(lines),
                               empty=" The remaining space stays empty magenta." if empty else "")
        px = int(best * 100)
        md += [f"## Batch `{bid}`: " + ", ".join(f"`{n}`" for n in names), "",
               f"**Attach:** Image 1 = `art_guides/{room}/batches/{bid}.png`, Image 2 = `{STYLE_REF}` · "
               f"**Aspect:** {aspect} · **Save as:** `art_inbox/{bid}.png`", "",
               "```", prompt, "```", ""]
        if best < 0.95:
            md.insert(len(md) - 5, f"_Note: the smallest object gets about {px}% of the pixels the game needs; "
                                    "fine for a first pass, use the single prompt if it looks soft._")
        print(f"{bid}: {len(names)} images, layout {lname} ({aspect}), resolution {min(px, 999)}% of target")
    json.dump(all_batches, open(BATCHES, "w", encoding="utf-8"), indent=1)
    mdpath = os.path.join(ROOT, "docs", "prompts", f"{room}_batches.md")
    open(mdpath, "w", encoding="utf-8", newline="\n").write("\n".join(md))
    print(f"wrote {mdpath}")


if __name__ == "__main__":
    main()

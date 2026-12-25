"""Build one part of the art plan as a ready-made task for Google Flow, run by the
Claude in Chrome (it's on another account, so everything it needs goes in one paste).

    python game/tools/make_flow_task.py plan     # the parts, and how many generations each needs
    python game/tools/make_flow_task.py 1        # build art_guides/upload/part1/
    python game/tools/make_flow_task.py 5        # part 5, the cast (needs tools/render_cast.gd first)
    python game/tools/make_flow_task.py 6        # part 6, the Mischiefs and Hobs  } need
    python game/tools/make_flow_task.py 7        # part 7, the mini-game art       } tools/render_sprite_guides.gd

Writes art_guides/upload/part<N>/:
  README.txt            what you do: upload the pictures to Flow, paste the task
  PASTE_TO_CLAUDE.txt   the step-by-step task for the Claude in Chrome
  *.png / *.jpg         guide sheets, room guides and the 3 style references
  jobs.json             what each download is, in order (collect_art.py reads it)
and adds the part's sheets to art_guides/batches.json (split_batch.py needs them).

Only art that doesn't exist yet goes in (plus REDO). Needs art_guides/manifest.json
(make_art_guides.py) and docs/prompts/descriptions/<room>.json.
"""
import json
import os
import re
import shutil
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_art_guides as guides   # noqa: E402
import make_batches as mb          # noqa: E402

ROOT = mb.ROOT
UPLOAD = os.path.join(guides.OUT, "upload")
INBOX = os.path.join(ROOT, "art_inbox")
ART = mb.ART

PARTS = {1: ["foyer", "kitchen"], 2: ["library", "music_room"], 3: ["nursery", "garden"], 4: ["attic", "ballroom"]}
REDO = {"foyer_windows_1.png": "the first try had a cream plaster panel around the window"}
ITEMS_PER_SHEET, PROPS_PER_SHEET = 4, 6
TRIES = 2

# Style references, uploaded with every part under these names.
REFS = {
    "A_style_reference.jpg": (os.path.join(ROOT, "docs", "prompts", "style_refs", "item_style_clock.jpg"), None),
    "B_haunted_room_style.png": (os.path.join(guides.OUT, "foyer", "upload", "B_haunted_foyer.png"), 1600),
    "C_restored_room_style.png": (os.path.join(INBOX, "foyer_shell_restored_1.png"), 1600),
}
FLOW_ASPECT = {"1x1": "1:1", "3x4": "3:4", "4x3": "4:3", "9x16": "9:16", "16x9": "16:9"}

SHELL_HAUNTED = """Image 1 is a simple placeholder of an empty {kind} seen as a cut-away diorama: {parts}, on a magenta background. Image 2 is a room from the same game: copy its painting style, soft outlines, level of detail and moonlit mood, but NOT its wallpaper, colours or anything in it.

Repaint Image 1 as {haunted}. Keep exactly the same shape, angle and framing: {keep} must stay in exactly the same position and size as in Image 1, touching the same edges of the picture. Isometric game view (2:1 isometric, orthographic, no perspective).

It is EMPTY: {empty}. These are added later as separate pieces. Moody but gentle and cute, never scary. Colours: deep purple-black #1B1424, dusty violet #3A3350, cold grey #5E6B73, a touch of ghostly mint #A8F0E0 in the moonlight. Light comes from the upper left: the right-hand {side} is lit and the left-hand {side} is in shade.

Style: 2D painted game background for a cozy-spooky casual mobile game, soft painterly shading, clean shapes, storybook look. Background: around the diorama, one perfectly flat solid magenta colour (#FF00FF), exactly like Image 1. Keep the bottom-right corner of the picture empty.

Avoid: {avoid}, people, ghosts, text, perspective distortion, a different camera angle, cropping the {kind}, a photorealistic look, a 3D render look, pixel art, horror, blood, skulls."""

SHELL_RESTORED = """Image 1 is the empty {name} of a haunted mansion. Image 2 is a finished room from the same game: match its warm, restored painting style and golden lighting, but NOT its wallpaper, colours or shape.

Make the {kind} in Image 1 fully restored, keeping everything in exactly the same place, shape and angle: the same {keep} and framing, and the same flat magenta background. Now it is {restored}, with {wall}. The right-hand {side} is lit and the left-hand {side} is in soft shade. Still EMPTY: {empty}. Colours: lamp gold #F4C77B, brick red #C8553D, leaf green #6B8F4E, cream #F6EEDC. Keep the bottom-right corner of the picture empty.

Avoid: changing the {kind}'s shape or angle, {avoid}, text, a photorealistic look, a 3D render look."""

INDOOR = {"kind": "room", "side": "wall", "keep": "the floor, both walls and the base",
          "parts": "a floor, two back walls meeting at the back corner and a thick base under the floor",
          "empty": "no furniture, no doors, no windows, no stairs, no fireplace, no pictures, no lamps, no rug, no cobwebs",
          "avoid": "furniture"}
OUTDOOR = {"kind": "garden", "side": "hedge", "keep": "the lawn, both hedges and the base",
           "parts": "a lawn, two tall walls of hedge along the two back sides meeting at the back corner, and a thick soil base under the lawn",
           "empty": "no gate, no trees, no flowers, no rose bushes, no fountain, no paths, no benches, no lamps, no furniture",
           "avoid": "trees, flowers, furniture"}


def load_desc(room):
    return json.load(open(os.path.join(mb.DESC, room + ".json"), encoding="utf-8"))


def missing(files, room, kind):
    return sorted(n for n, v in files.items()
                  if v["room"] == room and v["kind"] == kind and (n in REDO or not os.path.exists(os.path.join(ART, n))))


def units(files, names):
    by = {}
    for n in names:
        by.setdefault(files[n]["task"], []).append(n)
    return [{"task": t, "names": sorted(ns), "tall": files[ns[0]]["size"][1] / files[ns[0]]["size"][0]} for t, ns in by.items()]


def line_for(files, name):
    v = files[name]
    desc = load_desc(v["room"])
    if v["kind"] == "prop":
        t = desc.get("props", {}).get(name[:-4])
        look = t["look"] if t else ""
    else:
        t = desc["items"].get(v["task"])
        look = (t["styles"][v["style"] - 1].split(": ", 1)[-1] if v["styles"] else t["look"]) if t else ""
    if t is None:
        raise SystemExit(f"no description for {name} in docs/prompts/descriptions/{v['room']}.json")
    return f"{t['subject']}. {mb.FRONT[t['front']]} Look: {look}.", t["subject"].split(":")[0].split(",")[0]


def build_sheet(files, names, bid, out_dir):
    sizes = [tuple(files[n]["size"]) for n in names]
    best, geo, lay = -1, None, None
    for layout in mb.LAYOUTS:
        s, g = mb.score(layout, sizes)
        if s > best:
            best, geo, lay = s, g, layout
    lname, aspect, cols, rows, posnames = lay
    sw, sh, cw, ch = geo
    sheet = Image.new("RGB", (sw, sh), guides.MAGENTA)
    cells, lines, checks = {}, [], []
    for i, name in enumerate(names):
        col, row = i % cols, i // cols
        box = mb.render_box(files, name)
        w, h = files[name]["size"]
        k = min(cw * mb.FILL / w, ch * mb.FILL / h)
        img = box.resize((max(1, round(w * k)), max(1, round(h * k))), Image.LANCZOS)
        x = col * cw + (cw - img.width) / 2
        y = row * ch + (ch - img.height) / 2
        if col == cols - 1 and row == rows - 1:
            x -= cw * mb.CORNER_NUDGE
            y -= ch * mb.CORNER_NUDGE
        sheet.paste(img, (round(x), round(y)))
        cells[name] = [col * cw / sw, row * ch / sh, cw / sw, ch / sh]
        text, short = line_for(files, name)
        lines.append(f"- {posnames[i].upper()}: {text}")
        checks.append(f"{posnames[i]} = {short}")
    sheet.save(os.path.join(out_dir, bid + ".png"))
    empty = len(names) < cols * rows
    prompt = mb.PROMPT.format(n=len(names), arrangement=mb.ARRANGEMENT[lname], lines="\n".join(lines),
                              empty=" The remaining space stays empty magenta." if empty else "")
    entry = {"room": "+".join(sorted({files[n]["room"] for n in names})), "aspect": aspect, "layout": lname, "cols": cols, "rows": rows,
             "sheet": [sw, sh], "cells": cells}
    return entry, prompt, aspect, checks, best


def plan_part(files, rooms):
    """-> list of (kind, room, names) jobs: room shells first (haunted before restored),
    then item sheets, then prop sheets, each packed across all the part's rooms."""
    jobs = []
    for room in rooms:
        shells = missing(files, room, "shell")
        haunted = [n for n in shells if files[n]["state"] == "haunted"]
        jobs += [("shell", room, [n]) for n in haunted + [n for n in shells if n not in haunted]]
    for kind, most in (("item", ITEMS_PER_SHEET), ("prop", PROPS_PER_SHEET)):
        names = [n for room in rooms for n in missing(files, room, kind)]
        for g in mb.pack(units(files, names), most):
            jobs.append(("sheet", kind, [n for u in g for n in u["names"]]))
    return jobs


def build(part):
    rooms = PARTS[part]
    files = json.load(open(os.path.join(guides.OUT, "manifest.json"), encoding="utf-8"))["files"]
    out_dir = os.path.join(UPLOAD, f"part{part}")
    if os.path.isdir(out_dir):
        shutil.rmtree(out_dir)
    os.makedirs(out_dir)
    batches = json.load(open(mb.BATCHES, encoding="utf-8")) if os.path.exists(mb.BATCHES) else {}
    for k in [k for k, v in batches.items() if v.get("part") == part and not os.path.exists(os.path.join(INBOX, k + ".png"))]:
        del batches[k]

    uploads = []
    for name, (src, width) in REFS.items():
        if not os.path.exists(src):
            raise SystemExit(f"missing style reference {src}")
        im = Image.open(src)
        if width and im.width > width:
            im = im.resize((width, round(im.height * width / im.width)), Image.LANCZOS)
        im.convert("RGB").save(os.path.join(out_dir, name))
        uploads.append(name)

    jobs, blocks = [], []
    haunted_job = {}
    count = {"item": 0, "prop": 0}
    for kind, room, names in plan_part(files, rooms):
        n = len(jobs) + 1
        v = files[names[0]]
        room = v["room"]
        desc = load_desc(room)
        if kind == "shell":
            look = OUTDOOR if v.get("outdoor") else INDOOR
            sh = desc["shell"]
            aspect = FLOW_ASPECT[v["ai_guide"].rsplit("_", 1)[1][:-4]]
            if v["state"] == "haunted":
                guide = f"{room}_room_guide.png"
                shutil.copy(os.path.join(ROOT, v["ai_guide"]), os.path.join(out_dir, guide))
                uploads.append(guide)
                attach = f"Image 1 = {guide}, Image 2 = B_haunted_room_style.png"
                prompt = SHELL_HAUNTED.format(haunted=sh["haunted"], **look)
                check = (f"The {look['kind']} has exactly the same shape, angle and framing as {guide} (floor, both "
                         f"{look['side']}s and the base in the same place); it is empty; moonlit and gentle, not scary.")
                haunted_job[room] = n
            else:
                hj = haunted_job.get(room)
                src = (f"the haunted {desc['room_name']} picture you chose in JOB {hj}" if hj else
                       f"{room}_shell_haunted.png (uploaded)")
                if not hj:
                    copy = os.path.join(INBOX, f"{room}_shell_haunted.png")
                    shutil.copy(copy, os.path.join(out_dir, f"{room}_shell_haunted.png"))
                    uploads.append(f"{room}_shell_haunted.png")
                attach = f"Image 1 = {src}, Image 2 = C_restored_room_style.png"
                styles = sh.get("wall_styles") or [sh.get("wall", "everything clean and in good repair")]
                wall = styles[v["style"] - 1] if v["style"] else styles[0]
                prompt = SHELL_RESTORED.format(name=desc["room_name"], restored=sh["restored"], wall=wall, **look)
                check = (f"Exactly the same {look['kind']} as JOB {hj}'s picture (same shape, angle, framing), now "
                         f"restored with {wall}; still empty.")
            jobs.append({"job": n, "type": "shell", "file": names[0], "aspect": aspect})
            what = f"{desc['room_name']} room: {'haunted' if v['state'] == 'haunted' else 'restored'}" + \
                (f", wallpaper style {v['style']}" if v.get("style") else "")
            blocks.append((n, what, attach, aspect, prompt, [check]))
        else:
            count[v["kind"]] += 1
            bid = f"p{part}_{v['kind']}s{count[v['kind']]}"
            entry, prompt, aspect, checks, res = build_sheet(files, names, bid, out_dir)
            entry["part"] = part
            batches[bid] = entry
            uploads.append(bid + ".png")
            jobs.append({"job": n, "type": "sheet", "file": bid + ".png", "batch": bid, "aspect": aspect, "names": names})
            rnames = sorted({load_desc(files[x]["room"])["room_name"] for x in names})
            plural = "s" if len(names) > 1 else ""
            what = f"{' + '.join(rnames)} {'decor props' if v['kind'] == 'prop' else 'items'}: {len(names)} object{plural}"
            check = [f"Exactly {len(names)} object{plural}, each in its own block's place: " + "; ".join(checks) + "."]
            if any(n in REDO for n in names):
                check.append("The window is ONLY the window and its frame: no plaster panel or wall around it.")
            blocks.append((n, what, f"Image 1 = {bid}.png, Image 2 = A_style_reference.jpg", aspect, prompt, check))
    json.dump(batches, open(mb.BATCHES, "w", encoding="utf-8"), indent=1)
    json.dump({"part": part, "rooms": rooms, "jobs": jobs}, open(os.path.join(out_dir, "jobs.json"), "w"), indent=1)
    write_paste(out_dir, part, rooms, uploads, blocks)
    write_readme(out_dir, part, uploads, len(blocks))
    print(f"part {part} ({', '.join(rooms)}): {len(blocks)} jobs, {len(uploads)} files to upload -> {out_dir}")


GENERAL_CHECKS = [
    "- The background is one flat solid magenta (#FF00FF), with no floor, shadows or scenery around the objects "
    "(room jobs: magenta around the room).",
    "- Painted like the style reference (soft, painterly, warm brown outlines), not photo-real, not 3D, no text "
    "or letters anywhere.",
    "- Same viewing angle as the grey guide: we look down at the corner of things, 2:1 isometric, no perspective.",
    "- The bottom-right corner of the picture is empty magenta (Google's small sparkle mark there is fine).",
    "- Object sheets: every grey block is replaced by its object, in the SAME position and roughly the same size "
    "and shape; objects don't touch or overlap; none missing, no extras."]

# ---------------------------------------------------------------------------
# Part 5: the cast. Two sheets per character, painted over the code drawings
# (art_guides/cast/, from tools/render_cast.gd): its 6 portraits (dialogue), then its
# full-body room sprites. Wisp goes first and sets the style for everyone after her.
# The words come from docs/prompts/characters.md, the source of truth for the cast.

CAST_PART = 5
CAST_MD = os.path.join(ROOT, "docs", "prompts", "characters.md")
CAST_DIR = os.path.join(guides.OUT, "cast")
CAST = ["wisp", "doorkeeper", "cook", "scholar", "musician", "child", "gardener", "lady"]
CHAR_ART = os.path.join(guides.ROOT, "assets", "art", "characters")
GREEN_BG = {"child"}   # bubblegum pink keys badly against magenta: Pip gets a green background
BG = {"magenta": ((255, 0, 255), "#FF00FF"), "green": ((0, 255, 0), "#00FF00")}
# The bible's shared negative, cut down: Gemini barely uses negative lists, and a long one
# can plant the very ideas it names.
CAST_AVOID = ("anything scary or creepy, skulls, sharp teeth, fangs, a tongue, pupils with irises, anime eyes, empty black "
              "eyes, a bed-sheet ghost with eye holes, legs, feet, fingers, realistic hands, a black outline, a "
              "photorealistic look, a 3D render look, pixel art, text, letters, a signature, a frame or border, scenery, "
              "a floor, cast shadows, extra limbs, extra tails, a famous cartoon character")
PORTRAIT_FILL = 0.9    # a portrait's 200-unit design box fills 90% of its cell's short side

CAST_FACES = """Image 1 is a sheet of {n} simple placeholder drawings of ONE game character on a flat {bg} background, {arrangement}: the same character with a different expression in each spot. {ref}

Repaint EVERY drawing as a finished painted illustration of this character, keeping its design exactly as in Image 1: the same body shape, proportions, colours, costume and keepsake, at the same size and in the same spot, facing the same way. Use the expression and pose listed for each spot, and make it unmistakably the same character in all {n}:
{lines}

The character: {char}

Rules for the whole cast: {rules}

Style: {style}. No glow halo around the character and no cast shadow.

Background: one perfectly flat solid {bg} colour ({hex}) everywhere around and between the drawings, with no floor and no scenery. Keep the drawings separate, with clear {bg} space between them. Keep the bottom-right corner of the picture empty.

Avoid: {neg}"""

CAST_FULL = """Image 1 is a sheet of {n} simple placeholder drawings of ONE game character on a flat {bg} background, {arrangement}: the whole floating character, from the top of the head to the tip of the tail, in a different state in each spot. Image 2 shows this same character already painted: keep its design, face, colours and painting style exactly.

Repaint EVERY drawing as a finished painted illustration of this character, at the same size and in the same spot as in Image 1, showing the whole character with a small margin around it. Use the pose and state listed for each spot (the pose described here wins over the placeholder's pose):
{lines}

The character: {char}

Rules for the whole cast: {rules}

Style: {style}. No glow halo around the character and no cast shadow.

Background: one perfectly flat solid {bg} colour ({hex}) everywhere around and between the drawings, with no floor and no scenery. Keep the drawings separate, with clear {bg} space between them. Keep the bottom-right corner of the picture empty.

Avoid: {neg}"""

CAST_CHECKS = [
    "- The background is one flat solid colour (magenta #FF00FF, or green #00FF00 where the job says so), with no "
    "floor, shadows or scenery.",
    "- Painted like the reference (soft, painterly, soft coloured outlines, never black), not photo-real, not 3D, not "
    "anime, no text or letters anywhere.",
    "- Every spot of the sheet has its drawing, in the SAME place and about the same size as in Image 1; the drawings "
    "don't touch; none missing, no extras. It is clearly the same character in every spot.",
    "- Eyes are two tall plum-coloured ovals with a small white highlight. No nose (only Wisp the cat has one), no "
    "teeth, no legs or feet, no fingers (soft mitten arms). Nothing scary.",
    "- The bottom-right corner of the picture is empty (Google's small sparkle mark there is fine)."]


def _flat(t):
    return " ".join(t.split())


def cast_spec():
    """Everything the cast prompts need, read from docs/prompts/characters.md."""
    md = open(CAST_MD, encoding="utf-8").read()

    def code_after(heading):
        m = re.search(re.escape(heading) + r"\s*```\s*(.*?)```", md, re.S)
        if not m:
            raise SystemExit(f"characters.md: no code block after '{heading}'")
        return _flat(m.group(1))

    spec = {"style": code_after("### 3.1 STYLE BLOCK"), "rules": code_after("### 3.2 CONSISTENCY BLOCK"),
            "haunted": code_after("**HAUNTED**"),
            "freed": code_after("**FREED**"), "char": {}, "cneg": {}, "lines": {}}
    for cid in CAST:
        spec["char"][cid] = code_after(f"**CHARACTER BLOCK: {cid}**")
        spec["cneg"][cid] = code_after(f"**CHARACTER NEGATIVE: {cid}**")
    colour = {k: re.search(r"\*\*" + k + r"[^`\n]*`([^`]*)`", md).group(1) for k in ("Pearl", "Gold")}

    def words(text):
        out = []
        for tok in text.split(" + "):
            tok = tok.strip().rstrip(".")
            if tok.startswith("`"):
                out.append(tok.strip("`"))
            elif tok in ("pearl colour line", "gold colour line"):
                out.append(colour[tok.split()[0].capitalize()])
            elif tok in ("HAUNTED", "FREED"):
                out.append(spec[tok.lower()])
        return ", ".join(out)

    for m in re.finditer(r"^\| `(\w+)`[^|]*\| (.*?) \|\s*$", md, re.M):
        spec["lines"][m.group(1)] = words(m.group(2))
    for m in re.finditer(r"^- `(\w+_full_\w+)`: (.*)$", md, re.M):
        spec["lines"][m.group(1)] = words(m.group(2))
    m = re.search(r"`(wisp_full_freed)` = (.*?)\. Wisp has", md)
    spec["lines"][m.group(1)] = words(m.group(2))
    spec["pearl"] = colour["Pearl"]
    return spec


def cast_sheets():
    """-> [(character id, kind, [art names])], in generation order."""
    out = []
    for cid in CAST:
        faces = [f"{cid}_{e}" for e in ("neutral", "happy", "sad", "surprised", "thinking")]
        sig = {"wisp": "purrfect", "doorkeeper": "hmph", "cook": "offering", "scholar": "eureka", "musician": "lost_in_music",
               "child": "peekaboo", "gardener": "grumble", "lady": "wistful"}[cid]
        faces.append(f"{cid}_{sig}")
        full = {"wisp": ["wisp_full_freed", "wisp_bell_ring"],
                "lady": ["lady_full_haunted", "lady_full_freed", "lady_full_gold", "lady_happy_gold"]}.get(
            cid, [f"{cid}_full_haunted", f"{cid}_full_freed"])
        for kind, names in (("faces", faces), ("full", full)):
            todo = [n for n in names if not os.path.exists(os.path.join(CHAR_ART, n + ".png"))]
            if todo:
                out.append((cid, kind, names if len(todo) > 1 else todo))
    return out


def is_portrait(name):
    return "_full_" not in name


def build_cast_sheet(cid, kind, names, bid, out_dir):
    lname = {6: "3x2", 4: "2x2w", 2: "2x1", 1: "2x1"}[len(names)]
    lay = next(x for x in mb.LAYOUTS if x[0] == lname)
    _, aspect, cols, rows, posnames = lay
    sw, sh = mb.SHEETS[aspect]
    cw, ch = sw / cols, sh / rows
    bg = "green" if cid in GREEN_BG else "magenta"
    sheet = Image.new("RGB", (sw, sh), BG[bg][0])
    cells, boxes = {}, {}
    for i, name in enumerate(names):
        col, row = i % cols, i // cols
        src = os.path.join(CAST_DIR, name + ".png")
        if not os.path.exists(src):
            raise SystemExit(f"missing {src}: run  godot --path game -s res://tools/render_cast.gd")
        pic = Image.open(src).convert("RGBA")
        x0, y0 = col * cw, row * ch
        if col == cols - 1 and row == rows - 1:   # the watermark lives in the bottom-right corner
            x0, y0 = x0 - cw * mb.CORNER_NUDGE, y0 - ch * mb.CORNER_NUDGE
        if is_portrait(name):
            side = round(min(cw, ch) * PORTRAIT_FILL)
            pic = pic.resize((side, side), Image.LANCZOS)
            box = min(cw, ch)
            boxes[name + ".png"] = [(x0 + (cw - box) / 2) / sw, (y0 + (ch - box) / 2) / sh, box / sw, box / sh]
        else:
            pic = pic.crop(pic.getchannel("A").getbbox())
            k = min(cw * mb.FILL / pic.width, ch * mb.FILL / pic.height)
            pic = pic.resize((round(pic.width * k), round(pic.height * k)), Image.LANCZOS)
        sheet.paste(pic, (round(x0 + (cw - pic.width) / 2), round(y0 + (ch - pic.height) / 2)), pic)
        cells[name + ".png"] = [col * cw / sw, row * ch / sh, cw / sw, ch / sh]
    sheet.save(os.path.join(out_dir, bid + ".png"))
    entry = {"room": "cast", "part": CAST_PART, "aspect": aspect, "layout": lname, "cols": cols, "rows": rows,
             "sheet": [sw, sh], "cells": cells, "boxes": boxes}
    return entry, aspect, posnames, bg


def cast_prompt(spec, cid, kind, names, posnames, bg, ref):
    lines, checks = [], []
    for i, name in enumerate(names):
        line = spec["lines"].get(name)
        if line is None:
            raise SystemExit(f"characters.md has no line for {name}")
        lines.append(f"- {posnames[i].upper()}: {line}.")
        checks.append(f"{posnames[i]} = {name.split('_', 1)[1].replace('_', ' ')}")
    char = spec["char"][cid]
    if cid == "lady":
        char += ". " + spec["pearl"] + " (unless a spot below says gold)"
    rules = spec["rules"]
    if cid == "wisp":   # the only one without a costume, and the only one with a nose
        rules = rules.replace(", no nose", "").replace(", clothing and hair are made of the same glowing ghost material "
                                                       "in a deeper tint of the body color", "")
        rules = rules.replace(", Edwardian era costume hints from around 1905", "")
    neg = CAST_AVOID
    if cid == "musician":
        neg = neg.replace("extra tails, ", "")
    cneg = spec["cneg"][cid]
    if "wisp_bell_ring" in names:
        cneg = cneg.replace(", gold bell", "")
    tpl = CAST_FACES if kind == "faces" else CAST_FULL
    arrangement = mb.ARRANGEMENT[{6: "3x2", 4: "2x2w", 2: "2x1", 1: "2x1"}[len(names)]]
    if len(names) == 1:
        arrangement = "on the left (the right half stays empty)"
    prompt = tpl.format(n=len(names), bg=bg, hex=BG[bg][1], arrangement=arrangement, ref=ref, lines="\n".join(lines),
                        char=char, rules=rules, style=spec["style"], neg=neg + ", " + cneg)
    return prompt, checks


def build_cast():
    part = CAST_PART
    spec = cast_spec()
    out_dir = os.path.join(UPLOAD, f"part{part}")
    if os.path.isdir(out_dir):
        shutil.rmtree(out_dir)
    os.makedirs(out_dir)
    batches = json.load(open(mb.BATCHES, encoding="utf-8")) if os.path.exists(mb.BATCHES) else {}
    for k in [k for k, v in batches.items() if v.get("part") == part and not os.path.exists(os.path.join(INBOX, k + ".png"))]:
        del batches[k]
    ref_name = "A_style_reference.jpg"
    Image.open(REFS[ref_name][0]).convert("RGB").save(os.path.join(out_dir, ref_name))
    uploads = [ref_name]
    jobs, blocks, faces_job = [], [], {}
    for cid, kind, names in cast_sheets():
        n = len(jobs) + 1
        bid = f"p5_{cid}_{kind}"
        entry, aspect, posnames, bg = build_cast_sheet(cid, kind, names, bid, out_dir)
        batches[bid] = entry
        uploads.append(bid + ".png")
        if kind == "faces":
            first = faces_job.get("wisp")
            ref = ("Image 2 shows another character from the same game, already painted: match its painting style, "
                   "soft coloured outline, shading and level of detail exactly, but NOT its shape, colours or costume."
                   if first else
                   "Image 2 shows the painting style to match exactly: soft painterly shading, warm soft outlines and "
                   "storybook lighting (copy only the style, not the object).")
            attach = f"Image 1 = {bid}.png, Image 2 = " + (f"the Wisp picture you chose in JOB {first}" if first else ref_name)
            faces_job[cid] = n
        else:
            fj = faces_job.get(cid)
            ref = ""
            attach = f"Image 1 = {bid}.png, Image 2 = " + (f"the picture you chose in JOB {fj}" if fj else ref_name)
        prompt, checks = cast_prompt(spec, cid, kind, names, posnames, bg, ref)
        what = f"{cid}: {'6 portraits' if kind == 'faces' else 'full-body room sprites'}"
        check = [f"Exactly {len(names)} drawings of the same character: " + "; ".join(checks) + ".",
                 f"The design matches Image 1 (shape, colours, hat or hair, keepsake)."]
        if bg == "green":
            check.append("This one has a flat GREEN background (#00FF00), not magenta.")
        jobs.append({"job": n, "type": "sheet", "file": bid + ".png", "batch": bid, "aspect": aspect,
                     "names": [x + ".png" for x in names]})
        blocks.append((n, what, attach, aspect, prompt, check))
    json.dump(batches, open(mb.BATCHES, "w", encoding="utf-8"), indent=1)
    json.dump({"part": part, "rooms": ["cast"], "jobs": jobs}, open(os.path.join(out_dir, "jobs.json"), "w"), indent=1)
    write_paste(out_dir, f"{part} (the cast: Wisp and the seven ghosts)", ["cast"], uploads, blocks, CAST_CHECKS)
    write_readme(out_dir, part, uploads, len(blocks))
    print(f"part {part} (the cast): {len(blocks)} jobs, {len(uploads)} files to upload -> {out_dir}")


# ---------------------------------------------------------------------------
# Parts 6 and 7: the Mischiefs and their Hobs, then the mini-game art (backdrops, icons,
# the candle and the Séance table). Painted over the code drawings that
# tools/render_sprite_guides.gd renders (art_guides/mischiefs/, art_guides/minigames/).
# The words come from docs/prompts/mischiefs.md and docs/prompts/minigame_art.md.

MISCHIEF_PART, MINI_PART = 6, 7
MISCHIEF_MD = os.path.join(ROOT, "docs", "prompts", "mischiefs.md")
MINI_MD = os.path.join(ROOT, "docs", "prompts", "minigame_art.md")
MISCHIEF_GUIDES = os.path.join(guides.OUT, "mischiefs")
MINI_GUIDES = os.path.join(guides.OUT, "minigames")
GAME_ART = os.path.join(guides.ROOT, "assets", "art")
ROOMS_JSON = os.path.join(guides.ROOT, "mansion", "data", "rooms.json")
# One sheet per two creatures, each as Mischief (left) and Hob (right). Purple and pink
# creatures go on green, the green and mint ones on magenta (the cutout keys out the sheet colour).
MISCHIEF_SHEETS = [("dustling", "hushling", "green"), ("crumblin", "inkmite", "magenta"),
                   ("button_imp", "shadow", "green"), ("thistlewick", "mothkin", "magenta")]
ICONS = ["star", "coin", "potion_sort_icon", "seance_icon", "cursed_vines_icon", "candle"]
ICON_FOLDER = {"candle": "minigames"}   # the others go to ui/
BACKDROPS = {"lab": "Potion Sort", "seance": "Séance", "garden": "Cursed Vines"}
GLASS = (42, 34, 54)   # see-through parts of a guide (the potion glass) show dark, not the sheet colour
SOLO = ("1x1", "1:1", 1, 1, ["middle"])

MISCHIEF_SHEET = """Image 1 is a sheet of 4 simple placeholder drawings of small game creatures on a flat {bg} background, in a 2x2 grid. Each row is ONE creature drawn twice: on the left as a haunted Mischief, on the right as the same creature turned into a happy Hob. {ref}

Repaint EVERY drawing as a finished painted illustration at the same size and in the same spot as in Image 1, facing the same way, keeping each one's body shape, proportions and colours. In each row the left and right drawings must be clearly the SAME creature with the same body and silhouette: only its colours, its face and one small accessory change.
{lines}

{family}

Style: {style}. No glow halo around the creatures and no cast shadow.

Background: one perfectly flat solid {bg} colour ({hex}) everywhere around and between the drawings, with no floor and no scenery. Keep the drawings separate, with clear {bg} space between them. Keep the bottom-right corner of the picture empty.

Avoid: {neg}"""

MISCHIEF_CHECKS = [
    "- The background is one flat solid colour (green #00FF00 or magenta #FF00FF, as the job says), with no floor, "
    "shadows or scenery.",
    "- Painted like the reference (soft, painterly, soft coloured outlines, never black), not photo-real, not 3D, no "
    "text or letters anywhere.",
    "- 4 creatures in a 2x2 grid, in the SAME places and about the same sizes as in Image 1; they don't touch; none "
    "missing, no extras.",
    "- In each row, left and right are clearly the same creature (same body and silhouette). The left ones have small "
    "glowing mint dot eyes, the right ones small dark happy eyes and a smile. Cute: no teeth, no claws, nothing scary.",
    "- The bottom-right corner of the picture is empty (Google's small sparkle mark there is fine)."]

BACKDROP = """Image 1 is a rough placeholder of a full-screen background picture for a mobile puzzle game (landscape, 16:9). Image 2 shows the painting style to match: its brushwork, textures, moody colours and level of detail (copy only the style, NOT its viewing angle, its room shape or its magenta background).

Repaint Image 1 as a finished painted background, keeping its layout, so that everything stays where Image 1 has it: {scene}

{rules}

Style: {style}"""

ICON_SHEET = """Image 1 is a sheet of {n} simple placeholder drawings of game icons on a flat magenta background, {arrangement}. Image 2 shows the painting style to match exactly: soft painterly shading, warm soft outlines and storybook lighting (copy only the style, not the object).

Repaint EVERY drawing as a finished painted game icon, keeping its design, shape and colours as in Image 1, at the same size and in the same spot:
{lines}

Style: {style}. No glow halo and no cast shadow.

Background: one perfectly flat solid magenta colour (#FF00FF) everywhere around and between the drawings, with no floor and no scenery. Keep the drawings separate, with clear magenta space between them. Keep the bottom-right corner of the picture empty."""

TABLE = """Image 1 is a simple placeholder drawing of one game prop on a flat magenta background. Image 2 shows the painting style to match exactly: soft painterly shading, warm soft outlines and storybook lighting (copy only the style, not the object).

Repaint it as a finished painting at the same size and in the same spot, as the same round shape: {what}.

Style: {style}. No cast shadow.

Background: one perfectly flat solid magenta colour (#FF00FF) everywhere around it, with no floor and no scenery. Keep the bottom-right corner of the picture empty."""

MINI_CHECKS = [
    "- Backdrop jobs: one full painted scene from edge to edge (no flat background colour, no frame), laid out like "
    "Image 1 and calm in the middle, with no characters, creatures, candles or text.",
    "- Icon and table jobs: one flat solid magenta background (#FF00FF), with no floor, shadows or scenery; every "
    "drawing in the SAME place and about the same size as in Image 1; none missing, no extras.",
    "- Painted like the style reference (soft, painterly, warm outlines), not photo-real, not 3D, no text or letters "
    "anywhere.",
    "- The bottom-right corner is empty magenta on the icon and table jobs, and plain and dark on the backdrops "
    "(Google's small sparkle mark there is fine)."]


def code_after(md, heading, src="the prompt doc"):
    m = re.search(re.escape(heading) + r"\s*```\s*(.*?)```", md, re.S)
    if not m:
        raise SystemExit(f"{src}: no code block after '{heading}'")
    return _flat(m.group(1))


def start_part(part):
    """A fresh art_guides/upload/part<N>/, and batches.json without this part's uncollected sheets."""
    out_dir = os.path.join(UPLOAD, f"part{part}")
    if os.path.isdir(out_dir):
        shutil.rmtree(out_dir)
    os.makedirs(out_dir)
    batches = json.load(open(mb.BATCHES, encoding="utf-8")) if os.path.exists(mb.BATCHES) else {}
    for k in [k for k, v in batches.items() if v.get("part") == part and not os.path.exists(os.path.join(INBOX, k + ".png"))]:
        del batches[k]
    return out_dir, batches


def save_ref(name, out_dir):
    src, width = REFS[name]
    if not os.path.exists(src):
        raise SystemExit(f"missing style reference {src}")
    im = Image.open(src)
    if width and im.width > width:
        im = im.resize((width, round(im.height * width / im.width)), Image.LANCZOS)
    im.convert("RGB").save(os.path.join(out_dir, name))
    return name


def build_guide_sheet(bid, part, room, names, src_dir, layout, bg, out_dir, fill=mb.FILL, same_scale=(), flatten=(),
                      solid=()):
    """Lay the guide drawings (transparent PNGs from render_sprite_guides.gd) out on a sheet,
    trimmed and fitted into their cells. Each group in same_scale shares one scale (a Mischief
    and its Hob stay the same size); names in flatten get their see-through parts filled dark,
    names in solid (square boards) their whole box, so the sheet colour never shows through.
    -> the batches.json entry (split_batch.py cuts the painted sheet with it)."""
    lname, aspect, cols, rows, _ = layout
    sw, sh = mb.SHEETS[aspect]
    cw, ch = sw / cols, sh / rows
    sheet = Image.new("RGB", (sw, sh), BG[bg][0])
    pics = {}
    for name in names:
        path = os.path.join(src_dir, name + ".png")
        if not os.path.exists(path):
            raise SystemExit(f"missing {path}: run  godot --path game -s res://tools/render_sprite_guides.gd")
        pic = Image.open(path).convert("RGBA")
        pic = pic.crop(pic.getchannel("A").getbbox())
        if name in flatten or name in solid:
            a = pic.getchannel("A")
            pic = Image.alpha_composite(Image.new("RGBA", pic.size, GLASS + (255,)), pic)
            if name in flatten:
                pic.putalpha(a.point(lambda v: 255 if v > 40 else 0))   # faint glows go, glass turns dark
        pics[name] = pic
    k = {n: min(cw * fill / p.width, ch * fill / p.height) for n, p in pics.items()}
    for group in same_scale:
        shared = min(k[n] for n in group)
        for n in group:
            k[n] = shared
    cells = {}
    for i, name in enumerate(names):
        col, row = i % cols, i // cols
        x0, y0 = col * cw, row * ch
        if col == cols - 1 and row == rows - 1:   # the watermark lives in the bottom-right corner
            x0, y0 = x0 - cw * mb.CORNER_NUDGE, y0 - ch * mb.CORNER_NUDGE
        pic = pics[name]
        pic = pic.resize((max(1, round(pic.width * k[name])), max(1, round(pic.height * k[name]))), Image.LANCZOS)
        sheet.paste(pic, (round(x0 + (cw - pic.width) / 2), round(y0 + (ch - pic.height) / 2)), pic)
        cells[name + ".png"] = [col * cw / sw, row * ch / sh, cw / sw, ch / sh]
    sheet.save(os.path.join(out_dir, bid + ".png"))
    return {"room": room, "part": part, "aspect": aspect, "layout": lname, "cols": cols, "rows": rows,
            "sheet": [sw, sh], "cells": cells}


def finish_part(part, title, out_dir, batches, uploads, jobs, blocks, checks, room):
    json.dump(batches, open(mb.BATCHES, "w", encoding="utf-8"), indent=1)
    json.dump({"part": part, "rooms": [room], "jobs": jobs}, open(os.path.join(out_dir, "jobs.json"), "w"), indent=1)
    write_paste(out_dir, f"{part} ({title})", [room], uploads, blocks, checks)
    write_readme(out_dir, part, uploads, len(blocks))
    print(f"part {part} ({title}): {len(blocks)} jobs, {len(uploads)} files to upload -> {out_dir}")


def mischief_sheets():
    """-> [(kind a, kind b, background)] for the sheets that still have unpainted art."""
    folder = os.path.join(GAME_ART, "mischiefs")
    return [(a, b, bg) for a, b, bg in MISCHIEF_SHEETS
            if not all(os.path.exists(os.path.join(folder, f"{k}_{f}.png")) for k in (a, b) for f in ("mischief", "hob"))]


def build_mischiefs():
    part = MISCHIEF_PART
    md = open(MISCHIEF_MD, encoding="utf-8").read()
    block = lambda h: code_after(md, h, "mischiefs.md")
    style, family, neg = block("### STYLE BLOCK"), block("### FAMILY BLOCK"), block("### NEGATIVE")
    state = {"mischief": block("### MISCHIEF STATE"), "hob": block("### HOB STATE")}
    rooms = json.load(open(ROOMS_JSON, encoding="utf-8"))["rooms"]
    called = {r["mischief"]["kind"]: (r["mischief"]["name"], r["mischief"]["hob"]) for r in rooms if "mischief" in r}
    out_dir, batches = start_part(part)
    wisp = os.path.join(CHAR_ART, "wisp_neutral.png")
    if os.path.exists(wisp):   # the painted cast sets the style, so creatures and ghosts match
        ref_name = "W_cast_style.png"
        pic = Image.open(wisp).convert("RGBA")
        flat = Image.new("RGBA", pic.size, BG["magenta"][0] + (255,))
        Image.alpha_composite(flat, pic).convert("RGB").save(os.path.join(out_dir, ref_name))
        first_ref = ("Image 2 shows a character from the same game, already painted: match its painting style, soft "
                     "coloured outline, shading and level of detail exactly, but NOT its shape, colours or face.")
    else:
        ref_name = save_ref("A_style_reference.jpg", out_dir)
        first_ref = ("Image 2 shows the painting style to match exactly: soft painterly shading, warm soft outlines "
                     "and storybook lighting (copy only the style, not the object).")
        print("note: the cast isn't painted yet, so Part 6 uses the item style reference. Run Part 5 first and "
              "rebuild this part for creatures that match the painted cast.")
    uploads = [ref_name]
    lay = next(x for x in mb.LAYOUTS if x[0] == "2x2")
    jobs, blocks, first = [], [], None
    for a, b, bg in mischief_sheets():
        n = len(jobs) + 1
        bid = f"p6_{a}_{b}"
        names = [f"{a}_mischief", f"{a}_hob", f"{b}_mischief", f"{b}_hob"]
        batches[bid] = build_guide_sheet(bid, part, "mischiefs", names, MISCHIEF_GUIDES, lay, bg, out_dir,
                                         same_scale=[names[:2], names[2:]])
        uploads.append(bid + ".png")
        lines = []
        for pos, name in zip(lay[4], names):
            kind, form = name.rsplit("_", 1)
            lines.append(f"- {pos.upper()}: {block(f'**{form.upper()}: {kind}**')}. {state[form]}.")
        if first is None:
            ref, attach = first_ref, f"Image 1 = {bid}.png, Image 2 = {ref_name}"
            first = n
        else:
            ref = ("Image 2 shows other creatures from the same game, already painted: match their painting style, "
                   "soft coloured outline, shading and level of detail exactly, but NOT their shapes or colours.")
            attach = f"Image 1 = {bid}.png, Image 2 = the picture you chose in JOB {first}"
        prompt = MISCHIEF_SHEET.format(bg=bg, hex=BG[bg][1], ref=ref, lines="\n".join(lines), family=family,
                                       style=style, neg=neg)
        (an, ah), (bn, bh) = called[a], called[b]
        check = [f"Top row: the {an} (left) and the same creature as a {ah} (right); bottom row: the {bn} (left) "
                 f"and the same creature as a {bh} (right)."]
        if bg == "green":
            check.append("This one has a flat GREEN background (#00FF00), not magenta.")
        jobs.append({"job": n, "type": "sheet", "file": bid + ".png", "batch": bid, "aspect": "1:1",
                     "names": [x + ".png" for x in names]})
        blocks.append((n, f"the {an} and the {bn}, with their Hobs", attach, "1:1", prompt, check))
    if not blocks:
        print("part 6: every Mischief and Hob is already painted")
        return
    finish_part(part, "the Mischiefs and their Hobs", out_dir, batches, uploads, jobs, blocks, MISCHIEF_CHECKS,
                "mischiefs")


def mini_todo():
    """-> (backdrop kinds, icon names, table needed) still without painted art."""
    art = lambda folder, name: os.path.exists(os.path.join(GAME_ART, folder, name + ".png"))
    return ([k for k in BACKDROPS if not art("minigames", k + "_bg")],
            [n for n in ICONS if not art(ICON_FOLDER.get(n, "ui"), n)],
            not art("minigames", "seance_table"))


def build_minigames():
    part = MINI_PART
    md = open(MINI_MD, encoding="utf-8").read()
    block = lambda h: code_after(md, h, "minigame_art.md")
    out_dir, batches = start_part(part)
    uploads = [save_ref("A_style_reference.jpg", out_dir), save_ref("B_haunted_room_style.png", out_dir)]
    backdrops, icons, table = mini_todo()
    jobs, blocks = [], []
    for kind in backdrops:
        n = len(jobs) + 1
        guide = f"{kind}_bg_guide.png"
        src = os.path.join(MINI_GUIDES, guide)
        if not os.path.exists(src):
            raise SystemExit(f"missing {src}: run  godot --path game -s res://tools/render_sprite_guides.gd")
        shutil.copy(src, os.path.join(out_dir, guide))
        uploads.append(guide)
        prompt = BACKDROP.format(scene=block(f"**SCENE: {kind}**"), rules=block("### BACKDROP RULES"),
                                 style=block("### BACKDROP STYLE"))
        jobs.append({"job": n, "type": "backdrop", "file": f"{kind}_bg.png", "guide": guide, "aspect": "16:9"})
        blocks.append((n, f"the {BACKDROPS[kind]} backdrop", f"Image 1 = {guide}, Image 2 = B_haunted_room_style.png",
                       "16:9", prompt, ["A full painted scene laid out like Image 1, with the middle left calm and open."]))
    if icons:   # always the whole sheet: one generation either way
        n = len(jobs) + 1
        lay = next(x for x in mb.LAYOUTS if x[0] == "3x2")
        batches["p7_icons"] = build_guide_sheet("p7_icons", part, "minigames", ICONS, MINI_GUIDES, lay, "magenta",
                                                out_dir, flatten={"potion_sort_icon"},
                                                solid={"seance_icon", "cursed_vines_icon"})
        uploads.append("p7_icons.png")
        lines = [f"- {pos.upper()}: {block(f'**ICON: {name}**')}." for pos, name in zip(lay[4], ICONS)]
        prompt = ICON_SHEET.format(n=len(ICONS), arrangement=mb.ARRANGEMENT["3x2"], lines="\n".join(lines),
                                   style=block("### PIECE STYLE"))
        jobs.append({"job": n, "type": "sheet", "file": "p7_icons.png", "batch": "p7_icons", "aspect": "16:9",
                     "names": [x + ".png" for x in ICONS]})
        blocks.append((n, "the star, the coin, the three game pictures and a candle",
                       "Image 1 = p7_icons.png, Image 2 = A_style_reference.jpg", "16:9", prompt,
                       ["Exactly 6 drawings: top row star, coin, potion bottles; bottom row séance board, vine board, "
                        "candle (unlit, no flame)."]))
    if table:
        n = len(jobs) + 1
        batches["p7_table"] = build_guide_sheet("p7_table", part, "minigames", ["seance_table"], MINI_GUIDES, SOLO,
                                                "magenta", out_dir, fill=0.7)
        uploads.append("p7_table.png")
        prompt = TABLE.format(what=block("**TABLE: seance_table**"), style=block("### PIECE STYLE"))
        jobs.append({"job": n, "type": "sheet", "file": "p7_table.png", "batch": "p7_table", "aspect": "1:1",
                     "names": ["seance_table.png"]})
        blocks.append((n, "the Séance table", "Image 1 = p7_table.png, Image 2 = A_style_reference.jpg", "1:1", prompt,
                       ["One round table seen from above, plain in the middle, with a gold fringe."]))
    if not blocks:
        print("part 7: all the mini-game art is already painted")
        return
    finish_part(part, "the mini-game art", out_dir, batches, uploads, jobs, blocks, MINI_CHECKS, "minigames")


def write_paste(out_dir, part, rooms, uploads, blocks, general=GENERAL_CHECKS):
    n = len(blocks)
    t = [f"You are helping me make art for my mobile game in Google Flow, in the tab that is open. This is PART {part} of "
         f"the art plan. Please do the {n} image-generation jobs below, one after another, and download the best "
         "result of each. Take your time and follow every step exactly.",
         "",
         "SETUP",
         "This Flow project already has these pictures uploaded (in the project's images / assets): " + ", ".join(uploads) + ".",
         "If any of them is missing, stop and tell me which ones.",
         "Before you start, write down how many credits Flow shows, so you can report how many this part used.",
         "",
         "FOR EACH JOB",
         "1. Start a new image generation with the image model (Nano Banana / Gemini image). Never use video.",
         "2. Attach the pictures listed for the job IN THAT ORDER: the first is \"Image 1\", the second is \"Image 2\". "
         "Pick them from the project's uploaded pictures. When a job says to use a picture you made in an earlier job, "
         "use that generated picture from this Flow project (add it to the prompt as an ingredient / reference). If Flow "
         "can't do that, upload the file you downloaded for that job.",
         "3. Set the aspect ratio given for the job. If that exact ratio isn't offered, choose the closest one with the "
         "same orientation.",
         "4. Paste the prompt EXACTLY as written between the ---------- lines. Don't shorten, rewrite or \"improve\" it.",
         "5. Generate. Look at every result and pick the best one with the checks (the general ones below plus the job's "
         f"own). If none passes, generate once more. At most {TRIES} tries per job. If the second try also fails, "
         "download the least bad one and note what was wrong.",
         "6. Download the chosen image at full / original size (not a screenshot). Download exactly ONE image per job, in "
         f"job order 1 to {n}, so the downloads stay in order. If you download a wrong one by mistake, don't delete "
         "anything; just tell me in the report.",
         "",
         "GENERAL CHECKS (every job)",
         *general,
         "",
         "RULES: Only do these jobs. Don't delete anything, don't change any settings or account details, don't buy "
         "or upgrade anything. If you run out of credits, see a payment or sign-in screen, or anything unexpected "
         "happens, stop and tell me.",
         "",
         "AT THE END, give me a report as a table with one row per job: job number, which try you downloaded (1 or 2), "
         "and any problem you saw (or \"ok\"). Then the credits at the start and at the end.",
         ""]
    for num, what, attach, aspect, prompt, checks in blocks:
        t += [f"===== JOB {num} of {n}: {what} =====",
              f"Attach: {attach}",
              f"Aspect ratio: {aspect}",
              "Check this job: " + " ".join(checks),
              "Prompt:", "----------", prompt, "----------", ""]
    t += [f"That's all {n} jobs. Please send the report now."]
    open(os.path.join(out_dir, "PASTE_TO_CLAUDE.txt"), "w", encoding="utf-8", newline="\n").write("\n".join(t))


def write_readme(out_dir, part, uploads, n):
    t = [f"ART PLAN, PART {part}: {n} generations (about {n}-{2 * n} images' worth of credits, at most {TRIES} tries each)",
         "",
         "What you do:",
         "1. Open Google Flow and the art project (a new project per part is fine).",
         f"2. Upload these {len(uploads)} pictures from this folder into the project (not the .txt or .json files):",
         *[f"     {u}" for u in uploads],
         "3. Open the Claude side panel in Chrome and paste the whole of PASTE_TO_CLAUDE.txt into its chat.",
         "4. When it has finished and reported, tell Claude Code: \"part " + str(part) + " done\" (and paste the report).",
         "   It then runs: python game/tools/collect_art.py " + str(part),
         "   which takes the newest downloads, checks they match the jobs, and puts the art in the game.",
         "",
         "Keep Chrome's download folder as the normal Downloads folder, and don't download other images meanwhile."]
    open(os.path.join(out_dir, "README.txt"), "w", encoding="utf-8", newline="\n").write("\n".join(t))


def plan():
    files = json.load(open(os.path.join(guides.OUT, "manifest.json"), encoding="utf-8"))["files"]
    total = 0
    for p, rooms in PARTS.items():
        jobs = plan_part(files, rooms)
        imgs = sum(len(j[2]) for j in jobs)
        sh = sum(1 for j in jobs if j[0] == "shell")
        print(f"part {p} ({', '.join(rooms)}): {len(jobs)} generations ({sh} room shells, "
              f"{len(jobs) - sh} sheets) -> {imgs} art files")
        total += len(jobs)
    sheets = cast_sheets()
    print(f"part {CAST_PART} (the cast): {len(sheets)} generations -> {sum(len(x[2]) for x in sheets)} art files")
    total += len(sheets)
    m = mischief_sheets()
    print(f"part {MISCHIEF_PART} (the Mischiefs): {len(m)} generations -> {len(m) * 4} art files")
    backdrops, icons, table = mini_todo()
    gens = len(backdrops) + (1 if icons else 0) + (1 if table else 0)
    print(f"part {MINI_PART} (the mini-game art): {gens} generations -> "
          f"{len(backdrops) + (len(ICONS) if icons else 0) + int(table)} art files")
    print(f"total: {total + len(m) + gens} generations")


def main():
    if sys.argv[1:] == ["plan"]:
        plan()
    elif sys.argv[1:] == [str(CAST_PART)]:
        build_cast()
    elif sys.argv[1:] == [str(MISCHIEF_PART)]:
        build_mischiefs()
    elif sys.argv[1:] == [str(MINI_PART)]:
        build_minigames()
    elif len(sys.argv) == 2 and sys.argv[1].isdigit() and int(sys.argv[1]) in PARTS:
        build(int(sys.argv[1]))
    else:
        print(__doc__)
        sys.exit(1)


if __name__ == "__main__":
    main()

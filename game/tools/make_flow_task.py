"""Build one part of the art plan as a ready-made task for Google Flow, run by the
Claude in Chrome (it's on another account, so everything it needs goes in one paste).

    python game/tools/make_flow_task.py plan     # the parts, and how many generations each needs
    python game/tools/make_flow_task.py 1        # build art_guides/upload/part1/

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


def write_paste(out_dir, part, rooms, uploads, blocks):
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
         "- The background is one flat solid magenta (#FF00FF), with no floor, shadows or scenery around the objects "
         "(room jobs: magenta around the room).",
         "- Painted like the style reference (soft, painterly, warm brown outlines), not photo-real, not 3D, no text "
         "or letters anywhere.",
         "- Same viewing angle as the grey guide: we look down at the corner of things, 2:1 isometric, no perspective.",
         "- The bottom-right corner of the picture is empty magenta (Google's small sparkle mark there is fine).",
         "- Object sheets: every grey block is replaced by its object, in the SAME position and roughly the same size "
         "and shape; objects don't touch or overlap; none missing, no extras.",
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
    print(f"total: {total} generations")


def main():
    if sys.argv[1:] == ["plan"]:
        plan()
    elif len(sys.argv) == 2 and sys.argv[1].isdigit() and int(sys.argv[1]) in PARTS:
        build(int(sys.argv[1]))
    else:
        print(__doc__)
        sys.exit(1)


if __name__ == "__main__":
    main()

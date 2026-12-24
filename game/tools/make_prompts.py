"""Write ready-to-paste image prompts for one room (Google Nano Banana style).

    python game/tools/make_prompts.py foyer

Reads docs/prompts/descriptions/<room>.json (what each item looks like) and
art_guides/manifest.json (guide files, aspect ratios, art file names; run
make_art_guides.py first) and writes docs/prompts/<room>.md.
"""
import json
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))   # repo
DESC = os.path.join(ROOT, "docs", "prompts", "descriptions")
MANIFEST = os.path.join(ROOT, "art_guides", "manifest.json")
STYLE_REF = "docs/prompts/style_refs/item_style_clock.jpg"

FRONT = {
    "right_wall": "It stands against the back-right wall, so its FRONT faces the lower left: paint the front of the object on the block's LEFT-hand side face. The block's right-hand side face is the object's narrow side.",
    "left_wall": "It sits flat against the back-left wall, so its FRONT faces the lower right: paint the front of the object on the block's RIGHT-hand side face. The block's left-hand side face is only its thin edge.",
    "left_wall_stairs": "It runs along the back-left wall: the steps face the lower left (the block's LEFT-hand side face shows the staircase from the side, rising towards the back), and the banister runs along the open right-hand side.",
    "free": "It stands freely on the floor, seen from the game angle; it may be round, but it must fill the block's outline.",
    "floor": "It lies completely flat on the floor: the block is only a thin slab, and the rug fills its top face exactly.",
    "hanging": "It hangs in the air from the ceiling; the block shows its outline. Paint no floor and no chain beyond a short ceiling fitting at the very top.",
}

ITEM = """Image 1 is a grey placeholder block on a magenta background. It shows the exact position, size and viewing angle of a game object. Image 2 shows the art style to match exactly: the same painterly rendering, soft warm-brown outlines, level of detail and lighting.

Repaint the block in Image 1 as {subject}. {front} Keep exactly the same camera angle and silhouette: the object must fill the same box shape, with its top and both sides in the same place as the block's. The camera is an isometric game view (2:1 isometric, orthographic, no perspective): we look down at about 30 degrees, turned 45 degrees.

Look: {look}. Freshly restored: clean, warm and loved.

Style: 2D painted game asset for a cozy-spooky casual mobile game, soft painterly shading, slightly chunky rounded shapes, clean edges, storybook warmth, readable at small size. Light comes from the upper left: tops lightest, left-facing sides mid-tone, right-facing sides darkest.

Background: one perfectly flat solid magenta colour (#FF00FF) everywhere around the object, with no floor, no wall, no shadow and nothing else. Keep the bottom-right corner of the picture empty.

Avoid: perspective distortion, a different angle, a front-on view, text, letters, a signature, a frame around the picture, extra objects, a room, a cast shadow, a photorealistic look, a 3D render look, pixel art."""

SHELL_HAUNTED = """Image 1 is a simple placeholder of an empty room seen as a cut-away diorama: a wooden floor, two back walls meeting at the back corner and a thick base under the floor, on a magenta background. Repaint it as {haunted}, keeping exactly the same shape, angle and framing: the floor, both walls and the base must stay in exactly the same position and size as in Image 1, touching the same edges of the picture. Isometric game view (2:1 isometric, orthographic, no perspective).

The room is EMPTY: no furniture, no doors, no windows, no stairs, no fireplace, no pictures, no rug, no cobwebs (these are added later as separate pieces). Moody but gentle and cute, never scary. Colours: deep purple-black #1B1424, dusty violet #3A3350, cold grey #5E6B73, a touch of ghostly mint #A8F0E0 in the moonlight. Light comes from the upper left: the right-hand wall is lit and the left-hand wall is in shade.

Style: 2D painted game background for a cozy-spooky casual mobile game, soft painterly shading, clean shapes, storybook look. Background: around the diorama, one perfectly flat solid magenta colour (#FF00FF), exactly like Image 1. Keep the bottom-right corner of the picture empty.

Avoid: furniture, people, ghosts, text, perspective distortion, a different camera angle, cropping the room, a photorealistic look, a 3D render look, pixel art, horror, blood, skulls."""

SHELL_RESTORED = """Image 1 is the empty {name} of a haunted mansion. Make the same room fully restored, keeping everything in exactly the same place, shape and angle: the same floor, walls, base and framing, and the same flat magenta background. Now it is {restored}, with {wall}. The right-hand wall is lit and the left-hand wall is in soft shade. Still EMPTY: no furniture, doors, windows, stairs, pictures or rug. Colours: lamp gold #F4C77B, brick red #C8553D, leaf green #6B8F4E, cream #F6EEDC. Keep the bottom-right corner of the picture empty.

Avoid: changing the room's shape or angle, furniture, text, a photorealistic look, a 3D render look."""

ASPECT = {"1x1": "1:1", "3x4": "3:4 (portrait)", "4x3": "4:3 (landscape)", "9x16": "9:16 (portrait)", "16x9": "16:9 (landscape)"}


def main():
    if len(sys.argv) != 2:
        print(__doc__)
        sys.exit(1)
    room = sys.argv[1]
    d = json.load(open(os.path.join(DESC, room + ".json"), encoding="utf-8"))
    files = json.load(open(MANIFEST, encoding="utf-8"))["files"]
    mine = {k: v for k, v in files.items() if v["room"] == room}
    out = [f"# {d['room_name']}: image prompts",
           "",
           f"Generated by `python game/tools/make_prompts.py {room}` from `docs/prompts/descriptions/{room}.json`. Edit the JSON, not this file.",
           "Workflow and checks: `docs/prompts/google_test_batch.md`. Upload files come from `art_guides/` (`python game/tools/make_art_guides.py`).",
           "",
           "For every image: attach the files listed, set the aspect ratio, paste the prompt and generate 4 versions. Save the best one to `art_inbox/<save as>` and tell Claude (or run `python game/tools/cutout.py art_inbox/<file> <file>` yourself).",
           "", "## Checklist", ""]
    order = []
    for k, v in sorted(mine.items(), key=lambda kv: (kv[1]["kind"] != "shell", kv[0])):
        order.append(k)
        out.append(f"- [ ] `{k}`")
    out.append("")

    sh = d["shell"]
    out += ["## Room shells", ""]
    for k in [k for k in order if mine[k]["kind"] == "shell"]:
        v = mine[k]
        aspect = ASPECT[v["ai_guide"].rsplit("_", 1)[1][:-4]]
        if v["state"] == "haunted":
            attach = f"Image 1 = `{v['ai_guide']}`"
            prompt = SHELL_HAUNTED.format(haunted=sh["haunted"])
        else:
            styles = sh.get("wall_styles") or [sh.get("wall", "fresh wallpaper in good repair")]
            wall = styles[v["style"] - 1] if v["style"] else styles[0]
            attach = f"Image 1 = your approved `{room}_shell_haunted.png` (the original, before cut-out)"
            prompt = SHELL_RESTORED.format(name=d["room_name"], restored=sh["restored"], wall=wall)
        label = f" (wallpaper style {v['style']})" if v.get("style") else ""
        out += [f"### `{k}`{label}", f"**Attach:** {attach} · **Aspect:** {aspect}", "", "```", prompt, "```", ""]

    out += ["## Items", "", f"Every item attaches **Image 2 = `{STYLE_REF}`** (the approved clock) as the style reference.", ""]
    for k in [k for k in order if mine[k]["kind"] == "item"]:
        v = mine[k]
        t = d["items"].get(v["task"])
        if t is None:
            out += [f"### `{k}`", f"_No description for {v['task']} in descriptions/{room}.json yet._", ""]
            continue
        if v["styles"]:
            look = t["styles"][v["style"] - 1].split(": ", 1)[-1]
            label = f" (style {v['style']}: {t['styles'][v['style'] - 1].split(':')[0]})"
        else:
            look = t["look"]
            label = ""
        prompt = ITEM.format(subject=t["subject"], front=FRONT[t["front"]], look=look)
        out += [f"### `{k}`: {v['name']}{label}",
                f"**Attach:** Image 1 = `{v['ai_guide']}`, Image 2 = `{STYLE_REF}` · **Aspect:** {ASPECT[v['aspect']]}",
                "", "```", prompt, "```", ""]
    path = os.path.join(ROOT, "docs", "prompts", room + ".md")
    open(path, "w", encoding="utf-8", newline="\n").write("\n".join(out))
    print(f"wrote {path}: {len(order)} images")


if __name__ == "__main__":
    main()

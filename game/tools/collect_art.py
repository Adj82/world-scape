"""Bring one part's generated pictures from Downloads into the game.

    python game/tools/collect_art.py 1            # match, copy to art_inbox/, cut out, install
    python game/tools/collect_art.py 1 --dry      # only show which download goes to which job
    python game/tools/collect_art.py 1 --from D   # look in folder D instead of ~/Downloads

Reads art_guides/upload/part<N>/jobs.json (make_flow_task.py). Takes the pictures
downloaded after the part was built, oldest first, and checks each against its job's
guide (aspect ratio and where the non-magenta shapes are; for full-picture backdrops,
the rough light and dark layout), so a skipped or extra download can't silently shift
everything. Then runs cutout.py (rooms, backdrops) or split_batch.py (sheets) on each.
"""
import hashlib
import json
import os
import shutil
import subprocess
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
UPLOAD = os.path.join(ROOT, "art_guides", "upload")
INBOX = os.path.join(ROOT, "art_inbox")
EXTS = (".png", ".jpg", ".jpeg", ".webp")
GRID = 48


def mask(path):
    """Coarse map of where the picture is NOT the flat background colour (magenta, or
    green for some cast sheets), taken from the picture's border."""
    im = Image.open(path).convert("RGB").resize((GRID, GRID), Image.BILINEAR)
    a = np.asarray(im).astype(int)
    border = np.concatenate([a[0], a[-1], a[:, 0], a[:, -1]])
    bg = np.median(border, axis=0)
    return np.sqrt(((a - bg) ** 2).sum(axis=2)) > 90


def layout(path):
    """Coarse light/dark layout of a full picture, for matching a backdrop to its guide."""
    a = np.asarray(Image.open(path).convert("L").resize((16, 9), Image.BILINEAR)).astype(float).ravel()
    return (a - a.mean()) / (a.std() or 1.0)


KEYS = np.array([[255, 0, 255], [0, 255, 0]])   # the sheets' background colours


def keyed(path):
    """True if the picture stands on a flat magenta or green background (a sheet, not a scene)."""
    im = Image.open(path).convert("RGB").resize((GRID, GRID), Image.BILINEAR)
    a = np.asarray(im).astype(int)
    bg = np.median(np.concatenate([a[0], a[-1], a[:, 0], a[:, -1]]), axis=0)
    return bool(np.sqrt(((KEYS - bg) ** 2).sum(axis=1)).min() < 60)


def aspect(path):
    with Image.open(path) as im:
        return im.width / im.height


def _md5(path):
    with open(path, "rb") as f:
        return hashlib.md5(f.read()).hexdigest()


def iou(a, b):
    u = (a | b).sum()
    return (a & b).sum() / u if u else 0.0


def main():
    args = [a for a in sys.argv[1:]]
    dry = "--dry" in args
    src = os.path.expanduser("~/Downloads")
    if "--from" in args:
        src = args[args.index("--from") + 1]
    nums = [a for a in args if a.isdigit()]
    if not nums:
        print(__doc__)
        sys.exit(1)
    part_dir = os.path.join(UPLOAD, f"part{nums[0]}")
    spec = json.load(open(os.path.join(part_dir, "jobs.json"), encoding="utf-8"))
    jobs = spec["jobs"]
    since = os.path.getmtime(os.path.join(part_dir, "jobs.json"))
    cands = sorted((os.path.join(src, f) for f in os.listdir(src)
                    if f.lower().endswith(EXTS) and os.path.getmtime(os.path.join(src, f)) > since),
                   key=os.path.getmtime)
    # Parts are often built together, so an earlier part's downloads are "new" too: drop
    # any picture already copied into art_inbox/ (same bytes) by an earlier collection.
    seen = {_md5(os.path.join(INBOX, f)) for f in os.listdir(INBOX)} if os.path.isdir(INBOX) else set()
    done = [c for c in cands if _md5(c) in seen]
    cands = [c for c in cands if c not in done]
    print(f"{len(cands)} new pictures in {src} for {len(jobs)} jobs"
          + (f" ({len(done)} skipped: already collected by an earlier part)" if done else ""))
    if not cands:
        sys.exit(1)

    guides = {}
    for j in jobs:
        if j.get("guide"):
            g = os.path.join(part_dir, j["guide"])
        elif j["type"] == "sheet":
            g = os.path.join(part_dir, j["file"])
        else:
            g = os.path.join(part_dir, j["file"].split("_shell_")[0] + "_room_guide.png")
            if not os.path.exists(g):   # restored shell of a room whose haunted art came earlier
                g = os.path.join(part_dir, j["file"].split("_shell_")[0] + "_shell_haunted.png")
        guides[j["job"]] = (aspect(g), layout(g) if j["type"] == "backdrop" else mask(g))
    feats = {c: (aspect(c), mask(c), keyed(c), layout(c)) for c in cands}

    def fit(j, c):
        ga, gm = guides[j["job"]]
        ca, cm, flat, cl = feats[c]
        if abs(ca / ga - 1) > 0.12:
            return 0.0
        if j["type"] == "backdrop":   # a full scene: anything on a flat colour is a sheet instead
            return 0.0 if flat else 0.4 + 0.5 * max(0.0, float(np.dot(gm, cl)) / gm.size)
        return iou(gm, cm)

    # Line the downloads up with the jobs in order (like a diff): an extra download or a
    # skipped job is passed over, a pair must look alike, and the most alike wins.
    nj, nc = len(jobs), len(cands)
    score = [[0.0] * (nc + 1) for _ in range(nj + 1)]
    move = [[None] * (nc + 1) for _ in range(nj + 1)]
    for a in range(nj + 1):
        for b in range(nc + 1):
            if a == 0 and b == 0:
                continue
            opts = []
            if a and b:
                f = fit(jobs[a - 1], cands[b - 1])
                if f >= 0.35:
                    opts.append((score[a - 1][b - 1] + f, "pair"))
            if a:
                opts.append((score[a - 1][b], "skip_job"))
            if b:
                opts.append((score[a][b - 1], "skip_pic"))
            score[a][b], move[a][b] = max(opts, key=lambda o: (o[0], o[1] == "pair"))
    pairs = []
    a, b = nj, nc
    while a or b:
        m = move[a][b]
        if m == "pair":
            pairs.append((jobs[a - 1], cands[b - 1]))
            a, b = a - 1, b - 1
        elif m == "skip_job":
            a -= 1
        else:
            b -= 1
    pairs.reverse()
    got = {j["job"]: c for j, c in pairs}
    for j in jobs:
        c = got.get(j["job"])
        print(f"  job {j['job']:>2} {j['file']:<26} <- " +
              (f"{os.path.basename(c)}  (match {fit(j, c):.2f})" if c else "NOTHING MATCHED: redo this job"))
    for c in cands:
        if c not in got.values():
            print(f"  (not used: {os.path.basename(c)})")
    if dry:
        return
    os.makedirs(INBOX, exist_ok=True)
    for j, c in pairs:
        dest = os.path.join(INBOX, j["file"])
        shutil.copy(c, dest)
        if j["type"] == "sheet":
            cmd = [sys.executable, os.path.join(HERE, "split_batch.py"), dest, j["batch"]]
        else:
            cmd = [sys.executable, os.path.join(HERE, "cutout.py"), dest, j["file"]]
        r = subprocess.run(cmd, capture_output=True, text=True, cwd=ROOT)
        out = (r.stdout + r.stderr).strip()
        print(f"job {j['job']}: " + (out.replace("\n", "\n    ") if out else "ok"))


if __name__ == "__main__":
    main()

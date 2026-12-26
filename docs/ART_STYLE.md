# Art style guide

Keep every image in the game looking like it came from the same artist. When generating with AI, **reuse the same prompt blocks below** and only change the subject.

## Look
- **2D painted / illustrated**, soft shading, slightly chunky shapes; not photo-real, not pixel art.
- **Cozy-spooky:** cute, never scary. Ghosts are round, soft and expressive.
- Every room exists in two states:
  - **Haunted:** desaturated, cold, dusty, cobwebs, vines, broken boards, moonlight.
  - **Restored:** warm, golden lamplight, saturated colours, clean and lived-in.

## Palette (starting point)
| Use | Colours |
|---|---|
| Haunted base | `#1B1424` deep purple-black, `#3A3350` dusty violet, `#5E6B73` cold grey |
| Ghost glow | `#A8F0E0` ectoplasm mint, `#C9B6FF` soft lilac |
| Restored warmth | `#F4C77B` lamp gold, `#C8553D` brick red, `#6B8F4E` leaf green, `#F6EEDC` cream |
| UI | `#2A1F38` panels, `#F4C77B` buttons and highlights, `#FFFFFF` text |

## The camera (every image must match it)
The mansion uses one fixed **near-isometric** camera, the classic 2:1 game view:
- **Parallel projection** (orthographic): no vanishing points, so things far away are the same size as things close by.
- Camera rotated **45°** around the room and tilted **30°** down. A 1×1 floor tile is a diamond **twice as wide as it is tall** (128×64 px on screen at 1920×1080).
- Room space: **x** runs along the right back wall, **y** along the left back wall, **z** points up. The back corner of the room is at the top-centre of the screen.
- **Light comes from the upper left.** The right back wall is lit and the left back wall is in shade. On furniture, top faces are lightest, left-facing sides are mid-tone and right-facing sides are darkest.

The placeholder boxes the game draws today follow exactly these rules. **Screenshot the placeholder and use it as the AI guide image** (image-to-image or ControlNet), so the generated art lines up with the box.

## Rules for usable game art
1. **Furniture and decor are separate images** with transparent backgrounds (PNG), never baked into the room.
2. Rooms are an **empty shell**: floor, two back walls, windows and doors cut into the walls. Two versions of each, haunted and restored. The game crossfades between them as the room is restored.
3. **Each item fills its box.** Every task has a box in `rooms.json` (`at` position, `size` w×d×h in tiles). The item's PNG is stretched over that box's on-screen bounding rectangle, so the object should touch the edges of its image, with no extra empty margin.
4. Each decor slot needs **3 style variants** at the same size and angle.
5. Export at **2×** the on-screen size (the game is designed at 1920×1080).
6. **Pinterest = mood board only.** Never put someone else's image in the game.
7. If using AI tools, check that their terms allow commercial use, and keep the prompts you used in `docs/prompts/`.
8. AI tools drift on angle. **Reject any image whose angle doesn't match the guide**; don't try to fix perspective by hand.

## Prompt template
```
[SUBJECT], 2D painted game asset, cozy spooky Victorian mansion style,
isometric view, 2:1 isometric angle, orthographic, no perspective distortion,
soft shading, light from the upper left,
warm golden lamplight / OR / cold blue moonlight and dust,
clean edges, isolated on transparent background,
consistent with a cute casual mobile game, no text
```
Examples of SUBJECT: "an ornate brass chandelier", "a broken wooden staircase covered in cobwebs", "a cute round friendly ghost cat, mint glow".

Room shells: replace the subject with "an empty isometric room corner, two walls and a wooden floor, [haunted | restored] Victorian [room name], no furniture".

## File naming
`assets/art/<area>/<room>_<item>_<variant>.png`, for example `assets/art/rooms/foyer_chandelier_2.png`, `assets/art/rooms/foyer_shell_haunted.png`.

The game picks up room art automatically: `assets/art/rooms/<task_id>_<style>.png` (style 1–3; items without styles use `_1`) and `assets/art/rooms/<room_id>_shell_haunted.png` / `_shell_restored.png`. Drop a file in with the right name and it replaces the placeholder. Decor props (rooms.json `props`) use `assets/art/rooms/<prop_id>.png`; a prop with `art` reuses that file instead (`<art>_<style>.png` when `styled`), flipped when `mirror` is set. Hanging lights include their short chain in the picture: the chain's top touches the top of the box.

Outside the rooms, the same rule (right name, and it replaces the placeholder):

| What | File | Painted in |
|---|---|---|
| Cast portraits and room sprites | `assets/art/characters/<id>_<expression>.png`, `<id>_full_<state>.png` | Part 5 (`docs/prompts/characters.md`) |
| Mischiefs and Hobs | `assets/art/mischiefs/<kind>_mischief.png`, `<kind>_hob.png` | Part 6 (`docs/prompts/mischiefs.md`) |
| Mini-game backdrops | `assets/art/minigames/<lab\|seance\|garden>_bg.png` (full 16:9 pictures, no cutout) | Part 7 (`docs/prompts/minigame_art.md`) |
| Mini-game pieces | `assets/art/minigames/candle.png`, `seance_table.png` | Part 7 |
| HUD and picker icons | `assets/art/ui/<star\|coin\|potion_sort_icon\|seance_icon\|cursed_vines_icon>.png` | Part 7 |

### Art modelled in code
The Attic, the Ballroom, the Mischiefs and Hobs, and the mini-game backdrops, icons and pieces are small 3D models in `game/tools/room_art/`, rendered through the camera above and finished with soft brown ink lines and a painterly filter so they sit next to the painted rooms. `kit.py` holds the shapes, materials and renderer; `attic.py`, `ballroom.py`, `shells.py` and `sprites.py` hold the pictures.

    pip install bpy OpenEXR scipy pillow
    python game/tools/make_art_guides.py                       # once: the picture sizes
    python game/tools/room_art/build.py ballroom_doors         # every picture whose name contains the text
    python game/tools/room_art/build.py attic --quick --out x  # small, rough previews somewhere else

A painted picture with the same file name simply replaces one of these.

The bottles, boards and vines stay code-drawn: they animate and change shape every level. So does anything the game moves or lights by itself (candle flames, glows, sparkles).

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

## Rules for usable game art
1. **Furniture and decor are separate images** with transparent backgrounds (PNG), never baked into the room.
2. Rooms are drawn as an **empty shell** (walls, floor, windows). Objects are placed on top.
3. Each decor slot needs **3 style variants** at the same size and perspective.
4. **Same camera:** straight-on, slight top-down, like a dollhouse cross-section.
5. Export at 2× of the on-screen size (the game is designed at 1920×1080).
6. **Pinterest = mood board only.** Never put someone else's image in the game.
7. If using AI tools, check that their terms allow commercial use, and keep the prompts you used in `docs/prompts/`.

## Prompt template
```
[SUBJECT], 2D painted game asset, cozy spooky Victorian mansion style,
soft shading, warm lamplight / OR / cold moonlight and dust,
straight-on view, clean edges, isolated on transparent background,
consistent with a cute casual mobile game, no text
```
Examples of SUBJECT: "an ornate brass chandelier", "a broken wooden staircase covered in cobwebs", "a cute round friendly ghost cat, mint glow".

## File naming
`assets/art/<area>/<room>_<item>_<variant>.png`, for example `assets/art/rooms/foyer_chandelier_2.png`, `assets/art/rooms/foyer_shell_haunted.png`.

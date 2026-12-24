# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

world-scape: a cozy-spooky 2D puzzle game where the player restores a haunted mansion room by room. Mini-game wins pay ★ stars, and stars are spent on restoration tasks. Built with **Godot 4.4, GDScript, GL Compatibility renderer**. Android comes first, in landscape at a 1920×1080 design resolution.

- `docs/GDD.md` is the design source of truth: rules, difficulty curves and generation algorithms for each mini-game, economy numbers, roadmap (M0–M5). Items marked **[DECIDE]** are placeholder decisions the owners may change.
- `docs/ART_STYLE.md` covers the palette, asset rules, the AI prompt template and asset naming (`assets/art/<area>/<room>_<item>_<variant>.png`).

## How we work together (always follow, every prompt)

The user and Claude are game partners building this together. These rules come from the user and override any habit of just executing instructions:

1. **Don't blindly agree.** For every decision or command, give an honest opinion of what would be best for the game, including disagreement and the reasons. Move forward only once we've talked it through and agreed.
2. **Ask, don't assume.** Anything that could affect the game and leaves you unsure or guessing (design, story, content, look and feel, economy, scope, platforms, money) is a question for the user. Say what you're thinking and what you'd recommend, then ask. Purely internal code details (naming, file structure, refactors that don't change behaviour) are yours to decide; mention them briefly.
3. **Unclear prompt → ask right away.** If any part of a request is ambiguous, ask about it before starting. Ask plainly and confidently.
4. **Bring creativity.** The user wants your ideas and input on the game, not just implementation.
5. **Share ideas whenever they come up.** If you think of an improvement, feature, risk or alternative at any point, even outside the current task, tell the user.

## Commands

The Godot project root is `game/`, so `res://` maps to `game/`. There is no build system or linter. Tests are plain `SceneTree` scripts in `game/tests/`, with no framework, and they exit non-zero on failure.

```sh
godot --path game                 # run the game (main scene: res://main.tscn)
godot --path game -e              # open in the editor
godot --path game --headless --import   # (re)import; registers new class_name scripts and shows parse errors
godot --path game --headless -s res://tests/test_potion_sort.gd   # Potion Sort rules/solver/generator tests
godot --path game --headless -s res://tests/test_mansion.gd       # rooms.json validation + progress rules
godot --path game --headless -s res://tests/test_seance.gd        # every shipped Séance puzzle is unique, board rules
godot --path game --headless -s res://tests/test_cursed_vines.gd  # vine rules + 80 generated levels solvable
godot --path game --headless -s res://tools/gen_seance_levels.gd  # REGENERATES Séance levels.json (changes everyone's levels)
```

GDScript rejects `:=` when the right-hand side is untyped (Dictionary/Array element, untyped return). It's a parse error, not a warning, so write `var x: T = ...` there. The `--import` run will report it.

After adding a new `class_name` script, run `--import` once before `-s` tests, or the class won't resolve. Autoloads (`GameState`, `SceneRouter`) can't be referenced at compile time from a `-s` script, or from any script it loads. That's why the tested logic (`MansionData` and each mini-game's rule classes) never touches autoloads, and why progress is passed into it as plain dictionaries.

## Architecture

**Autoloads** (registered in `game/project.godot`):
- `GameState` (`core/game_state.gd`) holds all persistent state: stars, coins, per-game level counters, completed mansion tasks, decor choices, one-off story `flags` (e.g. `intro_seen`, `greeted_<room>`) and player `settings` (sfx/music/vibration, which `reset_progress()` keeps). Every mutation saves right away to `user://save.json`, which is versioned by `SAVE_VERSION`. JSON numbers load as floats, so `load_game()` casts them back to int. Keep doing this for any new int fields.
- `Audio` (`core/audio.gd`): `Audio.play("<name>")` plays `assets/audio/sfx/<name>.wav`, and `Audio.vibrate()` gives haptics. Both respect `GameState` settings. Every `BaseButton` gets a tap sound automatically through `node_added`. The current SFX are synthesized placeholders from `python game/tools/make_sfx.py`, and real files with the same names replace them.
- `SceneRouter` (`core/scene_router.gd`) handles scene changes. Its `MINIGAMES` dict is the registry of mini-games. A game counts as "available" only once its scene file exists at the registered path (`res://minigames/<id>/<id>.tscn`). Until then the hub shows it as "coming soon". Its `_ready()` sets the shared theme from `ui/ui_theme.gd` on the root window, so every Control inherits it.

**Mini-game contract.** This contract is shared between the two halves of the team ("the house" and "the games"), so change it only on purpose and in both places:
- The root node of each mini-game scene extends `MiniGame` (`core/minigame.gd`). It overrides `start(level)`, then calls `finish(won, perfect)` exactly once, or `quit()` to leave with no reward.
- `finish()` builds a `MiniGameResult` (`core/minigame_result.gd`) and gets the rewards from `Economy.rewards_for()`. Mini-games never compute rewards themselves.
- Flow: `SceneRouter.start_minigame(id)` creates the game scene and passes in `GameState.get_level(id)`. On `finished`, it calls `GameState.apply_result()` (rewards are applied at once, and the level advances only on a win). It then shows `ResultPopup` over the game, offering "Next level" or "Mansion".

**Economy.** `core/economy.gd` holds every tunable number: starting coins, rewards and booster prices. Change values there and keep them in sync with GDD §6. Never hard-code them inside games.

**Mansion.** `main.tscn` (the `SceneRouter.HUB_SCENE`) is the mansion view, `mansion/mansion_view.gd`.
- **Data:** `mansion/data/rooms.json` holds the rooms, their tasks, the ghost dialogue and Wisp's `wisp_cheers`. Its `_doc` field documents the schema. Each room has a `size` [W, D] in floor tiles, a `wall_height`, a `map` [col, row] spot on the house map and a `ghost_pos`. A task's `kind` decides how it's drawn:
  - `item` is a box at `at` [x, y, z] with `size` [w, d, h], in tiles
  - `remove` is haunted `clutter` that disappears
  - `wall` and `floor` recolour the room
  - `styles` is 0 for no choice or 3 for a decor slot.

  `test_mansion.gd` checks that every box fits inside its room and that solid boxes don't overlap.
- **Rules:** these live in `MansionData` (`mansion/mansion_data.gd`): prerequisites, room unlocks (a room opens when the previous one is complete) and the progress fraction. `GameState.complete_task()` only spends stars and records the task, so always check `MansionData.is_task_available()` first. `test_mansion.gd` checks that room star totals match GDD §5, so update both together.
- **Drawing:** the view is near-isometric (rules in `docs/ART_STYLE.md`). `Iso` (`mansion/iso.gd`) projects room space (x along the right wall, y along the left wall, z up) to screen pixels, and `Iso.behind()` gives the depth order for boxes. `RoomView` draws one room as a diorama in code, owns the pan/pinch camera (`focus_on`, `reset_camera`) and plays the awaitable `play_restore()` (zoom, item drop, sparkles, Wisp cheer). If `assets/art/rooms/<task_id>_<style+1>.png` or `<room>_shell_haunted/restored.png` exists, it replaces the placeholder automatically. `HouseMap` is the Map popup.
- **Story:** `mansion_view.gd` runs the story beats with `await`: Wisp's intro, then a room greeting, then the ghost-freed dialogue when the last task is bought, then a fade to the next room. Only the current room's `RoomView` is visible. `_busy` blocks input while a sequence runs.

**UI pattern.** Popups are built in code on `ModalPanel` (`ui/modal_panel.gd`): `ModalPanel.open(parent, title)` adds widgets to `.content`, and the caller can `await m.closed`. `TaskPanel`, `DecorPicker`, `GameHub`, `ResultPopup` and `DialoguePopup` are static builders on top of it. There are no `.tscn` files apart from scene roots.

**Mini-game layout.** Potion Sort (`minigames/potion_sort/`) is the pattern to follow. Its rules are pure `RefCounted` classes with no nodes (`PotionBoard`, `PotionSolver`, `PotionGenerator`), so they can be tested headless. The scene script (`potion_sort.gd`, which extends `MiniGame`) handles only input, layout and boosters. Levels are seeded by level number (`level * 1000 + attempt`) and re-rolled until the solver proves them solvable. Changing the generator or the colour curve changes every player's levels. Across all games, "perfect" means no booster was used (free Potion Sort undos included) and no mistake was made (Séance: a wrong ghost; Cursed Vines: a lost life).

**Level sources differ per game.**
- **Potion Sort and Cursed Vines** generate levels at runtime, seeded by level number. A solver or greedy-removal check proves each one solvable.
- **Séance** needs a uniqueness check that is too slow for phones, so its puzzles are generated offline by `tools/gen_seance_levels.gd` into `minigames/seance/data/levels.json`. These are pools per grid size, and `SeanceLevels` reuses them under the 8 square symmetries once a pool runs out.

Size and difficulty curves (GDD §7) live in each game's generator or levels class.

**Current state.** M1–M3 are done, all with placeholder art drawn in code:
- M1: Potion Sort
- M2: the mansion loop, with the Grand Foyer plus placeholder-content Kitchen and Library
- M3: Séance and Cursed Vines
- Part of M4: SFX, haptics, a Settings popup, a pour tilt, and sparkles when a task is done
- The mansion reworked into focused near-isometric rooms with a house map, a restore animation and Wisp reactions

Not built yet:
- Music
- Ads ("×2 coins", the "or ad" boosters)
- Sound
- Real art
- Pinch-zoom in Cursed Vines
- Cursed Vines silhouettes tied to the next mansion item (they currently cycle through `VineMasks.ORDER`) Offline tools live in `game/tools/`, not a top-level `tools/` as the GDD sketches, because they need the game's classes. Exclude that folder in export presets.

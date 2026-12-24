# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

world-scape: a cozy-spooky 2D puzzle game where the player restores a haunted mansion room by room. Mini-game wins pay ★ stars, and stars are spent on restoration tasks. Built with **Godot 4.4, GDScript, GL Compatibility renderer**. Android comes first, in landscape at a 1920×1080 design resolution.

- `docs/GDD.md` is the design source of truth: rules, difficulty curves and generation algorithms for each mini-game, economy numbers, roadmap (M0–M5). Items marked **[DECIDE]** are placeholder decisions the owners may change.
- `docs/ART_STYLE.md` covers the palette, asset rules, the AI prompt template and asset naming (`assets/art/<area>/<room>_<item>_<variant>.png`).

## Commands

The Godot project root is `game/`, so `res://` maps to `game/`. There is no build system or linter. Tests are plain `SceneTree` scripts in `game/tests/`, with no framework, and they exit non-zero on failure.

```sh
godot --path game                 # run the game (main scene: res://main.tscn)
godot --path game -e              # open in the editor
godot --path game --headless --import   # (re)import; registers new class_name scripts and shows parse errors
godot --path game --headless -s res://tests/test_potion_sort.gd   # Potion Sort rules/solver/generator tests
godot --path game --headless -s res://tests/test_mansion.gd       # rooms.json validation + progress rules
```

After adding a new `class_name` script, run `--import` once before `-s` tests, or the class won't resolve. Autoloads (`GameState`, `SceneRouter`) can't be referenced at compile time from a `-s` script, or from any script it loads. That's why the tested logic (`MansionData`, the `Potion*` rule classes) never touches autoloads, and why progress is passed into it as plain dictionaries.

## Architecture

**Autoloads** (registered in `game/project.godot`):
- `GameState` (`core/game_state.gd`) holds all persistent state: stars, coins, per-game level counters, completed mansion tasks, decor choices and one-off story `flags` (e.g. `intro_seen`, `greeted_<room>`). Every mutation saves right away to `user://save.json`, which is versioned by `SAVE_VERSION`. JSON numbers load as floats, so `load_game()` casts them back to int. Keep doing this for any new int fields.
- `SceneRouter` (`core/scene_router.gd`) handles scene changes. Its `MINIGAMES` dict is the registry of mini-games. A game counts as "available" only once its scene file exists at the registered path (`res://minigames/<id>/<id>.tscn`). Until then the hub shows it as "coming soon". Its `_ready()` sets the shared theme from `ui/ui_theme.gd` on the root window, so every Control inherits it.

**Mini-game contract.** This contract is shared between the two halves of the team ("the house" and "the games"), so change it only on purpose and in both places:
- The root node of each mini-game scene extends `MiniGame` (`core/minigame.gd`). It overrides `start(level)`, then calls `finish(won, perfect)` exactly once, or `quit()` to leave with no reward.
- `finish()` builds a `MiniGameResult` (`core/minigame_result.gd`) and gets the rewards from `Economy.rewards_for()`. Mini-games never compute rewards themselves.
- Flow: `SceneRouter.start_minigame(id)` creates the game scene and passes in `GameState.get_level(id)`. On `finished`, it calls `GameState.apply_result()` (rewards are applied at once, and the level advances only on a win). It then shows `ResultPopup` over the game, offering "Next level" or "Mansion".

**Economy.** `core/economy.gd` holds every tunable number: starting coins, rewards and booster prices. Change values there and keep them in sync with GDD §6. Never hard-code them inside games.

**Mansion.** `main.tscn` (the `SceneRouter.HUB_SCENE`) is the mansion view, `mansion/mansion_view.gd`.
- **Data:** `mansion/data/rooms.json` holds the rooms, their tasks and the ghost dialogue. Its `_doc` field documents the schema. A task's `kind` decides how it's drawn:
  - `item` appears at `pos` (x, y, w, h on a 1600×900 room canvas, with the floor at y=720)
  - `remove` is haunted clutter that disappears
  - `wall` and `floor` recolour the room
  - `styles` is 0 for no choice or 3 for a decor slot.
- **Rules:** these live in `MansionData` (`mansion/mansion_data.gd`): prerequisites, room unlocks (a room opens when the previous one is complete) and the progress fraction. `GameState.complete_task()` only spends stars and records the task, so always check `MansionData.is_task_available()` first. `test_mansion.gd` checks that room star totals match GDD §5, so update both together.
- **Drawing:** `RoomView` draws each room in code. If `assets/art/rooms/<task_id>_<style+1>.png` exists, it replaces that item's placeholder automatically.
- **Story:** `mansion_view.gd` runs the story beats with `await`: Wisp's intro, then a room greeting, then the ghost-freed dialogue when the last task is bought, then a pan to the next room. `_busy` blocks input while a sequence runs.

**UI pattern.** Popups are built in code on `ModalPanel` (`ui/modal_panel.gd`): `ModalPanel.open(parent, title)` adds widgets to `.content`, and the caller can `await m.closed`. `TaskPanel`, `DecorPicker`, `GameHub`, `ResultPopup` and `DialoguePopup` are static builders on top of it. There are no `.tscn` files apart from scene roots.

**Mini-game layout.** Potion Sort (`minigames/potion_sort/`) is the pattern to follow. Its rules are pure `RefCounted` classes with no nodes (`PotionBoard`, `PotionSolver`, `PotionGenerator`), so they can be tested headless. The scene script (`potion_sort.gd`, which extends `MiniGame`) handles only input, layout and boosters. Levels are seeded by level number (`level * 1000 + attempt`) and re-rolled until the solver proves them solvable. Changing the generator or the colour curve changes every player's levels. "Perfect" means no undo (free ones included) and no extra bottle.

**Current state.** M1 (Potion Sort) and M2 (the mansion loop with the Grand Foyer, plus a placeholder Kitchen) are done, using placeholder art drawn in code. Séance and Cursed Vines are not built yet. Ads ("×2 coins", "or ad" boosters) are not built either. The planned folders are `minigames/`, `mansion/` (view code), `assets/` and a top-level `tools/` for offline level generators. Séance puzzles are meant to be pre-generated offline and shipped as data. Potion Sort levels are seeded by level number and checked with a solver.

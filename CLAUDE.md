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
```

After adding a new `class_name` script, run `--import` once before `-s` tests, or the class won't resolve.

## Architecture

**Autoloads** (registered in `game/project.godot`):
- `GameState` (`core/game_state.gd`) holds all persistent state: stars, coins, per-game level counters, completed mansion tasks and decor choices. Every mutation saves right away to `user://save.json`, which is versioned by `SAVE_VERSION`. JSON numbers load as floats, so `load_game()` casts them back to int. Keep doing this for any new int fields.
- `SceneRouter` (`core/scene_router.gd`) handles scene changes. Its `MINIGAMES` dict is the registry of mini-games. A game counts as "available" only once its scene file exists at the registered path (`res://minigames/<id>/<id>.tscn`). Until then the hub shows it as "coming soon".

**Mini-game contract.** This contract is shared between the two halves of the team ("the house" and "the games"), so change it only on purpose and in both places:
- The root node of each mini-game scene extends `MiniGame` (`core/minigame.gd`). It overrides `start(level)`, then calls `finish(won, perfect)` exactly once, or `quit()` to leave with no reward.
- `finish()` builds a `MiniGameResult` (`core/minigame_result.gd`) and gets the rewards from `Economy.rewards_for()`. Mini-games never compute rewards themselves.
- Flow: `SceneRouter.start_minigame(id)` creates the game scene and passes in `GameState.get_level(id)`. On `finished`, it calls `GameState.apply_result()`, which advances the level only on a win, then returns to the hub. The hub reads `GameState.last_result` to show the outcome.

**Economy.** `core/economy.gd` holds every tunable number: starting coins, rewards and booster prices. Change values there and keep them in sync with GDD §6. Never hard-code them inside games.

**Mansion data.** Rooms and tasks live in `mansion/data/rooms.json`. Each task has an `id`, a `cost` in stars, `requires` (prerequisite task ids) and `styles` (0 means it is not a decor slot, 3 means three decor variants). `GameState.complete_task()` only spends stars and records the task. Checking prerequisites is the job of the mansion code, which does not exist yet.

**Mini-game layout.** Potion Sort (`minigames/potion_sort/`) is the pattern to follow. Its rules are pure `RefCounted` classes with no nodes (`PotionBoard`, `PotionSolver`, `PotionGenerator`), so they can be tested headless. The scene script (`potion_sort.gd`, which extends `MiniGame`) handles only input, layout and boosters. Levels are seeded by level number (`level * 1000 + attempt`) and re-rolled until the solver proves them solvable. Changing the generator or the colour curve changes every player's levels. "Perfect" means no undo (free ones included) and no extra bottle.

**Current state.** `main.tscn` plus `ui/main_menu.gd` is a temporary hub that builds its UI in code. The mansion view is planned to replace it in M2. Potion Sort is playable with placeholder art, which is drawn in code by `PotionBottleView`. Séance and Cursed Vines are not built yet. The planned folders are `minigames/`, `mansion/` (view code), `assets/` and a top-level `tools/` for offline level generators. Séance puzzles are meant to be pre-generated offline and shipped as data. Potion Sort levels are seeded by level number and checked with a solver.

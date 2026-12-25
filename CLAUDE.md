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
godot --path game --headless -s res://tests/test_cursed_vines.gd  # vine rules, every silhouette solvable, golden level hashes
godot --path game --headless -s res://tests/test_minigame_helpers.gd  # LevelBrewer + AdBooster (with a fake Ads node)
godot --path game --headless -s res://tests/test_audio.gd         # every music track/SFX exists, music loops, live music system
godot --path game --headless -s res://tests/test_daily.gd         # daily gift rules + ad/daily economy numbers
godot --path game --headless -s res://tools/make_icons.gd         # re-render assets/icon/*.png from icon.svg
python game/tools/make_sfx.py      # regenerate placeholder SFX
python game/tools/make_music.py [track]   # regenerate placeholder music loops; "mansion" = base + 8 layer stems (new .import files need edit/loop_mode=2, compress/mode=2)
python game/tools/make_art_guides.py               # art guides + art_guides/manifest.json (slow: run in the background)
python game/tools/make_flow_task.py plan|<part>    # the art plan: build art_guides/upload/part<N>/ for Google Flow (1-4 rooms, 5 the cast, 6 the Mischiefs, 7 the mini-game art)
godot --path game -s res://tools/render_cast.gd    # cast guide pictures for part 5 (art_guides/cast/; needs a window)
godot --path game -s res://tools/render_sprite_guides.gd   # guide pictures for parts 6-7 (art_guides/mischiefs/, minigames/; needs a window)
python game/tools/collect_art.py <part> [--dry]    # newest Downloads -> art_inbox/ -> cut out into assets/art/<folder>/ (skips pictures an earlier part collected)
python game/tools/cutout.py --lossy-all            # set every art file's Godot import to lossy WebP (cutout does it for new art)
godot --path game --headless -s res://tools/gen_seance_levels.gd  # REGENERATES Séance levels.json (changes everyone's levels)
```

GDScript rejects `:=` when the right-hand side is untyped (Dictionary/Array element, untyped return). It's a parse error, not a warning, so write `var x: T = ...` there. The `--import` run will report it.

Potion Sort and Cursed Vines tests hold **golden md5 hashes** of generated levels. If one fails, players' levels changed: update the hash only on purpose.

After adding a new `class_name` script, run `--import` once before `-s` tests, or the class won't resolve. Autoloads (`GameState`, `SceneRouter`) can't be referenced at compile time from a `-s` script, or from any script it loads. That's why the tested logic (`MansionData` and each mini-game's rule classes) never touches autoloads, and why progress is passed into it as plain dictionaries.

## Architecture

**Autoloads** (registered in `game/project.godot`):
- `GameState` (`core/game_state.gd`) holds all persistent state: stars, coins, per-game level counters, completed mansion tasks, decor choices, one-off story `flags` (e.g. `intro_seen`, `greeted_<room>`) and player `settings` (sfx/music/vibration, which `reset_progress()` keeps). Every mutation saves right away to `user://save.json`, which is versioned by `SAVE_VERSION`. JSON numbers load as floats, so `load_game()` casts them back to int. Keep doing this for any new int fields.
  SAVE_VERSION 2 added `daily_gift` ({last_day, streak}) and `ad_log` ({day, count, last_unix}); `reset_progress()` keeps settings, daily_gift and ad_log. SAVE_VERSION 3 added `hobs_found` ({"<room>:<i>": true}, cleared by reset).
- `Audio` (`core/audio.gd`): `Audio.play("<name>")` plays `assets/audio/sfx/<name>.(ogg|wav)`, and `Audio.vibrate()` gives haptics. Both respect `GameState` settings. Every `BaseButton` gets a tap sound automatically through `node_added`. Music: `play_music(track)` / `stop_music()` crossfade and loop, and never restart the same track. The track follows the scene automatically: the hub plays `Audio.hub_track` (default "mansion") and a mini-game plays the track named after its id. `win` and `fanfare` duck the music. `refresh_settings()` applies the music toggle immediately. `set_muffle(0..1)` drives a low-pass on the Music bus (the hub sets it from the room's progress; every new scene clears it). Layered music: if `<track>_layer1.wav` … exist, the track plays as an `AudioStreamSynchronized` (base plus stems), and `set_music_layers(track, n)` fades the first n in. The hub passes the number of restored rooms, so each freed ghost adds an instrument to `mansion`. `solo_music_layers(track, [i...])` brings layers forward alone over a soft base (the finale plays each ghost's layer under their goodbye; `MansionData.music_layers_of(speaker)` maps ghost to layers: room i is layer i+1), and `set_music_layers` restores the mix. Stems must be exactly as long as the base (test_audio checks this). Music and SFX buses are created at runtime. All audio is synthesized placeholder (`tools/make_sfx.py`, `tools/make_music.py`); real files with the same names replace it (see `docs/AUDIO.md`).
- `Ads` (`core/ads.gd`): rewarded ads. Providers: ADMOB when the Poing godot-admob plugin is present on Android, STUB (a fake 3 s ad) in debug builds, NONE otherwise. **Outside core/, never name `Ads` at compile time**: use `get_node_or_null("/root/Ads")`, then `is_rewarded_ready()` and `await show_rewarded(placement)`, which returns a bool (placements in `Ads.PLACEMENTS`). Mini-games go through `minigames/common/ad_booster.gd`. Ads give coins or boosters, never stars, and the daily cap and cooldown are in `Economy`.
- `SceneRouter` (`core/scene_router.gd`) handles scene changes. Its `MINIGAMES` dict is the registry of mini-games. A game counts as "available" only once its scene file exists at the registered path (`res://minigames/<id>/<id>.tscn`). Until then the hub shows it as "coming soon". Its `_ready()` sets the shared theme from `ui/ui_theme.gd` on the root window, so every Control inherits it.

**Mini-game contract.** This contract is shared between the two halves of the team ("the house" and "the games"), so change it only on purpose and in both places:
- The root node of each mini-game scene extends `MiniGame` (`core/minigame.gd`). It overrides `start(level)`, then calls `finish(won, perfect)` exactly once, or `quit()` to leave with no reward.
- `finish()` builds a `MiniGameResult` (`core/minigame_result.gd`) and gets the rewards from `Economy.rewards_for()`. Mini-games never compute rewards themselves.
- Flow: `SceneRouter.start_minigame(id)` creates the game scene and passes in `GameState.get_level(id)`. On `finished`, it calls `GameState.apply_result()` (rewards are applied at once, and the level advances only on a win). It then shows `ResultPopup` over the game, offering "Next level" or "Mansion".

**Economy.** `core/economy.gd` holds every tunable number: starting coins, rewards, booster prices, the ad multiplier/cap/cooldown and the daily gift coins (pure rules in `DailyRewards`, `core/daily_rewards.gd`; popup `DailyRewardPopup`, shown last in the mansion's `_story_on_enter`). Change values there and keep them in sync with GDD §6. Never hard-code them inside games.

**Mansion.** `main.tscn` (the `SceneRouter.HUB_SCENE`) is the mansion view, `mansion/mansion_view.gd`.
- **Data:** `mansion/data/rooms.json` holds the rooms, their tasks, the ghost dialogue and Wisp's `wisp_cheers`. Its `_doc` field documents the schema. Each room has a `size` [W, D] in floor tiles, a `wall_height`, a `map` [col, row] spot on the house map and a `ghost_pos`. A task's `kind` decides how it's drawn:
  - `item` is a box at `at` [x, y, z] with `size` [w, d, h], in tiles
  - `remove` is haunted `clutter` that disappears
  - `wall` and `floor` recolour the room
  - `styles` is 0 for no choice or 3 for a decor slot.

  `test_mansion.gd` checks that every box fits inside its room and that solid boxes don't overlap.
- **Rules:** these live in `MansionData` (`mansion/mansion_data.gd`): prerequisites, room unlocks (a room opens when the previous one is complete) and the progress fraction. `GameState.complete_task()` only spends stars and records the task, so always check `MansionData.is_task_available()` first. `test_mansion.gd` checks that room star totals match GDD §5, so update both together.
- **Drawing:** the view is near-isometric (rules in `docs/ART_STYLE.md`). `Iso` (`mansion/iso.gd`) projects room space (x along the right wall, y along the left wall, z up) to screen pixels, and `Iso.behind()` gives the depth order for boxes; `_draw_order` only orders boxes whose screen outlines overlap (`Iso.hulls_overlap`), which keeps the sort free of cycles. `RoomView` draws one room as a diorama in code, owns the pan/pinch camera (`focus_on`, `reset_camera`) and plays the awaitable `play_restore()` (zoom, item drop, sparkles, Wisp cheer). If `assets/art/rooms/<task_id>_<style+1>.png` or `<room>_shell_haunted/restored.png` exists, it replaces the placeholder automatically. `HouseMap` is the Map popup.
- **Living house:** tapping a restored item or prop emits `item_poked` instead of `task_tapped`. `RoomView` wobbles, rocks or swings it, and the hub plays its sound and shows a "Change look" chip for decor slots. The reactions are pure keyword rules in `DecorReactions` (`mansion/decor_reactions.gd`), which test_mansion checks for every item and prop, so new item ids need a matching word or they fall back to "knock". Each repair also plays `note` at `DecorReactions.restore_pitch()`, a rising pentatonic scale. `RoomPhoto` draws a `RoomView` in photo mode (`photo`, `photo_done`) into an offscreen SubViewport for the before/after photos. `PhotoAlbum.card()` opens with a flash when a room is freed, and `PhotoAlbum.open()` is reached from the Map's Photos button. Nothing is saved: photos are retaken from progress.
- **Props:** each room's `props` in rooms.json are free decor pieces that drop in, staggered, after their `task` is done (`MansionData.props_of_task`, `prop_art`); tapping one opens its task. `art` reuses another file, `mirror` flips it, `styled` follows the task's decor choice. `play_restore` frames the item plus its props. test_mansion checks props like items (fit, overlap, support) and that reused art keeps its proportions. When placing props, check they don't hide key items on screen: a hanging light in the middle of a room is drawn over the room's back corner, so keep that corner clear.
- **Story:** `docs/STORY.md` is the story bible. `mansion_view.gd` runs the story beats with `await`: the intro letter and Wisp, then a room greeting, then the ghost-freed dialogue when the last task is bought, then a fade to the next room. Only the current room's `RoomView` is visible. `_busy` blocks input while a sequence runs. After the last room (Ballroom), `_finale()` first runs `_midnight()`: the stopped Foyer clock strikes twelve (`midnight` in rooms.json; the clock holds at 11:59 until then). It then gathers every ghost, plays the farewells (`finale`), shows the Ballroom photo and `EndingCard`, and sets flag `game_complete`. `_story_on_enter` replays it if the app closed mid-finale. rooms.json also has `intro`, `finale`, `midnight` and `ending`. Room flags: `outdoor` (Garden: sky, hedges, lawn) and `beams` (Attic). Task `tint` colours a placeholder box. Clutter types: cobwebs, critters (drawn as Crumblins), books, dust_sheets, toys, leaves, vines, crates, streamers. test_mansion also rejects floating items: a raised item must touch a wall, sit on another item, or be a hanging light.
- **Mischiefs and Hobs** (`docs/MISCHIEFS.md`): each room's `mischief` in rooms.json ({kind, name, hob, wisp, hobs: 3 [x, y, z] spots}). `MischiefArt` draws all 8 kinds (`KINDS`: height, group, motion, sfx, hob_glow) as placeholders, or `assets/art/mischiefs/<kind>_mischief.png` / `<kind>_hob.png` when present, placed over exactly what the placeholder covers (`ART_BOX`, which `render_sprite_guides.gd` re-measures); it never sets canvas transforms (RoomView's camera owns them). In haunted rooms `RoomView` peeks a group out at `MansionData.peek_spots()` (signals `mischief_seen`, `mischief_tapped`), and the hub has Wisp name them once (flag `mischief_seen_<room>`). `_room_completed` plays `play_transform()` (Mischiefs poof into Hobs). In restored rooms the 3 Hobs are boxes in the depth order (`hob_tapped`); `GameState.find_hob()` pays `MansionData.hob_reward()` (Economy HOB_COINS, plus HOB_ROOM_BONUS for the room's last). `HobBadge` shows found Hobs on map cards and album prints, and `RoomView.hob_parade` lines them up during the finale. Hob sizes live in MansionData (not RoomView) so test_mansion can check the spots: on the floor or a box, overlapping nothing solid. Check new spots by eye too: a Hob behind an item is invisible.
- **Characters:** `CharacterArt` (dialogue portraits) uses `assets/art/characters/<id>_<expression>.png` when present; `GhostArt.draw(..., who, state)` (room ghost, finale ring, ending card) uses `<id>_full_<state>.png` (haunted/freed/gold, Wisp always freed), sized by `CharacterArt.HEIGHT`. Without art both draw placeholders; `GhostArt.ACCESSORY` (keyed by speaker name) needs an entry for new ghosts. `DialoguePopup.play(parent, lines, docked)` keeps the scene visible above the box.

**UI pattern.** Popups are built in code on `ModalPanel` (`ui/modal_panel.gd`): `ModalPanel.open(parent, title)` adds widgets to `.content`, and the caller can `await m.closed`. `TaskPanel`, `DecorPicker`, `GameHub`, `ResultPopup` and `DialoguePopup` are static builders on top of it. There are no `.tscn` files apart from scene roots. Popups pop in and fade out (`close()` emits `closed` at once). `ModalPanel.primary()` makes the screen's main action gold (theme variation `PrimaryButton`). `CurrencyChip` (stars/coins: counts and pops on change), `ProgressStrip` (the hub's room bar) and `IconArt` (star, coin, one picture per game; `assets/art/ui/<name>.png` replaces any) are the shared HUD pieces. `SceneRouter` fades every scene change through dark (taps blocked, double taps ignored, so `start_minigame()` takes effect ~0.2 s later) and squishes every button on press.

**Shared mini-game helpers** (`minigames/common/`): `LevelBrewer` generates levels on a WorkerThreadPool thread with a cache, and pre-brews the next level. Work Callables must be pure, with no nodes or autoloads. Run each job as a bound method on a Job object, never a lambda: in Godot 4.4 a lambda task still pending at quit crashes on exit. `AdBooster` wraps the dynamic Ads access. The look is shared too: `GameBackdrop.make("lab"|"seance"|"garden")` draws each game's scene in code (a painted `assets/art/minigames/<kind>_bg.png` replaces it). The candles and the Séance table are separate pieces drawn over the scene at the board (`candles()`, static `candle()` / `table()`, painted `candle.png` / `seance_table.png`), so a painted backdrop must not contain them; flames, dust, fireflies and the vignette stay on top, `GameBackdrop.glow()` is the soft radial light used everywhere, `SparkleBurst` is the win burst/shower overlay, and `InfoPanel.style()` backs the info column. `ZoomPanArea` gives Cursed Vines pinch, wheel and pan. Cursed Vines silhouettes follow the next buyable mansion task (`VineMasks.pick` / `mask_for_task`, a keyword matcher) and fall back to the `ORDER` cycle. In `-s` scripts, root's children aren't in the tree during `_initialize()`: await `process_frame` first.

**Mini-game layout.** Potion Sort (`minigames/potion_sort/`) is the pattern to follow. Its rules are pure `RefCounted` classes with no nodes (`PotionBoard`, `PotionSolver`, `PotionGenerator`), so they can be tested headless. The scene script (`potion_sort.gd`, which extends `MiniGame`) handles only input, layout and boosters. Levels are seeded by level number (`level * 1000 + attempt`) and re-rolled until the solver proves them solvable. Changing the generator or the colour curve changes every player's levels. **Haunted levels** (every 10th, `Economy.is_haunted`; `MiniGame.haunted` is set in `start()`, `MiniGameResult.haunted` doubles the coins in `rewards_for`) add one obstacle on top of the normal level with its own seed (`PotionBlots`, `SeanceHoles`, `VineKnots`) that never changes which moves are legal, so the proofs and golden hashes stand; `HauntedCard` (common/) introduces them once per level. Across all games, "perfect" means no booster was used (free Potion Sort undos included) and no mistake was made (Séance: a wrong ghost; Cursed Vines: a lost life).

**Level sources differ per game.**
- **Potion Sort and Cursed Vines** generate levels at runtime, seeded by level number. A solver or greedy-removal check proves each one solvable.
- **Séance** needs a uniqueness check that is too slow for phones, so its puzzles are generated offline by `tools/gen_seance_levels.gd` into `minigames/seance/data/levels.json`. These are pools per grid size, and `SeanceLevels` reuses them under the 8 square symmetries once a pool runs out.

Size and difficulty curves (GDD §7) live in each game's generator or levels class.

**Current state.** All gameplay is built with placeholder art and audio made in code:
- Three mini-games: Potion Sort, Séance, Cursed Vines (with "or ad" boosters, pinch-zoom, task-linked silhouettes, and generation checked up to level 400)
- All 8 rooms (282★, 118 tasks) with the full story, the finale and the ending; the mansion-shaped house map
- The Mischiefs (peeks, transformation, 24 Hobs to find, badges, finale parade) and haunted levels (every 10th level: Inkmite blots, a Mothkin hole, Thistlewick knots, double coins), with placeholder looks
- SFX, music, haptics and settings
- M5 groundwork: the Ads system (stub plus an untested AdMob adapter), ×2 coins, the daily gift, Android and Windows export presets (`export_presets.cfg`; credentials only in `.godot/export_credentials.cfg`), and a placeholder icon and splash. The guide is `docs/ANDROID_BUILD.md`; the privacy policy and store listing drafts are in `docs/`.

Not built yet:
- Real art for the Attic, Ballroom and cast (Foyer, Kitchen, Library, Music Room, Nursery and Garden are painted; `docs/ART_STYLE.md`, `docs/CHARACTERS.md`, `docs/prompts/descriptions/` hold what every file shows; `make_flow_task.py` turns them into 4 Flow parts, plus part 5 for the cast from `docs/prompts/characters.md`), the Mischiefs (part 6, `docs/prompts/mischiefs.md`), the mini-game backdrops, icons and pieces (part 7, `docs/prompts/minigame_art.md`; file names in `docs/ART_STYLE.md`), and real audio (`docs/AUDIO.md`)
- Testing AdMob on a device, UMP consent, real ad ids and package name, a hosted privacy policy
- The lore and collectibles (`docs/LORE.md`, `mansion/data/lore.json`), and the ideas in `docs/CONTENT_PLAN.md`

Offline tools live in `game/tools/`, not a top-level `tools/` as the GDD sketches, because they need the game's classes. The export presets exclude `tools/*` and `tests/*`.

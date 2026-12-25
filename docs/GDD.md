# world-scape — Game Design Document

> Working title. Living document: edit it freely.
> Items marked **[DECIDE]** are defaults chosen to keep moving. Change them whenever you want.

---

## 1. One-line pitch

Restore a sad, abandoned, haunted mansion into a beautiful home, one room at a time, by solving cozy puzzles. As each room comes back to life, the ghost trapped there finds peace.

## 2. Target

| | |
|---|---|
| Platforms | Android first → PC (itch.io / Steam) → iOS later |
| Orientation | **Landscape**, designed at 1920×1080 |
| Audience | Casual / cozy puzzle players, all ages (aim for a 3+ / Everyone rating) |
| Session length | 2–10 minutes |
| Engine | Godot 4 (GDScript), Compatibility renderer |
| Business model | Free to play: rewarded ads + coin packs (in-app purchases come later) |

## 3. Core loop

```
 ┌─► Play a mini-game level ──► Win: earn ★ stars + 🪙 coins
 │                                         │
 │                                         ▼
 │        Spend ★ on restoration tasks in the current room
 │        (pick a decor style; premium styles cost 🪙)
 │                                         │
 │                                         ▼
 │        Room transforms: dark & haunted → warm & beautiful
 │        Ghost of that room is freed, tells part of the story
 │                                         │
 └──────────── Next room unlocks ◄─────────┘
```

**Design rule:** the room changing in front of the player is the reward, so spend most of the polish time on the transform animation.

## 4. Story & characters

The full arc (who everyone is, the clue each room gives, the reveal, the ending and ideas for later chapters) is in **`docs/STORY.md`**. The lines themselves live in `game/mansion/data/rooms.json`.

### Premise [DECIDE]
You receive a letter signed only "P.": a relative you never met has left you **an old mansion** that has been sealed for 50 years. When you arrive, it's rotting, overgrown and haunted. The ghosts aren't evil. They're the people who once lived and worked there, stuck because the house they loved fell apart. Restore their rooms and they can finally rest. Room by room, you also learn **why the house was sealed** (the mystery is solved in the Attic, and the Ballroom is the finale).

**The answer (spoiler) [DECIDE]:** the family had to move away. On their last night, at the Midsummer Ball, the Lady wished the house would *sleep until the family came home*. The house listened: the cursed vines grew and the doors sealed. Her daughter Pip grew old far away and wrote the letter that brought you, family, to wake it up. In the Ballroom the Musician finally plays the final song, every ghost says goodbye, and Wisp stays with you.

### Characters [DECIDE: names and designs are placeholders]
| Character | Role | Room |
|---|---|---|
| **Wisp** | A small ghost cat (Pip's kitten). Your guide, comments on everything, stays after the ending | Everywhere |
| **The Doorkeeper** | Stern old ghost who guarded the entrance | Grand Foyer |
| **The Cook** | Cheerful ghost, misses feeding everyone | Kitchen |
| **The Scholar** | Absent-minded ghost, lost among books | Library |
| **The Musician** | Elegant, melancholic ghost; never got to play the final song | Music Room |
| **The Child (Pip)** | Playful ghost who hides things; secretly wrote you the letter | Nursery |
| **The Gardener** | Grumpy ghost, hates the cursed vines | Garden |
| **The Lady of the House** | Final ghost; holds the mystery | Attic → Ballroom finale |

Until real art exists, each ghost wears one code-drawn accessory so they can be told apart (cap, chef's hat, glasses, bow tie, hair bow, straw hat, tiara): see `game/ui/ghost_art.gd`.

Tone: **cozy-spooky** (cute, not scary). Ghosts are soft, round and expressive. No gore, nothing frightening.

## 5. The mansion

Shown as **one focused room at a time**, in an angled 2D (near-isometric) view: a diorama with two back walls and a floor, like a cutaway model. The player can drag to pan and pinch to zoom. Rooms differ a little in size and wall height (the Attic is low with rafters, the Ballroom is a big 12×12 hall). The **Garden is outdoors** (`"outdoor": true`): an evening sky behind two hedges and a lawn, where the wall task trims the hedges and the floor task mows the lawn.

When a task is bought, the camera zooms onto that spot, the item drops into place with dust and sparkles, and **Wisp** floats over and cheers. When the last task in a room is done, a fanfare plays, the ghost is freed and tells the next clue, the house map gains a new room, and the camera travels to it.

Camera and art rules for this view are in `docs/ART_STYLE.md`.

### The house map
The Map button opens a **cross-section of the whole mansion**, drawn in code as a placeholder: a roof with a chimney, the **Attic** under the roof, an **upper floor** (Library, Music Room, Nursery), a **ground floor** (Ballroom, Grand Foyer with the front steps, Kitchen) and the **Garden** outside in the yard behind a picket fence. Each room is a card at its `map` [col, row] in rooms.json. Restored rooms glow warm, locked rooms are fogged, the current room is outlined, and tapping an open room travels there. The house itself warms up (walls, roof, a moon turning into a sun, smoke from the chimney at 100%) as more rooms are restored. A dashed **"future wing"** on the left hints at Phase 3 rooms.

The **unlock order stays linear** (the table below) even though the map is spatial: a room opens when the one before it is complete.

### Room order
All 8 rooms are built (placeholder art). Star totals are checked by `game/tests/test_mansion.gd`; update both together.

| # | Room | Stars to complete | Tasks | Ghost | Map spot |
|---|---|---|---|---|---|
| 1 | Grand Foyer | 18 | 12 | The Doorkeeper | ground floor, middle |
| 2 | Kitchen | 24 | 13 | The Cook | ground floor, right |
| 3 | Library | 30 | 14 | The Scholar | upper floor, left |
| 4 | Music Room | 34 | 15 | The Musician | upper floor, middle |
| 5 | Nursery | 38 | 15 | The Child | upper floor, right |
| 6 | Garden | 42 | 16 | The Gardener | outside, right |
| 7 | Attic (mystery) | 46 | 16 | The Lady of the House | under the roof |
| 8 | Ballroom (finale) | 50 | 17 | The Lady of the House | ground floor, left |
| | **Whole mansion** | **282** | **118** | | |

At 1 ★ per win that's about 282 winning levels for the whole story. At the §6 pacing goal (1 room per 1–2 days) that's 8–16 days, but the later rooms need up to 50 wins each, so expect closer to 2–3 weeks of casual play **[DECIDE]**: tune with room sizes or the per-win ★ reward.

### Tasks
- Each room has 12–17 **tasks**. A task costs 1–3 ★ and has prerequisites (e.g. "Clear cobwebs" before "Paint walls"). The Ballroom needs 17 tasks because 50 ★ can't be reached with 16 tasks at 3 ★ max.
- Every room starts with **haunted clutter** to remove (cobwebs, Crumblins, books, dust sheets, toys, cursed vines and dead leaves, crates, old party streamers), and usually has one wall and one floor task.
- Some tasks are **decor slots** (3–5 per room): when completed, the player picks one of **3 styles**. Style 1 is free; styles 2–3 are free during the MVP, and later could cost 🪙 or be unlocked by events **[DECIDE]**.
- The player can change a decor choice later for free.
- Task data lives in `game/mansion/data/rooms.json`. Items without decor styles can set a placeholder `tint` colour; raised items must touch a wall, sit on another item, or be a hanging light (the test checks this).

### The ending
When the Ballroom's last task is bought, after the Lady's dialogue, every ghost gathers in the ballroom to dance, says goodbye, and floats away; then an ending card thanks the player (details in `docs/STORY.md`). The `game_complete` flag is set. Afterwards everything keeps working: all rooms can be visited and redecorated, mini-games still pay ★ and 🪙, and the HUD, task list and map say new rooms are coming in a future update **[DECIDE: what stars are for after the ending]**.

### Room 1 — Grand Foyer (example)
| Task | ★ | Requires | Decor slot? |
|---|---|---|---|
| Clear the cobwebs | 1 | — | |
| Sweep the floor | 1 | Clear the cobwebs | |
| Fix the front door | 2 | — | ✔ (3 door styles) |
| Repair the staircase | 2 | Sweep the floor | |
| Patch the windows | 1 | Clear the cobwebs | |
| New wallpaper | 2 | Patch the windows | ✔ |
| Lay a rug | 1 | Sweep the floor | ✔ |
| Restore the grandfather clock | 2 | Repair the staircase | |
| Hang a chandelier | 2 | New wallpaper | ✔ |
| Light the fireplace | 1 | Sweep the floor | |
| Hang the family portrait | 2 | New wallpaper | |
| Place a plant | 1 | Lay a rug | ✔ |
| **Total** | **18** | | |

## 6. Economy

### Currencies
| | ★ Stars | 🪙 Coins |
|---|---|---|
| Earned from | Winning mini-game levels (plus 1 ★ a new player starts with) | Winning levels, bonuses, chests, ads, purchases (later) |
| Spent on | Restoration tasks (required progress) | Boosters, premium decor styles, continues |
| Can be bought? | **No** (keeps progress fair) | Yes (later) |

### Numbers (starting values, to tune in playtests)
| Thing | Value |
|---|---|
| Starting coins | 500 |
| Starting stars | 1 (so the very first thing a player does is a repair; docs/PLAY_FLOW.md) |
| Win any level | 1 ★ + 20 🪙 |
| "Perfect" bonus (no boosters / no mistakes) | +10 🪙 |
| Perfect streak **[DECIDE]** (perfect wins in a row, all games together) | The 2nd in a row +5 🪙 more, the 3rd +10 … up to +25. A win that isn't perfect, or a loss, starts it again; quitting a level doesn't count |
| Room chests **[DECIDE]** (each room, by its stars) | 50%: 100 🪙. 100%: 200 🪙 + the freed ghost's keepsake (lore.json) |
| Watch ad after a win | Double that level's coins (once per result; stars never doubled) |
| Room 1 | ≈18 levels to finish |
| Haunted level (every 10th level of each game, §7) | Coins ×2 (40 🪙, or 60 🪙 if perfect); stars stay 1 ★. The ad's ×2 doubles that again |
| Hob found in a restored room (docs/MISCHIEFS.md) | 10 🪙 each, once; the room's 3rd adds +50 🪙 (640 🪙 over the game, never stars) |

Pacing goal: about **1 room per 1–2 days** of casual play.

All of these numbers live in `game/core/economy.gd`. Change them there.

### Daily gift
Retention bonus, shown when the mansion opens. Pure rules in `core/daily_rewards.gd` (tested by `tests/test_daily.gd`); popup in `ui/daily_reward_popup.gd`.

| Day | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|
| 🪙 coins **[DECIDE]** | 50 | 75 | 100 | 125 | 150 | 200 | 300 |

- **Coins only.** Stars are never given away (they come only from winning levels; the one exception is a new player's first star).
- One claim per **local calendar day** (a new gift at midnight, not 24 h after the last one).
- After day 7 the row starts again at day 1 (1,000 🪙 per full week).
- **Missing a day pauses the calendar** **[DECIDE]**: the next claim continues where you left off. That's kinder for a cozy game; set `DAILY_STREAK_RESETS = true` to restart at day 1 instead (the classic "streak" pressure).
- Clock changes: moving back a day (timezone travel) waits for the next new day; a big jump back (the clock had been set ahead and was corrected) lets you claim again instead of locking you out. Moving the clock forward can't be stopped offline; it's only coins, so we accept it.

### Rewarded ads
Optional, player-initiated videos only: **no interstitials, no banners** **[DECIDE]**. Ads give coins or one booster, never stars.

| Placement | Reward |
|---|---|
| `double_coins` | ×2 coins on the result popup after a win |
| `potion_extra_bottle` | +1 empty bottle (Potion Sort) |
| `seance_hint` / `seance_autox` | Hint / Auto-X (Séance) |
| `vines_hint` / `vines_continue` | Hint / +1 life (Cursed Vines) |

- **Daily cap: 20 rewarded ads per local day** across all placements **[DECIDE]**; no cooldown between ads (`AD_COOLDOWN_SEC = 0`) **[DECIDE]**. Past the cap, ad buttons hide. The count is saved, so restarting the game or resetting progress doesn't clear it.
- Using an ad-paid booster still counts as a booster, so the level is no longer "perfect".
- When no ad is ready (no network, no ad SDK, cap reached) the ad buttons are hidden; the coin price stays available.
- Debug builds without the AdMob plugin show a fake 3-second ad, so testers can try the flow. Release builds without the plugin show no ad buttons at all.

### Boosters
| Game | Booster | Free | Cost after |
|---|---|---|---|
| Potion Sort | Undo | 5 per level | 50 🪙 for +5 |
| Potion Sort | +1 empty bottle | — | 150 🪙 or ad |
| Séance | Hint (reveal one ghost) | — | 100 🪙 or ad |
| Séance | Auto-X (mark obvious cells) | — | 80 🪙 or ad |
| Cursed Vines | Hint (highlight a free vine) | — | 100 🪙 or ad |
| Cursed Vines | Continue (+1 life) | — | 120 🪙 or ad |

**[DECIDE]** No energy or lives timer for now: players can play as much as they like. Revisit only if needed for retention or monetization.

## 7. Mini-games

All mini-games share one contract (see `game/core/minigame.gd`):

```
start(level: int)  ──►  player plays  ──►  finished(MiniGameResult{won, perfect, haunted, stars, coins})
```

Each game keeps its **own level counter**. The player picks any game from the hub, since they all pay the same ★.

**Long game.** The mansion needs about 280 wins in total, so a player who mixes all three games reaches roughly level 90–100 in each, and one who plays a single game reaches about level 280. Every curve below is checked by the tests up to level 400 (no crash, always solvable or unique, bounded generation time).

**Shared helpers** (`game/minigames/common/`):
- `LevelBrewer` generates levels on a worker thread so the screen never stalls, shows a short "Brewing…" / "Growing vines…" note if it takes a moment, and **pre-brews the next level** while the current one is played. Generation is unchanged, so players get exactly the same levels.
- `HauntedCard` opens each **haunted level** (every 10th level, `Economy.is_haunted`, design in docs/MISCHIEFS.md): the Mischief behind the level's obstacle, one line on what it does, and the double coins, once per level (a retry skips it). Each obstacle is laid **on top of the normal level**, chosen by its own seed, and never changes which moves are legal, so the level's solvability or uniqueness proof still holds and the golden fingerprints are unchanged. The level label says "Haunted".
- `AdBooster` adds the "or watch an ad" option from §6. The ad button appears only when the `Ads` autoload exists and has an ad ready (re-checked every second). A booster from an ad **still breaks "perfect"**. Double taps are ignored while an ad shows, and nothing is granted if the player left the screen meanwhile. Placements: `potion_extra_bottle`, `seance_hint`, `seance_autox`, `vines_hint`, `vines_continue`. A granted reward plays the `reward` sound.

### 7.1 Potion Sort (water-sort genre) — *build first*
- **Theme:** glowing potions and ectoplasm in old bottles in the mansion laboratory.
- **Rules:** bottles hold 4 layers. Tap a bottle, then tap a target. You can pour only if the target is empty or its top colour matches and it has space. All matching top layers pour together, as far as there's room.
- **Win:** every bottle is empty or full of one colour. **No fail state, no timer.**
- **Perfect:** no boosters used (any undo, even a free one, and the extra bottle, whether paid with coins or an ad).
- **Boosters:** 5 free undos, then 50 🪙 for +5; +1 empty bottle for 150 🪙 **or an ad**.
- **Difficulty:** levels 1–5: 2–3 colours; 6–20: 4–6; 21–50: 7–9; 51+: 10–12, reaching **12 colours (the palette size) at level 101** and staying there. Normally 2 empty bottles.
- **Generation:** seeded random shuffle (seed = level × 1000 + attempt, so the same level for everyone) + a depth-first solver with a 60 000-state budget that rejects unsolvable shuffles and shuffles where a bottle starts sorted.
- **Speed (phones):** the solver packs each bottle into one integer and visits states in exactly the original order, so it accepts the same shuffles: levels 1–400 are byte-identical to before. It is about 5× faster (worst level 1–400 on PC: 414 ms before, 82 ms now; phones are maybe 3–5× slower, which the background brewing hides). `test_potion_sort` keeps a fingerprint of levels 1–150 and the original solver as a reference, so any change to players' levels fails loudly.
- **Late game [DECIDE]:** from level 101 every level has 12 colours and 2 empty bottles. That is the genre's usual hard mode, so nothing changes yet. Ideas if it feels samey after level ~150: an occasional "one empty bottle" level, "mystery" layers hidden until uncovered, or taller 5-layer bottles. Each of these changes levels and needs its own solver check.
- **Haunted (Inkmite blots):** a few layers (2 at level 10, up to 6 from level 70 **[DECIDE]**; at most one per bottle, never a top layer) are hidden under ink with a pair of mint eyes. A blot washes off when it becomes the top layer, is poured away with a run of its colour, or its bottle completes. Restart brings the blots back. Rules unchanged (`PotionBlots`).
- **Feel:** bottle lifts when selected, tilt-and-pour animation, cork and glow when complete, a wisp floats out.
- **Layout:** 1–2 wide rows of bottles; boosters on the side.

### 7.2 Séance (Queens / Star Battle genre)
- **Theme:** the grid is a floor plan, the coloured regions are rooms, and you place **one ghost per room**.
- **Rules:** N×N grid, N regions. Exactly one ghost per row, per column and per region. Ghosts can't touch, not even diagonally. One unique solution.
- **Controls:** tap once = X mark, tap twice = ghost, tap again = clear. **Drag** to mark many X's.
- **No lives.** Conflicts are shown in red.
- **Perfect:** no hints and no wrong ghosts placed (coin or ad boosters both count).
- **Boosters:** Hint (place one correct, locked ghost) for 100 🪙 **or an ad**; Auto-X (mark every cell the placed ghosts rule out) for 80 🪙 **or an ad**. The ad version of Auto-X isn't offered until a ghost is placed, so an ad is never wasted.
- **Difficulty:** levels 1–2: 4×4; 3–5: 5×5; 6–30: 6×6; 31–60: 7×7; 61–120: 8×8; 121+: 9×9.
- **Generation (offline tool):** place a valid solution → grow regions from each ghost → solver checks there's a **unique** solution → else repair and retry. 312 puzzles are shipped (12/30/50/60/80/80 for sizes 4–9). Once a pool runs out it is reused under the 8 square symmetries, so the 9×9 band covers levels 121–760 before anything repeats exactly. Tests check that levels 1–400 are all different and all unique.
- **Late game [DECIDE]:** 9×9 from level 121 onwards. A 10×10 band (e.g. from level 201) could be added **without changing any existing level below it**. `gen_seance_levels.gd` uses one RNG stream in size order, so appending `10: N` to `COUNTS` leaves the 4–9 pools byte-identical. It also needs a 10th region colour and pattern in `SeanceGridView`. Not done yet.
- **Haunted (Mothkin hole):** one cell is a nibbled hole that can't hold a ghost or an X (taps flutter). It is never a solution cell, so the puzzle keeps its one solution, and it sits in the biggest room, where one cell less gives away the least (`SeanceHoles`). Honest note: it's a twist, not extra difficulty (a hole works like a free X).
- **Accessibility:** every region has a pattern as well as a colour.
- **Later:** Daily Séance (same puzzle for everyone, streak rewards).

### 7.3 Cursed Vines (arrow-escape genre)
- **Theme:** cursed vines overgrow the mansion. Pull them out to reveal the object underneath. **The silhouette is one of your next restorations** (chandelier, clock, piano, rocking horse…). The screen says "Freeing: <task name>" and the win says "You freed the <item>!".
- **Choosing the silhouette:** take the player's current room and list the unfinished tasks there, putting the ones they can buy right now first. Keep the tasks whose id/name matches a silhouette keyword (`VineMasks.KEYWORDS`, e.g. "candelabra", "rocking horse", "fountain"; the room word at the start of the id is ignored). Matching tasks **take turns by level number**, so back-to-back levels show different upcoming items. With no match (e.g. "Sweep the floor") or a finished mansion, levels fall back to the old key → chandelier → clock → door → teapot → plant cycle. 38 silhouettes ship (placeholders, 16×16): the original 6 plus piano, harp, violin, music note, gramophone, teddy bear, rocking horse, toy blocks, cradle, bed, tree, flower, fountain, watering can, candle, candelabra, lamp, book, cake, crown, mirror, chest, telescope, star, globe, chair, table, window, portrait frame, fireplace, masquerade mask and ladder.
- **Same level, different picture:** the vine layout is still seeded by level number, but the mask now depends on the player's progress. Two players on the same level may get different boards. **[DECIDE]** This is fine for a single-player game. A future "daily vines" would use a fixed mask.
- **Rules:** each vine is a bent path with a tip. Tap it: if every cell ahead of the tip up to the edge is clear, it slides out; otherwise it snaps back and you **lose 1 of 3 lives**.
- **Win:** all vines cleared. **Lose:** 0 lives → give up, or continue (+1 life) for 120 🪙 **or an ad**.
- **Perfect:** no lives lost and no boosters (coin or ad).
- **Hint:** highlights a free vine for 100 🪙 **or an ad**. It can't be bought again while a hinted vine is still waiting. When zoomed in, the view slides to it.
- **Difficulty:** grid 8×8 (levels 1–5), 10×10 (6–20), 12×12 (21–50), 14×14 (51–100), **16×16 from level 101 [DECIDE]** (late-game variety; this changed levels 101+). Max vine length is 3 / 4 / 6.
- **Generation:** silhouette mask (16×16 pixel image) → fill with random vine paths → check solvability by removing any free vine until stuck (removal never blocks anything, so this check is exact; it's computed in one pass with a dependency count, which gives the same answer a little faster. Worst level 1–400 is about 115 ms on PC, generated in the background) → if stuck, flip a stuck vine and recheck. Tests: every mask × every grid size is solvable; levels 1–100 and 101–130 are fingerprinted.
- **Haunted (Thistlewick knots):** a few vines (2–5 **[DECIDE]**, long ones first) carry a fluffy knot. The first pull on a free knotted vine only loosens it (a puff of thistledown, no life lost); the second pulls it out. A blocked knotted vine bumps and costs a life as usual (`VineKnots`). Honest note: knots add taps, not thinking.
- **Feel / UX:** **pinch-zoom and pan** (two fingers on phones; mouse wheel + drag on desktop; trackpad gestures). Max zoom grows a cell to about 130 px. A tap is a press that moves less than 18 px. The board can't be dragged out of view, and a "Fit board" button appears while zoomed. The grid overlay is still optional/unbuilt.

## 8. Screens

The order of the screens, and what points the player at the next step (the hub's glowing Tasks/Play, the guided first loop, stars flying home, level-1 hints), is in `docs/PLAY_FLOW.md`.

1. **Splash / loading**
2. **Mansion view** (the main screen): rooms, task list button, ★ and 🪙 counters, "Play" button
3. **Task list panel**: tasks in the current room, cost, "Do it" button
4. **Decor picker**: 3 style thumbnails, preview them on the room
5. **Game hub**: 3 doors / cards, each showing its next level
6. **Mini-game screen** + pause menu
7. **Result popup**: win/lose, rewards, "×2 with ad", Next / Back to mansion (Mansion is the main button when a repair is affordable)
8. **Dialogue popup**: ghost portrait + text
9. **Settings**: sound, music, vibration, language, privacy

## 9. Art direction (summary)

See `docs/ART_STYLE.md`. Key points: 2D painted, cozy-spooky, one fixed near-isometric camera; every room needs a **haunted** and a **restored** shell; furniture is drawn as **separate images** so it can be swapped.

## 10. Tech architecture

```
game/
├── core/         GameState (save, currencies, progress), SceneRouter, MiniGame base, Economy constants
├── mansion/      room view, tasks, decor  + data/rooms.json
├── minigames/    potion_sort/, seance/, cursed_vines/  (each extends MiniGame)
├── ui/           shared widgets, popups, main menu
└── assets/       art/, audio/, fonts/
tools/            offline level generators
```

- **Save:** local JSON in `user://save.json`, with a version number for future migrations. Cloud save comes with the backend (Phase 3).
- **Before real-money purchases:** add a backend (Firebase / Supabase / Nakama) for purchase validation and server-side currency, so people can't edit the save file to cheat.

## 11. Roadmap

| Milestone | Content | Weeks (rough) | Status |
|---|---|---|---|
| **M0 Setup** | Godot installed, repo skeleton, GDD, style guide | 1 | ✅ done |
| **M1 Potion Sort** | Playable with placeholder art, generator + solver | 2–3 | ✅ done |
| **M2 The loop** ⭐ | Mansion view + Grand Foyer tasks + save, linked to Potion Sort | 3–5 | ✅ done |
| **M3 More games** | Séance + Cursed Vines | 5–8 | ✅ done |
| **M4 Content & feel** | Kitchen + Library, ghost dialogue, sound, animations, real art | 8–12 | 🟡 in progress: Kitchen + Library (placeholder content), dialogue, SFX, haptics, settings, near-isometric rooms + house map, restore animation are done; music, more rooms and **real art** are still to do |
| **M5 Launch prep** | Android build, rewarded ads, privacy policy, Play closed test (**≥12 testers × 14 days** for new personal accounts) | 12+ | 🟡 groundwork done: Android + Windows export presets, placeholder icon/splash, `Ads` autoload (AdMob adapter + dev stub), ×2 coins, daily gift, build guide, privacy-policy and store-listing drafts. Still to do: upgrade Godot (Google Play needs API 36, which 4.4 can't build), install the AdMob plugin and test on a device, publish the consent message in AdMob (the game side is built), real ad ids + package name, hosted privacy policy, Play account and closed test |
| **Phase 3** | More rooms, backend + cloud save, coin packs, events, PC release | after launch | — |

Launch docs: `docs/ANDROID_BUILD.md` (step-by-step build + Play Console), `docs/PRIVACY_POLICY.md` (draft + the Families-policy decision), `docs/STORE_LISTING.md`.

## 12. Work split [DECIDE]

| Person A, "the house" | Person B, "the games" |
|---|---|
| GameState / save | Potion Sort |
| Mansion view, camera | Séance + generator |
| Tasks, decor picker | Cursed Vines + generator |
| Dialogue, result popup | Boosters |

**Shared:** art prompts and style, playtesting, economy tuning.
**Contract between you:** `MiniGame` + `MiniGameResult` in `game/core/`. Change them only together.

## 13. Open questions
- [ ] Final game name
- [ ] Final character names and designs
- [ ] Premium decor: coins or event-only?
- [ ] Add an energy system or not?
- [x] Which ad network? → **AdMob** via the Poing Studios Godot plugin (code in `core/ads.gd`; swap the adapter if we pick another network)
- [ ] Languages at launch (English + Hindi?)
- [ ] **Target audience (big one):** 13+ vs mixed vs children (Google Play Families policy). Recommendation: 13+ at launch. See `docs/PRIVACY_POLICY.md`.
- [ ] **Package name** (permanent once published): replace `com.example.worldscape`.
- [ ] Personal or organisation Play developer account? (Personal accounts need the 12-tester × 14-day closed test.)
- [ ] Daily gift amounts, and whether a missed day pauses (current) or resets the calendar.
- [ ] Rewarded-ad daily cap (20) and cooldown (none): right numbers?
- [ ] Do we ever want interstitial ads? (Current plan: no, rewarded only; better for a cozy game.)
- [ ] Upgrade Godot before launch if Play's target-API requirement moves past what 4.4.1's Android template supports?
- [ ] Final app icon and splash art (placeholders now: Wisp on deep purple).
- [ ] Privacy policy hosting (GitHub Pages / Google Sites) and contact email.

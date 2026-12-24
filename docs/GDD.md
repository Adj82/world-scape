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

### Premise [DECIDE]
You receive a letter: a relative you never met has left you **an old mansion** that has been sealed for 50 years. When you arrive, it's rotting, overgrown and haunted. The ghosts aren't evil. They're the people who once lived and worked there, stuck because the house they loved fell apart. Restore their rooms and they can finally rest. Room by room, you also learn **why the house was sealed** (the mystery is solved in the Attic, the final room).

### Characters [DECIDE: names and designs are placeholders]
| Character | Role | Room |
|---|---|---|
| **Wisp** | A small ghost cat. Your guide, gives tasks, comments on everything | Everywhere |
| **The Doorkeeper** | Stern old ghost who guarded the entrance | Grand Foyer |
| **The Cook** | Cheerful ghost, misses feeding everyone | Kitchen |
| **The Scholar** | Absent-minded ghost, lost among books | Library |
| **The Musician** | Elegant, melancholic ghost | Music Room |
| **The Child** | Playful ghost who hides things | Nursery |
| **The Gardener** | Grumpy ghost, hates the cursed vines | Garden |
| **The Lady of the House** | Final ghost; holds the mystery | Attic → Ballroom finale |

Tone: **cozy-spooky** (cute, not scary). Ghosts are soft, round and expressive. No gore, nothing frightening.

## 5. The mansion

Shown as **one focused room at a time**, in an angled 2D (near-isometric) view: a diorama with two back walls and a floor, like a cutaway model. The player can drag to pan and pinch to zoom. A **house map** (the Map button) shows every room as a card laid out like the floor plan: restored rooms glow warm, locked rooms are fogged, and tapping an open room travels there.

When a task is bought, the camera zooms onto that spot, the item drops into place with dust and sparkles, and **Wisp** floats over and cheers. When the last task in a room is done, the ghost is freed, the house map gains a new room, and the camera travels to it.

Camera and art rules for this view are in `docs/ART_STYLE.md`.

### Room order
| # | Room | Stars to complete (approx.) | Phase |
|---|---|---|---|
| 1 | Grand Foyer | 18 | MVP |
| 2 | Kitchen | 24 | MVP |
| 3 | Library | 30 | Phase 2 |
| 4 | Music Room | 34 | Phase 2 |
| 5 | Nursery | 38 | Phase 2 |
| 6 | Garden | 42 | Phase 3 |
| 7 | Attic (mystery) | 46 | Phase 3 |
| 8 | Ballroom (finale) | 50 | Phase 3 |

### Tasks
- Each room has 10–15 **tasks**. A task costs 1–3 ★ and has prerequisites (e.g. "Clear cobwebs" before "Paint walls").
- Some tasks are **decor slots**: when completed, the player picks one of **3 styles**. Style 1 is free; styles 2–3 are free during the MVP, and later could cost 🪙 or be unlocked by events **[DECIDE]**.
- The player can change a decor choice later for free.
- Task data lives in `game/mansion/data/rooms.json`.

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
| Earned from | Winning mini-game levels only | Winning levels, bonuses, ads, purchases (later) |
| Spent on | Restoration tasks (required progress) | Boosters, premium decor styles, continues |
| Can be bought? | **No** (keeps progress fair) | Yes (later) |

### Numbers (starting values, to tune in playtests)
| Thing | Value |
|---|---|
| Starting coins | 500 |
| Win any level | 1 ★ + 20 🪙 |
| "Perfect" bonus (no boosters / no mistakes) | +10 🪙 |
| Watch ad after a win | Double that level's coins (once per result; stars never doubled) |
| Room 1 | ≈18 levels to finish |

Pacing goal: about **1 room per 1–2 days** of casual play.

All of these numbers live in `game/core/economy.gd`. Change them there.

### Daily gift
Retention bonus, shown when the mansion opens. Pure rules in `core/daily_rewards.gd` (tested by `tests/test_daily.gd`); popup in `ui/daily_reward_popup.gd`.

| Day | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
|---|---|---|---|---|---|---|---|
| 🪙 coins **[DECIDE]** | 50 | 75 | 100 | 125 | 150 | 200 | 300 |

- **Coins only.** Stars are never given away (they come only from winning levels).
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
start(level: int)  ──►  player plays  ──►  finished(MiniGameResult{won, perfect, stars, coins})
```

Each game keeps its **own level counter**. The player picks any game from the hub, since they all pay the same ★.

### 7.1 Potion Sort (water-sort genre) — *build first*
- **Theme:** glowing potions and ectoplasm in old bottles in the mansion laboratory.
- **Rules:** bottles hold 4 layers. Tap a bottle, then tap a target. You can pour only if the target is empty or its top colour matches and it has space. All matching top layers pour together, as far as there's room.
- **Win:** every bottle is empty or full of one colour. **No fail state, no timer.**
- **Perfect:** no boosters used.
- **Difficulty:** levels 1–5: 2–3 colours; 6–20: 4–6; 21–50: 7–9; 50+: 10–12. Normally 2 empty bottles.
- **Generation:** seeded random shuffle (seed = level number, so the same level for everyone) + a solver (search) that rejects unsolvable shuffles.
- **Feel:** bottle lifts when selected, tilt-and-pour animation, cork and glow when complete, a wisp floats out.
- **Layout:** 1–2 wide rows of bottles; boosters on the side.

### 7.2 Séance (Queens / Star Battle genre)
- **Theme:** the grid is a floor plan, the coloured regions are rooms, and you place **one ghost per room**.
- **Rules:** N×N grid, N regions. Exactly one ghost per row, per column and per region. Ghosts can't touch, not even diagonally. One unique solution.
- **Controls:** tap once = X mark, tap twice = ghost, tap again = clear. **Drag** to mark many X's.
- **No lives.** Conflicts are shown in red.
- **Perfect:** no hints and no wrong ghosts placed.
- **Difficulty:** levels 1–5: 4×4–5×5; 6–30: 6×6; 31–60: 7×7; 60+: 8×8–9×9.
- **Generation (offline tool):** place a valid solution → grow regions from each ghost → solver checks there's a **unique** solution → else retry. Pre-generate thousands and ship them as data.
- **Accessibility:** every region has a pattern as well as a colour.
- **Later:** Daily Séance (same puzzle for everyone, streak rewards).

### 7.3 Cursed Vines (arrow-escape genre)
- **Theme:** cursed vines overgrow the mansion. Pull them out to reveal the object underneath. **The silhouette is the next item you'll restore** (chandelier, clock, key…).
- **Rules:** each vine is a bent path with a tip. Tap it: if every cell ahead of the tip up to the edge is clear, it slides out; otherwise it snaps back and you **lose 1 of 3 lives**.
- **Win:** all vines cleared. **Lose:** 0 lives → retry, or continue with coins or an ad.
- **Perfect:** no lives lost.
- **Generation:** silhouette mask (small pixel image) → fill with random vine paths → check solvability by repeatedly removing any free vine (removal never blocks anything, so this check is exact) → if stuck, flip a stuck vine and recheck.
- **Feel / UX:** pinch-zoom and pan on phones; optional grid overlay.

## 8. Screens

1. **Splash / loading**
2. **Mansion view** (the main screen): rooms, task list button, ★ and 🪙 counters, "Play" button
3. **Task list panel**: tasks in the current room, cost, "Do it" button
4. **Decor picker**: 3 style thumbnails, preview them on the room
5. **Game hub**: 3 doors / cards, each showing its next level
6. **Mini-game screen** + pause menu
7. **Result popup**: win/lose, rewards, "×2 with ad", Next / Back to mansion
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
| **M5 Launch prep** | Android build, rewarded ads, privacy policy, Play closed test (**≥12 testers × 14 days** for new personal accounts) | 12+ | 🟡 groundwork done: Android + Windows export presets, placeholder icon/splash, `Ads` autoload (AdMob adapter + dev stub), ×2 coins, daily gift, build guide, privacy-policy and store-listing drafts. Still to do: install the AdMob plugin and test on a device, ad consent (UMP), real ad ids + package name, hosted privacy policy, Play account and closed test |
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

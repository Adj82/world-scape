# Decisions log

Every game-affecting choice made while building, waiting for the owners to approve or change.
**Status:** ⏳ = default picked by Claude, awaiting your OK · ✅ = agreed · ✏️ = changed by you.
To change one, just tell Claude, e.g. "D-12: make it reset-to-day-1". The item numbers stay fixed.

---

## Agreed so far (✅)
| # | Decision |
|---|---|
| A-1 | Engine: Godot 4.7.2 (upgraded from 4.4 on 25 Dec 2026, because Google Play needs Android 16 builds), GDScript, GL Compatibility; Android first, landscape 1920×1080 |
| A-2 | "Perfect" = no booster used (free Potion Sort undos included) and no mistake |
| A-3 | Angled 2D (near-isometric, 2:1, orthographic), not 3D |
| A-4 | Focused rooms + a house map, not one continuous house |
| A-5 | Art made with AI image tools; Wisp reacts when an item is restored |
| A-6 | Claude works as a partner: honest opinions, asks before deciding game-affecting things (CLAUDE.md rules) |
| A-7 | Bigger rooms get **bonus decor props**: 1–4 free extra pieces per task that drop in after it (109 in all), so star prices and game length don't change |
| A-8 | Paint the 8 existing rooms before adding any new ones (no East Wing yet) |
| A-9 | Art is made in Google Flow by the Claude in Chrome, in 4 parts (`make_flow_task.py`), at most 2 tries per job |
| A-10 | Foyer fixes: portrait moved above the fireplace, a bigger chandelier hung over the rug (with a centre table under it), a bigger plant; the window is regenerated without its plaster panel |

## ⭐ The big ones (please answer these first)
| # | Question | Claude's recommendation |
|---|---|---|
| B-1 | **Story reveal:** the Lady's wish put the house to sleep until the family came home; the Child ghost "Pip" hid the attic key, grew old far away and is "P.", who wrote you the letter; Wisp was Pip's kitten. (`docs/STORY.md`) | Keep it: warm, no villain, it ties Cursed Vines into the plot |
| B-2 | **Names:** the game, the mansion, the family, every ghost (`docs/CHARACTERS.md` has 3 options each) | Title pick: "Wisp's Mansion" [DECIDE] |
| B-3 | **Google Play audience:** 13+ ("not designed for children") vs mixed vs Families (children) | 13+ at launch, content still rated Everyone. Families brings strict ad rules and less revenue |
| B-4 | **Package name** (permanent once published), currently `com.example.worldscape` | Choose it together with the title |
| B-5 | **Image tool:** Google Nano Banana (your Google AI Plus) first; Leonardo only if needed | Google first; check the visible-watermark and commercial-use terms |
| B-6 | **Pacing:** 282★ ≈ 282 wins ≈ 3–4 weeks of casual play | Right for launch; add room chests and star milestones (CONTENT_PLAN §2.1, §2.4) |

## Mansion and story (house)
| # | Decision ⏳ | Notes / alternatives |
|---|---|---|
| H-1 | Rooms 4–8: Music Room 34★, Nursery 38★, Garden 42★ (outdoor), Attic 46★ (low walls, rafters), Ballroom 50★ (12×12) | Room order and totals from GDD §5 |
| H-2 | The Ballroom has **17 tasks** (50★ needs more than 16 tasks at 3★ max) | Or allow 4★ tasks, or lower it to 48★ |
| H-3 | Every room's task list and layout (full lists in `rooms.json`) | Any item can be swapped |
| H-4 | Costs mostly 2–3★ in later rooms; chains go clutter → floor → furniture, and windows → walls → wall decor | Alternative: more 1★ tasks for more frequent rewards |
| H-5 | The intro now opens with a letter signed "P." | Sets up the reveal |
| H-6 | The Lady is the ghost of both the Attic and the Ballroom | GDD says "Attic → Ballroom finale" |
| H-7 | After the ending, Wisp stays and the other ghosts move on | Alternative: ghosts return as cameo visitors (Claude likes this, see ideas) |
| H-8 | Finale: ghosts dance in a ring → farewells → they float away → ending card with totals → "Welcome home" | Plays once and replays if interrupted |
| H-9 | After the ending: the HUD says "Mansion restored! New rooms coming…"; the map has a dashed "Future wing" outline | Alternative: show the future-wing outline only after the ending |
| H-10 | House map: Attic under the roof; upstairs Library, Music Room, Nursery; ground floor Ballroom, Foyer (front door), Kitchen; Garden beside the kitchen | |
| H-11 | All new dialogue, 8 farewells, the ending text, 15 Wisp cheers | Placeholder copy: please read it in `rooms.json` / `STORY.md` |
| H-12 | After the ending, wins say "Your stars are saved for the new wing!" | What are stars for after the end? Options: Chapter 2, premium decor, prestige |

## Mini-games
| # | Decision ⏳ | Notes / alternatives |
|---|---|---|
| G-1 | Cursed Vines silhouette = **your next mansion item** (so two players can see different masks on the same level) | Alternative: a fixed "story" mask every 5th level |
| G-2 | Caption reads "Freeing: Hang a chandelier" | Warmer: "The vines are hiding… the chandelier" |
| G-3 | Cursed Vines boards grow to **16×16 from level 101** (was a 14×14 cap) | Or from level 121/151, or keep the 14×14 cap |
| G-4 | Ad options are separate "…: watch ad" buttons next to the coin price | Alternative: one button that opens a "coins or ad" choice |
| G-5 | Potion Sort levels are generated on a background thread; "Brewing…" shows only if it takes over 0.15 s. **Levels unchanged** | |
| G-6 | Séance stays capped at 9×9; no new puzzles | Optional 10×10 band from level 201, with no change to old levels |
| G-7 | Potion Sort late game unchanged (12 colours) | Later: 1-empty-bottle challenge levels or hidden layers |
| G-8 | Can't buy a second Vines hint while one is showing | Prevents wasting 100 coins |

## Economy, ads and retention
| # | Decision ⏳ | Notes / alternatives |
|---|---|---|
| E-1 | Daily gift: coins only, 50/75/100/125/150/200/300 (1,000 a week) | Smaller row = coins stay more valuable |
| E-2 | A missed day **pauses** the calendar (doesn't reset) | Classic reset is available as a switch |
| E-3 | New gift at local midnight | |
| E-4 | Rewarded ads only, never interstitials or banners | Claude strongly recommends this stays |
| E-5 | At most 20 rewarded ads a day, no cooldown | 10–15, or a 30–60 s cooldown |
| E-6 | ×2 coins doubles everything from that level, including the perfect bonus | Alternative: double only the base 20 |
| E-7 | Ads are G-rated; not child-directed (depends on B-3) | |
| E-8 | The daily gift popup can only be closed by claiming; no "×2 gift with an ad" yet | Idea: an opt-in ×2 with an ad |

## Sound
| # | Decision ⏳ | Notes / alternatives |
|---|---|---|
| S-1 | 5 tracks: mansion (3/4 music-box waltz, A minor → C major), potion (playful), séance (D minor, airy), vines (E minor, bouncy), finale (D major) | `docs/AUDIO.md` §3 |
| S-2 | Music plays during pause; resumes where it stopped when turned back on | |
| S-3 | On/off toggles only (no volume sliders) | Sliders are easy to add |
| S-4 | "unlock" sound on every travel; "page" sound on each dialogue line | |
| S-5 | Real music: our own tunes played by recorded instruments from public domain (CC0) libraries, no fees or credits owed | `docs/AUDIO_CREDITS.md`. Alternatives: a hired composer, an AI tool, royalty-free packs |

## Platform
| # | Decision ⏳ | Notes / alternatives |
|---|---|---|
| P-1 | AdMob through the Poing godot-admob plugin, Google test ids for now | Real ids once the AdMob account exists |
| P-2 | Android: min SDK 24, target SDK 36 (what Google Play asks for since 31 Aug 2026), Gradle build | Maybe upgrade Godot before launch |
| P-3 | Sensor landscape (either way round) | |
| P-4 | Placeholder icon and splash: Wisp on deep purple, no Godot logo | |
| P-5 | Reset progress keeps settings, the daily gift calendar and today's ad count | |
| P-6 | Personal vs organisation Play account (personal = 12 testers × 14 days closed test) | **Undecided** |

## Characters and lore
_To be filled in when the character team finishes (`docs/CHARACTERS.md`, `docs/LORE.md`)._

---

## Ideas pool (not decided, not built)
- **Ghost cameos:** freed ghosts sometimes appear in their restored room (the Cook stirring a pot), and tapping one gives a line.
- **Memory box:** each ghost leaves a keepsake that retells the story (overlaps with the lore pack's album).
- **Layered mansion music:** one instrument joins per restored room; the Music Room upgrades the hub theme.
- **Ghost leitmotifs** and per-character voice blips in dialogue.
- **Revealed vine silhouette flies to the mansion** when a Vines level is won.
- **Daily Séance / Daily Vines:** the same puzzle for everyone, with a streak.
- **Potion Sort hint booster** (the solver already knows the next good pour).
- **Day 7 gift = a decor style or a Wisp cosmetic** instead of coins.
- **Hidden debug menu** for the Play closed testers (grant coins, skip levels).
- **"Replay the story"** button in Settings.
- **Store promo video** from the restore animation, made with your Flow credits.
- **Fourth mini-game "Moonlight Picross"**, where the solved picture is the next item (CONTENT_PLAN §2.2).

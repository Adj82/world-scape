# Play flow

How a session moves from screen to screen, what the genre does, and what we
built to match it. Rules for each screen live in `GDD.md` §8; this page is
about the **order** of things and what points the player at the next step.

## What the genre does

These notes come from written walkthroughs, fan guides and industry teardowns
of Gardenscapes, Homescapes, Royal Match and Lily's Garden (sources at the
end). Nobody on the team watched gameplay videos; the notes come from text
sources only.

1. **The first star is spent right away.** In Gardenscapes the first level
   pays the first star, the butler explains why the first task matters, the
   player spends the star, and the garden changes in front of them. The loop
   is taught by playing it once: level, star, task, story, change, next level.
2. **The next action is always marked.** When there are stars to spend, the
   task button is lit. When there aren't, the game sends the player back to
   the levels. There is never a moment where the player has to work out what
   to do next.
3. **Tasks are short and pay off at once.** A task takes a few seconds, has a
   line or two of story, and decor tasks offer 2–3 styles.
4. **Rewards are shown, not just counted.** Stars and coins fly into their
   counters after a level.
5. **Tutorials come one level at a time.** Each new mechanic is introduced on
   the level where it first appears (Gardenscapes: rainbow on level 4,
   boosters before a level from level 7).
6. **Few popups at start.** Lily's Garden is praised for almost no popups when
   the game opens. A first session should be the loop alone.
7. **Progress chests and streaks** (not built, see the questions below): a
   chest at a room's 75% or 100% (Gardenscapes, Royal Match), and a win streak
   that adds starting power-ups (Royal Match's Butler's Gift, Lily's Garden).
8. **Lives, energy, and coins for extra moves** are how these games make money.
   We don't copy these (see below).

## What we had, and the gaps

| Moment | Before | Gap |
|---|---|---|
| First launch | Intro letter, greeting, then nothing | No one says "win a puzzle, spend the star" |
| Hub | Play is gold, Tasks is plain | Nothing marks the next step |
| Task list | Unaffordable tasks have a disabled "Do it" | A dead button and no way forward |
| Result popup | "Next level" is the main button | Keeps the player away from spending stars |
| Back in the hub | The star count just changes | The reward isn't felt |
| First levels | Potion Sort has no rules text; no game shows a first move | The player has to guess |
| First session | The daily gift pops up | A popup before the loop is learnt |

## What we built

- **The hub points at the next step** (`mansion_view.gd` `_update_nudges`,
  `ui/nudge.gd`). Tasks glows and shows a gold count when a repair is
  affordable. Otherwise Play glows while there is still something to restore.
  Nothing glows during a story sequence.
- **The guided first loop** (flags `guide_play`, `guide_spend`, `guide_done`;
  Wisp's lines are `guide` in `rooms.json`). After the greeting, Wisp explains
  that repairs cost stars and puzzles pay them, and her paw points at Play.
  With the first star she says to spend it, and the paw points at Tasks, then
  at the first "Do it". After the first repair she sums up the loop. An old
  save with repairs skips all of this.
- **Stars fly home.** Stars won in puzzles (`GameState.stars_to_show`, not
  saved) fly from the middle of the screen into the star chip when the player
  returns to the hub. The count ticks up as each one lands.
- **The result popup follows the loop.** When the player can now afford a
  repair, "Mansion" becomes the gold button with "You can restore something
  now!". Otherwise "Next level" stays the main action.
- **"Earn N ★" instead of a dead button.** An unaffordable task shows its cost
  and a button that opens the game picker.
- **Level-1 hints.** Wisp's paw taps the first move: the bottle to pour from,
  then the one to pour into (Potion Sort, from the solver's first move); a
  vine that is free to come out (Cursed Vines); the ghost in the smallest room
  (Séance). The paw goes away after that first move. Potion Sort also shows a
  rules line on levels 1–3.
- **The daily gift waits** until the first repair, so the first session is the
  loop alone.

## Open questions for the owners [DECIDE]

These change the economy or the design, so they are not built.

1. **Gift the first star?** Gardenscapes starts players with one star, so the
   very first thing they do is a restore. Our first star comes from a puzzle.
   That teaches the loop, but the first change to the house comes later.
2. **Win streak.** For example, after 3 wins in a row the next level starts
   with a free booster, and a loss resets the streak. We'd need to decide how
   it interacts with "perfect" (a free booster shouldn't cost the perfect
   bonus).
3. **Room milestone chests** at 25/50/75/100% of a room (coins, a booster),
   possibly combined with the lore pages (`LORE.md`).
4. **A story line per task.** Lily's Garden tells a little story with every
   task. We have greetings and farewells, but most tasks have no line.

## What we don't copy

- **Lives and energy.** These games stop you playing after a few losses unless
  you pay or wait. Our levels are always free to retry; ads give coins and
  boosters, never stars (`Economy`).
- **Levels designed to be failed.** Our generators prove every level solvable,
  and the difficulty curves in GDD §7 rise slowly. We don't make a level
  nearly impossible to sell extra moves.
- **Pressure to buy extra moves on the fail screen.** The only "continue" we
  have is Cursed Vines' +1 life, for coins or an ad, and retrying is free.

## Sources

Fan guides and teardowns, read as text in December 2026:

- gardenscapesstrategy.com: beginner guides, the first levels and the star
  and task loop
- GameRefinery, "Deconstructing Lily's Garden" (gamerefinery.com)
- Emily Short's blog on Lily's Garden's story structure (emshort.blog)
- Tactile Games, behind-the-scenes posts on Lily's Garden (tactilegames.com)
- royalmatch.wiki: stars, tasks and areas; lives; boosters; hard levels; the
  beginner's guide
- Udonis, on Homescapes monetization
- Deconstructor of Fun, on win streaks in match-3 games

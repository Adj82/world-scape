# world-scape: story bible

> The full mystery arc, from the letter to the last waltz. The lines the game shows live in
> `game/mansion/data/rooms.json` (`intro`, each room's `greeting` / `freed`, `finale`, `ending`).
> This file explains *why* those lines say what they say, so new rooms, events and art stay consistent.
> Everything here is a first draft. Items marked **[DECIDE]** are placeholders for the owners to confirm or change.

## Tone rules

- **Cozy-spooky, all ages, never scary.** The ghosts are soft, funny and kind. Nobody is evil, nobody is hurt, there's no villain.
- **Bittersweet, not sad.** The story is about missing a home, leaving, and coming back. The feeling at the end should be "warm hug", not "tears".
- **Death is offstage and gentle.** The ghosts lived long lives somewhere else and came home in spirit. We never describe how anyone died.
- **Short lines.** One or two sentences per line, at most ~240 characters (the test enforces this) so the dialogue box stays small on phones.
- **Every room hands off to the next.** Each ghost's farewell gives a clue and names the next room, so the player always knows where they're going and why.

## The premise

You get a letter from a relative you never met, signed only "P.". They've left you an old mansion that has been sealed for fifty years. Inside, the house is dusty, overgrown and haunted, but the ghosts are just the people who loved it. They can't rest while their home is falling apart. Wisp, a small ghost cat, greets you at the door.

**The mystery:** *why was the house sealed, and who is P.?*

## The reveal (the truth, in order of events)

1. **Fifty years ago** the family *[DECIDE: name; placeholder "the family" / "the Lady"]* lost their fortune and had to move far away *[DECIDE: reason. Lost fortune is the default; keep it vague in-game]*. They couldn't afford to keep the house, so the Lady signed it over to a gentle buyer (the found pages, docs/LORE.md, tell how). The sale never went through: when the house fell asleep, the door would not open for anyone but family.
2. On their last night they held one final **Midsummer Ball** as a goodbye. The Musician was to play "our final song" *[DECIDE: song title, e.g. "The Lantern Waltz"]* at midnight.
3. The Lady couldn't bear to hear the song end, so she slipped away to the attic before it started. There she wrote in her diary: *"I wish the house would sleep until our family comes home."*
4. Little **Pip**, her daughter, didn't want to move either. She hid her mother's attic key in the garden fountain so nobody could finish packing.
5. **The house heard the Lady's wish.** Purple vines crept down from the attic window, the doors sealed, and the house fell asleep. These are the Cursed Vines from the mini-game: not a curse from a villain, but a sad wish that took root.
6. The family left. Over the years, each member of the household lived a full life somewhere else, then came home in spirit, only to find the house asleep and falling apart. They've been stuck in a half-dream ever since.
7. Pip grew up, grew old and never forgot. Before she passed on she wrote the letter that brought **you**, her distant relative, here. **"P." is Pip.** Ghosts look the way they were happiest, which is why she's still a little girl in the nursery.
8. **Wisp was Pip's kitten.** She waited by the door the whole time.

The player pieces this together across rooms 3 to 7. The Attic tells the whole truth, and the Ballroom finally finishes the ball.

## Room by room

| # | Room | Ghost | What the player learns (clue) | Hands off to |
|---|---|---|---|---|
| 1 | Grand Foyer | The Doorkeeper | The house is old and proud; the household is waiting for you. | The Cook ("always the first one awake") |
| 2 | Kitchen | The Cook | The Lady kept a **diary in the attic**. "Something happened the night the doors were sealed." | The Scholar, who "kept every paper in this house" |
| 3 | Library | The Scholar | The Lady's last letter asked the Musician to play **one final song**. "He saw what happened that night." | Music Room |
| 4 | Music Room | The Musician | That night was the **Midsummer Ball**; the Lady slipped away before the final song, so it was never played. Her daughter **Pip** hid upstairs when sad. | Nursery |
| 5 | Nursery | The Child (Pip) | The family **had to move away**; Pip hid the **attic key in the garden fountain**. Wisp was her kitten. "I'm older than I look." | Garden |
| 6 | Garden | The Gardener | The vines came **from the attic window**, "grown from a wish, a sad one". He finds the **attic key** in the fountain. | Attic |
| 7 | Attic | The Lady of the House | The diary's last page: the **wish** that put the house to sleep. Pip grew old and wrote the letter: **you're family**. She asks you to open the ballroom and finish the ball. | Ballroom |
| 8 | Ballroom | The Lady of the House | The final song is played; every ghost says goodbye. | The ending |

## The cast

**Wisp** (guide, everywhere). A small mint ghost cat, Pip's kitten. Curious, upbeat, a bit dramatic, loves puns ("Pawsitively lovely!"). She's the only ghost who **stays** at the end, as the player's companion and the voice of future updates. Voice: short, excited, catlike. *[DECIDE: Wisp's gender; currently "she" in this doc only, never in game text.]*

**The Doorkeeper** (Grand Foyer). Kept the front door for forty years. Stern, formal, secretly sentimental; grumbles about muddy feet. Voice: clipped, proper ("Hmph.", "young one"). Accessory: peaked cap with a gold band.

**The Cook** (Kitchen). Warm, bustling, feeds everyone, calls you "dear". Was always the first one awake. Voice: motherly, food jokes. Accessory: chef's toque.

**The Scholar** (Library). Absent-minded archivist who catalogued the family's letters and "lost his place for fifty years". Voice: fussy and bookish, library jokes ("do return the books on time"). Accessory: round spectacles.

**The Musician** (Music Room). Elegant and melancholy; composed the final song for the ball and never got to play it. The quiet emotional heart of the middle of the story. Voice: gentle, poetic. Accessory: bow tie.

**The Child / Pip** (Nursery). The Lady's daughter. Playful, cheeky, hides things (the attic key). Secretly the one who wrote the letter, as an old woman, long after she left. Voice: giggly, fast, honest. Accessory: big pink bow.

**The Gardener** (Garden). Grumpy, proud of his roses, has been fighting the vines for fifty years. Soft underneath (piggyback rides for Pip). Voice: gruff, short sentences, "Hmph." Accessory: straw hat.

**The Lady of the House** (Attic, then Ballroom). Loved the house and its people so much that her wish to keep it put everyone to sleep. Gracious, a little sad, then relieved and warm. Voice: gentle, old-fashioned. Accessory: tiara and pearls. *[DECIDE: her name. Placeholder is just "the Lady".]*

## The finale

When the last Ballroom task is bought:

1. The ghost-freed dialogue plays as usual (the Lady, then the Musician: "at long last, our final song").
2. **Midnight.** The music falls silent and the Foyer's grandfather clock, stopped at 11:59 for fifty years, strikes twelve. The ghosts fade into the ballroom on the strikes. The Doorkeeper: "Midnight, precisely. Fifty years late, but precisely." (`midnight` in rooms.json.) The ball goes on exactly where it stopped.
3. A fanfare and confetti, and the ghosts dance in a slow ring.
4. Each ghost says goodbye (`finale` in rooms.json), with the room behind still visible and every Hob the player found standing along the ballroom's front edges. **Under each goodbye, that ghost's own instrument from the house music plays alone** over a soft pad (the Lady plays both of hers; Wisp's line leaves just the music box).
5. All eight instruments play together, the song that was meant to start at midnight, as the ghosts float up and fade away, at peace. Wisp stays. Wisp's camera takes the Ballroom's before/after photo.
6. **The ending card**, over the finale track: "The mansion is restored!", the whole cast waving, a thank-you, totals (rooms, stars, puzzles), and a gentle note that more rooms are coming.
7. Flag `game_complete` is set. The game keeps working: every room can be visited and redecorated, mini-games still pay coins and stars, and the HUD says new rooms are coming.

### The stopped clock

Every clock in the house stopped at **11:59** on the ball night (LORE.md timeline). Restoring the Foyer's grandfather clock makes it tick again, but its hands won't pass one minute to midnight: the Doorkeeper notes it when he's freed ("It is waiting for something"), and tapping the clock gets Wisp's "Tick... tock... still 11:59. Hmm." It strikes midnight only at the finale, and after that Wisp says "Tick, tock! Past midnight at last!" Clock art should show the hands at 11:59.

### The living house

Restored rooms answer back: tapping a restored item makes it wobble, rock or swing with its own sound (the clock ticks, instruments play a little phrase, lights flare). Each repair plays the next note of a rising scale, so a room "tunes up" as it's restored. A haunted room's music sounds muffled, as if through a wall, and clears as the room is restored. The house music itself grows: at first a music box plays alone, and every freed ghost adds their own instrument to it (the Doorkeeper's horn, the Cook's plucked strings, the Scholar's harpsichord, the Musician's violin, Pip's toy piano, the Gardener's accordion, the Lady's glass harmonica, then a harp for the ball). When a ghost is freed, Wisp takes a before/after photo: the "before" is an old sepia print with the ghost still in it. Photos live in the album (Map, then Photos).

### The Mischiefs (docs/MISCHIEFS.md)

Each haunted room has its own little creatures, the house's bad dreams, made from what was left lying around (dust, crumbs, ink, silence...). They peek out now and then and hide again when tapped; Wisp names them the first time. When the room's ghost is freed, they *poof* into Hobs, tiny helpers who stay. Each restored room then hides three Hobs to find for a few coins, and at the finale every Hob the player found stands along the ballroom's edges for the farewells.

## Future chapters (Phase 3 ideas)

The ending leaves the house **awake and lived in**, so later chapters can be about the house welcoming new people, rather than undoing a new curse. Wisp stays as the guide. **[DECIDE]** which, if any, of these to build:

- **Chapter 2: "The Guests Return".** The house is awake, and the Lady's old friends start writing letters. Each new room belongs to a visiting ghost who has unfinished business there.
  - **Conservatory**: a glasshouse of exotic plants. *The Botanist*, a rival of the Gardener; a friendly feud that ends with them sharing seeds.
  - **Wine cellar** (kept all-ages as a **Root Cellar / Pantry**): *the Cook's twin brother*, who stored jams and pickles; a cozy food-themed room.
  - **Master bedroom**: the Lady's and her husband's room. Reveals who Pip's father was *[DECIDE: absent from the main story on purpose]*.
  - **Observatory / tower**: *the Astronomer*, the Scholar's best friend, who mapped the stars from the roof. Ties into the Library's star chart and the Attic's telescope.
  - **Chapel / music hall**: the Musician's students, for a music-themed event.
  - **Boathouse by the lake**: an outdoor room like the Garden.
  - **Servants' quarters**: the Doorkeeper's and Cook's own rooms, small and personal.
- **Seasonal events**: a Midsummer Ball every summer (decorate the ballroom, special decor styles), a Lantern Night in autumn, a snowy Winter Feast in the kitchen. Limited-time decor fits the "premium styles" question in GDD §5.
- **Wisp's own story**: a short side chapter where Wisp finds her old basket, toys and collar around the house (a hidden-object layer over restored rooms).
- **The future wing**: the house map already shows a dashed "future wing" outline on the left, ready for Chapter 2.

## Open story questions **[DECIDE]**

- The family's surname and the Lady's first name (and the mansion's name, which could be the game's final name).
- Why exactly they had to leave (lost fortune is the gentle default; we keep it vague in game).
- Should the player have a name or a chosen relation to Pip (great-niece/nephew)? Currently neutral: "my dear relative".
- The final song's title, and whether the finale music should be that song.
- Whether ghosts should visit restored rooms after the finale (e.g. as cameo decorations) or stay gone, as now.

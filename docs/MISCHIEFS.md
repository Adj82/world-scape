# The Mischiefs: design draft (for OK)

> Status: **draft, nothing built yet.** Written 2026-12-25 from INSPIRATION.md M1, H1 and M2. Every look, name and number here is a proposal. Once agreed, the looks go to the Chrome-side Claude as art Part 6, and the in-room parts get built with code-drawn placeholders until that art lands.

## The idea in one line

While the house slept for fifty years, small creatures grew out of what was left lying around: dust, crumbs, spilled ink, silence, lost buttons, thistledown, moth-holes and shadows. **They are the house's bad dreams, not villains.** They make the mess, giggle, and hide. When a room is restored, the bad dream ends and its Mischiefs **turn into Hobs**: tiny helpers who stay and keep that room nice. (This fits the story rules: never scary, nobody evil.)

## The rules every design follows

- **Cute first.** Round shapes, dot eyes, small mouths, no teeth, no claws, nothing that looks like it bites. Under a thumb's width on a phone (about 60–90 px tall in the room).
- **Made of their room.** Each creature is clearly built from one thing found in its room. That's what makes them easy to tell apart and draw.
- **Haunted look vs Hob look.** The Mischief uses the haunted palette (`#3A3350` dusty violet, `#5E6B73` cold grey, with a little mint `#A8F0E0` glow in the eyes). The Hob is the same body with restored colours (`#F4C77B` gold, `#F6EEDC` cream, a small accessory) and a happy face. One silhouette, two paint jobs: half the art work.
- **No look-alikes** (INSPIRATION.md §8): no round black soot balls with big eyes (Ghibli), no button eyes (Coraline), no ink-monster horror (Bendy), no Disney Haunted Mansion or Luigi's Mansion ghosts.

## The eight

| Room | Mischief | Made of | Look | What it does while haunted | Becomes (Hob) |
|---|---|---|---|---|---|
| Grand Foyer | **Dustlings** | Fifty years of dust | A lilac-grey cloud puff shaped like a pear, two long floppy ears, stubby feet. A little dust trail behind it. | Sneezes ("tchoo!") and puffs out more dust; spins the cobwebs | **Polish-hobs**: cream puff, tiny gold duster, shines the brass |
| Kitchen | **Crumblins** | Crumbs and biscuit ends | A round toasted-crumb body (craggy, like a crouton) with crumb freckles and a tiny tail. Cheeks stuffed. | Steal biscuits, knock pans, nibble the bread | **Little bakers**: same body, flour on the nose, a floppy cook's cap |
| Library | **Inkmites** | Spilled ink | A small blue-violet ink drop standing on its point, a quill-nib tail, inky footprints. Glossy, never drippy-scary. | Eat full stops off pages, blot books, swap book spines | **Bookbinder-hobs**: ink turned to a warm sepia, a tiny ribbon bookmark scarf |
| Music Room | **Hushlings** | Silence | A soft felt ball like a piano-hammer head, with a curved "shh" finger and closed, sleepy eyes. They swallow sounds: why the room is silent. | Sit on piano keys so they don't play; tuck notes in their cheeks | **Hummers**: eyes open, a little gold tuning-fork antenna, they hum along |
| Nursery | **Button-imps** | Lost buttons and odd socks | A stack of three mismatched buttons for a body, yarn-loop arms, a sock-cuff hat. Normal dot eyes (not button eyes). | Hide toys, unravel the teddy, roll away with marbles | **Toy-menders**: tidy buttons, a needle carried like a lance, a thimble helmet |
| Garden | **Thistlewicks** | Thistledown | A prickly lavender thistle ball with soft tips (fluffy, not sharp), two little leaf feet. Rolls like tumbleweed. | Tangle the hedges, nibble rose petals, roll through the flowerbeds | **Bumble-hobs**: fluff turns gold and fuzzy, tiny bee wings, they help the roses |
| Attic | **Mothkins** | Moth-holes in the lace | A small grey moth with lace-patterned wings full of holes, fluffy body, feathery antennae. | Nibble the dresses and curtains, hide in trunks, dim the lantern | **Luna moths**: the holes fill in, wings turn pale mint and glow softly |
| Ballroom | **Waltzing shadows** | Shadows left behind after the last dance | Small soft silhouettes of dancing couples, no faces, only a pair of mint dot eyes. They twirl in pairs. | Blow out candles, tug the streamers, dance without music | **Lantern-lights**: paper-lantern bodies with a warm glow inside, they light the room |

### A line from Wisp for each (first time she sees them)

| Mischief | Wisp |
|---|---|
| Dustlings | "Dustlings! Don't let them sneeze on you. Too late." |
| Crumblins | "Crumblins! They've eaten every biscuit in the house. Even the dog biscuits. We don't have a dog." |
| Inkmites | "Inkmites. They eat the full stops so sentences never end and" |
| Hushlings | "Shh... Hushlings. They swallowed every note in this room." |
| Button-imps | "Button-imps! They took my ribbon once. I got it back. Mostly." |
| Thistlewicks | "Thistlewicks! Soft, mostly. Don't sit on one." |
| Mothkins | "Mothkins have nibbled every dress up here. Not the hats. They have standards." |
| Waltzing shadows | "Shadows, still dancing... they've been waiting for the music too." |

## Where they show up (no new screens)

1. **Peeking, in haunted rooms.** Two Mischiefs peek out from behind clutter now and then (every 8–15 s), wiggle, and duck back. Tapping one makes it giggle and hide; that's just for fun, with no reward. The first time, Wisp says her line.
2. **The transformation.** When a room's ghost is freed, its Mischiefs pop out one last time, *poof* into Hobs with a sparkle, and wave. It folds into the existing freed moment, costing about 1.5 s.
3. **Find the Hobs, in restored rooms** (H1). Each restored room hides **3 Hobs** in fixed spots: behind a prop, inside a drawer, on top of a shelf. They're small but always partly visible, never fully hidden. Tap one: it giggles, hops, and the toast says "Found a Polish-hob! (2/3)". No timer, no list on screen, so finding them is an optional "look closer" game.
4. **The album.** The photo album (Map, then Photos) gets a Hobs page: 8 rooms × 3 slots, found ones in colour, missing ones as silhouettes.
5. **The finale.** All found Hobs wave from the edges of the ballroom during the farewells.

## Rewards **[DECIDE]**

My proposal, kept small so it never matters more than puzzles:

- **10 coins per Hob found** (half a level win), so 240 coins over the whole game.
- **A full room (3/3): +50 coins** and a "Hob-keeper" sticker on that room's map card. That's another 400 coins over the game.
- No stars, ever (stars only come from puzzles, GDD §6).

## Haunted levels (M2) **[DECIDE]**

These come after the in-room parts, because they change mini-game levels and need new solver checks. Every **10th level** of each mini-game becomes a "Haunted level": the current room's Mischief shows up on the intro card with one obstacle and **double coins**. Normal levels stay exactly as they are, so the golden-hash tests keep protecting players' levels.

| Game | First obstacle (one per game to start) |
|---|---|
| Potion Sort | **Inkmite blot**: a "mystery" layer whose colour stays hidden until the layer above it is poured off |
| Séance | **Mothkin hole**: one cell that can't hold a ghost (and the puzzle still has one solution) |
| Cursed Vines | **Thistlewick knot**: a vine that needs two pulls (the first one loosens it) |

Later, each room can bring its own twist (a cracked bottle that holds 3, a Hushling "silent row" whose colour is hidden, a shadow vine that flips direction once).

## Art plan (Part 6 for Flow)

- **16 sprites:** 8 Mischiefs + 8 Hobs, each one pose, about 512 px, on a flat background for the cutout tool. They're drawn in the same storybook style as the cast (docs/CHARACTERS.md), so they share one style reference.
- **Batch:** two sheets of 8 (Mischiefs, Hobs), the same way Part 5 batches the cast.
- Code adds the motion: peek, wiggle, hop, the poof, glow pulses. No animation frames needed.
- Until the art exists, the game draws code placeholders (simple shapes in the right colours), the same way the rooms worked before their paintings.

## Questions for you

1. Are the **eight creatures** right? Swap any names or looks you don't love.
2. **Kitchen "Chase out the rats"**: should the rats become Crumblins (rename the task "Shoo the Crumblins" and draw crumbs, not rats)? I'd say yes: rats are the one slightly icky thing in the house, and Crumblins are cuter and on-theme.
3. **Rewards**: 10 coins per Hob plus 50 for a full room, or different?
4. **Haunted levels** every 10th level with double coins: OK, or another rhythm?

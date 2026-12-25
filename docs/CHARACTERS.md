# world-scape: character bible

> The reference for every artist and writer who touches the cast. Living document.
> AI image prompts for everyone below live in `docs/prompts/characters.md`.
>
> **Sources, in order of authority:**
> 1. **[canon]**: `docs/GDD.md` §4 and the dialogue shipped on `main` in `game/mansion/data/rooms.json` (intro, Wisp cheers, and the Foyer, Kitchen and Library lines).
> 2. **[branch]**: the rooms-4-to-8 work, not merged yet: `docs/STORY.md` and the Music Room, Nursery, Garden, Attic and Ballroom lines in that branch's `rooms.json`. I read them (read-only) while writing this and followed them: Pip is the Lady's daughter, Wisp was Pip's kitten, the Midsummer Ball, the key in the fountain, the wish, and the letter from "P.".
> 3. `docs/LORE.md` / `lore.json` (written alongside this file): mementos, pages and the Wisp voice pack. Where this bible and LORE.md disagree on *design*, §20 lists every difference side by side for the owners to choose.
>
> **[DECIDE]** = a placeholder the owners may change. The recommended option is always first.
> **[RECONCILE]** = a story detail I *added* on top of STORY.md. Check it after the merge.

---

## Contents
1. [Cast at a glance](#1-cast-at-a-glance)
2. [The era](#2-the-era)
3. [Family resemblance: rules every character follows](#3-family-resemblance-rules-every-character-follows)
4. [Line-up and heights](#4-line-up-and-heights)
5. [The player: the unseen heir](#5-the-player-the-unseen-heir)
6. [Wisp, the ghost cat (mascot)](#6-wisp-the-ghost-cat-mascot)
7. [The Doorkeeper: Grand Foyer](#7-the-doorkeeper-grand-foyer)
8. [The Cook: Kitchen](#8-the-cook-kitchen)
9. [The Scholar: Library](#9-the-scholar-library)
10. [The Musician: Music Room](#10-the-musician-music-room)
11. [The Child, Pip: Nursery](#11-the-child-pip-nursery)
12. [The Gardener: Garden](#12-the-gardener-garden)
13. [The Lady of the House: Attic, then Ballroom](#13-the-lady-of-the-house-attic-then-ballroom)
14. [Minor characters](#14-minor-characters)
15. [Relationships](#15-relationships)
16. [Story threads the cast carries](#16-story-threads-the-cast-carries)
17. [Writing guide](#17-writing-guide)
18. [Do and don't](#18-do-and-dont)
19. [Asset list and hooking it into the game](#19-asset-list-and-hooking-it-into-the-game)
20. [Differences from STORY.md and LORE.md (to decide)](#20-differences-from-storymd-and-loremd-to-decide)
21. [Decision log and ideas](#21-decision-log-and-ideas)

---

## 1. Cast at a glance

| id | Speaker label today | Recommended name **[DECIDE]** | Room | Glow family (freed hex) **[DECIDE, see §20]** | Silhouette in one word | Height (Wisp = 1) | Keepsake (the one warm solid object) | Signature expression |
|---|---|---|---|---|---|---|---|---|
| `wisp` | Wisp | **Wisp** [canon] | everywhere | mint `#A8F0E0` | **cat-loaf** with a smoke-curl tail | 1.0 | a small silver bell on a scrap of Pip's pink ribbon | `purrfect` |
| `doorkeeper` | The Doorkeeper | **Mr. Percival Latchford** | Grand Foyer | pewter `#C5CCD6` | **arched door** | 2.8 | a brass button sewn on with crooked pink thread | `hmph` |
| `cook` | The Cook | **Mrs. Mabel Honeycutt** | Kitchen | apricot `#FFC49E` | **cottage loaf** | 1.9 | a brick-red polka-dot kerchief | `offering` |
| `scholar` | The Scholar | **Miss Hester Inkwell** | Library | lilac `#C9B6FF` | **question mark** | 2.3 | gold-rimmed round spectacles | `eureka` |
| `musician` | The Musician | **Mr. Lucien Vale** | Music Room | cornflower `#9FB8FF` | **tuning fork** (twin coat-tails) | 2.6 | the score of the final song | `lost_in_music` |
| `child` | The Child / Pip [branch] | **Pip** [branch] | Nursery | bubblegum `#FFB3D4` | **bean with a big side bow** | 1.4 | her knitted mouse | `peekaboo` |
| `gardener` | The Gardener | **Mr. Ezra Thornbury** | Garden | sage `#C6E59E` | **flowerpot under a hat** | 1.7 | a living rosebud on his hat | `grumble` |
| `lady` | The Lady of the House | **Lady Eleanor Wrenwood** | Attic, then Ballroom | pearl `#ECE7F0` → lamp gold `#F4C77B` | **bell** (puffed sleeves) | 2.5 | an oval locket | `wistful` |

The glow families go round the colour wheel: pewter (cool neutral), cornflower (blue), lilac (violet), bubblegum (pink), apricot (orange), sage (yellow-green), mint (cyan-green), and pearl turning gold. No two ghosts share a hue, so a player can tell who is talking from colour alone, even at thumbnail size on the map.

> The placeholder art on the rooms branch (`ui/ghost_art.gd`) draws every ghost in the same mint-white with a coloured accessory, and LORE.md keeps everyone mint except a lilac Lady. **Per-ghost hues are my recommendation for the real art**; the reasons and a middle-ground option are in §20.

---

## 2. The era

**Recommendation [DECIDE]: the household dresses in a storybook Edwardian style, around 1905, and the game never states a year.**

Why:
- `ART_STYLE.md` sets a **Victorian mansion** look. An Edwardian household is the natural last generation of a Victorian house: grand, a little faded, full of ritual. That suits a family who "lost their fortune and had to move away" [branch].
- Edwardian clothes give strong silhouettes in a small portrait: porter's caps, mob caps, puffed leg-of-mutton sleeves, swallow-tail coats, sailor dresses, wide straw hats and a small evening tiara. Each ghost gets a shape nobody else has.
- It fits the canon: forty years at the door, diaries, unposted letters, a Midsummer Ball with a live musician.
- **Keep the present undated.** The heir arrives in a storybook present: a letter signed "P.", a suitcase, a lantern. Never show phones, cars or screens. Writers: **never write a year**, not on a letter, a calendar or a diary page.

Alternatives:
- **B. Roaring Twenties (around 1925).** A jazz-age Midsummer Ball would be lively, but it clashes with the Victorian art direction.
- **C. Mixed eras.** I don't recommend it: the household stops looking like one family.

**Rule for every ghost (matches STORY.md and LORE.md): ghosts look the way they were when they were happiest in the house.** That's why Pip is still seven and three quarters, though she grew up and wrote the letter. Never show or describe ageing, illness or how anyone left life.

---

## 3. Family resemblance: rules every character follows

All eight must look like one artist drew them on one day. These rules beat anything in a single character's section.

### 3.1 Body construction
- **One-piece gumdrop body.** The head *is* the top of the body, with no neck. The face sits in the top 40%. The body widens a little and tapers into **one soft tail that curls to the right** ("the house curl").
  - Exceptions: the **Musician's** tailcoat splits into **two tails** (his silhouette signature), and **Wisp's** tail thins into a **curl of smoke** with a soft puff at the tip.
- **No legs, no feet.** Ghosts float; the tail tip hangs about 0.2 of their height above the floor. (Pip's one sock, from LORE.md, may sit on the tip of her tail as a gag.)
- **Mitten arms.** Two short, rounded arms with no fingers; a tiny thumb appears only when gripping a prop. About a quarter of body height.
- **Clothes and hair are made of ghost.** Caps, collars, aprons, hair and coats are drawn in the same luminous material, in a deeper, slightly more saturated tint of that ghost's glow. A costume *suggests* the era; it isn't realistic fabric.
- **Chunky and soft.** Rounded corners everywhere, even on the Doorkeeper's cap.

### 3.2 The face (identical construction for all)
- **Eyes:** two tall ovals in deep plum `#1B1424`, each with **one white highlight at the upper left** (light from the upper left, as in `ART_STYLE.md`). Big: about 12% of body width each, set wide.
- **Mouth:** small, simple, plum. Open mouths are plum inside. **No teeth** (Pip's gap-tooth grin is a notch, not teeth). **No tongues.**
- **No nose** on any human ghost. Wisp alone has a tiny lilac `#C9B6FF` triangle nose.
- **Brows:** small floating strokes in a deeper tint of the glow colour. The Doorkeeper and the Gardener have big bushy ones as a feature; Wisp has none (her ears do that job).
- **Blush:** soft ovals of `#FF9FB0` at about 40%, under the eyes, **only when freed**. Pip always has a faint one.

### 3.3 Material and light
- The body is painted **opaque and luminous**, a pastel that glows from inside: lighter at the upper left, with a soft inner rim light.
- **Outline:** a soft line in a darker, saturated tint of the glow (about 45% lightness), 3–4 px at 1024 px. **Never black.**
- **Translucency, halo and flicker are added by the game**, not painted, so PNGs cut out cleanly and one image serves both states (§3.5).
- **The one warm keepsake:** each character carries **exactly one solid, non-ghostly object** in a restored-palette colour (lamp gold, brick red, leaf green, cream, or Pip's pink). It's the thing that ties them to someone they love. It is **dull and grey while haunted** and **shines when freed**. Wisp's bell lights up last, in the finale.

### 3.4 Shape language
| Character | Base shapes | What it says |
|---|---|---|
| Wisp | circle + two triangles + smoke spiral | small, quick, curious |
| Doorkeeper | tall arch + rectangles, vertical lines | duty, stability, sternness |
| Cook | two stacked circles (cottage loaf) | warmth, comfort, plenty |
| Scholar | curves, forward lean, stacked rectangles (books) | curiosity, distraction |
| Musician | long S-curves, slim teardrop, two points at the tail | elegance, longing |
| Pip | small circle + one big lopsided bow + sailor-collar triangles | energy, mischief |
| Gardener | squat trapezoid under a wide disc (hat) | stubborn, rooted, hidden softness |
| Lady | tall bell, two round shoulder puffs, small crown line | grace, the centre of the story |

**Silhouette test:** fill every character solid black. Each must be identifiable with no colour and no face. If two read alike, change the shape, not the colour. Watch especially **Pip's bow vs Wisp's ears**: Pip's bow sits **to one side**, never centred on top.

### 3.5 Haunted and freed: the two states

| | Haunted (room not yet restored) | Freed (room restored) |
|---|---|---|
| Colour | glow desaturated about 40% toward cold grey `#5E6B73` | full glow colour, warm rim light |
| Opacity (in game) | flickers 55–75%, irregular, 1–2 Hz | steady 88% |
| Float | low, slow bob, slight sag | higher, buoyant bob |
| Eyes | upper lid over the top third (sleepy-sad), small grey highlight | fully open, bright highlight plus a second tiny one at the lower right in the glow colour |
| Tail | frays into 2–3 smoky strands that drift down into motes | one smooth tail with a neat spiral tip |
| Keepsake | tarnished, grey | shining, full colour, a tiny glint |
| Extras | cold dust motes, a wisp of cobweb | blush, small 4-point sparkles in lamp gold and the glow colour |
| Posture | slumped, arms close, looking down or away | upright, arms open, looking at the player |

STORY.md calls the haunted state a **"half-dream"**: drowsy, not tormented. Draw it as *sleepy-sad*, never anguished.

**Production shortcut [DECIDE, recommended]:** paint portraits in the **freed** colour state, and let the game make them haunted with a shader (desaturate, flicker, lower alpha, frayed-tail particles) plus the **sad** or **neutral** expression. That halves the portrait count. Only the full-body room sprites get dedicated haunted art.

### 3.6 Portrait framing (so swapping speakers doesn't jump)
- Square canvas, 1024×1024 master, transparent.
- **Eye line at 38% from the top** for everyone, Wisp included.
- Head and upper body fill about 85% of the canvas height, with the tail curl visible at the lower right. Tall hats may touch the top edge.
- Turned about 15° toward screen left, where the dialogue text sits.

---

## 4. Line-up and heights

Unit: **Wisp = 1.0**, ear tips to the bottom of the tail curl. Heights include hats and hair but not held props. (LORE.md sizes Wisp at about 60% of a ghost. That matches Pip, the smallest human ghost; the adults are bigger again.)

```
Doorkeeper  ████████████████████████████  2.8
Musician    ██████████████████████████    2.6
Lady        █████████████████████████     2.5
Scholar     ███████████████████████       2.3
Cook        ███████████████████           1.9
Gardener    █████████████████             1.7
Pip         ██████████████                1.4
Wisp        ██████████                    1.0
```

| Character | Height | Width (widest) | Notes |
|---|---|---|---|
| Doorkeeper | 2.8 | 1.1 | Tallest (STORY.md and LORE.md agree). Narrow and upright like a door. The cap adds 0.3. |
| Musician | 2.6 | 0.9 | Slimmest. The coat-tails add length at the bottom. |
| Lady | 2.5 | 1.4 | Shoulder puffs and bell skirt give her the most presence in a group. |
| Scholar | 2.3 | 1.0 | Leans forward, so she reads shorter. A book stack adds up to 0.4. |
| Cook | 1.9 | 1.6 | Widest body (STORY.md and LORE.md agree: "roundest, widest"). |
| Gardener | 1.7 | 1.8 with brim | Short and squat; the hat brim is the widest shape in the cast. |
| Pip | 1.4 | 0.9 | Small, big-headed, often upside down. The bow adds 0.2 to one side. |
| Wisp | 1.0 | 0.9 | Smallest. |

**Finale ring (Ballroom).** STORY.md has the ghosts dance "in a slow ring". For the ending card's group shot, left to right: Gardener, Cook, Doorkeeper, **Lady (centre, slightly forward, holding Pip's hand)**, Pip, Musician, Scholar. Wisp sits in front, centre. Tall and short alternate so the silhouettes interlock, and the warm colours (apricot, gold, pink) spread out instead of clumping.

**In-room scale:** the room view draws the ghost at 0.7 of the placeholder (`room_view.gd`). When real art lands, scale each full-body sprite by this table so the Doorkeeper fills the foyer doorway and Pip looks small among her toys.

---

## 5. The player: the unseen heir

- **Who [branch]:** a distant relative of Pip's. Pip grew up, grew old and wrote the letter signed "P." that brought you. The Lady sees it at once: "you have her eyes, I think" [branch]. The exact relation (great-grandchild, great-niece or nephew) is **[DECIDE]** in STORY.md; this bible never needs it.
- **Never seen.** No avatar, no hands, no name entry. Ghosts look straight at the camera when they speak to you.
- **Gender-neutral, always.** No "sir/madam", "lad/lass", "Mr/Ms", "he/she". Write "you". (LORE.md's Doorkeeper uses titles like "Madam" for *other* people, which is fine; never for the player.)
- **Every character has their own name for the player**, which is a cheap way to give each voice personality:

| Speaker | Calls the player | Notes |
|---|---|---|
| Wisp | nothing in particular at first; "partner" once trust grows (from the Library on) | LORE.md: no "human!" spam; "clever human" only as a rare joke |
| Doorkeeper | "young one" | [canon] |
| Cook | "dear" | [canon]. "Pet" when she's moved. |
| Scholar | "dear reader" | She treats everyone as a library patron. |
| Musician | "my audience" | Builds on his [branch] greeting "an audience, at last". Later "my friend". |
| Pip | "New Person", then "cousin" | Pip has worked out you're family before anyone tells her **[RECONCILE]**. |
| Gardener | "sprout" | Gruff affection, used only for people he likes. |
| Lady | "dear" [branch], and at the very end "my dear relative" | STORY.md's phrasing. |

---

## 6. Wisp, the ghost cat (mascot)

### Name
**Wisp** [canon]: "a wisp of a cat" (LORE.md), and her smoke-curl tail. Pip named her **[RECONCILE]**. Every other ghost calls her something sillier (see the name thread below).

**Pronoun:** she (STORY.md and LORE.md agree). Keep player-facing lines pronoun-free where possible.

### Hook
Pip's kitten, who waited by the front door for fifty years for her girl to come home, and was more right than she knew.

### Personality
- **Chatty:** "fifty years of saved-up talking" (LORE.md). Comments on everything; first into every room.
- **Bravely cheerful.** She keeps everyone's spirits up, partly so nobody notices how much she misses Pip.
- **A bit dramatic and a bit vain.** Proud of her job, her ear tips and her one battle scar.
- **Loyal.** "We" and "let's" from the very first line. She's your partner, not a quest-giver.
- **Easily distracted** by moths, dust bunnies and sunbeams.

### What she loved about the house
Pip's bed, the biscuit tin where the Cook found her, sunny windowsills, the warm stone in front of the stove and the piano lid after the Musician played.

### What keeps her here
Wisp isn't tied to a room; she's tied to **a promise**. The night before the family left, Pip told her: *"Wait by the door. I'll come back."* **[RECONCILE]** So she waited at the door, the only ghost who roams the whole house, and never once looked upstairs, where Pip had been hiding all along (of course she was; she's Pip). That's what makes the Nursery reunion land [branch: "Pip?! It's me, Wisp! Your kitten!"].

### Her arc (finale) **[RECONCILE]**
- **The bell.** A small silver bell on a scrap of Pip's faded pink hair ribbon. It has been silent for fifty years.
- In the Attic, the Lady reveals the letter-writer "P." was Pip. Wisp goes quiet for one line: *"She did come back. She just sent you."* (LORE.md lets Wisp have one quiet, sincere line in the Nursery, Attic and late game. This is the Attic one.)
- In the Ballroom, as the ghosts drift up and away, Pip turns back and asks Wisp to look after "our family" (you). **The bell rings for the first time.** The promise passes from Pip to the player. That's why Wisp is the one ghost who **stays** [branch], and it sets up future chapters with her as the guide.
- After the finale, her ear-tip glow burns slightly gold (`#F4C77B`). It's the only permanent change, and a quiet reward to see on the map.

### The name thread (a running gag across rooms) **[RECONCILE]**
Each freed ghost lets slip their own name for her. Wisp is mortified every time.

| Ghost | Their name for Wisp | Why |
|---|---|---|
| Doorkeeper | "the Inspector" | She sniffed every visitor's shoes before he let them in. |
| Cook | "Biscuit" | She was found in the biscuit tin (LORE.md). |
| Scholar | "Footnote" | Always asleep at the bottom of whatever page Hester was reading. |
| Musician | "Fermata" | She sat on the piano keys and held one note forever. |
| Pip | **"Wisp"** | The real one. Pip named her, and in the Nursery Wisp finally gets called by her proper name. |
| Gardener | "That Blasted Cat" | She slept in his rose bed. He never once moved her. |
| Lady | "Pip's shadow" | Wherever Pip was, Wisp was. |

### Running gags
- **She tries to knock things off shelves and her paw goes straight through.** Every time. "I was *testing* it. It passed."
- **Cat puns, rationed:** about one line in four, never two in a row (LORE.md's rule). [canon] "Purr-fect!", "Pawsitively lovely!"
- **Scared of the Crumblins**, despite being a cat. And a ghost.
- **The battle of the knitted mouse:** a tiny notch in her left ear (LORE.md), which she says came from "a fierce struggle". It was Pip's knitted mouse.
- Claims she "doesn't need" naps, and is found asleep on the warmest restored item in every room.

### Voice guide
- Short bubbles of 3–12 words (LORE.md), with exclamation marks but never two in a row.
- "Mrrow!" when excited, "Ooh" when impressed, "Hmm..." when thinking.
- Favourite words: **cozy, sparkly, fancy, ooh, let's, purr-fect**; she also likes talking about naps, cream and fish (LORE.md).
- Forward-looking: "Let's...", "Next we...", "Look!"
- She **never blames the player** for losing a puzzle; she blames the puzzle.

**Sample lines**
- Greeting [canon]: "Mrrow! You must be the new owner. I'm Wisp. I've been waiting fifty years for someone to open that door."
- Mid-restoration: "Ooh, the chandelier! Hold still, I want to see my reflection. ...Right. Ghost. Still fancy."
- Finale **[RECONCILE]**: "Did you hear that? My bell. Fifty years, and it picked *now*." / "I'm staying, partner. Pip said to look after the family. That's you."

**More Wisp lines** (LORE.md has the full voice pack of about 150 lines; these fill a few gaps)
| Moment | Line |
|---|---|
| Out of stars | "Out of stars! Puzzle time. I'll supervise. Loudly." |
| Before Potion Sort | "Pour carefully. Last time I poured right through the bottle." |
| Before Séance | "One ghost per row, column and room. We're very particular." |
| Before Cursed Vines | "Snip them in the right order. The Gardener will be *so* jealous." |
| After a loss | "That puzzle cheated. I saw it. Again?" |
| Perfect win | "Not one slip! I'd purr, but I'm busy being impressed." |
| Tapping Wisp | "I'm not napping. I'm resting my eyes. Professionally." |

### Visual design (for artists and AI)
- **Silhouette: the cat-loaf.** A round, slightly squashed body, rounder than any human ghost, with two upright triangular ears (lilac inside, per LORE.md). The back half **thins into one curling wisp of smoke** that ends in a soft puff, curling right. Two tiny bean paws at the front, usually tucked.
- **Size:** 1.0 (the unit).
- **Glow:** mint `#A8F0E0`, outline `#4FB8A6`. This is also the UI accent (`UiTheme.MINT`); keep them the same hex.
- **Ear tips** flicker faintly like candle flames, in lighter mint `#DDFBF4`. A **tiny notch in the left ear**.
- **Whiskers:** three thin wisps of light per side, drifting like smoke, never stiff lines.
- **Face:** the shared eye rule, plus the tiny lilac triangle nose and a small "w"-shaped cat mouth.
- **Keepsake:** a **scrap of faded pink ribbon** (`#E8A3BF`, a faded version of Pip's bow pink) tied at the neck in a small bow, with a **small round silver bell** (`#D8DCE6`; tarnished `#9EA3AE` with a dark slot). The bell is the one solid object. **Gold and ringing only in the finale.**
- **Chest mark:** a small, lighter, star-shaped patch of glow on her chest, her one "marking". It helps her read as a cat, not a ghost with ears.
- No haunted state: she's the one light that never went out.

**Expression sheet**
| File id | Description |
|---|---|
| `neutral` | sitting loaf, eyes open, "w" mouth, ears up, tail curled |
| `happy` | eyes closed in upside-down U shapes, mouth open, paws up, tail swishing (LORE's "spin when cheering" is the animated version) |
| `sad` | ears flat out to the sides, eyes down, smoke tail drooping straight |
| `surprised` | puffed up 10% bigger, ears straight up, eyes wide and round, tail bristled |
| `thinking` | head tilted, one paw at the chin, eyes up and to the side, tail curled into a "?" (LORE.md's "curious" pose) |
| `purrfect` (signature) | eyes squeezed shut and content, "w" mouth, paws tucked, little sparkles and a tiny purr squiggle |

---

## 7. The Doorkeeper: Grand Foyer

### Name **[DECIDE]**
1. **Mr. Percival Latchford** (recommended): "Latch" is a quiet door pun, and the Cook calls him "Percy", which he pretends to hate.
2. Mr. Hollis (LORE.md's pick): short and dignified.
3. Mr. Edmund Keyes.

### Hook
A stern, upright porter who kept the front door for forty years [canon], and is still on duty because the Lady's last order was "Don't lock up yet" (LORE.md).

### Personality
- **Dutiful.** Routines are how he shows love: the door at seven sharp, the clock wound every Sunday.
- **Stern on the outside.** Short sentences, "Hmph.", and never a compliment above "adequate".
- **Proud** of the entrance hall, "the face of the house".
- **Secretly sentimental.** He has kept a peppermint in his coat pocket for every visiting child for forty years.
- **Formal.** He announces every arrival out loud, including Wisp and the post.

### What he loved about the house
The moment the front door swung open on a guest, and the grandfather clock's chime filling the hall.

### What keeps him from resting
He's still holding the door for the Lady (LORE.md), and a house with a stuck door, a stopped clock and a crooked portrait is "not receiving". (Tasks: *Fix the front door*, *Restore the grandfather clock*, *Hang the family portrait*.)

### When freed
He stands straight for the first time in fifty years and hears the clock tick ([canon] "The door shines, the clock ticks..."). The pink-thread button glints. He gives the player one small, stiff bow, the most emotion he has ever shown in public.

### Relationships
- **Lady:** he opened the door to her family before she was born and still thinks of her as "Miss [first name]". Protective and fatherly, and he would never say so.
- **Cook:** forty years of fond rivalry: she feeds him, he steals her biscuits (LORE.md), and he complains about flour on his floor.
- **Pip:** hides his keys (STORY.md, LORE.md). He always finds them and pretends it took an hour. **Pip sewed his loose button back on with her pink thread**, crooked. He has never replaced it. **[RECONCILE]**
- **Wisp:** "the Inspector". He considered her a colleague.

### Running gag
**He announces everything**, as if at a grand party: "The heir, arriving!", "The cat, departing!", "A spider... *leaving*, if it knows what's good for it."

### Voice guide
- Short, clipped and formal. Full stops, not exclamation marks. "Hmph." as punctuation. Times to the minute (LORE.md).
- Favourite words: **proper, sharp, mind, in my day, adequate, the house**.
- Talks about rules when he means feelings.
- Calls the player "young one" [canon].

**Sample lines**
- Greeting [canon]: "Hmph. Another visitor. Mind the cobwebs, and wipe your feet. Not that anyone has in fifty years."
- Mid-restoration: "The staircase creaks in the correct key again. That is a compliment, young one. Do not let it go to your head."
- Freed [canon]: "The door shines, the clock ticks... I kept this entrance for forty years. It looks the way it did on my first day." / "Thank you, young one. The Cook has been waiting in the kitchen. She was always the first one awake."

**Line bank (star milestones and taps)**
| Moment | Line |
|---|---|
| 25% | "The cobwebs are gone. I shall stop pretending they were decorative." |
| 50% | "A rug. In my hall. ...It is adequate. Do not tell the Cook I said so." |
| 75% | "The portrait hangs straight. Three fingers above the panelling, as it should. I checked twice." |
| Tap (haunted) | "Do not lean on the banister. It is held together by habit." |
| Tap (haunted) | "The clock stopped at one minute to midnight. I have not had the heart to look at it since." (LORE.md: his log ends at 11:59) |
| Wisp's name slips | "Even the Inspector approves. Hmph. She always did have standards." |

### Visual design
- **Silhouette: the arched door.** A tall, narrow, upright body with a rounded-arch top like a door frame and parallel straight sides that taper only at the bottom. A **peaked porter's cap** with a flat brim sits on top. A **big ring of keys** (ghost-matter) bulges at one hip.
- **Size:** 2.8, the tallest.
- **Glow:** pewter `#C5CCD6` (a cool neutral, the only grey ghost); outline `#6D7888`. The cap is the deepest tint of his colour, reading as dark navy-slate (`#3B4A6B`), which matches the navy cap on the placeholder. The cap band is lamp gold.
- **Costume (Edwardian hall porter):** a long frock coat drawn as a vertical seam with a **double row of buttons**; a high wing collar; a pocket-watch chain.
- **Face:** **bushy white brows** and a **large drooping white walrus moustache** with mutton-chop whiskers, which bristles when he's annoyed. Eyes a little narrower than the cast default.
- **Keepsake:** **one brass coat button sewn on with crooked pink thread** (LORE.md's memento), in lamp gold `#F4C77B` with pink `#F08AB4` thread. It's the only warm colour on him, and it shows Pip's love right on his chest. It's tarnished while haunted and gleams when freed.
- **Haunted:** slumped like a door off one hinge, cap tipped over his eyes, keys hanging slack.
- **Freed:** ramrod straight, cap set square, the button glinting. **You only know he's smiling because the moustache lifts at the corners.**

**Expression sheet**
| File id | Description |
|---|---|
| `neutral` | upright, hands behind back, moustache level |
| `happy` | moustache lifted at both ends, eyes crinkled, small bow |
| `sad` | cap brim lowered over his eyes, moustache drooping |
| `surprised` | brows shoot up, cap lifts off his head, moustache puffs out |
| `thinking` | checking his pocket watch, one brow raised (LORE.md's idle) |
| `hmph` (signature) | eyes closed, chin up, arms folded, moustache bristling, a small puff of dust |

---

## 8. The Cook: Kitchen

### Name **[DECIDE]**
1. **Mrs. Mabel Honeycutt** (recommended; LORE.md picked "Mrs. Honeycutt" too, so both docs already agree on the surname).
2. Martha "Mattie" Bramble.
3. Nell Puddingham.

### Hook
A bustling, beaming cook who hasn't fed anyone in fifty years and can't wait to start again, beginning with you.

### Personality
- **Nurturing.** Her answer to every feeling is a snack. "Bossy-loving" (LORE.md).
- **Bustling and chatty.** Long, run-on sentences while she works.
- **Early riser.** "She was always the first one awake." [canon]
- **The house confidante.** Everyone talked to her over tea, which is how she knows about the Lady's diary [canon].
- **Unflappable** in a crisis, very flappable about a soggy crust.

### What she loved about the house
The kitchen at five in the morning: the stove ticking, bread rising, the whole house asleep, and knowing she'd soon feed every one of them.

### What keeps her from resting
A cold stove and nobody to feed ([canon] "Do you know how long it's been since I fed anyone?"). (Tasks: *Fix the old stove*, *Bake fresh bread*.)

### When freed
[canon] "Fresh bread, a warm stove... it smells like home again." Her apricot glow warms toward gold at the edges, the flour smudge on her cheek sparkles, and she tries one last time to hand the player a bun. It passes through their hands, and she laughs.

### Relationships
- **Lady:** the Lady crept down at night for bread and jam and long talks. The Cook is first to mention the diary [canon].
- **Doorkeeper:** "Percy". Forty years of feeding him while he grumbles about crumbs.
- **Gardener:** he supplies her honey (LORE.md); they bicker about vegetables ("Your carrots are crooked." "Your soup is crooked.").
- **Pip:** jam tarts, and Pip's first ever "help" in the kitchen (a flour cloud).
- **Wisp:** "Biscuit". She found the kitten curled up in her biscuit tin (LORE.md).
- **Her sister by the sea** (LORE.md), offstage, the one she meant to move in with.

### Running gags
- **She offers food to everyone, including ghosts, who can't eat**, and she's surprised every time.
- **She measures time in loaves:** "That was three loaves ago." "Fifty years? That's... a terrible lot of loaves."
- [canon] "Crumblins don't count, dear." The Crumblins are her nemesis (they're shooed out kindly; see §14).

### Voice guide
- Warm and bustling: run-on sentences joined with commas and "and". "Oh!", "Goodness!", "Now then".
- Calls the player "dear" [canon], and "pet" when moved. Capital-letter orders now and then (LORE.md): "Eat it SITTING DOWN."
- Favourite words: **dear, lovely, a nice cup of, proper meal, warm, crumbs**.
- Food metaphors for everything. A hard puzzle is "a tough crust".

**Sample lines**
- Greeting [canon]: "Oh! A living person! Do you know how long it's been since I fed anyone? Rats don't count, dear."
- Mid-restoration: "The stove's coughing back to life! Sit down, dear, I'll make you a... oh. Ghost hands. Pretend there's a scone."
- Freed [canon]: "Fresh bread, a warm stove... it smells like home again. Thank you, dear, truly." / "Before I go: the Lady of the House kept a diary in the attic. Something happened the night the doors were sealed..."

**Line bank**
| Moment | Line |
|---|---|
| 25% | "Rats out, window open! Now we can breathe. Well, you can. I'll supervise." |
| 50% | "Pots polished! I can see my face in that copper. Bit see-through. Still lovely." |
| 75% | "Chairs! A table with chairs is just a table that's expecting company." |
| Tap (haunted) | "If you find a wooden spoon about the house, it's mine. Pip will deny everything." |
| Tap (haunted) | "Fifty years. That's... oh, that's a terrible lot of loaves." |
| Wisp's name slips | "Biscuit! There you are! ...Oh, don't make that face. You were in my biscuit tin. It stuck." |

### Visual design
- **Silhouette: the cottage loaf.** A big round lower body with a smaller round "head" stacked slightly off-centre, like the bread. A **puffy mob cap** on top like a risen soufflé. A **wooden spoon** (ghost-matter) breaks the outline.
- **Size:** 1.9 tall, 1.6 wide, the widest body.
- **Glow:** apricot `#FFC49E`; outline `#D9865A`.
- **Costume:** a frilled mob cap **[DECIDE: mob cap vs chef's toque; see §20]**; a long bib apron (a lighter panel down the front); sleeves pushed up into puffs; **a flour smudge** on one cheek (LORE.md has it on her nose, which she doesn't have, so the cheek it is); round cheeks with a warm brick-red flush (LORE.md's "brick-red cheeks").
- **Face:** the roundest cheeks in the cast; eyes set a little lower so her face feels full and kind.
- **Keepsake:** a **brick-red polka-dot kerchief** knotted at her neck (`#C8553D` with cream `#F6EEDC` dots). Grey while haunted, bright red when freed. (Her album memento is the **biscuit tin**, in LORE.md.)
- **Haunted:** cap deflated like a fallen soufflé, spoon hanging, looking into an empty pot.
- **Freed:** cap risen, spoon raised like a baton, a curl of warm "steam" glow off her shoulders.

**Expression sheet**
| File id | Description |
|---|---|
| `neutral` | hands clasped over apron, warm half-smile |
| `happy` | eyes closed in crescents, huge open smile, spoon raised, cap bouncing |
| `sad` | cap deflated, looking into an empty pot, mouth a small wobble |
| `surprised` | hands to cheeks, mouth an "O", cap popped straight up |
| `thinking` | tasting from the spoon, eyes up, considering the seasoning (LORE.md's idle) |
| `offering` (signature) | leaning toward the viewer, beaming, holding out a steaming bun in both hands |

---

## 9. The Scholar: Library

### Name **[DECIDE]**
1. **Miss Hester Inkwell** (recommended).
2. Miss Quill (LORE.md's pick).
3. Miss Ottoline Marchbank.

**Gender [DECIDE, the docs disagree]:** canon lines never say. **STORY.md** says "lost *his* place"; **LORE.md** writes her as "she". I recommend **she**: it balances the cast at three women (Cook, Scholar, Lady), three men (Doorkeeper, Musician, Gardener) and Pip, and it avoids the absent-minded-professor stereotype. If male: Mr. Cornelius Fennimore.

### Hook
The family archivist, who lost her place cataloguing the Lady's letters fifty years ago [canon] and has been "lost in a paragraph" ever since (LORE.md).

### Personality
- **Absent-minded** [GDD]. Her spectacles are on her head whenever she looks for them.
- **Brilliant and digressive.** Every answer comes with footnotes.
- **Precise about the wrong things.** She knows a book's shelf mark but not what day it is.
- **Kind and shy.** Better with books than people, but very warm once she trusts you.
- **A stickler for library rules** ([canon] "And do return the books on time.").

### What she loved about the house
The library at dusk: the reading lamp on, the round window full of stars, Pip at her elbow as "assistant" (LORE.md), learning to read and stargaze.

### What keeps her from resting
A catalogue with a hole in it. She was filing the Lady's letters when the night of the ball came, and she can't remember the last letter ([canon] "I seem to have lost my place."). In LORE.md's side-story she also can't bring herself to write the last chapter of the house history. Putting every book back brings the memory back. (Tasks: *Pick up fallen books*, *Mend the bookshelves*, *Fix the writing desk*.)

### When freed
[canon] "Every book back on its shelf. Now I remember: the Lady's last letter was to the Musician." Her pencils settle neatly into her bun, her spectacles finally go on her nose, and for the first time in the game she sees clearly.

### Relationships
- **Lady:** her friend and employer. She wrote the Lady's letters out fair, so she knows the Lady's heart, but she's too discreet to say much.
- **Musician:** they argued for years about whether music is a language (both right). She files his compositions under "Correspondence, Untitled".
- **Pip:** taught Pip to read and stargaze (LORE.md); still slightly cross that Pip used the dictionary as a sledge.
- **Gardener:** argues with him about Latin plant names (LORE.md). She calls him "Mr. Thornbury, *Rosa grumpiensis*".
- **Wisp:** "Footnote".

### Running gags
- **"Shh!"** [canon]. She shushes things that make no sound: moonlight, a moth, the player's thoughts.
- **Footnotes and shelf marks:** "The floor! Oak, herringbone. (See also: *Floors, Neglected*.)"
- **Library fines** for absurd things: "That's a fine for overdue curiosity. Payable in stars."
- **Loses her thread mid-sentence** (LORE.md), then finds it three lines later.

### Voice guide
- Precise and polite, with parentheses and asides. Begins with "Ah," or "Now," and trails off with "...well."
- Favourite words: **fascinating, strictly speaking, catalogue, see also, marvellous, overdue**.
- Explains things nobody asked about, then apologises.
- Calls the player "dear reader".

**Sample lines**
- Greeting [canon]: "Shh! Oh, a visitor. Forgive the mess. I was cataloguing the Lady's letters when... well. I seem to have lost my place. For fifty years."
- Mid-restoration: "The candelabra is lit! Marvellous. Now I can see I've been reading this page upside down. For some decades. Hm."
- Freed [canon]: "Every book back on its shelf. Now I remember: the Lady's last letter was to the Musician. She asked him to play one final song." / "Whatever happened that night, he saw it. Find him in the music room. And do return the books on time."

**Line bank**
| Moment | Line |
|---|---|
| 25% | "The floor! I'd quite forgotten we had one. (Oak. Herringbone. See also: *Floors, Neglected*.)" |
| 50% | "The star chart is up. Pip and I named every star from that window. Pip named most of them 'Wisp'." |
| 75% | "A rolling ladder! Strictly speaking, I can float. But it's the *principle*." |
| Tap (haunted) | "Has anyone seen my spectacles? ...Don't say it. On my head. I know. I always know." |
| Tap (haunted) | "Shh! Sorry. Habit. You weren't being loud. The dust was." |
| Wisp's name slips | "Footnote! Oh, she hates that. Always asleep at the bottom of my page, you see." |

### Visual design
- **Silhouette: the question mark.** A slim body with a **forward lean and a curled-over top**, always peering at a page. A **messy bun stabbed with two pencils and a quill** sticking out at angles. A **tall, wobbly stack of books** (3–5) in her arms. (LORE.md's version has 2–3 small books orbiting her. That's a lovely **idle animation** on top of this pose, so use both.)
- **Size:** 2.3, plus up to 0.4 of books.
- **Glow:** lilac `#C9B6FF`; outline `#8A72D9` **[DECIDE: if the Lady is lilac, as in LORE.md, the Scholar moves to a parchment-teal `#A9E4E8`; see §20]**.
- **Costume:** a high-necked blouse with a small ruffle and modest puffed sleeves; a long skirt band fading into the tail; an ink dot on one cheek and ink on one mitten tip.
- **Face:** big eyes behind **round spectacles**, which magnify them slightly. Thin, expressive brows.
- **Keepsake:** **gold-rimmed round spectacles** in lamp gold `#F4C77B` (STORY.md and LORE.md both give her round spectacles). Haunted, they're pushed up on her head, tarnished and forgotten. **Freed, they're on her face and glinting.** (Album memento: the bookmark, in LORE.md.)
- **Haunted:** books slipping, loose pages drifting, staring at a blank page.
- **Freed:** books neatly stacked, one open with a few small floating letters rising like sparkles.

**Expression sheet**
| File id | Description |
|---|---|
| `neutral` | peering over her spectacles, book held open |
| `happy` | hugging her book stack, eyes closed, delighted |
| `sad` | staring at a blank page, a pencil drooping out of her bun |
| `surprised` | books flying up, spectacles sliding down |
| `thinking` | pencil tapping her chin, eyes up, mouth pursed to one side |
| `eureka` (signature) | one mitten raised high, spectacles glinting, a book flying open behind her with light pouring out |

---

## 10. The Musician: Music Room

> [branch]: he sits at "this silent piano"; "She liked her waltzes slow, so nobody ever had to hurry"; the Midsummer Ball; at midnight he was to play "our final song", but the Lady slipped away before the first note; he plays it at last in the Ballroom finale. LORE.md: he was the Lady's music master when she was a girl, then her oldest friend; he wrote her thirty Midsummer waltzes, and No. 31 has no ending.

### Name **[DECIDE]**
1. **Mr. Lucien Vale** (recommended). *Vale* is Latin for "farewell", a quiet nod to the final song that nobody has to notice.
2. Maestro Lark (LORE.md's pick).
3. Mr. Sebastian Fairweather.

### Hook
An elegant, melancholy pianist and composer who has sat at a silent piano for fifty years, waiting to finish the one song he never got to play.

### Personality
- **Elegant and dramatic.** Every sigh is performed; he drapes himself over furniture.
- **Melancholic** [GDD], with a dry wit about it.
- **Unhurried.** "Nobody ever had to hurry" [branch] is how he lives.
- **Gentle.** The one most likely to notice when someone else is sad.
- **A perfectionist.** He won't play until the room is right.

### What he loved about the house
Teaching the Lady scales as a girl, playing at every Midsummer Ball, and how the whole house went quiet to listen.

### What keeps him from resting
**The song.** Waltz No. 31 has no ending (LORE.md), the piano is silent, and the Lady never heard it [branch]. Restoring the Music Room gives him back his music, but he **saves the final song for the Ballroom** [branch: he plays it in the finale].

### When freed
[branch] "Listen to that. Every string in tune again." His glow brightens from dusky blue to bright cornflower, his two coat-tails lift and swirl like a conductor's flourish, and small notes of light drift off his fingertips.

### Relationships
- **Lady:** her music master, then her oldest and dearest friend (LORE.md). **A lifelong friendship, not a romance.** The Lady has a husband offstage (STORY.md), and this keeps it simple for all ages. At the finale he plays and she dances with Pip.
- **Pip:** gave baby Pip a music box (LORE.md). Pip hid his metronome. He wrote an entire sonata about it called *Larceny in G*.
- **Scholar:** sparring partner on "is music a language?". She secretly keeps all his sheet music.
- **Doorkeeper:** pretends not to like music, but taps his tail in perfect time.
- **Wisp:** "Fermata", because she sat on the piano keys and held one note forever.

### Running gags
- **He composes a sad little song about everything**, even a dusty doily ("Ode to a Wobbly Stool, in D minor").
- **He speaks in tempo markings:** "Adagio, please." "That went rather *crescendo*."
- **He conducts music nobody else can hear** (LORE.md's idle).
- His fringe falls over one eye, and he flicks it back at dramatic moments.

### Voice guide
- Languid and poetic, with ellipses and gentle irony about his own drama. Few exclamation marks (LORE.md).
- Opens with "Ah..." and a sigh.
- Favourite words: **ah, exquisite, adagio, a minor key, unhurried, a rest** (the musical rest is his word for peace).
- **His theme line** (save it for one important moment, for example the finale goodbye): "A rest is part of the music, you know."
- Calls the player "my audience", later "my friend".

**Sample lines**
- Greeting [branch]: "Ah... an audience, at last. Forgive me for not standing. I've sat at this silent piano for fifty years, and not one note will play."
- Mid-restoration: "The curtains are open. Moonlight on the keys... if that isn't a minor chord, I've never heard one."
- Freed [branch]: "Listen to that. Every string in tune again. She liked her waltzes slow, so nobody ever had to hurry."

**Line bank**
| Moment | Line |
|---|---|
| 25% | "The dust sheets are off. Exquisite. Now, if the room could also *stop wheezing*..." |
| 50% | "The piano lid opens! Let me just... no. Not yet. The room isn't quite ready. Neither am I." |
| 75% | "Thirty waltzes I wrote her. The thirty-first is still waiting for its last bars." |
| Tap (haunted) | "I've written a nocturne for that cobweb. It's very short. Mostly silence." |
| Tap (haunted) | "Adagio, my audience. Fifty years of waiting; another minute won't hurt." |
| Finale goodbye **[RECONCILE]** | "There. Finished, at last. A rest is part of the music, you know. I think I'm ready for mine." |
| Wisp's name slips | "Fermata! Still the only critic who ever sat on my keys." |

### Visual design
- **Silhouette: the tuning fork.** A **tall, slim, elongated teardrop** with a slight S-curve sway, splitting at the bottom into **two long tails** (his swallow-tail coat). **He is the only ghost with two tails.** His arms are often raised in a conducting or playing gesture, a strong readable shape.
- **Size:** 2.6, the slimmest.
- **Glow:** cornflower `#9FB8FF`; outline `#5F79D6`. Haunted it's a dusky blue-grey.
- **Costume:** a tailcoat with a deep V front and waistcoat line; **a big soft bow tie** (STORY.md and LORE.md give him a bow tie; draw it floppy and generous, like a silk cravat, in the deepest tint of his blue, reading as near-black navy); longish swept hair with **a lock falling over one eye**.
- **Face:** eyes slightly heavy-lidded even when freed (romantic, not sleepy); long elegant brows. Eyes closed when listening (LORE.md).
- **Keepsake:** **the score of the final song**: a few cream `#F6EEDC` pages tied with a gold `#F4C77B` ribbon, held to his chest or tucked under one arm. Haunted, it's grey and the last page is blank. Freed, it's warm cream with small notes glowing on the pages. (Album memento: the tuning fork, in LORE.md.)
- **Optional effect (LORE.md):** faint sound-rings when he speaks, drawn in his cornflower, not lilac, so they stay his colour.
- **Haunted:** slumped at an unseen piano, mittens resting on silent keys, both tails drooping in a limp pool.
- **Freed:** upright and swaying, conducting with one mitten, both tails curling into matching spirals, notes of light drifting around.

**Expression sheet**
| File id | Description |
|---|---|
| `neutral` | score under one arm, polite half-bow, faint wistful smile |
| `happy` | rare full smile, one mitten raised in a flourish, fringe flicked back |
| `sad` | head turned away, mitten over his eyes, fringe hiding his face, score hugged to his chest |
| `surprised` | both mittens up, both tails puffed out, fringe blown back |
| `thinking` | a pencil tapped to his chin, eyes up, humming (one small note floating) |
| `lost_in_music` (signature) | eyes closed, head tilted, both mittens playing an invisible keyboard in the air, swaying, notes of light spiralling up |

---

## 11. The Child, Pip: Nursery

> [branch]: Pip is the Lady's daughter, seven and three quarters (LORE.md), Wisp's person. She hid "Mama's attic key" in the garden fountain so the family couldn't finish packing. She's "older than I look": she grew up far away, grew old and wrote the letter signed "P." that brought you. Her ghost is a little girl because ghosts look the way they were happiest.

### Name
**Pip** [branch]. LORE.md's alternatives are Posy and Poppy (all three keep the "P." of the letter). Whether Pip is short for something is never said.

### Hook
A giggling, upside-down little girl who hid her mother's key so her family would never have to leave, and who, much later, sent you home in her place.

### Personality
- **Playful and mischievous** [GDD]: "the best hider in the house" (LORE.md).
- **Fast and fidgety.** Never still, often upside down, talking in tumbling questions.
- **Fiercely loving.** Everything she did that night, she did so nobody would have to go.
- **Sorry, in a small way** ([branch] "Then the vines came, and... well. Sorry.").
- **Perfectly sensible logic for a seven-year-old** (LORE.md): "Boxes are for hiding things, not for taking them away."

### What Pip loved about the house
Hide-and-seek in a house with a hundred hiding places, her bears and the stars on her ceiling [branch], piggyback rides in the garden [branch], and waltzing in the ballroom standing on her mother's shoes **[RECONCILE]**.

### What keeps Pip from resting
The nursery is shut up, the toys are broken, nobody has played in fifty years, and she feels responsible for the key, the vines and everyone stuck (LORE.md). Freeing her is forgiving her.

### When freed
She stops moving: for one moment she hovers still and right-way-up, smiling, before a delighted loop-the-loop. Every toy in the nursery gives a tiny wobble, as if waving.

### Relationships
- **Lady:** her mama. The Lady's first words in the Attic are "Pip, is that you?" [branch]. In the finale ring, they hold hands.
- **Wisp:** her kitten [branch]. Pip named her. Their reunion is the warmest moment of the middle game.
- **Gardener:** her piggyback horse [branch]. He named a rose after her and won't admit it (LORE.md).
- **Scholar:** Pip was her "assistant" (LORE.md) and learned to read in the library.
- **Doorkeeper:** she hid his keys and sewed his loose button back on with pink thread **[RECONCILE]**.
- **Musician:** he gave her a music box as a baby (LORE.md); she hid his metronome.
- **Everyone:** she hides everyone's things.

### Running gags
- **Pip hides things in the UI.** In the nursery, Wisp's cheer sometimes comes from behind the toy chest, or a placed item does a tiny peekaboo wobble. It's cheap to make and very memorable.
- **Jokes she explains**, with parentheses (LORE.md): [branch] "Mind the toys, everyone. They bite. (They don't.)"
- **Proud of her age:** "seven and three quarters".
- **Counting:** "One, two, lots, ninety-nine, a hundred! Ready or not!"

### Voice guide
- Fast, breathless, run-on with "and" and "and". Three questions at once.
- Phonetic spelling only in her *writing* (OUR HOWSE, SEKRET), never in her speech (LORE.md).
- Favourite words: **ready or not, bet you can't, secret, best, Mama**.
- She never says anything sad directly. When she's sad, her sentences just get shorter.
- Calls the player "New Person", then "cousin".

**Sample lines**
- Greeting [branch]: "Hee hee! You found the door, but can you find ME? ...Oh. You're not playing. Fine. Hello! I'm Pip."
- Mid-restoration: "You found my rocking horse! That's one. I hid ninety-nine things. Or a hundred. I lost count at 'lots'."
- Freed [branch]: "So I hid Mama's attic key where nobody would ever find it: in the garden fountain! Then the vines came, and... well. Sorry."

**Line bank**
| Moment | Line |
|---|---|
| 25% | "The window's open! Now the moon can come and play too." |
| 50% | "The music box works! Shh, it's Mama's waltz. One-two-three, one-two-three!" |
| 75% | "Bears, blocks, my top... you're splendiferous at finding things. Almost as good as me at hiding them." |
| Tap (haunted) | "Bet you can't find me! ...I'm right here. You found me. That's not fair, I wasn't ready." |
| Tap (haunted) | "Is fifty years more than a hundred? It feels like more than a hundred." |
| To the player **[RECONCILE]** | "You've got a face like ours. Are you a cousin? You're a cousin. I've decided." |

### Visual design
- **Silhouette: a bouncing bean with a big side bow.** A small, round, bean-shaped body with **big head proportions** (her face fills half the body). A **big pink hair bow** [branch] worn **to one side**, never centred, so it can't read as Wisp's ears. A **square sailor collar** flares in two points at the shoulders. Often drawn **tilted or upside down**, with the tail **curling in a springy coil**.
- **Size:** 1.4.
- **Glow:** bubblegum pink `#FFB3D4`; outline `#E0709F`. The **bow is the deep "Pip pink" `#F08AB4`** (the same hex as the placeholder bow), and Wisp's faded ribbon is a washed-out version of it.
- **Costume:** an Edwardian **sailor dress** with a big square collar, a stripe along the edge and a loose neckerchief tie; a bob of tousled hair; a pocket bulging with "treasures"; optionally **one sock** on the tip of her tail (LORE.md: "she hid the other").
- **Face:** the biggest eyes in the cast relative to the face. A permanent faint blush. A **gap-tooth grin** (a notch in the smile, never drawn teeth).
- **Keepsake:** her **knitted mouse**, a small, lumpy, cream-and-pink knitted toy with button eyes (the one that "bit" Wisp's ear, and LORE.md's memento for her). Grey and limp while haunted; when freed, bright and tucked under her arm.
- **Effect (LORE.md):** parts of her go extra see-through when she's "hiding". That's a shader trick on the same art.
- **Haunted:** curled up small in a corner, peeking over her coiled tail, the knitted mouse lying limp beside her.
- **Freed:** mid-cartwheel, bow bouncing, mouse held high, sparkles trailing in a loop.

**Expression sheet**
| File id | Description |
|---|---|
| `neutral` | right-way up for once, grinning, hands behind back hiding something |
| `happy` | upside down, laughing, eyes squeezed shut, bow flapping |
| `sad` | curled small around her coiled tail, eyes big and shiny, bow drooping |
| `surprised` | jumped halfway out of the frame, bow standing up, mouth a big "O" |
| `thinking` | mouth pushed to one side, eyes rolled up, one mitten on her cheek |
| `peekaboo` (signature) | both mittens over her eyes with one peeking through a gap, mischievous grin |

---

## 12. The Gardener: Garden

> [branch]: he has pulled "these blasted vines" for fifty years and they grow back twice as thick by morning; they "never grew from any seed of mine"; they crept from the attic window, "grew from a wish... a sad one"; he finds the attic key at the bottom of the fountain "right where young Pip said"; he gives "the best piggyback rides".

### Name **[DECIDE]**
1. **Mr. Ezra Thornbury** (recommended; LORE.md lists "Mr. Thornbury" as its second choice). The staff call him "Old Thorn"; Pip calls him "Grumps".
2. Old Rook (LORE.md's pick).
3. Mr. Albert "Bert" Mossop.

### Hook
A short, stubborn, grumbling old gardener who talks sweetly to his roses and rudely to people, and has waged a fifty-year war on vines that aren't even his.

### Personality
- **Grumpy** [GDD]. Complains about the weather, the soil, the cat, slugs and especially the vines.
- **Stubborn.** He has pulled the vines every single night for fifty years [branch].
- **Tender with growing things.** He names every plant and talks to it gently.
- **Proud and private.** He'd rather eat a slug than admit he's grateful.
- **Soft for Pip**, and only for Pip, in public.

### What he loved about the house
The rose garden in June, the smell of rain on hot stone, Pip on his shoulders, and the pink rose he bred and named after her (LORE.md), which he will deny.

### What keeps him from resting
**The vines** [branch] have strangled his garden, and no amount of pulling works, because they grew from a wish, not a seed. He can't rest until the garden blooms again. This ties straight into the **Cursed Vines** mini-game: once the Garden is open, Wisp's pre-game line can point at him.

### When freed
[branch] "Roses! Real roses, not those miserable purple tangles." The rosebud on his hat **opens into a pink rose**. He grumbles "Fine. *Fine.* Thank you," and then, very quietly, to the rose: "There you are, my lovely."

### Relationships
- **Lady:** he planted her garden when she was a girl. Gruff devotion.
- **Pip:** her "piggyback horse" [branch]; he named a rose "the Pip" (LORE.md).
- **Cook:** supplies her honey (LORE.md); there's a vegetable feud on top.
- **Scholar:** argues Latin plant names with her (LORE.md).
- **Doorkeeper:** boots on floors. Constantly.
- **Wisp:** "That Blasted Cat". She slept in his rose bed every day for years, and he never once moved her.

### Running gags
- **He talks to plants kindly and people rudely.** "Morning, Petunia, you're looking well. *You*, off the moss."
- **"Blasted vines"** [branch], said like an old enemy's name.
- **His eyebrows do all the acting.** They knot, rise, droop and occasionally seem to argue with each other.
- He yanks an invisible weed and glares at it (LORE.md's idle).

### Voice guide
- Short, gruff and plain-spoken. Grumbles in fragments: "Weeds. Everywhere. Typical."
- **No regional accent or dialect spelling.** It reads as mockery and is hard to localise. Use rhythm and word choice instead.
- His grunt: STORY.md and LORE.md give both him and the Doorkeeper "Hmph." I recommend **"Bah."** for the Gardener so the two voices stay distinct **[DECIDE]**.
- Favourite words: **blasted, typical, weeds, my lovely (plants only), sprout**.
- Calls the player "sprout": half insult, half compliment.

**Sample lines**
- Greeting [branch]: "Careful where you tread! Fifty years I've pulled these blasted vines, and they grow back twice as thick by morning."
- Mid-restoration: "Roses are breathing again. Don't tell 'em I was worried. They'll get ideas."
- Freed [branch]: "And look what was at the bottom of the fountain, right where young Pip said: the attic key. Go on up. She's been waiting longest of all."

**Line bank**
| Moment | Line |
|---|---|
| 25% | "Path's clear. You can walk without tripping on a vine. Bah. Don't get used to it." |
| 50% | "The fountain's running! Hear that? That's the garden saying 'about time'." |
| 75% | "Bees. Real bees. Haven't seen a bee in fifty years. Hello, you lot. Mind the roses." |
| Tap (haunted) | "Blasted vines. Every one of 'em. Personal, it is." |
| Tap (haunted) | "Don't step on Gertrude. She's a snowdrop. She's had a hard fifty years." |
| Wisp's name slips | "That Blasted Cat's in my roses again. ...Leave her. She likes it there." |

### Visual design
- **Silhouette: a flowerpot under a hat.** A squat body like an upturned flowerpot (wider at the shoulders, narrowing to the tail), under a **wide, battered straw sun hat** [branch], the widest shape in the cast. **Garden shears** (ghost-matter) in one mitten.
- **Size:** 1.7 tall, 1.8 wide with the brim.
- **Glow:** sage-leaf `#C6E59E`; outline `#7FA457`. The hat reads as straw: the warm tint `#D9B86A` of the placeholder is allowed as his one non-ghost-tint costume colour, because the hat is his silhouette.
- **Costume:** the straw hat with a frayed brim and a **leaf-green band** (`#6B8F4E`, per LORE.md); a collarless shirt with rolled sleeves; a waistcoat; a canvas apron with pockets full of seed packets; soil smudges (LORE.md).
- **Face:** **enormous white bushy brows** overhanging his eyes, so you often see only the highlights beneath. **No beard, no moustache**, so he never reads as the Doorkeeper.
- **Keepsake:** a **living rosebud** tucked in his hatband, leaf-green stem and pink bud (LORE.md has "a pink rose tucked in his hatband"). **It's the only living thing on any ghost; he's that good a gardener.** Haunted, it's wilted and grey-brown; **freed, it opens into a full pink rose**: "the Pip". (Album memento: the seed packet, in LORE.md.)
- **Haunted:** hat pulled down, shears drooping, glaring at a purple vine wrapped round his tail.
- **Freed:** hat pushed back, shears over his shoulder, eyebrows up, rose in bloom. It's the closest his face gets to a grin.

**Expression sheet**
| File id | Description |
|---|---|
| `neutral` | arms folded, eyebrows level, flat unimpressed mouth |
| `happy` | eyebrows lifted high, a small crooked smile, rose bouncing |
| `sad` | hat tipped over his eyes, rosebud wilted, shears hanging |
| `surprised` | eyebrows shot up into the brim, hat lifted, mouth open |
| `thinking` | rubbing his chin with the shears' handle, one brow up and one down |
| `grumble` (signature) | eyebrows knotted into one, cheeks puffed, arms crossed, a tiny puff of pollen (not steam) |

---

## 13. The Lady of the House: Attic, then Ballroom

> [branch]: in the Attic she's been "trying to read my diary for fifty years, but it's far too dark up here to see the page". The last page: *"We must leave the house tomorrow. I cannot bear for strangers to live in these rooms. I wish the house would sleep until our family comes home."* The house heard her. She never meant to keep everyone there. Pip wrote the letter. "You're family, dear. The house woke up for you." She asks you to open the ballroom and finish the ball. LORE.md: warm, graceful, quietly funny, "hopeless at endings", stubborn, loves very hard.

### Name **[DECIDE]** (STORY.md leaves it open)
1. **Lady Eleanor Wrenwood** (recommended). The house becomes **Wrenwood**. A wren is a tiny bird with a huge song, which suits a final-song story. Her letters can still be signed "L." (for Lady), as LORE.md's pages need.
2. **Lady Rosalind** (LORE.md's pick). Roses run through LORE.md's side-story, which is a strong argument, and the house would then be Candlewick Manor (LORE.md's pick).
3. Lady Cordelia Ashby.

### Hook
The gracious, loving heart of the house, whose sad wish put it to sleep for fifty years, and who has been sitting in the dark ever since, unable to read her own last page.

### Personality
- **Warm and gracious.** Everyone in the house would have done anything for her, because she always noticed them.
- **Quietly funny** (LORE.md). She teases the Doorkeeper and steals the Cook's jam.
- **Hopeless at endings** (LORE.md). She slipped away before the final song because she couldn't bear to hear it end [branch].
- **Loves very hard.** The wish came from love, not fear.
- **Says the important things plainly** (LORE.md), after a lot of gentle circling.

### What she loved about the house
All of it, and everyone in it. Above all, the ballroom on Midsummer night: music, every person she loved under one roof, and Pip on her shoes.

### What keeps her from resting
Her wish is holding everyone (LORE.md). She needs the song finished and the house loved again before she can let go [branch].

### When freed
**She's the only ghost who changes hue.** In the Attic she's a colourless **pearl**, barely glowing, as if the house's warmth went out of her. When the Attic is restored ("Light, at last." [branch]), warmth returns to her edges. In the **Ballroom finale** she glows **full lamp gold `#F4C77B`**, the exact colour of every restored room, because she *is* the house's warmth. She dances in the ring holding Pip's hand while the Musician finally plays **[RECONCILE: the hand-holding detail]**.

### Relationships
- **Pip:** her daughter. Everything she wished was for Pip and the family.
- **Musician:** her music master, then her oldest friend (LORE.md).
- **Every ghost:** a thread to her (see §15). Each of them is a part of her life the player gives back.
- **Wisp:** "Pip's shadow". She always left the attic door open a crack for the kitten.
- **The player:** family: "you have her eyes, I think" [branch].

### Running gag (gentle; she's the emotional centre)
- **She begins sentences like letters**, and the others tease her for it: "Dear Percival... oh, you're right there. Habit."
- **She hums the waltz** under her breath when happy. Pip always joins in.

### Voice guide
- Soft, gracious, slightly old-fashioned. Full sentences, never slang.
- In the haunted Attic: wistful, a little lost, as if she's half talking to the house.
- Freed: warm and wry, with a letter-writer's turns of phrase: "my dear", "I confess", "yours ever".
- Favourite words: **dear, I confess, home, family, waltz, yours ever**.
- She never states the moral; she lets the moment do it.

**Sample lines**
- Greeting [branch]: "Who's there? Pip, is that you? ...No. But you have her eyes, I think. Please, come in. Mind the dust."
- Mid-restoration (Attic): "A lamp! Oh, bring it closer. I can almost read the date at the top of the page... almost."
- Freed [branch]: "Pip grew up far away. She grew old, and she never forgot. Before she passed on, she wrote the letter that brought you here. You're family, dear. The house woke up for you."

  (Writers: STORY.md's "passed on" is the softest possible phrasing and the only life-ending reference in the game. Keep it the only one; see §17.)

**Line bank**
| Moment | Line |
|---|---|
| Attic 25% | "The skylight! I used to count the stars from here while Pip counted them wrong on purpose." |
| Attic 50% | "My mother's trunk. Her gloves, her fan, my first dance card. Funny, what we keep." |
| Attic 75% | "Nearly light enough. I confess I'm afraid of that last page. I'm hopeless at endings." |
| Ballroom 25% | "The floor's polished! The last time it shone like this, Pip was standing on my shoes." |
| Ballroom 50% | "The chandelier... it's as if the stars came inside to dance." |
| Ballroom 75% | "Percival, you're tapping your tail. Don't deny it. I saw." |

### Visual design
- **Silhouette: the bell.** A tall, graceful bell shape: an Edwardian S-bend line with an upright chest and a wide bell skirt flowing into a **long trailing tail like a ball-gown hem** [LORE.md]. **Two large round puffs at the shoulders** (leg-of-mutton sleeves). A **tall swept-up pompadour** crowned by a **small, low tiara with one lilac stone** [branch accessory]. That's evening jewellery for a ball, not a princess crown.
- **Size:** 2.5, with the most presence in a group.
- **Glow [DECIDE, see §20]:** recommended **pearl** `#ECE7F0` in the Attic (nearly white, very low saturation, barely glowing; outline `#A49DB0`), then **lamp gold** `#F4C77B` in the Ballroom finale (core `#FBE3B0`, outline `#C9953F`). LORE.md's alternative: soft lilac `#C9B6FF` throughout.
- **Costume:** a high lace collar (a ruffle of glow); a fitted bodice; a **long string of pearls** [branch] in cream `#FFF8EC`; a sash at the waist; the bell skirt.
- **Face:** the calmest in the cast: slightly smaller highlights, long lashes (three small strokes per eye), a soft closed-mouth smile by default, and one silver streak in her hair.
- **Keepsake:** an **oval locket** (LORE.md's memento for her) in lamp gold on the pearl string, resting at her collar. Haunted, it's tarnished and closed; freed, it gleams. **[RECONCILE]** Suggest that inside is a tiny painted portrait of Pip, which pays off "you have her eyes".
- **The wren motif (if "Wrenwood" is chosen):** a small wren silhouette as the family emblem, hidden in every room's art (the door knocker, a cake mould, a bookend...). See the ideas in §21.
- **Haunted (Attic):** sitting very still by a dark window, holding the diary close to read it and failing, colour drained, the tail barely there.
- **Freed (finale):** facing the room, arms open, gold glow, mid-waltz turn with the long tail swirling, sparkles like falling stars.

**Expression sheet**
| File id | Description |
|---|---|
| `neutral` | hands folded, gentle closed smile, head slightly tilted |
| `happy` | eyes closed in soft crescents, warm open smile, one hand at her collar |
| `sad` | looking down and away, one hand on the locket, eyes shining (no falling tears) |
| `surprised` | hand raised to her lips, eyes wide, shoulder puffs lifted |
| `thinking` | a finger at her chin, gazing up and to the side, an amused curl to the mouth |
| `wistful` (signature) | looking out of frame to the left, toward a window, soft sad smile, the closed diary held to her heart |

---

## 14. Minor characters

LORE.md already defines the letter-only minor cast (**F. Thimble**, the present-day solicitor of *Thimble, Thimble & Thimble*; his grandfather B. Thimble; the clerk A. Pike; the kindly buyer; the Cook's sister; the Lady's mother). **Use LORE.md for them.** Two small additions from this bible:

### A postscript for F. Thimble's letter (optional)
LORE.md's solicitor is "polite, nervous, honest". A dry legal letter with a human P.S. suits him:
> *P.S. I am informed the property includes a cat. I am further informed the cat includes herself.*

The **intro letter itself is from "P."** [branch]. Thimble's role is the practical side: keys, deeds, and the sealed envelope "For the ballroom" (LORE.md).

### The Crumblins (Kitchen critters)
- The Kitchen's Mischiefs (docs/MISCHIEFS.md; they replaced the old rats on 2026-12-25): blocky crouton-shaped pantry pests that march in a line, each carrying a crumb bigger than itself. They're the "critters" clutter in the Kitchen (*Shoo the Crumblins*).
- **Tone rule:** they're **shooed out kindly**, never harmed. When the Cook is freed they turn into Little bakers (flour on the nose, a floppy cook's cap). The Cook pretends she doesn't know who's been leaving crumbs out for them.
- Wisp is terrified of them (§6).

### Optional, later: the house itself
Not a character, just timing: the house "answers" small moments with a creak, a chime or a warm flicker of the lamps. It needs no art or writing, only SFX timing. It fits STORY.md's idea that the house *heard* the Lady's wish.

---

## 15. Relationships

**Each ghost to the Lady:**
- **Doorkeeper:** opened the door to her family before she was born; still holding it because she said "Don't lock up yet" (LORE.md).
- **Cook:** her midnight bread-and-jam confidante; knows about the diary [canon].
- **Scholar:** wrote her letters out fair; knows her heart, too discreet to say.
- **Musician:** her music master, then oldest friend; the final song was for her [branch, LORE.md].
- **Pip:** her daughter [branch].
- **Gardener:** planted her garden when she was a girl.
- **Wisp:** "Pip's shadow".

**Between the ghosts** (good for idle chatter, finale goodbyes and album text; each pairing is worth one line):

| | Doorkeeper | Cook | Scholar | Musician | Pip | Gardener |
|---|---|---|---|---|---|---|
| **Doorkeeper** | | 40-year fond rivalry; steals her biscuits | thinks she's "a hazard on ladders" | pretends to hate music, taps along | wears her crooked pink-thread button | boots on floors |
| **Cook** | feeds him anyway | | brings her tea she forgets to drink | saves him the end of the loaf | jam tarts, flour clouds | honey supplier, vegetable feud |
| **Scholar** | catalogues his complaints | grateful for the tea | | "is music a language?" | her "assistant"; reading and stargazing | Latin plant-name arguments |
| **Musician** | plays his marches on Sundays | wrote her "Ode to a Scone" | argues lovingly | | gave her a music box; *Larceny in G* | says "blasted vines" has a rhythm |
| **Pip** | hides his keys | steals tarts | sledged on her dictionary | hid his metronome | | piggyback rides |
| **Gardener** | tracks mud in on purpose | sends crooked carrots | "Miss Bookworm" | "that racket" (secretly likes it) | named a rose after her | |

---

## 16. Story threads the cast carries

The clue chain, from canon and the branch:

| Room | Who | What they pass on | Source |
|---|---|---|---|
| 1 Foyer | Doorkeeper | points to the Cook, "always the first one awake" | [canon] |
| 2 Kitchen | Cook | the Lady's **diary in the attic**; "something happened the night the doors were sealed" | [canon] |
| 3 Library | Scholar | the **last letter was to the Musician**, asking for **one final song**; "he saw it" | [canon] |
| 4 Music Room | Musician | the **Midsummer Ball**; the Lady slipped away before the song; Pip hid upstairs when sad | [branch] |
| 5 Nursery | Pip | the family had to move; **Pip hid the key in the garden fountain**; Wisp's reunion | [branch] |
| 6 Garden | Gardener | the vines grew **from a wish**, down from the attic window; **finds the key** | [branch] |
| 7 Attic | Lady | the **diary's last page and the wish**; **Pip wrote the letter; you're family** | [branch] |
| 8 Ballroom | everyone | the **final song**; the ring dance; goodbyes; **Wisp stays** | [branch] |

**What this bible adds on top (all [RECONCILE], all optional, none contradicts the branch):**
- **Wisp's name thread:** one nickname per ghost, and Pip's "Wisp" is the real one (§6).
- **Wisp's promise and bell:** "Wait by the door"; the bell rings in the finale when Pip passes the promise to the player (§6).
- **The Doorkeeper's pink-thread button**, sewn by Pip (§7).
- **The Lady's locket** with Pip's portrait inside (§13).
- **The Musician's goodbye line** "A rest is part of the music" (§10).

**Album mementos** are defined in LORE.md / `lore.json` (button, biscuit tin, bookmark, tuning fork, knitted mouse, seed packet, locket). The **keepsakes** in this bible are what each character *wears or holds in their art*. Three of them are the same object (button, knitted mouse, locket); the others differ on purpose so the portrait reads well at 256 px.

---

## 17. Writing guide

### Length
- STORY.md's test allows up to **~240 characters** per line. **Aim for 140 or fewer** for comfortable reading on a phone: about three lines in the 760 px dialogue box. The longest [canon] line is the Scholar's greeting at 135 characters.
- **A beat is 1–3 lines**, apart from story reveals (the Attic's freed beat is longer, deliberately).
- **Freed beats** follow the canon pattern: ghost lines, then a **Wisp line pointing onward**.
- Star-milestone lines (25/50/75%) are **one line**.

### Every line should do one of these
- Show personality (a quirk, a pet word).
- Move the clue chain one step.
- React specifically to what the player just did ("the chandelier", not "that").

### Words we never use
- **die, died, dead, death, kill, grave, funeral, buried, corpse, skeleton, blood, haunt you.** Ghosts "can't rest", "go to rest", "find peace", "drift up", "fade into the light".
  - "Cursed vines" is fine: it's the vines that are cursed, not people. STORY.md also says the vines are "not a curse from a villain, but a sad wish".
  - **"Passed on"** appears once in STORY.md (Pip's life, said by the Lady). It's the softest phrasing there is. Keep it the **only** life-ending reference in the game.
- **No scary content:** no screaming, no "boo", no threats.
- **No years, no real places** (§2).
- **No player gender** (§5).

### Humour rules
- One joke per beat, max. **No joke in the first line of a freed moment**; let the feeling land.
- A running gag must come back at least twice to count, and should change a little each time.
- Wisp's puns: about one line in four, never two in a row.

### Localisation (English + Hindi is an open question in GDD §13)
- No untranslatable wordplay in **plot-critical** lines. Puns are fine in flavour lines.
- Keep names easy to transliterate: Pip, Mabel, Hester, Lucien, Ezra and Eleanor all transliterate cleanly into Devanagari.
- Never build meaning on dialect spellings. Pip's phonetic spelling is for her written pages only, and translators should invent an equivalent child's misspelling.

---

## 18. Do and don't

### Do
- Make every ghost **round, soft and expressive**, with the shared face (§3.2).
- Give each ghost **one silhouette shape**, **one colour family** and **one warm keepsake**.
- Keep the **haunted** state a *drowsy half-dream*: sad and sleepy, never scary.
- Make **freed** a visible gift: brighter colour, open eyes, blush, sparkles, a shining keepsake.
- Let the Lady's finale colour be the house's own restored gold.
- Write each ghost so their **first line** tells you who they are.
- Test every new design with the **black-silhouette test** and the **line-up** (§4).

### Don't
- **No sheet-ghosts** (a white sheet with eye holes), **no hollow or empty eye sockets**, no glowing red eyes, **no teeth** (apart from Pip's notch), **no tongues**, no fangs; claws only in Wisp's stories, never drawn.
- **No death imagery:** skulls, skeletons, tombstones, coffins, chains, scythes, wounds. "Ghosts who can't rest" is the whole of it.
- **No legs or feet** (Pip's tail-sock is a gag, not a foot), no realistic fingers.
- **No black outlines**, no photo-real or 3D-render look, no anime-style eyes, no pixel art.
- **Don't imitate existing characters.** No round white ghost with its tongue out and stubby arms (a famous video-game ghost family); no friendly white cartoon boy-ghost; no mouthless cat with a bow; no grey striped cat-loaf; no Cheshire grin; no forehead crescent-moon cat; no two-tailed cat; no black witch's cat; no look-alikes of characters from other cozy ghost or mansion-restoration games (their butlers, cats or spirit animals). Ask: "could a player name the show this came from?" If yes, redraw.
- **The Lady is not a jilted bride.** No wedding dress, no veil, no rotting cake, no stopped clocks around her. That's a famous novel's character, and it's sad in the wrong way. Her tiara is small evening jewellery, never a princess or queen crown.
- **The Gardener isn't a famous cartoon groundskeeper:** no red beard, no overalls, no rake held like a weapon.
- **The Musician isn't a vampire:** no high cape collar, no slicked widow's peak, no red-and-black colours.
- **Pip isn't a "creepy child ghost":** no porcelain dolls, no blank stares, no nursery rhymes in the dark. Pip is a giggle, not a chill.
- No real brands, readable text on props, or modern objects.

---

## 19. Asset list and hooking it into the game

### Files (ids are fixed)
`assets/art/characters/<id>_<expression>.png`, with ids `wisp`, `doorkeeper`, `cook`, `scholar`, `musician`, `child`, `gardener`, `lady`.

| Asset | Per character | Total | Notes |
|---|---|---|---|
| Portraits: `neutral`, `happy`, `sad`, `surprised`, `thinking` | 5 | 40 | freed colour state; the game adds the haunted look |
| Signature portrait (`purrfect`, `hmph`, `offering`, `eureka`, `lost_in_music`, `peekaboo`, `grumble`, `wistful`) | 1 | 8 | |
| Full-body room sprite, haunted: `<id>_full_haunted.png` | 1 | 7 | not Wisp (never haunted) |
| Full-body room sprite, freed: `<id>_full_freed.png` | 1 | 8 | Wisp's is her everyday sprite; the others are used for the finale ring and the ending card |
| **Lady extras:** `lady_full_gold.png`, `lady_happy_gold.png` | | 2 | finale gold state |
| **Wisp extra:** `wisp_bell_ring.png` | | 1 | finale, bell gold and ringing |
| **Total** | | **66** | |

Masters are **1024×1024, transparent**, displayed at about 256–320 px (the 2× export rule in `ART_STYLE.md`). Prompts, workflow and licensing are in `docs/prompts/characters.md`.

### Hooking it into the code (for the lead, after merging)
- **Speaker → id.** `DialoguePopup` currently picks the portrait with `speaker == "Wisp"`, and the rooms branch's `GhostArt` already keys accessories by speaker name. Put one map in a single place (`"The Doorkeeper" → "doorkeeper"`, `"The Child" → "child"`, `"The Lady of the House" → "lady"`, ...) and reuse it for portraits, glow colours and album cards.
- **Expression per line.** Add an optional `"expr"` field to dialogue lines in `rooms.json`, e.g. `{"speaker": "The Cook", "text": "...", "expr": "offering"}`. Defaults: `neutral` for greetings, `happy` for freed lines. Load `res://assets/art/characters/<id>_<expr>.png` if it exists, otherwise fall back to `GhostArt.draw()`. That's the same "drop a PNG in and it replaces the placeholder" rule the rooms use.
- **Haunted shader.** For a ghost whose room isn't complete, draw the portrait or sprite with one small `CanvasItem` shader: desaturate about 40% toward `#5E6B73`, alpha flicker between 0.55 and 0.75, and a few motes. Pip's "extra see-through when hiding" uses the same shader's alpha.
- **Glow colours** in one place (a `CharacterInfo` dictionary or a `characters.json` next to `rooms.json`) with the hexes from §1. The placeholder `GhostArt` can tint each ghost's glow halo by speaker straight away, so every ghost is distinguishable before real art lands, even while bodies stay mint.
- **Speaker label colour.** `DialoguePopup` colours every speaker name mint. Colouring the name by the speaker's glow is a one-line change that makes long conversations (the Attic, the finale) much easier to follow.
- **Dialogue portrait size:** 200 px today; raise it to about 280 px when real art lands.

---

## 20. Differences from STORY.md and LORE.md (to decide)

Three documents now describe the cast. **Plot follows STORY.md** (this bible was aligned to it). These are the remaining **design** differences, with my recommendation:

| # | Topic | STORY.md / branch placeholder | LORE.md | This bible | My recommendation |
|---|---|---|---|---|---|
| 1 ★ | **Glow colours** | everyone mint-white, coloured accessory | everyone mint; the Lady lilac | a distinct hue per ghost; the Lady pearl, then gold | **Per-ghost hues.** Readable at thumbnail size, colours the speaker label, and the Lady's turn to gold is the payoff. Middle ground: mint bodies with each ghost's hue only on the outline, rim light and costume. |
| 2 | Scholar's colour | n/a | n/a (the Lady takes lilac) | lilac | Keep lilac for the Scholar if #1 goes my way; otherwise teal `#A9E4E8`. |
| 3 ★ | Scholar's gender | "his place" | she | she | **She** (cast balance). One word to fix in STORY.md. |
| 4 | Names | role-names; Pip | Hollis, Honeycutt, Quill, Lark, Pip, Old Rook, Lady Rosalind, Candlewick Manor | Latchford, Honeycutt, Inkwell, Vale, Pip, Thornbury, Lady Eleanor, Wrenwood | Both docs agree on **Honeycutt** and **Pip**. For the rest, pick one set. I'd take LORE.md's **Lady Rosalind** if the rose side-story stays, because its consistency is worth more than my wren. |
| 5 | Show names in the UI? | role-names | **keep role names**; proper names only for Wisp and Pip | reveal each ghost's name when freed | **Ship role names** (LORE.md is right: readable, translatable). Show proper names only in the **album**, as a small reward. |
| 6 | Cook's hat | chef's toque | chef's toque | mob cap | **Mob cap**: it's what a house cook wore around 1905, and the toque reads as a restaurant chef. A toque does make a strong silhouette, though, and it's the owners' call. |
| 7 | Musician's tail | n/a | one long tail | two coat-tails | **Two tails.** It's his whole silhouette. |
| 8 | Musician's neckwear | bow tie | black bow tie | big soft bow tie, deep navy | Compatible: one big floppy bow tie. |
| 9 | Lady's head | tiara + pearls | gold tiara, lilac stone | small low tiara, lilac stone | Compatible. Keep it small (no princess crown). |
| 10 | Lady's keepsake | n/a | locket | locket (changed to match) | Aligned. |
| 11 | Doorkeeper's keepsake | gold cap band | brass button, crooked pink thread | brass button, pink thread (changed to match) | Aligned, and I add that Pip sewed it **[RECONCILE]**. |
| 12 | Pip's keepsake | pink bow | knitted mouse memento | knitted mouse (changed to match) | Aligned. |
| 13 | Gardener's hat flower | straw hat | pink rose in the hatband | a rosebud that blooms when freed | Compatible: it's a bud while haunted and a rose when freed. |
| 14 | Wisp's neck | n/a | faded pink ribbon | the pink ribbon **plus** a silver bell | Add the bell: it carries her finale beat. |
| 15 | Wisp's mouth | n/a | "w" | "w" (changed to match) | Aligned. |
| 16 | Gardener's grunt | "Hmph." | "Hmph." | "Bah." | **"Bah."** Keep "Hmph." for the Doorkeeper only. |
| 17 | Intro letter | from "P." | from P., plus Thimble the solicitor | (changed to match) | Aligned. |

---

## 21. Decision log and ideas

Every choice I made here. All are proposals. ★ = most worth discussing.

| # | Decision | Recommended | Alternatives |
|---|---|---|---|
| 1 ★ | Era | storybook Edwardian (around 1905); the present undated; never write a year | 1920s; mixed |
| 2 ★ | Hue per ghost | see §1 and §20 #1 | all mint (branch); mint + accent hue |
| 3 ★ | The Lady pearl → gold | yes | lilac throughout (LORE.md) |
| 4 | One warm keepsake per character | see §1 | |
| 5 ★ | Portraits painted freed; haunted look done by shader | yes (halves the art) | paint both states |
| 6 ★ | Wisp's promise and bell | "Wait by the door"; the bell rings in the finale | no bell |
| 7 | Wisp's name thread | a nickname per ghost; Pip's is the real one | |
| 8 | Names | see §1 and §20 #4 | LORE.md's set |
| 9 | Scholar's gender | she | he (STORY.md) |
| 10 | Musician is a pianist and composer; the score is his keepsake | yes (follows the branch) | |
| 11 | Musician and Lady | lifelong friendship, no romance | |
| 12 | Doorkeeper's button sewn by Pip | yes | |
| 13 | Locket with Pip's portrait | yes | an empty locket |
| 14 | Gardener says "Bah." | yes | "Hmph." |
| 15 | Rats survive and move to the Garden shed | yes | |
| 16 | No player name entry; player addressed per character | yes | name entry |
| 17 | Role-names in the UI, proper names in the album | yes | name reveal when freed |

### Ideas that came up while writing
- **The final song as the game's music theme.** Compose one waltz (Waltz No. 31), then play it as a music box in the Nursery (the Musician's gift to baby Pip), a solo piano in the Music Room and the full arrangement in the finale. That turns the music into story, and STORY.md's open question "should the finale music be that song?" gets a yes.
- **"Spot the wren"** (if the Wrenwood name is chosen), or **"spot the rose"** (if Rosalind): a tiny emblem hidden in every room. Tap it for a few coins and an album stamp. It's cheap and great for completionists.
- **The house name as the game title or subtitle:** *world-scape: Wrenwood* or *world-scape: Candlewick Manor*. GDD §13's final-name question is still open.
- **Wisp naps on the warmest restored item** in each room, as a tiny idle animation that players will hunt for.
- **Freed ghosts as cameo decorations after the finale** (one of STORY.md's open questions): a faint, happy portrait in a frame in their room ("the Cook's portrait above the stove"). It keeps the house feeling inhabited without undoing their rest.
- **A speaker-coloured name label** in the dialogue box (§19). It's tiny work and a big readability win.
- **Wisp's own side chapter** (STORY.md's future idea): her old basket, the biscuit tin and the knitted mouse already exist in the cast lore, so the hidden-object layer could reuse those three items.

# Character prompt sheets

> AI image prompts for the cast in `docs/CHARACTERS.md` (designs aligned with `docs/STORY.md` and `docs/LORE.md`; open design choices are in CHARACTERS.md §20). That document decides *who* each character is; this one is *how to get them out of an image model consistently*.
> Rooms and furniture use the prompt template in `docs/ART_STYLE.md`. **Characters do not use the isometric camera.** They're portraits facing the viewer.
> Names in these prompts are design labels only. Image models don't need them, so names never appear in a prompt.

---

## 0. How a prompt is built

Every character prompt is assembled from fixed blocks, in this order:

```
[STYLE BLOCK] + [CONSISTENCY BLOCK] + [CHARACTER BLOCK: <id>] + [EXPRESSION or STATE line] + [FRAMING BLOCK]
negative: [SHARED NEGATIVE] + [CHARACTER NEGATIVE: <id>]
```

- **STYLE BLOCK, CONSISTENCY BLOCK, FRAMING BLOCKS and SHARED NEGATIVE are copied verbatim, every time.** Don't paraphrase or reorder them. If one needs to change, change it here, re-test on Wisp, and record the change in the log (§9).
- **CHARACTER BLOCK** is fixed per character. Only the **EXPRESSION or STATE line** changes between images.
- Image models mostly ignore hex codes. Hexes are included for humans and for models that do read them; the exact colour is fixed afterwards in post (§2, step 6).

---

## 1. Specs

| | Portrait (dialogue) | Full-body (room sprite) | Reference sheet |
|---|---|---|---|
| Canvas | 1024×1024 | 1024×1024 | 1536×1024 (or 2048×1024) |
| Background | **transparent** if the tool supports it; otherwise flat solid dark plum `#2A1F38`, removed afterwards | same | flat light grey `#E6E2EA` (it's a working document, never shipped) |
| Framing | head and upper body fill about 85% of the height; **eye line at 38% from the top**; tail curl visible at the lower right; turned about 15° to screen left | whole figure, tail tip 6% above the bottom edge, top 6% below the top edge | front view, 3/4 view, back view, colour swatches |
| Displayed at | 256–320 px (dialogue box) | scaled per character height (`CHARACTERS.md` §4) | n/a |
| Colour state | **freed** (the game adds the haunted look with a shader) | haunted *and* freed versions | freed |

**File naming** (relative to the Godot project root `game/`):

```
assets/art/characters/<id>_<expression>.png        portraits
assets/art/characters/<id>_full_haunted.png        room sprite, haunted (not Wisp)
assets/art/characters/<id>_full_freed.png          room sprite, freed
ids: wisp, doorkeeper, cook, scholar, musician, child, gardener, lady
expressions: neutral, happy, sad, surprised, thinking, + signature:
  wisp_purrfect, doorkeeper_hmph, cook_offering, scholar_eureka,
  musician_lost_in_music, child_peekaboo, gardener_grumble, lady_wistful
extras: lady_full_gold.png, lady_happy_gold.png, wisp_bell_ring.png
```

Lower-case, underscores, no spaces. The full asset list (66 files) is in `CHARACTERS.md` §19.

Reference sheets and layered source files **are not game assets**. Keep them outside `game/` (recommended: `art_src/characters/<id>_ref.png`, `<id>.kra/.psd`) so they never end up in the APK. **[DECIDE]** whether `art_src/` lives in the repo (with Git LFS) or in a shared drive.

---

## 2. Workflow for consistency across generations

> **What we actually do (Google Flow, 2026-12-25):** `make_flow_task.py 5` builds Part 5 from this file: per character, one 16:9 sheet of its 6 portraits and one of its full-body sprites, painted over the code drawings (`tools/render_cast.gd` renders them to `art_guides/cast/`). Wisp's portrait sheet is made first and becomes the style reference for the rest; each full-body sheet uses that character's portrait sheet as its reference. Pip's sheets use a green background (her pinks key badly against magenta). The steps below are the general method for other tools.


AI tools drift: faces change, outfits grow buttons, colours wander. This workflow keeps the cast stable.

1. **Lock the style on Wisp first.** She's the simplest design and the most-seen. Generate 20–40 candidates of `wisp` neutral with the full block stack. Pick one that nails the **family resemblance** (`CHARACTERS.md` §3): opaque luminous body, plum oval eyes with a top-left catchlight, coloured outline, soft painterly shading. That image becomes the **style reference** for the whole cast.
2. **Cast line-up check (silhouettes).** Before polishing anyone, generate a rough base design for all eight (step 3, one candidate each), cut them out, fill them solid black and line them up by height (`CHARACTERS.md` §4). If two read alike, change the design now, while it's cheap.
3. **One reference sheet per character.** Use the "base design" prompt (front, 3/4 and back view plus swatches), **with Wisp's approved image as the style reference**. Pick the best sheet and clean it up by hand if needed: fix the colours, remove stray buttons, make the keepsake right. **This cleaned sheet is now that character's canon.** Save it to `art_src/characters/<id>_ref.png`.
4. **Neutral portrait from the sheet.** Generate the `neutral` portrait using the reference sheet as the **character reference** and Wisp as the **style reference**, with a fixed seed. Approve one. This is the **master portrait**.
5. **Expressions by face inpainting, not by regenerating.** Load the master portrait, mask **only the face** (plus arms or props if the expression moves them), and inpaint with the expression line. The body, costume and colours stay pixel-identical, which beats any reference feature. Regenerate the whole image only when the pose has to change a lot (`surprised`, the signature expressions), and then use the master as the character reference.
6. **Post-processing (every image):**
   - Remove the background if it isn't natively transparent. Defringe 1 px (dark plum halos show on light rooms).
   - **Colour-correct the body to the exact glow hex** from `CHARACTERS.md` §1: eyedrop the mid-body and shift hue and saturation until it matches. The outline should be about 45% lightness of the same hue.
   - Check the **eye line** sits at 38% from the top (portraits), then trim and recentre on the 1024 canvas.
   - **Don't paint glow halos, translucency or sparkles in** unless the prompt asks for them; the game adds them.
7. **Reject drift** (checklist in §8). Don't fix a drifted face by hand; regenerate or inpaint again. Fixing colour is fine.
8. **Log every keeper** in §9: tool, model version, seed, prompt ids, date and the file it became. Without this nobody can make a matching image in six months.
9. **Optional, once a character has about 15 approved images:** train a small LoRA (Stable Diffusion/Flux) or save a character preset (tools that support it). After that, new poses for the finale and events come out on-model.

### Tool notes (features change often; check the tool's current docs)
- **OpenAI image models (ChatGPT / API):** attach the reference sheet and the Wisp master as input images and describe the change. The API can output a **transparent background** natively. Very good at "same character, new expression" edits.
- **Midjourney:** use the style reference (`--sref <wisp master URL>`), the character or omni reference (`--cref`/`--cw` in v6, `--oref`/`--ow` in v7), a fixed `--seed`, `--ar 1:1`, `--style raw` (less house style), and `--no` with the negative list. Use **Vary (Region)** for face-only changes (step 5).
- **Stable Diffusion / SDXL / Flux (local):** fix the checkpoint, sampler, steps, CFG and seed. Use IP-Adapter (style and character) with the reference sheet, and inpainting with a face mask for expressions. Use the **short blocks** in §3.5, since long prompts get truncated at about 75 tokens per chunk.
- **Adobe Firefly:** use Style reference with the Wisp master and Structure reference with the neutral pose. Its training data is licensed, which is the safest choice legally (§7).

---

## 3. The shared blocks (copy verbatim)

### 3.1 STYLE BLOCK
```
2D painted character illustration for a cozy-spooky casual mobile puzzle game, soft painterly shading with clean simple shapes, slightly chunky rounded forms, gentle soft colored outline that is never black, light coming from the upper left, soft inner rim light, storybook warmth, cute and friendly, never scary, high readability at small sizes, no text
```

### 3.2 CONSISTENCY BLOCK
```
character design rules: a friendly round ghost with an opaque pastel body that seems to glow softly from within, one-piece gumdrop-shaped body where the head is the top of the body with no neck, no legs and no feet, the body tapers into one soft tail that curls to the right, two short soft mitten-like arms with no fingers, face in the upper part of the body: two big tall oval eyes in deep plum with one small white highlight at the upper left of each eye, a small simple plum mouth, no nose, no teeth, clothing and hair are made of the same glowing ghost material in a deeper tint of the body color, exactly one small solid real-looking keepsake object in a warm color, Edwardian era costume hints from around 1905, same art style and proportions as the rest of the cast
```

### 3.3 FRAMING BLOCKS
**PORTRAIT**
```
square portrait composition, head and upper body filling most of the frame, eyes about one third down from the top, character turned slightly toward the left, curled tail tip visible at lower right, centered, isolated on a plain flat background
```
**FULL BODY**
```
full body view of the whole floating character from the top of the head to the tip of the tail, small margin around the figure, front view turned slightly to the left, centered, isolated on a plain flat background
```
**REFERENCE SHEET**
```
character reference sheet on a plain light grey background, the same character shown three times side by side: front view, three-quarter view, back view, all in a neutral pose and the same size, a row of flat color swatches underneath, clean and evenly lit
```

### 3.4 SHARED NEGATIVE
```
scary, horror, creepy, menacing, skull, skeleton, bones, blood, gore, wounds, zombie, tombstone, grave, coffin, chains, sharp teeth, fangs, tongue, open jaw, hollow eye sockets, empty black eyes, glowing red eyes, pupils with irises, anime eyes, bed sheet ghost with eye holes, legs, feet, shoes, fingers, realistic hands, black outline, thick black lines, photorealistic, 3D render, CGI, plastic, pixel art, vector flat icon, chibi anime, harsh shadows, lens flare, busy background, scenery, floor shadow, text, letters, words, watermark, signature, logo, frame, border, multiple characters, duplicate, cropped head, extra limbs, extra tails, modern clothing, phone, famous cartoon character, existing franchise character
```

### 3.5 SHORT BLOCKS (SDXL / Flux only: same meaning, fewer tokens)
```
STYLE-S: 2D painted cozy-spooky mobile game character, soft painterly shading, chunky rounded shapes, soft colored outline, light from upper left, cute, friendly, no text
CONSISTENCY-S: round gumdrop ghost, opaque softly glowing pastel body, no legs, one tail curling right, small mitten arms, big tall plum oval eyes with white highlight, small plum mouth, no nose, outfit made of ghost glow, Edwardian costume hints
NEG-S: scary, skull, teeth, tongue, legs, fingers, black outline, photo, 3D, pixel art, anime, text, watermark, sheet ghost, red eyes
```

### 3.6 STATE LINES (for full-body sprites)
**HAUNTED**
```
state: sad and sleepy, body colors desaturated toward cold grey, eyelids lowered over the top third of the eyes with small dull highlights, slumped posture, arms held close, the tail fraying into two or three thin smoky strands drifting downward, the keepsake dull and tarnished grey, a few faint cold dust motes nearby, mood melancholy but gentle and cute
```
**FREED**
```
state: bright and happy, full warm body color with a warm rim light, eyes wide open with a bright white highlight and a second tiny highlight at lower right, soft pink blush on the cheeks, upright buoyant posture, arms open, the tail one smooth curl with a neat spiral tip, the keepsake shining in full color with a tiny glint, a few tiny four-point sparkles in gold
```

### 3.7 Shared expression wording
Each character's sheet below gives its own version (moustaches, ears and props change it), but the basic recipes are:

| Expression | Core wording |
|---|---|
| neutral | `expression: calm and friendly, eyes open, small gentle smile` |
| happy | `expression: joyful, eyes closed in upward curved crescents, open smiling mouth, cheeks blushing` |
| sad | `expression: sad, eyes looking down, eyebrows tilted up in the middle, small wobbly mouth, eyes shining but no tears falling` |
| surprised | `expression: surprised, eyes wide and round, small round open mouth, eyebrows raised high, body lifted slightly` |
| thinking | `expression: thoughtful, eyes looking up and to the side, mouth pushed to one side, one mitten at the chin` |

---

## 4. Character sheets

> Format for each: CHARACTER BLOCK, base design prompt, expression lines, full-body lines, CHARACTER NEGATIVE. Assemble as in §0.

### 4.1 Wisp (`wisp`), ghost cat, mascot

**CHARACTER BLOCK: wisp**
```
subject: a small round ghost cat, mint green glow (#A8F0E0) with a teal outline, a soft squashed round cat-loaf body with two upright triangular cat ears that are lilac inside, the ear tips glowing faintly like little candle flames in pale mint, a tiny notch in the left ear, the back half of the body thins into one curling wisp of smoke ending in a soft puff that curls to the right, two tiny bean-shaped front paws tucked in front, three thin smoky whisker wisps on each side of the face, a tiny lilac triangle cat nose and a small cat mouth shaped like a w, a small lighter star-shaped glow patch on the chest, a scrap of faded pink ribbon tied at the neck in a small bow with one small round tarnished silver bell hanging from it
```
Note: Wisp is the **only** character with a nose and the only one without a costume. Ignore the "Edwardian costume" part of the consistency block for her; everything else in it still applies.

**Base design (reference sheet)**
```
[STYLE BLOCK], [CONSISTENCY BLOCK], [CHARACTER BLOCK: wisp], expression: calm and curious, [REFERENCE SHEET]
```

Fully expanded example (copy and paste ready):
```
2D painted character illustration for a cozy-spooky casual mobile puzzle game, soft painterly shading with clean simple shapes, slightly chunky rounded forms, gentle soft colored outline that is never black, light coming from the upper left, soft inner rim light, storybook warmth, cute and friendly, never scary, high readability at small sizes, no text, character design rules: a friendly round ghost with an opaque pastel body that seems to glow softly from within, one-piece gumdrop-shaped body where the head is the top of the body with no neck, no legs and no feet, the body tapers into one soft tail that curls to the right, two short soft mitten-like arms with no fingers, face in the upper part of the body: two big tall oval eyes in deep plum with one small white highlight at the upper left of each eye, a small simple plum mouth, no nose, no teeth, clothing and hair are made of the same glowing ghost material in a deeper tint of the body color, exactly one small solid real-looking keepsake object in a warm color, Edwardian era costume hints from around 1905, same art style and proportions as the rest of the cast, subject: a small round ghost cat, mint green glow (#A8F0E0) with a teal outline, a soft squashed round cat-loaf body with two upright triangular cat ears that are lilac inside, the ear tips glowing faintly like little candle flames in pale mint, a tiny notch in the left ear, the back half of the body thins into one curling wisp of smoke ending in a soft puff that curls to the right, two tiny bean-shaped front paws tucked in front, three thin smoky whisker wisps on each side of the face, a tiny lilac triangle cat nose and a small cat mouth shaped like a w, a small lighter star-shaped glow patch on the chest, a scrap of faded pink ribbon tied at the neck in a small bow with one small round tarnished silver bell hanging from it, expression: calm and curious, character reference sheet on a plain light grey background, the same character shown three times side by side: front view, three-quarter view, back view, all in a neutral pose and the same size, a row of flat color swatches underneath, clean and evenly lit
```

**Expression lines** (with PORTRAIT framing)
| File | Line |
|---|---|
| `wisp_neutral` | `expression: sitting like a loaf, eyes open and curious, small w-shaped cat mouth, ears up, smoke tail curled neatly` |
| `wisp_happy` | `expression: joyful, eyes closed in upward curved crescents, mouth open in a happy meow, both front paws raised, smoke tail swishing, ear tips bright` |
| `wisp_sad` | `expression: sad, ears drooping flat out to the sides, eyes looking down and shining, smoke tail hanging straight down, ear tips dim` |
| `wisp_surprised` | `expression: startled, body puffed up round, ears straight up, eyes wide and round, smoke tail bristled out` |
| `wisp_thinking` | `expression: curious and thoughtful, head tilted, one front paw raised to the chin, eyes looking up and to the side, smoke tail curled into a question mark shape` |
| `wisp_purrfect` | `expression: blissfully content, eyes squeezed shut in happy curves, small w-shaped cat mouth, front paws tucked in, tiny gold sparkles and a small swirl beside her` |
| `wisp_bell_ring` (finale) | `expression: amazed and happy, eyes wide and shining, looking down at her ribbon where the small bell is now bright gold and ringing with tiny golden sound sparkles, ear tips tinted warm gold` |

**Full-body**: `wisp_full_freed` = CHARACTER BLOCK + `expression: calm and curious` + FREED + FULL BODY. Wisp has no haunted sprite.

**CHARACTER NEGATIVE: wisp**
```
human features, human face, two tails, forked tail, fluffy fur tail, stripes, tabby markings, spots, bow on head, ribbon bow on ear, mouthless face, crescent moon on forehead, wide grin, Cheshire smile, black cat, witch cat, realistic fur, kitten photo, whiskers as stiff black lines, sharp claws, sharp pointed ears, collar tag with text, gold bell
```
(The bell is gold only in `wisp_bell_ring`. Remove "gold bell" from the negative for that one image.)

---

### 4.2 The Doorkeeper (`doorkeeper`), Grand Foyer

**CHARACTER BLOCK: doorkeeper**
```
subject: a tall narrow upright old ghost shaped like an arched doorway, pewter silver-grey glow (#C5CCD6) with a slate blue-grey outline, straight parallel sides tapering only at the bottom into a tail curling right, a dark navy-slate peaked hall porter's cap with a flat brim and a gold band, a long Edwardian frock coat suggested by a vertical seam and a double row of round buttons in the same pewter glow, a high wing collar, a pocket watch chain across the front, a big ring of old keys made of pewter glow hanging at one hip, big bushy white eyebrows and a large drooping white walrus moustache with mutton-chop whiskers, eyes a little smaller and narrower than usual, stern but kind, one single real brass coat button on his chest sewn on with crooked bright pink thread as the keepsake, elderly
```

**Base design**
```
[STYLE BLOCK], [CONSISTENCY BLOCK], [CHARACTER BLOCK: doorkeeper], expression: dignified and stern, hands behind back, [REFERENCE SHEET]
```

**Expression lines** (PORTRAIT)
| File | Line |
|---|---|
| `doorkeeper_neutral` | `expression: dignified and composed, standing upright, hands behind back, moustache level, eyes looking forward` |
| `doorkeeper_happy` | `expression: proud and pleased, moustache lifted at both ends showing a hidden smile, eyes crinkled, giving a small formal bow` |
| `doorkeeper_sad` | `expression: sad, cap brim lowered over his eyes, moustache drooping, shoulders slumped` |
| `doorkeeper_surprised` | `expression: astonished, bushy eyebrows shooting up high, cap lifting off his head, moustache puffed out, eyes wide` |
| `doorkeeper_thinking` | `expression: considering, looking down at an open pocket watch in one mitten, one bushy eyebrow raised` |
| `doorkeeper_hmph` | `expression: disapproving, eyes closed, chin raised, arms folded, moustache bristling, a tiny puff of dust beside him` |

**Full-body**
- `doorkeeper_full_haunted`: CHARACTER BLOCK + `pose: slumped like a door hanging off one hinge, cap tipped down over the eyes, keys hanging slack, the brass button dull and tarnished brown-grey` + HAUNTED + FULL BODY
- `doorkeeper_full_freed`: CHARACTER BLOCK + `pose: standing perfectly straight, cap set square, the brass button shining gold with a glint, a faint smile lifting the moustache` + FREED + FULL BODY

**CHARACTER NEGATIVE: doorkeeper**
```
butler holding a tray, top hat, tuxedo, vampire, cape, black clothes, beard covering the chin, mouth visible under moustache, military uniform, medals, sword, weapon, angry shouting, nose, many gold buttons
```

---

### 4.3 The Cook (`cook`), Kitchen

**CHARACTER BLOCK: cook**
```
subject: a wide round cheerful ghost shaped like a cottage loaf of bread, a big round lower body with a smaller round head part stacked on top slightly off centre, warm apricot peach glow (#FFC49E) with a deeper orange outline, a puffy frilled Edwardian mob cap on top like a risen souffle, a long bib apron as a lighter panel down the front, sleeves pushed up into puffs at the elbows, very round full cheeks with a warm brick red flush, a small lighter flour smudge on one cheek, holding a wooden spoon made of the same apricot glow, a real brick red kerchief with cream polka dots knotted at the neck as the keepsake, middle-aged, motherly
```
**[DECIDE] hat:** if the owners choose the chef's toque (STORY.md, LORE.md), replace `a puffy frilled Edwardian mob cap on top like a risen souffle` with `a tall puffy pleated cook's toque` and remove `chef toque, tall white chef hat` from her negative.

**Base design**
```
[STYLE BLOCK], [CONSISTENCY BLOCK], [CHARACTER BLOCK: cook], expression: warm and welcoming, hands clasped over apron, [REFERENCE SHEET]
```

**Expression lines** (PORTRAIT)
| File | Line |
|---|---|
| `cook_neutral` | `expression: warm and welcoming, hands clasped over her apron, gentle half smile` |
| `cook_happy` | `expression: overjoyed, eyes closed in happy crescents, huge open smile, wooden spoon raised high, cap bouncing` |
| `cook_sad` | `expression: sad, cap deflated and drooping like a fallen souffle, looking down into an empty cooking pot, small wobbly mouth` |
| `cook_surprised` | `expression: surprised, both mittens pressed to her round cheeks, mouth a round O, cap popped straight up` |
| `cook_thinking` | `expression: thoughtful, tasting from the wooden spoon, eyes looking up, considering the flavour` |
| `cook_offering` | `expression: beaming with love, leaning forward toward the viewer, holding out a warm steaming bread bun in both mittens, small curls of warm steam` |

**Full-body**
- `cook_full_haunted`: CHARACTER BLOCK + `pose: cap deflated, spoon hanging down, peering sadly into an empty pot, kerchief faded grey` + HAUNTED + FULL BODY
- `cook_full_freed`: CHARACTER BLOCK + `pose: cap risen, spoon raised like a baton, a curl of warm glow rising from her shoulders, kerchief bright brick red with cream dots` + FREED + FULL BODY

**CHARACTER NEGATIVE: cook**
```
chef toque, tall white chef hat, modern chef jacket, knife, cleaver, meat, sausages, moustache, thin body, tall body, nose, pig, food mascot face
```

---

### 4.4 The Scholar (`scholar`), Library

**CHARACTER BLOCK: scholar**
```
subject: a slim ghost with a forward lean and a curled over top like a question mark, as if always peering at a page, soft lilac glow (#C9B6FF) with a violet outline, a messy hair bun on top stabbed with two pencils and a feather quill sticking out at angles, an Edwardian high-necked blouse with a small ruffle and modest puffed sleeves, a long skirt as a slightly deeper lilac band fading into the tail, an ink smudge on one mitten tip and an ink dot on one cheek, holding a tall wobbly stack of books made of lilac glow with cream page edges, real round gold-rimmed spectacles as the keepsake, gentle and bookish, around forty, woman
```
**[DECIDE] colour:** if the Lady takes lilac (LORE.md), use `soft parchment teal glow (#A9E4E8) with a deeper teal outline`. **[DECIDE] gender:** if the Scholar is a man, replace the blouse and skirt with `a high collar, a cardigan-like waistcoat and a long coat band fading into the tail`, the bun with `untidy swept-up hair with two pencils tucked behind where ears would be`, and `woman` with `man`.

**Base design**
```
[STYLE BLOCK], [CONSISTENCY BLOCK], [CHARACTER BLOCK: scholar], expression: peering curiously over her spectacles, [REFERENCE SHEET]
```

**Expression lines** (PORTRAIT)
| File | Line |
|---|---|
| `scholar_neutral` | `expression: curious, peering over her gold spectacles at the viewer, one book held open` |
| `scholar_happy` | `expression: delighted, hugging her stack of books, eyes closed in happy crescents, warm smile` |
| `scholar_sad` | `expression: sad, staring at a blank open page, a pencil drooping out of her bun, spectacles pushed up on her head` |
| `scholar_surprised` | `expression: startled, books flying up out of her arms, spectacles sliding down, eyes wide, mouth a small O` |
| `scholar_thinking` | `expression: puzzling, tapping a pencil against her chin, eyes looking up, mouth pursed to one side` |
| `scholar_eureka` | `expression: triumphant discovery, one mitten raised high, spectacles glinting with a bright highlight, a book flying open behind her with soft light pouring out` |

**Full-body**
- `scholar_full_haunted`: CHARACTER BLOCK + `pose: books slipping out of the stack, loose pages drifting around her, spectacles forgotten on top of her head and tarnished, looking blankly at an empty page` + HAUNTED + FULL BODY
- `scholar_full_freed`: CHARACTER BLOCK + `pose: books in a neat stack, one open book with a few tiny glowing letters floating up like sparkles, two or three small books orbiting her slowly, spectacles on her face shining gold` + FREED + FULL BODY

**CHARACTER NEGATIVE: scholar**
```
graduation cap, mortarboard, academic gown, witch hat, wizard, owl, square glasses, modern glasses, laptop, nose, sharp features, stern teacher, ruler
```

---

### 4.5 The Musician (`musician`), Music Room

**CHARACTER BLOCK: musician**
```
subject: a tall slim elegant ghost shaped like a long teardrop with a gentle S-curve sway, cornflower blue glow (#9FB8FF) with a deeper blue outline, the bottom of the body splits into two long tails like the swallow tails of a tailcoat, each curling, an Edwardian tailcoat with a deep V front and waistcoat line, a big soft floppy bow tie in deep navy blue glow, longish swept hair with one lock falling over one eye, slightly heavy-lidded romantic eyes and long elegant eyebrows, a few real cream sheets of handwritten music tied with a gold ribbon held under one arm as the keepsake, graceful and melancholy pianist and composer, around fifty, gentle
```
He's a **pianist**, but a ghost can't carry a piano, so his props are his hands (conducting or playing in the air) and the score. **He is the only character with two tails.** Remove `extra tails` from the SHARED NEGATIVE when generating him.

**Base design**
```
[STYLE BLOCK], [CONSISTENCY BLOCK], [CHARACTER BLOCK: musician], expression: polite and wistful, a small courteous bow, [REFERENCE SHEET]
```

**Expression lines** (PORTRAIT)
| File | Line |
|---|---|
| `musician_neutral` | `expression: polite and wistful, the sheet music under one arm, a faint gentle smile, slight courteous bow` |
| `musician_happy` | `expression: rare full smile, one mitten raised in a graceful flourish, hair lock flicked back from his eye` |
| `musician_sad` | `expression: sorrowful, head turned away, one mitten over his eyes, hair falling over his face, hugging the sheet music to his chest` |
| `musician_surprised` | `expression: startled, both mittens raised, both tails puffed out, hair blown back, eyes wide` |
| `musician_thinking` | `expression: musing, tapping a pencil against his chin, eyes up, humming, one small glowing music note floating` |
| `musician_lost_in_music` | `expression: lost in the music, eyes closed, head tilted, both mittens playing an invisible piano keyboard in the air, body swaying, glowing music notes spiralling upward` |

**Full-body**
- `musician_full_haunted`: CHARACTER BLOCK + `pose: slumped forward as if sitting at an unseen piano, mittens resting still, eyes closed, the sheet music grey with the last page blank, both tails drooping into a limp pool` + HAUNTED + FULL BODY
- `musician_full_freed`: CHARACTER BLOCK + `pose: upright and swaying, conducting with one raised mitten, the sheet music warm cream with small glowing notes, both tails curling into matching spirals, tiny notes of light drifting around` + FREED + FULL BODY

**CHARACTER NEGATIVE: musician**
```
vampire, high cape collar, cape, widow's peak, slicked back hair, red and black colors, fangs, top hat, violin, guitar, piano, instrument, conductor baton, nose, modern suit, rock star
```

---

### 4.6 The Child, Pip (`child`), Nursery

**CHARACTER BLOCK: child**
```
subject: a small bouncy ghost girl shaped like a round bean, seven years old, with a big head proportion where the face fills half the body, bubblegum pink glow (#FFB3D4) with a deeper pink outline, a big deep pink hair bow worn to one side of her head (never centred on top), a tousled bob of hair, an Edwardian sailor dress with a big square sailor collar flaring out in two points at the shoulders with a stripe along the edge and a loose neckerchief tie, the biggest eyes in the cast, a permanent faint rosy blush, a playful grin with a small gap notch, a pocket bulging with little treasures, the tail curls in a springy coil, holding a small real lumpy knitted toy mouse in cream and pink yarn with button eyes as the keepsake, mischievous and sweet
```

**Base design**
```
[STYLE BLOCK], [CONSISTENCY BLOCK], [CHARACTER BLOCK: child], expression: cheeky grin, hands behind back hiding something, [REFERENCE SHEET]
```

**Expression lines** (PORTRAIT)
| File | Line |
|---|---|
| `child_neutral` | `expression: cheeky grin, upright for once, both mittens behind the back hiding something` |
| `child_happy` | `expression: laughing, floating upside down, eyes squeezed shut, bow flapping, knitted mouse held high` |
| `child_sad` | `expression: sad, curled into a small ball around the coiled tail, big shiny eyes looking up, bow drooping` |
| `child_surprised` | `expression: startled, jumping up toward the top of the frame, bow standing up, mouth a big round O` |
| `child_thinking` | `expression: puzzling, mouth pushed to one side, eyes rolled up, one mitten on the cheek` |
| `child_peekaboo` | `expression: playing peekaboo, both mittens over the eyes with one eye peeking through a gap, mischievous grin` |

**Full-body**
- `child_full_haunted`: CHARACTER BLOCK + `pose: curled up small, only the eyes peeking out over the coiled tail, hugging the knitted mouse, limp and grey, close to her` + HAUNTED + FULL BODY
- `child_full_freed`: CHARACTER BLOCK + `pose: mid cartwheel loop in the air, the knitted mouse bright cream and pink, bow bouncing, a trail of sparkles in a loop` + FREED + FULL BODY

**CHARACTER NEGATIVE: child**
```
creepy child, doll, porcelain doll, blank eyes, staring, twins, long dark hair over face, pigtails, bow centred on top of head, cat ears, sailor hat, teeth, baby, toddler, nose, real mouse, rat
```

---

### 4.7 The Gardener (`gardener`), Garden

**CHARACTER BLOCK: gardener**
```
subject: a short squat stubborn old ghost shaped like an upturned flowerpot, wider at the shoulders and narrowing toward the tail, sage leaf green glow (#C6E59E) with a deeper green outline, a wide battered straw sun hat in warm straw yellow with a frayed brim and a leaf green band, the hat wider than his body, enormous bushy white eyebrows overhanging the eyes so mostly the eye highlights show, no beard and no moustache, a collarless shirt with rolled sleeves, a waistcoat, a canvas apron with bulging pockets full of little seed packets, soil smudges, holding garden shears made of sage glow, one small real living pink rosebud on a green stem tucked into the hatband as the keepsake, elderly, grumpy but soft hearted
```

**Base design**
```
[STYLE BLOCK], [CONSISTENCY BLOCK], [CHARACTER BLOCK: gardener], expression: unimpressed, arms folded, [REFERENCE SHEET]
```

**Expression lines** (PORTRAIT)
| File | Line |
|---|---|
| `gardener_neutral` | `expression: unimpressed, arms folded, eyebrows level, a flat mouth` |
| `gardener_happy` | `expression: grudgingly happy, eyebrows lifted high, a small crooked smile, the pink rose on his hat in full bloom and bouncing` |
| `gardener_sad` | `expression: sad, hat tipped down over the eyes, the rosebud wilted, shears hanging down` |
| `gardener_surprised` | `expression: astonished, eyebrows shooting up into the hat brim, hat lifted off his head, mouth open` |
| `gardener_thinking` | `expression: considering, rubbing his chin with the handle of the shears, one eyebrow up and one eyebrow down` |
| `gardener_grumble` | `expression: grumbling, bushy eyebrows knotted together into one, cheeks puffed out, arms crossed, a tiny puff of yellow pollen beside him` |

**Full-body**
- `gardener_full_haunted`: CHARACTER BLOCK + `pose: hat pulled down, shears drooping, glaring at a dark purple thorny vine wrapped around his tail, the rosebud on his hat wilted grey-brown` + HAUNTED + FULL BODY
- `gardener_full_freed`: CHARACTER BLOCK + `pose: hat pushed back, shears resting on his shoulder, eyebrows raised, the rosebud on his hat opened into one full pink rose` + FREED + FULL BODY

**CHARACTER NEGATIVE: gardener**
```
red hair, red beard, beard, moustache, overalls, dungarees, rake held like a weapon, pitchfork, scythe, scarecrow, pumpkin, nose, tall body, thin body
```
Note on "scythe": it's a classic death symbol, and it must **never** appear, even as a garden tool.

---

### 4.8 The Lady of the House (`lady`), Attic, then Ballroom finale

**CHARACTER BLOCK: lady**
```
subject: a tall graceful ghost woman shaped like an elegant bell, an Edwardian S-bend silhouette with an upright chest and a wide flaring bell skirt flowing into a long softly trailing tail like a ball gown hem, two large round puffed leg-of-mutton sleeves at the shoulders, a tall swept-up pompadour hairstyle with one silver streak and a small low delicate tiara with one lilac stone, a high lace collar ruffle, a long string of cream pearls and a sash at the waist, calm gentle face with long lashes and a soft closed-mouth smile, a small real oval gold locket on the pearl string resting at her collar as the keepsake, gracious and kind, mature, timeless
```
Colour line (add **one** of these right after the character block) **[DECIDE, see CHARACTERS.md §20]**:
- **Pearl (Attic, haunted and freed):** `colour: pale pearl white glow (#ECE7F0) with a soft grey-lilac outline, very low saturation`
- **Gold (finale only):** `colour: luminous warm lamp gold glow (#F4C77B) with a lighter golden core and a deep amber outline`
- **Lilac (LORE.md's alternative, used throughout):** `colour: soft lilac glow (#C9B6FF) with a violet outline`

**Base design**
```
[STYLE BLOCK], [CONSISTENCY BLOCK], [CHARACTER BLOCK: lady], colour: pale pearl white glow (#ECE7F0) with a soft grey-lilac outline, very low saturation, expression: serene, hands folded, [REFERENCE SHEET]
```
Also make a **second sheet in gold** from the approved pearl sheet (image-to-image, recolour only), so both states share one design.

**Expression lines** (PORTRAIT, pearl colour unless noted)
| File | Line |
|---|---|
| `lady_neutral` | `expression: serene, hands folded, gentle closed smile, head slightly tilted` |
| `lady_happy` | `expression: warmly happy, eyes closed in soft crescents, open gentle smile, one mitten at her lace collar` |
| `lady_sad` | `expression: sorrowful, looking down and away, one mitten resting on the locket, eyes shining but no tears falling` |
| `lady_surprised` | `expression: surprised, one mitten raised to her lips, eyes wide, the shoulder puffs lifted` |
| `lady_thinking` | `expression: thoughtful, a mitten at her chin, gazing up and to the side, a faintly amused curl to the mouth` |
| `lady_wistful` | `expression: wistful, looking out of the frame to the left as if through a window, a soft sad smile, holding a small closed leather diary to her heart` |
| `lady_happy_gold` (finale) | gold colour line + `expression: radiant joy, eyes closed in soft crescents, open smile, arms opening, the locket shining, golden sparkles like falling stars` |

**Full-body**
- `lady_full_haunted`: CHARACTER BLOCK + pearl colour line + `pose: floating very still, holding a small diary close to her face as if trying to read it in the dark, the locket closed and grey, the tail barely visible and fading` + HAUNTED + FULL BODY
- `lady_full_freed`: CHARACTER BLOCK + pearl colour line + `a warm golden rim light at her edges, pose: facing the viewer, hands folded, gentle smile` + FREED + FULL BODY
- `lady_full_gold`: CHARACTER BLOCK + gold colour line + `pose: mid waltz turn, arms open, the long trailing tail swirling around her, the locket shining, sparkles like falling stars` + FREED + FULL BODY

**CHARACTER NEGATIVE: lady**
```
wedding dress, bridal veil, bride, wedding cake, large crown, tall tiara, queen, princess, sad bride, cobwebs on dress, torn dress, stopped clock, candle in hand, long straight hair over face, crying tears, sexualised, low neckline, corset, nose, villain, evil queen
```

---

## 5. Cast line-up prompt (style and silhouette check)

Use this as a **check**, not as a source of final art. Composite real line-ups from approved individual images.
```
[STYLE BLOCK], [CONSISTENCY BLOCK], a cast line-up of eight friendly round ghost characters floating side by side on a plain light background, sorted by height, all at the same baseline, left to right: a very tall narrow pewter grey ghost with a navy porter's cap and a white walrus moustache; a tall slim cornflower blue ghost with two coat tails, a floppy bow tie and sheet music under one arm; a tall graceful pearl white ghost lady with puffed sleeves, a pompadour and a small tiara; a slim lilac ghost leaning like a question mark with pencils in her bun, round spectacles and a stack of books; a wide round apricot ghost cook with a mob cap and a wooden spoon; a short squat sage green ghost with a wide straw hat, a pink rose in the hatband and huge white eyebrows; a small pink ghost girl in a sailor dress with a big side bow and a knitted toy mouse; a tiny mint ghost cat with a smoke-curl tail and a pink ribbon with a little bell, all in the same art style, evenly lit, no text
```
Negative: SHARED NEGATIVE minus `multiple characters, duplicate`.

---

## 6. Background, house and UI uses of the cast

- **Map card icons:** crop each character's `neutral` portrait to a circle. No new generation is needed.
- **Ghost album:** use `happy` portraits plus memento item art (memento items use the `ART_STYLE.md` item template, *not* the character blocks, because they're objects).
- **Store listing and key art:** composite approved portraits over a restored-room render. Don't generate the whole key-art scene in one prompt, because faces drift.

---

## 7. Licensing and commercial use (check before shipping anything)

Terms change; **re-read the current terms of the exact tool and plan used**, and note the date you checked in the log (§9).

- **Midjourney:** commercial use needs a paid plan, and companies above a revenue threshold (currently US$1M a year) need a higher tier. On the lower plans **your images are public in the gallery**, which would spoil unreleased characters, so use a plan with private (Stealth) mode if that matters.
- **OpenAI image models:** the terms assign output rights to you, subject to the usage policies.
- **Stable Diffusion / Flux and other open models:** the license belongs to the **model checkpoint**, and they differ. Some allow commercial use freely, some only below a revenue threshold, and some (for example, certain "dev" releases) restrict commercial use. Check the license of every checkpoint and LoRA used, including community ones.
- **Adobe Firefly:** trained on licensed content and marketed for commercial use. It's the lowest-risk option.
- **Copyright:** in several countries (including, by current guidance, the US) purely AI-generated images may not be protected by copyright, while human selection, arrangement and edits can be. **Paint over and edit** final assets, and keep the layered source files as evidence of human work. It also makes the art more consistent.
- **Stores:** Steam asks developers to disclose AI-generated content in the release content survey. Google Play's AI rules are mainly about apps that *generate* content at runtime, but re-check before submitting.
- **Never** put a living artist's name or a studio or franchise name in a prompt, and never upload someone else's art as a reference (same rule as `ART_STYLE.md`: Pinterest is a mood board only).

---

## 8. Reject checklist (drift)

Reject the image (regenerate or inpaint, don't hand-fix the drawing) if any of these is true:
- [ ] Eyes are not two tall plum ovals with a single top-left white highlight (pupils, irises, anime shine, or a missing highlight)
- [ ] Any teeth (except Pip's single notch), tongue or fang
- [ ] A nose on anyone but Wisp
- [ ] Legs, feet or fingers; arms longer than about a quarter of body height
- [ ] Black outline or harsh black shading
- [ ] Wrong number of tails (Musician 2, everyone else 1)
- [ ] Missing or wrong keepsake, or more than one solid real-looking object
- [ ] The costume has become realistic fabric instead of ghost glow
- [ ] Hue is wrong by more than a nudge that colour correction can fix
- [ ] The silhouette no longer matches the black-fill test in `CHARACTERS.md` §3.4
- [ ] Anything scary: dark eye sockets, a menacing grin, claws, dripping shapes, death imagery
- [ ] Looks like an existing franchise character (ask: could a player name where it's from?)
- [ ] Text, letters or a signature anywhere

---

## 9. Prompt log

Add one row per approved (shipped or canon reference) image. Keep the rejected ones out.

| Date | File | Tool and model version | Seed | Blocks used (version) | Reference images | Post-processing | Terms checked |
|---|---|---|---|---|---|---|---|
| | `wisp_neutral.png` | | | STYLE v1, CONSISTENCY v1, CHAR wisp v1, PORTRAIT v1 | none (first) | bg removed, hue → #A8F0E0 | |

**Block versions:** everything above is **v1** (2026-12-25). Bump the version and add a line here when any block changes:
- v1: initial blocks.
- v1.1 (2026-12-25): the Lady's and Pip's haunted full-body poses no longer need scenery (window) or a loose prop (the mouse beside her), so they work as room sprites.

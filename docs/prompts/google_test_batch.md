# Test batch for Google image generation (Nano Banana in Flow / Gemini)

Three test images, to check whether Google's model can match our camera angle, keep the style, and give clean backgrounds, before we make ~300 assets.
Guide images: `art_guides/_test_batch/` (regenerate any time with `python game/tools/make_art_guides.py`).

## Setup (5 minutes)
1. Open **Google Flow** (labs.google/flow) and create a project called "world-scape art". The **Gemini app** works too; the prompts are the same.
2. Choose **image** generation and the newest Nano Banana model (Nano Banana 3, or 2.1). Don't pick "Pro": a source says it's being retired from Flow on 22 Dec.
3. For each test: attach the listed images as references (Flow: "ingredients" / add image; Gemini: the + button), set the aspect ratio, paste the prompt and generate 4 variations.
4. Save the best one or two of each into `art_inbox/` in the project folder (create it; git ignores it) and tell Claude. Claude runs the cut-out tool, puts the art in the game and sends you screenshots.

Flow and Gemini change their menus often. If a button has moved, the idea stays the same: **reference images + prompt + aspect ratio**.

---

## Test 1: the grandfather clock (an item)
**Attach:** Image 1 = `1_clock_guide_9x16.png` · (optional) Image 2 = `1b_clock_context.png`
**Aspect ratio:** 9:16 (portrait) · **Save as:** `art_inbox/foyer_clock_1.png`

```
Image 1 is a grey placeholder block on a magenta background. It shows the exact position, size and viewing angle of a game object. Repaint the block as a beautiful tall Victorian grandfather clock, keeping exactly the same camera angle and silhouette: the clock must fill the same tall box shape, with its top face, its left side and its right side in exactly the same place as the block's. The camera is an isometric game view (2:1 isometric, orthographic, no perspective): we look down at about 30 degrees, and the clock is turned 45 degrees so we see its front-left face and its front-right face.

The clock: warm polished walnut wood with soft carved details, a round cream clock face with elegant black hands and Roman numerals, a small arched crown on top, a long glass window in the trunk showing a brass pendulum, and a little brass trim. It is freshly restored: clean, warm, loved.

Style: 2D painted game asset for a cozy-spooky casual mobile game, soft painterly shading, slightly chunky rounded shapes, clean edges, storybook warmth, high readability at small size. Light comes from the upper left: the top faces are lightest, the left-facing side is mid-tone and the right-facing side is darkest, like the block.

Background: one perfectly flat solid magenta colour (#FF00FF) everywhere around the clock, with no gradient, no floor, no shadow on the ground, no texture and nothing else in the picture.

Avoid: perspective distortion, a different angle, a front-on view, text, a signature, a watermark, a frame, extra objects, a floor or a room, a cast shadow, a photorealistic look, a 3D render look, pixel art.
```

If the angle drifts, regenerate with this line added at the start:
`The most important rule: the clock's outline must match Image 1's block exactly, as if the block were traced.`

---

## Test 2: the empty haunted Grand Foyer (a room shell)
**Attach:** Image 1 = `2_foyer_shell_guide_4x3.png`
**Aspect ratio:** 4:3 (landscape; if that's not offered, 16:9) · **Save as:** `art_inbox/foyer_shell_haunted.png`

```
Image 1 is a simple placeholder of an empty room seen as a cut-away diorama: a square wooden floor, two back walls meeting at the back corner, and a thick base under the floor, all on a magenta background. Repaint it as the empty Grand Foyer of an abandoned haunted Victorian mansion, keeping exactly the same shape, angle and framing: the floor diamond, both walls and the base must stay in exactly the same position and the same size as in Image 1, touching the same edges of the picture. The camera is an isometric game view (2:1 isometric, orthographic, no perspective).

The room is EMPTY: no furniture, no doors, no windows, no stairs, no fireplace, no pictures, no rug, no cobwebs (all of these are added later as separate pieces). Just the room itself, haunted and sad: faded dusty violet-grey patterned wallpaper peeling at the seams, a few cracks in the plaster, dark wood wainscot panels on the lower walls, a dull dusty wooden plank floor with gaps and a few loose boards, cold blue moonlight falling across the floor, soft dust in the air. Moody but gentle and cute, never scary.

Colours: deep purple-black #1B1424, dusty violet #3A3350, cold grey #5E6B73, with a touch of ghostly mint #A8F0E0 in the moonlight. Light comes from the upper left: the right-hand wall is lit and the left-hand wall is in shade.

Style: 2D painted game background for a cozy-spooky casual mobile game, soft painterly shading, clean shapes, storybook look.

Background: around the diorama, one perfectly flat solid magenta colour (#FF00FF), exactly like Image 1.

Avoid: furniture, people, ghosts, text, a watermark, perspective distortion, a different camera angle, cropping the room, a photorealistic look, a 3D render look, pixel art, horror, blood, skulls.
```

**Then the restored version, in the same chat or project:** attach your best haunted result as Image 1 and paste:
```
Image 1 is the empty Grand Foyer of a haunted mansion. Make the same room fully restored, keeping everything in exactly the same place, shape and angle: the same floor, walls, base and framing, and the same flat magenta background. Now it is warm and loved: fresh deep-green patterned wallpaper in good repair, polished honey-coloured wood floor, warm golden lamplight instead of moonlight, clean plaster, glossy wainscot panels. Still empty: no furniture, doors, windows, pictures or rug. Colours: lamp gold #F4C77B, brick red #C8553D, leaf green #6B8F4E, cream #F6EEDC.
```
**Save as:** `art_inbox/foyer_shell_restored.png`

---

## Test 3: Wisp, the ghost cat (a character)
No guide image: Wisp's look comes from the character bible (`docs/CHARACTERS.md` §6).

**Step A: reference sheet** · **Aspect ratio:** 16:9 · **Save as:** `art_inbox/wisp_sheet.png`
```
A character reference sheet for a cozy-spooky casual mobile puzzle game. The character is Wisp, a small round ghost cat. Show the same character three times side by side, all the same size: front view, three-quarter view and back view, in a calm neutral pose, on a plain light grey background, with a row of flat colour swatches underneath.

Wisp: a soft, squashed, round cat-loaf body that glows softly from within, opaque mint green (#A8F0E0) with a soft teal outline (#4FB8A6), never a black outline. Two upright triangular cat ears whose rounded tips flicker like little candle flames in pale mint (#DDFBF4). No legs: the body tapers at the bottom into a ghost tail that ends in a fluffy curled cat-tail tip curling to the right. Two tiny bean-shaped front paws tucked in front. Three thin smoky whisker wisps on each side of the face, like drifting smoke. Two big tall oval eyes in deep plum (#1B1424), each with one small white highlight at the upper left. A tiny lilac triangle nose (#C9B6FF) and a small cat mouth shaped like a "3". A small, lighter, star-shaped glow patch on the chest. A thin lilac ribbon collar with one small round tarnished silver bell.

Style: 2D painted character illustration, soft painterly shading, clean simple chunky rounded shapes, light from the upper left with a soft inner rim light, storybook warmth, cute and friendly, never scary, readable at small sizes.

Avoid: human features, stripes or spots, a second tail, sharp claws or pointed ears, stiff black whisker lines, a gold bell, a bow on the head, a crescent moon, a wide grin, realistic fur, a photo look, a 3D render look, anime eyes, pixel art, text, a watermark, an existing cartoon character.
```

**Step B: the neutral portrait** · **Attach:** Image 1 = your best `wisp_sheet` · **Aspect ratio:** 1:1 · **Save as:** `art_inbox/wisp_neutral.png`
```
Image 1 is the character reference sheet for Wisp, a ghost cat. Draw Wisp exactly as designed in Image 1 (same shapes, colours, collar, bell, ears and style) as a square portrait: head and upper body filling most of the picture, eyes about a third of the way down from the top, turned slightly toward the left, curled tail tip visible at the lower right, centred. Expression: sitting like a loaf, eyes open and curious, cat mouth shaped like a "3", ears up, tail curled neatly.

Background: one perfectly flat solid magenta colour (#FF00FF) everywhere, with no glow halo painted around Wisp (the game adds the glow), no shadow, no texture and nothing else.

Avoid: changing the design, extra characters, text, a watermark, a frame, a black outline, a photo look, a 3D render look.
```

---

### Test 3, round 2: Wisp v2 (fixes after the first try)
The first try was cute and consistent, but it missed the collar and bell (a story item), had teal eyes instead of plum, no chest star, teal blush, and a smooth sticker look that doesn't match the painterly clock and room. The watermark also landed on the tail.

**Step A v2: sheet** · **Attach:** Image 1 = your first `wisp_sheet.png`, Image 2 = `docs/prompts/style_refs/item_style_clock.jpg` · **Aspect:** 16:9 · **Save as:** `art_inbox/wisp_sheet_v2.png`
```
Image 1 is a character reference sheet for Wisp, a small round ghost cat. Keep Wisp's overall body shape, ears with little flame tips, curled tail and pose from Image 1, and redraw the sheet with these changes:
1. A thin lilac ribbon collar (#C9B6FF) around the neck with ONE small round tarnished silver bell hanging at the front, clearly visible in the front and three-quarter views.
2. Eyes: two big tall ovals in deep plum (#1B1424), each with one small white highlight at the upper left.
3. Soft PINK blush ovals (#FF9FB0) under the eyes.
4. A small, lighter, star-shaped glow patch on the chest, under the bell.
5. Whiskers: three thin wisps of pale mint light per side that drift like smoke, not stiff lines.
6. Rendering: match the painterly brushwork, soft shading and warm storybook feel of Image 2 (a painted clock from the same game), while keeping Wisp's own mint colours (#A8F0E0 body, soft teal #4FB8A6 outline, never black).
Front view, three-quarter view and back view side by side, the same size, on a plain light grey background, with colour swatches underneath and NO text or labels. Keep the bottom-right corner of the picture empty.

Avoid: text, labels, a gold bell, a bow on the head, stripes or spots, a second tail, sharp claws, teal eyes, black outline, a sticker or vector look, a photo look, a 3D render look, anime eyes.
```

**Step B v2: neutral portrait** · **Attach:** Image 1 = `wisp_sheet_v2` · **Aspect:** 1:1 · **Save as:** `art_inbox/wisp_neutral.png`
```
Image 1 is the character reference sheet for Wisp, a ghost cat. Draw Wisp exactly as designed in Image 1 (same shapes, colours, plum eyes, pink blush, lilac collar with the small silver bell, chest star, smoky whiskers and painterly style) as a square portrait: head and upper body filling most of the picture, eyes about a third of the way down from the top, turned slightly toward the left, curled tail tip visible at the right side, centred. Expression: sitting like a loaf, eyes open and curious, cat mouth shaped like a "3", ears up, tail curled neatly.

Leave a clear margin of empty background around Wisp, and keep the whole bottom-right corner of the picture empty (nothing of Wisp there).
Background: one perfectly flat solid magenta colour (#FF00FF) everywhere, with no glow halo painted around Wisp (the game adds the glow), no shadow, no texture and nothing else.

Avoid: changing the design, extra characters, text, a frame, a black outline, a sticker or vector look, a photo look, a 3D render look.
```

---

## What to check before telling Claude
1. **Angle:** lay the result over the guide (or flick between them). Do the top and both sides line up? Is that close enough for most generations, or only 1 in 4?
2. **Background:** is it flat magenta, with no gradient or shadow? (Small faults are fine; the cut-out tool handles them.)
3. **Watermark:** is there a **visible** mark (a small sparkle/star) in a corner? If so, tell Claude. The cut-out tool usually removes it when it sits on the background.
4. **Style:** do the three images look like one game? Is it the "beautiful" level you want?
5. **Time per image:** how many tries did each take?
6. **Terms:** check Google's generative AI terms on using the images in a game you sell (Google AI Plus).

## After the test
- Your favourite clock becomes the **style reference**. From then on every item prompt attaches it as "Image 2: the style to match".
- Wisp's approved sheet becomes the reference for all Wisp expressions; every other ghost gets its own sheet first.
- Claude then writes the full prompt set, room by room (`docs/prompts/<room>.md`: every item × 3 styles, shells, guide file names, save-as names).

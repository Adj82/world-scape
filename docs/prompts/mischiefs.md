# Mischief prompt sheets (art Part 6)

The words `make_flow_task.py 6` puts into the Part 6 prompts (the code blocks below are read by the tool, so keep their headings). The designs are in `docs/MISCHIEFS.md`; this file only says how to paint them.

- **What gets painted:** 16 sprites, the 8 Mischiefs and their 8 Hobs, one pose each, saved to `game/assets/art/mischiefs/<kind>_mischief.png` and `<kind>_hob.png` (trimmed, longest side 512). `MischiefArt` uses them the moment they exist, standing bottom-centre on the creature's feet and scaled to its height.
- **The guides:** `godot --path game -s res://tools/render_sprite_guides.gd` draws the code placeholders into `art_guides/mischiefs/`. Each sheet is painted over those drawings, so shapes, sizes and facing stay the same.
- **Four sheets of 4 (2×2):** each row is one creature as a Mischief (left) and as its Hob (right). The Hob is "the same body, two paint jobs", and painting the pair in one picture is the surest way to keep them alike. That's 4 generations instead of 2 sheets of 8, which cost the same per picture but would mix 8 different descriptions in one prompt.
- **Backgrounds:** the purple and pink creatures (Dustling, Hushling, Button-imp, the shadows) go on green, and the green and mint ones (Thistlewick, Mothkin) go on magenta, so the cutout never eats a creature's own colour.
- **Style:** the same storybook style as the cast. If the cast is already painted (Part 5), the painted Wisp is the style reference; otherwise the item style reference.
- **No halos:** the luna moth's and the lanterns' glow is drawn by the game behind the art (`hob_glow` in `MischiefArt.KINDS`), so the paintings have none (a halo would key badly against the background).

## Shared blocks

### STYLE BLOCK
```
2D painted creature illustration for a cozy-spooky casual mobile puzzle game, soft painterly shading with clean simple shapes, slightly chunky rounded forms, gentle soft coloured outline that is never black, light coming from the upper left, soft inner rim light, storybook warmth, cute and friendly, never scary, easy to read at a very small size, no text
```

### FAMILY BLOCK
```
Rules for every creature: a tiny house spirit about the size of a teacup, made from one thing found in its room, cute, with soft rounded edges, no teeth, no claws, no sharp spikes and no fingers. Each creature has its own body shape and colours. They all share the same eyes: a haunted Mischief has two small round glowing mint-green dot eyes (#A8F0E0) with no pupils; a happy Hob has two small dark eyes, each with a tiny warm gold glint, and a small smile.
```

### MISCHIEF STATE
```
It is a haunted Mischief: cheeky and a little grubby, its colours faded and dusty, with a sly, mischievous look
```

### HOB STATE
```
It is a happy Hob: the SAME creature, with the same body and silhouette as the one on its left, now clean, its colours rich and warm, cheerful, with its one small accessory
```

### NEGATIVE
```
anything scary or creepy, teeth, fangs, claws, sharp spikes, a tongue, red eyes, pupils with irises, anime eyes, sewn-on eyes, realistic insect details, a black outline, a photorealistic look, a 3D render look, pixel art, text, letters, a signature, a frame or border, scenery, a floor, cast shadows, a glow halo around the creature, a famous cartoon character
```

## The creatures

### Grand Foyer: Dustlings → Polish-hobs

**MISCHIEF: dustling**
```
a Dustling: a wide, low, fuzzy little cloud of house dust as soft as a dust bunny, lilac-grey, made of five or six soft puffs clumped together, two long floppy dust ears drooping to the sides, no legs and no arms, floating just above the ground, a short trail of three small dust puffs drifting off behind it to the left, a sneezy, scrunched-up little face
```

**HOB: dustling**
```
a Polish-hob: the same fluffy dust-cloud body with its floppy ears, now clean, soft cream white and neatly fluffed, the ears perked up, a tiny gold feather duster on a little wooden handle poking out of its fluff on the right, no dust trail
```

### Kitchen: Crumblins → Little bakers

**MISCHIEF: crumblin**
```
a Crumblin: a small square crouton of bread standing on four short stubby legs, a blocky craggy body in burnt-toast brown with a lighter toasted crust along the top, little crumb freckles, round stuffed cheeks with a soft blush, balancing a stolen breadcrumb bigger than its head on top of itself, greedy and very pleased with itself
```

**HOB: crumblin**
```
a Little baker: the same square crouton body on four stubby legs, now golden-baked and fresh, a floppy white cook's cap on top, a dab of white flour on its face, a shiny red cherry with a little green stalk beside it on the right instead of the crumb, proud
```

### Library: Inkmites → Bookbinder-hobs

**MISCHIEF: inkmite**
```
an Inkmite: a small glossy drop of midnight-blue ink shaped like a teardrop standing upright, round at the bottom and pointed at the top, a little quill-nib-shaped tail sticking out at the lower right, one bright glossy shine at the upper left, sneaky and sly
```

**HOB: inkmite**
```
a Bookbinder-hob: the same glossy ink-drop body, now warm sepia brown, tiny round wire reading glasses over its eyes, a red ribbon bookmark tied around its middle like a scarf with one end hanging down, studious and happy
```

### Music Room: Hushlings → Hummers

**MISCHIEF: hushling**
```
a Hushling: a slow, low, wide snail made of dusty plum velvet, its soft body stretched long along the ground, a small round head at the front on the right with its eyes closed sleepily into two thin mint-green lines, its shell a curled old brass ear trumpet, tarnished dull and a little dented, the trumpet's open bell pointing up and back to the upper left
```

**HOB: hushling**
```
a Hummer: the same velvet snail with its ear-trumpet shell, now soft rose-pink velvet, the shell polished to bright shining gold brass, its eyes open and happy, one tiny gold music note floating up out of the trumpet's bell
```

### Nursery: Button-imps → Toy-menders

**MISCHIEF: button_imp**
```
a Button-imp: a little stacked totem of three mismatched round sewing buttons, the biggest at the bottom and the smallest on top as its head, its face on the top button and button holes on the lower two, faded pastel colours (faded rose at the bottom, faded blue in the middle, faded cream on top), two thin loopy arms of grey yarn, a tiny hat made from a striped lilac sock cuff, springy and giggly
```

**HOB: button_imp**
```
a Toy-mender: the same stack of three buttons, now bright and clean (cherry red at the bottom, sky blue in the middle, sunny yellow on top), pink yarn arms, a shiny silver thimble worn as a helmet, holding a long silver sewing needle upright like a lance in its right arm, proud
```

### Garden: Thistlewicks → Bumble-hobs

**MISCHIEF: thistlewick**
```
a Thistlewick: a soft round thistle flower head, fluffy rather than prickly, dusty lavender, with a little green cup of leaves under it, standing on two long thin grey-green flower-stalk legs like stilts, with tiny leaf feet, tiptoeing nervously
```

**HOB: thistlewick**
```
a Bumble-hob: the same thistle head on its two long stalk stilts, now golden yellow and fuzzy like a bumblebee with two soft brown stripes, two tiny clear bee wings at the back, fresh green stalk legs and leaf feet, cheerful
```

### Attic: Mothkins → Luna moths

**MISCHIEF: mothkin**
```
a Mothkin: a small fluffy moth seen from the front with its wide lacy wings spread, ash grey and dusty, the wings nibbled full of little round holes, a fluffy round body in the middle, two feathery antennae, hovering
```

**HOB: mothkin**
```
a Luna moth: the same small fluffy moth with its wings spread, the wings whole again with no holes, pale mint green with lighter edges, softly lit from inside, dreamy
```

### Ballroom: Waltzing shadows → Lantern-lights

**MISCHIEF: shadow**
```
Waltzing shadows: one pair of flat shadow silhouettes dancing together, a lady in a long flared ball gown on the left and a gentleman in a tailcoat on the right, holding hands mid-waltz, deep indigo and slightly see-through like real shadows, smooth flat shapes with no faces, only two tiny glowing mint dot eyes on each round head, graceful and a little sad
```

**HOB: shadow**
```
Lantern-lights: the same dancing pair holding hands, each dancer now a round paper lantern in warm orange with thin darker ribs, lit warmly from inside, a small round lantern head on top of each with two happy dark eyes and a smile, the lady's lantern a little wider at the bottom like her gown, joyful
```

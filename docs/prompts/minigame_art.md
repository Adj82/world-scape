# Mini-game art prompt sheets (art Part 7)

The words `make_flow_task.py 7` puts into the Part 7 prompts (the code blocks below are read by the tool, so keep their headings). Part 7 paints what's still drawn in code around the three mini-games and in the menus. The bottles, boards and vines stay code-drawn: they animate, pour, light up and change shape every level.

| Job | Saved to | Notes |
|---|---|---|
| 3 backdrops | `game/assets/art/minigames/<lab\|seance\|garden>_bg.png` | Full pictures, 16:9, no cutout. The sparkle mark is painted out of the corner and the picture is cropped to 1920×1080 (`cutout.py`). |
| 1 icon sheet | `game/assets/art/ui/<star\|coin\|potion_sort_icon\|seance_icon\|cursed_vines_icon>.png`, `minigames/candle.png` | The star and coin of the HUD, the three game-picker pictures, and an unlit candle. |
| 1 table | `game/assets/art/minigames/seance_table.png` | The round velvet table under the Séance board. |

- **The guides:** `godot --path game -s res://tools/render_sprite_guides.gd` draws the code versions into `art_guides/minigames/`.
- **Why the candles and the table are separate pieces:** the game puts them at the board and lights the flames itself (`GameBackdrop.candles()`), so they line up on any screen shape. A candle painted into the backdrop would end up somewhere else on a 20:9 phone, with its flame floating beside it. So the backdrops have **no candles and no table**.
- **After a backdrop lands:** check by eye that the board and the side panels sit well on it and that the lab's sill candle stands on the sill (move it in `candles()` if not).

## Backdrops

### BACKDROP STYLE
```
2D hand-painted background for a cozy-spooky casual mobile puzzle game, soft painterly brushwork, gentle storybook lighting from the upper left, deep muted night colours (plum, indigo, slate blue) with a few small warm accents, soft edges, a little darker towards the corners, calm and inviting, never scary, no text
```

### BACKDROP RULES
```
This picture sits BEHIND the game, so keep it calm and simple, with soft contrast and no small busy details in the middle. No characters, no creatures, no people, no candles, no lamps or lanterns, no furniture in the middle, and no text, letters or signs anywhere. A straight-on front view, with no strong perspective. Fill the whole picture edge to edge: no border, no frame, no flat background colour. Keep the bottom-right corner plain and dark.
```

**SCENE: lab**
```
a cosy-spooky alchemist's potion lab at night: a wall of old purple-grey stone blocks filling the picture; on the upper left a tall arched window with a dark blue night sky and a pale full moon, with a wooden window sill under it; a soft, faint cool moonbeam slanting down to the right from the window; on the upper right a high wooden shelf with a few glass jars of coloured potions and some old books. The big middle of the picture is open, plain, slightly darker stone wall with nothing on it (the game's potion bottles stand there). Keep the window, its sill and the shelf at the size and in the place Image 1 shows them.
```

**SCENE: seance**
```
a Victorian séance parlour at night: deep plum damask wallpaper with a faint diamond pattern covering the wall, and dark carved wooden wainscot panelling along the bottom part of the wall, its top edge at the height Image 1 shows. Heavy dark velvet curtains may hang down the far left and far right edges. Everything else stays calm, evenly patterned wall, with no pictures, windows or furniture (the game board and its table go in the middle).
```

**SCENE: garden**
```
a moonlit walled garden at night: a deep blue night sky with small stars across the top, a pale full moon on the upper right, dark rounded treetops along the horizon, and below them an old mossy stone garden wall filling the lower two thirds of the picture, with a stone coping along its top; ivy hangs down the wall only at the far left and far right edges, and a strip of dark grass runs along the bottom. The middle of the wall is plain mossy stone with no plants, gates or objects (the game board goes there). Keep the wall's top edge, the moon and the ivy where Image 1 shows them.
```

## Icons and pieces

### PIECE STYLE
```
2D painted game icon for a cozy-spooky casual mobile puzzle game, soft painterly shading, clean simple chunky shapes, gentle soft warm outline that is never black, light from the upper left with a soft shine, storybook warmth, easy to read at a small size, no text
```

**ICON: star**
```
a plump five-pointed star in warm gold with softly rounded points, a darker gold rim and a gentle shine at the upper left: the game's star currency
```

**ICON: coin**
```
a round gold coin seen straight on, with a raised rim and a small friendly ghost shape embossed in the middle (a rounded dome with two dot eyes), a soft shine at the upper left
```

**ICON: potion_sort_icon**
```
three small corked glass potion bottles standing side by side, filled with red, blue and green potion, the glass clear and dark with a soft shine
```

**ICON: seance_icon**
```
a small square séance board: a 3x3 grid of soft coloured tiles (peach, sky blue, mint green and lilac) in a thin dark frame, with one tiny friendly white ghost sitting on the middle tile
```

**ICON: cursed_vines_icon**
```
a small square board of 3x3 tiles, some warm gold and some dark, with a curling green vine with little leaves running across it in an S shape and ending in a leaf-shaped arrow tip pointing right
```

**ICON: candle**
```
a plain unlit cream wax pillar candle with a little wax drip near the top and a short dark wick, standing in a small round brass candle holder; no flame, no glow, no smoke
```

**TABLE: seance_table**
```
a round séance table seen from directly above, covered with a deep plum velvet tablecloth with soft folds and a lighter sheen at the upper left, a gold fringe hanging all around its edge, and a thin gold embroidered ring just inside the edge; the middle of the cloth is plain (a game board will cover it) and nothing stands on the table
```

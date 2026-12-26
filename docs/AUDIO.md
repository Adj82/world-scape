# world-scape: Audio direction

How the game should sound, what the code expects, and how the music and sound effects are made. The shipped audio is our own music played by real recorded instruments, plus effects built from real recordings; `docs/AUDIO_CREDITS.md` lists the sources (all public domain). Items marked **[DECIDE]** are defaults chosen to keep moving. Change them whenever you want.

## 1. The sound in one line

**A haunted music box that slowly warms up.** The mansion is a little spooky but never scary. Every room you restore makes the house sound cosier. Think wind-up music boxes, celesta, pizzicato strings, soft pads, glass bells and a hint of breathy "ooh" voices. Use no jump scares, no screams, no harsh dissonance and no heavy drums. Everything should be safe for all ages and pleasant on a loop for an hour.

## 2. Where the sounds live (what the code expects)

| What | Path | Format the code accepts |
|---|---|---|
| Music | `game/assets/audio/music/<track>.ogg` or `.wav` | OGG Vorbis (recommended) or WAV. If both exist, `.ogg` wins. |
| Sound effects | `game/assets/audio/sfx/<name>.wav` or `.ogg` | WAV (recommended for short sounds) or OGG |

- The **`Audio` autoload** (`game/core/audio.gd`) plays everything.
  - `Audio.play("<name>")` plays a sound effect.
  - `Audio.play_music("<track>")` crossfades to a track, and `Audio.stop_music()` fades it out.
  - A missing file is skipped silently, so the code can name sounds that don't exist yet.
- **Buses:** the code creates a `Music` bus (at **−3 dB** **[DECIDE]**) and an `SFX` bus at runtime, both feeding `Master`. If someone later adds a bus layout with those names, the code uses it instead.
- **Music follows the screen automatically:**
  - The mansion and every other screen play `mansion`.
  - Each mini-game plays the track named after its id (`potion_sort`, `seance`, `cursed_vines`). A game with no track of its own falls back to `mansion`.
  - Going to the next level of the same game does not restart the music.
- **An explicit call overrides the auto-switch until the next screen change.** For example, the mansion view may call `Audio.play_music("finale")`. It can also set `Audio.hub_track = "finale"` so the mansion keeps playing the finale track once the house is fully restored.
- **Crossfade:** music crossfades over **1 s** between two players. Asking for the track that is already playing does nothing.
- **The Music setting applies at once.** Turning it off fades the music out. Turning it on fades back into the right track, resuming where it stopped.
- **Ducking:** when `win` or `fanfare` plays, the music dips by **6 dB** for about 1 s and then comes back.
- **Every button** plays `tap` automatically, at −6 dB.

### Loop requirements (music)

1. **The loop is the whole file.** The loop runs from the first sample to the last. Don't use an intro or outro, and don't leave silence at either end.
2. **The seam must be inaudible.** Reverb and delay tails that run past the end must be folded back onto the start. Most DAWs call this "render as loop", or you can render 2 loops and keep the second.
3. **Loop on a bar line,** so the music, harmony and rhythm all flow from the last bar into the first.
4. **Set the loop flag on import:**
   - OGG: Import dock → **Loop: On**.
   - WAV: **Loop Mode: Forward**, Begin 0, End −1.

   The code also forces looping at runtime, but `tests/test_audio.gd` checks the import flag so it can't be forgotten.

## 3. Music: one brief per track

All tracks are gentle, with soft attacks, warm low-mids and nothing piercing above about 8 kHz. They should sit under the sound effects and never compete with them.

| Track | Plays on | Mood | Tempo / meter | Key | Instruments | Length |
|---|---|---|---|---|---|---|
| `mansion` | Mansion view, map, menus | Cozy-spooky. Starts minor and mysterious, opens into major and homely. The main theme of the game. **Grows in layers** (below). | ~72 BPM, **3/4 waltz** | A minor → C major | Base: music box (harp plus glockenspiel) over soft violas and cellos. Layers add the rest | 80 s (32 bars) |
| `potion_sort` | Potion Sort | Playful, plucky, bubbly. A cheerful witch's kitchen. | ~120 BPM, 4/4 | C major | Marimba and ocarina lead, plucked strings, clarinet, woodblock, real water bubbles | 64 s |
| `seance` | Séance | Mysterious, airy, slow, thoughtful. Candles and a crystal ball. Calm enough to think over. | ~54 BPM, 4/4, floating | D minor (Dorian colour) | Hand chimes and glockenspiel, singing wine glasses, low strings, a breathy recorder as the "ooh" | 71 s |
| `cursed_vines` | Cursed Vines | Light, bouncy, a little sneaky tension. Something rustles in the garden. | ~104 BPM, 4/4, staccato | E minor (B7 turnarounds) | Plucked violins, tiptoe xylophone, clarinet, sneaky bassoon bass, soft shaker | 74 s |
| `finale` | Room restored and ghost freed moments, end of the mansion (called explicitly) | Warm, hopeful, fuller, a little emotional. "Home again." | ~76 BPM, 4/4 | D major | Flute, then solo violin, over strings, horn, harp and glockenspiel | 76 s |

### The house music grows (layered `mansion`)

The hub theme gains **one instrument per freed ghost**, so progress is something you can hear. `mansion` is only the base. `mansion_layer1` … `mansion_layer8` play in perfect sync on top of it, and the code fades each one in when its room's ghost is freed (`Audio.set_music_layers`). After the finale all eight play. Each layer is that ghost's own instrument (their leitmotif colour, docs/INSPIRATION.md A1):

| File | Joins when freed | Instrument |
|---|---|---|
| `mansion` | always | Music box melody over soft strings: the lonely, sleeping house |
| `mansion_layer1` | Foyer (the Doorkeeper) | French horn, a slow dignified line |
| `mansion_layer2` | Kitchen (the Cook) | Plucked strings, "oom-pah-pah" |
| `mansion_layer3` | Library (the Scholar) | French harpsichord, broken chords with a turn at each phrase end |
| `mansion_layer4` | Music Room (the Musician) | Solo violin countermelody under the tune |
| `mansion_layer5` | Nursery (Pip) | Toy piano (a tubular glockenspiel) answering the tune up high |
| `mansion_layer6` | Garden (the Gardener) | Squeezebox (a chromatic harmonica) breathing the chords |
| `mansion_layer7` | Attic (the Lady) | Singing wine glasses, one high note per bar |
| `mansion_layer8` | Ballroom (the ball) | Concert harp sweeping over each bar |

**In the finale** each ghost's stem plays solo under their goodbye (`Audio.solo_music_layers`: that stem at +6 dB, the base at -14 dB, the rest silent), then all eight together as the ghosts rise. So each stem should also sound complete on its own over a quiet base: a real phrase, not just a texture.

**Rules for real stems:** every stem is exactly as long as `mansion` (same tempo, same bars; the test checks this), exported from one session with the master bus untouched, so they add up to the full mix. Each stem should sound OK on top of the base alone, because players hear them in order (base + 1, base + 1 + 2, …). Keep the base itself complete and musical: it plays alone for the whole first room.

**Length of real tracks:** aim for **60–120 s** per loop, because longer loops feel less repetitive in long sessions. The test allows 30–180 s for OGG.

**[DECIDE]** Should each room eventually get its own variation of the `mansion` theme (Kitchen: a bit jazzier; Library: slower and woodier)? It's cheap to add later: one track per room plus a `hub_track` switch in the mansion view.

**[DECIDE]** The track moods, keys and tempos above are placeholder choices made while building the system.

## 4. Sound effects

Keep them short (the test allows 3 s, ringing tail included). Mono is fine. Loudness is set per sound in `LEVELS` in `make_sfx.py`; peaks stay under −1 dBFS.

| Name | Where it plays | What it should sound like | Length |
|---|---|---|---|
| `tap` | Every button (auto, −6 dB) | Tiny soft wooden pop | 0.09 s |
| `pour` | Potion Sort, liquid poured | Short bubbly glug, descending | 0.49 s |
| `chime` | Bottle completed, decor chosen | Bright two-note chime | 1.7 s |
| `error` | Wrong move, blocked vine, wrong ghost | Low soft "bonk" or buzz. Gentle, not punishing. | 0.64 s |
| `swish` | Vine pulled out | Quick upward leafy swish | 0.25 s |
| `coin` | Coins earned/spent, result popup | Two quick high blips | 0.81 s |
| `win` | Level won (ducks music) | Rising happy arpeggio | 2.0 s |
| `sparkle` | Mansion task done, game sparkle | Glittery shimmer | 1.3 s |
| `ghost` | Ghost freed | Airy rising whoosh with a little vibrato. Relief, not fear. | 2.9 s |
| `fanfare` | **Room completed** (ducks music) | Bright arpeggio landing on a ringing major chord with bell sparkles | 2.9 s |
| `unlock` | **Room unlocked / map reveal** | Soft magical whoosh into a two-note chime | 2.4 s |
| `page` | **Each dialogue line** | Very soft paper flick plus a tiny blip. Mastered quiet (≈ −7 dBFS peak). | 0.18 s |
| `daily` | **Daily gift claimed** | Pop, quick jingle, sparkly trill | 1.9 s |
| `reward` | **Ad reward granted** | Coin shower that thins out | 1.7 s |
| `note` | **Each repair** (a rising scale), instruments tapped (a little phrase) | One soft celesta/music-box note on **C4** exactly: the code pitches it up two octaves, so it must be in tune | 2.2 s |
| `tick` | Grandfather clock tapped | Tick ... tock (two woody clicks) | 0.54 s |
| `creak` | Chairs, doors, beds, the rocking horse tapped | Short friendly wood creak | 0.83 s |
| `tinkle` | Lights, glass, mirrors tapped | A few tiny high glass bells | 1.2 s |
| `rustle` | Plants, flowers, garlands tapped | Leaves brushed | 0.40 s |
| `knock` | Anything else tapped (rugs at a lower pitch) | One soft wooden "tok" | 0.14 s |
| `boing` | The jack-in-the-box tapped | Springy toy boing | 0.63 s |
| `shutter` | Wisp's camera (before/after photo) | Old camera click-whirr-click | 0.25 s |
| `bong` | The clock strikes midnight (12 times, ~0.55 s apart) | One deep grandfather-clock bell strike, long tail | 2.8 s |
| `giggle` | A Mischief tapped, a Hob found (with the creature's own sound) | Three tiny rising chirps, cheeky, not a human laugh | 0.27 s |
| `sneeze` | Dustlings tapped (Foyer) | A tiny "tchoo!": breathy rise, then a puff | 0.34 s |
| `crunch` | Crumblins tapped (Kitchen) | A dry crunchy nibble | 0.33 s |
| `blop` | Inkmites tapped (Library) | A glossy liquid "blop" | 0.18 s |
| `hum` | Hushlings tapped (Music Room) | A muffled, sleepy low hum with a slow wobble | 0.90 s |
| `poof` | Thistlewicks tapped (Garden), and **every Mischief turning into a Hob** when a ghost is freed | A soft airy poof with a sparkle | 1.0 s |
| `flutter` | Mothkins tapped (Attic) | A quick soft flutter of wings | 0.40 s |

Button-imps reuse `boing` and the Waltzing shadows reuse `swish` (`MischiefArt.KINDS` names each creature's sound).

When a sound needs to vary, the code changes its pitch (`Audio.play("swish", randf_range(0.9, 1.15))`), so one good file is enough.

## 5. File format and loudness targets

| | Music | SFX |
|---|---|---|
| Format | **OGG Vorbis**, quality ~5 (≈ 112–128 kbps), 44.1 kHz, stereo OK | **WAV** 16-bit PCM, 22.05–48 kHz, mono preferred (OGG also works) |
| Loudness | about **−18 LUFS** integrated, true peak ≤ **−3 dBTP** (the mansion base alone is about −22, the full house about −17) | set by feel in `LEVELS`, peak ≤ **−1 dBFS** |
| Size | ≤ 3 MB per track | as small as practical |

**Why OGG for music:** a 90 s stereo track is about 15 MB as WAV but about 1.3 MB as OGG, and APK size matters on Android. 

## 6. How to drop in a real file

1. Name it exactly as in the tables: `mansion.ogg`, `fanfare.wav` and so on.
2. Put it in `game/assets/audio/music/` or `game/assets/audio/sfx/`. **Delete the placeholder** with the same name and its `.import` file, so the old file doesn't ship too.
3. Open the editor (`godot --path game -e`) or run `godot --path game --headless --import`.
4. **Music only:** select the file → Import dock → OGG: **Loop: On**, or WAV: **Loop Mode: Forward** → Reimport. You can also edit `<file>.import` directly: `loop=true` for OGG, or `edit/loop_mode=2` for WAV.
5. Run `godot --path game --headless -s res://tests/test_audio.gd`. It checks that every file exists, has the right format and length, that music loops and that SFX don't.
6. Listen in game, especially the loop seam and the volume against the SFX.

### Changing the shipped audio

`make_music.py` holds every melody, chord and mix level as text, and `make_sfx.py` holds one small function per sound. To change one:

1. Once per machine: `pip install numpy scipy soundfile soxr pyloudnorm`, have `ffmpeg` installed, then `python game/tools/audio_lib.py fetch` (about 3.5 GB of recordings into `audio_samples/`, which git ignores).
2. Edit, then run `python game/tools/make_music.py <track>` or `python game/tools/make_sfx.py <name>`.
3. Run `godot --path game --headless --import` and the audio test. A brand new track also needs `loop=true` in its `.import` file; the existing ones have it.

## 7. Making audio with AI tools

Nothing shipped today was made this way. These notes stay for later experiments.

Before using any AI music or SFX tool:

- **Check that its terms allow commercial use** in a paid or ad-supported mobile game. Check whether you need a paid plan, and whether you own the output or only get a licence to it. Keep a screenshot or copy of the terms with the date.
- **Save every prompt you used** in `docs/prompts/audio/<file name>.md`: the tool, its version or model, the date, the prompt, the settings and which take you picked. It's the same rule as for art (`ART_STYLE.md` §7).
- Never ask for "in the style of <named artist or game>". Describe the sound instead.

### Music prompt template

Reuse the **style block** for every track so they sound like one soundtrack, and change only the **track block**.

> **Style block:** Instrumental video game background music for a cozy, slightly spooky puzzle game about restoring a haunted mansion. Gentle, warm and whimsical, safe for children. Music box, celesta, pizzicato strings, soft string pads, glass bells. Soft dynamics, no drum kit, no vocals with words, no harsh or scary sounds. Seamless loop, no intro, no ending, no fade.
>
> **Track block (`mansion`):** Slow 3/4 waltz, about 72 BPM, A minor moving to C major. A music-box melody over a soft pad and a gentle bass on beat one. Starts mysterious, turns homely and comforting. 90 seconds.

Track blocks for the others:

- **`potion_sort`:** Playful bubbly 4/4, about 120 BPM, C major. Pizzicato and plucked melody, little bubble sounds, light and cheerful like a friendly witch's kitchen.
- **`seance`:** Slow airy 4/4, about 54 BPM, D minor with Dorian colour. Glass bells, long soft pads, breathy wordless "ooh" choir, low drone. Mysterious and calm, good for thinking.
- **`cursed_vines`:** Light bouncy 4/4, about 104 BPM, E minor. Staccato plucks, bouncy bass, soft shaker, a little sneaky tension but still cute.
- **`finale`:** Warm hopeful 4/4, about 76 BPM, D major. Flute melody, strings, celesta arpeggios, bells. Fuller and a little emotional, the feeling of a home brought back to life.

### SFX prompt template

> Short game UI sound effect, cozy and gentle, for a children-friendly haunted-mansion puzzle game. **<description from the SFX table>**. Clean start, no reverb tail longer than 0.3 s, no background noise, mono, **<length>** seconds.

## 8. Ideas for later

- **Ghost leitmotifs:** each ghost (the Doorkeeper, the Cook, the Scholar and so on) gets a 3–4 note motif. It plays in their dialogue and appears in the `finale` when they're freed.
- **The house sounds more alive as you restore it:** add one instrument layer to the `mansion` loop per restored room, using stems that start muted. This needs layered stems, not a single file.
- **Room ambience beds:** a crackling fireplace in the Foyer, a simmering pot in the Kitchen, page rustles in the Library, very quiet under the music.
- **A short "stinger"** (2–3 s) when a ghost is freed, instead of `ghost` plus music.
- **Music Room payoff:** the Music Room (The Musician) could be where the house gets its "real" soundtrack back. Restoring the gramophone or piano there could swap the music-box `mansion` loop for a fuller arrangement.

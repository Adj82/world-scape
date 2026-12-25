# world-scape: lore & voice pack

> For the owners to review. The game data is `game/mansion/data/lore.json`. Sections 3–6 below are generated from that file, so edit the JSON and regenerate rather than editing this doc by hand.
> **Status (2026-12-25):** the rooms branch is merged, and every page's task exists in its own room (`tests/test_lore.gd`). Built so far: found pages (a paper popup after their repair), keepsakes (in each room's 100% chest), the journal on the house map (`LoreBook`), and Wisp's `page_found`, `milestone` and `room_complete` lines. The solicitor's letter waits in the journal from the start rather than popping up before the intro, to keep the first session short. The sale question is settled in STORY.md: the Lady did sign the house over, and the sale never went through. Not wired yet: map captions, tips, idle lines and the other Wisp pools.
>
> **[DECIDE]** means a placeholder the owners should confirm. **[RECONCILE]** means a plot detail that has to be checked against `docs/STORY.md` (written on another branch) before it ships. In the JSON, every item with `"reconcile": true` is one of these.

## 0. What's canon, and what this pack adds

**Canon I built on (not changed):**
- GDD §4: premise, cast, tone. Sealed for 50 years; the mystery is solved in the Attic; Ballroom finale.
- `rooms.json` on `main`: intro, Foyer, Kitchen and Library greetings and freed lines, `wisp_cheers`.
- The in-progress rooms branch (`worktree-wf_d4909bcc-8e1-1`, not merged yet). It adds rooms 4–8 with real task ids, plus these beats that I treated as canon:
  - The Child is called **Pip**, the Lady's daughter. **Wisp was Pip's kitten.**
  - The final song was to be played at midnight at the **Midsummer Ball**, but the Lady slipped away before the first note.
  - The family had to move far away. Pip hid **Mama's attic key in the garden fountain**.
  - The vines crept down **from the attic window**. They grew "from a wish, a sad one".
  - The Lady's last diary page: *"I wish the house would sleep until our family comes home."*
  - Pip grew up far away and wrote the letter (signed **"P."**) that brings the player here. The house woke up for family.
  - The Ballroom finale ends with the Musician finally playing the song.

  I used that branch's task ids for rooms 4–8, so the pages already point at real tasks. They're still flagged **[RECONCILE]** because that branch isn't merged.

**This pack adds:**
- Personalities and visual designs for the cast.
- 7 album mementos.
- 24 found pages that make up a side-story.
- A Wisp voice pack of about 150 lines.
- Haunted, restored and locked captions for the house map.

## 1. The cast

The ghosts are all the same soft, round, scallop-hemmed body (as `GhostArt` draws today). Each is told apart by **one silhouette accessory**, **a body shape tweak** and **one small story prop**. The accessories match `ui/ghost_art.gd` on the rooms branch, so the placeholder art and these designs agree. Glow is ectoplasm mint `#A8F0E0` for everyone except the Lady, who glows soft lilac `#C9B6FF`. Her colour marks her as the one whose wish holds the house.

Originality guardrails: no sheet-over-head ghosts, no big-headed friendly-boy ghost, no black witch cat. Wisp's look is built from the story (Pip's ribbon, a smoke-curl tail), not from any existing mascot.

### Wisp (guide; everywhere)
- **Who:** Pip's kitten. The Cook found her curled up in the biscuit tin the last spring before the house slept. She has waited fifty years for someone to open the door.
- **Personality:** chatty (fifty years of saved-up talking), curious, a little dramatic, proud of her job, easily distracted by moths and dust bunnies. Fiercely loyal. Under the jokes, she misses Pip.
- **Voice rules:**
  - Short bubbles of 3–12 words.
  - Says "Mrrow!" when excited.
  - Cat puns now and then, roughly one line in four. Never two puns in a row.
  - Talks about naps, cream and fish.
  - Calls the player nothing in particular (no "human!" spam). "Clever human" is a once-in-a-while joke.
  - In the Nursery, Attic and late game she's allowed one quiet, sincere line.
- **Design:**
  - Body: about 60% the size of a ghost. Round, with two pointed ears (lilac inside).
  - **Tail:** instead of a scalloped hem, her back half thins into a single curling wisp of smoke. That's her name, and her silhouette.
  - **Faded pink ribbon** tied round her neck with a small bow. It's a scrap of Pip's hair ribbon, and the visual link to Pip.
  - A tiny notch in her left ear (Pip's knitted mouse "bit" her; she tells it as a battle).
  - Face: big round eyes and a small "w" cat mouth.
- **Poses:** float, loaf (napping), tail curled into a "?" (curious), and a spin when cheering.

### The Doorkeeper (Grand Foyer)
- **Personality:** stern, formal, rule-bound ("wipe your feet"). Sentimental underneath. He has guarded the entrance for forty years and calls the player "young one".
- **Voice:** clipped sentences, "Hmph.", proper titles ("Mr.", "Madam"), and times to the minute. Never jokes on purpose.
- **Design:**
  - The tallest ghost, a slightly squared-off egg that stands very straight.
  - Navy peaked cap with a gold band.
  - A white walrus moustache curl.
  - **One brass coat button sewn on with crooked pink thread** (his memento). It's the one warm colour on him.
- **Idle:** checks a pocket watch, then straightens his cap.
- **Stuck because:** he's still holding the door for the Lady, who said "Don't lock up yet."
- **Relationships:**
  - A decades-long fond rivalry with the Cook. She feeds him, and he steals her biscuits.
  - Pip hides his keys.

### The Cook (Kitchen)
- **Personality:** warm, bossy-loving, always the first one awake. She thinks every problem is a missing meal.
- **Voice:** "dear", food comparisons, capital-letter orders ("Eat it SITTING DOWN"), and loving exasperation.
- **Design:**
  - The roundest, widest ghost.
  - A puffy chef's toque, brick-red cheeks (`#C8553D`) and a flour smudge on her nose.
  - Carries a wooden spoon.
- **Idle:** tastes an invisible soup and nods.
- **Stuck because:** there's nobody left to feed.
- **Relationships:**
  - Mother hen to the whole house.
  - Found Wisp in her biscuit tin.
  - Has a sister by the sea she meant to move in with.

### The Scholar (Library)
- **Personality:** precise, absent-minded, gently pompous, very kind. She's been "lost in a paragraph" for fifty years. She writes the house history: ninety-nine chapters, with Chapter 100 left blank.
- **Voice:** footnotes and qualifications, loses her thread mid-sentence, "Shh!", and library jokes ("return the books on time").
- **Design:**
  - A tall, narrow candle-flame shape.
  - Round brass spectacles (often missing), an ink smudge on her cheek, and a quill tucked where an ear would be.
  - Two or three small books orbit her slowly.
- **Idle:** pushes up her spectacles, which aren't there.
- **Stuck because:** she lost her place, and she couldn't bear to write "The Last Midsummer".
- **Relationships:**
  - Taught Pip to read and stargaze.
  - Argues with the Gardener about Latin plant names.
- **[DECIDE] gender:** canon never says. I wrote her as "she" (only one page uses a pronoun: the dance card) to balance the cast at three women, three men and a child. That's an easy swap.

### The Musician (Music Room)
- **Personality:** elegant, melancholic and gentle, with a dry wit. Everything is tempo to him: "she liked her waltzes slow, so nobody ever had to hurry". He was the Lady's music master when she was a girl, and became her oldest friend.
- **Voice:** soft, unhurried, musical words (bars, rests, tempo) used as feelings. Few exclamation marks.
- **Design:**
  - Slim and graceful, with a long tapering tail that sways like a conductor's flourish.
  - A black bow tie, and closed eyes when listening.
  - A faint trail of lilac sound-rings when he speaks.
- **Idle:** conducts something nobody else can hear.
- **Stuck because:** he never played the final song. Waltz No. 31 has no ending.
- **Relationships:**
  - Wrote the Lady thirty Midsummer waltzes.
  - Gave baby Pip a music box.
- **[RECONCILE]:** I kept the Musician and the Lady as a lifelong friendship (teacher, then dear friend), not a romance. That's safer for all ages and fits "my dear old friend". If STORY.md implies more, the letters still read fine.

### The Child, Pip (Nursery)
- **Personality:** playful, mischievous, the best hider in the house, fiercely loving. Her logic is perfectly sensible to a seven-year-old: "boxes are for hiding things, not for taking them away".
- **Voice:**
  - Run-on excitement, jokes she explains, and parenthetical asides: "(They don't.)"
  - Proud of her age, "7 and three quarters".
  - Her writing is phonetic (OUR HOWSE, SEKRET), but her speech isn't.
- **Design:**
  - The smallest ghost apart from Wisp, round and bouncy.
  - A big pink hair bow, the same pink as Wisp's ribbon.
  - Wears one sock (she hid the other).
  - Parts of her go extra see-through when she's "hiding".
- **Idle:** peeks out from behind things and giggles.
- **Stuck because:** she hid the key so the family couldn't leave, and she feels responsible.
- **Relationships:**
  - Wisp's person.
  - Rides on the Gardener's shoulders.
  - The Scholar's "assistant".
  - Hides everyone's things.

### The Gardener (Garden)
- **Personality:** grumpy, blunt, secretly the softest of them all. He named a rose after Pip and won't admit it. He hates the cursed vines personally.
- **Voice:** short sentences, "Hmph.", plant facts, complaints about mud and slugs, and the occasional reluctant "thank you".
- **Design:**
  - Stout and lumpy, "like a well-loved potato".
  - A wide straw hat with a leaf-green band (`#6B8F4E`), bushy eyebrows and soil smudges.
  - A pink rose tucked in his hatband.
- **Idle:** yanks an invisible weed and glares at it.
- **Stuck because:** the vines keep growing back, and they aren't his.
- **Relationships:**
  - Pip's piggyback horse.
  - Supplies the Cook's honey.
  - Argues plants with the Scholar.

### The Lady of the House (Attic, then Ballroom finale)
- **Personality:** warm, graceful, quietly funny, "hopeless at endings". Behind the elegance she's stubborn and loves very hard. Her wish is what put the house to sleep.
- **Voice:** gentle and slightly formal, calls the player "dear", wistful humour. She says the important things plainly.
- **Design:**
  - Tall, with a long trailing hem like a ball gown.
  - A gold tiara with a lilac stone, and a string of pearls.
  - **Lilac glow instead of mint.**
  - An oval locket (her memento).
- **Idle:** smooths her skirt, then glances up toward the attic window.
- **Stuck because:** her wish is holding everyone. She needs the song finished and the house loved again before she can let go.

### Minor characters (letters only)
| Character | Role | Notes |
|---|---|---|
| **F. Thimble** | Present-day solicitor, of *Thimble, Thimble & Thimble* | Polite, nervous, honest. Was told to wipe his feet. **[DECIDE]** name |
| **B. Thimble** | His grandfather, who handled the sale fifty years ago | Kind and regretful |
| **A. Pike** | Clerk, fifty years ago | Tried to get in for the buyer. Comic relief |
| **The buyer** | "A quiet gentleman who collects houses the way other people collect stamps" | Never named and not a villain. Promised to keep the roses |
| **Cook's sister** | Lives by the sea | Addressee of the unposted letter |
| **The Lady's mother** | Pip's grandmother | Mentioned twice: "a house is just walls until somebody loves it" |

### Name options **[DECIDE]**, my pick first
| Role | Options | Why I'd pick the first |
|---|---|---|
| Wisp | **Wisp** · Mote · Ghostie | Already in canon, and the story explains it ("a wisp of a cat") |
| The Doorkeeper | **Mr. Hollis** · Barnaby Stout · Old Tobias | Short and dignified. It sounds like someone who'd tell you to wipe your feet |
| The Cook | **Mrs. Honeycutt** · Mrs. Marrow · Nell Puddingham | Warm, ties to the honey cake, and isn't a joke name |
| The Scholar | **Miss Quill** · Professor Inkwell · Ottoline Page | Easy to read in any language and says what she does |
| The Musician | **Maestro Lark** · Felix Allegro · Mr. Vane | Light and musical, not mournful |
| The Child | **Pip** · Posy · Poppy | Already used on the rooms branch. All three keep the "P." initial |
| The Gardener | **Old Rook** · Mr. Thornbury · Hob | Gruff and bird-like, and it isn't a vine pun |
| The Lady | **Lady Rosalind** · Lady Evangeline · Lady Marigold | Roses run through the whole story. Her letters are signed "L." (for Lady), and that still works with any name |
| The house | **Candlewick Manor** · Wistmoor Hall · Hollowbrook House | Cozy rather than spooky, and it suits the lamplight restore |

My overall recommendation is to **keep the role names in the UI** (The Cook, The Scholar…). They're instantly readable, translate well, and suit the fable tone. Give proper names only to Wisp and Pip, as the branch already does, and maybe to the house.

## 2. The side-story: what the pages reveal, in order

The main story (dialogue) answers *what happened*. The pages answer ***why it hurt, and who loved whom***. They never contradict a ghost. They fill in the corners, and several of them pay off a line a ghost says out loud. Pages inside a room can be found in any order, because each one stands alone.

| Room | The pages reveal | Main-story beat they support |
|---|---|---|
| Start | The solicitor: the door hasn't opened for anyone in fifty years. "It will open for family." A **sealed envelope "For the ballroom"** to open at the very end | Intro letter from P. |
| Foyer | The house *was* sold. The buyer's clerk couldn't get in (and was told to wipe his feet). The Doorkeeper's log ends at **11:59**: the Lady ran up toward the attic, then the clock stopped and the vines moved | Doorkeeper: "I kept this entrance…" |
| Kitchen | Everyday love: honey cake, a supper note, a kitten in a biscuit tin. Then the sale is made real: the staff are leaving, the Lady has provided for them, and **Pip keeps unpacking** | Cook: "Something happened the night the doors were sealed" |
| Library | **Letter 101 is missing**, and Pip is the suspect. The Lady loved the view from the attic window. The sale contract is filed where the Scholar keeps "things I'd rather not read" | Scholar: "her last letter was to the Musician" |
| Music Room | **Letter 101 is found in the piano bench**: "play one final song at midnight… I'll be listening, wherever I am in the house." Waltz No. 31: each passage is a room of the house, and **the ending is blank**. The ball programme puts the Final Song at midnight | Musician: "I never finished it" |
| Nursery | Pip's drawing, "WE ALL LIVE HERE FOR EVER". The **SEKRET PLAN** to hide the attic key ("Make a wish. Mean it."). The Lady's diary: "I have never wanted anything so much" | Pip: "I hid Mama's attic key" |
| Garden | The Gardener taught Pip that **wishes work if you mean them**. A ghost-era vine tally: "coming from the attic window… they don't like singing". Pip's treasure map to the fountain | Gardener: "Grew from a wish" |
| Attic | The Lady signed the sale for honest reasons (roof, bank, no way out). The household photo: "All of us. Keep this one." The Musician's music box for baby Pip | Lady's final diary page and wish |
| Ballroom | The invitation ("EVERYONE. Especially staff."). The dance card: "The final song: saved." **Pip's sealed letter, opened at last**: "Tell Mama I kept her wish… scratch the grey cat with a pink ribbon behind the ears for me." | Finale: the song is played |

**The arc in one line:** a family loses its house for ordinary reasons. Everyone who loves it wishes, each in their own way, that it would wait for them (Pip with a key and a fountain, the Lady at the attic window). The house listens, and the player is the "family coming home" that both wishes were waiting for.

**Running threads that pay off:**
- **"Mean it."** The Gardener teaches it, Pip writes it in her plan, the Lady does it in the attic.
- **Slowness.** The tuning fork, "nobody should have to hurry", the music box that "cannot be hurried", the tempo "as slow as a cat crossing a warm floor". The finale song is the house finally being allowed to finish.
- **Wipe your feet.** Canon greeting, the clerk, the solicitor, the programme. It's the house's running joke.
- **Pink.** Pip's bow, Wisp's ribbon, the Doorkeeper's thread, the "Pip's Pink" rose.
- **The blank page.** The Scholar's Chapter 100, the waltz's blank ending, the dance card's "saved". All three are filled in by the finale (Chapter 101: The Homecoming is already in the rooms-branch finale).

### Timeline, fifty years ago
| When | What |
|---|---|
| ~40 years before | The Doorkeeper's first day. The young Lady (8) sews his button back on with pink thread |
| ~7 years before | Pip is born. The Gardener breeds "Pip's Pink", and the Musician gives her a music box |
| Last spring | The Cook finds a kitten in the biscuit tin, and Pip names her Wisp |
| A month before Midsummer | The Lady signs the sale (B. Thimble's letter, her diary). She tells the staff in the kitchen |
| Three weeks before | The Cook's unposted letter: "Pip keeps unpacking" |
| The week before | Stargazing from the attic window. "THE CAT" is added to the star chart |
| Three days before | Pip puts the bears back. "I have never wanted anything so much" |
| Midsummer Eve | Letter 101 is written, and Pip "borrows" it into the piano bench. She writes the SEKRET PLAN |
| Midsummer night | The ball. 11:52: the Lady runs up to the attic. She wishes. 11:59: the clock stops and the vines move. The final song is never played |
| Three weeks after | The clerk's note under the door. The sale is postponed for good |
| Fifty years | The Gardener pulls vines. The Doorkeeper holds the door. The Thimbles knock and give up |
| Last spring (now) | Old Pip writes two letters: the intro note, and the sealed one "For the ballroom" |
| This winter | The solicitor's letter reaches the player |

### [RECONCILE] Story-logic gap to settle in STORY.md
The rooms branch says both that *"everyone I loved waited inside a sleeping house"* and that *"Pip grew up far away"*. So the family must have left in the end, yet the household are also ghosts in the house. The pages deliberately **don't explain how**. The Doorkeeper's log breaks off at 11:59, and Pip's letter says only "of course we went anyway". My recommended answer, if STORY.md hasn't already picked one:

> **The people left the next morning and lived full lives elsewhere. But the house, granting the wish, kept the part of each of them that loved it.** The ghosts are those pieces, "safe and stuck, like flowers pressed in a book" (from the Lady's memento). Restoring the house lets those pieces go home to rest.

This keeps the game free of "who died when" (good for an all-ages rating). It explains why child Pip's ghost exists while grown-up Pip wrote letters, and it makes the restoration emotionally *about* letting go. The Lady's memento line "It kept every one of us, safe and stuck" is written to fit it.

Wisp is the one open question. Did she hide (cats hate moving) and stay with the house, or is she also a kept piece? Pip's sealed letter ("if a little grey cat with a pink ribbon finds you…") works either way. I'd lean towards Wisp staying behind. It gives her "waited fifty years" real weight, and makes her choice in the finale to stay with the player lovely.

## 3. House-map captions

| Room | Locked (fogged card) | Haunted | Restored |
|---|---|---|---|
| Grand Foyer | The front door. It has been waiting for you. | Cobwebs on the chandelier, and a clock stopped at 11:59. | Polished brass, a ticking clock, and a door that opens for family. |
| Kitchen | Something in here still smells faintly of cinnamon. | A cold stove, rattling pots, and Crumblins who think they own the pantry. | Warm bread, shining copper, and a kettle that's always on. |
| Library | Behind this door: an extremely loud silence. | Ten thousand books on the floor, and one letter missing. | Every book on its shelf, every lamp lit, and very, very quiet. |
| Music Room | Something behind this door is humming, very softly. | A silent piano under dust sheets, holding its breath. | Every string in tune, and a waltz that never hurries. |
| Nursery | Giggling? No. Surely not. ...Giggling. | Scattered toys, a cold little bed, and giggles from nowhere. | Paper stars, sleepy bears, and Wisp's old basket by the bed. |
| Garden | Purple vines press against the glass from outside. | Purple vines over everything, and a fountain full of secrets. | Roses, birdsong, and a fountain that grants small wishes. |
| Attic | Locked. The key is somewhere it really shouldn't be. | Dark as a closed book, with a diary nobody can read. | Lantern-light, old trunks, and the whole sky in a round window. |
| Ballroom | Faint music, from a party that never quite ended. | Faded streamers from a party that never finished. | Gold, roses and candlelight. The band is waiting for you. |

## 4. Ghost album mementos

Each memento is earned when that ghost is freed. The icon brief is for the artist: one object, centred, readable at 128 px, in the same painted style as the room items.

### The Pink-Thread Button: The Doorkeeper (Grand Foyer)
*Icon:* A large polished brass coat button, still sewn to a scrap of navy wool with bright pink thread in a lopsided, very amateur cross. One warm gold glint on the rim.

> On my first morning in this house I bowed so low to the Lady's mother that a button shot off my coat and rolled under the hall table. A doorkeeper with a gap in his buttons! I wished the floor would swallow me.
>
> Then a small girl crawled out from under that table with the button in her fist. The young Lady, eight years old, carrying the sewing box she was strictly forbidden to touch. She sewed it back on right there on the bottom stair, with pink thread, very crooked, and told me a doorkeeper should never be afraid of anybody.
>
> Forty years I kept that button exactly as she sewed it. The tailor offered to fix it every spring, and every spring I said no.
>
> On the night of the Midsummer Ball she ran past me up the stairs, laughing, and called back, "Don't lock up yet. I'll be back for the song." So I held the door for her. I suppose I never quite stopped.

### The Biscuit Tin: The Cook (Kitchen) **[RECONCILE]**
*Icon:* A round, dented red tin with little gold stars painted on the lid. The lid sits slightly ajar, and there is one tiny floury paw print on top.

> I kept a biscuit tin by the stove for anyone who looked like they needed a biscuit, which in my experience is everybody.
>
> One cold morning, that last spring, I lifted the lid and found it empty of biscuits and full of kitten. A tiny grey scrap of a thing, no bigger than a teacup, purring like a kettle about to sing. I never did find out who ate the biscuits, though I have my suspicions about a certain doorkeeper.
>
> Little Pip took one look and named her Wisp, "because she's only a wisp of a cat". From that day the two of them were never apart, and I was never again allowed to put the lid on that tin.
>
> On Midsummer morning I baked for a hundred guests, same as every year. But the Lady didn't touch her breakfast, and the Lady always touched her breakfast. I knew something was weighing on her. I thought a slice of honey cake would fix it. It usually did.

### The Silver Bookmark: The Scholar (Library)
*Icon:* A slim silver bookmark shaped like a quill, a tiny house engraved near the tip and the Roman numeral C below it, with a soft lilac ribbon tassel.

> The Lady gave me this bookmark the day I finished the ninety-ninth chapter of the house history: ninety-nine chapters of weddings, floods, birthdays, and one very memorable goose.
>
> Chapter One Hundred was to be called "The Last Midsummer". I knew about the sale, you see. I filed the letters myself, on the top shelf, where I keep the things I would rather not read. So I laid this bookmark in the blank page and promised myself I would write it after the ball.
>
> I taught Pip to read at that desk. She learned "cat" first, then "cake", then "secret", which in hindsight ought to have worried me. I also lost my spectacles eleven times that summer, and found them once. On the cat.
>
> The bookmark is still waiting at the blank page. Perhaps this house will give me a happier chapter to write instead.

### The Silver Tuning Fork: The Musician (Music Room) **[RECONCILE]**
*Icon:* A slender silver tuning fork with a small pale-blue ribbon bow on the stem, and three faint lilac sound-rings shimmering around the prongs.

> When the Lady was a girl she played everything as though the piano were on fire. Scales, hymns, lullabies, all at a gallop. So I gave her this fork and told her: strike it, and listen until it has quite finished. Don't play a note until the silence has had its turn.
>
> She rolled her eyes at me. Then she listened.
>
> After that her waltzes went slowly, so nobody ever had to hurry: not the dancers, not the Doorkeeper with his creaky knee, not the little ones dancing on their parents' shoes.
>
> Every Midsummer I wrote her a new waltz. Thirty of them. The thirty-first was to be the last, played at midnight for the house itself.
>
> That evening I struck this fork and tuned every string. I waited for the silence to have its turn. And by the time it had, she was gone up the stairs, and the silence simply kept it.

### Wisp's Knitted Mouse: The Child (Nursery) **[RECONCILE]**
*Icon:* A lumpy knitted mouse in pink and mint wool, one button eye, one chewed ear, and a ridiculously long yarn tail trailing off the edge of the icon.

> I knitted this mouse all by myself. Cook helped with the hard bits. And the middle bits. It has one eye because the other one is hiding, which is my best joke.
>
> Wisp loved it so much she carried it everywhere. Even into the soup, once.
>
> I am the best hider in the whole house. I hid the Scholar's glasses eleven times. I hid the Doorkeeper's keys in the bread bin. I hid a whole letter of Mama's once, a really important one, but I put it back! Mostly back. In the piano bench, which is nearly the same as back.
>
> Then the grown-ups started putting everything in boxes, and I didn't like it at all. Boxes are for hiding things, not for taking them away.
>
> So I made a plan. A secret one. Wisp was in charge of guarding. She fell asleep, but she meant to.

### A Packet of "Pip's Pink": The Gardener (Garden) **[RECONCILE]**
*Icon:* A small brown-paper seed packet tied with garden string, hand-lettered PIP'S PINK above a pencil sketch of a pink rose, with earthy thumbprints on one corner.

> I bred this rose the summer Pip was born. Took me nine tries. Pinker than a sunset and stubborn as a mule, so it suited her. Don't go telling people I named a rose. Hmph.
>
> She grew up on my shoulders, that one. Piggyback round the hedges, piggyback to the fountain, where I taught her to toss a pebble and make a wish. "You've got to mean it," I told her, "or the fountain won't bother."
>
> Well. She meant everything, that child. Her mother was the same.
>
> That last night I looked up and saw the Lady at the attic window with the moon behind her, and I swear the whole garden held its breath. By morning the purple vines were creeping down the wall. Not from any seed of mine.
>
> I've kept these seeds dry for fifty years, just in case. Plant them where the vines were. It'll do the soil good.

### The Household Locket: The Lady of the House (Ballroom) **[RECONCILE]**
*Icon:* An oval gold locket hanging open on a lilac ribbon, a single pearl drop below. Inside, a tiny sepia photograph of seven round figures and one blurry kitten on a front step.

> My mother told me a house is just walls until somebody loves it. I thought that was the sort of thing you say to children. Then I grew up in this one, and found out she was right.
>
> Inside this locket is the tiniest copy of our photograph on the front steps, the one where Pip's kitten is escaping and the Gardener is losing his fight with a smile. After I signed the papers, I wore it every day.
>
> On Midsummer night I climbed to the attic, held it tight, and wished with all my heart that the house would wait for us. I meant it the way Pip means things. The house heard. It kept every one of us, safe and stuck, like flowers pressed in a book.
>
> I never meant to keep anyone here. Now the rooms are full of light again, and I can finally let go. Hold on to it for me, dear. It's your family too.

## 5. Found pages

They're listed in reading order. *Task* is the restoration task that reveals the page. Rooms 4–8 use task ids from the rooms branch.

### Grand Foyer

**A letter from Thimble, Thimble & Thimble**  
*Letter · from F. Thimble, Solicitor · This winter · revealed by first launch, before the intro*

> Dear Sir or Madam,  
> In accordance with the wishes of our client, Miss P., the house and everything in it now pass to you, her relative. The key is enclosed.  
> I must be honest. Our firm has been unable to open the front door for fifty years. My grandfather tried. My father tried. I tried, and a stern voice from inside asked me to wipe my feet. Miss P. assured us it will open for family.  
> Also enclosed: a second envelope, sealed, marked "For the ballroom". She was most firm that you should not open it early.  
> Yours, with some nervousness,  
> F. Thimble  

**A note pushed under the front door** **[RECONCILE]**  
*Note · from A. Pike, clerk to Thimble, Thimble & Thimble · Three weeks after Midsummer, fifty years ago · revealed by `foyer_door`*

> To whoever is inside,  
> The buyer sends his regards and his deepest confusion. The key turns, but the door does not open. The windows will not budge. The purple vines along the drive grew a full yard while I ate my sandwich.  
> I am fairly sure a small grey cat glared at me from the window. I am entirely sure a stern voice told me to wipe my feet.  
> The sale is postponed until further notice. If you could see your way to opening the door, the firm would be most grateful.  
> A. Pike (clerk)  

**The Doorkeeper's logbook, last page** **[RECONCILE]**  
*Log · from The Doorkeeper · Midsummer night · revealed by `foyer_clock`*

> MIDSUMMER BALL. Weather: warm. Boots: polished.  
> 8:00  Guests arriving. Front steps swept twice.  
> 9:15  Miss Pip discovered under the coat pile. Returned to Cook.  
> 10:40  Gardener in the ballroom with two hundred roses. Muddy. Reminded him of the mat.  
> 11:52  The Lady ran up the stairs, toward the attic. Said: don't lock up yet, back for the song.  
> 11:58  Holding the door.  
> 11:59  The clock has stopped. Odd. The vines at the window are moving. Will report it in the morn  

### Kitchen

**Recipe: Midsummer Honey Cake**  
*Recipe · from The Cook · Midsummer week · revealed by `kitchen_stove`*

> Serves 100, or the Gardener and 99 others.  
> 12 cups of flour, sifted twice (once for luck).  
> 3 jars of the Gardener's honey. Ask nicely. Ask twice.  
> 24 eggs, 4 pounds of butter, a pinch of salt, and the zest of everything yellow in the larder.  
> Bake low and slow, until the whole house smells of summer.  
> Ice with cream. Scatter with Pip's Pink rose petals.  
> Pip's slice: extra cherries.  
> Doorkeeper's slice: hide it, or the child will.  
> Wisp: NO CAKE. A saucer of cream and not one drop more, whatever she says.  

**A note on the warming drawer**  
*Note · from The Cook · Midsummer week · revealed by `kitchen_table`*

> Mr. Doorkeeper,  
> Your supper is in the warming drawer: kipper, potatoes and the good mustard. Eat it SITTING DOWN. A door can mind itself for ten minutes. Doors have been doing it for centuries.  
> If the child offers to carry your plate, say no. Last time the kipper went to the cat and the potatoes went in the umbrella stand.  
> And stop fretting about after Midsummer. Whatever happens, I'll see you fed. I always have.  
> Cook  
> P.S. I know it was you who ate the biscuits. There are crumbs on your famous coat.  

**A letter that was never posted** **[RECONCILE]**  
*Letter · from The Cook · Three weeks before Midsummer · revealed by `kitchen_lamp`*

> Dearest sister,  
> It's settled. The house is sold, and we all leave the morning after Midsummer. The Lady told us herself, in the kitchen, standing up, which she never does. She has written every one of us a reference in her own hand, and given us each a little purse I'm certain she can't spare.  
> I'll come to you by the sea, if you'll have me. I'll bring my good pans.  
> The worst of it is the child. Pip keeps unpacking. Every box we fill, she empties. I haven't the heart to stop her.  
> Your loving sister  

### Library

**Catalogue card, item 101**  
*Card · from The Scholar · Midsummer Eve · revealed by `library_desk`*

> CORRESPONDENCE OF THE LADY OF THE HOUSE  
> Item 101. Letter to the Musician, dated Midsummer Eve. One page, lilac paper, smells faintly of honey cake.  
> Status: MISSING.  
> Last seen: on this desk at four o'clock, beside my spectacles (also missing).  
> Prime suspect: P., aged seven, who asked me at five to four what "confidential" means.  
> Second suspect: the cat.  
> Action: search the house after the ball.  

**Notes in the margin of the star chart**  
*Note · from The Scholar · The week before Midsummer · revealed by `library_chart`*

> Summer sky, observed from the attic window by myself and my assistant (P., aged seven, standing on a hatbox).  
> My assistant insists the bright cluster to the east is a cat. I have explained that it is a well-known constellation with a proper name. My assistant has explained that it has ears.  
> It is now labelled THE CAT on the chart, in crayon.  
> The Lady joined us at eleven and stayed until the candle ran out. She said that from up there the house looks as if it's dreaming. She didn't sound sad when she said it. Not quite.  

**A letter filed on the very top shelf** **[RECONCILE]**  
*Letter · from B. Thimble, Solicitor · A month before Midsummer, fifty years ago · revealed by `library_shelves2`*

> Dear Madam,  
> The sale is agreed. The buyer, a quiet gentleman who collects houses the way other people collect stamps, will take possession on the morning after Midsummer. He has kindly agreed that your Midsummer Ball may go ahead as planned.  
> I know this is not the letter you hoped for. The roof, the bank and the years have left us no other road.  
> If it is any comfort, he has promised in writing to keep the roses.  
> With real regret,  
> B. Thimble  

### Music Room

**Letter 101, found inside the piano bench** **[RECONCILE]**  
*Letter · from The Lady of the House · Midsummer Eve · revealed by `music_bench`*

> My dear old friend,  
> Tomorrow night will be the last ball this house ever holds for us. I can't bring myself to make a speech. You know I'm hopeless at endings.  
> So I'm asking you instead: play one final song at midnight. Something for the house, so it's the last thing these walls hear before we go. Play it slowly. Nobody should have to hurry tonight.  
> I'll be listening, wherever I am in the house.  
> Yours, ever since the tuning fork,  
> L.  

**Sheet music: The Midsummer Waltz No. 31** **[RECONCILE]**  
*Score · from The Musician · Midsummer · revealed by `music_stand`*

> THE MIDSUMMER WALTZ No. 31 (the last)  
> For the house, and everyone in it.  
> Tempo: slow. Slower than that. As slow as a cat crossing a warm floor.  
> Bars 1 to 16: the front door opening.  
> Bars 17 to 32: something baking.  
> Bars 33 to 48: a page turning.  
> Bars 49 to 64: a little girl laughing on the stairs.  
> Bars 65 to 80: roses.  
> Final bars: (blank)  
> In pencil, in the margin: I can't write the ending until she's listening. Leave it blank. She'll come down in time.  

**Programme for the Midsummer Ball** **[RECONCILE]**  
*Programme · from The Lady of the House · Midsummer night · revealed by `music_gramophone`*

> THE MIDSUMMER BALL  
> 8 o'clock: Guests welcomed by the Doorkeeper. Please wipe your feet.  
> 9 o'clock: Supper by Cook. Seconds encouraged. Thirds tolerated.  
> 10 o'clock: A short history of the house by the Scholar (chapters 1 to 99; it will not be short).  
> Half past 10: Miss Pip and Wisp perform a duet. (Wisp has not agreed to this.)  
> 11 o'clock: Roses presented by the Gardener, who will not make a speech.  
> Midnight: The Final Song, played by the Musician.  
> Dancing until the candles give up.  

### Nursery

**A crayon drawing: OUR HOWSE** **[RECONCILE]**  
*Drawing · from Pip · Undated (very) · revealed by `nursery_toy_chest`*

> A crayon drawing on the back of a menu. Across the top, in big wobbly letters: OUR HOWSE.  
> The house is mostly a square with far too many windows. Everyone stands in front of it, labelled: DOORKEPER (very tall, very square), COOK (holding a cake bigger than she is), SKOLAR (a pair of glasses with legs), MUSISHUN (mostly bow tie), GARDNER (a hat with boots), MAMA (purple crown, extra sparkles) and ME.  
> Wisp is the biggest thing in the picture. She is larger than the house.  
> Along the bottom: WE ALL LIVE HERE FOR EVER.  

**SEKRET PLAN (do not read)** **[RECONCILE]**  
*Note · from Pip · Midsummer Eve · revealed by `nursery_dollhouse`*

> SEKRET PLAN. TOP SEKRET. DO NOT READ. (That means you, Wisp.)  
> 1. Find Mamas atic key. It is on the blue ribbon in her sewing box.  
> 2. Hide it somewhere nobody will EVER look.  
> 3. Not the bread bin. Everybody looks in the bread bin now.  
> 4. Then nobody can go up and pack the atic, so we cant go.  
> 5. Wisp is in charge of garding.  
> 6. Make a wish. Mean it.  
> Signed, Pip (age 7 and three quarters)  

**A diary page, found under the pillow** **[RECONCILE]**  
*Diary · from The Lady of the House · Three days before Midsummer · revealed by `nursery_bed`*

> Pip unpacked her bears again tonight. All eleven, back on the shelf, in order of who is most worried.  
> She asked me if the house will miss us. I said houses don't miss people, darling, houses are only bricks and boards. She looked at me exactly the way her grandmother used to, as if I'd said something very silly.  
> Then she asked if we can come back one day. I said yes. I don't know how. I only know I have never wanted anything so much.  
> I left the bears where they were.  

### Garden

**The Gardener's garden book** **[RECONCILE]**  
*Note · from The Gardener · Midsummer week · revealed by `garden_roses`*

> GARDEN BOOK. Midsummer week.  
> Roses for the ballroom: two hundred. Pip's Pink the best of them, naturally.  
> Greenfly: beaten. Slugs: winning.  
> Taught Pip fountain wishes again. Toss the pebble, shut your eyes, mean it. She asked what happens if you mean it too much. Told her the fountain gets confused. Joke. Mostly.  
> Buyer's man came to look at the beds. Said "lovely" four times and "tennis court" once. I said "roses" eleven times. Thimble's put it in writing: the roses stay.  

**Scratched inside the wheelbarrow** **[RECONCILE]**  
*Note · from The Gardener · After · revealed by `garden_wheelbarrow`*

> VINES PULLED.  
> Day 1: 212. Grew back.  
> Day 2: 418. Grew back thicker.  
> Day 3: 1,006. Wrist hurts. Can a ghost's wrist hurt? Mine does.  
> Day 40: still coming down from the attic window, not up from the soil. Not natural. Not mine.  
> Day 365: one year. The roses are still under there somewhere. I can hear them sulking.  
> Day ??: stopped counting days. Not stopped pulling.  
> If anyone reads this: they don't like daylight, they don't like singing, and they REALLY don't like being told off.  

**A treasure map, folded very small** **[RECONCILE]**  
*Drawing · from Pip · Midsummer night · revealed by `garden_path`*

> A crayon map on the back of a seed packet, folded into a tiny square.  
> A big X sits in the middle of a circle labelled FOWNTAN. Arrows march to it from a square labelled HOWSE, past a tree with apples (red dots) and a bench (a brown line with legs).  
> Beside the X: KEY HERE. Under that, crossed out very hard: KEY NOT HERE. Under that, small: (it is here).  
> In one corner, a round face with ears, labelled WISP GARDING. Next to it, the same face with its eyes shut.  

### Attic

**The Lady's diary, a month before Midsummer** **[RECONCILE]**  
*Diary · from The Lady of the House · A month before Midsummer · revealed by `attic_trunk`*

> I signed the papers today. Mr. Thimble was very kind about it, which somehow made it worse.  
> The roof leaks, the bank is patient no longer, and Mother's money is long gone. There is no clever way out. I looked for one for two years.  
> I'll tell the household after the ball. No, that's cowardly. I'll tell them tomorrow, in the kitchen, where everything important gets said.  
> I won't tell Pip until we're packed. She'll try to fix it. She's like me that way, except she might actually succeed.  

**A photograph, and what's written on the back** **[RECONCILE]**  
*Photo · from The Lady of the House · The last summer · revealed by `attic_photos`*

> A faded photograph of the household on the front steps one summer afternoon. Seven people, one kitten, and a great deal of squinting.  
> The Doorkeeper stands perfectly straight. Cook has flour on her nose. The Scholar is reading. The Musician is pretending not to pose. The Gardener is refusing to smile, and very nearly failing. Pip holds Wisp, who is halfway through an escape. The Lady is laughing at something just outside the picture.  
> On the back, in her handwriting: All of us. Keep this one.  

**A card tucked inside the music box** **[RECONCILE]**  
*Card · from The Musician · Pip's first Midsummer · revealed by `attic_music_box`*

> For Miss Pip, on her very first Midsummer.  
> This box plays one tune, and plays it slowly, because it has small brass teeth and cannot be hurried by anybody. Not even your mother, who has tried.  
> Wind it when you can't sleep. When you are old enough to hate scales, come and find me in the music room.  
> I am told babies cannot read. I'm writing this anyway, for later.  
> Your friend downstairs,  
> The Musician  

### Ballroom

**A gold-edged invitation** **[RECONCILE]**  
*Invitation · from The Lady of the House · Midsummer · revealed by `ballroom_doors`*

> The Lady of the House requests the pleasure of the company of  
> EVERYONE  
> at the Midsummer Ball.  
> Yes, everyone. Staff included. Especially staff.  
> Mr. Doorkeeper: you will dance at least once. That is not a request.  
> Cook: someone else is serving tonight. Sit down.  
> Scholar: no books on the dance floor.  
> Gardener: boots off at the door, flowers welcome.  
> Musician: you know what I'm asking for.  
> Pip: bedtime is cancelled.  
> Dancing until the final song.  

**The Lady's dance card** **[RECONCILE]**  
*Card · from The Lady of the House · Midsummer night · revealed by `ballroom_floor`*

> A little dance card with a silk tassel, filled in with a tiny pencil.  
> 1. Waltz: the Doorkeeper (he protested; he will lose)  
> 2. Polka: Cook (she leads)  
> 3. Reel: the Gardener (boots OFF)  
> 4. Quadrille: the Scholar (she'll count out loud)  
> 5. Gavotte: the Musician, if somebody else will play  
> 6. Anything at all: Pip, standing on my feet  
> The final song: saved.  
> The pencil has pressed hard on that last word, as if she meant to write more and ran out of time.  

**The sealed envelope: For the ballroom** **[RECONCILE]**  
*Letter · from P. · Last spring · revealed by `ballroom_banner`*

> My dear,  
> If you're reading this, the ballroom is ready and the house is awake. I always knew it would wake for family.  
> I was seven when we left. I'd hidden the attic key so we couldn't go, and of course we went anyway. Grown-ups always find another door. I've been sorry ever since, mostly for the house.  
> Please tell Mama I kept her wish all my life. Tell the Gardener the roses at my window were always his. And if a little grey cat with a pink ribbon finds you, scratch her behind the ears for me.  
> Welcome home.  
> With love, P.  

## 6. Wisp voice pack

Every line is 3–12 words. The existing `wisp_cheers` in rooms.json still play after each repair and aren't repeated here.

### First-time tips (`wisp.tips`)

| Key | Line |
|---|---|
| `mansion_tasks` | Tap Tasks to see what needs fixing in here. |
| `mansion_stars` | Win puzzles for stars. Stars fix the house! |
| `mansion_decor` | Ooh, choices! Pick a style. You can change it later. |
| `mansion_map` | The Map shows every room. Tap one to float there. |
| `mansion_play` | Tap Play to pick a puzzle. They all pay stars! |
| `potion_sort` | Tap a bottle, then another. Matching colours pour together! |
| `seance` | One ghost per row, column and room. No touching! |
| `seance_marks` | Tap once for an X, twice for a ghost. |
| `cursed_vines` | Tap a vine to pull it. Check its path first! |
| `cursed_vines_lives` | Blocked vines snap back and cost a life. Careful! |
| `boosters` | Stuck? Boosters help, but perfect wins pay extra coins. |
| `album` | Freed ghosts leave mementos. Peek in the album! |
| `pages` | A page! Old letters are hiding all over the house. |
| `daily_gift` | A gift every day! Come back tomorrow for more. |

### Idle lines (`wisp.idle`)

**Anywhere**

- Mrrow. Is it nap time? It's always nap time.
- I've counted every floorboard. Twice. Three thousand and four.
- Fifty years alone, and now I can't stop talking!
- Do ghosts get hairballs? Asking for a friend.
- If you need me, I'll be floating. Majestically.
- Fun fact: I can float through walls. Doors are optional.
- That dust bunny just looked at me funny.
- I'd help, but my paws go right through hammers.
- The house creaked. That's a happy creak, I think.
- Psst. A puzzle a day keeps the cobwebs away.
- I used to chase moths. Now moths chase me!
- Every room you fix, the house breathes a little easier.
- Can you hear that? Me neither. Spooky, right?
- Tail: still wispy. Ears: still pointy. All good.
- Someone knitted me a mouse once. It had one eye.

**Grand Foyer**

- Wipe your paws! The Doorkeeper taught me that.
- That clock stopped at one minute to midnight. Hmm.
- The front door swings again! I missed that squeak.

**Kitchen**

- Something smells amazing. Is it fish? Tell me it's fish.
- Cook used to save me cream. Just a saucer.
- Those Crumblins never paid rent. Not once.

**Library**

- Shhh. The books are napping.
- I once napped on a very important letter.
- So many books, and not one about cats. Rude.

**Music Room**

- I used to sleep under this piano. Very soothing.
- Hum along with me? Mrrm, mrrm, mrrrow...
- A waltz is just a nap that moves.

**Nursery**

- Pip's bears are watching us. Friendly ones. Mostly.
- My old basket! It still smells like sunshine.
- The toys are tidy now. Let's keep it that way.

**Garden**

- Fresh air! Well, fresh-ish. Fifty-years-ish.
- Butterflies! Must... not... pounce. I'm a ghost now.
- The roses remember us. I can tell.

**Attic**

- Mind the beams. Ghosts don't bump, but you do.
- The stars look so close from up here.
- This is where she made her wish.

**Ballroom**

- Shall we dance? I'll lead. I have four paws.
- Every candle in here is for someone we love.
- Listen. Can you almost hear the music?

### Mini-game comments (`wisp.minigame`)

**Before: any game**

- Puzzle time! I'll supervise from up here.
- Paws crossed! Not that you need luck.
- You've got this. I believe in you. Mostly. Kidding!
- Go on. I'll keep the dust bunnies busy.
- Ready? I'll be very quiet. Very, very... mrrow.
- Every win is a star for the house!
- Stretch those fingers. I'll stretch my tail.
- Let's earn a star. The house is counting on us.

**Before: potion_sort**

- Bubble, bubble! Mind the colours.
- Potions! Don't drink any. Trust me.
- Sort them nicely. I like tidy shelves.

**Before: seance**

- Séance time. Ghosts, please take your seats!
- One ghost per room. They're very particular.
- Shhh. The spirits are thinking.

**Before: cursed_vines**

- Vines again! Pull them out, one by one.
- Look before you pull. Vines are sneaky.
- Let's see what's hiding under there!

**Win**

- You did it! That's a star for the house.
- Mrrow! Brilliant! The floorboards are clapping.
- Star earned! Shall we go and spend it?
- Clever human. I knew it all along.
- Another win! I'm doing a little float-dance.
- That's how it's done. Paws up!
- The house felt that one. It's purring.
- Ooh, a shiny star! Let's put it to work.
- Well played! My whiskers are tingling.

**Perfect**

- Perfect! Not one slip. I'm speechless. Almost.
- Flawless! Even the Doorkeeper would nod at that.
- No boosters, no mistakes. Pure purr-fection!
- A perfect run! Extra coins for you!
- Spotless! Cook would bake you a cake for that.
- Not a single wobble. Are you secretly a cat?
- Perfect! I'm telling every ghost in the house.
- Wow. Wow! I need a nap after watching that.

**Lose (Cursed Vines out of lives)**

- Oops! The vines won that round. Try again?
- Don't worry. Even cats miss a jump sometimes.
- Close! So close. Let's shake it off.
- That one was tricky. You'll get it next time.
- Deep breath. In through the nose, out through the whiskers.
- No stars lost. Just a tiny bit of pride.
- The vines got lucky. Let's show them who's boss.
- Mrrow... shake it off and try again!

**Booster used**

- Ooh, a little help! No shame in that.
- A booster! Smart thinking.
- Hint deployed. I won't tell anyone.
- Undo! Time is a ball of yarn, really.
- An extra bottle! More room for sloshing.
- Sometimes everyone needs a paw up.
- Spending coins wisely. The Scholar would approve.
- Help is on the way. Floating as fast as I can!

**Quit**

- Taking a break? The puzzle will wait.
- Back so soon? I saved your spot.
- No rush. The house isn't going anywhere.

### Daily gift (`wisp.daily_gift`, by slot)

- Day 1: Day one! A little gift to start us off.
- Day 2: Day two! You came back. I'm purring.
- Day 3: Day three! I found these under a cushion.
- Day 4: Day four! Cook would say you look peaky. Coins!
- Day 5: Day five! I polished these with my tail.
- Day 6: Day six! Tomorrow's gift is the big one. Shh!
- Day 7: Day seven! The grand gift! You're officially family now.

### Rewarded ad (`wisp.ad_reward`)

1. Double coins! The house thanks you kindly.
2. Ooh, extra shiny! Into the jar they go.
3. Thanks for watching! Here's your reward.
4. Coins doubled! I'd do a backflip, but... floating.
5. Bonus coins! Let's buy something fancy.

### Not enough stars (`wisp.not_enough_stars`)

1. Not enough stars yet. Puzzle time!
2. We need more stars. Let's go and win some!
3. Our star jar is looking empty. Play a round?
4. Almost! A few more stars and it's ours.
5. Stars first, hammer second. Tap Play!
6. Short on stars. The puzzles are waiting for you.

### Room complete (`wisp.room_complete`)

- Grand Foyer: The Foyer's done! Door open, clock ticking. Onward!
- Kitchen: The Kitchen's warm again. My tummy is so happy.
- Library: The Library's restored! Every book home, every lamp lit.
- Music Room: The Music Room sings again! Just listen to it.
- Nursery: The Nursery's cozy again. Pip would be so proud.
- Garden: The Garden's blooming! Not a cursed vine in sight.
- Attic: The Attic's bright at last. No more secrets up here.
- Ballroom: The Ballroom is ready. It's time for the song.

### Room milestones (`wisp.milestone`)

- 25%: A quarter done! The room is waking up. / Look at that. It's starting to sparkle!
- 50%: Halfway there! I can feel the warmth already. / Half fixed! The ghost smiled. I saw it.
- 75%: Nearly done! Just a few more touches. / So close! Let's finish this room together.

### Page found (`wisp.page_found`)

1. A page! Somebody left us a note.
2. Old paper! Let's have a read.
3. Ooh, handwriting. I love a good secret.
4. Another page for the collection!
5. This was tucked away for fifty years.

### Memento earned (`wisp.memento`)

1. A memento! Let's put it in the album.
2. They left something to remember them by.
3. For the album. Handle it gently, please.

### After the finale (`wisp.late_game`)

1. Every room glows now. I'm still not used to it.
2. The ghosts are resting. I tiptoe past, just in case.
3. Want to redecorate? I won't judge. Much.
4. I napped in all eight rooms today. Personal best.
5. The house hums at night now. A happy hum.
6. Puzzles just for fun? I'll always say yes.
7. I think the house likes you best. Don't tell.
8. Pip would love it here now. I'm sure of it.
9. Somewhere a door is still waiting. East, maybe?

## 7. Integration notes (where each piece appears)

**Loading.** Add a static `MansionData.lore() -> Dictionary` that reads `res://mansion/data/lore.json`, the same way `rooms()` reads rooms.json. Keep it pure (no autoloads) so a headless test can check it.

**No new save fields needed.** Everything can be derived from the existing save:
- A page is *owned* when its `task` is in `GameState.completed_tasks`, or for `trigger: "intro"`, when the `intro_seen` flag is set.
- A memento is *owned* when its `room` is complete (`MansionData.is_room_complete`).
- The only optional new state is a "read" flag per page/memento (`GameState.set_flag("read_<id>")`) for "new!" badges.

Players who already have progress get every page for tasks they've already done, shown as unread. It's backward compatible, with no `SAVE_VERSION` bump.

### Where things appear
| Piece | Trigger | Where / how |
|---|---|---|
| `page_solicitor` | First launch, **before** the intro dialogue | A paper-style `ModalPanel`. The rooms branch's intro starts with P.'s note ("A letter"); this page is the covering letter that came with it |
| Task pages | `_do_task()` in `mansion_view.gd`, after the item drops in and Wisp cheers | `PagePopup` (new, built on `ModalPanel`): cream paper panel (`#F6EEDC`), dark ink, handwriting-style font for letters, the `page.wav` SFX (the audio branch is adding `page.wav`). Wisp first says a `page_found` line as a small bubble |
| Order when the task is the room's last one | — | Page popup, then the ghost's `freed` dialogue, then the **memento popup**, then the `room_complete` Wisp line, then the pan to the next room |
| `page_pip_letter` (sealed) | Visible in the album from the start as a **sealed envelope** ("For the ballroom"). Tapping it gives Wisp: "Not yet! She said the ballroom." | Opens when `ballroom_banner` is done. If the finale scene comes right after, play it just *before* the Musician's last line |
| `attic_diary` | **Reserved.** It isn't used by any page, because the Lady's final diary page is spoken in the canon attic `freed` dialogue. | — |
| Mementos | Room complete | Memento popup: icon + name + "Added to the album". Plus a Wisp `memento` line |
| House-map captions | `house_map.gd` | `locked` under fogged cards, `haunted` on open but unfinished rooms, `restored` on finished ones |

### Album screen (new: `AlbumPopup` static builder, opened by an Album button next to Map)
- **Tab 1, Ghosts:** 7 portrait cards. Each shows its memento icon once freed, and a silhouette plus "???" before that. Tapping one opens the memory text, with the ghost portrait from `GhostArt`.
- **Tab 2, Pages:** grouped by room, in JSON order. Locked pages show the room name and "A page is hidden somewhere in the <room>…" (no task spoilers). It tracks the 24 pages as a collection goal.
- Room-completion chests (CONTENT_PLAN §2.1) can hand out the memento at the same moment.

### Wisp bubble triggers
| Key | When | Notes |
|---|---|---|
| `tips.<key>` | The first time a thing is seen: first time the task panel opens, first star earned, first decor slot, Map unlocked (2nd room), first launch of each mini-game, first booster button, first page, first memento, first daily gift | Show once, then `set_flag("tip_<key>")` |
| `idle.any` + `idle.<room>` | About 20 s without input on the mansion screen, at most one every 60 s | Pick at random, skip the last line used, and weight the current room's pool 50/50 with `any` |
| `late_game` | Replaces `idle.*` once the finale has been seen | — |
| `minigame.before.<id>` / `.any` | When a game starts | Needs a small Wisp corner bubble in the mini-game HUD. **Contract note:** this can be done house-side in `SceneRouter.start_minigame` by overlaying a bubble, so `MiniGame` doesn't need to change |
| `minigame.win` / `perfect` / `lose` | `ResultPopup` | `perfect` when `result.perfect`, else `win` when `result.won`, else `lose` |
| `minigame.booster` | When a booster is used | Needs a hook inside each game. The cleanest option is a `booster_used(kind)` signal on `MiniGame` (changes the shared contract, so agree on it) |
| `minigame.quit` | `quit()` | — |
| `daily_gift[slot]` | Daily gift popup | `slot` = `DailyRewards.status().slot` (0–6) |
| `ad_reward` | After a rewarded ad pays out | — |
| `not_enough_stars` | `TaskPanel` when the cost is more than the stars held | Replaces or joins the current toast |
| `milestone.25/50/75` | First time a room's progress crosses 25/50/75% | Pairs with CONTENT_PLAN §2.4 coin gifts. Flag `milestone_<room>_<pct>` |
| `room_complete.<room>` | After the freed dialogue, before the pan | — |
| `page_found` / `memento` | Just before the page or memento popup | — |
| `wisp_cheers` (rooms.json) | Unchanged | Already wired. I didn't duplicate those lines |

### Localisation notes
- Pip's phonetic spelling (OUR HOWSE, SEKRET, GARDING) needs a translator note: "child's misspelling, recreate the effect in your language".
- Puns are never load-bearing. Every tip is plain instruction, and every pun line can be replaced freely.
- `"Séance"` contains an é, and the JSON is UTF-8. Check that the font has it (Hindi needs a Devanagari font anyway).

### Suggested test: `tests/test_lore.gd` (not written; outside this brief)
- The JSON parses.
- Every `page.task` exists in rooms.json and belongs to `page.room`. No task carries two pages.
- One memento per room ghost, and the Lady's memento belongs to the ballroom.
- Every Wisp string is 3–12 words. Every `room_complete`/`rooms` key is a real room id.
- `daily_gift.size() == Economy.DAILY_GIFT_COINS.size()`.

## 8. Decisions I made (all open to change)
1. **Role names stay in the UI.** Proper names are only suggestions (table in §1). "Pip" comes from the rooms branch.
2. **The Scholar is "she"** **[DECIDE]**, and so the cast is 3 women, 3 men and a child.
3. **The Lady glows lilac**, while every other ghost glows mint.
4. **Wisp's design:** smoke-curl tail, Pip's pink ribbon, notched ear, and she was found in the Cook's biscuit tin.
5. **The Musician and the Lady are lifelong friends**, not a romance **[RECONCILE]**.
6. **Why they had to leave:** an ordinary, blameless reason (roof, bank, money gone) and a sale to a gentle buyer with no villain **[RECONCILE]**.
7. **Solicitor firm:** "Thimble, Thimble & Thimble", across three generations **[DECIDE]**.
8. **Midsummer timing:** the Lady went up at 11:52, and the foyer clock stopped at 11:59. Reconciled (STORY.md, "The stopped clock"): the restored clock ticks again but holds at 11:59 until the finale, when it strikes midnight and the final song begins.
9. **Letter 101:** Pip hid it in the piano bench on Midsummer Eve, so the Musician never got it. He played at midnight anyway, out of tradition. That lets the Music Room page be the first time he (and we) read it.
10. **Waltz No. 31:** its passages are the rooms of the house, and its ending is blank until the finale.
11. **A sealed second envelope** comes with the solicitor's letter, to be opened in the Ballroom (tied to `ballroom_banner`, "Hang the welcome-home banner").
12. **The vines dislike singing** (the Gardener's tally). It's a hint for the finale, where the song clears the last of them. Drop the clause if the finale doesn't use it.
13. **Memento choices:** button, biscuit tin, bookmark, tuning fork, knitted mouse, seed packet, locket.
14. **3 pages per room** (24 in total), including the intro page. `attic_diary` is kept free for the canon diary scene.
15. **Room captions also have a `locked` variant** for fogged map cards. This goes beyond the brief, and it's cheap.
16. **Extra Wisp pools beyond the brief:** `quit`, `milestone`, `page_found`, `memento`, plus extra tips (album, pages, daily gift, boosters, Séance marks, Cursed Vines lives).

## 9. Ideas for later
- **Wisp's own memento after the finale:** her pink ribbon, with a short memory in Wisp's voice. It's the only memento told by the guide, and a lovely last unlock.
- **Finale callback:** the Musician's final song could be built from the five passages on the Waltz No. 31 page (door, baking, page turning, laughter, roses) as short stingers, each one lighting up its room on the map.
- **Planting the seeds:** after the Garden, "Plant Pip's Pink" could be a free bonus decor style for the rose bushes, unlocked by the Gardener's memento. It makes mementos do something, not just sit in a book.
- **Star chart Easter egg:** in Séance, one puzzle per pool could have regions shaped to form "THE CAT" constellation.
- **East Wing hook** (CONTENT_PLAN §2.6): the last `late_game` line ("Somewhere a door is still waiting. East, maybe?") can be the teaser. A Thimble letter could open the sequel: "Miss P.'s will mentions a second key…"
- **Read-aloud mode:** pages are short enough for voice acting or TTS later.

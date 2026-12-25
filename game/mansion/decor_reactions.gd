class_name DecorReactions
extends RefCounted
## The living house: what a restored item or prop does when the player taps
## it. Pure rules (no nodes, no autoloads), so test_mansion can check them.
##
## Each reaction is {sfx, motion, pitch, notes, glow}:
##   sfx     a sound in assets/audio/sfx/ (one of SOUNDS)
##   motion  "wobble" (squash and stretch), "rock" (tilts on its base) or
##           "swing" (sways from the top, for hanging things)
##   pitch   pitch_scale for the sound
##   notes   instruments play a short phrase of "note" instead of one sound
##   glow    lights flare up for a moment
##
## Matching uses the item id word by word (then a prop's reused art name):
## a key matches a whole word or its plural, ignoring trailing digits, so
## "chair" matches "chairs" and "chair_b" but not "armchair". Keys may span
## words ("music_box"). The first rule that matches wins, so order matters.
## Room prefixes are words too: never use a room's first word ("music") as a key.

const SOUNDS := ["tick", "note", "creak", "tinkle", "rustle", "knock", "boing", "pour", "page"]

## [keys, sfx, motion, extra]
const RULES := [
	[["clock"], "tick", "wobble", {}],
	[["drum"], "knock", "wobble", {"pitch": 0.55}],
	[["metronome"], "tick", "rock", {}],
	[["rocking", "pram"], "creak", "rock", {}],
	[["jack"], "boing", "wobble", {}],
	[["chandelier", "mobile"], "tinkle", "swing", {"glow": true}],
	[["lantern", "nightlight", "lamp", "lamppost", "sconce", "candle", "candelabra"], "tinkle", "wobble", {"glow": true}],
	[["flower", "rose", "tree", "plant", "fern", "palm", "herb", "topiary", "trellis", "vegetable", "garland", "apple", "arch", "beehive"],
			"rustle", "wobble", {}],
	[["fountain", "birdbath", "sink", "watering", "kettle", "teapot", "tea_set", "punch", "lemonade", "mop"], "pour", "wobble", {}],
	[["stool", "footstool", "seat", "chair", "armchair", "settee", "chaise", "bench", "bed", "door", "doors", "gate", "ladder", "stairs",
			"trunk", "chest", "drawers", "dresser", "cabinet", "wheelbarrow", "dollhouse", "desk", "table"], "creak", "wobble", {}],
	[["piano", "harpsichord", "music_box", "gramophone", "harp", "cello", "violin", "lute", "double_bass", "trumpet"],
			"note", "wobble", {"notes": true}],
	[["book", "shelf", "shelves", "bookcase", "atlases", "diary", "chart", "sampler", "photos", "banner"], "page", "wobble", {}],
	[["window", "windows", "mirror", "telescope", "birdcage", "astrolabe", "globe", "inkwell", "teacup", "vase", "dish"], "tinkle", "wobble", {}],
	[["rug", "doormat", "mat", "curtains", "cushion", "teddy", "bears", "cat", "sacks", "baskets", "basket", "knitting", "hatboxes"],
			"knock", "wobble", {"pitch": 0.7}],
]

## Notes of the C major pentatonic, in semitones above C (the "note" sound is a C4).
const PENTATONIC := [0, 2, 4, 7, 9, 12, 14, 16, 19, 21, 24]


static func for_id(id: String, art: String = "") -> Dictionary:
	for name in [id, art]:
		var words := _words(name)
		for rule in RULES:
			for key in rule[0]:
				if _has_word(words, key):
					var extra: Dictionary = rule[3]
					return {"sfx": rule[1], "motion": rule[2], "pitch": extra.get("pitch", 1.0),
							"notes": extra.get("notes", false), "glow": extra.get("glow", false)}
	return {"sfx": "knock", "motion": "wobble", "pitch": 1.0, "notes": false, "glow": false}


static func _words(name: String) -> PackedStringArray:
	var out := PackedStringArray()
	for w in name.split("_", false):
		out.append(w.rstrip("0123456789"))
	return out


## The key's words in a row; the last may be plural ("chairs").
static func _has_word(words: PackedStringArray, key: String) -> bool:
	var parts := key.split("_")
	for i in words.size() - parts.size() + 1:
		var ok := true
		for k in parts.size():
			var w := words[i + k]
			if not (w == parts[k] or (k == parts.size() - 1 and w == parts[k] + "s")):
				ok = false
				break
		if ok:
			return true
	return false


## The rising restore note: after each task in a room the next note of the
## pentatonic scale plays, from C4 at the first task to C6 at the last.
## Returns a pitch_scale for the "note" sound.
static func restore_pitch(room: Dictionary, done: Dictionary) -> float:
	var total := 0
	var finished := 0
	for t in room.tasks:
		total += 1
		if done.has(t.id):
			finished += 1
	var step := roundi(float(finished) / maxf(1.0, total) * (PENTATONIC.size() - 1))
	return pow(2.0, PENTATONIC[step] / 12.0)


## A short phrase for an instrument playing itself: three notes climbing
## the scale by one or two steps, within the lower octave (C4 to C5).
static func phrase(seed_value: int) -> Array[float]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var step := rng.randi_range(0, 1)
	var out: Array[float] = []
	for k in 3:
		out.append(pow(2.0, PENTATONIC[step] / 12.0))
		step += rng.randi_range(1, 2)
	return out

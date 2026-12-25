class_name PotionBlots
extends RefCounted
## Haunted levels (docs/MISCHIEFS.md): an Inkmite blots a few layers, which stay
## hidden until they're uncovered. Only what the player sees changes: the board
## and its rules are the normal level's, so the solver's proof still holds and
## normal levels are untouched.
##
## A blot is a key bottle * 8 + layer (layer 0 = bottom). A blotted layer never
## moves while hidden (only top layers move), so the key stays valid until it's
## revealed. It's revealed when it becomes the top layer, when it's poured away
## with a run of its colour, or when its bottle is completed.

const SEED_SALT := 7717
const MAX_LAYERS := 8


## How many layers get blotted, from the level's colour count (GDD §7.1).
static func count_for(colors: int) -> int:
	return clampi((colors + 1) / 2, 2, 6)   # [DECIDE] 2 at level 10, up to 6 from level 70


static func key(bottle: int, layer: int) -> int:
	return bottle * MAX_LAYERS + layer


## The blots for a level's start board: at most one per bottle, never a top layer.
## Seeded by level number, so everyone gets the same ones.
static func pick(board: PotionBoard, level: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = level * 1000 + SEED_SALT
	var bottles := []
	var colors := 0
	for i in board.bottles.size():
		var size: int = board.bottles[i].size()
		if size > 0:
			colors += 1
		if size >= 2:
			bottles.append(i)
	for i in range(bottles.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = bottles[i]
		bottles[i] = bottles[j]
		bottles[j] = tmp
	var out := {}
	for k in mini(bottles.size(), count_for(colors)):
		var b: int = bottles[k]
		out[key(b, rng.randi_range(0, board.bottles[b].size() - 2))] = true
	return out


## Uncovers the blots the last move exposed (call after every pour and undo).
## Removes them from `hidden` and returns their keys.
static func reveal(board: PotionBoard, hidden: Dictionary) -> Array:
	var out := []
	for k: int in hidden.keys():
		var b := k / MAX_LAYERS
		var layer := k % MAX_LAYERS
		if layer >= board.bottles[b].size() - 1 or board.is_bottle_complete(b):
			out.append(k)
	for k in out:
		hidden.erase(k)
	return out


## The hidden layer indexes of one bottle, for its view.
static func layers_of(hidden: Dictionary, bottle: int) -> Array:
	var out := []
	for k: int in hidden:
		if k / MAX_LAYERS == bottle:
			out.append(k % MAX_LAYERS)
	return out

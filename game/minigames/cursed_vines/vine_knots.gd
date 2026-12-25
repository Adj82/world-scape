class_name VineKnots
extends RefCounted
## Haunted levels (docs/MISCHIEFS.md): a Thistlewick ties knots in a few vines.
## A knotted vine needs two pulls: the first (once it's free to go) only
## loosens the knot (VineBoard.loosen). Knots don't change which vines block
## which, so the level's solvability proof (VineBoard.stuck_after_greedy)
## still holds, and normal levels are untouched.

const SEED_SALT := 5303


## How many vines get knotted, from the board's vine count.
static func count_for(vines: int) -> int:
	return clampi(vines / 8, 2, 5)   # [DECIDE]


## Knotted vine indexes {i: true} for a level's board, preferring vines of 3+
## cells (room to show the knot). Seeded by level number.
static func pick(board: VineBoard, level: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = level * 1000 + SEED_SALT
	var long := []
	var short := []
	for i in board.vines.size():
		if board.vines[i].size() >= 3:
			long.append(i)
		else:
			short.append(i)
	_shuffle(long, rng)
	_shuffle(short, rng)
	var pool := long + short
	var out := {}
	for k in mini(pool.size(), count_for(board.vines.size())):
		out[pool[k]] = true
	return out


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp

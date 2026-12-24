class_name PotionGenerator
extends RefCounted
## Builds the level: a seeded shuffle (same level for everyone, see GDD §7.1),
## re-rolled until the solver proves it can be solved.

const EMPTY_BOTTLES := 2
const MAX_ATTEMPTS := 40


## Difficulty curve from GDD §7.1.
static func color_count(level: int) -> int:
	if level <= 2:
		return 2
	if level <= 5:
		return 3
	if level <= 20:
		return 4 + (level - 6) * 3 / 15    # 4..6
	if level <= 50:
		return 7 + (level - 21) * 3 / 30   # 7..9
	return mini(12, 10 + (level - 51) / 25)


static func generate(level: int) -> PotionBoard:
	var colors := color_count(level)
	var board: PotionBoard
	for attempt in MAX_ATTEMPTS:
		board = _shuffled(colors, level * 1000 + attempt)
		if _too_easy(board):
			continue
		if PotionSolver.solve(board) != null:
			return board
	# Should never happen (tests cover many levels); give a spare bottle so it stays playable.
	push_warning("Potion Sort: no proven-solvable shuffle for level %d" % level)
	board.bottles.append([])
	return board


static func _shuffled(colors: int, seed_value: int) -> PotionBoard:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var layers: Array = []
	for c in colors:
		for i in PotionBoard.CAPACITY:
			layers.append(c)
	# Fisher-Yates with our own RNG (Array.shuffle uses the global one).
	for i in range(layers.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = layers[i]
		layers[i] = layers[j]
		layers[j] = tmp
	var bottles: Array = []
	for b in colors:
		bottles.append(layers.slice(b * PotionBoard.CAPACITY, (b + 1) * PotionBoard.CAPACITY))
	for e in EMPTY_BOTTLES:
		bottles.append([])
	return PotionBoard.new(bottles)


## Reject shuffles where a bottle starts already sorted.
static func _too_easy(board: PotionBoard) -> bool:
	for i in board.bottles.size():
		if board.is_bottle_complete(i):
			return true
	return false

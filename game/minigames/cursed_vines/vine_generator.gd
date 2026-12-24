class_name VineGenerator
extends RefCounted
## Builds a level (GDD §7.3): take the silhouette mask, fill it with random
## bent vine paths, then flip stuck vines until greedy removal clears the board.
## Seeded by level number. The silhouette is picked per player (their next
## restoration task, see VineMasks.pick), so two players on the same level get
## the same seed but may get different masks; without a mask the level uses
## the VineMasks.ORDER cycle and is the same for everyone.

const MAX_ATTEMPTS := 30
const MAX_FLIPS := 400
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


## GDD §7.3. Past level 100 the board grows to the mask's full 16×16
## (late-game variety; pinch-zoom keeps the cells tappable on phones).
static func grid_size(level: int) -> int:
	if level <= 5:
		return 8
	if level <= 20:
		return 10
	if level <= 50:
		return 12
	if level <= 100:
		return 14
	return 16


static func max_vine_length(level: int) -> int:
	if level <= 5:
		return 3
	if level <= 20:
		return 4
	return 6


## mask_name "" = the default ORDER cycle for this level.
static func generate(level: int, mask_name: String = "") -> VineBoard:
	var n := grid_size(level)
	if mask_name == "" or not VineMasks.MASKS.has(mask_name):
		mask_name = VineMasks.name_for(level)
	var mask_cells := VineMasks.cells(mask_name, n)
	var board: VineBoard
	for attempt in MAX_ATTEMPTS:
		var rng := RandomNumberGenerator.new()
		rng.seed = level * 1000 + attempt
		board = _fill(n, mask_cells, max_vine_length(level), rng)
		if board.vines.size() < 2:
			continue
		for f in MAX_FLIPS:
			var stuck := board.stuck_after_greedy()
			if stuck.is_empty():
				return board
			board.flip(stuck[rng.randi_range(0, stuck.size() - 1)])
	push_warning("Cursed Vines: no solvable layout for level %d" % level)
	return board


static func _fill(n: int, mask_cells: Array, max_len: int, rng: RandomNumberGenerator) -> VineBoard:
	var board := VineBoard.new()
	board.n = n
	for c in mask_cells:
		board.mask[c] = true
	var order := mask_cells.duplicate()
	_shuffle(order, rng)
	var used := {}
	var paths := []
	for start in order:
		if used.has(start):
			continue
		var path := [start]
		used[start] = true
		var target := rng.randi_range(2, max_len)
		while path.size() < target:
			var options := []
			for d in DIRS:
				var nb: Vector2i = path.back() + d
				if board.mask.has(nb) and not used.has(nb):
					options.append(nb)
			if options.is_empty():
				break
			var next: Vector2i = options[rng.randi_range(0, options.size() - 1)]
			path.append(next)
			used[next] = true
		if path.size() == 1:
			_attach_single(paths, start)   # lone cell: grow a neighbouring vine's end
		else:
			paths.append(path)
	for p in paths:
		if rng.randf() < 0.5:
			p.reverse()
		board.add_vine(p)
	return board


static func _attach_single(paths: Array, cell: Vector2i) -> void:
	for p in paths:
		if (p.back() - cell).length_squared() == 1:
			p.append(cell)
			return
		if (p.front() - cell).length_squared() == 1:
			p.push_front(cell)
			return
	# No neighbouring vine end: the cell stays bare (already revealed).


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp

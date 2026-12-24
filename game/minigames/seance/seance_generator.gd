class_name SeanceGenerator
extends RefCounted
## Offline puzzle generator (GDD §7.2), used by tools/gen_seance_levels.gd:
## place a valid solution, grow regions out from each ghost, then repair
## until the solver finds exactly one solution.
##
## Repair: if another solution exists, move one of its ghost cells into a
## neighbouring region. That region now holds two of its ghosts, so that
## alternative dies. Regions stay connected. Repeat until unique.

const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
const MAX_REPAIRS := 80


static func generate(n: int, rng: RandomNumberGenerator, max_attempts: int = 500) -> SeancePuzzle:
	for i in max_attempts:
		var p := SeancePuzzle.new()
		p.n = n
		p.solution = _random_solution(n, rng)
		p.regions = _grow_regions(n, p.solution, rng)
		if _repair(p, rng):
			return p
	return null


static func _repair(p: SeancePuzzle, rng: RandomNumberGenerator) -> bool:
	for step in MAX_REPAIRS:
		var sols := SeanceSolver.find_solutions(p, 2)
		if sols.size() == 1:
			return true
		var alt: Array = sols[0]
		if _same(alt, p.solution):
			alt = sols[1]
		# Cells of the alternative that aren't real ghosts, in random order.
		var cells := []
		for r in p.n:
			if alt[r] != p.solution[r]:
				cells.append(r * p.n + alt[r])
		_shuffle(cells, rng)
		var moved := false
		for idx in cells:
			if _move_to_neighbour_region(p, idx, rng):
				moved = true
				break
		if not moved:
			return false
	return false


## Reassigns cell idx to an adjacent region, if its own region stays connected.
static func _move_to_neighbour_region(p: SeancePuzzle, idx: int, rng: RandomNumberGenerator) -> bool:
	var n := p.n
	var r := idx / n
	var c := idx % n
	var own := p.regions[idx]
	var options := []
	for d in DIRS:
		var rr: int = r + d.x
		var cc: int = c + d.y
		if rr >= 0 and rr < n and cc >= 0 and cc < n and p.regions[rr * n + cc] != own:
			options.append(p.regions[rr * n + cc])
	if options.is_empty():
		return false
	p.regions[idx] = options[rng.randi_range(0, options.size() - 1)]
	if _is_connected(p, own):
		return true
	p.regions[idx] = own
	return false


static func _is_connected(p: SeancePuzzle, region: int) -> bool:
	var n := p.n
	var cells := {}
	for i in n * n:
		if p.regions[i] == region:
			cells[i] = true
	if cells.is_empty():
		return false
	var start: int = cells.keys()[0]
	var seen := {start: true}
	var stack := [start]
	while not stack.is_empty():
		var i: int = stack.pop_back()
		for d in DIRS:
			var rr: int = i / n + d.x
			var cc: int = i % n + d.y
			var j := rr * n + cc
			if rr >= 0 and rr < n and cc >= 0 and cc < n and cells.has(j) and not seen.has(j):
				seen[j] = true
				stack.append(j)
	return seen.size() == cells.size()


static func _same(a: Array, b: PackedInt32Array) -> bool:
	for i in a.size():
		if a[i] != b[i]:
			return false
	return true


static func _random_solution(n: int, rng: RandomNumberGenerator) -> PackedInt32Array:
	var cols := []
	cols.resize(n)
	var used := []
	used.resize(n)
	used.fill(false)
	_place(0, n, cols, used, rng)
	return PackedInt32Array(cols)


static func _place(row: int, n: int, cols: Array, used: Array, rng: RandomNumberGenerator) -> bool:
	if row == n:
		return true
	var order := range(n)
	_shuffle(order, rng)
	for c in order:
		if used[c] or (row > 0 and absi(cols[row - 1] - c) <= 1):
			continue
		cols[row] = c
		used[c] = true
		if _place(row + 1, n, cols, used, rng):
			return true
		used[c] = false
	return false


## Each region starts at one solution ghost and grows into random neighbouring cells.
static func _grow_regions(n: int, sol: PackedInt32Array, rng: RandomNumberGenerator) -> PackedInt32Array:
	var reg := []
	reg.resize(n * n)
	reg.fill(-1)
	for r in n:
		reg[r * n + sol[r]] = r
	var remaining := n * n - n
	while remaining > 0:
		var cand := []
		for i in n * n:
			if reg[i] != -1:
				continue
			var r := i / n
			var c := i % n
			for d in DIRS:
				var rr: int = r + d.x
				var cc: int = c + d.y
				if rr >= 0 and rr < n and cc >= 0 and cc < n and reg[rr * n + cc] != -1:
					cand.append([i, reg[rr * n + cc]])
		var pick: Array = cand[rng.randi_range(0, cand.size() - 1)]
		reg[pick[0]] = pick[1]
		remaining -= 1
	return PackedInt32Array(reg)


static func _shuffle(a: Array, rng: RandomNumberGenerator) -> void:
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = a[i]
		a[i] = a[j]
		a[j] = tmp

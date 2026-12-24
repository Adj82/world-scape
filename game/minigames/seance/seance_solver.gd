class_name SeanceSolver
extends RefCounted
## Searches row by row: one ghost per row/column/region,
## and no two ghosts touching (only the previous row can touch).


## Number of solutions, stopping early at `limit` (2 is enough to test uniqueness).
static func count_solutions(p: SeancePuzzle, limit: int = 2) -> int:
	return find_solutions(p, limit).size()


## Up to `limit` solutions, each an Array where [row] = column.
static func find_solutions(p: SeancePuzzle, limit: int = 2) -> Array:
	var found := []
	var cols := []
	cols.resize(p.n)
	var col_used := []
	col_used.resize(p.n)
	col_used.fill(false)
	var reg_used := []
	reg_used.resize(p.n)
	reg_used.fill(false)
	_search(p, 0, cols, col_used, reg_used, found, limit)
	return found


static func _search(p: SeancePuzzle, row: int, cols: Array, col_used: Array, reg_used: Array,
		found: Array, limit: int) -> void:
	if found.size() >= limit:
		return
	if row == p.n:
		found.append(cols.duplicate())
		return
	for c in p.n:
		if col_used[c]:
			continue
		if row > 0 and absi(cols[row - 1] - c) <= 1:
			continue
		var reg := p.regions[row * p.n + c]
		if reg_used[reg]:
			continue
		cols[row] = c
		col_used[c] = true
		reg_used[reg] = true
		_search(p, row + 1, cols, col_used, reg_used, found, limit)
		col_used[c] = false
		reg_used[reg] = false

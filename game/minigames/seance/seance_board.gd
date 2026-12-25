class_name SeanceBoard
extends RefCounted
## Player state on a Séance puzzle (no visuals): each cell is empty,
## marked X, or holds a ghost. Hinted ghosts are locked.

enum { EMPTY, MARK, GHOST }

var puzzle: SeancePuzzle
var n := 0
var cells: Array = []        # EMPTY / MARK / GHOST per cell, row-major
var locked: Dictionary = {}  # idx -> true for ghosts placed by a hint
var holes: Dictionary = {}   # idx -> true: a Mothkin hole (haunted levels), always empty


func _init(p: SeancePuzzle) -> void:
	puzzle = p
	n = p.n
	clear()


func clear() -> void:
	cells.resize(n * n)
	cells.fill(EMPTY)
	locked.clear()


## Tap: empty → X → ghost → empty. Returns the new state.
func cycle(idx: int) -> int:
	if locked.has(idx) or holes.has(idx):
		return cells[idx]
	cells[idx] = (cells[idx] + 1) % 3
	return cells[idx]


func set_state(idx: int, state: int) -> void:
	if not locked.has(idx) and not holes.has(idx):
		cells[idx] = state


func ghosts() -> Array:
	var out := []
	for i in cells.size():
		if cells[i] == GHOST:
			out.append(i)
	return out


func is_correct(idx: int) -> bool:
	return puzzle.is_solution_cell(idx / n, idx % n)


func clashes(a: int, b: int) -> bool:
	var ra := a / n
	var ca := a % n
	var rb := b / n
	var cb := b % n
	return ra == rb or ca == cb \
			or puzzle.regions[a] == puzzle.regions[b] \
			or (absi(ra - rb) <= 1 and absi(ca - cb) <= 1)


## Ghost cells that break a rule (shown in red).
func conflicts() -> Dictionary:
	var bad := {}
	var g := ghosts()
	for i in g.size():
		for j in range(i + 1, g.size()):
			if clashes(g[i], g[j]):
				bad[g[i]] = true
				bad[g[j]] = true
	return bad


func is_solved() -> bool:
	return ghosts().size() == n and conflicts().is_empty()


## Empty cells ruled out by the ghosts already placed (Auto-X booster).
func ruled_out_cells() -> Array:
	var out := []
	var g := ghosts()
	for i in cells.size():
		if cells[i] != EMPTY or holes.has(i):
			continue
		for gi in g:
			if clashes(i, gi):
				out.append(i)
				break
	return out


## Places one correct ghost in a row that lacks one (Hint booster).
## Clears anything in that row first. Returns the cell, or -1 if none left.
func reveal_one() -> int:
	for r in n:
		var idx := r * n + puzzle.solution[r]
		if cells[idx] == GHOST:
			continue
		for c in n:
			if cells[r * n + c] == GHOST and not locked.has(r * n + c):
				cells[r * n + c] = EMPTY
		cells[idx] = GHOST
		locked[idx] = true
		return idx
	return -1

class_name PotionSolver
extends RefCounted
## Depth-first search with a visited set. Used by the generator to reject
## unsolvable shuffles (and later, maybe, for a hint booster).

const DEFAULT_MAX_STATES := 60000


## Returns an Array of [from, to] moves that solves the board,
## or null if no solution was found within max_states.
static func solve(board: PotionBoard, max_states: int = DEFAULT_MAX_STATES):
	var b := board.duplicate_board()
	var path: Array = []
	var budget := [max_states]   # Array so recursion shares one counter
	if _dfs(b, {}, path, budget):
		return path
	return null


static func _dfs(b: PotionBoard, visited: Dictionary, path: Array, budget: Array) -> bool:
	if b.is_solved():
		return true
	var k := b.key()
	if visited.has(k) or budget[0] <= 0:
		return false
	visited[k] = true
	budget[0] -= 1
	for m in _moves(b):
		var amount := b.pour(m[0], m[1])
		path.append(m)
		if _dfs(b, visited, path, budget):
			return true
		path.pop_back()
		b.unpour(m[0], m[1], amount)
	return false


## Legal moves, minus pointless ones, best first:
## onto a matching colour before into an empty bottle.
static func _moves(b: PotionBoard) -> Array:
	var onto_colour := []
	var into_empty := []
	var n := b.bottles.size()
	for from in n:
		var src: Array = b.bottles[from]
		if src.is_empty() or b.is_bottle_complete(from):
			continue
		var single_colour := b.top_run(from) == src.size()
		var tried_empty := false
		for to in n:
			if not b.can_pour(from, to):
				continue
			if b.bottles[to].is_empty():
				# Moving a one-colour bottle into an empty one changes nothing,
				# and all empty bottles are equivalent.
				if single_colour or tried_empty:
					continue
				tried_empty = true
				into_empty.append([from, to])
			else:
				onto_colour.append([from, to])
	return onto_colour + into_empty

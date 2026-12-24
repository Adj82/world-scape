class_name PotionSolver
extends RefCounted
## Depth-first search with a visited set. Used by the generator to reject
## unsolvable shuffles (and later, maybe, for a hint booster).
##
## Speed (phones): each bottle is packed into one int, 4 bits per layer,
## bottom layer in the lowest bits, colour id + 1 per layer (0 = no layer).
## A state's visited key is the sorted array of those ints, so bottle order
## doesn't matter. The search visits states in EXACTLY the same order as the
## original PotionBoard-based search, with the same budget, so it accepts and
## rejects the same shuffles: changing that order would change every
## player's levels (see GDD §7.1).

const DEFAULT_MAX_STATES := 60000

var _codes := PackedInt32Array()
var _visited: Dictionary = {}
var _budget := 0
var _path: Array = []


## Returns an Array of [from, to] moves that solves the board,
## or null if no solution was found within max_states.
static func solve(board: PotionBoard, max_states: int = DEFAULT_MAX_STATES):
	var s := PotionSolver.new()
	for b in board.bottles:
		s._codes.append(encode(b))
	s._budget = max_states
	if s._dfs():
		return s._path
	return null


## One bottle (bottom layer first) as an int. Needs CAPACITY 4 and < 15 colours.
## A finished bottle is 0 (empty) or a multiple of 0x1111 (4 layers, one colour).
static func encode(bottle: Array) -> int:
	var code := 0
	for i in bottle.size():
		code |= (int(bottle[i]) + 1) << (4 * i)
	return code


static func _size(code: int) -> int:
	if code == 0:
		return 0
	if code < 0x10:
		return 1
	if code < 0x100:
		return 2
	if code < 0x1000:
		return 3
	return 4


## How many layers of the top colour sit on top (size > 0).
static func _run(code: int, size: int) -> int:
	var top := (code >> (4 * (size - 1))) & 15
	var n := 1
	var i := size - 2
	while i >= 0 and ((code >> (4 * i)) & 15) == top:
		n += 1
		i -= 1
	return n


func _dfs() -> bool:
	var solved := true
	for c: int in _codes:
		if c != 0 and (c < 0x1000 or c % 0x1111 != 0):   # not empty and not 4 of one colour
			solved = false
			break
	if solved:
		return true
	var key := _codes.duplicate()
	key.sort()
	if _visited.has(key) or _budget <= 0:
		return false
	_visited[key] = true
	_budget -= 1
	for m: int in _moves():
		var from := m >> 5
		var to := m & 31
		var old_from := _codes[from]
		var old_to := _codes[to]
		_pour(from, to)
		_path.append([from, to])
		if _dfs():
			return true
		_path.pop_back()
		_codes[from] = old_from
		_codes[to] = old_to
	return false


## Legal moves (from * 32 + to), minus pointless ones, best first:
## onto a matching colour before into an empty bottle. Same order as
## PotionBoard-based move listing: by source bottle, then target bottle.
func _moves() -> PackedInt32Array:
	var onto := PackedInt32Array()
	var into_empty := PackedInt32Array()
	var n := _codes.size()
	# Top colour of each bottle that has room: 0 = empty, -1 = full.
	var tops := PackedInt32Array()
	tops.resize(n)
	for i in n:
		var c := _codes[i]
		if c >= 0x1000:
			tops[i] = -1
		elif c >= 0x100:
			tops[i] = c >> 8
		elif c >= 0x10:
			tops[i] = c >> 4
		else:
			tops[i] = c
	for from in n:
		var src := _codes[from]
		if src == 0 or (src >= 0x1000 and src % 0x1111 == 0):
			continue   # empty or complete
		var ss := _size(src)
		var top := src >> 12 if ss == 4 else tops[from]
		# Moving a one-colour bottle into an empty one changes nothing,
		# and all empty bottles are equivalent.
		var single_colour := _run(src, ss) == ss
		var tried_empty := false
		for to in n:
			if to == from:
				continue
			var t := tops[to]
			if t == 0:
				if single_colour or tried_empty:
					continue
				tried_empty = true
				into_empty.append(from * 32 + to)
			elif t == top:
				onto.append(from * 32 + to)
	onto.append_array(into_empty)
	return onto


func _pour(from: int, to: int) -> void:
	var src := _codes[from]
	var dst := _codes[to]
	var ss := _size(src)
	var ds := _size(dst)
	var top := (src >> (4 * (ss - 1))) & 15
	var amount := mini(_run(src, ss), 4 - ds)
	_codes[from] = src & ((1 << (4 * (ss - amount))) - 1)
	for i in amount:
		dst |= top << (4 * (ds + i))
	_codes[to] = dst

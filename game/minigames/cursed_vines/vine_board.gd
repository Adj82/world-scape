class_name VineBoard
extends RefCounted
## Cursed Vines rules (no visuals). A vine is a path of cells (Vector2i(x, y));
## its tip is the LAST cell and it points from the second-last cell to the tip.
## A vine can slide out only if every cell ahead of the tip, up to the grid
## edge, is free of vines (its own body included).

var n := 0
var mask: Dictionary = {}     # Vector2i -> true, the silhouette under the vines
var vines: Array = []         # Array of Array[Vector2i]
var alive: Array = []         # bool per vine
var _owner: Dictionary = {}   # Vector2i -> index of the alive vine on that cell
var knots: Dictionary = {}    # vine index -> true: knotted (haunted levels, VineKnots)


func add_vine(path: Array) -> void:
	vines.append(path)
	alive.append(true)
	for cell in path:
		_owner[cell] = vines.size() - 1


func direction(i: int) -> Vector2i:
	var v: Array = vines[i]
	return v[v.size() - 1] - v[v.size() - 2]


func tip(i: int) -> Vector2i:
	return vines[i].back()


func vine_at(cell: Vector2i) -> int:
	return _owner.get(cell, -1)


func is_free(i: int) -> bool:
	var d := direction(i)
	var p := tip(i) + d
	while p.x >= 0 and p.y >= 0 and p.x < n and p.y < n:
		if _owner.has(p):
			return false
		p += d
	return true


## How many cells the tip travels to leave the grid (for the slide animation).
func exit_distance(i: int) -> int:
	var d := direction(i)
	var t := tip(i)
	var steps := 0
	while t.x >= 0 and t.y >= 0 and t.x < n and t.y < n:
		t += d
		steps += 1
	return steps


## The first pull on a free, knotted vine only loosens the knot.
## Returns true if it was knotted (then the vine stays).
func loosen(i: int) -> bool:
	return knots.erase(i)


func remove(i: int) -> void:
	alive[i] = false
	for cell in vines[i]:
		if _owner.get(cell, -1) == i:
			_owner.erase(cell)


func remaining() -> int:
	return alive.count(true)


func is_cleared() -> bool:
	return remaining() == 0


func free_vines() -> Array:
	var out := []
	for i in vines.size():
		if alive[i] and is_free(i):
			out.append(i)
	return out


func flip(i: int) -> void:
	vines[i].reverse()


## Removing a vine never blocks another, so greedy removal is an exact
## solvability test. Returns the alive vines that could never leave, in index
## order ([] = solvable). Doesn't change the board.
##
## Same answer as repeatedly removing any free vine (the stuck set doesn't
## depend on removal order), but computed in one pass: each vine waits for
## the vines on its exit ray; a vine whose own body is on its ray never leaves.
func stuck_after_greedy() -> Array:
	var count := vines.size()
	# Flat owner grid (faster than the _owner dictionary in this hot loop).
	var grid := PackedInt32Array()
	grid.resize(n * n)
	grid.fill(-1)
	for i in count:
		if alive[i]:
			for cell: Vector2i in vines[i]:
				grid[cell.y * n + cell.x] = i
	var waiting := PackedInt32Array()     # blockers not yet removed, per vine
	waiting.resize(count)
	var blocks: Array = []                # vine -> Array of vines it is in the way of
	blocks.resize(count)
	var queue := PackedInt32Array()
	for i in count:
		blocks[i] = []
	for i in count:
		if not alive[i]:
			continue
		var seen := PackedInt32Array()
		var d := direction(i)
		var p := tip(i) + d
		var self_blocked := false
		while p.x >= 0 and p.y >= 0 and p.x < n and p.y < n:
			var o := grid[p.y * n + p.x]
			if o == i:
				self_blocked = true
				break
			if o >= 0 and not seen.has(o):
				seen.append(o)
			p += d
		if self_blocked:
			waiting[i] = -1               # its own body is in the way: never free
			continue
		waiting[i] = seen.size()
		for o in seen:
			blocks[o].append(i)
		if seen.is_empty():
			queue.append(i)
	var head := 0
	while head < queue.size():
		var v := queue[head]
		head += 1
		for w: int in blocks[v]:
			waiting[w] -= 1
			if waiting[w] == 0:
				queue.append(w)
	var freed := {}
	for v in queue:
		freed[v] = true
	var stuck := []
	for i in count:
		if alive[i] and not freed.has(i):
			stuck.append(i)
	return stuck

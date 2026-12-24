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
## solvability test. Returns the vines that could never leave ([] = solvable).
func stuck_after_greedy() -> Array:
	var saved := alive.duplicate()
	var progress := true
	while progress:
		progress = false
		for i in vines.size():
			if alive[i] and is_free(i):
				remove(i)
				progress = true
	var stuck := []
	for i in vines.size():
		if alive[i]:
			stuck.append(i)
	alive = saved
	_owner.clear()
	for i in vines.size():
		if alive[i]:
			for cell in vines[i]:
				_owner[cell] = i
	return stuck

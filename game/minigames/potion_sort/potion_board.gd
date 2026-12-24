class_name PotionBoard
extends RefCounted
## Pure Potion Sort rules (no visuals), so they can be tested headless.
## Each bottle is an Array of colour ids, bottom layer first.

const CAPACITY := 4

var bottles: Array = []


func _init(p_bottles: Array = []) -> void:
	for b in p_bottles:
		bottles.append((b as Array).duplicate())


func duplicate_board() -> PotionBoard:
	return PotionBoard.new(bottles)


## How many same-coloured layers sit on top of bottle i.
func top_run(i: int) -> int:
	var b: Array = bottles[i]
	if b.is_empty():
		return 0
	var c: int = b.back()
	var n := 0
	for j in range(b.size() - 1, -1, -1):
		if b[j] != c:
			break
		n += 1
	return n


func is_bottle_complete(i: int) -> bool:
	return bottles[i].size() == CAPACITY and top_run(i) == CAPACITY


func can_pour(from: int, to: int) -> bool:
	if from == to:
		return false
	var src: Array = bottles[from]
	var dst: Array = bottles[to]
	if src.is_empty() or dst.size() >= CAPACITY:
		return false
	return dst.is_empty() or dst.back() == src.back()


## Pours every matching top layer that fits. Returns layers moved (0 = illegal).
func pour(from: int, to: int) -> int:
	if not can_pour(from, to):
		return 0
	var amount := mini(top_run(from), CAPACITY - bottles[to].size())
	for i in amount:
		bottles[to].append(bottles[from].pop_back())
	return amount


## Reverses a pour that moved `amount` layers (for undo and the solver).
func unpour(from: int, to: int, amount: int) -> void:
	for i in amount:
		bottles[from].append(bottles[to].pop_back())


## Won when every bottle is empty or full of one colour.
func is_solved() -> bool:
	for i in bottles.size():
		if not bottles[i].is_empty() and not is_bottle_complete(i):
			return false
	return true


## Order-independent state id: two boards with the same bottles in any order match.
func key() -> String:
	var parts := PackedStringArray()
	for b in bottles:
		var s := ""
		for c in b:
			s += char(65 + c)
		parts.append(s)
	parts.sort()
	return "|".join(parts)

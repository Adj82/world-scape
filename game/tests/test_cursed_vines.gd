extends SceneTree
## Headless checks for Cursed Vines: masks, rules, generator.
## Run: godot --path game --headless -s res://tests/test_cursed_vines.gd

const LEVELS_TO_CHECK := 80

var _failures := 0


func _init() -> void:
	_test_masks()
	_test_rules()
	_test_generator()
	if _failures:
		printerr("Cursed Vines: %d check(s) FAILED" % _failures)
	else:
		print("Cursed Vines: all checks passed")
	quit(1 if _failures else 0)


func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: " + what)


func _test_masks() -> void:
	for name in VineMasks.ORDER:
		var rows: Array = VineMasks.MASKS[name]
		_check(rows.size() == VineMasks.SIZE, "%s has 16 rows" % name)
		for r in rows:
			_check(r.length() == VineMasks.SIZE, "%s rows are 16 wide" % name)
		_check(VineMasks.cells(name, 8).size() >= 8, "%s still has cells at 8×8" % name)


func _test_rules() -> void:
	# A: horizontal vine pointing right at the edge. B: vertical vine pointing up, blocked by A.
	var b := VineBoard.new()
	b.n = 5
	b.add_vine([Vector2i(2, 1), Vector2i(3, 1), Vector2i(4, 1)])   # A → right, free
	b.add_vine([Vector2i(3, 3), Vector2i(3, 2)])                   # B ↑ up, hits A at (3,1)
	_check(b.direction(0) == Vector2i(1, 0), "direction from tip")
	_check(b.is_free(0), "vine at the edge is free")
	_check(not b.is_free(1), "vine with another vine ahead is blocked")
	_check(b.stuck_after_greedy().is_empty(), "board is solvable")
	_check(b.remaining() == 2, "solvability check doesn't change the board")
	b.remove(0)
	_check(b.is_free(1), "removing the blocker frees the vine")
	_check(b.vine_at(Vector2i(3, 1)) == -1 and b.vine_at(Vector2i(3, 3)) == 1, "vine_at tracks removals")

	# A hook whose tip points back into its own body can never leave
	# until it is flipped.
	var u := VineBoard.new()
	u.n = 4
	u.add_vine([Vector2i(3, 1), Vector2i(3, 2), Vector2i(2, 2), Vector2i(1, 2), Vector2i(1, 1), Vector2i(2, 1)])
	_check(u.direction(0) == Vector2i(1, 0), "hook points right, at its own start")
	_check(not u.is_free(0), "vine blocked by its own body")
	_check(u.stuck_after_greedy() == [0], "self-blocked vine reported stuck")
	u.flip(0)
	_check(u.is_free(0), "flipped hook can leave")


func _test_generator() -> void:
	var worst := 0
	for level in range(1, LEVELS_TO_CHECK + 1):
		var t0 := Time.get_ticks_msec()
		var b := VineGenerator.generate(level)
		worst = maxi(worst, Time.get_ticks_msec() - t0)
		var tag := "level %d" % level
		_check(b.n == VineGenerator.grid_size(level), tag + " grid size")
		_check(b.vines.size() >= 2, tag + " has vines")
		_check(b.stuck_after_greedy().is_empty(), tag + " solvable")
		var covered := {}
		for v in b.vines:
			_check(v.size() >= 2, tag + " vines have a direction")
			for i in v.size():
				_check(b.mask.has(v[i]), tag + " vines stay on the silhouette")
				_check(not covered.has(v[i]), tag + " vines don't overlap")
				covered[v[i]] = true
				if i > 0:
					_check((v[i] - v[i - 1]).length_squared() == 1, tag + " vine cells are adjacent")
		_check(not b.free_vines().is_empty(), tag + " has a first move")
	var a := VineGenerator.generate(12)
	var c := VineGenerator.generate(12)
	_check(str(a.vines) == str(c.vines), "same level, same vines")
	print("Generated %d levels, worst %d ms" % [LEVELS_TO_CHECK, worst])

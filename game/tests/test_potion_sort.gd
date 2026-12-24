extends SceneTree
## Headless checks for Potion Sort rules, solver and generator.
## Run: godot --path game --headless -s res://tests/test_potion_sort.gd

const LEVELS_TO_CHECK := 120

var _failures := 0


func _init() -> void:
	_test_rules()
	_test_generator()
	if _failures:
		printerr("Potion Sort: %d check(s) FAILED" % _failures)
	else:
		print("Potion Sort: all checks passed")
	quit(1 if _failures else 0)


func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: " + what)


func _test_rules() -> void:
	var b := PotionBoard.new([[0, 1, 1], [1], [], [0, 0, 0]])
	_check(b.can_pour(0, 1), "can pour onto matching colour")
	_check(not b.can_pour(3, 1), "cannot pour onto a different colour")
	_check(b.can_pour(3, 2), "can pour into an empty bottle")
	_check(not b.can_pour(2, 0), "cannot pour from an empty bottle")
	_check(not b.can_pour(1, 1), "cannot pour into itself")

	var moved := b.pour(0, 1)
	_check(moved == 2, "all matching top layers pour together (got %d)" % moved)
	_check(b.bottles[0] == [0] and b.bottles[1] == [1, 1, 1], "pour result")
	b.unpour(0, 1, moved)
	_check(b.bottles[0] == [0, 1, 1] and b.bottles[1] == [1], "unpour restores")

	var partial := PotionBoard.new([[2, 2, 2], [2, 2]])
	_check(partial.pour(0, 1) == 2, "pour stops when the target is full")
	_check(partial.bottles[0] == [2] and partial.bottles[1].size() == 4, "partial pour result")
	_check(not partial.can_pour(0, 1), "cannot pour into a full bottle")

	_check(PotionBoard.new([[0, 0, 0, 0], [], [1, 1, 1, 1]]).is_solved(), "sorted board is solved")
	_check(not PotionBoard.new([[0, 0, 0], [0]]).is_solved(), "split colour is not solved")

	var a := PotionBoard.new([[0, 1], [], [1, 0]])
	var c := PotionBoard.new([[1, 0], [0, 1], []])
	_check(a.key() == c.key(), "key ignores bottle order")


func _test_generator() -> void:
	var worst_ms := 0
	var total_ms := 0
	for level in range(1, LEVELS_TO_CHECK + 1):
		var t0 := Time.get_ticks_msec()
		var board := PotionGenerator.generate(level)
		var dt := Time.get_ticks_msec() - t0
		worst_ms = maxi(worst_ms, dt)
		total_ms += dt

		var colors := PotionGenerator.color_count(level)
		_check(board.bottles.size() == colors + PotionGenerator.EMPTY_BOTTLES,
				"level %d: bottle count" % level)
		var counts := {}
		for bottle in board.bottles:
			for col in bottle:
				counts[col] = counts.get(col, 0) + 1
		_check(counts.size() == colors, "level %d: colour count" % level)
		for col in counts:
			_check(counts[col] == PotionBoard.CAPACITY, "level %d: colour %d has 4 layers" % [level, col])
		_check(not board.is_solved(), "level %d: starts unsolved" % level)

		var solution = PotionSolver.solve(board)
		_check(solution != null, "level %d: solvable" % level)
		if solution != null:
			var copy := board.duplicate_board()
			for m in solution:
				_check(copy.pour(m[0], m[1]) > 0, "level %d: solution move is legal" % level)
			_check(copy.is_solved(), "level %d: solution solves it" % level)

	_check(PotionGenerator.generate(37).key() == PotionGenerator.generate(37).key(),
			"same level gives the same board")
	_check(PotionGenerator.generate(37).key() != PotionGenerator.generate(38).key(),
			"different levels differ")
	print("Generated %d levels: worst %d ms, average %d ms"
			% [LEVELS_TO_CHECK, worst_ms, total_ms / LEVELS_TO_CHECK])

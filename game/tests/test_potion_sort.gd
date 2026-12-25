extends SceneTree
## Headless checks for Potion Sort rules, solver and generator.
## Run: godot --path game --headless -s res://tests/test_potion_sort.gd

const LEVELS_TO_CHECK := 120
## Late levels for a long game (the mansion needs ~280 wins across 3 games).
const HIGH_LEVELS := [150, 200, 225, 250, 300, 332, 350, 400, 500]
## md5 of str(bottles) for levels 1..150, one per line. If this fails, the
## generator/solver changed EVERY player's levels: only update it on purpose.
const GOLDEN_1_150 := "32337c6a97bf886c098dca989750ec19"

var _failures := 0


func _init() -> void:
	_test_rules()
	_test_solver_matches_reference()
	_test_generator()
	_test_golden_levels()
	_test_high_levels()
	_test_blots()
	_test_brewer()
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
	_check(PotionGenerator.color_count(101) == 12 and PotionGenerator.color_count(10000) == 12,
			"colour count caps at 12 (palette size)")
	print("Generated %d levels: worst %d ms, average %d ms"
			% [LEVELS_TO_CHECK, worst_ms, total_ms / LEVELS_TO_CHECK])


## The fast solver must make exactly the same decisions as the original
## PotionBoard-based search (same move order, same state budget), including
## giving up at the budget, or players' levels would change.
func _test_solver_matches_reference() -> void:
	var checked := 0
	var nulls := 0
	for colors in [3, 5, 7, 9, 12]:
		for seed_value in 12:
			var board := PotionGenerator._shuffled(colors, 777000 + colors * 100 + seed_value)
			for budget in [400, 4000]:
				var fast = PotionSolver.solve(board, budget)
				var ref = _reference_solve(board, budget)
				_check(str(fast) == str(ref), "solver matches reference (%d colours, seed %d, budget %d)"
						% [colors, seed_value, budget])
				checked += 1
				if ref == null:
					nulls += 1
	_check(nulls > 0 and nulls < checked, "reference comparison covers both found and given-up cases")
	print("Solver matches the reference on %d searches (%d gave up)" % [checked, nulls])


func _test_golden_levels() -> void:
	var s := ""
	for level in range(1, 151):
		s += str(PotionGenerator.generate(level).bottles) + "\n"
	_check(s.md5_text() == GOLDEN_1_150,
			"levels 1..150 unchanged (generator/solver changes alter every player's levels)")


func _test_high_levels() -> void:
	var worst := 0
	for level in HIGH_LEVELS:
		var t0 := Time.get_ticks_msec()
		var board := PotionGenerator.generate(level)
		worst = maxi(worst, Time.get_ticks_msec() - t0)
		var tag := "level %d" % level
		_check(board.bottles.size() == 12 + PotionGenerator.EMPTY_BOTTLES, tag + ": capped at 12 colours + 2 empty")
		_check(not board.is_solved(), tag + ": starts unsolved")
		_check(PotionSolver.solve(board) != null, tag + ": solvable")
	_check(worst < 2000, "late levels generate in bounded time (worst %d ms)" % worst)
	print("High levels %s: worst %d ms" % [str(HIGH_LEVELS), worst])


## Haunted levels: the Inkmite blots are the same every time, sit under a
## bottle's top layer (one per bottle), and are all uncovered once solved.
func _test_blots() -> void:
	var b := PotionBoard.new([[0, 1, 1], [], [2]])
	var h := {PotionBlots.key(0, 1): true}
	_check(PotionBlots.reveal(b, h).is_empty() and h.size() == 1, "a covered blot stays hidden")
	b.pour(0, 1)
	_check(PotionBlots.reveal(b, h) == [PotionBlots.key(0, 1)] and h.is_empty(),
			"a blot poured away with its colour is uncovered")
	b = PotionBoard.new([[0, 1, 2], [2]])
	h = {PotionBlots.key(0, 1): true}
	b.pour(0, 1)
	_check(PotionBlots.reveal(b, h).size() == 1, "a blot that becomes the top layer is uncovered")
	for level in range(10, 201, 10):
		var board := PotionGenerator.generate(level)
		var blots := PotionBlots.pick(board, level)
		var tag := "haunted level %d" % level
		_check(blots == PotionBlots.pick(board, level), tag + ": same blots every time")
		_check(blots.size() == PotionBlots.count_for(PotionGenerator.color_count(level)), tag + ": blot count")
		var per_bottle := {}
		for k: int in blots:
			var bottle := k / PotionBlots.MAX_LAYERS
			_check(k % PotionBlots.MAX_LAYERS < board.bottles[bottle].size() - 1, tag + ": blot under the top layer")
			_check(not per_bottle.has(bottle), tag + ": one blot per bottle")
			per_bottle[bottle] = true
		# Play the solver's solution: every blot is uncovered by the end.
		var hidden := blots.duplicate()
		var play := board.duplicate_board()
		for m in PotionSolver.solve(board):
			play.pour(m[0], m[1])
			PotionBlots.reveal(play, hidden)
		_check(play.is_solved() and hidden.is_empty(), tag + ": every blot uncovered when solved")


## Background generation gives the same board as generating directly.
func _test_brewer() -> void:
	LevelBrewer.clear()
	LevelBrewer.request("potion:41", PotionGenerator.generate.bind(41))
	var b: PotionBoard = LevelBrewer.get_now("potion:41", PotionGenerator.generate.bind(41))
	_check(b != null and b.key() == PotionGenerator.generate(41).key(), "brewed level matches")
	var again = LevelBrewer.poll("potion:41", PotionGenerator.generate.bind(41))
	_check(again == b, "brewed level stays cached")
	LevelBrewer.clear()


# ---------- reference: the original solver, kept only to test against ----------

func _reference_solve(board: PotionBoard, max_states: int):
	var b := board.duplicate_board()
	var path: Array = []
	var budget := [max_states]
	if _ref_dfs(b, {}, path, budget):
		return path
	return null


func _ref_dfs(b: PotionBoard, visited: Dictionary, path: Array, budget: Array) -> bool:
	if b.is_solved():
		return true
	var k := b.key()
	if visited.has(k) or budget[0] <= 0:
		return false
	visited[k] = true
	budget[0] -= 1
	for m in _ref_moves(b):
		var amount := b.pour(m[0], m[1])
		path.append(m)
		if _ref_dfs(b, visited, path, budget):
			return true
		path.pop_back()
		b.unpour(m[0], m[1], amount)
	return false


func _ref_moves(b: PotionBoard) -> Array:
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
				if single_colour or tried_empty:
					continue
				tried_empty = true
				into_empty.append([from, to])
			else:
				onto_colour.append([from, to])
	return onto_colour + into_empty

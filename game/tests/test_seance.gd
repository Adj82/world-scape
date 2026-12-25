extends SceneTree
## Headless checks for Séance: shipped puzzles, symmetries, board rules.
## Run: godot --path game --headless -s res://tests/test_seance.gd

var _failures := 0


func _init() -> void:
	_test_shipped_puzzles()
	_test_level_mapping()
	_test_long_game()
	_test_board()
	_test_holes()
	if _failures:
		printerr("Séance: %d check(s) FAILED" % _failures)
	else:
		print("Séance: all checks passed")
	quit(1 if _failures else 0)


func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: " + what)


## Every shipped puzzle: right shape, connected regions, stored solution valid and unique.
func _test_shipped_puzzles() -> void:
	var pools := SeanceLevels.pools()
	var total := 0
	for key in pools:
		var n := int(key)
		for d in pools[key]:
			var p := SeancePuzzle.from_dict(d)
			var tag := "%d×%d #%d" % [n, n, total]
			total += 1
			_check(p.n == n and p.regions.size() == n * n and p.solution.size() == n, tag + " shape")
			var regions_seen := {}
			for r in p.regions:
				regions_seen[r] = true
			_check(regions_seen.size() == n, tag + " has n regions")
			for reg in n:
				_check(SeanceGenerator._is_connected(p, reg), tag + " region %d connected" % reg)
			var sols := SeanceSolver.find_solutions(p, 2)
			_check(sols.size() == 1, tag + " has exactly one solution")
			if sols.size() == 1:
				_check(SeanceGenerator._same(sols[0], p.solution), tag + " stored solution is the solution")
	_check(total > 0, "puzzles shipped")
	print("Checked %d shipped puzzles" % total)


func _test_level_mapping() -> void:
	_check(SeanceLevels.size_for(1) == 4 and SeanceLevels.size_for(5) == 5, "early levels are small")
	_check(SeanceLevels.size_for(6) == 6 and SeanceLevels.size_for(30) == 6, "6×6 band")
	_check(SeanceLevels.size_for(61) == 8 and SeanceLevels.size_for(500) == 9, "late levels are big")
	# Levels past the pool size reuse puzzles under a symmetry; they must stay valid and unique.
	for level in [1, 3, 15, 31, 40, 61, 200, 121 + 80 * 3, 999]:
		var p := SeanceLevels.puzzle_for(level)
		_check(SeanceSolver.count_solutions(p, 2) == 1, "level %d unique" % level)
		var sols := SeanceSolver.find_solutions(p, 1)
		_check(sols.size() == 1 and SeanceGenerator._same(sols[0], p.solution), "level %d solution matches" % level)
	_check(SeanceLevels.puzzle_for(7).to_dict() == SeanceLevels.puzzle_for(7).to_dict(), "same level, same puzzle")
	var a := SeanceLevels.puzzle_for(6 + 50).to_dict()   # first reuse of the 6×6 pool
	var b := SeanceLevels.puzzle_for(6).to_dict()
	_check(a.regions != b.regions, "reused puzzle looks different")


## A long game (~280 wins across 3 games): every level up to 400 loads fast,
## sizes never shrink and cap at 9×9, and every puzzle stays unique.
func _test_long_game() -> void:
	var prev := 0
	var worst := 0
	var t_all := Time.get_ticks_msec()
	var seen := {}
	for level in range(1, 401):
		var t0 := Time.get_ticks_usec()
		var p := SeanceLevels.puzzle_for(level)
		worst = maxi(worst, Time.get_ticks_usec() - t0)
		var n := SeanceLevels.size_for(level)
		_check(p.n == n and n >= prev and n <= 9, "level %d size %d" % [level, n])
		prev = n
		_check(SeanceSolver.count_solutions(p, 2) == 1, "level %d unique" % level)
		seen[p.to_dict().regions] = true
	# Pools × 8 symmetries: no repeats within the first 400 levels.
	_check(seen.size() == 400, "levels 1..400 all look different (%d distinct)" % seen.size())
	_check(worst < 50000, "a level loads in < 50 ms (worst %d us)" % worst)
	print("Levels 1..400 checked in %d ms" % (Time.get_ticks_msec() - t_all))


func _test_board() -> void:
	var p := SeanceLevels.puzzle_for(1)
	var b := SeanceBoard.new(p)
	_check(b.cycle(0) == SeanceBoard.MARK and b.cycle(0) == SeanceBoard.GHOST and b.cycle(0) == SeanceBoard.EMPTY,
			"tap cycles X → ghost → empty")
	# Two ghosts in the same row clash.
	b.set_state(0, SeanceBoard.GHOST)
	b.set_state(2, SeanceBoard.GHOST)
	_check(b.conflicts().size() == 2, "same-row ghosts conflict")
	b.clear()
	# Diagonal neighbours clash.
	b.set_state(0, SeanceBoard.GHOST)
	b.set_state(p.n + 1, SeanceBoard.GHOST)
	_check(b.conflicts().has(0), "diagonal ghosts conflict")
	b.clear()
	# Placing the solution solves it.
	for r in p.n:
		b.set_state(r * p.n + p.solution[r], SeanceBoard.GHOST)
	_check(b.is_solved(), "solution solves the board")
	b.clear()
	# Auto-X marks only empty, ruled-out cells; hint reveals a locked correct ghost.
	var g := p.solution[0]
	b.set_state(g, SeanceBoard.GHOST)
	var ruled := b.ruled_out_cells()
	_check(not ruled.has(g) and ruled.has((g + 1) % p.n), "auto-X rules out the ghost's row")
	var idx := b.reveal_one()
	_check(idx >= 0 and b.locked.has(idx) and b.is_correct(idx), "hint places a correct locked ghost")
	b.cycle(idx)
	_check(b.cells[idx] == SeanceBoard.GHOST, "hinted ghost can't be removed")


## Haunted levels: the Mothkin hole is never a ghost's cell (so the puzzle keeps
## its one solution), sits in the biggest room, is the same every time, and
## can't be filled.
func _test_holes() -> void:
	for level in range(10, 401, 10):
		var p := SeanceLevels.puzzle_for(level)
		var hole := SeanceHoles.pick(p, level)
		var tag := "haunted level %d" % level
		_check(hole >= 0 and hole < p.n * p.n, tag + ": hole on the board")
		_check(not p.is_solution_cell(hole / p.n, hole % p.n), tag + ": hole is not a ghost's cell")
		_check(hole == SeanceHoles.pick(p, level), tag + ": same hole every time")
		var sizes := {}
		for reg in p.regions:
			sizes[reg] = sizes.get(reg, 0) + 1
		_check(sizes[p.regions[hole]] == sizes.values().max(), tag + ": hole in the biggest room")
	var b := SeanceBoard.new(SeanceLevels.puzzle_for(10))
	var hole := SeanceHoles.pick(b.puzzle, 10)
	b.holes[hole] = true
	_check(b.cycle(hole) == SeanceBoard.EMPTY, "tapping the hole does nothing")
	b.set_state(hole, SeanceBoard.MARK)
	_check(b.cells[hole] == SeanceBoard.EMPTY, "nothing can be put on the hole")
	b.set_state(b.puzzle.solution[0], SeanceBoard.GHOST)
	_check(not b.ruled_out_cells().has(hole), "Auto-X leaves the hole alone")
	for r in b.n:
		b.set_state(r * b.n + b.puzzle.solution[r], SeanceBoard.GHOST)
	_check(b.is_solved(), "a puzzle with a hole still solves")

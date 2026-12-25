extends SceneTree
## Headless checks for Cursed Vines: masks, rules, generator.
## Run: godot --path game --headless -s res://tests/test_cursed_vines.gd

const LEVELS_TO_CHECK := 80
## Levels per mask: one per grid size (8, 10, 12, 14, 16) plus a late one.
const MASK_LEVELS := [3, 12, 33, 77, 140, 333]
const HIGH_LEVELS := [101, 150, 200, 250, 300, 400]
## md5 of str(vines) per level, one per line, default (ORDER) masks. If these
## fail, the generator changed players' levels: only update them on purpose.
const GOLDEN_1_100 := "d764e35c3e55cd8cf3fe4f8906e343ce"
const GOLDEN_101_130 := "c2a2bb70b47f48cd217a13e82e8e96b4"

var _failures := 0


func _init() -> void:
	_test_masks()
	_test_rules()
	_test_stuck_matches_reference()
	_test_generator()
	_test_every_mask_solvable()
	_test_high_levels()
	_test_golden_levels()
	_test_task_matcher()
	_test_knots()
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
		_check(VineMasks.MASKS.has(name), "ORDER mask %s exists" % name)
	for name in VineMasks.MASKS:
		var rows: Array = VineMasks.MASKS[name]
		_check(rows.size() == VineMasks.SIZE, "%s has 16 rows" % name)
		for r in rows:
			_check(r.length() == VineMasks.SIZE, "%s rows are 16 wide" % name)
		_check(VineMasks.cells(name, 8).size() >= 12, "%s still has cells at 8×8" % name)
		_check(VineMasks.display_name(name) != "", "%s has a display name" % name)
	for kw in VineMasks.KEYWORDS:
		_check(VineMasks.MASKS.has(kw[1]), "keyword '%s' points at a real mask" % kw[0])
	print("%d masks" % VineMasks.MASKS.size())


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


## The one-pass stuck check must give exactly the old greedy-removal answer
## (the generator flips a vine picked from that list, so any difference
## would change levels).
func _test_stuck_matches_reference() -> void:
	var compared := 0
	for level in [4, 15, 30, 60, 120]:
		var n := VineGenerator.grid_size(level)
		var cells := VineMasks.cells(VineMasks.name_for(level), n)
		for attempt in 4:
			var rng := RandomNumberGenerator.new()
			rng.seed = 99000 + level * 10 + attempt
			var b := VineGenerator._fill(n, cells, VineGenerator.max_vine_length(level), rng)
			for step in 25:
				var stuck := b.stuck_after_greedy()
				_check(stuck == _reference_stuck(b), "stuck list matches reference (level %d)" % level)
				compared += 1
				if stuck.is_empty():
					break
				b.flip(stuck[rng.randi_range(0, stuck.size() - 1)])
	# With some vines already removed, too.
	var g := VineGenerator.generate(50)
	g.remove(g.free_vines()[0])
	_check(g.stuck_after_greedy() == _reference_stuck(g), "stuck check ignores removed vines")
	print("Stuck check matches the reference on %d boards" % compared)


## Every silhouette, at every grid size, makes solvable levels (masks are
## picked per player, so any mask can meet any level).
func _test_every_mask_solvable() -> void:
	var worst := 0
	var worst_tag := ""
	for name in VineMasks.MASKS:
		for level in MASK_LEVELS:
			var t0 := Time.get_ticks_msec()
			var b := VineGenerator.generate(level, name)
			var dt := Time.get_ticks_msec() - t0
			if dt > worst:
				worst = dt
				worst_tag = "%s L%d" % [name, level]
			var tag := "%s level %d" % [name, level]
			_check(b.vines.size() >= 2, tag + " has vines")
			_check(b.stuck_after_greedy().is_empty(), tag + " solvable")
			_check(not b.free_vines().is_empty(), tag + " has a first move")
			for v in b.vines:
				for c in v:
					_check(b.mask.has(c), tag + " vines stay on the silhouette")
	_check(str(VineGenerator.generate(12, "piano").vines) == str(VineGenerator.generate(12, "piano").vines),
			"same level + mask, same vines")
	_check(str(VineGenerator.generate(7, "").vines) == str(VineGenerator.generate(7, VineMasks.name_for(7)).vines),
			"no mask = the ORDER mask")
	print("Every mask × %s solvable; worst %d ms (%s)" % [str(MASK_LEVELS), worst, worst_tag])


func _test_high_levels() -> void:
	_check(VineGenerator.grid_size(100) == 14 and VineGenerator.grid_size(101) == 16
			and VineGenerator.grid_size(100000) == 16, "grid grows to 16 after level 100, then stays")
	var worst := 0
	for level in HIGH_LEVELS:
		var t0 := Time.get_ticks_msec()
		var b := VineGenerator.generate(level)
		worst = maxi(worst, Time.get_ticks_msec() - t0)
		_check(b.n == 16 and b.stuck_after_greedy().is_empty(), "level %d: 16×16 and solvable" % level)
	_check(worst < 2000, "late levels generate in bounded time (worst %d ms)" % worst)
	print("High levels %s: worst %d ms" % [str(HIGH_LEVELS), worst])


func _test_golden_levels() -> void:
	var s := ""
	for level in range(1, 101):
		s += str(VineGenerator.generate(level).vines) + "\n"
	_check(s.md5_text() == GOLDEN_1_100, "levels 1..100 unchanged")
	s = ""
	for level in range(101, 131):
		s += str(VineGenerator.generate(level).vines) + "\n"
	_check(s.md5_text() == GOLDEN_101_130, "levels 101..130 unchanged")


## Haunted levels: the Thistlewick knots are the same every time, prefer long
## vines, and each takes exactly one extra pull; the level still clears.
func _test_knots() -> void:
	for level in range(10, 201, 10):
		var b := VineGenerator.generate(level)
		var knots := VineKnots.pick(b, level)
		var tag := "haunted level %d" % level
		_check(knots == VineKnots.pick(b, level), tag + ": same knots every time")
		_check(knots.size() == mini(b.vines.size(), VineKnots.count_for(b.vines.size())), tag + ": knot count")
		var long := 0
		for v in b.vines:
			if v.size() >= 3:
				long += 1
		for i: int in knots:
			_check(i >= 0 and i < b.vines.size(), tag + ": knot on a real vine")
			_check(b.vines[i].size() >= 3 or long < knots.size(), tag + ": knots go on long vines first")
		b.knots = knots.duplicate()
		var pulls := 0
		while not b.is_cleared():
			var free := b.free_vines()
			if free.is_empty():
				break
			pulls += 1
			if not b.loosen(free[0]):
				b.remove(free[0])
		_check(b.is_cleared(), tag + ": clears")
		_check(pulls == b.vines.size() + knots.size(), tag + ": one extra pull per knot")


func _test_task_matcher() -> void:
	var cases := [
		["foyer_chandelier", "Hang a chandelier", "chandelier"],
		["foyer_clock", "Restore the grandfather clock", "clock"],
		["foyer_door", "Fix the front door", "door"],
		["foyer_plant", "Place a plant", "plant"],
		["foyer_sweep", "Sweep the floor", ""],
		["foyer_fireplace", "Light the fireplace", "fireplace"],
		["kitchen_bread", "Bake fresh bread", "cake"],
		["kitchen_pots", "Polish the pots", "teapot"],
		["kitchen_herbs", "Hang dried herbs", "plant"],
		["library_candles", "Light the candelabra", "candelabra"],
		["library_lamp", "Light the reading lamp", "lamp"],
		["library_chart", "Hang the star chart", "star"],
		["library_books", "Pick up fallen books", "book"],
		["library_armchair", "Reupholster the armchair", "chair"],
		["music_piano", "Tune the grand piano", "piano"],
		["music_harp", "Restring the harp", "harp"],
		["music_violins", "Hang the violins", "violin"],
		["music_gramophone", "Wind up the gramophone", "gramophone"],
		["nursery_rocking_horse", "Fix the rocking horse", "rocking_horse"],
		["nursery_teddy", "Mend the teddy bear", "teddy"],
		["nursery_blocks", "Stack the toy blocks", "blocks"],
		["nursery_cradle", "Rock the old cradle", "cradle"],
		["garden_fountain", "Restart the fountain", "fountain"],
		["garden_flowerbeds", "Plant the flower beds", "flower"],
		["garden_tree", "Prune the old oak", "tree"],
		["garden_watering_can", "Find the watering can", "watering_can"],
		["attic_trunk", "Open the old trunk", "chest"],
		["attic_telescope", "Polish the telescope", "telescope"],
		["attic_mirror", "Uncover the mirror", "mirror"],
		["ballroom_chandelier", "Light the great chandelier", "chandelier"],
		["ballroom_masks", "Hang the masquerade masks", "masquerade"],
		["ballroom_cake", "Bake the party cake", "cake"],
		["garden_gate", "Oil the garden gate", "door"],
		["music_room_curtains", "Hang velvet curtains", "window"],
	]
	for c in cases:
		var got := VineMasks.mask_for_task(c[0], c[1])
		_check(got == c[2], "%s / '%s' → '%s' (got '%s')" % [c[0], c[1], c[2], got])
	# The room word in the id doesn't count: a music-room task isn't a music note.
	_check(VineMasks.mask_for_task("music_rug", "Lay the rug") == "", "room name in id is ignored")

	# pick(): matching tasks take turns by level; no match → ORDER cycle.
	var tasks := [
		{"id": "foyer_sweep", "name": "Sweep the floor"},
		{"id": "foyer_clock", "name": "Restore the grandfather clock"},
		{"id": "foyer_plant", "name": "Place a plant"},
	]
	var p1 := VineMasks.pick(1, tasks)
	var p2 := VineMasks.pick(2, tasks)
	_check(p1.mask == "clock" and p1.task_id == "foyer_clock" and p1.task_name != "", "pick: first matching task")
	_check(p2.mask == "plant", "pick: next level shows the next upcoming item")
	_check(VineMasks.pick(3, tasks).mask == "clock", "pick: cycles through matching tasks")
	var none := VineMasks.pick(5, [{"id": "foyer_sweep", "name": "Sweep the floor"}])
	_check(none.mask == VineMasks.name_for(5) and none.task_id == "", "pick: no match → ORDER cycle")
	_check(VineMasks.pick(9, []).mask == VineMasks.name_for(9), "pick: mansion done → ORDER cycle")

	# Shipped rooms: report coverage (not every task needs a silhouette).
	var total := 0
	var matched := 0
	var missing := PackedStringArray()
	for room in MansionData.rooms():
		for t in room.tasks:
			total += 1
			if VineMasks.mask_for_task(t.id, t.get("name", "")) != "":
				matched += 1
			else:
				missing.append(t.id)
	_check(matched > 0, "some shipped tasks have silhouettes")
	print("Shipped tasks with a silhouette: %d / %d (none: %s)" % [matched, total, ", ".join(missing)])


## The original greedy-removal check, kept only to test against.
func _reference_stuck(b: VineBoard) -> Array:
	var alive := b.alive.duplicate()
	var owner := {}
	for i in b.vines.size():
		if alive[i]:
			for c in b.vines[i]:
				owner[c] = i
	var progress := true
	while progress:
		progress = false
		for i in b.vines.size():
			if not alive[i]:
				continue
			var path: Array = b.vines[i]
			var d: Vector2i = path[path.size() - 1] - path[path.size() - 2]
			var p: Vector2i = path.back() + d
			var free := true
			while p.x >= 0 and p.y >= 0 and p.x < b.n and p.y < b.n:
				if owner.has(p):
					free = false
					break
				p += d
			if free:
				alive[i] = false
				for c in path:
					if owner.get(c, -1) == i:
						owner.erase(c)
				progress = true
	var stuck := []
	for i in b.vines.size():
		if alive[i]:
			stuck.append(i)
	return stuck

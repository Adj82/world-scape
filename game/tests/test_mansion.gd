extends SceneTree
## Headless checks for mansion data (rooms.json) and progress rules.
## Run: godot --path game --headless -s res://tests/test_mansion.gd

## Star totals per room from docs/GDD.md §5. Update both together.
const EXPECTED_STARS := {"foyer": 18, "kitchen": 24, "library": 30}
const KINDS := ["item", "remove", "wall", "floor"]
const CLUTTER := ["cobwebs", "critters", "books"]

var _failures := 0


func _init() -> void:
	_test_data()
	_test_rules()
	if _failures:
		printerr("Mansion: %d check(s) FAILED" % _failures)
	else:
		print("Mansion: all checks passed")
	quit(1 if _failures else 0)


func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: " + what)


func _test_data() -> void:
	var seen_ids := {}
	_check(not MansionData.intro().is_empty(), "intro dialogue exists")
	for room in MansionData.rooms():
		var rid: String = room.id
		_check(not seen_ids.has(rid), "unique room id " + rid)
		seen_ids[rid] = true
		for key in ["name", "ghost", "tasks", "greeting", "freed", "ghost_pos", "size", "map"]:
			_check(room.has(key), "%s has '%s'" % [rid, key])
		var W: float = room.size[0]
		var D: float = room.size[1]
		var H: float = room.get("wall_height", 4.5)
		var map_key := str(room.map)
		_check(not seen_ids.has(map_key), "%s has its own house-map spot" % rid)
		seen_ids[map_key] = true
		var boxes := []
		if EXPECTED_STARS.has(rid):
			_check(MansionData.room_total_cost(room) == EXPECTED_STARS[rid],
					"%s costs %d ★ (GDD says %d)" % [rid, MansionData.room_total_cost(room), EXPECTED_STARS[rid]])

		var in_room := {}
		var kind_count := {}
		for t in room.tasks:
			_check(not seen_ids.has(t.id), "unique task id " + t.id)
			seen_ids[t.id] = true
			in_room[t.id] = true
			var c := MansionData.cost(t)
			_check(c >= 1 and c <= 3, "%s cost 1-3" % t.id)
			_check(MansionData.style_count(t) in [0, 3], "%s styles is 0 or 3" % t.id)
			var kind: String = t.get("kind", "item")
			_check(kind in KINDS, "%s has a known kind" % t.id)
			kind_count[kind] = kind_count.get(kind, 0) + 1
			if kind == "remove":
				_check(t.get("clutter", "") in CLUTTER, "%s has a known clutter type" % t.id)
			var needs_box: bool = kind == "item" or (kind == "remove" and t.get("clutter", "") != "cobwebs")
			if needs_box:
				_check(t.has("at") and t.has("size") and t.at.size() == 3 and t.size.size() == 3,
						"%s has at [x,y,z] and size [w,d,h]" % t.id)
			if t.has("at"):
				var at := Vector3(t.at[0], t.at[1], t.at[2])
				var sz := Vector3(t.size[0], t.size[1], t.size[2])
				_check(at.x >= 0 and at.y >= 0 and at.z >= 0 and at.x + sz.x <= W and at.y + sz.y <= D
						and at.z + sz.z <= H, "%s fits inside the room" % t.id)
				if kind == "item" and sz.z > 0.1:
					boxes.append([t.id, at, sz])
		_check(kind_count.get("wall", 0) <= 1 and kind_count.get("floor", 0) <= 1,
				"%s has at most one wall and one floor task" % rid)
		# Solid furniture must not intersect (touching is fine), or depth sorting breaks.
		for i in boxes.size():
			for j in range(i + 1, boxes.size()):
				var a: Array = boxes[i]
				var b: Array = boxes[j]
				_check(Iso.behind(a[1], a[2], b[1], b[2]) != null, "%s and %s don't overlap" % [a[0], b[0]])

		# Requirements must be tasks in the same room, and the room must be completable.
		for t in room.tasks:
			for req in t.requires:
				_check(in_room.has(req), "%s requires %s from the same room" % [t.id, req])
		var done := {}
		var progressed := true
		while progressed:
			progressed = false
			for t in room.tasks:
				if MansionData.is_task_available(t, done):
					done[t.id] = true
					progressed = true
		_check(MansionData.is_room_complete(room, done), "%s can be completed (no requirement cycles)" % rid)


func _test_rules() -> void:
	var rooms := MansionData.rooms()
	var done := {}
	_check(MansionData.is_room_unlocked(0, done), "first room starts unlocked")
	_check(not MansionData.is_room_unlocked(1, done), "second room starts locked")
	_check(MansionData.current_room_index(done) == 0, "start in the first room")

	var sweep := MansionData.task("foyer_sweep")
	_check(not MansionData.is_task_available(sweep, done), "sweep needs cobwebs first")
	_check(MansionData.missing_requirements(sweep, done) == ["Clear the cobwebs"], "missing requirement names")
	done["foyer_cobwebs"] = true
	_check(MansionData.is_task_available(sweep, done), "sweep available after cobwebs")
	_check(not MansionData.is_task_available(MansionData.task("foyer_cobwebs"), done), "done task not available")
	_check(is_equal_approx(MansionData.room_progress(rooms[0], done), 1.0 / 18.0), "progress counts stars")

	for t in rooms[0].tasks:
		done[t.id] = true
	_check(MansionData.is_room_complete(rooms[0], done), "foyer complete")
	_check(MansionData.is_room_unlocked(1, done), "kitchen unlocks after foyer")
	_check(MansionData.current_room_index(done) == 1, "current room moves to kitchen")

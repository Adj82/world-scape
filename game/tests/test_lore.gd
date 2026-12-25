extends SceneTree
## Headless checks for the lore pack (mansion/data/lore.json, docs/LORE.md):
## every found page belongs to a real repair in its own room, one keepsake per
## freed ghost, Wisp's pools exist, and the ownership rules the journal uses.
## Run: godot --path game --headless -s res://tests/test_lore.gd

const MAX_PAGE_CHARS := 700   # longer pages overflow the PagePopup's paper

var _failures := 0


func _init() -> void:
	_test_pages()
	_test_mementos()
	_test_wisp()
	_test_ownership()
	if _failures:
		printerr("Lore: %d check(s) FAILED" % _failures)
	else:
		print("Lore: all checks passed")
	quit(1 if _failures else 0)


func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: " + what)


func _room_of_task() -> Dictionary:
	var out := {}
	for room in MansionData.rooms():
		for t in room.tasks:
			out[t.id] = room.id
	return out


func _test_pages() -> void:
	var owner := _room_of_task()
	var seen_ids := {}
	var seen_tasks := {}
	var per_room := {}
	for p in MansionData.pages():
		var id := str(p.get("id", ""))
		_check(id != "" and not seen_ids.has(id), "page ids are set and unique: " + id)
		seen_ids[id] = true
		for k in ["title", "text", "kind", "room"]:
			_check(str(p.get(k, "")) != "", "%s has a %s" % [id, k])
		_check(MansionData.PAGE_KINDS.has(str(p.get("kind", ""))), "%s: its kind has a heading (PAGE_KINDS)" % id)
		_check(str(p.text).length() <= MAX_PAGE_CHARS, "%s fits on the page (%d chars)" % [id, str(p.text).length()])
		per_room[p.room] = per_room.get(p.room, 0) + 1
		if str(p.get("trigger", "")) == "intro":
			continue
		var task := str(p.get("task", ""))
		_check(owner.has(task), "%s: its task %s exists" % [id, task])
		_check(owner.get(task, "") == p.room, "%s: its task is in its own room" % id)
		_check(not seen_tasks.has(task), "%s: no repair uncovers two pages" % id)
		seen_tasks[task] = true
		_check(MansionData.page_of_task(task).get("id") == id, "%s: page_of_task finds it" % id)
	for room in MansionData.rooms():
		_check(per_room.get(room.id, 0) >= 1, "%s has at least one page to find" % room.id)
	_check(MansionData.page_of_task("no_such_task").is_empty(), "a repair without a page has none")


func _test_mementos() -> void:
	var ghost_of := {}
	for room in MansionData.rooms():
		ghost_of[room.id] = str(room.ghost)
	var ghosts := {}
	for m in MansionData.mementos():
		var room := str(m.get("room", ""))
		_check(ghost_of.has(room), "%s: its room exists" % m.id)
		_check(ghost_of.get(room, "") == str(m.get("ghost", "")), "%s: belongs to that room's ghost" % m.id)
		_check(not ghosts.has(m.ghost), "%s: one keepsake per ghost" % m.id)
		ghosts[m.ghost] = true
		_check(str(m.get("name", "")) != "" and str(m.get("memory", "")) != "", "%s has a name and a memory" % m.id)
		_check(MansionData.memento_of_room(room).get("id") == m.id, "%s: memento_of_room finds it" % m.id)
	for g in MansionData.ghost_names():
		_check(ghosts.has(g), "%s has a keepsake" % g)


func _test_wisp() -> void:
	for pool in ["page_found", "memento"]:
		_check(MansionData.wisp_line(pool, 0) != "", "Wisp has %s lines" % pool)
	_check(MansionData.wisp_line("milestone", 3, "50") != "", "Wisp has a line for the 50% chest")
	for room in MansionData.rooms():
		_check(MansionData.wisp_line("room_complete", 0, str(room.id)) != "", "Wisp has a room_complete line for " + room.id)
	_check(MansionData.wisp_line("no_such_pool", 0) == "", "a missing pool gives no line")


func _test_ownership() -> void:
	var done := {}
	for p in MansionData.pages():
		var intro := str(p.get("trigger", "")) == "intro"
		_check(MansionData.page_owned(p, done) == intro, "%s: only the intro page comes with the house" % p.id)
	for m in MansionData.mementos():
		_check(not MansionData.memento_owned(m, done), "%s: no keepsake before its room is restored" % m.id)
	var foyer: Dictionary = MansionData.rooms()[0]
	for t in foyer.tasks:
		done[t.id] = true
	for p in MansionData.pages():
		if p.room == foyer.id:
			_check(MansionData.page_owned(p, done), "%s is found once the Foyer is restored" % p.id)
	var keep := MansionData.memento_of_room(str(foyer.id))
	_check(MansionData.memento_owned(keep, done), "the Doorkeeper's keepsake is earned with the Foyer")

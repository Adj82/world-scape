extends SceneTree
## Headless checks for mansion data (rooms.json) and progress rules.
## Run: godot --path game --headless -s res://tests/test_mansion.gd

## Star totals per room from docs/GDD.md §5. Update both together.
const EXPECTED_STARS := {
	"foyer": 18, "kitchen": 24, "library": 30, "music_room": 34,
	"nursery": 38, "garden": 42, "attic": 46, "ballroom": 50,
}
## Linear unlock order (the house map is spatial, but rooms open one after another).
const ROOM_ORDER := ["foyer", "kitchen", "library", "music_room", "nursery", "garden", "attic", "ballroom"]
const KINDS := ["item", "remove", "wall", "floor"]
const CLUTTER := ["cobwebs", "critters", "books", "dust_sheets", "toys", "leaves", "vines", "crates", "streamers"]
## Items allowed to hang in mid-air (from the ceiling) instead of resting on something.
const HANGING := ["chandelier", "lamp", "lantern", "mobile"]
const MAX_LINE_CHARS := 240      # longer lines overflow the dialogue box on phones
const MAX_CHEER_CHARS := 40      # Wisp's one-line speech bubble

var _mischief_kinds := {}
var _failures := 0
var _own_art := {}


func _init() -> void:
	_test_data()
	_test_story()
	_test_rules()
	_test_game_complete()
	_test_living_house()
	_test_hob_rewards()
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
	var rooms := MansionData.rooms()
	for room in rooms:   # props drawn with their own art, which other props (in any room) may reuse
		for pr in MansionData.props(room):
			if not pr.has("art"):
				_own_art[pr.get("id", "")] = pr
	_check(rooms.size() == ROOM_ORDER.size(), "%d rooms (expected %d)" % [rooms.size(), ROOM_ORDER.size()])
	for i in mini(rooms.size(), ROOM_ORDER.size()):
		_check(rooms[i].id == ROOM_ORDER[i], "room %d is %s" % [i, ROOM_ORDER[i]])
	for room in rooms:
		var rid: String = room.id
		_check(not seen_ids.has(rid), "unique room id " + rid)
		seen_ids[rid] = true
		_check(EXPECTED_STARS.has(rid), "%s has a star total in EXPECTED_STARS / GDD §5" % rid)
		for key in ["name", "ghost", "tasks", "greeting", "freed", "ghost_pos", "size", "map"]:
			_check(room.has(key), "%s has '%s'" % [rid, key])
		var W: float = room.size[0]
		var D: float = room.size[1]
		var H: float = room.get("wall_height", 4.5)
		var outdoor: bool = room.get("outdoor", false)
		for flag in ["outdoor", "beams"]:
			if room.has(flag):
				_check(typeof(room[flag]) == TYPE_BOOL, "%s '%s' is true/false" % [rid, flag])
		_check(room.map.size() == 2 and room.map[0] >= 0 and room.map[1] >= 0, "%s map is [col, row]" % rid)
		var map_key := str(room.map)
		_check(not seen_ids.has(map_key), "%s has its own house-map spot" % rid)
		seen_ids[map_key] = true
		var gp: Array = room.ghost_pos
		_check(gp[0] >= 0 and gp[0] <= W and gp[1] >= 0 and gp[1] <= D and gp[2] < H, "%s ghost is inside the room" % rid)
		var boxes := []
		if EXPECTED_STARS.has(rid):
			_check(MansionData.room_total_cost(room) == EXPECTED_STARS[rid],
					"%s costs %d ★ (GDD says %d)" % [rid, MansionData.room_total_cost(room), EXPECTED_STARS[rid]])
		_check(room.tasks.size() >= 10 and room.tasks.size() <= 17, "%s has 10-17 tasks" % rid)

		var in_room := {}
		var kind_count := {}
		var decor_slots := 0
		for t in room.tasks:
			_check(not seen_ids.has(t.id), "unique task id " + t.id)
			seen_ids[t.id] = true
			in_room[t.id] = true
			_check(t.id.begins_with(rid.split("_")[0] + "_"), "%s is prefixed with its room" % t.id)
			var c := MansionData.cost(t)
			_check(c >= 1 and c <= 3, "%s cost 1-3" % t.id)
			_check(MansionData.style_count(t) in [0, 3], "%s styles is 0 or 3" % t.id)
			if MansionData.style_count(t) > 0:
				decor_slots += 1
			var kind: String = t.get("kind", "item")
			_check(kind in KINDS, "%s has a known kind" % t.id)
			if t.has("tint"):
				_check(kind == "item" and MansionData.style_count(t) == 0 and Color.html_is_valid(str(t.tint)),
						"%s tint is a #rrggbb colour on an item without styles" % t.id)
			kind_count[kind] = kind_count.get(kind, 0) + 1
			if kind == "remove":
				_check(t.get("clutter", "") in CLUTTER, "%s has a known clutter type" % t.id)
				_check(not (outdoor and t.get("clutter", "") == "cobwebs"), "%s: no cobwebs outdoors" % t.id)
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
		_check(decor_slots >= 3 and decor_slots <= 5, "%s has 3-5 decor slots (%d)" % [rid, decor_slots])
		_check(kind_count.get("wall", 0) <= 1 and kind_count.get("floor", 0) <= 1,
				"%s has at most one wall and one floor task" % rid)
		_check_props(room, in_room, seen_ids, boxes)
		# Solid furniture must not intersect (touching is fine), or depth sorting breaks.
		for i in boxes.size():
			for j in range(i + 1, boxes.size()):
				var a: Array = boxes[i]
				var b: Array = boxes[j]
				_check(Iso.behind(a[1], a[2], b[1], b[2]) != null, "%s and %s don't overlap" % [a[0], b[0]])
		# Nothing floats: raised items touch a wall, rest on another item, or hang from the ceiling.
		for a in boxes:
			var at: Vector3 = a[1]
			if at.z <= 0.0 or at.x <= 0.0 or at.y <= 0.0:
				continue
			var hangs := HANGING.any(func(word: String): return (a[0] as String).contains(word))
			var rests := boxes.any(func(b: Array):
				var bat: Vector3 = b[1]
				var bsz: Vector3 = b[2]
				return is_equal_approx(bat.z + bsz.z, at.z) and at.x >= bat.x - 0.001 and at.y >= bat.y - 0.001 \
						and at.x < bat.x + bsz.x and at.y < bat.y + bsz.y)
			_check(hangs or rests, "%s is supported (wall, item below, or hanging)" % a[0])
		_check_mischief(room, boxes)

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


## The room's Mischiefs and the Hobs hidden in it once restored (docs/MISCHIEFS.md):
## each room has its own creature, and every Hob spot fits, rests on the floor or
## on top of an item, and sits inside nothing solid (or depth sorting breaks).
func _check_mischief(room: Dictionary, boxes: Array) -> void:
	var rid: String = room.id
	var m := MansionData.mischief(room)
	_check(not m.is_empty(), "%s has its Mischiefs" % rid)
	if m.is_empty():
		return
	var kind := str(m.get("kind", ""))
	_check(MischiefArt.KINDS.has(kind), "%s Mischief kind '%s' has a drawing" % [rid, kind])
	_check(not _mischief_kinds.has(kind), "%s has a Mischief of its own (%s)" % [rid, kind])
	_mischief_kinds[kind] = true
	for key in ["name", "hob", "wisp"]:
		_check(str(m.get(key, "")) != "", "%s mischief has '%s'" % [rid, key])
	var sfx := str(MischiefArt.info(kind).get("sfx", ""))
	_check(FileAccess.file_exists("res://assets/audio/sfx/%s.wav" % sfx), "%s's tap sound '%s' exists" % [kind, sfx])
	var W: float = room.size[0]
	var D: float = room.size[1]
	var H: float = room.get("wall_height", 4.5)
	for spot in MansionData.peek_spots(room):
		_check(spot.x > 0 and spot.y > 0 and spot.x < W - 1 and spot.y < D - 1, "%s peek spot %s is on the open floor" % [rid, spot])
	var spots: Array = m.get("hobs", [])
	_check(spots.size() == Economy.HOBS_PER_ROOM, "%s hides %d Hobs" % [rid, Economy.HOBS_PER_ROOM])
	var sz := Vector3(MansionData.HOB_FOOT, MansionData.HOB_FOOT, MansionData.hob_height(kind))
	for i in spots.size():
		var name := "%s Hob %d" % [rid, i]
		_check(spots[i] is Array and spots[i].size() == 3, "%s is [x,y,z]" % name)
		var at := Vector3(spots[i][0], spots[i][1], spots[i][2])
		_check(at.x >= 0 and at.y >= 0 and at.z >= 0 and at.x + sz.x <= W and at.y + sz.y <= D and at.z + sz.z <= H,
				"%s fits inside the room" % name)
		for b in boxes:
			_check(Iso.behind(at, sz, b[1], b[2]) != null, "%s isn't inside %s" % [name, b[0]])
		var rests := at.z == 0.0 or boxes.any(func(b: Array):
			var bat: Vector3 = b[1]
			var bsz: Vector3 = b[2]
			return is_equal_approx(bat.z + bsz.z, at.z) and at.x >= bat.x - 0.001 and at.y >= bat.y - 0.001 \
					and at.x + sz.x <= bat.x + bsz.x + 0.001 and at.y + sz.y <= bat.y + bsz.y + 0.001)
		_check(rests, "%s stands on the floor or on top of an item" % name)


## Coins for Hobs: once each, a bonus for a room's last one, never stars.
func _test_hob_rewards() -> void:
	var found := {}
	_check(MansionData.hob_reward(found, "foyer", 0) == Economy.HOB_COINS, "a Hob pays HOB_COINS")
	found[MansionData.hob_key("foyer", 0)] = true
	_check(MansionData.hob_reward(found, "foyer", 0) == 0, "a Hob pays only once")
	found[MansionData.hob_key("foyer", 1)] = true
	_check(MansionData.hob_reward(found, "foyer", 2) == Economy.HOB_COINS + Economy.HOB_ROOM_BONUS, "a room's last Hob adds the room bonus")
	_check(MansionData.hob_reward(found, "kitchen", 0) == Economy.HOB_COINS, "rooms count their Hobs separately")
	_check(MansionData.hobs_found_in(found, "foyer") == 2, "hobs_found_in counts a room's Hobs")
	var total := MansionData.rooms().size() * (Economy.HOBS_PER_ROOM * Economy.HOB_COINS + Economy.HOB_ROOM_BONUS)
	_check(total == 640, "all Hobs pay 640 coins over the game (docs/MISCHIEFS.md: 240 + 400), got %d" % total)
	_check(_mischief_kinds.size() == MischiefArt.KINDS.size(), "every Mischief drawing is used by a room")


## Decor props (free extras that arrive with a task). Solid ones join `boxes`,
## so the overlap and support checks above cover them too.
func _check_props(room: Dictionary, in_room: Dictionary, seen_ids: Dictionary, boxes: Array) -> void:
	var rid: String = room.id
	var W: float = room.size[0]
	var D: float = room.size[1]
	var H: float = room.get("wall_height", 4.5)
	var per_task := {}
	for pr in MansionData.props(room):
		var pid: String = pr.get("id", "")
		_check(pid != "" and not seen_ids.has(pid), "unique prop id " + pid)
		seen_ids[pid] = true
		_check(pid.begins_with(rid.split("_")[0] + "_"), "%s is prefixed with its room" % pid)
		_check(not (pid.get_slice("_", pid.get_slice_count("_") - 1)).is_valid_int(),
				"%s doesn't end in _<number> (that's how style art is named)" % pid)
		var task_id: String = pr.get("task", "")
		_check(in_room.has(task_id), "%s comes with a task of its own room" % pid)
		per_task[task_id] = per_task.get(task_id, 0) + 1
		_check(pr.has("name") and pr.has("at") and pr.has("size") and pr.at.size() == 3 and pr.size.size() == 3,
				"%s has name, at [x,y,z] and size [w,d,h]" % pid)
		if not (pr.has("at") and pr.has("size")):
			continue
		var at := Vector3(pr.at[0], pr.at[1], pr.at[2])
		var sz := Vector3(pr.size[0], pr.size[1], pr.size[2])
		_check(at.x >= 0 and at.y >= 0 and at.z >= 0 and at.x + sz.x <= W and at.y + sz.y <= D and at.z + sz.z <= H,
				"%s fits inside the room" % pid)
		if pr.has("tint"):
			_check(Color.html_is_valid(str(pr.tint)), "%s tint is a #rrggbb colour" % pid)
		if pr.get("styled", false):
			_check(MansionData.style_count(MansionData.task(task_id)) == 3, "%s is styled, so its task has 3 styles" % pid)
		if sz.z > 0.1:
			boxes.append([pid, at, sz])
	for task_id in per_task:
		_check(per_task[task_id] <= 4, "%s brings at most 4 props (%d)" % [task_id, per_task[task_id]])
	# Reused art: an item's art or another prop's own art (any room), with the same
	# proportions (and the mirror image's when "mirror" is set).
	for pr in MansionData.props(room):
		if not pr.has("art") or not pr.has("size"):
			continue
		var src: Dictionary = _own_art.get(pr.art, {})
		if src.is_empty():
			var t := MansionData.task(pr.art)
			_check(t.get("kind", "") == "item", "%s reuses the art of an item or a prop (%s)" % [pr.id, pr.art])
			_check(pr.get("styled", false) == (MansionData.style_count(t) > 0), "%s is styled exactly when %s has styles" % [pr.id, pr.art])
			# Same file name RoomView uses for the item itself: <id>_<style+1>.png.
			_check(MansionData.prop_art(pr, 0) == "%s_1.png" % pr.art, "%s finds %s's picture (%s)" % [pr.id, pr.art, MansionData.prop_art(pr, 0)])
			src = t
		else:
			_check(not pr.get("styled", false), "%s can't be styled: %s has a single look" % [pr.id, pr.art])
		if src.has("size"):
			var a := Vector3(src.size[0], src.size[1], src.size[2])
			var b := Vector3(pr.size[0], pr.size[1], pr.size[2])
			if pr.get("mirror", false):
				b = Vector3(b.y, b.x, b.z)
			var hull := func(s: Vector3) -> float: return (s.x + s.y) * 64.0 / ((s.x + s.y) * 32.0 + s.z * 78.38)
			_check(absf(hull.call(a) / hull.call(b) - 1.0) < 0.12 and absf(a.x / (a.x + a.y) - b.x / (b.x + b.y)) < 0.15,
					"%s has the proportions of the art it reuses (%s)" % [pr.id, pr.art])


func _check_lines(lines: Array, what: String) -> void:
	_check(not lines.is_empty(), what + " has lines")
	for line in lines:
		var speaker: String = line.get("speaker", "")
		var text: String = line.get("text", "")
		_check(speaker != "" and text != "", "%s: every line has a speaker and text" % what)
		_check(text.length() <= MAX_LINE_CHARS, "%s: line fits the dialogue box (%d chars): %s" % [what, text.length(), text.left(40)])


func _test_story() -> void:
	_check_lines(MansionData.intro(), "intro")
	_check_lines(MansionData.finale(), "finale")
	for step in ["play", "spend", "done"]:   # the first-session guide (mansion_view _guide)
		_check_lines(MansionData.guide(step), "guide " + step)
	var ghosts := MansionData.ghost_names()
	for room in MansionData.rooms():
		_check_lines(room.greeting, room.id + " greeting")
		_check_lines(room.freed, room.id + " freed")
	# Every ghost says goodbye in the finale.
	var finale_speakers := MansionData.finale().map(func(l): return l.speaker)
	for g in ghosts:
		_check(finale_speakers.has(g), "%s says goodbye in the finale" % g)
	var ending := MansionData.ending()
	for key in ["title", "text", "note", "button"]:
		_check(str(ending.get(key, "")) != "", "ending has '%s'" % key)
	var cheers: Array = MansionData.data().get("wisp_cheers", [])
	_check(cheers.size() >= 10, "Wisp has at least 10 cheers")
	for c in cheers:
		_check((c as String).length() <= MAX_CHEER_CHARS, "cheer fits the bubble: " + c)
	# The placeholder "coming soon" line must be gone now that the story continues.
	for room in MansionData.rooms():
		for line in room.freed:
			_check(not (line.text as String).contains("coming soon"), "%s freed has no 'coming soon' placeholder" % room.id)


func _test_rules() -> void:
	var rooms := MansionData.rooms()
	var done := {}
	_check(MansionData.is_room_unlocked(0, done), "first room starts unlocked")
	_check(not MansionData.is_room_unlocked(1, done), "second room starts locked")
	_check(MansionData.current_room_index(done) == 0, "start in the first room")

	# The play flow's "what can I buy now" (the hub's glowing Tasks, the result popup).
	_check(MansionData.affordable_now(done, 0).is_empty(), "nothing affordable with no stars")
	var mixed := [{"id": "a", "cost": 2}, {"id": "b", "cost": 1}, {"id": "c", "cost": 3}, {"id": "d", "cost": 1}]
	_check(MansionData.affordable_first(mixed, 1).map(func(t): return t.id) == ["b", "d", "a", "c"], "affordable repairs are listed first, order kept")
	var first: Array = MansionData.affordable_now(done, 1).map(func(t): return t.id)
	_check(first == ["foyer_cobwebs"], "the first star buys the cobwebs (the guide's spend line names them)")

	var sweep := MansionData.task("foyer_sweep")
	_check(not MansionData.is_task_available(sweep, done), "sweep needs cobwebs first")
	_check(MansionData.missing_requirements(sweep, done) == ["Clear the cobwebs"], "missing requirement names")
	done["foyer_cobwebs"] = true
	_check(MansionData.is_task_available(sweep, done), "sweep available after cobwebs")
	_check(not MansionData.is_task_available(MansionData.task("foyer_cobwebs"), done), "done task not available")
	_check(is_equal_approx(MansionData.room_progress(rooms[0], done), 1.0 / 18.0), "progress counts stars")

	# Room chests (Economy.CHEST_COINS): due once the room passes each mark, once each.
	_check(MansionData.chest_due(rooms[0], done, {}) == 0, "no chest after one repair")
	var half := {}
	for t in rooms[0].tasks:
		if MansionData.room_progress(rooms[0], half) >= 0.5:
			break
		half[t.id] = true
	_check(MansionData.chest_due(rooms[0], half, {}) == 50, "the 50% chest is due at half way")
	_check(MansionData.chest_due(rooms[0], half, {MansionData.chest_key("foyer", 50): true}) == 0, "an opened chest isn't due again")

	for t in rooms[0].tasks:
		done[t.id] = true
	_check(MansionData.is_room_complete(rooms[0], done), "foyer complete")
	_check(MansionData.chest_due(rooms[0], done, {}) == 50, "a skipped 50% chest still opens first")
	_check(MansionData.chest_due(rooms[0], done, {MansionData.chest_key("foyer", 50): true}) == 100, "then the 100% chest")
	_check(MansionData.is_room_unlocked(1, done), "kitchen unlocks after foyer")
	_check(MansionData.current_room_index(done) == 1, "current room moves to kitchen")
	_check(MansionData.affordable_now(done, 99).all(func(t): return str(t.id).begins_with("kitchen")), "affordable tasks come from the current room")

	# Unlocks stay linear all the way through.
	for i in range(1, rooms.size()):
		_check(MansionData.is_room_unlocked(i, done), "%s unlocked once the room before is done" % rooms[i].id)
		_check(i + 1 >= rooms.size() or not MansionData.is_room_unlocked(i + 1, done),
				"%s still locked" % (rooms[i + 1].id if i + 1 < rooms.size() else ""))
		_check(MansionData.current_room_index(done) == i, "current room is %s" % rooms[i].id)
		for t in rooms[i].tasks:
			done[t.id] = true


func _test_game_complete() -> void:
	var rooms := MansionData.rooms()
	var done := {}
	_check(not MansionData.is_game_complete(done), "new game is not complete")
	_check(MansionData.rooms_restored(done) == 0, "no rooms restored at start")
	for room in rooms:
		for t in room.tasks:
			done[t.id] = true
	_check(MansionData.is_game_complete(done), "everything done = game complete")
	_check(MansionData.rooms_restored(done) == rooms.size(), "all rooms restored")
	_check(MansionData.current_room_index(done) == rooms.size() - 1, "after the finale the current room is the last one")
	var last: Dictionary = rooms[rooms.size() - 1]
	done.erase(last.tasks[0].id)
	_check(not MansionData.is_game_complete(done), "one task left = not complete")
	_check(MansionData.current_room_index(done) == rooms.size() - 1, "last room is current while unfinished")
	_check(MansionData.ghost_names().size() == 7, "7 distinct ghosts (the Lady appears twice)")


## The living house: tap reactions, the rising restore notes, the stopped clock.
func _test_living_house() -> void:
	# Every restored item and prop answers a tap with a sound that exists.
	for snd in DecorReactions.SOUNDS:
		_check(ResourceLoader.exists("res://assets/audio/sfx/%s.wav" % snd) or ResourceLoader.exists("res://assets/audio/sfx/%s.ogg" % snd),
				"reaction sound '%s' exists" % snd)
	for room in MansionData.rooms():
		var things: Array = room.tasks.filter(func(t): return t.get("kind", "item") == "item")
		things.append_array(MansionData.props(room))
		for t in things:
			var r := DecorReactions.for_id(t.id, str(t.get("art", "")))
			_check(DecorReactions.SOUNDS.has(r.sfx), "%s reacts with a known sound (%s)" % [t.id, r.sfx])
			_check(["wobble", "rock", "swing"].has(r.motion), "%s has a known motion (%s)" % [t.id, r.motion])
	# Keyword matching: whole words and plurals, the first matching rule wins.
	var expect := {"foyer_clock": "tick", "foyer_doormat": "knock", "garden_flower_beds": "rustle", "nursery_bed": "creak",
			"music_rug": "knock", "music_bench": "creak", "music_harp_stool": "creak", "music_piano": "note",
			"attic_music_box": "note", "library_shelves2": "page", "garden_lamppost": "tinkle", "nursery_tea_table": "creak",
			"nursery_tea_set": "pour", "library_teacup": "tinkle", "kitchen_chair_b": "creak", "foyer_armchair": "creak"}
	for id in expect:
		_check(DecorReactions.for_id(id).sfx == expect[id], "%s sounds like '%s' (got '%s')" % [id, expect[id], DecorReactions.for_id(id).sfx])
	_check(DecorReactions.for_id("nursery_rocking_horse").motion == "rock", "the rocking horse rocks")
	_check(DecorReactions.for_id("music_cello").notes, "instruments play a phrase")
	_check(DecorReactions.for_id("music_sconce_left", "music_sconces").glow, "lights glow")

	# Restore notes climb (never fall) through a room and end two octaves up.
	for room in MansionData.rooms():
		var done := {}
		var last := 0.0
		for t in room.tasks:
			done[t.id] = true
			var p := DecorReactions.restore_pitch(room, done)
			_check(p >= last and p >= 1.0, "%s: restore notes never fall (%s)" % [room.id, t.id])
			last = p
		_check(is_equal_approx(last, 4.0), "%s: the last task plays the top C (%.2f)" % [room.id, last])
	for k in 20:
		for p in DecorReactions.phrase(k):
			_check(p >= 1.0 and p <= 2.0, "instrument phrases stay in the lower octave (%.2f)" % p)

	# The stopped clock.
	var mid := MansionData.midnight()
	var clock := MansionData.task(str(mid.get("clock", "")))
	_check(not clock.is_empty() and clock.get("kind", "item") == "item", "midnight.clock is an item task (%s)" % mid.get("clock", ""))
	for key in ["stopped", "ticking"]:
		var line := str(mid.get(key, ""))
		_check(line != "" and line.length() <= MAX_CHEER_CHARS, "midnight.%s fits Wisp's bubble" % key)
	_check_lines(mid.get("lines", []), "midnight")
	var speakers := MansionData.ghost_names() + ["Wisp"]
	for line in mid.get("lines", []):
		_check(speakers.has(line.speaker), "midnight speaker '%s' is in the cast" % line.speaker)

	# Finale solos: every ghost owns a layer of the hub music (room i -> layer i+1).
	var owned := []
	for g in MansionData.ghost_names():
		var layers := MansionData.music_layers_of(g)
		_check(not layers.is_empty(), "%s has an instrument in the house music" % g)
		owned += layers
	owned.sort()
	var all_layers := []
	for i in MansionData.rooms().size():
		all_layers.append(i + 1)
	_check(owned == all_layers, "each room's layer belongs to exactly one ghost")
	_check(MansionData.music_layers_of("The Lady of the House") == [7, 8], "the Lady plays both her rooms' instruments")
	_check(MansionData.music_layers_of("Wisp").is_empty(), "Wisp's farewell leaves the music box alone")

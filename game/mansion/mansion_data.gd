class_name MansionData
extends RefCounted
## Read-only access to mansion/data/rooms.json plus the progress rules
## (prerequisites, room unlocks). Progress is passed in as the
## `done` dictionary (task_id -> true, i.e. GameState.completed_tasks)
## so the rules can be tested without GameState.

const PATH := "res://mansion/data/rooms.json"
const ROOM_SIZE := Vector2(1600, 900)   # room canvas; task pos rects live in it

static var _data: Dictionary = {}


static func data() -> Dictionary:
	if _data.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		assert(typeof(parsed) == TYPE_DICTIONARY, "rooms.json is not valid JSON")
		_data = parsed
	return _data


static func rooms() -> Array:
	return data().rooms


static func intro() -> Array:
	return data().get("intro", [])


static func room_index(room_id: String) -> int:
	var r := rooms()
	for i in r.size():
		if r[i].id == room_id:
			return i
	return -1


static func task(task_id: String) -> Dictionary:
	for room in rooms():
		for t in room.tasks:
			if t.id == task_id:
				return t
	return {}


static func cost(t: Dictionary) -> int:
	return int(t.cost)


static func style_count(t: Dictionary) -> int:
	return int(t.get("styles", 0))


static func room_total_cost(room: Dictionary) -> int:
	var total := 0
	for t in room.tasks:
		total += cost(t)
	return total


# ---------- progress rules ----------

static func is_room_unlocked(index: int, done: Dictionary) -> bool:
	return index == 0 or is_room_complete(rooms()[index - 1], done)


static func is_room_complete(room: Dictionary, done: Dictionary) -> bool:
	for t in room.tasks:
		if not done.has(t.id):
			return false
	return true


## Fraction of the room's stars already spent (0..1), drives the haunted → restored look.
static func room_progress(room: Dictionary, done: Dictionary) -> float:
	var spent := 0
	for t in room.tasks:
		if done.has(t.id):
			spent += cost(t)
	return float(spent) / maxf(1.0, room_total_cost(room))


## Prerequisites met and not done yet (the room must also be unlocked).
static func is_task_available(t: Dictionary, done: Dictionary) -> bool:
	if done.has(t.id):
		return false
	for req in t.requires:
		if not done.has(req):
			return false
	return true


static func missing_requirements(t: Dictionary, done: Dictionary) -> Array:
	var names := []
	for req in t.requires:
		if not done.has(req):
			names.append(task(req).get("name", req))
	return names


## The room the player should be working on: first unlocked, unfinished room.
static func current_room_index(done: Dictionary) -> int:
	var r := rooms()
	for i in r.size():
		if is_room_unlocked(i, done) and not is_room_complete(r[i], done):
			return i
	return r.size() - 1

class_name MansionData
extends RefCounted
## Read-only access to mansion/data/rooms.json plus the progress rules
## (prerequisites, room unlocks). Progress is passed in as the
## `done` dictionary (task_id -> true, i.e. GameState.completed_tasks)
## so the rules can be tested without GameState.

const PATH := "res://mansion/data/rooms.json"
const LORE_PATH := "res://mansion/data/lore.json"

## Found pages' kinds (lore.json) and the heading PagePopup shows for each.
const PAGE_KINDS := {
	"letter": "A letter", "note": "A note", "log": "A logbook", "recipe": "A recipe",
	"card": "A card", "diary": "A diary page", "drawing": "A drawing", "score": "Sheet music",
	"programme": "A programme", "photo": "A photograph", "invitation": "An invitation",
}

static var _data: Dictionary = {}
static var _lore: Dictionary = {}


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


## Farewell lines played after the last room is restored.
static func finale() -> Array:
	return data().get("finale", [])


## The stopped clock (docs/STORY.md): {clock: task id, stopped: Wisp's line
## when it's tapped before the finale, ticking: after it, lines: dialogue
## after it strikes midnight at the start of the finale}.
static func midnight() -> Dictionary:
	return data().get("midnight", {})


## The closing card: {title, text, note, button}.
static func ending() -> Dictionary:
	return data().get("ending", {})


## Every ghost once, in the order the player meets them.
static func ghost_names() -> Array:
	var out := []
	for room in rooms():
		if not out.has(room.ghost):
			out.append(room.ghost)
	return out


## The hub music's layers that belong to a ghost: room i's ghost plays layer
## i + 1 (Audio "mansion" stems). The Lady haunts two rooms, so she has two;
## anyone else (Wisp) has none, which leaves the house's own music box.
static func music_layers_of(speaker: String) -> Array:
	var out := []
	var r := rooms()
	for i in r.size():
		if r[i].ghost == speaker:
			out.append(i + 1)
	return out


const HOB_FOOT := 0.3     # a hidden Hob's footprint in tiles (rooms.json hobs = its back corner)
const HOB_SIZE := 0.85    # Hobs are drawn a little small, to be found ...
const HOB_MIN_H := 0.42   # ... but never under this many tiles tall, or nobody would


## A hidden Hob's height in tiles, for depth sorting and the fit checks.
static func hob_height(kind: String) -> float:
	return maxf(float(MischiefArt.info(kind).h) * HOB_SIZE, HOB_MIN_H)


## How much bigger than its kind's own height a Hob is drawn.
static func hob_scale(kind: String) -> float:
	return hob_height(kind) / float(MischiefArt.info(kind).h)


## The room's Mischiefs (docs/MISCHIEFS.md): {kind, name, hob, wisp, hobs: [[x,y,z] x3]}.
static func mischief(room: Dictionary) -> Dictionary:
	return room.get("mischief", {})


## Floor spots where a haunted room's Mischiefs peek out: open floor in front of
## the back walls, away from the ghost and Wisp.
static func peek_spots(room: Dictionary) -> Array:
	var w := float(room.size[0])
	var d := float(room.size[1])
	return [Vector3(w * 0.3, d * 0.62, 0), Vector3(w * 0.62, d * 0.3, 0), Vector3(w * 0.55, d * 0.72, 0)]


static func hob_key(room_id: String, i: int) -> String:
	return "%s:%d" % [room_id, i]


static func hobs_found_in(found: Dictionary, room_id: String) -> int:
	var n := 0
	for i in Economy.HOBS_PER_ROOM:
		if found.has(hob_key(room_id, i)):
			n += 1
	return n


## Coins for finding Hob i of a room, given what was found before: nothing if
## it was found already, the Hob's coins, plus the room bonus if it's the last one.
static func hob_reward(found_before: Dictionary, room_id: String, i: int) -> int:
	if found_before.has(hob_key(room_id, i)):
		return 0
	var coins := Economy.HOB_COINS
	if hobs_found_in(found_before, room_id) + 1 == Economy.HOBS_PER_ROOM:
		coins += Economy.HOB_ROOM_BONUS
	return coins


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


## Decor props: extra pieces that appear for free when their task ("task") is done.
## Each is a box like an item (at, size); see the rooms.json _doc.
static func props(room: Dictionary) -> Array:
	return room.get("props", [])


## The props a task brings with it.
static func props_of_task(room: Dictionary, task_id: String) -> Array:
	return props(room).filter(func(p): return p.task == task_id)


## Art file (in assets/art/rooms/) a prop is drawn with. "art" reuses another
## prop's or a task's art; "styled" follows the task's decor choice (<art>_<style+1>.png).
static func prop_art(p: Dictionary, style: int) -> String:
	var art: String = p.get("art", p.id)
	if p.get("styled", false):
		return "%s_%d.png" % [art, style + 1]
	if not task(art).is_empty():   # an item with a single look is still saved as <id>_1.png
		return art + "_1.png"
	return art + ".png"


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


## Tasks of this room the player could buy right now (available and affordable).
static func affordable_tasks(room: Dictionary, done: Dictionary, stars: int) -> Array:
	return room.tasks.filter(func(t): return is_task_available(t, done) and cost(t) <= stars)


## The same tasks with the ones the player can pay for first; otherwise the order is kept.
static func affordable_first(tasks: Array, stars: int) -> Array:
	return tasks.filter(func(t): return cost(t) <= stars) + tasks.filter(func(t): return cost(t) > stars)


## The tasks the player could buy right now in the room they're working on.
static func affordable_now(done: Dictionary, stars: int) -> Array:
	var i := current_room_index(done)
	if not is_room_unlocked(i, done):
		return []
	return affordable_tasks(rooms()[i], done, stars)


## The first-session guide's lines (rooms.json "guide"): spend, play or done.
static func guide(step: String) -> Array:
	return data().get("guide", {}).get(step, [])


# ---------- room chests (Economy.CHEST_COINS) ----------

static func chest_key(room_id: String, percent: int) -> String:
	return "%s:%d" % [room_id, percent]


## The chest this room has earned but not opened yet (its percentage), or 0.
## Checked after each repair, so an old save only meets a chest on its next one.
static func chest_due(room: Dictionary, done: Dictionary, opened: Dictionary) -> int:
	var pct := room_progress(room, done) * 100.0
	var keys: Array = Economy.CHEST_COINS.keys()
	keys.sort()
	for k in keys:
		if pct >= k - 0.001 and not opened.has(chest_key(str(room.id), k)):
			return k
	return 0


# ---------- lore (lore.json, docs/LORE.md) ----------

static func lore() -> Dictionary:
	if _lore.is_empty():
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(LORE_PATH))
		assert(typeof(parsed) == TYPE_DICTIONARY, "lore.json is not valid JSON")
		_lore = parsed
	return _lore


static func pages() -> Array:
	return lore().get("pages", [])


static func mementos() -> Array:
	return lore().get("mementos", [])


## The found page a repair uncovers, or {} (at most one per task).
static func page_of_task(task_id: String) -> Dictionary:
	for p in pages():
		if p.get("task") == task_id:
			return p
	return {}


## A page is found once its task is done; the solicitor's letter (trigger
## "intro") comes with the house. Nothing extra is saved.
static func page_owned(p: Dictionary, done: Dictionary) -> bool:
	if str(p.get("trigger", "")) == "intro":
		return true
	return done.has(str(p.get("task", "")))


## The memento a room's chest holds (its freed ghost's keepsake), or {}.
static func memento_of_room(room_id: String) -> Dictionary:
	for m in mementos():
		if m.get("room") == room_id:
			return m
	return {}


static func memento_owned(m: Dictionary, done: Dictionary) -> bool:
	for i in rooms().size():
		if rooms()[i].id == m.get("room"):
			return is_room_complete(rooms()[i], done)
	return false


## One of Wisp's lines from a lore.json pool (e.g. "page_found"), chosen by
## `pick`; `sub` picks inside a keyed pool (milestone "50").
static func wisp_line(pool: String, pick: int, sub: String = "") -> String:
	var lines: Variant = lore().get("wisp", {}).get(pool, [])
	if lines is Dictionary:
		lines = lines.get(sub, [])
	if lines is String:   # keyed pools of one line each (room_complete)
		return lines
	if lines is Array and not lines.is_empty():
		return str(lines[posmod(pick, lines.size())])
	return ""


static func missing_requirements(t: Dictionary, done: Dictionary) -> Array:
	var names := []
	for req in t.requires:
		if not done.has(req):
			names.append(task(req).get("name", req))
	return names


static func rooms_restored(done: Dictionary) -> int:
	var n := 0
	for room in rooms():
		if is_room_complete(room, done):
			n += 1
	return n


## Every room restored: the story is over (the finale plays once, see GameState flag "game_complete").
static func is_game_complete(done: Dictionary) -> bool:
	return rooms_restored(done) == rooms().size()


## The room the player should be working on: first unlocked, unfinished room.
## Once everything is restored, the last room (the finale's ballroom).
static func current_room_index(done: Dictionary) -> int:
	var r := rooms()
	for i in r.size():
		if is_room_unlocked(i, done) and not is_room_complete(r[i], done):
			return i
	return r.size() - 1

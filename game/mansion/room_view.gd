class_name RoomView
extends Control
## One room as an isometric diorama (Iso camera), drawn from rooms.json and
## GameState progress. Handles its own camera (drag to pan, pinch/wheel to
## zoom), depth-sorted items, the "item restored" moment and Wisp.
##
## Art hooks (docs/ART_STYLE.md): if these PNGs exist they replace placeholders:
##   assets/art/rooms/<task_id>_<style+1>.png   drawn over the item's box outline
##   assets/art/rooms/<prop art>.png            decor props (MansionData.prop_art)
##   assets/art/rooms/<room>_shell_haunted.png / <room>_shell_restored.png
##                                              drawn over the room shell, crossfaded by progress
##
## Decor props (rooms.json "props") arrive with their "task": they drop in one
## after another just after the item itself, and tapping one opens its task.
##
## Room flags: "outdoor" draws sky, hedges and a lawn instead of walls and
## floorboards (Garden); "beams" adds attic rafters. The finale's dancing
## ghosts are drawn here too (gather_guests / send_off_guests).
##
## The living house: tapping a restored item or prop makes it wobble, rock or
## swing (DecorReactions) and emits item_poked; the hub plays its sound.
## Photo mode (photo = true, progress from photo_done) draws a still picture
## for the before/after photos: no Wisp, no animation (RoomPhoto).

signal task_tapped(task_id: String)
## A restored item or prop was tapped: item_id is the prop's own id for props.
signal item_poked(task_id: String, item_id: String, local_pos: Vector2)
## The Mischiefs (docs/MISCHIEFS.md): a haunted room's creatures came out to peek,
## one was tapped, or one of a restored room's hidden Hobs was tapped.
signal mischief_seen(world_pos: Vector2)
signal mischief_tapped(kind: String)
signal hob_tapped(index: int)

const ART_DIR := "res://assets/art/rooms/"
const SLAB := 0.45                 # thickness of the diorama base, in tiles
const DRAG_THRESHOLD := 18.0
const MAX_ZOOM := 2.4
const FOCUS_ZOOM := 1.7

const HAUNTED_WALL := Color("3a3350")
const RESTORED_WALL := Color("8a6a52")
const HAUNTED_FLOOR := Color("2e2633")
const CLEAN_FLOOR := Color("8a6440")
const SLAB_COLOR := Color("1f1828")
const WOOD := Color("9c6b43")
const PROP_WOOD := Color("a88462")   # placeholder props: a lighter wood, no gold outline
const PROP_STAGGER := 0.5          # props land over the first half of their animation
const POKE_TIME := 0.75            # a tapped item wobbles for this long (s)
const PEEK_TIME := 3.4             # a Mischief stays out this long (s) ...
const PEEK_GAP := Vector2(8.0, 15.0)   # ... then hides for 8-15 s
const PEEK_SIZE := 1.25            # peeking Mischiefs are drawn a little big, to be seen,
const PEEK_MIN_H := 0.56           # and at least this many tiles tall
const TAP_R := 46.0                # world px: creatures are small, so taps get some slack
const TRANSFORM_TIME := 2.4        # the freed room's Mischiefs turning into Hobs
const POOF_AT := 0.42              # ... the poof, as a fraction of it
## Where a group stands around its spot (tiles): a flock, a marching line, a few.
const GROUP_OFFSETS := {
	"dustling": [Vector3(0, 0, 0), Vector3(0.28, 0.12, 0.08), Vector3(-0.12, 0.3, 0.14), Vector3(0.22, 0.36, 0.02)],
	"crumblin": [Vector3(0, 0, 0), Vector3(0.42, 0, 0), Vector3(0.84, 0, 0)],
}
const ITEM_STYLES: Array[Color] = [Color("9c6b43"), Color("c8553d"), Color("5f7fbf")]
const WALL_STYLES: Array[Color] = [Color("6b4e71"), Color("3f6b5e"), Color("8a5a44")]

# Outdoor (Garden) placeholder look.
const GRASS_DEAD := Color("4a4334")
const GRASS := Color("6b9a4a")
const HEDGE_HAUNTED := Color("344a3e")
const HEDGE := Color("3f6e3a")
const SKY_NIGHT := Color("2a2245")
const SKY_DUSK := Color("e8a76c")
const SOIL := Color("2e2218")
const HEDGE_H := 1.5
const CONFETTI: Array[Color] = [Color("f4c77b"), Color("c8553d"), Color("a8f0e0"), Color("c9b6ff"), Color("f08ab4")]

var room: Dictionary
var room_index := 0
var W := 10.0
var D := 10.0
var H := 4.5
var outdoor := false
var _shell_tex: Array = [null, null]     # [haunted, restored] shell art this frame
const SHADOW_RINGS := 6

var _done: Dictionary = {}
var _decor: Dictionary = {}
var _freed := false
var _progress_shown := 0.0
var _appear: Dictionary = {}       # task_id -> 0..1 while animating
var _ghost_alpha := 1.0
var _t := 0.0
var _textures: Dictionary = {}
var _particles: Array = []         # {p, v, life, max, col, r} in world px
var _props: Array = []             # rooms.json props, each with kind "prop" and its place in its task's group
var _xf := Transform2D.IDENTITY    # camera transform of the current _draw()
var _poke: Dictionary = {}         # item/prop id -> {start, motion, glow} while it wobbles
var _mischief: Dictionary = {}     # rooms.json mischief of this room (empty = none)
var _peek: Dictionary = {}         # {start, spot: Vector3, scared: time tapped or -1} while out
var _next_peek := 0.0
var _hob_hop: Dictionary = {}      # hob index -> time it was tapped
var _transform_t := -1.0           # 0..1 while the transformation plays, else -1
## Finale: kinds of the Hobs the player found, waving along the front edges.
var hob_parade: Array = []

## Photo mode: a still picture of this room with photo_done as the progress.
var photo := false
var photo_done: Dictionary = {}

# Finale: every ghost dancing in a ring, then floating away.
var _guests: Array = []
var _guests_alpha := 0.0
var _guests_rise := 0.0

# Camera: world px (Iso space) at the centre of the view, and zoom on top of the fit.
var _cam := Vector2.ZERO
var _zoom := 1.0
var _fit := 1.0
var _bounds := Rect2()
var _cam_tween: Tween

# Input.
var _press_pos := Vector2.ZERO
var _press_cam := Vector2.ZERO
var _pressing := false
var _dragged := false
var _touches: Dictionary = {}      # index -> position (for pinch)
var _pinch_start := 0.0
var _pinch_zoom := 1.0

# Wisp, the guide.
var _wisp_home := Vector2.ZERO
var _wisp := Vector2.ZERO
var _wisp_hop := 0.0
var _bubble := ""
var _bubble_alpha := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func setup(p_room: Dictionary, p_index: int) -> void:
	room = p_room
	room_index = p_index
	W = float(room.size[0])
	D = float(room.size[1])
	H = float(room.get("wall_height", 4.5))
	outdoor = room.get("outdoor", false)
	_bounds = Iso.bounds(Iso.poly([
		Vector3(0, 0, H), Vector3(W, 0, H), Vector3(0, D, H),
		Vector3(W, D, -SLAB), Vector3(W, 0, -SLAB), Vector3(0, D, -SLAB)]))
	_cam = _bounds.get_center()
	_props = []
	for t in room.tasks:
		var group := MansionData.props_of_task(room, t.id)
		for i in group.size():
			var pr: Dictionary = group[i].duplicate()
			pr["kind"] = "prop"
			pr["_k"] = float(i) / maxf(1.0, group.size() - 1.0)   # 0..1: when it lands within the group
			_props.append(pr)
	_mischief = MansionData.mischief(room)
	_next_peek = randf_range(2.5, 5.0)
	_wisp_home = Iso.to_screen(Vector3(W * 0.82, D * 0.92, 1.6))
	_wisp = _wisp_home
	refresh(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and not room.is_empty():
		_fit = minf(size.x / _bounds.size.x, size.y / _bounds.size.y) * 0.96
		_clamp_cam()


## Re-reads progress. With animate, the haunted tint eases to the new value.
func refresh(animate: bool = true) -> void:
	_done = photo_done if photo else GameState.completed_tasks
	_decor = GameState.decor_choices
	var was_freed := _freed
	_freed = MansionData.is_room_complete(room, _done)
	var target := MansionData.room_progress(room, _done)
	if animate:
		create_tween().tween_property(self, "_progress_shown", target, 0.9)
		if _freed and not was_freed:
			create_tween().tween_property(self, "_ghost_alpha", 0.0, 2.0)
	else:
		_progress_shown = target
		_ghost_alpha = 0.0 if _freed else 1.0
	queue_redraw()


# ---------- the restore moment ----------

## Camera glides to the item, it drops in with dust and sparkles, Wisp reacts.
## Await it: returns when the moment is over (camera stays zoomed in).
func play_restore(task_id: String) -> void:
	var t := MansionData.task(task_id)
	var focus := _task_focus(t)
	var zoom := FOCUS_ZOOM
	# Hidden until it drops in (the task is already marked done by now).
	_appear[task_id] = 0.0
	var props_key := "props:" + task_id
	var has_props := not MansionData.props_of_task(room, task_id).is_empty()
	if has_props:
		_appear[props_key] = 0.0
		# Frame the item and the props it brings, zooming out if they're spread apart.
		var area := _restore_area(t)
		focus = area.get_center()
		var view := size * 0.8 / _fit
		zoom = clampf(minf(view.x / maxf(area.size.x, 1.0), view.y / maxf(area.size.y, 1.0)), 1.0, FOCUS_ZOOM)
	focus_on(focus, zoom)
	await get_tree().create_timer(0.45).timeout
	var tw := create_tween()
	tw.tween_method(func(v: float):
		_appear[task_id] = v
		queue_redraw(), 0.0, 1.0, 0.75).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): _appear.erase(task_id))
	if has_props:   # its props follow, one after another
		var tp := create_tween()
		tp.tween_interval(0.35)
		tp.tween_method(func(v: float):
			_appear[props_key] = v
			queue_redraw(), 0.0, 1.0, 0.6 + 0.15 * MansionData.props_of_task(room, task_id).size())
		tp.tween_callback(func(): _appear.erase(props_key))
	await get_tree().create_timer(0.3).timeout
	_burst(t)
	_wisp_react(focus)
	await get_tree().create_timer(1.3).timeout


func reset_camera() -> void:
	focus_on(_bounds.get_center(), 1.0)


## Finale: the named ghosts fade in and dance in a ring on the floor
## (with confetti unless party is false).
func gather_guests(names: Array, party: bool = true) -> void:
	_guests = names
	_guests_rise = 0.0
	# Aim below the ring so it sits above the docked finale dialogue.
	focus_on(Iso.to_screen(Vector3(W * 0.5, D * 0.5, 1.4)) + Vector2(0, 240), 1.3)
	create_tween().tween_property(self, "_guests_alpha", 1.0, 1.5)
	if party:
		celebrate()


## Finale: the ghosts float up and fade away. Await it.
func send_off_guests() -> void:
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(self, "_guests_rise", 1.0, 2.8)
	tw.tween_property(self, "_guests_alpha", 0.0, 2.8)
	await tw.finished
	_guests = []


## Confetti and sparkles over the whole floor.
func celebrate() -> void:
	var area := Iso.bounds(Iso.poly([Vector3(0, 0, H), Vector3(W, 0, H), Vector3(W, D, 0), Vector3(0, D, 0)]))
	for i in 90:
		_particles.append({"p": Vector2(randf_range(area.position.x, area.end.x), randf_range(area.position.y, area.get_center().y)),
				"v": Vector2(randf_range(-50, 50), randf_range(-160, -20)), "life": 0.0, "max": randf_range(1.2, 2.2),
				"col": CONFETTI[i % CONFETTI.size()], "r": randf_range(4, 9)})


func focus_on(world: Vector2, zoom: float) -> void:
	if _cam_tween:
		_cam_tween.kill()
	_cam_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_cam_tween.tween_property(self, "_zoom", zoom, 0.5)
	_cam_tween.tween_method(func(c: Vector2):
		_cam = c
		queue_redraw(), _cam, world, 0.5)


func _task_focus(t: Dictionary) -> Vector2:
	match t.get("kind", "item"):
		"wall":
			return Iso.to_screen(Vector3(W * 0.35, D * 0.35, H * 0.6))
		"floor":
			return Iso.to_screen(Vector3(W * 0.5, D * 0.5, 0))
	if not t.has("at"):   # wall clutter (cobwebs)
		return Iso.to_screen(Vector3(W * 0.3, D * 0.3, H * 0.8))
	return Iso.to_screen(_v3(t.at) + _v3(t.size) * 0.5)


## Wisp floats over to an item and says a line (e.g. at the stopped clock).
func say_at(item_id: String, text: String) -> void:
	var t := _item_by_id(item_id)
	_wisp_react(_task_focus(t) if not t.is_empty() else _bounds.get_center(), text)


func _wisp_react(target: Vector2, text: String = "") -> void:
	var lines: Array = MansionData.data().get("wisp_cheers", ["Mrrow!"])
	_bubble = text if text != "" else lines[randi() % lines.size()]
	var spot := target + Vector2(90, -80)
	var tw := create_tween()
	tw.tween_property(self, "_wisp", spot, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "_bubble_alpha", 1.0, 0.3).set_delay(0.4)
	tw.tween_property(self, "_wisp_hop", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "_wisp_hop", 0.0, 0.25)
	tw.tween_interval(1.0 + _bubble.length() / 22.0)
	tw.tween_property(self, "_bubble_alpha", 0.0, 0.3)
	tw.tween_property(self, "_wisp", _wisp_home, 0.8).set_trans(Tween.TRANS_SINE)


## Screen area of a task's item (or a stand-in around its focus) plus its props.
func _restore_area(t: Dictionary) -> Rect2:
	var outline := _task_outline(t)
	var area := Iso.bounds(outline) if outline.size() > 0 else Rect2(_task_focus(t) - Vector2(150, 100), Vector2(300, 200))
	for pr in _props:
		if pr.task == t.id:
			area = area.merge(Iso.bounds(Iso.box_hull(_v3(pr.at), _v3(pr.size))))
	return area


func _burst(t: Dictionary) -> void:
	var area := _restore_area(t)   # sparkle over the props it brings too
	# Dust puff at the base, sparkles all over.
	var base_y := area.end.y
	for i in 16:
		_particles.append({"p": Vector2(randf_range(area.position.x, area.end.x), base_y - randf() * 20),
				"v": Vector2(randf_range(-60, 60), randf_range(-50, -10)), "life": 0.0, "max": 0.7,
				"col": Color(0.85, 0.8, 0.75, 0.6), "r": randf_range(10, 22)})
	for i in clampi(int(area.get_area() / 2500.0), 20, 70):
		_particles.append({"p": Vector2(randf_range(area.position.x, area.end.x), randf_range(area.position.y, area.end.y)),
				"v": Vector2(randf_range(-40, 40), randf_range(-140, -40)), "life": 0.0, "max": randf_range(0.7, 1.2),
				"col": UiTheme.GOLD, "r": randf_range(3, 7)})


func _process(delta: float) -> void:
	_t += delta
	for id in _poke.keys():
		if _t - float(_poke[id].start) > POKE_TIME:
			_poke.erase(id)
	for p in _particles:
		p.life += delta
		p.p += p.v * delta
		p.v.y += 90.0 * delta
	_particles = _particles.filter(func(p): return p.life < p.max)
	_update_peek()
	queue_redraw()   # ghosts bob, Wisp floats, particles fly


# ---------- the Mischiefs (docs/MISCHIEFS.md) ----------

## Wisp floats over to a spot (world px) and says a line.
func say_near(world: Vector2, text: String) -> void:
	_wisp_react(world, text)


## A haunted room's Mischiefs come out now and then, wiggle and duck back.
func _update_peek() -> void:
	if _mischief.is_empty() or _freed or photo or _transform_t >= 0.0 or not is_visible_in_tree():
		_peek = {}
		return
	if _peek.is_empty():
		if _t >= _next_peek:
			var spots := MansionData.peek_spots(room)
			_peek = {"start": _t, "spot": spots[randi() % spots.size()], "scared": -1.0}
			mischief_seen.emit(Iso.to_screen(_peek.spot))
		return
	var scared: float = _peek.scared
	if _t - float(_peek.start) > PEEK_TIME or (scared >= 0.0 and _t - scared > 0.55):
		_peek = {}
		_next_peek = _t + randf_range(PEEK_GAP.x, PEEK_GAP.y)


## Feet positions (world px) of a group standing around a spot, plus each one's
## sx/sy, for a creature `age` seconds into its peek.
func _group(spot: Vector3, age: float) -> Array:
	var kind: String = _mischief.get("kind", "dustling")
	var k := MischiefArt.info(kind)
	var offs: Array = GROUP_OFFSETS.get(kind, [Vector3(0, 0, 0), Vector3(0.45, 0.3, 0), Vector3(-0.3, 0.45, 0)])
	var out := []
	for i in mini(int(k.group), offs.size()):
		var lift := 0.25 if kind == "dustling" else (1.2 if kind == "mothkin" else 0.0)
		var feet := Iso.to_screen(spot + offs[i] + Vector3(0, 0, lift))
		var ph := age + i * 0.37
		var sx := 1.0
		var sy := 1.0
		match str(k.motion):
			"float":
				feet += Vector2(sin(ph * 1.3) * 10.0, sin(ph * 3.0) * 6.0)
			"march":
				feet += Vector2(age * 18.0, -absf(sin(ph * 12.0)) * 4.0)
			"slide":   # melt into a puddle, slide along, pop back up
				var m := clampf(sin(age * 1.9 + i) * 1.6, 0.0, 1.0)
				sy = 1.0 - 0.7 * m
				sx = 1.0 + 0.5 * m
				feet += Vector2(m * 26.0, 0)
			"crawl":
				feet += Vector2(age * 7.0, 0)
				sx = 1.0 + 0.06 * sin(ph * 3.0)
			"hop":
				var hop := absf(sin(ph * 5.5))
				feet += Vector2(0, -hop * 22.0)
				sy = 0.85 + 0.15 * hop
			"tiptoe":
				feet += Vector2(sin(ph * 1.6) * 6.0, -absf(sin(ph * 4.0)) * 5.0)
			"flutter":
				feet += Vector2(sin(ph * 2.4) * 30.0, cos(ph * 4.8) * 14.0)
			"twirl":
				sx = cos(age * 2.5)
				feet += Vector2(sin(age * 1.25) * 30.0, 0)
		out.append([feet, sx, sy])
	return out


func _draw_peek() -> void:
	if _peek.is_empty():
		return
	var kind: String = _mischief.get("kind", "dustling")
	var age := _t - float(_peek.start)
	var pop := minf(1.0, age / 0.25) * minf(1.0, (PEEK_TIME - age) / 0.25)
	var scared: float = _peek.scared
	var jump := 0.0
	if scared >= 0.0:   # tapped: a startled jump, then gone
		var k := (_t - scared) / 0.55
		jump = sin(minf(k, 1.0) * PI) * 26.0
		pop = minf(pop, 1.0 - k)
	if pop <= 0.0:
		return
	for g in _group(_peek.spot, age):
		MischiefArt.draw(self, g[0] - Vector2(0, jump), kind, false, _t, 1.0, _peek_size(), g[1], g[2] * clampf(pop * 1.15, 0.0, 1.0))


## The freed moment: the Mischiefs pop out at every spot, poof into Hobs, wave,
## and go off to hide. Takes TRANSFORM_TIME; the hub plays the poof sound.
func play_transform() -> void:
	if _mischief.is_empty():
		return
	_peek = {}
	var tw := create_tween()
	tw.tween_method(func(v: float): _transform_t = v, 0.0, 1.0, TRANSFORM_TIME)
	tw.tween_callback(func(): _transform_t = -1.0)
	get_tree().create_timer(TRANSFORM_TIME * POOF_AT).timeout.connect(_poof_burst)


func _poof_burst() -> void:
	for spot in MansionData.peek_spots(room):
		var c := Iso.to_screen(spot) + Vector2(0, -30)
		for i in 18:
			var a := randf() * TAU
			_particles.append({"p": c + Vector2(cos(a), sin(a) * 0.5) * randf_range(0, 30),
					"v": Vector2(cos(a), sin(a) - 0.6) * randf_range(40, 120), "life": 0.0, "max": randf_range(0.5, 0.9),
					"col": UiTheme.GOLD if i % 3 else Color(1, 1, 1, 0.9), "r": randf_range(3, 7)})


func _draw_transform() -> void:
	if _transform_t < 0.0:
		return
	var kind: String = _mischief.get("kind", "dustling")
	var v := _transform_t
	var age := v * TRANSFORM_TIME
	var pop := minf(1.0, v / 0.12) * minf(1.0, (1.0 - v) / 0.12)
	var hob := v >= POOF_AT
	var wave := absf(sin(age * 6.0)) * 14.0 if hob else 0.0
	for spot in MansionData.peek_spots(room):
		for g in _group(spot, age * 0.4):
			MischiefArt.draw(self, g[0] - Vector2(0, wave), kind, hob, _t, pop, _peek_size(), g[1], g[2] * clampf(pop * 1.15, 0.0, 1.0))


## A restored room's hidden Hobs, as small boxes in the depth order (so the
## furniture in front of one hides part of it).
func _hob_boxes() -> Array:
	if _mischief.is_empty() or not _freed or photo or _transform_t >= 0.0:
		return []
	var h := MansionData.hob_height(str(_mischief.kind))
	var out := []
	var spots: Array = _mischief.get("hobs", [])
	for i in spots.size():
		out.append({"kind": "hob", "id": "hob:%d" % i, "_i": i, "at": spots[i], "size": [MansionData.HOB_FOOT, MansionData.HOB_FOOT, h]})
	return out


func _hob_feet(t: Dictionary) -> Vector2:
	return Iso.to_screen(_v3(t.at) + Vector3(MansionData.HOB_FOOT * 0.5, MansionData.HOB_FOOT * 0.5, 0))


func _draw_hob(t: Dictionary) -> void:
	var i: int = t._i
	var feet := _hob_feet(t)
	var lift := sin(_t * 2.0 + i) * 1.5
	if _hob_hop.has(i):
		var k := (_t - float(_hob_hop[i])) / 0.6
		if k >= 1.0:
			_hob_hop.erase(i)
		else:
			lift -= sin(k * PI) * 26.0
	MischiefArt.draw(self, feet + Vector2(0, lift), str(_mischief.kind), true, _t + i, 1.0, MansionData.hob_scale(str(_mischief.kind)))


## Finale: every found Hob waves from the front edges of the floor.
func _draw_hob_parade() -> void:
	var n := hob_parade.size()
	for i in n:
		var u := (i + 0.5) / float(n)
		var spot := Vector3(W - 0.35, D * (0.1 + 0.85 * u * 2.0), 0) if u < 0.5 else Vector3(W * (0.1 + 0.85 * (u - 0.5) * 2.0), D - 0.35, 0)
		var feet := Iso.to_screen(spot) - Vector2(0, absf(sin(_t * 4.0 + i)) * 10.0)
		MischiefArt.draw(self, feet, str(hob_parade[i]), true, _t + i, 1.0, MansionData.hob_scale(str(hob_parade[i])))


func _peek_size() -> float:
	return maxf(PEEK_SIZE, PEEK_MIN_H / float(MischiefArt.info(str(_mischief.get("kind", "dustling"))).h))


## Taps on the small creatures win over what's behind them. -> true if one was hit.
func _tap_creature(p: Vector2) -> bool:
	if not _peek.is_empty() and float(_peek.scared) < 0.0:
		for g in _group(_peek.spot, _t - float(_peek.start)):
			if p.distance_to(g[0] - Vector2(0, MischiefArt.height_px(str(_mischief.kind)) * _peek_size() * 0.5)) < TAP_R:
				_peek.scared = _t
				mischief_tapped.emit(str(_mischief.kind))
				return true
	for t in _hob_boxes():
		var c := _hob_feet(t) - Vector2(0, MansionData.hob_height(str(_mischief.kind)) * Iso.Z_PX * 0.5)
		if p.distance_to(c) < TAP_R:
			_hob_hop[int(t._i)] = _t
			hob_tapped.emit(int(t._i))
			return true
	return false


## Word-wraps a line for Wisp's bubble.
static func _wrap(text: String, font: Font, fs: int, max_w: float) -> Array:
	var lines := []
	var cur := ""
	for word in text.split(" "):
		var next := word if cur == "" else cur + " " + word
		if cur != "" and font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > max_w:
			lines.append(cur)
			cur = word
		else:
			cur = next
	if cur != "":
		lines.append(cur)
	return lines


# ---------- input: tap, drag to pan, pinch / wheel to zoom ----------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touches[event.index] = event.position
		else:
			_touches.erase(event.index)
		if _touches.size() == 2:
			_pinch_start = _touch_spread()
			_pinch_zoom = _zoom
			_dragged = true    # a pinch is never a tap
	elif event is InputEventScreenDrag and _touches.has(event.index):
		_touches[event.index] = event.position
		if _touches.size() == 2 and _pinch_start > 0.0:
			_set_zoom(_pinch_zoom * _touch_spread() / _pinch_start)
	elif event is InputEventMagnifyGesture:
		_set_zoom(_zoom * event.factor)
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_set_zoom(_zoom * 1.1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_set_zoom(_zoom / 1.1)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_pressing = true
				_dragged = false
				_press_pos = event.position
				_press_cam = _cam
			elif _pressing:
				_pressing = false
				if not _dragged:
					_tap(event.position)
	elif event is InputEventMouseMotion and _pressing and _touches.size() < 2:
		var delta: Vector2 = event.position - _press_pos
		if delta.length() > DRAG_THRESHOLD:
			_dragged = true
		if _dragged:
			if _cam_tween:
				_cam_tween.kill()
			_cam = _press_cam - delta / (_fit * _zoom)
			_clamp_cam()


func _touch_spread() -> float:
	var pts: Array = _touches.values()
	return (pts[0] as Vector2).distance_to(pts[1])


func _set_zoom(z: float) -> void:
	if _cam_tween:
		_cam_tween.kill()
	_zoom = clampf(z, 1.0, MAX_ZOOM)
	_clamp_cam()


func _clamp_cam() -> void:
	# At zoom 1 the room is centred; zoomed in, you can pan to its edges.
	var half := size / (2.0 * _fit * _zoom)
	var lo := _bounds.position + half
	var hi := _bounds.end - half
	_cam.x = _bounds.get_center().x if lo.x > hi.x else clampf(_cam.x, lo.x, hi.x)
	_cam.y = _bounds.get_center().y if lo.y > hi.y else clampf(_cam.y, lo.y, hi.y)
	queue_redraw()


func _to_world(local: Vector2) -> Vector2:
	return (local - size / 2.0) / (_fit * _zoom) + _cam


func _tap(local: Vector2) -> void:
	var p := _to_world(local)
	if _tap_creature(p):
		return
	var order := _draw_order()
	for i in range(order.size() - 1, -1, -1):
		var t: Dictionary = order[i]
		if t.get("kind") == "hob":
			continue
		var is_prop: bool = t.get("kind") == "prop"
		var task_id: String = t.task if is_prop else t.id
		if t.get("kind") == "remove" and _done.has(t.id):
			continue   # cleared clutter is gone: tap what's behind it
		var outline := _task_outline(t)
		if outline.size() >= 3 and Geometry2D.is_point_in_polygon(p, outline):
			if _done.has(task_id) and t.get("kind", "item") != "remove":
				_start_poke(t)
				item_poked.emit(task_id, t.id, local)
			else:
				task_tapped.emit(task_id)
			return
	# Walls and floor last (they're behind everything).
	for kind in ["wall", "floor"]:
		var t = _task_of_kind(kind)
		if t and Geometry2D.is_point_in_polygon(p, _task_outline(t)):
			task_tapped.emit(t.id)
			return


## The item reacts to a tap: wobble, rock on its base or swing from the ceiling.
func _start_poke(t: Dictionary) -> void:
	var r := DecorReactions.for_id(t.id, str(t.get("art", "")))
	var motion: String = "swing" if _hangs(t) else r.motion
	_poke[t.id] = {"start": _t, "motion": motion, "glow": r.glow}


## Extra transform for an item that is wobbling, around its screen rect `r`.
func _poke_xf(id: String, r: Rect2) -> Transform2D:
	if not _poke.has(id):
		return Transform2D.IDENTITY
	var pk: Dictionary = _poke[id]
	var k := clampf((_t - float(pk.start)) / POKE_TIME, 0.0, 1.0)
	var wave := sin(k * TAU * 2.0) * (1.0 - k) * (1.0 - k)
	var base := Vector2(r.get_center().x, r.end.y)
	match pk.motion:
		"rock":
			return Transform2D(0.0, base) * Transform2D(0.12 * wave, Vector2.ZERO) * Transform2D(0.0, -base)
		"swing":
			var top := Vector2(r.get_center().x, r.position.y)
			return Transform2D(0.0, top) * Transform2D(0.09 * wave, Vector2.ZERO) * Transform2D(0.0, -top)
	var sq := 0.09 * wave
	return Transform2D(0.0, base) * Transform2D(0.0, Vector2(1.0 + sq, 1.0 - sq), 0.0, Vector2.ZERO) * Transform2D(0.0, -base)


## Lights flare up for a moment when tapped.
func _draw_poke_glow(id: String, r: Rect2) -> void:
	if not _poke.has(id) or not _poke[id].glow:
		return
	var k := clampf((_t - float(_poke[id].start)) / POKE_TIME, 0.0, 1.0)
	var a := sin(k * PI)
	var rad := maxf(r.size.x, r.size.y) * 0.75
	draw_circle(r.get_center(), rad, Color(UiTheme.GOLD, 0.16 * a))
	draw_circle(r.get_center(), rad * 0.55, Color(1, 0.95, 0.8, 0.18 * a))


func _item_by_id(id: String) -> Dictionary:
	for t in room.tasks:
		if t.id == id:
			return t
	for pr in _props:
		if pr.id == id:
			return pr
	return {}


# ---------- drawing ----------

func _draw() -> void:
	if room.is_empty():
		return
	_xf = Transform2D(0.0, Vector2.ONE * _fit * _zoom, 0.0, size / 2.0 - _cam * _fit * _zoom)
	draw_set_transform_matrix(_xf)
	var p := _progress_shown
	if not _draw_shell_art(p):
		if outdoor:
			_draw_outdoor(p)
		else:
			_draw_floor()
			_draw_walls(p)
			if room.get("beams", false):
				_draw_beams(p)
	_draw_cobwebs()
	var shadows_drawn := false
	for t in _draw_order():
		if not shadows_drawn and not _is_flat(t):   # on top of rugs, under furniture
			_draw_hanging_shadows()
			shadows_drawn = true
		match t.get("kind", "item"):
			"item":
				_draw_item(t)
			"prop":
				_draw_prop(t)
			"remove":
				_draw_clutter(t)
			"hob":
				_draw_hob(t)
	_draw_hob_parade()
	_draw_mood(p)
	_draw_peek()
	_draw_transform()
	if _ghost_alpha > 0.0 and room.has("ghost_pos"):
		var gp := Iso.to_screen(_v3(room.ghost_pos)) + Vector2(0, sin(_t * 2.0) * 12.0)
		GhostArt.draw(self, gp, 0.7, false, 0.85 * _ghost_alpha, room.get("ghost", ""), "haunted")
	_draw_guests()
	for q in _particles:
		var a: float = 1.0 - q.life / q.max
		draw_circle(q.p, q.r * (0.6 + 0.4 * a), Color(q.col, q.col.a * a))
	_draw_wisp()


func _draw_floor() -> void:
	var clean := _is_done_kind("floor")
	var a := _appear_of(_task_of_kind("floor")) if clean else 0.0
	var col := HAUNTED_FLOOR.lerp(CLEAN_FLOOR, a)
	# Diorama base.
	draw_colored_polygon(Iso.poly([Vector3(0, D, 0), Vector3(W, D, 0), Vector3(W, D, -SLAB), Vector3(0, D, -SLAB)]), SLAB_COLOR.lightened(0.08))
	draw_colored_polygon(Iso.poly([Vector3(W, 0, 0), Vector3(W, D, 0), Vector3(W, D, -SLAB), Vector3(W, 0, -SLAB)]), SLAB_COLOR)
	draw_colored_polygon(Iso.poly([Vector3(0, 0, 0), Vector3(W, 0, 0), Vector3(W, D, 0), Vector3(0, D, 0)]), col)
	# Floorboards run along x.
	for k in range(1, int(D)):
		draw_line(Iso.to_screen(Vector3(0, k, 0)), Iso.to_screen(Vector3(W, k, 0)), col.darkened(0.22), 2.0)
	if a < 1.0:   # dust and debris
		var dust := Color(0.6, 0.55, 0.5, 0.35 * (1.0 - a))
		for i in 22:
			var fp := Vector3(fmod(i * 3.7, W), fmod(i * 2.3 + 0.5, D), 0)
			draw_circle(Iso.to_screen(fp), 5 + i % 4 * 3, dust)


func _draw_walls(p: float) -> void:
	var wall_task = _task_of_kind("wall")
	var col := HAUNTED_WALL.lerp(RESTORED_WALL, p)
	var papered: bool = wall_task != null and _done.has(wall_task.id)
	if papered:
		col = HAUNTED_WALL.lerp(WALL_STYLES[_style(wall_task)], _appear_of(wall_task))
	# Light comes from the upper left: the right wall faces it, the left wall is in shade.
	var right_wall := Iso.poly([Vector3(0, 0, 0), Vector3(W, 0, 0), Vector3(W, 0, H), Vector3(0, 0, H)])
	var left_wall := Iso.poly([Vector3(0, 0, 0), Vector3(0, D, 0), Vector3(0, D, H), Vector3(0, 0, H)])
	draw_colored_polygon(right_wall, col)
	draw_colored_polygon(left_wall, col.darkened(0.18))
	if papered:
		for k in range(1, int(W) * 2):
			draw_line(Iso.to_screen(Vector3(k * 0.5, 0, 0)), Iso.to_screen(Vector3(k * 0.5, 0, H)), Color(1, 1, 1, 0.06), 6.0)
		for k in range(1, int(D) * 2):
			draw_line(Iso.to_screen(Vector3(0, k * 0.5, 0)), Iso.to_screen(Vector3(0, k * 0.5, H)), Color(1, 1, 1, 0.05), 6.0)
	elif p < 0.5:
		var crack := Color(0, 0, 0, 0.35)
		draw_polyline(Iso.poly([Vector3(W * 0.62, 0, H), Vector3(W * 0.6, 0, H * 0.8), Vector3(W * 0.64, 0, H * 0.62), Vector3(W * 0.61, 0, H * 0.45)]), crack, 3.0)
		draw_polyline(Iso.poly([Vector3(0, D * 0.7, H * 0.9), Vector3(0, D * 0.72, H * 0.7), Vector3(0, D * 0.68, H * 0.55)]), crack, 3.0)
	# Skirting boards and wall tops.
	var skirt := col.darkened(0.4)
	draw_colored_polygon(Iso.poly([Vector3(0, 0, 0), Vector3(W, 0, 0), Vector3(W, 0, 0.3), Vector3(0, 0, 0.3)]), skirt)
	draw_colored_polygon(Iso.poly([Vector3(0, 0, 0), Vector3(0, D, 0), Vector3(0, D, 0.3), Vector3(0, 0, 0.3)]), skirt.darkened(0.15))
	draw_polyline(Iso.poly([Vector3(0, D, H), Vector3(0, 0, H), Vector3(W, 0, H)]), Color("120d18"), 10.0)


## Garden: evening sky behind two hedges, and a lawn instead of floorboards.
func _draw_outdoor(p: float) -> void:
	# Sky on the back planes, in bands: night (haunted) to a warm evening (restored).
	var sky_low := Color("4b4175").lerp(SKY_DUSK, p)
	var sky_top := SKY_NIGHT.lerp(Color("7a6aa8"), p).lerp(UiTheme.DARK, 0.35)
	var bands := 16
	for k in bands:
		var z0 := HEDGE_H * 0.5 + (H - HEDGE_H * 0.5) * k / bands
		var z1 := HEDGE_H * 0.5 + (H - HEDGE_H * 0.5) * (k + 1) / bands
		var col := sky_low.lerp(sky_top, (k + 0.5) / bands)
		draw_colored_polygon(Iso.poly([Vector3(0, 0, z0), Vector3(W, 0, z0), Vector3(W, 0, z1), Vector3(0, 0, z1)]), col)
		draw_colored_polygon(Iso.poly([Vector3(0, 0, z0), Vector3(0, D, z0), Vector3(0, D, z1), Vector3(0, 0, z1)]), col)
	# Moon and stars fade out; a low golden sun fades in.
	if p < 1.0:
		for i in 14:
			var sp := Vector3(fmod(i * 3.1, W), 0, HEDGE_H + 0.4 + fmod(i * 0.77, H - HEDGE_H - 0.6)) if i % 2 == 0 \
					else Vector3(0, fmod(i * 2.3, D), HEDGE_H + 0.4 + fmod(i * 0.61, H - HEDGE_H - 0.6))
			draw_circle(Iso.to_screen(sp), 2.5 + i % 3, Color(1, 1, 0.9, 0.6 * (1.0 - p)))
		var moon := Iso.to_screen(Vector3(0, D * 0.55, H * 0.8))
		draw_circle(moon, 34, Color("f3ecd2", 1.0 - p))
		draw_circle(moon + Vector2(12, -6), 30, Color(sky_top.lerp(sky_low, 0.3), 1.0 - p))
	if p > 0.0:
		var sun := Iso.to_screen(Vector3(W * 0.72, 0, HEDGE_H + 0.7))
		draw_circle(sun, 70, Color(SKY_DUSK.lightened(0.2), 0.35 * p))
		draw_circle(sun, 44, Color("ffd88a", p))

	# Soil base and the lawn.
	var mown := _is_done_kind("floor")
	var a := _appear_of(_task_of_kind("floor")) if mown else 0.0
	var grass := GRASS_DEAD.lerp(GRASS, a)
	draw_colored_polygon(Iso.poly([Vector3(0, D, 0), Vector3(W, D, 0), Vector3(W, D, -SLAB), Vector3(0, D, -SLAB)]), SOIL.lightened(0.08))
	draw_colored_polygon(Iso.poly([Vector3(W, 0, 0), Vector3(W, D, 0), Vector3(W, D, -SLAB), Vector3(W, 0, -SLAB)]), SOIL)
	draw_colored_polygon(Iso.poly([Vector3(0, 0, 0), Vector3(W, 0, 0), Vector3(W, D, 0), Vector3(0, D, 0)]), grass)
	if a > 0.0:   # mowing stripes
		for k in range(0, int(D), 2):
			draw_colored_polygon(Iso.poly([Vector3(0, k, 0), Vector3(W, k, 0), Vector3(W, k + 1, 0), Vector3(0, k + 1, 0)]),
					Color(1, 1, 1, 0.06 * a))
	if a < 1.0:   # dry, patchy grass
		for i in 30:
			var c := Iso.to_screen(Vector3(_rnd(i, 1) * W, _rnd(i, 2) * D, 0))
			draw_colored_polygon(GhostArt._ellipse(c, Vector2(34, 16) * (0.6 + _rnd(i, 3))), Color(grass.darkened(0.25), 0.5 * (1.0 - a)))
		var tuft := Color(grass.lightened(0.25), 0.6 * (1.0 - a))
		for i in 36:
			var c := Iso.to_screen(Vector3(_rnd(i, 4) * W, _rnd(i, 5) * D, 0))
			for k in 3:
				draw_line(c + Vector2(k * 5 - 5, 0), c + Vector2(k * 7 - 7, -12 - k % 2 * 5), tuft, 2.0)

	# Hedges along both back edges: shaggy while haunted, neat once trimmed.
	var hedge_task = _task_of_kind("wall")
	var trimmed: bool = hedge_task != null and _done.has(hedge_task.id)
	var t := _appear_of(hedge_task) if trimmed else 0.0
	var hedge := HEDGE_HAUNTED.lerp(HEDGE.darkened(0.25), p * 0.5).lerp(HEDGE, t)
	for side in 2:
		var span := W if side == 0 else D
		var col := hedge if side == 0 else hedge.darkened(0.18)
		var at0 := func(u: float, z: float) -> Vector3: return Vector3(u, 0, z) if side == 0 else Vector3(0, u, z)
		draw_colored_polygon(Iso.poly([at0.call(0.0, 0.0), at0.call(span, 0.0), at0.call(span, HEDGE_H), at0.call(0.0, HEDGE_H)]), col)
		var steps := int(span * 2.0)
		for k in range(1, steps):
			var bump := 0.18 if trimmed else 0.22 + 0.16 * fmod(k * 0.618, 1.0)
			var r := bump * Iso.Z_PX * (1.0 - t * 0.5)
			draw_circle(Iso.to_screen(at0.call(k * 0.5, HEDGE_H - bump * 0.3)), r, col)
		draw_colored_polygon(Iso.poly([at0.call(0.0, 0.0), at0.call(span, 0.0), at0.call(span, 0.25), at0.call(0.0, 0.25)]), col.darkened(0.3))


## Attic rafters: posts and a tie beam on both walls.
func _draw_beams(p: float) -> void:
	var wood := Color("241a14").lerp(Color("5e4230"), p)
	var post := 0.28
	for k in range(1, int(W / 2.5) + 1):
		var x := k * 2.5
		if x + post < W:
			draw_colored_polygon(Iso.poly([Vector3(x, 0, 0), Vector3(x + post, 0, 0), Vector3(x + post, 0, H), Vector3(x, 0, H)]), wood)
	for k in range(1, int(D / 2.5) + 1):
		var y := k * 2.5
		if y + post < D:
			draw_colored_polygon(Iso.poly([Vector3(0, y, 0), Vector3(0, y + post, 0), Vector3(0, y + post, H), Vector3(0, y, H)]), wood.darkened(0.2))
	var zt := H * 0.78
	draw_colored_polygon(Iso.poly([Vector3(0, 0, zt), Vector3(W, 0, zt), Vector3(W, 0, zt + 0.22), Vector3(0, 0, zt + 0.22)]), wood)
	draw_colored_polygon(Iso.poly([Vector3(0, 0, zt), Vector3(0, D, zt), Vector3(0, D, zt + 0.22), Vector3(0, 0, zt + 0.22)]), wood.darkened(0.2))


## Haunted → restored mood, over the whole diorama. A painted garden's hedges don't
## fill the room's box, so outdoors the darkening takes the painting's own shape (the
## shell drawn as a near-black mask) and the gold warmth is left out.
func _draw_mood(p: float) -> void:
	if outdoor and (_shell_tex[0] or _shell_tex[1]):
		var dark := 0.5 * (1.0 - p)
		if _shell_tex[0]:
			draw_texture_rect(_shell_tex[0], _bounds, false, Color(0.04, 0.03, 0.12, dark * (1.0 - p if _shell_tex[1] else 1.0)))
		if _shell_tex[1]:
			draw_texture_rect(_shell_tex[1], _bounds, false, Color(0.04, 0.03, 0.12, dark * p))
		return
	var hull := _shell_outline()
	draw_colored_polygon(hull, Color(0.04, 0.03, 0.12, 0.5 * (1.0 - p)))
	draw_colored_polygon(hull, Color(UiTheme.GOLD, 0.06 * p))


## Returns false when there's no shell art yet (placeholder shell is drawn instead).
func _draw_shell_art(p: float) -> bool:
	var haunted := _texture("%s_shell_haunted.png" % room.id)
	# A wall decor choice picks its own restored shell (<room>_shell_restored_<style>.png),
	# falling back to the single <room>_shell_restored.png.
	var restored: Texture2D = null
	var wall = _task_of_kind("wall")
	if wall != null and MansionData.style_count(wall) > 0:
		restored = _texture("%s_shell_restored_%d.png" % [room.id, _style(wall) + 1])
	if restored == null:
		restored = _texture("%s_shell_restored.png" % room.id)
	_shell_tex = [haunted, restored]
	if haunted == null and restored == null:
		return false
	if haunted:
		draw_texture_rect(haunted, _bounds, false, Color(1, 1, 1, 1.0 - p if restored else 1.0))
	if restored:
		draw_texture_rect(restored, _bounds, false, Color(1, 1, 1, p))
	return true


func _draw_item(t: Dictionary) -> void:
	var at := _v3(t.at)
	var sz := _v3(t.size)
	if not _done.has(t.id):
		# Ghostly outline where the item will go.
		var hull := Iso.box_hull(at, sz)
		draw_colored_polygon(hull, Color(0.7, 0.7, 0.85, 0.07))
		hull.append(hull[0])
		draw_polyline(hull, Color(0.75, 0.75, 0.9, 0.22), 2.0)
		return
	var a := _appear_of(t)
	var drop := Vector3(0, 0, (1.0 - a) * 2.5)     # falls in from above
	var tex := _texture("%s_%d.png" % [t.id, _style(t) + 1])
	var r := Iso.bounds(Iso.box_hull(at + drop, sz))
	draw_set_transform_matrix(_xf * _poke_xf(t.id, r))
	if tex:
		draw_texture_rect(tex, r, false, Color(1, 1, 1, minf(1.0, a * 3.0)))
		draw_set_transform_matrix(_xf)
		_draw_poke_glow(t.id, r)
		return
	var col := WOOD
	if MansionData.style_count(t) > 0:
		col = ITEM_STYLES[_style(t)]
	elif t.has("tint"):
		col = Color(t.tint)
	var alpha := minf(1.0, a * 3.0)
	if _hangs(t):   # a chain up to the ceiling, so it reads as hanging
		var top := at + drop + Vector3(sz.x * 0.5, sz.y * 0.5, sz.z)
		draw_line(Iso.to_screen(top), Iso.to_screen(Vector3(top.x, top.y, H)), Color(Color("2a2018"), 0.85 * alpha), 6.0)
	_draw_box(at + drop, sz, col, alpha)
	draw_set_transform_matrix(_xf)
	_draw_poke_glow(t.id, r)


## A decor prop: invisible until its task is done, then drops in after the item.
func _draw_prop(pr: Dictionary) -> void:
	var a := _prop_appear(pr)
	if a <= 0.0:
		return
	var at := _v3(pr.at)
	var sz := _v3(pr.size)
	var drop := Vector3(0, 0, (1.0 - a) * 1.5)
	var alpha := minf(1.0, a * 3.0)
	var tex := _texture(MansionData.prop_art(pr, _style(MansionData.task(pr.task))))
	var r := Iso.bounds(Iso.box_hull(at + drop, sz))
	var poke := _xf * _poke_xf(pr.id, r)
	if tex:
		if pr.get("mirror", false):   # reuse art made for the other wall: flip around the box's centre
			draw_set_transform_matrix(poke * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(2.0 * r.get_center().x, 0)))
		else:
			draw_set_transform_matrix(poke)
		draw_texture_rect(tex, r, false, Color(1, 1, 1, alpha))
		draw_set_transform_matrix(_xf)
		_draw_poke_glow(pr.id, r)
		return
	draw_set_transform_matrix(poke)
	var col := Color(pr.tint) if pr.has("tint") else PROP_WOOD
	if _hangs(pr):
		var top := at + drop + Vector3(sz.x * 0.5, sz.y * 0.5, sz.z)
		draw_line(Iso.to_screen(top), Iso.to_screen(Vector3(top.x, top.y, H)), Color(Color("2a2018"), 0.85 * alpha), 4.0)
	_draw_box(at + drop, sz, col, alpha, false)
	draw_set_transform_matrix(_xf)
	_draw_poke_glow(pr.id, r)


## 0..1: how far a prop has dropped in. Props of a task land one after another.
func _prop_appear(pr: Dictionary) -> float:
	if not _done.has(pr.task) or _appear.get(pr.task, 1.0) <= 0.0:
		return 0.0
	var v: float = _appear.get("props:" + pr.task, 1.0)
	var start: float = pr._k * PROP_STAGGER
	var a := clampf((v - start) / (1.0 - PROP_STAGGER), 0.0, 1.0)
	return 1.0 - pow(1.0 - a, 3.0)   # ease out


## Placeholder furniture: a shaded box (top lightest, right side darkest).
func _draw_box(at: Vector3, sz: Vector3, col: Color, alpha: float = 1.0, outline: bool = true) -> void:
	var x0 := at.x
	var y0 := at.y
	var z0 := at.z
	var x1 := at.x + sz.x
	var y1 := at.y + sz.y
	var z1 := at.z + sz.z
	var left := Iso.poly([Vector3(x0, y1, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x0, y1, z1)])
	var right := Iso.poly([Vector3(x1, y0, z0), Vector3(x1, y1, z0), Vector3(x1, y1, z1), Vector3(x1, y0, z1)])
	var top := Iso.poly([Vector3(x0, y0, z1), Vector3(x1, y0, z1), Vector3(x1, y1, z1), Vector3(x0, y1, z1)])
	draw_colored_polygon(left, Color(col.darkened(0.12), alpha))
	draw_colored_polygon(right, Color(col.darkened(0.38), alpha))
	draw_colored_polygon(top, Color(col.lightened(0.15), alpha))
	if not outline:
		return
	var hull := Iso.box_hull(at, sz)
	hull.append(hull[0])
	draw_polyline(hull, Color(UiTheme.GOLD, 0.8 * alpha), 2.0)


func _draw_clutter(t: Dictionary) -> void:
	var a := 1.0
	if _done.has(t.id):
		if not _appear.has(t.id):
			return
		a = 1.0 - _appear[t.id]
	var at := _v3(t.at)
	var sz := _v3(t.size)
	match t.get("clutter", ""):
		"critters":   # the room's Mischiefs (Kitchen: Crumblins) loafing on the floor
			var kind := str(_mischief.get("kind", "crumblin"))
			for i in 5:
				var c := Iso.to_screen(at + Vector3(fmod(i * 1.7, sz.x), fmod(i * 1.3 + 0.4, sz.y), 0))
				MischiefArt.draw(self, c + Vector2(0, -absf(sin(_t * 3.0 + i)) * 3.0), kind, false, _t + i * 0.7, a, _peek_size(),
						1.0 if i % 2 else -1.0)
		"books":
			var cols := [Color("6b3a3a"), Color("3a4f6b"), Color("4f6b3a"), Color("6b5a3a")]
			for i in 14:
				var bp := at + Vector3(fmod(i * 1.9, sz.x - 0.6), fmod(i * 1.1 + 0.3, sz.y - 0.4), 0)
				_draw_box(bp, Vector3(0.6, 0.4, 0.15), cols[i % cols.size()], a)
		"dust_sheets":   # lumpy sheets over hidden furniture: [fx, fy, fw, fd, h] as fractions of the area
			for s in [[0.05, 0.05, 0.3, 0.26, 1.1], [0.53, 0.07, 0.25, 0.27, 0.8], [0.1, 0.5, 0.33, 0.26, 1.3], [0.6, 0.56, 0.27, 0.29, 0.9]]:
				var bp := at + Vector3(s[0] * sz.x, s[1] * sz.y, 0)
				var bs := Vector3(s[2] * sz.x, s[3] * sz.y, s[4])
				_draw_box(bp, bs, Color("aaa5b8"), a, false)
				draw_colored_polygon(GhostArt._ellipse(Iso.to_screen(bp + Vector3(bs.x * 0.5, bs.y * 0.5, bs.z)),
						Vector2((bs.x + bs.y) * Iso.TILE_W * 0.2, (bs.x + bs.y) * Iso.TILE_H * 0.2)), Color(Color("c4bfd0"), a))
				for f in 3:   # folds hanging down the front faces
					var fx := bp.x + bs.x * (0.25 + f * 0.25)
					draw_line(Iso.to_screen(Vector3(fx, bp.y + bs.y, bs.z * 0.9)), Iso.to_screen(Vector3(fx - 0.1, bp.y + bs.y, 0.05)), Color(0.4, 0.38, 0.48, 0.6 * a), 3.0)
		"toys":   # blocks and balls
			var cols: Array[Color] = [Color("c8553d"), Color("5f7fbf"), Color("e0b84a"), Color("6b8f4e"), Color("b07ab8")]
			for i in 14:
				var tp := at + Vector3(fmod(i * 1.9 + 0.2, sz.x - 0.4), fmod(i * 1.3 + 0.2, sz.y - 0.4), 0)
				if i % 3 == 0:
					draw_circle(Iso.to_screen(tp + Vector3(0.2, 0.2, 0.2)), 15, Color(cols[i % cols.size()], a))
				else:
					_draw_box(tp, Vector3(0.35, 0.35, 0.35), cols[i % cols.size()], a, false)
		"leaves":
			var cols: Array[Color] = [Color("8a5a2e"), Color("b0702e"), Color("6e4a2a"), Color("9a7a3a")]
			for i in 46:
				var c := Iso.to_screen(at + Vector3(_rnd(i, 7) * sz.x, _rnd(i, 8) * sz.y, 0))
				var rot := _rnd(i, 9) * TAU
				var pts := PackedVector2Array()
				for v in [Vector2(-13, 0), Vector2(0, -6), Vector2(13, 0), Vector2(0, 6)]:
					pts.append(c + v.rotated(rot))
				draw_colored_polygon(pts, Color(cols[i % cols.size()], a))
		"vines":   # thorny purple vines over the lawn and up the hedges
			var vine := Color("4b3560")
			for i in 8:
				var pts := PackedVector2Array()
				var y0 := fmod(i * 1.37 + 0.3, sz.y)
				for k in 13:
					var u := k / 12.0
					pts.append(Iso.to_screen(at + Vector3(u * sz.x, clampf(y0 + sin(u * 9.0 + i) * 0.7, 0, sz.y), 0)))
				draw_polyline(pts, Color(vine, a), 7.0)
				for k in range(1, 12, 2):
					draw_circle(pts[k], 6, Color(vine.lightened(0.15), a))
			for i in 9:   # climbing the hedges
				var side_x := i % 2 == 0
				var u := 1.0 + i * 1.1
				var pts := PackedVector2Array()
				for k in 8:
					var z := k * (HEDGE_H + 0.5) / 7.0
					var w := sin(k * 1.4 + i) * 0.25
					pts.append(Iso.to_screen(Vector3(fmod(u, W) + w, 0.02, z) if side_x else Vector3(0.02, fmod(u, D) + w, z)))
				draw_polyline(pts, Color(vine, a), 6.0)
		"crates":   # dusty crates, some stacked
			var spots := [[0.05, 0.1, 2], [0.42, 0.05, 1], [0.75, 0.3, 1], [0.1, 0.62, 2], [0.48, 0.55, 1], [0.78, 0.75, 1]]
			for spot in spots:
				var cp := at + Vector3(spot[0] * sz.x, spot[1] * sz.y, 0)
				_draw_box(cp, Vector3(0.9, 0.9, 0.8), Color("6e5440"), a, false)
				if spot[2] == 2:
					_draw_box(cp + Vector3(0.1, 0.1, 0.8), Vector3(0.7, 0.7, 0.6), Color("7d6450"), a, false)
		"streamers":   # faded party streamers and limp balloons from the last ball
			var cols: Array[Color] = [Color("b88a9a"), Color("8aa0b8"), Color("b8b07a"), Color("9ab88a")]
			for i in 7:   # long ribbons lying in loose loops
				var pts := PackedVector2Array()
				var x0 := _rnd(i, 10) * (sz.x - 3.0)
				var y0 := 0.6 + _rnd(i, 11) * (sz.y - 1.2)
				for k in 16:
					var u := k / 15.0
					pts.append(Iso.to_screen(at + Vector3(x0 + u * 3.0, y0 + sin(u * 3.2 + i) * 0.5, 0)))
				draw_polyline(pts, Color(cols[i % cols.size()], 0.7 * a), 12.0)
				draw_polyline(pts, Color(1, 1, 1, 0.15 * a), 3.0)
			for i in 40:   # old confetti
				var c := Iso.to_screen(at + Vector3(_rnd(i, 12) * sz.x, _rnd(i, 13) * sz.y, 0))
				draw_rect(Rect2(c, Vector2(7, 5)), Color(cols[i % cols.size()], 0.7 * a))
			for i in 5:
				var bc := Iso.to_screen(at + Vector3(_rnd(i, 14) * sz.x, _rnd(i, 15) * sz.y, 0.15))
				var col: Color = cols[(i + 1) % cols.size()]
				draw_circle(bc, 15, Color(col.darkened(0.1), a))
				draw_circle(bc + Vector2(-5, -5), 4, Color(1, 1, 1, 0.35 * a))
				draw_colored_polygon(PackedVector2Array([bc + Vector2(-4, 18), bc + Vector2(4, 18), bc + Vector2(0, 13)]), Color(col.darkened(0.3), a))


func _draw_cobwebs() -> void:
	var t = null
	for task in room.tasks:
		if task.get("clutter", "") == "cobwebs":
			t = task
	if t == null:
		return
	var a := 1.0
	if _done.has(t.id):
		if not _appear.has(t.id):
			return
		a = 1.0 - _appear[t.id]
	var web := Color(0.85, 0.85, 0.92, 0.45 * a)
	# Webs in the three top corners, drawn on the wall planes.
	_web(Vector3(0, 0, H), [Vector3(1, 0, 0), Vector3(0, 1, 0)], web)
	_web(Vector3(W, 0, H), [Vector3(-1, 0, 0)], web)
	_web(Vector3(0, D, H), [Vector3(0, -1, 0)], web)


func _web(corner: Vector3, dirs: Array, col: Color) -> void:
	for dir in dirs:
		var fan := []
		for k in 5:
			var ang := k * PI / 8.0
			var tip: Vector3 = corner + dir * cos(ang) * 1.8 + Vector3(0, 0, -sin(ang) * 1.8)
			draw_line(Iso.to_screen(corner), Iso.to_screen(tip), col, 2.0)
			fan.append(tip)
		for ring in [0.45, 0.75, 1.0]:
			var pts := PackedVector2Array()
			for tip in fan:
				pts.append(Iso.to_screen(corner.lerp(tip, ring)))
			draw_polyline(pts, col, 1.5)


func _draw_guests() -> void:
	if _guests.is_empty() or _guests_alpha <= 0.0:
		return
	var n := _guests.size()
	var ring := minf(W, D) * 0.26
	var spots := []
	for i in n:
		var ang := _t * 0.45 + TAU * i / n
		var p3 := Vector3(W * 0.5 + cos(ang) * ring, D * 0.5 + sin(ang) * ring, 1.3 + _guests_rise * 6.0)
		spots.append([Iso.to_screen(p3) + Vector2(0, sin(_t * 3.0 + i) * 10.0), _guests[i]])
	spots.sort_custom(func(a, b): return a[0].y < b[0].y)
	for s in spots:
		GhostArt.draw(self, s[0], 0.75, false, 0.9 * _guests_alpha, s[1], "gold")


func _draw_wisp() -> void:
	if photo:
		return
	var bob := sin(_t * 2.6) * 8.0 - _wisp_hop * 40.0
	var pos := _wisp + Vector2(0, bob)
	GhostArt.draw(self, pos, 0.42 + _wisp_hop * 0.06, true, 0.95)
	if _bubble_alpha > 0.0:
		var font := ThemeDB.fallback_font
		var fs := 26
		var lines := _wrap(_bubble, font, fs, 560.0)
		var w := 0.0
		for line in lines:
			w = maxf(w, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		w += 36
		var h := 52.0 + 30.0 * (lines.size() - 1)
		var r := Rect2(pos + Vector2(-w / 2, -68 - h), Vector2(w, h))
		var box := StyleBoxFlat.new()
		box.bg_color = Color(1, 1, 1, 0.95 * _bubble_alpha)
		box.set_corner_radius_all(18)
		draw_style_box(box, r)
		for i in lines.size():
			draw_string(font, r.position + Vector2(18, 35 + 30 * i), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(UiTheme.DARK, _bubble_alpha))


# ---------- helpers ----------

## Items, visible props and clutter in back-to-front order. Flat things (rugs, debris) go first.
func _draw_order() -> Array:
	var items := []
	for t in room.tasks:
		if t.has("at"):
			items.append(t)
	for pr in _props:
		if _done.has(pr.task):
			items.append(pr)
	items.append_array(_hob_boxes())
	var flat := items.filter(func(t): return _is_flat(t))
	var solid := items.filter(func(t): return not _is_flat(t))
	# Topological sort on "behind" (n is small): repeatedly take a box nothing else is behind.
	# Only boxes whose outlines overlap on screen constrain each other; a rare cycle is
	# broken by the box nearest the back corner.
	var placed := []
	var left := solid.duplicate()
	while not left.is_empty():
		var pick := -1
		for i in left.size():
			var free := true
			var ai := _v3(left[i].at)
			var si := _v3(left[i].size)
			for j in left.size():
				if i == j:
					continue
				var aj := _v3(left[j].at)
				var sj := _v3(left[j].size)
				if Iso.hulls_overlap(aj, sj, ai, si) and Iso.behind(aj, sj, ai, si) == true:
					free = false
					break
			if free:
				pick = i
				break
		if pick < 0:
			pick = 0
			var best := INF
			for i in left.size():
				var c := _v3(left[i].at) + _v3(left[i].size) * 0.5
				if c.x + c.y + c.z < best:
					best = c.x + c.y + c.z
					pick = i
		placed.append(left[pick])
		left.remove_at(pick)
	return flat + placed


## Soft shadows on the floor under hanging lights, so they read as up in the air.
func _draw_hanging_shadows() -> void:
	var lights := []
	for t in room.tasks:
		if t.get("kind", "item") == "item" and t.has("at") and _done.has(t.id) and _hangs(t):
			lights.append([t, minf(1.0, _appear_of(t) * 2.0)])
	for pr in _props:
		if _done.has(pr.task) and _hangs(pr):
			lights.append([pr, _prop_appear(pr)])
	for l in lights:
		var at := _v3(l[0].at)
		var sz := _v3(l[0].size)
		var a: float = l[1]
		var c := Iso.to_screen(Vector3(at.x + sz.x * 0.5, at.y + sz.y * 0.5, 0))
		var r := Vector2(Iso.TILE_W, Iso.TILE_H) * (sz.x + sz.y) * 0.3
		# Stacked rings fade out to the rim, so it reads as soft light, not a grey disc
		# (it shows on pale rugs too).
		for k in SHADOW_RINGS:
			var s := 1.0 - float(k) / SHADOW_RINGS * 0.7
			draw_colored_polygon(GhostArt._ellipse(c, r * s), Color(0, 0, 0, 0.22 / SHADOW_RINGS * 0.75 * a))
		draw_colored_polygon(GhostArt._ellipse(c, r * 0.55), Color(UiTheme.GOLD, 0.11 * a))


## Hanging from the ceiling: raised, not against a wall, and named like a light
## (props are also checked by the name of the art they reuse).
func _hangs(t: Dictionary) -> bool:
	var at := _v3(t.at)
	if at.z <= 0.0 or at.x <= 0.0 or at.y <= 0.0:
		return false
	var names := [t.id as String, str(t.get("art", ""))]
	if not ["chandelier", "lamp", "lantern", "mobile"].any(func(w: String): return names.any(func(n: String): return n.contains(w))):
		return false
	var others: Array = room.tasks.filter(func(o): return o.get("kind", "item") == "item" and o.has("at"))
	others.append_array(_props)
	for o in others:   # a lamp standing on a desk doesn't hang
		if o.id != t.id:
			var oat := _v3(o.at)
			var osz := _v3(o.size)
			if is_equal_approx(oat.z + osz.z, at.z) and at.x >= oat.x and at.x < oat.x + osz.x and at.y >= oat.y and at.y < oat.y + osz.y:
				return false
	return true


## Stable pseudo-random 0..1 for scattering clutter (same every frame).
static func _rnd(i: int, k: int) -> float:
	return fposmod(sin(i * 12.9898 + k * 78.233) * 43758.5453, 1.0)


func _is_flat(t: Dictionary) -> bool:
	return t.get("kind", "item") == "remove" or (_v3(t.at).z == 0.0 and _v3(t.size).z <= 0.1)


func _task_outline(t: Dictionary) -> PackedVector2Array:
	match t.get("kind", "item"):
		"wall":
			return Iso.poly([Vector3(W, 0, 0), Vector3(W, 0, H), Vector3(0, 0, H), Vector3(0, D, H), Vector3(0, D, 0), Vector3(0, 0, 0)])
		"floor":
			return Iso.poly([Vector3(0, 0, 0), Vector3(W, 0, 0), Vector3(W, D, 0), Vector3(0, D, 0)])
	if not t.has("at"):
		return PackedVector2Array()
	return Iso.box_hull(_v3(t.at), _v3(t.size))


func _shell_outline() -> PackedVector2Array:
	return Iso.poly([Vector3(0, D, H), Vector3(0, 0, H), Vector3(W, 0, H), Vector3(W, 0, -SLAB),
			Vector3(W, D, -SLAB), Vector3(0, D, -SLAB)])


func _v3(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _style(t: Dictionary) -> int:
	return clampi(int(_decor.get(t.id, 0)), 0, maxi(0, MansionData.style_count(t) - 1))


func _appear_of(t) -> float:
	if t == null:
		return 1.0
	return _appear.get(t.id, 1.0)


func _is_done_kind(kind: String) -> bool:
	var t = _task_of_kind(kind)
	return t != null and _done.has(t.id)


func _task_of_kind(kind: String):
	for t in room.tasks:
		if t.get("kind", "item") == kind:
			return t
	return null


func _texture(file: String) -> Texture2D:
	var path := ART_DIR + file
	if not _textures.has(path):
		_textures[path] = load(path) if ResourceLoader.exists(path) else null
	return _textures[path]

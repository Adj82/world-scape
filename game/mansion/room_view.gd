class_name RoomView
extends Control
## One room as an isometric diorama (Iso camera), drawn from rooms.json and
## GameState progress. Handles its own camera (drag to pan, pinch/wheel to
## zoom), depth-sorted items, the "item restored" moment and Wisp.
##
## Art hooks (docs/ART_STYLE.md): if these PNGs exist they replace placeholders:
##   assets/art/rooms/<task_id>_<style+1>.png   drawn over the item's box outline
##   assets/art/rooms/<room>_shell_haunted.png / <room>_shell_restored.png
##                                              drawn over the room shell, crossfaded by progress

signal task_tapped(task_id: String)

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
const ITEM_STYLES: Array[Color] = [Color("9c6b43"), Color("c8553d"), Color("5f7fbf")]
const WALL_STYLES: Array[Color] = [Color("6b4e71"), Color("3f6b5e"), Color("8a5a44")]

var room: Dictionary
var room_index := 0
var W := 10.0
var D := 10.0
var H := 4.5

var _done: Dictionary = {}
var _decor: Dictionary = {}
var _freed := false
var _progress_shown := 0.0
var _appear: Dictionary = {}       # task_id -> 0..1 while animating
var _ghost_alpha := 1.0
var _t := 0.0
var _textures: Dictionary = {}
var _particles: Array = []         # {p, v, life, max, col, r} in world px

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
	_bounds = Iso.bounds(Iso.poly([
		Vector3(0, 0, H), Vector3(W, 0, H), Vector3(0, D, H),
		Vector3(W, D, -SLAB), Vector3(W, 0, -SLAB), Vector3(0, D, -SLAB)]))
	_cam = _bounds.get_center()
	_wisp_home = Iso.to_screen(Vector3(W * 0.82, D * 0.92, 1.6))
	_wisp = _wisp_home
	refresh(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and not room.is_empty():
		_fit = minf(size.x / _bounds.size.x, size.y / _bounds.size.y) * 0.96
		_clamp_cam()


## Re-reads progress. With animate, the haunted tint eases to the new value.
func refresh(animate: bool = true) -> void:
	_done = GameState.completed_tasks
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
	focus_on(focus, FOCUS_ZOOM)
	await get_tree().create_timer(0.45).timeout
	_appear[task_id] = 0.0
	var tw := create_tween()
	tw.tween_method(func(v: float):
		_appear[task_id] = v
		queue_redraw(), 0.0, 1.0, 0.75).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): _appear.erase(task_id))
	await get_tree().create_timer(0.3).timeout
	_burst(t)
	_wisp_react(focus)
	await get_tree().create_timer(1.3).timeout


func reset_camera() -> void:
	focus_on(_bounds.get_center(), 1.0)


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


func _wisp_react(target: Vector2) -> void:
	var lines: Array = MansionData.data().get("wisp_cheers", ["Mrrow!"])
	_bubble = lines[randi() % lines.size()]
	var spot := target + Vector2(90, -80)
	var tw := create_tween()
	tw.tween_property(self, "_wisp", spot, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(self, "_bubble_alpha", 1.0, 0.3).set_delay(0.4)
	tw.tween_property(self, "_wisp_hop", 1.0, 0.35).set_trans(Tween.TRANS_SINE)
	tw.tween_property(self, "_wisp_hop", 0.0, 0.25)
	tw.tween_interval(1.0)
	tw.tween_property(self, "_bubble_alpha", 0.0, 0.3)
	tw.tween_property(self, "_wisp", _wisp_home, 0.8).set_trans(Tween.TRANS_SINE)


func _burst(t: Dictionary) -> void:
	var outline := _task_outline(t)
	var area := Iso.bounds(outline) if outline.size() > 0 else Rect2(_task_focus(t) - Vector2(150, 100), Vector2(300, 200))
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
	for p in _particles:
		p.life += delta
		p.p += p.v * delta
		p.v.y += 90.0 * delta
	_particles = _particles.filter(func(p): return p.life < p.max)
	queue_redraw()   # ghosts bob, Wisp floats, particles fly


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
	var order := _draw_order()
	for i in range(order.size() - 1, -1, -1):
		var t: Dictionary = order[i]
		var outline := _task_outline(t)
		if outline.size() >= 3 and Geometry2D.is_point_in_polygon(p, outline):
			task_tapped.emit(t.id)
			return
	# Walls and floor last (they're behind everything).
	for kind in ["wall", "floor"]:
		var t = _task_of_kind(kind)
		if t and Geometry2D.is_point_in_polygon(p, _task_outline(t)):
			task_tapped.emit(t.id)
			return


# ---------- drawing ----------

func _draw() -> void:
	if room.is_empty():
		return
	draw_set_transform(size / 2.0 - _cam * _fit * _zoom, 0.0, Vector2.ONE * _fit * _zoom)
	var p := _progress_shown
	if not _draw_shell_art(p):
		_draw_floor()
		_draw_walls(p)
	_draw_cobwebs()
	for t in _draw_order():
		match t.get("kind", "item"):
			"item":
				_draw_item(t)
			"remove":
				_draw_clutter(t)
	# Haunted → restored mood, over the whole diorama.
	var hull := _shell_outline()
	draw_colored_polygon(hull, Color(0.04, 0.03, 0.12, 0.5 * (1.0 - p)))
	draw_colored_polygon(hull, Color(UiTheme.GOLD, 0.06 * p))
	if _ghost_alpha > 0.0 and room.has("ghost_pos"):
		var gp := Iso.to_screen(_v3(room.ghost_pos)) + Vector2(0, sin(_t * 2.0) * 12.0)
		GhostArt.draw(self, gp, 0.7, false, 0.85 * _ghost_alpha)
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


## Returns false when there's no shell art yet (placeholder shell is drawn instead).
func _draw_shell_art(p: float) -> bool:
	var haunted := _texture("%s_shell_haunted.png" % room.id)
	var restored := _texture("%s_shell_restored.png" % room.id)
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
	if tex:
		var r := Iso.bounds(Iso.box_hull(at + drop, sz))
		draw_texture_rect(tex, r, false, Color(1, 1, 1, minf(1.0, a * 3.0)))
		return
	var col := ITEM_STYLES[_style(t)] if MansionData.style_count(t) > 0 else WOOD
	_draw_box(at + drop, sz, col, minf(1.0, a * 3.0))


## Placeholder furniture: a shaded box (top lightest, right side darkest).
func _draw_box(at: Vector3, sz: Vector3, col: Color, alpha: float = 1.0) -> void:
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
		"critters":
			for i in 5:
				var c := Iso.to_screen(at + Vector3(fmod(i * 1.7, sz.x), fmod(i * 1.3 + 0.4, sz.y), 0))
				draw_circle(c, 16, Color(0.15, 0.12, 0.15, a))
				draw_circle(c + Vector2(12, -5), 3, Color(1, 0.3, 0.3, a))
				draw_line(c + Vector2(-16, 4), c + Vector2(-36, 12), Color(0.15, 0.12, 0.15, a), 3.0)
		"books":
			var cols := [Color("6b3a3a"), Color("3a4f6b"), Color("4f6b3a"), Color("6b5a3a")]
			for i in 14:
				var bp := at + Vector3(fmod(i * 1.9, sz.x - 0.6), fmod(i * 1.1 + 0.3, sz.y - 0.4), 0)
				_draw_box(bp, Vector3(0.6, 0.4, 0.15), cols[i % cols.size()], a)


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


func _draw_wisp() -> void:
	var bob := sin(_t * 2.6) * 8.0 - _wisp_hop * 40.0
	var pos := _wisp + Vector2(0, bob)
	GhostArt.draw(self, pos, 0.42 + _wisp_hop * 0.06, true, 0.95)
	if _bubble_alpha > 0.0:
		var font := ThemeDB.fallback_font
		var fs := 26
		var w := font.get_string_size(_bubble, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 36
		var r := Rect2(pos + Vector2(-w / 2, -120), Vector2(w, 52))
		var box := StyleBoxFlat.new()
		box.bg_color = Color(1, 1, 1, 0.95 * _bubble_alpha)
		box.set_corner_radius_all(18)
		draw_style_box(box, r)
		draw_string(font, r.position + Vector2(18, 35), _bubble, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(UiTheme.DARK, _bubble_alpha))


# ---------- helpers ----------

## Items and clutter in back-to-front order. Flat things (rugs, debris) go first.
func _draw_order() -> Array:
	var items := []
	for t in room.tasks:
		if t.has("at"):
			items.append(t)
	var flat := items.filter(func(t): return _is_flat(t))
	var solid := items.filter(func(t): return not _is_flat(t))
	# Topological sort on "behind" (n is small): repeatedly take a box nothing else is behind.
	var placed := []
	var left := solid.duplicate()
	while not left.is_empty():
		var pick := 0
		for i in left.size():
			var free := true
			for j in left.size():
				if i != j and Iso.behind(_v3(left[j].at), _v3(left[j].size), _v3(left[i].at), _v3(left[i].size)) == true:
					free = false
					break
			if free:
				pick = i
				break
		placed.append(left[pick])
		left.remove_at(pick)
	return flat + placed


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

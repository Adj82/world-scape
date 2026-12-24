class_name RoomView
extends Control
## Draws one room of the dollhouse from rooms.json + GameState progress.
## Placeholder art is drawn in code; a PNG at
## assets/art/rooms/<task_id>_<style+1>.png replaces an item's placeholder.

signal task_tapped(task_id: String)

const SIZE := MansionData.ROOM_SIZE
const FLOOR_Y := 720.0
const ART_DIR := "res://assets/art/rooms/"

const HAUNTED_WALL := Color("3a3350")
const RESTORED_WALL := Color("8a6a52")
const HAUNTED_FLOOR := Color("2e2633")
const CLEAN_FLOOR := Color("7a5a3a")
const WOOD := Color("9c6b43")
const ITEM_STYLES: Array[Color] = [Color("9c6b43"), Color("c8553d"), Color("5f7fbf")]
const WALL_STYLES: Array[Color] = [Color("6b4e71"), Color("3f6b5e"), Color("8a5a44")]
const FRAME := Color("120d18")

var room: Dictionary
var room_index := 0

var _done: Dictionary = {}
var _decor: Dictionary = {}
var _unlocked := true
var _freed := false
var _progress_shown := 0.0
var _appear: Dictionary = {}       # task_id -> 0..1 while animating
var _ghost_alpha := 1.0
var _t := 0.0
var _textures: Dictionary = {}     # path -> Texture2D or null


func _init() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_PASS   # let drags reach the mansion view


func setup(p_room: Dictionary, p_index: int) -> void:
	room = p_room
	room_index = p_index
	refresh(false)


## Re-reads progress. With animate, the haunted tint eases to the new value.
func refresh(animate: bool = true) -> void:
	_done = GameState.completed_tasks
	_decor = GameState.decor_choices
	_unlocked = MansionData.is_room_unlocked(room_index, _done)
	var was_freed := _freed
	_freed = MansionData.is_room_complete(room, _done)
	var target := MansionData.room_progress(room, _done)
	if animate:
		create_tween().tween_property(self, "_progress_shown", target, 0.8)
		if _freed and not was_freed:
			create_tween().tween_property(self, "_ghost_alpha", 0.0, 2.0)
	else:
		_progress_shown = target
		_ghost_alpha = 0.0 if _freed else 1.0
	queue_redraw()


## Fade/scale a just-completed task in (or clutter out), with a burst of sparkles.
func play_appear(task_id: String) -> void:
	_sparkle(MansionData.task(task_id))
	_appear[task_id] = 0.0
	var tw := create_tween()
	tw.tween_method(func(v: float):
		_appear[task_id] = v
		queue_redraw(), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): _appear.erase(task_id))


func _process(delta: float) -> void:
	if _ghost_alpha > 0.0:
		_t += delta
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed):
		return
	if not _unlocked:
		return
	var tasks: Array = room.tasks
	for i in range(tasks.size() - 1, -1, -1):
		var t: Dictionary = tasks[i]
		if t.has("pos") and _rect(t).has_point(event.position):
			task_tapped.emit(t.id)
			return


# ---------- drawing ----------

func _draw() -> void:
	var p := _progress_shown
	_draw_wall(p)
	_draw_floor()
	for t in room.tasks:
		match t.get("kind", "item"):
			"item":
				_draw_item(t)
			"remove":
				_draw_clutter(t)
	# Haunted → restored mood.
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.04, 0.03, 0.12, 0.55 * (1.0 - p)))
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(UiTheme.GOLD, 0.07 * p))
	if _ghost_alpha > 0.0 and room.has("ghost_pos"):
		var gp := Vector2(room.ghost_pos[0], room.ghost_pos[1] + sin(_t * 2.0) * 12.0)
		GhostArt.draw(self, gp, 0.9, false, 0.85 * _ghost_alpha)
	if not _unlocked:
		_draw_locked()
	draw_rect(Rect2(Vector2.ZERO, SIZE), FRAME, false, 16.0)


func _draw_wall(p: float) -> void:
	var wall_task = _task_of_kind("wall")
	var col := HAUNTED_WALL.lerp(RESTORED_WALL, p)
	if wall_task and _done.has(wall_task.id):
		col = HAUNTED_WALL.lerp(WALL_STYLES[_style(wall_task)], _appear_of(wall_task.id))
	draw_rect(Rect2(0, 0, SIZE.x, FLOOR_Y), col)
	# Wallpaper stripes, or cracks while haunted.
	if wall_task and _done.has(wall_task.id):
		for x in range(0, int(SIZE.x), 80):
			draw_rect(Rect2(x, 0, 24, FLOOR_Y), Color(1, 1, 1, 0.06))
	elif p < 0.5:
		draw_polyline(PackedVector2Array([Vector2(520, 0), Vector2(560, 120), Vector2(530, 200), Vector2(590, 330)]), Color(0, 0, 0, 0.35), 4.0)
		draw_polyline(PackedVector2Array([Vector2(1450, 300), Vector2(1400, 380), Vector2(1430, 470)]), Color(0, 0, 0, 0.35), 4.0)
	draw_rect(Rect2(0, FLOOR_Y - 24, SIZE.x, 24), col.darkened(0.35))   # skirting board


func _draw_floor() -> void:
	var floor_task = _task_of_kind("floor")
	var clean := floor_task != null and _done.has(floor_task.id)
	var a := _appear_of(floor_task.id) if clean else 0.0
	var col := HAUNTED_FLOOR.lerp(CLEAN_FLOOR, a)
	draw_rect(Rect2(0, FLOOR_Y, SIZE.x, SIZE.y - FLOOR_Y), col)
	for y in range(int(FLOOR_Y) + 45, int(SIZE.y), 45):
		draw_line(Vector2(0, y), Vector2(SIZE.x, y), col.darkened(0.25), 2.0)
	if a < 1.0:   # dust and debris
		var dust := Color(0.6, 0.55, 0.5, 0.35 * (1.0 - a))
		for i in 18:
			draw_circle(Vector2(fmod(i * 397.0, SIZE.x), FLOOR_Y + 20 + fmod(i * 53.0, 150.0)), 6 + i % 4 * 3, dust)


func _draw_item(t: Dictionary) -> void:
	var r := _rect(t)
	if not _done.has(t.id):
		# Faint outline where the item will go.
		draw_rect(r, Color(0.7, 0.7, 0.8, 0.08))
		draw_rect(r, Color(0.7, 0.7, 0.8, 0.25), false, 3.0)
		return
	var a := _appear_of(t.id)
	r = r.grow(-(1.0 - a) * minf(r.size.x, r.size.y) * 0.3)
	var style := _style(t)
	var tex := _texture("%s_%d.png" % [t.id, style + 1])
	if tex:
		draw_texture_rect(tex, r, false, Color(1, 1, 1, a))
		return
	var col := ITEM_STYLES[style] if MansionData.style_count(t) > 0 else WOOD
	draw_rect(r, Color(col, a))
	draw_rect(r, Color(UiTheme.GOLD, a), false, 4.0)
	# Placeholder label, wrapped to fit the item's box.
	var font := ThemeDB.fallback_font
	var fs := 22 if r.size.x >= 150 else (16 if r.size.x >= 100 else 12)
	var w := r.size.x - 12.0
	var text_h := font.get_multiline_string_size(t.name, HORIZONTAL_ALIGNMENT_CENTER, w, fs).y
	var top := r.get_center().y - text_h / 2.0 + font.get_ascent(fs)
	draw_multiline_string(font, Vector2(r.position.x + 6, top), t.name, HORIZONTAL_ALIGNMENT_CENTER, w, fs, -1, Color(1, 1, 1, a))


func _draw_clutter(t: Dictionary) -> void:
	var a := 1.0
	if _done.has(t.id):
		if not _appear.has(t.id):
			return
		a = 1.0 - _appear[t.id]
	var r := _rect(t)
	if "cobweb" in t.id:
		var web := Color(0.85, 0.85, 0.9, 0.45 * a)
		for corner in [r.position, Vector2(r.end.x, r.position.y)]:
			var dir := 1.0 if corner.x == r.position.x else -1.0
			for k in range(1, 5):
				var rr := k * 55.0
				draw_line(corner + Vector2(dir * rr, 0), corner + Vector2(0, rr), web, 2.0)
			for ang in [0.15, 0.6, 1.05, 1.45]:
				draw_line(corner, corner + Vector2(dir * cos(ang), sin(ang)) * 240.0, web, 2.0)
		for i in 6:
			var c := r.position + Vector2(260 + i * 190, 40 + (i % 3) * 60)
			draw_arc(c, 40, 0, PI, 10, web, 2.0)
	elif "rats" in t.id:   # critters
		for i in 4:
			var c := r.position + Vector2(40 + i * 85, r.size.y * 0.6 + (i % 2) * 15)
			draw_circle(c, 18, Color(0.15, 0.12, 0.15, a))
			draw_circle(c + Vector2(14, -6), 3, Color(1, 0.3, 0.3, a))
			draw_line(c + Vector2(-18, 4), c + Vector2(-40, 12), Color(0.15, 0.12, 0.15, a), 3.0)
	else:   # scattered books / debris
		var cols := [Color("6b3a3a"), Color("3a4f6b"), Color("4f6b3a"), Color("6b5a3a")]
		for i in 14:
			var x := r.position.x + fmod(i * 197.0, r.size.x - 90)
			var y := r.position.y + fmod(i * 37.0, r.size.y - 30)
			draw_rect(Rect2(x, y, 70 + (i % 3) * 12, 22), Color(cols[i % cols.size()], a))
			draw_rect(Rect2(x, y, 70 + (i % 3) * 12, 22), Color(0, 0, 0, 0.4 * a), false, 2.0)


func _draw_locked() -> void:
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.03, 0.02, 0.06, 0.85))
	var fog := Color(0.55, 0.5, 0.7, 0.08)
	for i in 10:
		draw_circle(Vector2(fmod(i * 331.0, SIZE.x), 200 + fmod(i * 211.0, 600.0)), 160, fog)
	var prev: Dictionary = MansionData.rooms()[room_index - 1]
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(0, SIZE.y / 2 - 20), room.name, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, 64, UiTheme.GOLD)
	draw_string(font, Vector2(0, SIZE.y / 2 + 50), "Restore the %s to unlock" % prev.name, HORIZONTAL_ALIGNMENT_CENTER, SIZE.x, 36, Color(1, 1, 1, 0.8))


func _sparkle(t: Dictionary) -> void:
	var area := Rect2(Vector2.ZERO, SIZE)
	if t.has("pos"):
		area = _rect(t)
	elif t.get("kind", "") == "floor":
		area = Rect2(0, FLOOR_Y, SIZE.x, SIZE.y - FLOOR_Y)
	var p := CPUParticles2D.new()
	p.position = area.get_center()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = area.size / 2.0
	p.amount = clampi(int(area.get_area() / 4000.0), 24, 90)
	p.one_shot = true
	p.explosiveness = 0.85
	p.lifetime = 1.1
	p.direction = Vector2.UP
	p.spread = 60.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 140.0
	p.gravity = Vector2(0, 60)
	p.scale_amount_min = 5.0
	p.scale_amount_max = 11.0
	p.color = UiTheme.GOLD
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	add_child(p)
	p.emitting = true
	get_tree().create_timer(p.lifetime + 0.2).timeout.connect(p.queue_free)


# ---------- helpers ----------

func _rect(t: Dictionary) -> Rect2:
	var p: Array = t.pos
	return Rect2(p[0], p[1], p[2], p[3])


func _style(t: Dictionary) -> int:
	return clampi(int(_decor.get(t.id, 0)), 0, maxi(0, MansionData.style_count(t) - 1))


func _appear_of(task_id: String) -> float:
	return _appear.get(task_id, 1.0)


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

extends Control
## The mansion (GDD §8.2), the game's hub screen: a side-scrolling dollhouse
## of rooms with the currency bar, Tasks and Play buttons.
## Story beats (intro, greetings, ghost freed) are driven from here and
## remembered with GameState flags.

const ROOM_Y := 140.0
const ROOM_GAP := 120.0
const DRAG_THRESHOLD := 24.0

var _rooms: Array = []
var _room_views: Array[RoomView] = []
var _current := 0
var _busy := false             # a story/task sequence is running

var _strip: Control
var _stars_label: Label
var _coins_label: Label
var _room_label: Label
var _progress_label: Label
var _left_btn: Button
var _right_btn: Button
var _toast: Label
var _toast_tween: Tween

var _drag_start := Vector2.ZERO
var _drag_origin_x := 0.0
var _dragging := false
var _drag_moved := false


func _ready() -> void:
	_rooms = MansionData.rooms()
	_build_ui()
	_current = MansionData.current_room_index(GameState.completed_tasks)
	_strip.position.x = _strip_x(_current)
	_update_hud()
	GameState.currency_changed.connect(func(_s, _c): _update_hud())
	_story_on_enter.call_deferred()


# ---------- story ----------

func _story_on_enter() -> void:
	_busy = true
	if not GameState.has_flag("intro_seen"):
		await DialoguePopup.play(self, MansionData.intro()).closed
		GameState.set_flag("intro_seen")
	await _greet(_current)
	_busy = false


func _greet(index: int) -> void:
	var room: Dictionary = _rooms[index]
	var flag: String = "greeted_" + room.id
	if GameState.has_flag(flag) or not MansionData.is_room_unlocked(index, GameState.completed_tasks):
		return
	if MansionData.is_room_complete(room, GameState.completed_tasks):
		return
	await DialoguePopup.play(self, room.get("greeting", [])).closed
	GameState.set_flag(flag)


# ---------- tasks ----------

func _open_tasks() -> void:
	if _busy:
		return
	if not MansionData.is_room_unlocked(_current, GameState.completed_tasks):
		_show_toast("This room is still locked")
		return
	TaskPanel.open(self, _rooms[_current], _do_task, _pick_style)


func _do_task(task_id: String) -> void:
	var t := MansionData.task(task_id)
	if not MansionData.is_task_available(t, GameState.completed_tasks):
		return
	if not GameState.complete_task(task_id, MansionData.cost(t)):
		_show_toast("Not enough ★: play a puzzle!")
		return
	_busy = true
	var view := _room_views[_current]
	view.refresh()
	view.play_appear(task_id)
	Audio.play("sparkle")
	_update_hud()

	if MansionData.style_count(t) > 0:
		await get_tree().create_timer(0.8).timeout
		await DecorPicker.open(self, t, view.queue_redraw).closed

	var room: Dictionary = _rooms[_current]
	if MansionData.is_room_complete(room, GameState.completed_tasks):
		await _room_completed(_current)
	_busy = false


func _room_completed(index: int) -> void:
	Audio.play("ghost")
	await get_tree().create_timer(1.6).timeout     # let the ghost fade out
	await DialoguePopup.play(self, _rooms[index].get("freed", [])).closed
	for v in _room_views:
		v.refresh()
	if index + 1 < _rooms.size():
		_go_to(index + 1)
		await get_tree().create_timer(0.6).timeout
		await _greet(index + 1)
	_update_hud()


func _pick_style(task_id: String) -> void:
	DecorPicker.open(self, MansionData.task(task_id), _room_views[_current].queue_redraw)


func _on_room_tapped(task_id: String) -> void:
	if _busy or _drag_moved:
		return
	var t := MansionData.task(task_id)
	if GameState.is_task_done(task_id) and MansionData.style_count(t) > 0:
		_pick_style(task_id)
	elif not GameState.is_task_done(task_id):
		_open_tasks()


# ---------- camera ----------

func _strip_x(index: int) -> float:
	var room_x := (get_viewport_rect().size.x - RoomView.SIZE.x) / 2.0
	return room_x - index * (RoomView.SIZE.x + ROOM_GAP)


func _go_to(index: int) -> void:
	_current = clampi(index, 0, _rooms.size() - 1)
	create_tween().tween_property(_strip, "position:x", _strip_x(_current), 0.45) \
			.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_update_hud()


func _gui_input(event: InputEvent) -> void:
	if _busy:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging = true
			_drag_moved = false
			_drag_start = event.position
			_drag_origin_x = _strip.position.x
		elif _dragging:
			_dragging = false
			var dx: float = event.position.x - _drag_start.x
			if dx < -200:
				_go_to(_current + 1)
			elif dx > 200:
				_go_to(_current - 1)
			else:
				_go_to(_current)
	elif event is InputEventMouseMotion and _dragging:
		var dx: float = event.position.x - _drag_start.x
		if absf(dx) > DRAG_THRESHOLD:
			_drag_moved = true
		if _drag_moved:
			_strip.position.x = _drag_origin_x + dx


# ---------- HUD ----------

func _update_hud() -> void:
	_stars_label.text = "★ %d" % GameState.stars
	_coins_label.text = "%d coins" % GameState.coins
	var room: Dictionary = _rooms[_current]
	_room_label.text = "%s · %s" % [room.name, room.ghost]
	var done := GameState.completed_tasks
	if not MansionData.is_room_unlocked(_current, done):
		_progress_label.text = "Locked"
	elif MansionData.is_room_complete(room, done):
		_progress_label.text = "Restored! Ghost at peace"
	else:
		_progress_label.text = "%d%% restored" % roundi(MansionData.room_progress(room, done) * 100.0)
	_left_btn.disabled = _current == 0
	_right_btn.disabled = _current == _rooms.size() - 1


func _show_toast(text: String) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.4)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.4)


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true

	var bg := ColorRect.new()
	bg.color = UiTheme.DARK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	_strip = Control.new()
	_strip.position.y = ROOM_Y
	_strip.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_strip)
	for i in _rooms.size():
		var v := RoomView.new()
		v.position.x = i * (RoomView.SIZE.x + ROOM_GAP)
		v.setup(_rooms[i], i)
		v.task_tapped.connect(_on_room_tapped)
		_strip.add_child(v)
		_room_views.append(v)

	# Top bar.
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 40
	bar.offset_right = -40
	bar.offset_top = 24
	bar.add_theme_constant_override("separation", 32)
	add_child(bar)
	_stars_label = ModalPanel.label("", 44)
	_stars_label.add_theme_color_override("font_color", UiTheme.GOLD)
	bar.add_child(_stars_label)
	_coins_label = ModalPanel.label("", 36)
	bar.add_child(_coins_label)
	var title := VBoxContainer.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_constant_override("separation", 0)
	bar.add_child(title)
	_room_label = ModalPanel.label("", 38)
	title.add_child(_room_label)
	_progress_label = ModalPanel.label("", 24)
	_progress_label.add_theme_color_override("font_color", UiTheme.MINT)
	title.add_child(_progress_label)
	bar.add_child(ModalPanel.button("⚙", func(): if not _busy: SettingsPopup.open(self), Vector2(84, 84)))
	bar.add_child(ModalPanel.button("Tasks", _open_tasks, Vector2(200, 84)))
	var play := ModalPanel.button("Play", func(): if not _busy: GameHub.open(self), Vector2(220, 84))
	play.add_theme_font_size_override("font_size", 38)
	bar.add_child(play)

	# Room arrows.
	_left_btn = ModalPanel.button("<", func(): if not _busy: _go_to(_current - 1), Vector2(100, 160))
	_left_btn.position = Vector2(30, ROOM_Y + 370)
	add_child(_left_btn)
	_right_btn = ModalPanel.button(">", func(): if not _busy: _go_to(_current + 1), Vector2(100, 160))
	add_child(_right_btn)
	_right_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_right_btn.position = Vector2(get_viewport_rect().size.x - 130, ROOM_Y + 370)

	for l in [_stars_label, _coins_label, _room_label, _progress_label]:
		l.autowrap_mode = TextServer.AUTOWRAP_OFF

	_toast = ModalPanel.label("", 36)
	_toast.autowrap_mode = TextServer.AUTOWRAP_OFF
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_toast.position.y = 150
	_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toast.add_theme_color_override("font_outline_color", UiTheme.DARK)
	_toast.add_theme_constant_override("outline_size", 12)
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.modulate.a = 0.0
	add_child(_toast)

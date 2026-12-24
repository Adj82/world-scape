extends Control
## The mansion (GDD §8.2), the game's hub screen: one focused isometric room
## at a time (RoomView), the currency bar, and Map / Tasks / Play buttons.
## Story beats (intro, greetings, ghost freed, the finale) are driven from
## here and remembered with GameState flags. Story outline: docs/STORY.md.

const HUD_HEIGHT := 124.0

var _rooms: Array = []
var _room_views: Array[RoomView] = []
var _current := 0
var _busy := false             # a story/task sequence is running

var _stars_label: Label
var _coins_label: Label
var _room_label: Label
var _progress_label: Label
var _toast: Label
var _toast_tween: Tween


func _ready() -> void:
	_rooms = MansionData.rooms()
	_build_ui()
	_current = MansionData.current_room_index(GameState.completed_tasks)
	_show_room(_current, false)
	GameState.currency_changed.connect(func(_s, _c): _update_hud())
	_story_on_enter.call_deferred()


# ---------- story ----------

func _story_on_enter() -> void:
	_busy = true
	if not GameState.has_flag("intro_seen"):
		await DialoguePopup.play(self, MansionData.intro()).closed
		GameState.set_flag("intro_seen")
	await _greet(_current)
	# Everything restored but the finale never finished (e.g. the app closed mid-way).
	if MansionData.is_game_complete(GameState.completed_tasks) and not GameState.has_flag("game_complete"):
		await _finale()
	# Daily gift last, so it never interrupts the intro, a greeting or the finale.
	await DailyRewardPopup.maybe_show(self)
	_busy = false


func _greet(index: int) -> void:
	var room: Dictionary = _rooms[index]
	var flag: String = "greeted_" + room.id
	if GameState.has_flag(flag) or not MansionData.is_room_unlocked(index, GameState.completed_tasks):
		return
	if MansionData.is_room_complete(room, GameState.completed_tasks):
		return
	await DialoguePopup.play(self, room.get("greeting", []), false, "greeting").closed
	GameState.set_flag(flag)


# ---------- tasks ----------

func _open_tasks() -> void:
	if _busy:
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
	_update_hud()
	Audio.play("sparkle")
	await view.play_restore(task_id)

	if MansionData.style_count(t) > 0:
		await DecorPicker.open(self, t, view.queue_redraw).closed
	view.reset_camera()

	var room: Dictionary = _rooms[_current]
	if MansionData.is_room_complete(room, GameState.completed_tasks):
		await _room_completed(_current)
	_busy = false


func _room_completed(index: int) -> void:
	Audio.play("ghost")
	Audio.play("fanfare")
	await get_tree().create_timer(1.6).timeout     # let the ghost fade out
	await DialoguePopup.play(self, _rooms[index].get("freed", []), false, "freed").closed
	for v in _room_views:
		v.refresh()
	if index + 1 < _rooms.size():
		await _travel(index + 1)
		await get_tree().create_timer(0.3).timeout
		await _greet(index + 1)
	elif MansionData.is_game_complete(GameState.completed_tasks):
		await _finale()
	_update_hud()


## The ending: every ghost gathers in the last room to dance and say goodbye,
## then floats away, then the closing card. Plays once (flag "game_complete").
func _finale() -> void:
	var last := _rooms.size() - 1
	if _current != last:
		await _travel(last)
	var view := _room_views[last]
	_play_music("finale")
	Audio.play("fanfare")
	view.gather_guests(MansionData.ghost_names())
	await get_tree().create_timer(2.0).timeout
	await DialoguePopup.play(self, MansionData.finale(), true, "finale").closed
	Audio.play("ghost")
	await view.send_off_guests()
	GameState.set_flag("game_complete")
	view.celebrate()
	Audio.play("win")
	await EndingCard.open(self).closed
	view.reset_camera()
	_play_music("mansion")
	_update_hud()


## Music lives in the Audio autoload once the audio work lands; call it
## dynamically so this file works with or without it.
func _play_music(track: String) -> void:
	if Audio.has_method("play_music"):
		Audio.call("play_music", track)


func _pick_style(task_id: String) -> void:
	DecorPicker.open(self, MansionData.task(task_id), _room_views[_current].queue_redraw)


func _on_room_tapped(task_id: String) -> void:
	if _busy:
		return
	var t := MansionData.task(task_id)
	if GameState.is_task_done(task_id) and MansionData.style_count(t) > 0:
		_pick_style(task_id)
	elif not GameState.is_task_done(task_id):
		_open_tasks()


# ---------- rooms ----------

func _open_map() -> void:
	if _busy:
		return
	HouseMap.open(self, _current, func(i: int):
		if i != _current:
			_travel_and_greet(i))


func _travel_and_greet(index: int) -> void:
	_busy = true
	await _travel(index)
	await _greet(index)     # only if this room's greeting was somehow missed
	_busy = false


## Fade to another room.
func _travel(index: int) -> void:
	Audio.play("unlock")
	var old := _room_views[_current]
	var tw := create_tween()
	tw.tween_property(old, "modulate:a", 0.0, 0.25)
	await tw.finished
	_show_room(index, true)


func _show_room(index: int, fade_in: bool) -> void:
	_current = index
	for i in _room_views.size():
		_room_views[i].visible = i == index
		_room_views[i].modulate.a = 1.0
	var v := _room_views[index]
	v.refresh(false)
	v.reset_camera()
	if fade_in:
		v.modulate.a = 0.0
		create_tween().tween_property(v, "modulate:a", 1.0, 0.3)
	_update_hud()


# ---------- HUD ----------

func _update_hud() -> void:
	_stars_label.text = "★ %d" % GameState.stars
	_coins_label.text = "%d coins" % GameState.coins
	var room: Dictionary = _rooms[_current]
	_room_label.text = "%s · %s" % [room.name, room.ghost]
	var done := GameState.completed_tasks
	if GameState.has_flag("game_complete") and MansionData.is_game_complete(done):
		_progress_label.text = "Mansion restored! New rooms coming in a future update"
	elif MansionData.is_room_complete(room, done):
		_progress_label.text = "Restored! Ghost at peace"
	else:
		_progress_label.text = "%d%% restored" % roundi(MansionData.room_progress(room, done) * 100.0)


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

	var bg := ColorRect.new()
	bg.color = UiTheme.DARK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	for i in _rooms.size():
		var v := RoomView.new()
		v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		v.offset_top = HUD_HEIGHT
		v.setup(_rooms[i], i)
		v.task_tapped.connect(_on_room_tapped)
		v.visible = false
		add_child(v)
		_room_views.append(v)

	# Top bar.
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 40
	bar.offset_right = -40
	bar.offset_top = 22
	bar.add_theme_constant_override("separation", 28)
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
	bar.add_child(ModalPanel.button("Map", _open_map, Vector2(170, 84)))
	bar.add_child(ModalPanel.button("Tasks", _open_tasks, Vector2(190, 84)))
	var play := ModalPanel.button("Play", func(): if not _busy: GameHub.open(self), Vector2(210, 84))
	play.add_theme_font_size_override("font_size", 38)
	bar.add_child(play)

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

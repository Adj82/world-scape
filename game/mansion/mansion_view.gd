extends Control
## The mansion (GDD §8.2), the game's hub screen: one focused isometric room
## at a time (RoomView), the currency bar, and Map / Tasks / Play buttons.
## Story beats (intro, greetings, ghost freed, the finale) are driven from
## here and remembered with GameState flags. Story outline: docs/STORY.md.
##
## The living house: restored items answer a tap with a sound (DecorReactions),
## each repair plays the next note of a rising scale, a haunted room's music
## is muffled (Audio.set_muffle), each freed ghost adds an instrument to the
## house music (Audio.set_music_layers), a freed room gets a before/after photo
## (PhotoAlbum), and the stopped Foyer clock strikes midnight at the finale.

const HUD_HEIGHT := 124.0

var _rooms: Array = []
var _room_views: Array[RoomView] = []
var _current := 0
var _busy := false             # a story/task sequence is running

var _stars_chip: CurrencyChip
var _coins_chip: CurrencyChip
var _progress_bar: ProgressStrip
var _room_label: Label
var _progress_label: Label
var _toast: Label
var _toast_tween: Tween
var _chip: Button              # "Change look" next to a tapped decor item


func _ready() -> void:
	_rooms = MansionData.rooms()
	# The house music has one more instrument for every freed ghost.
	Audio.set_music_layers("mansion", MansionData.rooms_restored(GameState.completed_tasks), 0.0)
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
	# The next note of the room's rising scale, as the item lands.
	var pitch := DecorReactions.restore_pitch(_rooms[_current], GameState.completed_tasks)
	get_tree().create_timer(0.8).timeout.connect(Audio.play.bind("note", pitch, -2.0))
	_update_muffle(1.5)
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
	Audio.set_music_layers("mansion", MansionData.rooms_restored(GameState.completed_tasks))   # their instrument joins in
	# The ghost fades out while the room's Mischiefs poof into Hobs.
	_room_views[index].play_transform()
	get_tree().create_timer(RoomView.TRANSFORM_TIME * RoomView.POOF_AT).timeout.connect(func(): Audio.play("poof"))
	await get_tree().create_timer(RoomView.TRANSFORM_TIME).timeout
	await DialoguePopup.play(self, _rooms[index].get("freed", []), false, "freed").closed
	if index + 1 < _rooms.size():   # the last room's photo comes after the finale
		await PhotoAlbum.card(self, index, true).closed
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
	await _midnight(view)
	Audio.play("fanfare")
	view.celebrate()
	# The farewells: each ghost's own instrument from the house music plays alone
	# under their goodbye, then all of them together as they rise: the song that
	# was meant to start at midnight. The finale track plays over the ending card.
	var lines := MansionData.finale()
	if not lines.is_empty():
		Audio.solo_music_layers("mansion", MansionData.music_layers_of(str(lines[0].get("speaker", ""))), Audio.SOLO_BASE, Audio.SOLO_BOOST, 0.0)
	_play_music("mansion")
	await get_tree().create_timer(2.0).timeout
	view.hob_parade = _found_hob_kinds()   # the Hobs you found wave from the edges
	await DialoguePopup.play(self, lines, true, "finale", _farewell_solo).closed
	Audio.set_music_layers("mansion", Audio.layer_count("mansion"), 2.0)
	Audio.play("ghost")
	await view.send_off_guests()
	view.hob_parade = []
	GameState.set_flag("game_complete")
	view.celebrate()
	Audio.play("win")
	await PhotoAlbum.card(self, last, true).closed
	_play_music("finale")
	await EndingCard.open(self).closed
	view.reset_camera()
	_play_music("mansion")
	_update_hud()


func _farewell_solo(_i: int, line: Dictionary) -> void:
	Audio.solo_music_layers("mansion", MansionData.music_layers_of(str(line.get("speaker", ""))))


## The stopped clock (STORY.md): it has waited at 11:59 for fifty years. Now
## the music falls silent, it strikes twelve, and every ghost gathers for the
## song that was meant to start at midnight.
func _midnight(view: RoomView) -> void:
	Audio.stop_music(1.2)
	await get_tree().create_timer(1.4).timeout
	view.gather_guests(MansionData.ghost_names(), false)
	for i in 12:
		Audio.play("bong", 1.0, -2.0)
		_pulse(Color(UiTheme.GOLD, 0.12))
		await get_tree().create_timer(0.55).timeout
	await get_tree().create_timer(0.9).timeout
	var lines: Array = MansionData.midnight().get("lines", [])
	if not lines.is_empty():
		await DialoguePopup.play(self, lines, true, "finale").closed


## A soft full-screen flash that fades out.
func _pulse(col: Color) -> void:
	var r := ColorRect.new()
	r.color = col
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(r)
	var tw := r.create_tween()
	tw.tween_property(r, "color:a", 0.0, 0.45)
	tw.tween_callback(r.queue_free)


## Music lives in the Audio autoload once the audio work lands; call it
## dynamically so this file works with or without it.
func _play_music(track: String) -> void:
	if Audio.has_method("play_music"):
		Audio.call("play_music", track)


func _pick_style(task_id: String) -> void:
	DecorPicker.open(self, MansionData.task(task_id), _room_views[_current].queue_redraw)


## The living house: a restored item or prop was tapped (RoomView already wobbles it).
func _on_item_poked(task_id: String, item_id: String, local_pos: Vector2) -> void:
	if _busy:
		return
	var view := _room_views[_current]
	var r := DecorReactions.for_id(item_id, _art_of(item_id))
	if r.notes:   # instruments play themselves a little phrase
		var notes := DecorReactions.phrase(randi())
		for k in notes.size():
			get_tree().create_timer(0.17 * k).timeout.connect(Audio.play.bind("note", notes[k], -4.0))
	else:
		Audio.play(r.sfx, r.pitch * randf_range(0.94, 1.06), -3.0)
	var mid := MansionData.midnight()
	if item_id == mid.get("clock", ""):
		view.say_at(item_id, mid.get("ticking" if GameState.has_flag("game_complete") else "stopped", ""))
	if MansionData.style_count(MansionData.task(task_id)) > 0:
		_show_style_chip(task_id, view.get_global_transform() * local_pos)


func _art_of(item_id: String) -> String:
	for pr in MansionData.props(_rooms[_current]):
		if pr.id == item_id:
			return str(pr.get("art", ""))
	return ""


## A small "Change look" button by a tapped decor item; it fades after a moment.
func _show_style_chip(task_id: String, at: Vector2) -> void:
	_hide_style_chip()
	var chip := ModalPanel.button("Change look", func():
		_hide_style_chip()
		if not _busy:
			_pick_style(task_id), Vector2(240, 68))
	chip.add_theme_font_size_override("font_size", 28)
	add_child(chip)
	chip.position = (at - Vector2(120, 130)).clamp(Vector2(16, HUD_HEIGHT + 8), size - Vector2(256, 84))
	_chip = chip
	var tw := chip.create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(chip, "modulate:a", 0.0, 0.4)
	tw.tween_callback(_hide_style_chip)


func _hide_style_chip() -> void:
	if is_instance_valid(_chip):
		_chip.queue_free()
	_chip = null


## Haunted rooms sound muffled; the music clears as the room is restored.
func _update_muffle(time: float) -> void:
	Audio.set_muffle(1.0 - MansionData.room_progress(_rooms[_current], GameState.completed_tasks), time)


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
	_hide_style_chip()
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
	_update_muffle(0.8 if fade_in else 0.0)
	if fade_in:
		v.modulate.a = 0.0
		create_tween().tween_property(v, "modulate:a", 1.0, 0.3)
	_update_hud()


# ---------- HUD ----------

func _update_hud() -> void:
	_stars_chip.set_value(GameState.stars)
	_coins_chip.set_value(GameState.coins)
	var room: Dictionary = _rooms[_current]
	_room_label.text = "%s · %s" % [room.name, room.ghost]
	var done := GameState.completed_tasks
	_progress_bar.set_progress(MansionData.room_progress(room, done))
	if GameState.has_flag("game_complete") and MansionData.is_game_complete(done):
		_progress_label.text = "Mansion restored! New rooms coming in a future update"
	elif MansionData.is_room_complete(room, done):
		_progress_label.text = "Restored! Ghost at peace"
	else:
		_progress_label.text = "%d%% restored" % roundi(MansionData.room_progress(room, done) * 100.0)


# ---------- the Mischiefs (docs/MISCHIEFS.md) ----------

## The first time a room's Mischiefs peek out, Wisp names them.
func _on_mischief_seen(world_pos: Vector2, index: int) -> void:
	var m := MansionData.mischief(_rooms[index])
	var flag := "mischief_seen_" + str(_rooms[index].id)
	if _busy or index != _current or GameState.has_flag(flag) or str(m.get("wisp", "")) == "":
		return
	GameState.set_flag(flag)
	_room_views[index].say_near(world_pos, str(m.wisp))


func _on_mischief_tapped(kind: String) -> void:
	Audio.play(str(MischiefArt.info(kind).sfx), randf_range(0.94, 1.08), -3.0)
	Audio.play("giggle", randf_range(0.95, 1.1), -6.0)


## A hidden Hob found: coins the first time (and a bonus for the room's last one).
func _on_hob_tapped(i: int, index: int) -> void:
	if _busy:
		return
	var room: Dictionary = _rooms[index]
	var m := MansionData.mischief(room)
	var got := GameState.find_hob(str(room.id), i)
	Audio.play("giggle", randf_range(0.95, 1.1), -4.0)
	if got <= 0:
		return
	Audio.play("coin")
	var n := MansionData.hobs_found_in(GameState.hobs_found, str(room.id))
	if n >= Economy.HOBS_PER_ROOM:
		Audio.play("reward")
		_show_toast("All %d %ss found! +%d coins" % [n, m.get("hob", "Hob"), got])
	else:
		_show_toast("Found a %s! (%d/%d)  +%d coins" % [m.get("hob", "Hob"), n, Economy.HOBS_PER_ROOM, got])
	_update_hud()


## Kinds of every Hob the player has found, for the finale.
func _found_hob_kinds() -> Array:
	var out := []
	for room in _rooms:
		var m := MansionData.mischief(room)
		for k in MansionData.hobs_found_in(GameState.hobs_found, str(room.id)):
			out.append(str(m.get("kind", "dustling")))
	return out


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
		v.item_poked.connect(_on_item_poked)
		v.mischief_seen.connect(_on_mischief_seen.bind(i))
		v.mischief_tapped.connect(_on_mischief_tapped)
		v.hob_tapped.connect(_on_hob_tapped.bind(i))
		v.visible = false
		add_child(v)
		_room_views.append(v)

	# Top bar, over a soft dark strip that fades into the room.
	var strip := ProgressStrip.shade(HUD_HEIGHT + 70.0)
	add_child(strip)
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 40
	bar.offset_right = -40
	bar.offset_top = 22
	bar.add_theme_constant_override("separation", 28)
	add_child(bar)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 16)
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(chips)
	_stars_chip = CurrencyChip.make("star", 40)
	chips.add_child(_stars_chip)
	_coins_chip = CurrencyChip.make("coin", 34)
	chips.add_child(_coins_chip)
	for chip in [_stars_chip, _coins_chip]:
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var title := VBoxContainer.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_constant_override("separation", 2)
	bar.add_child(title)
	_room_label = ModalPanel.label("", 38)
	_room_label.add_theme_color_override("font_outline_color", UiTheme.DARK)
	_room_label.add_theme_constant_override("outline_size", 8)
	title.add_child(_room_label)
	var progress := HBoxContainer.new()
	progress.alignment = BoxContainer.ALIGNMENT_CENTER
	progress.add_theme_constant_override("separation", 14)
	title.add_child(progress)
	_progress_bar = ProgressStrip.new()
	_progress_bar.custom_minimum_size = Vector2(240, 14)
	_progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	progress.add_child(_progress_bar)
	_progress_label = ModalPanel.label("", 24)
	_progress_label.add_theme_color_override("font_color", UiTheme.MINT)
	progress.add_child(_progress_label)
	bar.add_child(ModalPanel.button("⚙", func(): if not _busy: SettingsPopup.open(self), Vector2(84, 84)))
	bar.add_child(ModalPanel.button("Map", _open_map, Vector2(170, 84)))
	bar.add_child(ModalPanel.button("Tasks", _open_tasks, Vector2(190, 84)))
	var play := ModalPanel.primary("Play", func(): if not _busy: GameHub.open(self), Vector2(210, 84))
	play.add_theme_font_size_override("font_size", 38)
	bar.add_child(play)

	for l in [_room_label, _progress_label]:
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

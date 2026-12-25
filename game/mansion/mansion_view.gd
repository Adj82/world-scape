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
##
## The play flow (docs/PLAY_FLOW.md): the hub always points at the next step.
## Tasks glows with a count when a repair is affordable, Play glows when stars
## are needed, stars won in puzzles fly into the star chip on the way back, and
## the first session is a guided loop (Wisp's paw: Tasks, repair, Play, win).
## After a repair: its found page (PagePopup), then any room chest the room
## has earned (ChestPopup: 50%, and 100% with the ghost's keepsake after their
## farewell). The journal of pages and keepsakes is on the Map (LoreBook).

const HUD_HEIGHT := 124.0

var _rooms: Array = []
var _room_views: Array[RoomView] = []
var _current := 0
## A story/task sequence is running (input blocked, the nudges hidden).
var _busy := false:
	set(v):
		_busy = v
		_update_nudges()

var _stars_chip: CurrencyChip
var _coins_chip: CurrencyChip
var _progress_bar: ProgressStrip
var _room_label: Label
var _progress_label: Label
var _toast: Label
var _toast_tween: Tween
var _chip: Button              # "Change look" next to a tapped decor item
var _tasks_button: Button
var _play_button: Button
var _tasks_badge: Label        # how many repairs the player can afford right now
var _map_button: Button
var _map_badge: Label          # journal entries found but not read yet
var _stars_flying := 0         # stars won in puzzles that still have to fly into the chip


func _ready() -> void:
	_rooms = MansionData.rooms()
	_stars_flying = clampi(GameState.stars_to_show, 0, GameState.stars)
	GameState.stars_to_show = 0
	# The house music has one more instrument for every freed ghost.
	Audio.set_music_layers("mansion", MansionData.rooms_restored(GameState.completed_tasks), 0.0)
	_build_ui()
	_current = MansionData.current_room_index(GameState.completed_tasks)
	_show_room(_current, false)
	GameState.currency_changed.connect(func(_s, _c): _update_hud())
	# A popup closing may have read a journal page or spent stars elsewhere.
	child_exiting_tree.connect(func(n: Node): if n is ModalPanel: _update_nudges.call_deferred())
	_story_on_enter.call_deferred()


# ---------- story ----------

func _story_on_enter() -> void:
	_busy = true
	if not GameState.has_flag("intro_seen"):
		await DialoguePopup.play(self, MansionData.intro()).closed
		GameState.set_flag("intro_seen")
	await _greet(_current)
	await _fly_stars()
	# Everything restored but the finale never finished (e.g. the app closed mid-way).
	if MansionData.is_game_complete(GameState.completed_tasks) and not GameState.has_flag("game_complete"):
		await _finale()
	await _guide()
	# Daily gift last, so it never interrupts the intro, a greeting or the finale,
	# and not before the first repair: the first session is the guided loop alone.
	if GameState.has_flag("guide_done"):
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


## The first-session guide (flags guide_spend, guide_play, guide_done). A new
## player starts with one star (Economy.STARTING_STARS): Wisp hands it over and
## her paw points at Tasks, then at the first "Do it". After that repair she
## says where stars come from and the paw points at Play. When the player comes
## back with a star they won, she sums up the loop. An old save that already
## has repairs skips it all. Wisp's lines are rooms.json "guide".
func _guide() -> void:
	if GameState.has_flag("guide_done"):
		return
	if not GameState.has_flag("guide_spend"):
		if not GameState.completed_tasks.is_empty():
			GameState.set_flag("guide_done")   # an old save
		elif _can_afford():
			await _guide_say("spend")
		return
	if GameState.has_flag("guide_play") and _can_afford():
		await _guide_say("done")
		GameState.set_flag("guide_done")


func _guide_say(step: String) -> void:
	await get_tree().create_timer(0.4).timeout
	await DialoguePopup.play(self, MansionData.guide(step), true).closed
	GameState.set_flag("guide_" + step)


func _guiding() -> bool:
	return not GameState.has_flag("guide_done")


## Wisp's paw points instead of a plain glow (an old save never sees it, not
## even for the frame before _guide() runs).
func _pawing() -> bool:
	return _guiding() and GameState.has_flag("guide_spend")


func _can_afford() -> bool:
	return not _affordable().is_empty()


## Repairs the player can buy right now in the room on screen (stars still in
## flight don't count yet).
func _affordable() -> Array:
	var done := GameState.completed_tasks
	if not MansionData.is_room_unlocked(_current, done):
		return []
	return MansionData.affordable_tasks(_rooms[_current], done, GameState.stars - _stars_flying)


## The hub always points at the next step, the way these games do: Tasks glows
## (with a count) when a repair is affordable, otherwise Play glows while there
## is still something to restore. During the guide Wisp's paw points instead.
func _update_nudges() -> void:
	if _tasks_button == null:
		return
	var n := _affordable().size()
	_tasks_badge.text = str(n)
	_tasks_badge.visible = n > 0 and not _busy
	var unread := LoreBook.unread_count()
	_map_badge.text = str(unread)
	_map_badge.visible = unread > 0 and not _busy
	var tasks_on := not _busy and n > 0
	var play_on := not _busy and n == 0 and not MansionData.is_game_complete(GameState.completed_tasks)
	for pair in [[_tasks_button, tasks_on], [_play_button, play_on]]:
		var b: Button = pair[0]
		if not pair[1]:
			Nudge.clear(b)
		elif _pawing():
			Nudge.paw(b, Vector2.UP)
		else:
			Nudge.ring(b)


# ---------- tasks ----------

func _open_tasks() -> void:
	if _busy:
		return
	Nudge.clear(_tasks_button)
	TaskPanel.open(self, _rooms[_current], _do_task, _pick_style, _pawing(), _open_games)


func _open_games() -> void:
	if _busy:
		return
	Nudge.clear(_play_button)
	GameHub.open(self)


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

	var page := MansionData.page_of_task(task_id)
	if not page.is_empty():
		await get_tree().create_timer(0.25).timeout
		await PagePopup.open(self, page, MansionData.wisp_line("page_found", randi())).closed
	if _guiding() and not GameState.has_flag("guide_play"):
		if GameState.has_flag("guide_spend"):
			await _guide_say("play")
		else:
			GameState.set_flag("guide_done")   # started with no star to hand over
	await _open_chests(_current, false)
	var room: Dictionary = _rooms[_current]
	if MansionData.is_room_complete(room, GameState.completed_tasks):
		await _room_completed(_current)
	_busy = false


## Opens every chest this room has earned (Economy.CHEST_COINS). The 100% chest
## waits for the ghost's farewell (full = true) and holds their keepsake.
func _open_chests(index: int, full: bool) -> void:
	var room: Dictionary = _rooms[index]
	while true:
		var pct := MansionData.chest_due(room, GameState.completed_tasks, GameState.chests)
		if pct <= 0 or (pct >= 100 and not full):
			return
		var coins := GameState.open_chest(str(room.id), pct)
		var keep := MansionData.memento_of_room(str(room.id)) if pct >= 100 else {}
		var title := "%s restored!" % room.name if pct >= 100 else "Halfway there!"
		var wisp := MansionData.wisp_line("room_complete", 0, str(room.id)) if pct >= 100 \
				else MansionData.wisp_line("milestone", randi(), str(pct))
		await ChestPopup.open(self, title, wisp, coins, keep).closed
		_update_hud()


func _room_completed(index: int) -> void:
	Audio.play("ghost")
	Audio.play("fanfare")
	Audio.set_music_layers("mansion", MansionData.rooms_restored(GameState.completed_tasks))   # their instrument joins in
	# The ghost fades out while the room's Mischiefs poof into Hobs.
	_room_views[index].play_transform()
	get_tree().create_timer(RoomView.TRANSFORM_TIME * RoomView.POOF_AT).timeout.connect(func(): Audio.play("poof"))
	await get_tree().create_timer(RoomView.TRANSFORM_TIME).timeout
	await DialoguePopup.play(self, _rooms[index].get("freed", []), false, "freed").closed
	await _open_chests(index, true)   # the 100% chest, with the ghost's keepsake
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
	_stars_chip.set_value(GameState.stars - _stars_flying)
	_coins_chip.set_value(GameState.coins)
	var room: Dictionary = _rooms[_current]
	_room_label.text = "%s · %s" % [room.name, room.ghost]
	var done := GameState.completed_tasks
	_progress_bar.set_progress(MansionData.room_progress(room, done))
	var marks: Array = []   # a room restored before chests existed shows them open
	var complete := MansionData.is_room_complete(room, done)
	for pct in Economy.CHEST_COINS:
		marks.append([pct / 100.0, complete or GameState.chests.has(MansionData.chest_key(str(room.id), pct))])
	_progress_bar.chests = marks
	if GameState.has_flag("game_complete") and MansionData.is_game_complete(done):
		_progress_label.text = "Mansion restored!"   # keep it short: a long line pushes Play off the screen
	elif MansionData.is_room_complete(room, done):
		_progress_label.text = "Restored! Ghost at peace"
	else:
		_progress_label.text = "%d%% restored" % roundi(MansionData.room_progress(room, done) * 100.0)
	_update_nudges()


## Stars won in puzzles fly from the middle of the screen into the star chip,
## one by one (at most five drawn), and the count ticks up as they land.
func _fly_stars() -> void:
	if _stars_flying <= 0:
		return
	await get_tree().create_timer(0.35).timeout
	var target := _stars_chip.get_global_rect().position + Vector2.ONE * _stars_chip.size.y * 0.5
	var n := mini(_stars_flying, 5)
	var each := float(_stars_flying) / n
	var shown := GameState.stars - _stars_flying
	Audio.play("sparkle", 1.2, -4.0)
	for i in n:
		var star := Control.new()
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star.z_index = 30
		star.top_level = true
		star.draw.connect(func():
			GameBackdrop.glow(star, Vector2.ZERO, 90.0, Color(UiTheme.GOLD, 0.45))
			IconArt.star(star, Vector2.ZERO, 34.0))
		add_child(star)
		var from := size * Vector2(0.5, 0.55) + Vector2((i - (n - 1) * 0.5) * 80.0, 0.0)
		var bend := (from + target) * 0.5 + Vector2(0, -260)
		var after := shown + roundi(each * (i + 1))
		star.position = from
		star.scale = Vector2.ZERO
		var tw := star.create_tween()
		tw.tween_property(star, "scale", Vector2.ONE * 1.25, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_interval(0.12 + 0.1 * i)
		tw.tween_method(func(k: float):
			star.position = from.lerp(bend, k).lerp(bend.lerp(target, k), k)
			star.scale = Vector2.ONE * lerpf(1.25, 0.6, k), 0.0, 1.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		tw.tween_callback(func():
			_stars_chip.set_value(after)
			Audio.play("coin", 1.3 + 0.08 * i, -4.0)
			star.queue_free())
	await get_tree().create_timer(0.34 + 0.1 * n + 0.7).timeout
	_stars_flying = 0
	_update_hud()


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
	progress.add_theme_constant_override("separation", 30)   # room for the 100% chest marker
	title.add_child(progress)
	_progress_bar = ProgressStrip.new()
	_progress_bar.custom_minimum_size = Vector2(240, 14)
	_progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	progress.add_child(_progress_bar)
	_progress_label = ModalPanel.label("", 24)
	_progress_label.add_theme_color_override("font_color", UiTheme.MINT)
	progress.add_child(_progress_label)
	bar.add_child(ModalPanel.button("⚙", func(): if not _busy: SettingsPopup.open(self), Vector2(84, 84)))
	_map_button = ModalPanel.button("Map", _open_map, Vector2(170, 84))
	bar.add_child(_map_button)
	_map_badge = _badge()
	_map_button.add_child(_map_badge)
	_tasks_button = ModalPanel.button("Tasks", _open_tasks, Vector2(190, 84))
	bar.add_child(_tasks_button)
	_tasks_badge = _badge()
	_tasks_button.add_child(_tasks_badge)
	_play_button = ModalPanel.primary("Play", _open_games, Vector2(210, 84))
	_play_button.add_theme_font_size_override("font_size", 38)
	bar.add_child(_play_button)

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


## A small gold count on the Tasks button's corner.
func _badge() -> Label:
	var l := Label.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiTheme.GOLD
	sb.border_color = UiTheme.DARK
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(22)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	l.add_theme_stylebox_override("normal", sb)
	l.add_theme_color_override("font_color", UiTheme.DARK)
	l.add_theme_font_size_override("font_size", 26)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(44, 44)
	l.anchor_left = 1.0
	l.anchor_right = 1.0
	l.offset_left = -30
	l.offset_right = 14
	l.offset_top = -16
	l.offset_bottom = 28
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.visible = false
	return l

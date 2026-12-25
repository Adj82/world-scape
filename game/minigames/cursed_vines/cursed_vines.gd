extends MiniGame
## Cursed Vines screen: tap a vine; it slides out if nothing is ahead of its
## tip, otherwise it snaps back and you lose a life. Clear every vine to
## reveal the silhouette: one of the player's next restoration tasks
## (VineMasks.pick), so the game shows what the win is "for".
## Out of lives → continue for coins or an ad, or give up.
## Big boards: pinch / wheel to zoom, drag to pan (ZoomPanArea).
## Perfect = no lives lost and no boosters (coin or ad).

const START_LIVES := 3
const GRID_PX := 880.0
const WIN_DELAY := 1.4
const BREW_NOTE_DELAY := 0.15
const MIN_TAP_CELL_PX := 130.0   # max zoom lets a cell grow to about this size
const HAUNT := "thistlewick"     # haunted levels: Thistlewick knots (VineKnots)

var _board: VineBoard
var _grid: VineGridView
var _sparkles: SparkleBurst
var _area: ZoomPanArea
var _lives := START_LIVES
var _lost_life := false
var _boosters_used := false
var _locked := false
var _brewing := false
var _brew_time := 0.0
var _pick: Dictionary = {}          # {"mask", "task_id", "task_name"} from VineMasks.pick
var _candidates: Array = []         # upcoming tasks, for this and the next level

var _level_label: Label
var _for_label: Label
var _lives_label: Label
var _left_label: Label
var _coins_label: CurrencyChip
var _hint_btn: Button
var _hint_ad_btn: Button
var _fit_btn: Button
var _message: Label
var _paw: Nudge                     # level 1: Wisp's paw taps a vine that can come out


func _ready() -> void:
	_build_ui()
	GameState.currency_changed.connect(func(_s, _c): _update_hud())
	# Ads load in the background: re-check now and then whether to offer one.
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(_update_hud)
	add_child(t)


func start(p_level: int) -> void:
	super(p_level)
	_level_label.text = "Cursed Vines — Level %d" % level + ("\nHaunted" if haunted else "")
	_candidates = _upcoming_tasks()
	_pick = VineMasks.pick(level, _candidates)
	if _pick.task_id != "":
		_for_label.text = "Freeing: %s" % _pick.task_name
	else:
		_for_label.text = ""
	_locked = true
	_brewing = true
	_brew_time = 0.0
	_update_hud()
	_poll_brew()


## The player's next restoration tasks in the current room: available ones
## first, then the rest that aren't done. Empty once the mansion is finished.
func _upcoming_tasks() -> Array:
	var done: Dictionary = GameState.completed_tasks
	var rooms := MansionData.rooms()
	if rooms.is_empty():
		return []
	var room: Dictionary = rooms[MansionData.current_room_index(done)]
	var buyable := []
	var later := []
	for t in room.tasks:
		if done.has(t.id):
			continue
		if MansionData.is_task_available(t, done):
			buyable.append(t)
		else:
			later.append(t)
	# Prefer tasks the player can buy right now; fall back to the rest of the room.
	for t in buyable:
		if VineMasks.mask_for_task(t.id, t.get("name", "")) != "":
			return buyable
	return buyable + later


static func _brew_key(lv: int, mask: String) -> String:
	return "vines:%d:%s" % [lv, mask]


func _process(delta: float) -> void:
	if _brewing:
		_brew_time += delta
		if _brew_time >= BREW_NOTE_DELAY and not _message.visible:
			_message.text = "Growing vines…"
			_message.visible = true
		_poll_brew()


func _poll_brew() -> void:
	var mask: String = _pick.mask
	# forget = true: the board is played on (vines get removed), so don't keep it cached.
	var board = LevelBrewer.poll(_brew_key(level, mask), VineGenerator.generate.bind(level, mask), true)
	if board == null:
		return
	_brewing = false
	_locked = false
	_message.visible = false
	_board = board
	if haunted:
		_board.knots = VineKnots.pick(_board, level)
	_grid.setup(_board, GRID_PX)
	_area.set_content(_grid, _grid.custom_minimum_size)
	_area.max_zoom = maxf(1.5, MIN_TAP_CELL_PX / _grid.cell_size())
	_update_hud()
	_start_paw()
	if haunted:
		HauntedCard.show(self, HAUNT, "A Thistlewick tied knots in some vines. A knotted vine needs two pulls: the first one loosens it.")
	# Pre-grow the next level (its silhouette may change if a task is bought first).
	var next_mask: String = VineMasks.pick(level + 1, _candidates).mask
	LevelBrewer.request(_brew_key(level + 1, next_mask), VineGenerator.generate.bind(level + 1, next_mask))


# ---------- play ----------

func _on_area_tapped(pos: Vector2) -> void:
	if _locked or _board == null:
		return
	var i := _grid.vine_at_point(pos)
	if i >= 0:
		_on_vine_tapped(i)


func _on_vine_tapped(i: int) -> void:
	if _board.is_free(i) and _board.loosen(i):
		Audio.play("poof", randf_range(0.95, 1.1))
		_grid.loosen(i)
	elif _board.is_free(i):
		Audio.play("swish", randf_range(0.9, 1.15))
		_grid.slide_out(i)
		_board.remove(i)
		if _grid.hint == i:
			_grid.hint = -1
		if is_instance_valid(_paw):
			_paw.queue_free()
		_update_hud()
		if _board.is_cleared():
			_win()
	else:
		_grid.bump(i)
		Audio.play("error")
		Audio.vibrate(60)
		_lives -= 1
		_lost_life = true
		_update_hud()
		if _lives <= 0:
			_out_of_lives()


func _win() -> void:
	_locked = true
	Audio.play("win")
	var perfect := not _lost_life and not _boosters_used
	_area.reset_view()
	_sparkles.burst(_area.get_global_rect().get_center(), 90)
	_sparkles.shower(40)
	var thing := VineMasks.display_name(_pick.mask)
	_message.text = ("Perfect! " if perfect else "") + "You freed the %s!" % thing
	_message.visible = true
	_update_hud()
	get_tree().create_timer(WIN_DELAY).timeout.connect(finish.bind(true, perfect))


func _out_of_lives() -> void:
	_locked = true
	_update_hud()
	var m := ModalPanel.open(self, "Out of lives")
	m.content.add_child(ModalPanel.label("The vines tangled you up!", 32))
	var cont := ModalPanel.button("Continue +1 life: %d coins" % Economy.PRICE_CONTINUE, func():
		if GameState.spend_coins(Economy.PRICE_CONTINUE):
			_continue_play()
			m.close()
		, Vector2(460, 84))
	cont.disabled = GameState.coins < Economy.PRICE_CONTINUE
	var give_up := ModalPanel.button("Give up", func():
		if AdBooster.is_showing():
			return
		m.close()
		finish(false))
	m.add_button_row([give_up, cont])
	if AdBooster.available(self):
		var ad_btn := Button.new()
		ad_btn.text = "Continue +1 life: watch ad"
		ad_btn.custom_minimum_size = Vector2(560, 84)
		ad_btn.pressed.connect(_on_continue_ad.bind(ad_btn, m))
		var row := CenterContainer.new()
		row.add_child(ad_btn)
		m.content.add_child(row)


func _on_continue_ad(btn: Button, m: ModalPanel) -> void:
	btn.disabled = true
	var granted: bool = await AdBooster.show(self, "vines_continue", func():
		if not _locked:
			return   # already continued (e.g. paid with coins meanwhile)
		Audio.play("reward")
		_continue_play()
		if is_instance_valid(m):
			m.close())
	if not granted and is_instance_valid(btn):
		btn.disabled = false


func _continue_play() -> void:
	_boosters_used = true
	_lives = 1
	_locked = false
	_update_hud()


func _on_hint() -> void:
	if not _can_hint():
		return
	if not GameState.spend_coins(Economy.PRICE_HINT):
		_flash("Not enough coins")
		return
	_give_hint()


func _on_hint_ad() -> void:
	if not _can_hint():
		return
	AdBooster.show(self, "vines_hint", func():
		if not _can_hint():
			return
		Audio.play("reward")
		_give_hint())
	_update_hud()


## No point paying while a hinted vine is still waiting to be pulled.
## Level 1 shows the first move: the paw taps the head of a vine that is free
## to slide out, and leaves after the first vine is pulled.
func _start_paw() -> void:
	if level != 1 or _paw != null or _board.free_vines().is_empty():
		return
	var i: int = _board.free_vines()[0]
	_paw = Nudge.paw_follow(self, func():
		if _locked or not _board.alive[i]:
			return null
		return _grid.get_global_transform() * _grid.tip_point(i))


func _can_hint() -> bool:
	return not _locked and _board != null and not _board.free_vines().is_empty() \
			and not (_grid.hint >= 0 and _board.alive[_grid.hint])


func _give_hint() -> void:
	_boosters_used = true
	_grid.hint = _board.free_vines()[0]
	_area.focus_on(_grid.tip_point(_grid.hint))
	Audio.play("sparkle")
	_update_hud()


# ---------- view ----------

func _update_hud() -> void:
	var hearts := ""
	for i in START_LIVES:
		hearts += "♥ " if i < _lives else "♡ "
	if _lives > START_LIVES:
		hearts = "♥ ×%d" % _lives
	_lives_label.text = hearts.strip_edges()
	_left_label.text = "Vines left: %d" % _board.remaining() if _board else ""
	_coins_label.set_value(GameState.coins)
	_hint_btn.text = "Hint: %d coins" % Economy.PRICE_HINT
	var can_hint := _can_hint()
	_hint_btn.disabled = not can_hint
	_hint_ad_btn.visible = AdBooster.available(self) or AdBooster.is_showing()
	_hint_ad_btn.disabled = not can_hint or AdBooster.is_showing()
	_fit_btn.visible = _area.is_zoomed()


func _flash(text: String) -> void:
	_message.text = text
	_message.visible = true
	get_tree().create_timer(1.0).timeout.connect(func():
		if not _locked:
			_message.visible = false)


func _build_ui() -> void:
	add_child(GameBackdrop.make("garden"))

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	add_child(margin)
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 40)
	margin.add_child(layout)

	var left_panel := PanelContainer.new()
	left_panel.add_theme_stylebox_override("panel", InfoPanel.style())
	layout.add_child(left_panel)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 400
	left.add_theme_constant_override("separation", 22)
	left_panel.add_child(left)
	left.add_child(ModalPanel.button("< Back", quit, Vector2(220, 80)))
	_level_label = _label(36, UiTheme.GOLD)
	left.add_child(_level_label)
	_for_label = _label(28, UiTheme.MINT)
	_for_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(_for_label)
	var rules := _label(26, Color(1, 1, 1, 0.85))
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.text = "Tap a vine to pull it out the way its arrow points.\n\nIf another vine is in the way, it snaps back and you lose a life.\n\nPinch or scroll to zoom, drag to look around."
	left.add_child(rules)
	_lives_label = _label(56, Color("e8505b"))
	left.add_child(_lives_label)
	_left_label = _label(30, UiTheme.MINT)
	left.add_child(_left_label)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(center)
	_area = ZoomPanArea.new()
	_area.tapped.connect(_on_area_tapped)
	_area.view_changed.connect(func(_z):
		if _fit_btn:
			_fit_btn.visible = _area.is_zoomed())
	center.add_child(_area)
	_grid = VineGridView.new()

	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 24)
	layout.add_child(right)
	_coins_label = CurrencyChip.make("coin", 34)
	_coins_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	right.add_child(_coins_label)
	_hint_btn = ModalPanel.button("", _on_hint, Vector2(320, 84))
	right.add_child(_hint_btn)
	_hint_ad_btn = ModalPanel.button("Hint: watch ad", _on_hint_ad, Vector2(320, 84))
	_hint_ad_btn.visible = false
	right.add_child(_hint_ad_btn)
	_fit_btn = ModalPanel.button("Fit board", func(): _area.reset_view(), Vector2(320, 84))
	_fit_btn.visible = false
	right.add_child(_fit_btn)

	_sparkles = SparkleBurst.new()
	add_child(_sparkles)

	_message = _label(80, UiTheme.GOLD)
	_message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_message.add_theme_color_override("font_outline_color", UiTheme.DARK)
	_message.add_theme_constant_override("outline_size", 18)
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message.visible = false
	add_child(_message)


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

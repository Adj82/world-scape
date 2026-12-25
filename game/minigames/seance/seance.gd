extends MiniGame
## Séance screen: one ghost per row, column and room; ghosts never touch.
## Tap cycles empty → X → ghost; drag marks many X's. No lives, conflicts show red.
## Perfect = no wrong ghost placed and no boosters (Hint / Auto-X, paid with
## coins or an ad).

const GRID_PX := 860.0
const WIN_DELAY := 1.2
const HAUNT := "mothkin"        # haunted levels: a Mothkin hole (SeanceHoles)

var _board: SeanceBoard
var _grid: SeanceGridView
var _backdrop: GameBackdrop
var _sparkles: SparkleBurst
var _locked := false
var _boosters_used := false
var _wrong_ghost := false
var _drag_value := -1           # state a drag paints (MARK or EMPTY), -1 = not decided

var _level_label: Label
var _coins_label: CurrencyChip
var _status: Label
var _hint_btn: Button
var _autox_btn: Button
var _hint_ad_btn: Button
var _autox_ad_btn: Button
var _message: Label
var _paw: Nudge                 # level 1: Wisp's paw shows where a ghost goes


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
	_level_label.text = "Séance — Level %d" % level + ("\nHaunted" if haunted else "")
	_board = SeanceBoard.new(SeanceLevels.puzzle_for(level))
	if haunted:
		_board.holes[SeanceHoles.pick(_board.puzzle, level)] = true
	_grid.setup(_board, GRID_PX)
	_refresh()
	_start_paw()
	if haunted:
		HauntedCard.show(self, HAUNT, "A Mothkin nibbled a hole in the board. No ghost can sit on the hole.")


# ---------- play ----------

func _on_cell_tapped(idx: int) -> void:
	if _locked:
		return
	if _board.holes.has(idx):
		Audio.play("flutter", randf_range(0.95, 1.1), -6.0)
		return
	var before := _board.conflicts().size()
	var state := _board.cycle(idx)
	if state == SeanceBoard.GHOST and not _board.is_correct(idx):
		_wrong_ghost = true
	Audio.play("tap", 1.35 if state == SeanceBoard.GHOST else 0.9)
	if state == SeanceBoard.GHOST and is_instance_valid(_paw):
		_paw.queue_free()
	if _board.conflicts().size() > before:
		Audio.play("error", 1.0, -4.0)
		Audio.vibrate()
	_refresh()


## Level 1 shows the first ghost: the paw taps (twice: X, then ghost) the
## answer in the smallest room, the one you can work out first, and leaves once
## a ghost is placed anywhere.
func _start_paw() -> void:
	if level != 1 or _paw != null:
		return
	var p := _board.puzzle
	var sizes := {}
	for reg in p.regions:
		sizes[reg] = sizes.get(reg, 0) + 1
	var best := -1
	for r in _board.n:
		var idx: int = r * _board.n + p.solution[r]
		if best < 0 or sizes[p.regions[idx]] < sizes[p.regions[best]]:
			best = idx
	_paw = Nudge.paw_follow(self, func():
		if _locked or _board.cells[best] == SeanceBoard.GHOST:
			return null
		return _grid.get_global_transform() * _grid.cell_center(best))


## Dragging paints X's (or erases them, if the drag started on an X).
func _on_cell_dragged(idx: int) -> void:
	if _locked or _board.holes.has(idx):
		return
	var state: int = _board.cells[idx]
	if _drag_value == -1:
		_drag_value = SeanceBoard.EMPTY if state == SeanceBoard.MARK else SeanceBoard.MARK
	if state != SeanceBoard.GHOST and state != _drag_value:
		_board.set_state(idx, _drag_value)
		Audio.play("tap", 1.6, -12.0)
	_refresh()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and not event.pressed:
		_drag_value = -1


func _refresh() -> void:
	_grid.conflicts = _board.conflicts()
	_grid.queue_redraw()
	var placed := _board.ghosts().size()
	_status.text = "Ghosts placed: %d / %d" % [placed, _board.n]
	_update_hud()
	if _board.is_solved() and not _locked:
		_win()


func _process(_delta: float) -> void:
	# The table sits under the board wherever the layout puts it.
	var r := _grid.get_global_rect()
	if _backdrop.focus != r:
		_backdrop.focus = r


func _win() -> void:
	_locked = true
	Audio.play("win")
	_sparkles.burst(_grid.get_global_rect().get_center(), 90)
	_sparkles.shower(40)
	var perfect := not _boosters_used and not _wrong_ghost
	_message.text = "Perfect séance!" if perfect else "All ghosts at rest!"
	_message.visible = true
	_update_hud()
	get_tree().create_timer(WIN_DELAY).timeout.connect(finish.bind(true, perfect))


# ---------- boosters ----------

func _on_hint() -> void:
	if _locked or not GameState.spend_coins(Economy.PRICE_HINT):
		if not _locked:
			_flash("Not enough coins")
		return
	_give_hint()


func _on_hint_ad() -> void:
	if _locked:
		return
	AdBooster.show(self, "seance_hint", func():
		if _locked:
			return
		Audio.play("reward")
		_give_hint())
	_update_hud()


func _give_hint() -> void:
	_boosters_used = true
	var idx := _board.reveal_one()
	Audio.play("sparkle")
	_grid.flash = {idx: true}
	get_tree().create_timer(1.2).timeout.connect(func():
		_grid.flash = {}
		_grid.queue_redraw())
	_refresh()


func _on_auto_x() -> void:
	if _locked:
		return
	if _board.ruled_out_cells().is_empty():
		_flash("Place a ghost first")
		return
	if not GameState.spend_coins(Economy.PRICE_AUTO_X):
		_flash("Not enough coins")
		return
	_give_auto_x()


func _on_auto_x_ad() -> void:
	if _locked:
		return
	if _board.ruled_out_cells().is_empty():
		_flash("Place a ghost first")   # don't spend an ad on nothing
		return
	AdBooster.show(self, "seance_autox", func():
		if _locked:
			return
		Audio.play("reward")
		_give_auto_x())
	_update_hud()


## Marks every empty cell the placed ghosts rule out (re-checked, since the
## board may have changed while an ad was showing).
func _give_auto_x() -> void:
	_boosters_used = true
	for idx in _board.ruled_out_cells():
		_board.set_state(idx, SeanceBoard.MARK)
	Audio.play("sparkle", 1.2, -6.0)
	_refresh()


func _on_clear() -> void:
	if _locked:
		return
	for i in _board.cells.size():
		if not _board.locked.has(i):
			_board.cells[i] = SeanceBoard.EMPTY
	_refresh()


# ---------- view ----------

func _update_hud() -> void:
	_coins_label.set_value(GameState.coins)
	_hint_btn.text = "Hint: %d coins" % Economy.PRICE_HINT
	_autox_btn.text = "Auto-X: %d coins" % Economy.PRICE_AUTO_X
	_hint_btn.disabled = _locked
	_autox_btn.disabled = _locked
	var ad_ok := AdBooster.available(self) or AdBooster.is_showing()
	_hint_ad_btn.visible = ad_ok
	_autox_ad_btn.visible = ad_ok
	_hint_ad_btn.disabled = _locked or AdBooster.is_showing()
	_autox_ad_btn.disabled = _locked or AdBooster.is_showing()


func _flash(text: String) -> void:
	_message.text = text
	_message.visible = true
	get_tree().create_timer(1.0).timeout.connect(func():
		if not _locked:
			_message.visible = false)


func _build_ui() -> void:
	_backdrop = GameBackdrop.make("seance")
	add_child(_backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	add_child(margin)
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 40)
	margin.add_child(layout)

	# Left: title, rules, back.
	var left_panel := PanelContainer.new()
	left_panel.add_theme_stylebox_override("panel", InfoPanel.style())
	layout.add_child(left_panel)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 400
	left.add_theme_constant_override("separation", 22)
	left_panel.add_child(left)
	left.add_child(ModalPanel.button("< Back", quit, Vector2(220, 80)))
	_level_label = _label(40, UiTheme.GOLD)
	left.add_child(_level_label)
	var rules := _label(26, Color(1, 1, 1, 0.85))
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.text = "Place one ghost in every row, every column and every coloured room.\n\nGhosts can't touch, not even diagonally.\n\nTap: X → ghost → clear.\nDrag to mark many X's."
	left.add_child(rules)
	_status = _label(30, UiTheme.MINT)
	left.add_child(_status)

	# Centre: the grid.
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(center)
	_grid = SeanceGridView.new()
	_grid.cell_tapped.connect(_on_cell_tapped)
	_grid.cell_dragged.connect(_on_cell_dragged)
	center.add_child(_grid)

	# Right: coins and boosters.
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
	_autox_btn = ModalPanel.button("", _on_auto_x, Vector2(320, 84))
	right.add_child(_autox_btn)
	_autox_ad_btn = ModalPanel.button("Auto-X: watch ad", _on_auto_x_ad, Vector2(320, 84))
	_autox_ad_btn.visible = false
	right.add_child(_autox_ad_btn)
	right.add_child(ModalPanel.button("Clear board", _on_clear, Vector2(320, 84)))

	_sparkles = SparkleBurst.new()
	add_child(_sparkles)

	_message = _label(88, UiTheme.GOLD)
	_message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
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

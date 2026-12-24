extends MiniGame
## Cursed Vines screen: tap a vine; it slides out if nothing is ahead of its
## tip, otherwise it snaps back and you lose a life. Clear every vine to
## reveal the silhouette. Out of lives → continue for coins, or give up.
## Perfect = no lives lost and no boosters.

const START_LIVES := 3
const GRID_PX := 880.0
const WIN_DELAY := 1.4

var _board: VineBoard
var _grid: VineGridView
var _lives := START_LIVES
var _lost_life := false
var _boosters_used := false
var _locked := false
var _mask_name := ""

var _level_label: Label
var _lives_label: Label
var _left_label: Label
var _coins_label: Label
var _hint_btn: Button
var _message: Label


func _ready() -> void:
	_build_ui()
	GameState.currency_changed.connect(func(_s, _c): _update_hud())


func start(p_level: int) -> void:
	super(p_level)
	_level_label.text = "Cursed Vines — Level %d" % level
	_mask_name = VineMasks.name_for(level)
	_board = VineGenerator.generate(level)
	_grid.setup(_board, GRID_PX)
	_update_hud()


# ---------- play ----------

func _on_vine_tapped(i: int) -> void:
	if _locked:
		return
	if _board.is_free(i):
		Audio.play("swish", randf_range(0.9, 1.15))
		_grid.slide_out(i)
		_board.remove(i)
		if _grid.hint == i:
			_grid.hint = -1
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
	_message.text = "You uncovered a %s!" % _mask_name
	_message.visible = true
	get_tree().create_timer(WIN_DELAY).timeout.connect(finish.bind(true, perfect))


func _out_of_lives() -> void:
	_locked = true
	var m := ModalPanel.open(self, "Out of lives")
	m.content.add_child(ModalPanel.label("The vines tangled you up!", 32))
	var cont := ModalPanel.button("Continue +1 life: %d coins" % Economy.PRICE_CONTINUE, func():
		if GameState.spend_coins(Economy.PRICE_CONTINUE):
			_boosters_used = true
			_lives = 1
			_locked = false
			_update_hud()
			m.close()
		, Vector2(460, 84))
	cont.disabled = GameState.coins < Economy.PRICE_CONTINUE
	var give_up := ModalPanel.button("Give up", func():
		m.close()
		finish(false))
	m.add_button_row([give_up, cont])
	# TODO (M5): "Continue with an ad" option.


func _on_hint() -> void:
	if _locked:
		return
	var free := _board.free_vines()
	if free.is_empty():
		return
	if not GameState.spend_coins(Economy.PRICE_HINT):
		_flash("Not enough coins")
		return
	_boosters_used = true
	_grid.hint = free[0]
	Audio.play("sparkle")


# ---------- view ----------

func _update_hud() -> void:
	var hearts := ""
	for i in START_LIVES:
		hearts += "♥ " if i < _lives else "♡ "
	if _lives > START_LIVES:
		hearts = "♥ ×%d" % _lives
	_lives_label.text = hearts.strip_edges()
	_left_label.text = "Vines left: %d" % _board.remaining() if _board else ""
	_coins_label.text = "%d coins" % GameState.coins
	_hint_btn.text = "Hint: %d coins" % Economy.PRICE_HINT
	_hint_btn.disabled = _locked


func _flash(text: String) -> void:
	_message.text = text
	_message.visible = true
	get_tree().create_timer(1.0).timeout.connect(func():
		if not _locked:
			_message.visible = false)


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = UiTheme.DARK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 32)
	add_child(margin)
	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 40)
	margin.add_child(layout)

	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 430
	left.add_theme_constant_override("separation", 22)
	layout.add_child(left)
	left.add_child(ModalPanel.button("< Back", quit, Vector2(220, 80)))
	_level_label = _label(36, UiTheme.GOLD)
	left.add_child(_level_label)
	var rules := _label(26, Color(1, 1, 1, 0.85))
	rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rules.text = "Tap a vine to pull it out the way its arrow points.\n\nIf another vine is in the way, it snaps back and you lose a life."
	left.add_child(rules)
	_lives_label = _label(56, Color("e8505b"))
	left.add_child(_lives_label)
	_left_label = _label(30, UiTheme.MINT)
	left.add_child(_left_label)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout.add_child(center)
	_grid = VineGridView.new()
	_grid.vine_tapped.connect(_on_vine_tapped)
	center.add_child(_grid)

	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 24)
	layout.add_child(right)
	_coins_label = _label(34, Color.WHITE)
	right.add_child(_coins_label)
	_hint_btn = ModalPanel.button("", _on_hint, Vector2(320, 84))
	right.add_child(_hint_btn)

	_message = _label(80, UiTheme.GOLD)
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

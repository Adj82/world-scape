extends MiniGame
## Potion Sort screen: input, layout and boosters.
## The rules live in PotionBoard; levels come from PotionGenerator.
## Perfect = no undo and no extra bottle used (any undo counts, even free ones;
## an extra bottle from an ad counts too).
## Levels are generated on a worker thread (LevelBrewer) with a "Brewing…"
## note if it takes a moment, and the next level is pre-brewed during play.

const FREE_UNDOS := 5
const UNDOS_PER_PACK := 5
const MAX_PER_ROW := 8
const WIN_DELAY := 1.2
const BREW_NOTE_DELAY := 0.15     # only mention brewing if it takes this long
const AD_PLACEMENT := "potion_extra_bottle"
const HAUNT := "inkmite"          # haunted levels: Inkmite blots (PotionBlots)
const RULES_LEVELS := 3           # the rules line shows up to this level

var _start_board: PotionBoard
var _board: PotionBoard
var _blots: Dictionary = {}       # haunted levels: the level's blots (PotionBlots keys)
var _hidden: Dictionary = {}      # blots not uncovered yet
var _history: Array = []          # [from, to, amount] per pour, for undo
var _selected := -1
var _undos_left := FREE_UNDOS
var _extra_bottle := false
var _boosters_used := false
var _locked := false              # true once won, or while the level brews
var _brewing := false
var _brew_time := 0.0

var _bottle_rows: VBoxContainer
var _bottle_views: Array[PotionBottleView] = []
var _fx: _PourFx
var _sparkles: SparkleBurst
var _level_label: Label
var _coins_label: CurrencyChip
var _undo_btn: Button
var _bottle_btn: Button
var _bottle_ad_btn: Button
var _message: Label
var _rules: Label                  # the rules, shown on the first levels
var _hint: Nudge                   # level 1: Wisp's paw shows the first pour
var _hint_move: Array = []         # [from, to]


func _ready() -> void:
	_build_ui()
	GameState.currency_changed.connect(func(_s, _c): _update_buttons())
	# Ads load in the background: re-check now and then whether to offer one.
	var t := Timer.new()
	t.wait_time = 1.0
	t.autostart = true
	t.timeout.connect(_update_buttons)
	add_child(t)


func start(p_level: int) -> void:
	super(p_level)
	_level_label.text = "Potion Sort — Level %d" % level + ("  ·  Haunted" if haunted else "")
	_rules.visible = level <= RULES_LEVELS
	_locked = true
	_brewing = true
	_brew_time = 0.0
	_update_buttons()
	_poll_brew()


func _process(delta: float) -> void:
	if _brewing:
		_brew_time += delta
		if _brew_time >= BREW_NOTE_DELAY and not _message.visible:
			_show_message("Brewing…", 0.0)
		_poll_brew()


static func _brew_key(lv: int) -> String:
	return "potion:%d" % lv


func _poll_brew() -> void:
	var board = LevelBrewer.poll(_brew_key(level), PotionGenerator.generate.bind(level))
	if board == null:
		return
	_brewing = false
	_locked = false
	_message.visible = false
	_start_board = board   # shared with the cache: never changed, only copied
	if haunted:
		_blots = PotionBlots.pick(_start_board, level)
	_reset_board()
	_start_hint()
	if haunted:
		HauntedCard.show(self, HAUNT, "An Inkmite got into the potions! Blotted layers stay hidden until you pour off what's above them.")
	# Pre-brew the next level while this one is played.
	LevelBrewer.request(_brew_key(level + 1), PotionGenerator.generate.bind(level + 1))


# ---------- play ----------

func _on_bottle_pressed(i: int) -> void:
	if _locked:
		return
	if _selected == -1:
		_selected = i if _can_pick(i) else -1
	elif _selected == i:
		_selected = -1
	elif _board.can_pour(_selected, i):
		var colour: Color = PotionBottleView.PALETTE[_board.bottles[_selected].back()]
		_history.append([_selected, i, _board.pour(_selected, i)])
		_bottle_views[_selected].tilt_toward(signf(i - _selected))
		_fx.pour(_bottle_views[_selected], _bottle_views[i], colour)
		Audio.play("pour", randf_range(0.95, 1.08))
		if not PotionBlots.reveal(_board, _hidden).is_empty():
			Audio.play("blop", randf_range(0.95, 1.1))
		if _board.is_bottle_complete(i):
			Audio.play("chime")
		_selected = -1
		_end_hint()
	else:
		# Tapping another bottle that can't receive switches the selection.
		_selected = i if _can_pick(i) else -1
	_refresh()
	if _board.is_solved():
		_win()


## Level 1 shows the first pour: the paw taps the bottle to pour from, then
## the one to pour into, and leaves after the first pour.
func _start_hint() -> void:
	if level != 1 or _hint != null:
		return
	var moves = PotionSolver.solve(_board)
	if moves == null or moves.is_empty():
		return
	_hint_move = moves[0]
	_hint = Nudge.paw_follow(self, func():
		if _hint_move.is_empty():   # the first pour is made: the paw is on its way out
			return null
		var i: int = _hint_move[1] if _selected == _hint_move[0] else _hint_move[0]
		if _locked or i >= _bottle_views.size() or not is_instance_valid(_bottle_views[i]):
			return null
		return _bottle_views[i].get_global_rect().get_center())


func _end_hint() -> void:
	if is_instance_valid(_hint):
		_hint.queue_free()
	_hint_move = []


func _can_pick(i: int) -> bool:
	return not _board.bottles[i].is_empty() and not _board.is_bottle_complete(i)


func _win() -> void:
	_locked = true
	Audio.play("win")
	_selected = -1
	_refresh()
	_show_message("Solved!" if _boosters_used else "Perfect!", 0.0)
	_sparkles.burst(_sparkles.size / 2.0, 90)
	_sparkles.shower(40)
	get_tree().create_timer(WIN_DELAY).timeout.connect(finish.bind(true, not _boosters_used))


func _reset_board() -> void:
	_board = _start_board.duplicate_board()
	if _extra_bottle:
		_board.bottles.append([])
	_hidden = _blots.duplicate()
	_history.clear()
	_selected = -1
	_rebuild_bottles()


# ---------- boosters ----------

func _on_undo() -> void:
	if _locked:
		return
	if _undos_left <= 0:
		if GameState.spend_coins(Economy.PRICE_UNDO_PACK):
			_undos_left += UNDOS_PER_PACK
		else:
			_show_message("Not enough coins", 1.0)
		_refresh()
		return
	if _history.is_empty():
		return
	var m: Array = _history.pop_back()
	_board.unpour(m[0], m[1], m[2])
	PotionBlots.reveal(_board, _hidden)
	_undos_left -= 1
	_boosters_used = true
	_selected = -1
	_refresh()


func _on_extra_bottle() -> void:
	if _locked or _extra_bottle:
		return
	if not GameState.spend_coins(Economy.PRICE_EXTRA_BOTTLE):
		_show_message("Not enough coins", 1.0)
		return
	_add_extra_bottle()


func _on_extra_bottle_ad() -> void:
	if _locked or _extra_bottle:
		return
	AdBooster.show(self, AD_PLACEMENT, func():
		if _locked or _extra_bottle:
			return
		Audio.play("reward")
		_add_extra_bottle())
	_update_buttons()


func _add_extra_bottle() -> void:
	_extra_bottle = true
	_boosters_used = true
	_board.bottles.append([])
	_selected = -1
	_rebuild_bottles()


func _on_restart() -> void:
	if not _locked:
		_reset_board()


# ---------- view ----------

func _rebuild_bottles() -> void:
	for row in _bottle_rows.get_children():
		_bottle_rows.remove_child(row)
		row.queue_free()
	_bottle_views.clear()

	var count := _board.bottles.size()
	var rows := ceili(float(count) / MAX_PER_ROW)
	var per_row := ceili(float(count) / rows)
	var row: HBoxContainer
	for i in count:
		if i % per_row == 0:
			row = HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", 36)
			_bottle_rows.add_child(row)
		var v := PotionBottleView.new()
		v.index = i
		v.pressed.connect(_on_bottle_pressed)
		row.add_child(v)
		_bottle_views.append(v)
	_refresh()


func _refresh() -> void:
	for i in _bottle_views.size():
		_bottle_views[i].set_contents(_board.bottles[i], _board.is_bottle_complete(i),
				PotionBlots.layers_of(_hidden, i))
		_bottle_views[i].set_selected(i == _selected)
	_update_buttons()


func _update_buttons() -> void:
	if _undo_btn == null:
		return
	_coins_label.set_value(GameState.coins)
	if _undos_left > 0:
		_undo_btn.text = "Undo (%d)" % _undos_left
		_undo_btn.disabled = _locked or _history.is_empty()
	else:
		_undo_btn.text = "+%d Undos: %d coins" % [UNDOS_PER_PACK, Economy.PRICE_UNDO_PACK]
		_undo_btn.disabled = _locked
	_bottle_btn.text = "+1 Bottle: %d coins" % Economy.PRICE_EXTRA_BOTTLE
	_bottle_btn.disabled = _locked or _extra_bottle
	_bottle_ad_btn.visible = not _extra_bottle and (AdBooster.available(self) or AdBooster.is_showing())
	_bottle_ad_btn.disabled = _locked or AdBooster.is_showing()


## Shows text over the board; hide_after <= 0 keeps it up.
func _show_message(text: String, hide_after: float) -> void:
	_message.text = text
	_message.visible = true
	if hide_after > 0.0:
		get_tree().create_timer(hide_after).timeout.connect(_hide_message)


func _hide_message() -> void:
	if not _locked:
		_message.visible = false


func _build_ui() -> void:
	add_child(GameBackdrop.make("lab"))

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 20)
	margin.add_child(layout)

	var top := HBoxContainer.new()
	layout.add_child(top)
	top.add_child(_make_button("< Back", quit))
	_level_label = _make_label(44)
	_level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_level_label)
	_coins_label = CurrencyChip.make("coin", 34)
	_coins_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(_coins_label)
	_rules = _make_label(28)
	_rules.text = "Tap a bottle, then another, to pour its top colour. A colour can only go onto the same colour or into an empty bottle. Fill every bottle with one colour!"
	_rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rules.add_theme_color_override("font_color", Color("a8e6cf"))
	_rules.add_theme_color_override("font_outline_color", Color("1b1424"))
	_rules.add_theme_constant_override("outline_size", 8)
	_rules.visible = false
	layout.add_child(_rules)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(body)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(center)
	_bottle_rows = VBoxContainer.new()
	_bottle_rows.add_theme_constant_override("separation", 70)
	center.add_child(_bottle_rows)
	var shelves := _Shelves.new()
	shelves.rows = _bottle_rows
	center.add_child(shelves)
	center.move_child(shelves, 0)

	var side_panel := VBoxContainer.new()
	side_panel.alignment = BoxContainer.ALIGNMENT_CENTER
	side_panel.add_theme_constant_override("separation", 24)
	body.add_child(side_panel)
	_undo_btn = _make_button("", _on_undo)
	side_panel.add_child(_undo_btn)
	_bottle_btn = _make_button("", _on_extra_bottle)
	side_panel.add_child(_bottle_btn)
	_bottle_ad_btn = _make_button("+1 Bottle: watch ad", _on_extra_bottle_ad)
	_bottle_ad_btn.visible = false
	side_panel.add_child(_bottle_ad_btn)
	side_panel.add_child(_make_button("Restart", _on_restart))

	_fx = _PourFx.new()
	add_child(_fx)
	_sparkles = SparkleBurst.new()
	add_child(_sparkles)

	_message = _make_label(96)
	_message.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message.add_theme_color_override("font_color", Color("f4c77b"))
	_message.add_theme_color_override("font_outline_color", Color("1b1424"))
	_message.add_theme_constant_override("outline_size", 16)
	_message.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message.visible = false
	add_child(_message)


func _make_label(font_size: int) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	return l


func _make_button(text: String, on_pressed: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 84)
	b.add_theme_font_size_override("font_size", 30)
	b.pressed.connect(on_pressed)
	return b


## A wooden shelf under each row of bottles, with brackets into the wall.
class _Shelves extends Control:
	var rows: VBoxContainer

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(_delta: float) -> void:
		queue_redraw()   # rows move when bottles are added

	func _draw() -> void:
		if rows == null:
			return
		var me := get_global_transform().affine_inverse()
		for row in rows.get_children():
			var r: Rect2 = (row as Control).get_global_rect()
			var y := (me * Vector2(0, r.end.y)).y - 8.0
			var x0 := (me * r.position).x - 46.0
			var x1 := (me * r.end).x + 46.0
			for bx in [x0 + 40.0, x1 - 52.0]:
				draw_colored_polygon(PackedVector2Array([Vector2(bx, y + 20), Vector2(bx + 12, y + 20),
						Vector2(bx + 12, y + 70), Vector2(bx, y + 40)]), Color("3a2a20"))
			draw_rect(Rect2(x0, y + 26, x1 - x0, 10), Color(0, 0, 0, 0.3))
			draw_rect(Rect2(x0, y, x1 - x0, 24), Color("4e3829"))
			draw_rect(Rect2(x0, y, x1 - x0, 6), Color("7a5a40"))
			for k in int((x1 - x0) / 90.0):
				draw_line(Vector2(x0 + 40 + k * 90, y + 10), Vector2(x0 + 70 + k * 90, y + 12), Color(0, 0, 0, 0.15), 2.0)


## Streams of potion arcing from one bottle's mouth into another's.
class _PourFx extends Control:
	const TIME := 0.32
	var _streams: Array = []   # [from view, to view, colour, start time]
	var _t := 0.0

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func pour(from: PotionBottleView, to: PotionBottleView, colour: Color) -> void:
		_streams.append([from, to, colour, _t])

	func _process(delta: float) -> void:
		_t += delta
		_streams = _streams.filter(func(s): return _t - float(s[3]) < TIME and is_instance_valid(s[0]) and is_instance_valid(s[1]))
		queue_redraw()

	func _draw() -> void:
		var me := get_global_transform().affine_inverse()
		for s in _streams:
			var k: float = (_t - float(s[3])) / TIME
			var a: Vector2 = me * (s[0] as PotionBottleView).mouth_global()
			var b: Vector2 = me * (s[1] as PotionBottleView).mouth_global() + Vector2(0, 30)
			var top := Vector2((a.x + b.x) / 2.0, minf(a.y, b.y) - 90.0)
			var pts := PackedVector2Array()
			var start := clampf(k * 1.6 - 0.6, 0.0, 1.0)   # the tail follows the head
			var end := clampf(k * 1.6, 0.0, 1.0)
			for j in 17:
				var t := lerpf(start, end, j / 16.0)
				pts.append(a.lerp(top, t).lerp(top.lerp(b, t), t))
			var col: Color = s[2]
			if pts.size() > 1:
				draw_polyline(pts, Color(col, 0.35), 16.0, true)
				draw_polyline(pts, col, 8.0, true)
				draw_circle(pts[pts.size() - 1], 6.0, col)


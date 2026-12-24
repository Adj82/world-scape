extends Control
## Temporary hub: shows currencies and a button per mini-game.
## Will be replaced by the mansion view in M2.

var _currency_label: Label


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("1b1424")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	center.add_child(box)

	var title := Label.new()
	title.text = "world-scape"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 72)
	title.add_theme_color_override("font_color", Color("f4c77b"))
	box.add_child(title)

	_currency_label = Label.new()
	_currency_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_currency_label.add_theme_font_size_override("font_size", 36)
	box.add_child(_currency_label)

	var r := GameState.last_result
	if r:
		var result_label := Label.new()
		result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		result_label.add_theme_font_size_override("font_size", 28)
		result_label.text = ("Level %d won!  +%d ★  +%d coins" % [r.level, r.stars, r.coins]) \
				if r.won else "Level %d not completed" % r.level
		box.add_child(result_label)

	for game_id in SceneRouter.MINIGAMES:
		var info: Dictionary = SceneRouter.MINIGAMES[game_id]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(520, 96)
		btn.add_theme_font_size_override("font_size", 36)
		if SceneRouter.is_available(game_id):
			btn.text = "%s — Level %d" % [info.name, GameState.get_level(game_id)]
			btn.pressed.connect(SceneRouter.start_minigame.bind(game_id))
		else:
			btn.text = "%s (coming soon)" % info.name
			btn.disabled = true
		box.add_child(btn)

	GameState.currency_changed.connect(_update_currency)
	_update_currency(GameState.stars, GameState.coins)


func _update_currency(stars: int, coins: int) -> void:
	_currency_label.text = "★ %d     🪙 %d" % [stars, coins]

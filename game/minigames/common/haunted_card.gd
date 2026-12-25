class_name HauntedCard
extends RefCounted
## The card a haunted level opens with (docs/MISCHIEFS.md): the Mischief behind
## the level's obstacle, one line on what it does, and the double coins.
## Shown once per haunted level (flag haunted_<game>_<level>), so a retry
## goes straight back to the board.

const PICTURE_H := 150.0


## Returns the card, or null when this level's card was already seen.
static func show(game: MiniGame, kind: String, what: String) -> ModalPanel:
	var flag := "haunted_%s_%d" % [game.game_id, game.level]
	if GameState.has_flag(flag):
		return null
	GameState.set_flag(flag)
	var m := ModalPanel.open(game, "Haunted level!")
	var row := CenterContainer.new()
	row.add_child(_Critter.new(kind))
	m.content.add_child(row)
	var text := ModalPanel.label(what, 30)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 680
	m.content.add_child(text)
	var coins := ModalPanel.label("Coins ×%d for this level!" % Economy.HAUNTED_COIN_MULTIPLIER, 34)
	coins.add_theme_color_override("font_color", UiTheme.GOLD)
	m.content.add_child(coins)
	m.add_button_row([ModalPanel.primary("Let's go!", m.close)])
	Audio.play(str(MischiefArt.info(kind).sfx))
	Audio.play("giggle")
	return m


## The Mischief, bobbing gently.
class _Critter extends Control:
	var kind := ""
	var _t := 0.0

	func _init(p_kind: String) -> void:
		kind = p_kind
		custom_minimum_size = Vector2(260, PICTURE_H + 30)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var s := PICTURE_H / maxf(1.0, MischiefArt.height_px(kind))
		var feet := Vector2(size.x * 0.5, size.y - 14 + sin(_t * 2.2) * 5.0)
		MischiefArt.draw(self, feet, kind, false, _t, 1.0, s)

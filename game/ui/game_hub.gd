class_name GameHub
extends RefCounted
## Game hub (GDD §8.5): one card per mini-game, with its picture, its next
## level, and a "Haunted level!" badge when that level is a haunted one.
## All games pay the same ★, so the player picks freely. A running perfect
## streak (GameState.perfect_streak) shows what the next perfect win pays.

const CARD := Vector2(380, 330)


static func open(parent: Node) -> ModalPanel:
	var m := ModalPanel.open(parent, "Play a puzzle", 1320.0)
	var hint := ModalPanel.label("Win levels to earn ★ for repairs", 28)
	hint.add_theme_color_override("font_color", UiTheme.MINT)
	m.content.add_child(hint)
	if GameState.perfect_streak > 0:
		var streak := ModalPanel.label("Perfect streak ×%d: the next perfect win pays +%d coins"
				% [GameState.perfect_streak, Economy.streak_bonus(GameState.perfect_streak + 1)], 26)
		streak.add_theme_color_override("font_color", UiTheme.GOLD)
		m.content.add_child(streak)
	var cards: Array = []
	for game_id in SceneRouter.MINIGAMES:
		cards.append(_card(game_id))
	var row := m.add_button_row(cards)
	row.add_theme_constant_override("separation", 34)
	m.add_button_row([ModalPanel.button("Back", m.close)])
	return m


static func _card(game_id: String) -> Button:
	var info: Dictionary = SceneRouter.MINIGAMES[game_id]
	var b := ModalPanel.button("", SceneRouter.start_minigame.bind(game_id), CARD)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	var pic := _Picture.new()
	pic.game_id = game_id
	pic.custom_minimum_size = Vector2(CARD.x, 170)
	box.add_child(pic)
	box.add_child(_label(info.name, 36, UiTheme.TEXT))
	if not SceneRouter.is_available(game_id):
		b.disabled = true
		box.add_child(_label("Coming soon", 26, Color("7d7389")))
		return b
	var level := GameState.get_level(game_id)
	box.add_child(_label("Level %d" % level, 28, UiTheme.GOLD))
	if Economy.is_haunted(level):
		var h := _label("Haunted level!  Coins ×%d" % Economy.HAUNTED_COIN_MULTIPLIER, 22, UiTheme.MINT)
		box.add_child(h)
		pic.haunted = true
	return b


static func _label(text: String, size: int, col: Color) -> Label:
	var l := ModalPanel.label(text, size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## The game's picture (IconArt.game), gently moving; a haunted level glows mint.
class _Picture extends Control:
	var game_id := ""
	var haunted := false
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size / 2.0 + Vector2(0, 6)
		if haunted:
			GameBackdrop.glow(self, c, 120.0, Color(UiTheme.MINT, 0.25 + 0.1 * sin(_t * 3.0)))
		IconArt.game(self, game_id, c, 160.0, _t)

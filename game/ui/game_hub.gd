class_name GameHub
extends RefCounted
## Game hub (GDD §8.5): one card per mini-game, each showing its next level.
## All games pay the same ★, so the player picks freely.


static func open(parent: Node) -> ModalPanel:
	var m := ModalPanel.open(parent, "Play a puzzle", 1300.0)
	m.content.add_child(ModalPanel.label("Win levels to earn ★ for repairs", 28))
	var cards: Array = []
	for game_id in SceneRouter.MINIGAMES:
		var info: Dictionary = SceneRouter.MINIGAMES[game_id]
		var b := ModalPanel.button("", SceneRouter.start_minigame.bind(game_id), Vector2(360, 220))
		b.add_theme_font_size_override("font_size", 34)
		if SceneRouter.is_available(game_id):
			b.text = "%s\nLevel %d" % [info.name, GameState.get_level(game_id)]
		else:
			b.text = "%s\nComing soon" % info.name
			b.disabled = true
		cards.append(b)
	m.add_button_row(cards)
	m.add_button_row([ModalPanel.button("Back", m.close)])
	return m

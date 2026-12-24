class_name ResultPopup
extends RefCounted
## Result popup shown over a mini-game when a level ends (GDD §8.7).
## TODO (M5): "×2 coins with ad" button once ads exist.


static func show_for(parent: Node, result: MiniGameResult, game_name: String) -> ModalPanel:
	var title := "Level %d complete!" % result.level if result.won \
			else "Level %d not completed" % result.level
	var m := ModalPanel.open(parent, title)
	m.content.add_child(ModalPanel.label(game_name, 32))

	if result.won:
		Audio.play("coin")
		if result.perfect:
			var p := ModalPanel.label("Perfect!", 40)
			p.add_theme_color_override("font_color", UiTheme.MINT)
			m.content.add_child(p)
		m.content.add_child(ModalPanel.label("+%d ★     +%d coins" % [result.stars, result.coins], 48))

	var again := "Next level" if result.won else "Try again"
	m.add_button_row([
		ModalPanel.button("Mansion", SceneRouter.go_to_hub),
		ModalPanel.button(again, SceneRouter.start_minigame.bind(result.game_id)),
	])
	return m

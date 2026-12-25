class_name EndingCard
extends RefCounted
## The closing card shown once after the finale (text in rooms.json "ending"):
## the whole cast waving goodbye, a thank-you, a few totals and a note that
## more rooms are coming. Await the returned panel's `closed` signal.


static func open(parent: Node) -> ModalPanel:
	var e := MansionData.ending()
	var m := ModalPanel.open(parent, e.get("title", "The mansion is restored!"), 1150.0)
	m.content.add_child(Cast.new())
	m.content.add_child(ModalPanel.label(e.get("text", ""), 32))

	var stars := 0
	for room in MansionData.rooms():
		stars += MansionData.room_total_cost(room)
	var puzzles := 0
	for v in GameState.minigame_levels.values():
		puzzles += maxi(0, int(v) - 1)
	var stats := ModalPanel.label("%d rooms restored   ·   %d ★ spent   ·   %d puzzles solved"
			% [MansionData.rooms().size(), stars, puzzles], 28)
	stats.add_theme_color_override("font_color", UiTheme.GOLD)
	m.content.add_child(stats)

	var note := ModalPanel.label(e.get("note", ""), 24)
	note.add_theme_color_override("font_color", UiTheme.MINT)
	note.custom_minimum_size.x = 1000
	m.content.add_child(note)
	m.add_button_row([ModalPanel.primary(e.get("button", "OK"), m.close, Vector2(340, 84))])
	return m


## Every ghost in a row, bobbing, with Wisp in the middle.
class Cast extends Control:
	var _t := 0.0
	var _names: Array = []

	func _init() -> void:
		custom_minimum_size = Vector2(1060, 210)
		_names = MansionData.ghost_names()

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var n := _names.size() + 1
		var mid := int(n / 2.0)
		var step := size.x / n
		var k := 0
		for i in n:
			var c := Vector2(step * (i + 0.5), 115 + sin(_t * 2.4 + i * 0.9) * 8.0)
			if i == mid:
				GhostArt.draw(self, c + Vector2(0, -6), 0.62, true)
			else:
				GhostArt.draw(self, c, 0.55, false, 1.0, _names[k], "gold")
				k += 1

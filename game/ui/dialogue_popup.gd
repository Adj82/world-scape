class_name DialoguePopup
extends RefCounted
## Ghost dialogue (GDD §8.8): portrait + text, one line per tap.
## lines: Array of {"speaker": String, "text": String}.
## Await the returned ModalPanel's `closed` signal to continue afterwards.


static func play(parent: Node, lines: Array) -> ModalPanel:
	var m := ModalPanel.open(parent, "", 1100.0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	m.content.add_child(row)

	var portrait := GhostPortrait.new()
	row.add_child(portrait)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 12)
	row.add_child(col)
	var speaker := ModalPanel.label("", 34)
	speaker.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	speaker.add_theme_color_override("font_color", UiTheme.MINT)
	col.add_child(speaker)
	var text := ModalPanel.label("", 32)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text.custom_minimum_size = Vector2(760, 150)
	col.add_child(text)

	var state := {"i": 0}
	var show_line := func():
		var line: Dictionary = lines[state.i]
		speaker.text = line.get("speaker", "")
		text.text = line.get("text", "")
		portrait.is_cat = line.get("speaker", "") == "Wisp"
		portrait.queue_redraw()

	var next_btn := Button.new()
	next_btn.custom_minimum_size = Vector2(260, 84)
	next_btn.pressed.connect(func():
		state.i += 1
		if state.i >= lines.size():
			m.close()
		else:
			next_btn.text = "Next" if state.i < lines.size() - 1 else "OK"
			show_line.call())
	next_btn.text = "Next" if lines.size() > 1 else "OK"
	m.add_button_row([next_btn])
	show_line.call()
	return m


## Placeholder portrait: a round mint ghost, or Wisp the cat (ears).
class GhostPortrait extends Control:
	var is_cat := false

	func _init() -> void:
		custom_minimum_size = Vector2(200, 200)

	func _draw() -> void:
		GhostArt.draw(self, Vector2(100, 90), 1.0, is_cat)

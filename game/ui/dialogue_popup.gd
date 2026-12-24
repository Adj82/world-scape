class_name DialoguePopup
extends RefCounted
## Ghost dialogue (GDD §8.8): portrait + text, one line per tap.
## lines: Array of {"speaker": String, "text": String}.
## Await the returned ModalPanel's `closed` signal to continue afterwards.
## docked = true keeps the scene visible above the box (used by the finale).

const LETTER_SPEAKER := "A letter"


static func play(parent: Node, lines: Array, docked: bool = false) -> ModalPanel:
	var m := ModalPanel.open(parent, "", 1100.0)
	if docked:
		m.dock_bottom()
		m._center.anchor_top = 0.62
	if lines.is_empty():
		m.close.call_deferred()
		return m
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
		var who: String = line.get("speaker", "")
		speaker.text = who
		text.text = line.get("text", "")
		portrait.who = who
		portrait.queue_redraw()

	var next_btn := Button.new()
	next_btn.custom_minimum_size = Vector2(260, 84)
	next_btn.pressed.connect(func():
		state.i += 1
		if state.i >= lines.size():
			m.close()
		else:
			Audio.play("page", randf_range(0.95, 1.05), -4.0)
			next_btn.text = "Next" if state.i < lines.size() - 1 else "OK"
			show_line.call())
	next_btn.text = "Next" if lines.size() > 1 else "OK"
	m.add_button_row([next_btn])
	show_line.call()
	return m


## Placeholder portrait: a round mint ghost with its accessory, Wisp the cat
## (ears), or a sealed envelope for the letter.
class GhostPortrait extends Control:
	var who := ""

	func _init() -> void:
		custom_minimum_size = Vector2(200, 200)

	func _draw() -> void:
		if who == DialoguePopup.LETTER_SPEAKER:
			_draw_letter()
			return
		GhostArt.draw(self, Vector2(100, 90), 1.0, who == "Wisp", 1.0, who)

	func _draw_letter() -> void:
		var r := Rect2(16, 46, 168, 112)
		draw_rect(r, Color("f6eedc"))
		draw_rect(r, Color("c8b48c"), false, 3.0)
		draw_colored_polygon(PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0),
				r.get_center() + Vector2(0, 10)]), Color("e8dcc0"))
		draw_polyline(PackedVector2Array([r.position, r.get_center() + Vector2(0, 10), r.position + Vector2(r.size.x, 0)]),
				Color("c8b48c"), 3.0)
		draw_circle(r.get_center() + Vector2(0, 10), 15, Color("c8553d"))   # wax seal
		draw_circle(r.get_center() + Vector2(0, 10), 8, Color("a8402c"))

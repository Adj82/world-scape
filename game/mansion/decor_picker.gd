class_name DecorPicker
extends RefCounted
## Decor picker (GDD §8.4): 3 styles, applied live so the player sees them
## on the room behind the panel. All styles are free during the MVP.
## on_change() is called after every pick so the room can redraw.


static func open(parent: Node, t: Dictionary, on_change: Callable) -> ModalPanel:
	var m := ModalPanel.open(parent, "Choose a style: %s" % t.name, 900.0)
	m.dock_bottom()
	var colors: Array[Color] = RoomView.WALL_STYLES if t.get("kind", "item") == "wall" else RoomView.ITEM_STYLES
	var buttons: Array[Button] = []
	var select := func(style: int):
		Audio.play("chime", 1.0 + style * 0.06, -6.0)
		GameState.set_decor(t.id, style)
		for i in buttons.size():
			buttons[i].text = ("✔ Style %d" if i == style else "Style %d") % (i + 1)
		on_change.call()

	for i in MansionData.style_count(t):
		var b := ModalPanel.button("", select.bind(i), Vector2(240, 96))
		var box := StyleBoxFlat.new()
		box.bg_color = colors[i % colors.size()]
		box.border_color = UiTheme.GOLD
		box.set_border_width_all(3)
		box.set_corner_radius_all(16)
		for state in ["normal", "hover", "pressed"]:
			b.add_theme_stylebox_override(state, box)
		b.add_theme_color_override("font_pressed_color", Color.WHITE)
		b.add_theme_color_override("font_hover_pressed_color", Color.WHITE)
		buttons.append(b)
	m.add_button_row(buttons)
	m.add_button_row([ModalPanel.button("Done", m.close)])
	select.call(int(GameState.decor_choices.get(t.id, 0)))
	return m

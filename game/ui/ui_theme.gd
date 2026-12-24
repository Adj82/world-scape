class_name UiTheme
extends RefCounted
## Builds the shared UI theme in code (colours from docs/ART_STYLE.md).
## SceneRouter applies it to the root window, so every Control inherits it.

const PANEL := Color("2a1f38")
const GOLD := Color("f4c77b")
const TEXT := Color("ffffff")
const DARK := Color("1b1424")
const MINT := Color("a8f0e0")


static func build() -> Theme:
	var t := Theme.new()
	t.default_font_size = 30

	t.set_stylebox("normal", "Button", _box(Color("3a2d4f"), GOLD, 3))
	t.set_stylebox("hover", "Button", _box(Color("4a3a63"), GOLD, 3))
	t.set_stylebox("pressed", "Button", _box(GOLD, GOLD, 3))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("disabled", "Button", _box(Color("2a2333"), Color("4a4255"), 3))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", TEXT)
	t.set_color("font_pressed_color", "Button", DARK)
	t.set_color("font_hover_pressed_color", "Button", DARK)
	t.set_color("font_disabled_color", "Button", Color("7d7389"))

	t.set_stylebox("panel", "PanelContainer", _box(PANEL, GOLD, 4, 28, 36))
	t.set_color("font_color", "Label", TEXT)
	return t


static func _box(bg: Color, border: Color, border_w: int, radius: int = 16, pad: int = 18) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	return s

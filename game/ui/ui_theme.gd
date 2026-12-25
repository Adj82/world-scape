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
	t.set_stylebox("pressed", "Button", _box(GOLD, GOLD, 3, 16, 18, 2))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_stylebox("disabled", "Button", _box(Color("2a2333"), Color("4a4255"), 3, 16, 18, 0))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", TEXT)
	t.set_color("font_pressed_color", "Button", DARK)
	t.set_color("font_hover_pressed_color", "Button", DARK)
	t.set_color("font_disabled_color", "Button", Color("7d7389"))

	# The main action on a screen (Play, Next level, Let's go!): solid gold.
	t.set_type_variation("PrimaryButton", "Button")
	t.set_stylebox("normal", "PrimaryButton", _box(GOLD, Color("ffe6b0"), 3))
	t.set_stylebox("hover", "PrimaryButton", _box(Color("ffd897"), Color("fff2d0"), 3))
	t.set_stylebox("pressed", "PrimaryButton", _box(Color("d9a85a"), GOLD, 3, 16, 18, 2))
	t.set_stylebox("disabled", "PrimaryButton", _box(Color("5a4a3a"), Color("6a5a48"), 3))
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		t.set_color(c, "PrimaryButton", DARK)

	var panel := _box(PANEL, GOLD, 4, 28, 36, 18)
	panel.shadow_color = Color(0, 0, 0, 0.45)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_color("font_color", "Label", TEXT)
	return t


## shadow = drop shadow size (buttons sit a little above the screen; pressed ones less).
static func _box(bg: Color, border: Color, border_w: int, radius: int = 16, pad: int = 18, shadow: int = 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.shadow_color = Color(0, 0, 0, 0.32)
	s.shadow_size = shadow
	s.shadow_offset = Vector2(0, shadow * 0.5)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	return s

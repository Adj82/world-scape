class_name CurrencyChip
extends PanelContainer
## A pill showing stars or coins with a drawn icon. When the value changes the
## number counts to it and the icon pops (gold when it goes up).

var kind := "coin"
var _value := -1
var _shown := 0.0
var _label: Label
var _icon: _Icon
var _tween: Tween


static func make(p_kind: String, font_size: int = 36) -> CurrencyChip:
	var c := CurrencyChip.new()
	c.kind = p_kind
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UiTheme.DARK, 0.78)
	sb.border_color = Color(UiTheme.GOLD, 0.4)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(40)
	sb.content_margin_left = 10
	sb.content_margin_right = 22
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	c.add_theme_stylebox_override("panel", sb)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	c.add_child(row)
	c._icon = _Icon.new()
	c._icon.kind = p_kind
	c._icon.custom_minimum_size = Vector2.ONE * font_size * 1.35
	row.add_child(c._icon)
	c._label = Label.new()
	c._label.add_theme_font_size_override("font_size", font_size)
	c._label.add_theme_color_override("font_color", UiTheme.GOLD if p_kind == "star" else UiTheme.TEXT)
	c._label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(c._label)
	return c


func set_value(v: int, animate: bool = true) -> void:
	if v == _value:
		return
	var up := v > _value
	var first := _value < 0
	_value = v
	if first or not animate or not is_inside_tree():
		_shown = v
		_label.text = str(v)
		return
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(x: float):
		_shown = x
		_label.text = str(roundi(x)), _shown, float(v), 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_icon.pop(up)


## The star or coin, drawn in code (art can replace it later).
class _Icon extends Control:
	var kind := "coin"
	var _pop := 0.0
	var _up := true

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func pop(up: bool) -> void:
		_up = up
		var tw := create_tween()
		tw.tween_method(func(k: float):
			_pop = k
			queue_redraw(), 1.0, 0.0, 0.5)

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) * 0.42 * (1.0 + 0.35 * sin(_pop * PI))
		if _pop > 0.0 and _up:
			GameBackdrop.glow(self, c, r * 2.6, Color(UiTheme.GOLD, 0.6 * _pop))
		if kind == "star":
			IconArt.star(self, c, r)
		else:
			IconArt.coin(self, c, r)

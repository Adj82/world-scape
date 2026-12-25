class_name ModalPanel
extends Control
## A dimmed full-screen overlay with a centred panel. Popups put their
## widgets into `content` and call close() when done.
##   var m := ModalPanel.open(self, "Title")
##   m.content.add_child(...)
##   await m.closed

signal closed

var content: VBoxContainer
var _panel: PanelContainer
var _dim: ColorRect
var _center: CenterContainer
var _closing := false


static func open(parent: Node, title: String = "", min_width: float = 760.0) -> ModalPanel:
	var m := ModalPanel.new()
	parent.add_child(m)
	m._build(title, min_width)
	return m


func _build(title: String, min_width: float) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP   # block clicks to what's behind

	_dim = ColorRect.new()
	_dim.color = Color(0, 0, 0, 0.6)
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_dim)

	_center = CenterContainer.new()
	_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_center)

	_panel = PanelContainer.new()
	_panel.custom_minimum_size.x = min_width
	_center.add_child(_panel)

	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 20)
	_panel.add_child(content)

	if title != "":
		var l := label(title, 44)
		l.add_theme_color_override("font_color", UiTheme.GOLD)
		content.add_child(l)

	# Fade in while the panel pops up from a little smaller.
	modulate.a = 0.0
	_center.resized.connect(func(): _center.pivot_offset = _center.size / 2.0)
	_center.scale = Vector2.ONE * 0.9
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "modulate:a", 1.0, 0.15)
	tw.tween_property(_center, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Keep what's behind visible (e.g. previewing decor on the room).
func dock_bottom() -> void:
	_dim.color.a = 0.15
	_center.anchor_top = 0.68


## Gives the panel another look (PagePopup's paper).
func set_panel_style(sb: StyleBox) -> void:
	_panel.add_theme_stylebox_override("panel", sb)


## Closes at once for whoever awaits `closed`; the panel itself fades out quickly.
func close() -> void:
	if _closing or is_queued_for_deletion():
		return
	_closing = true
	closed.emit()
	if not is_inside_tree():
		queue_free()
		return
	propagate_call("set_mouse_filter", [Control.MOUSE_FILTER_IGNORE])
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "modulate:a", 0.0, 0.12)
	tw.tween_property(_center, "scale", Vector2.ONE * 0.96, 0.12)
	tw.chain().tween_callback(queue_free)


## Small factory helpers so popups stay short.
static func label(text: String, size: int = 30) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	return l


static func button(text: String, on_pressed: Callable, min_size := Vector2(260, 84)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_size
	b.pressed.connect(on_pressed)
	return b


## The main action of a popup or screen: solid gold (UiTheme "PrimaryButton").
static func primary(text: String, on_pressed: Callable, min_size := Vector2(260, 84)) -> Button:
	var b := button(text, on_pressed, min_size)
	b.theme_type_variation = "PrimaryButton"
	return b


func add_button_row(buttons: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	for b in buttons:
		row.add_child(b)
	content.add_child(row)
	return row

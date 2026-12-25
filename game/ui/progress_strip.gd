class_name ProgressStrip
extends Control
## A rounded progress bar (gold, mint once full) that eases to new values with
## a glint running along it. shade() makes the hub's dark top strip instead.
## chests = [[fraction, opened], ...] draws the room chests along it
## (ChestPopup.draw_chest): closed ones wait, opened ones sit open and dim.

var _value := -1.0
var _shown := 0.0
var _t := 0.0
var _shade_h := 0.0
var chests: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The soft dark strip behind the hub's top bar, fading out downward.
static func shade(height: float) -> ProgressStrip:
	var s := ProgressStrip.new()
	s._shade_h = height
	s.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	s.offset_bottom = height
	return s


func set_progress(v: float) -> void:
	v = clampf(v, 0.0, 1.0)
	if _value < 0.0:
		_shown = v
	_value = v


func _process(delta: float) -> void:
	_t += delta
	if _shade_h > 0.0:
		set_process(false)
		return
	_shown = move_toward(_shown, _value, delta * 0.8)
	queue_redraw()


func _draw() -> void:
	if _shade_h > 0.0:
		var dark := Color(UiTheme.DARK, 0.92)
		var clear := Color(UiTheme.DARK, 0.0)
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x, size.y), Vector2(0, size.y)]),
				PackedColorArray([dark, dark, clear, clear]))
		return
	var r := Rect2(Vector2.ZERO, size)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.45)
	sb.border_color = Color(UiTheme.GOLD, 0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(int(size.y / 2))
	draw_style_box(sb, r)
	if _shown > 0.0:
		_draw_fill()
	for c in chests:
		var f: float = c[0]
		var opened: bool = c[1]
		var bob := 0.0 if opened else sin(_t * 3.0 + f * 5.0) * 1.5
		_draw_chest_mark(Vector2(size.x * f, size.y / 2.0 - 4.0 + bob), opened)


## A tiny chest; an opened one sits open under a dark veil.
func _draw_chest_mark(at: Vector2, opened: bool) -> void:
	ChestPopup.draw_chest(self, at, 0.24, 1.0 if opened else 0.0, 0.0 if opened else 0.25)
	if opened:
		draw_circle(at + Vector2(0, -2), 17.0, Color(UiTheme.DARK, 0.45))


func _draw_fill() -> void:
	var full := _shown >= 0.999
	var fill := StyleBoxFlat.new()
	fill.bg_color = UiTheme.MINT if full else UiTheme.GOLD
	fill.set_corner_radius_all(int(size.y / 2))
	var w := maxf(size.y, size.x * _shown)
	draw_style_box(fill, Rect2(0, 0, w, size.y))
	draw_rect(Rect2(size.y / 2, 2, w - size.y, size.y * 0.28), Color(1, 1, 1, 0.35))
	var gx := fmod(_t * 160.0, w + 80.0) - 40.0   # a glint running along
	if gx > 0 and gx < w:
		GameBackdrop.glow(self, Vector2(gx, size.y / 2), size.y * 1.6, Color(1, 1, 1, 0.35))

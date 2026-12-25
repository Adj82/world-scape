class_name PotionBottleView
extends Control
## Draws one bottle and reports taps. Drawn in code (docs/ART_STYLE.md: light
## from the upper left): an apothecary vial with a shine on the glass, liquid
## that drains and fills during a pour, sloshes when moved, and bubbles; a
## completed bottle glows, gets its cork, and lets a little wisp float out.

signal pressed(index: int)

const SIZE := Vector2(110, 340)
const LIFT := 36.0
const FILL_SPEED := 9.0            # layers per second while pouring
const GLASS := Color(0.85, 0.93, 1.0, 0.55)
const CORK := Color("9a6a3c")
const INK := Color("1f2752")       # an Inkmite blot (haunted levels): the layer's colour is hidden
const INK_SHINE := Color("3a4a8c")

# The vial's outline: lip, neck, shoulders, straight body, round bottom.
const LIP := Rect2(27, 0, 56, 12)
const NECK_X := 35.0
const NECK_W := 40.0
const SHOULDER_Y := 46.0
const BODY_Y := 74.0
const BODY_X := 8.0
const BOTTOM := 332.0
const CORNER := 26.0
const INSET := 6.0

## Potion colours by id. Mint/lilac/gold/brick come from docs/ART_STYLE.md.
static var PALETTE: Array[Color] = [
	Color("e8505b"), Color("f4c77b"), Color("7cc35a"), Color("4f8fe6"),
	Color("c9b6ff"), Color("a8f0e0"), Color("ff9f43"), Color("e66fd2"),
	Color("8b5a2b"), Color("f6eedc"), Color("2f8f83"), Color("7a4fc9"),
]

var index := 0
var _layers: Array = []            # what's in the bottle now
var _drawn: Array = []             # what's drawn: old colours stay while they drain
var _fill := 0.0                   # layers shown, eases toward _layers.size()
var _hidden: Array = []            # layer indexes under an Inkmite blot
var _complete := false
var _shown_complete := false
var _selected := false
var _first := true
var _t := 0.0
var _slosh_t := -10.0
var _wisp_t := -10.0
var _tween: Tween
var _lift := 0.0:
	set(value):
		_lift = value
		queue_redraw()

static var _inner_cache := PackedVector2Array()
static var _outline_cache := PackedVector2Array()


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_contents(layers: Array, complete: bool, hidden: Array = []) -> void:
	var new := layers.duplicate()
	if _first or not (_is_prefix(new, _drawn) or _is_prefix(_drawn.slice(0, int(roundf(_fill))), new)):
		_drawn = new
		_fill = new.size()
		_shown_complete = complete
	elif not _is_prefix(new, _drawn):
		_drawn = new            # filling up: draw the new layers as they rise
	if not _first and new.size() != _layers.size():
		_slosh_t = _t
	_first = false
	_layers = new
	_complete = complete
	_hidden = hidden.duplicate()
	queue_redraw()


func set_selected(value: bool) -> void:
	if value == _selected:
		return
	_selected = value
	_slosh_t = _t
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "_lift", LIFT if value else 0.0, 0.12)


## Quick pour gesture: lean toward the target (dir = -1 left, 1 right) and back.
func tilt_toward(dir: float) -> void:
	pivot_offset = Vector2(SIZE.x / 2.0, SIZE.y)
	_slosh_t = _t
	var tw := create_tween()
	tw.tween_property(self, "rotation", dir * 0.35, 0.12).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "rotation", 0.0, 0.2).set_ease(Tween.EASE_IN_OUT)


## Where liquid leaves the bottle and where it lands, in global coordinates.
func mouth_global() -> Vector2:
	return get_global_transform() * Vector2(SIZE.x / 2.0, -_lift)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit(index)
		accept_event()


func _process(delta: float) -> void:
	_t += delta
	var target := float(_layers.size())
	if _fill != target:
		_fill = move_toward(_fill, target, FILL_SPEED * delta)
		if _fill == target:
			_drawn = _layers.duplicate()
	if _complete and not _shown_complete and _fill == target:
		_shown_complete = true
		_wisp_t = _t
	elif not _complete:
		_shown_complete = false
	queue_redraw()


func _draw() -> void:
	var lift := Vector2(0, -_lift)
	_draw_shadow()
	var outline := _outline()
	var inner := _inner()
	# Glow behind a finished bottle.
	if _shown_complete and not _layers.is_empty():
		var g: Color = PALETTE[_layers[0]]
		var pulse := 0.85 + 0.15 * sin(_t * 2.5)
		GameBackdrop.glow(self, Vector2(SIZE.x / 2, SIZE.y * 0.6) + lift, 170.0 * pulse, Color(g, 0.45))
	draw_colored_polygon(_shift(outline, lift), Color(0.75, 0.85, 1.0, 0.1))   # the glass itself
	_draw_liquid(inner, lift)
	# Glass edges and shine (light from the upper left).
	if _selected:
		draw_polyline(_shift(outline, lift), Color(UiTheme.GOLD, 0.5), 10.0, true)
	draw_polyline(_shift(outline, lift), GLASS, 3.0, true)
	draw_line(Vector2(20, BODY_Y + 18) + lift, Vector2(20, BOTTOM - 40) + lift, Color(1, 1, 1, 0.38), 7.0)
	draw_line(Vector2(30, BODY_Y + 30) + lift, Vector2(30, BODY_Y + 90) + lift, Color(1, 1, 1, 0.2), 4.0)
	draw_line(Vector2(SIZE.x - 18, BODY_Y + 30) + lift, Vector2(SIZE.x - 18, BOTTOM - 30) + lift, Color(1, 1, 1, 0.1), 3.0)
	draw_line(Vector2(NECK_X + 8, LIP.end.y + 6) + lift, Vector2(NECK_X + 8, SHOULDER_Y) + lift, Color(1, 1, 1, 0.3), 4.0)
	var lip := Rect2(LIP.position + lift, LIP.size)
	if _shown_complete:
		_draw_cork(lift)
	else:
		draw_rect(lip, Color(0.85, 0.93, 1.0, 0.25))
		draw_rect(lip, GLASS, false, 3.0)
	_draw_wisp(lift)


func _draw_liquid(inner: PackedVector2Array, lift: Vector2) -> void:
	if _drawn.is_empty() or _fill <= 0.0:
		return
	var top := BODY_Y + INSET
	var bottom := BOTTOM - INSET
	var h := (bottom - top) / PotionBoard.CAPACITY
	var age := _t - _slosh_t
	var slosh := 7.0 * exp(-age * 3.2) * sin(age * 15.0)
	# Liquid stays level while the bottle leans to pour: tilt every boundary back.
	var tilt := tan(rotation) * (SIZE.x / 2.0 - BODY_X - INSET)
	var shown := mini(_drawn.size(), ceili(_fill - 0.001))
	var level := bottom - h * _fill
	var lx := BODY_X + INSET
	var rx := SIZE.x - BODY_X - INSET
	for i in shown:
		var y0 := bottom - h * i
		var y1 := maxf(bottom - h * (i + 1), level)
		var last := i == shown - 1
		var tl := y1 + tilt + (slosh if last else 0.0)
		var tr := y1 - tilt - (slosh if last else 0.0)
		var bl := y0 + 1 + tilt if i > 0 else bottom + 40
		var br := y0 + 1 - tilt if i > 0 else bottom + 40
		var band := PackedVector2Array([Vector2(-10, bl), Vector2(SIZE.x + 10, br),
				Vector2(SIZE.x + 10, tr), Vector2(-10, tl)])
		var col: Color = PALETTE[_drawn[i]]
		var blotted := i in _hidden
		# Shade over the whole run of this colour, so same-coloured layers read as one.
		var run_lo := i
		while run_lo > 0 and _drawn[run_lo - 1] == _drawn[i] and not (run_lo - 1) in _hidden:
			run_lo -= 1
		var run_hi := i
		while run_hi < shown - 1 and _drawn[run_hi + 1] == _drawn[i] and not (run_hi + 1) in _hidden:
			run_hi += 1
		var run_top := maxf(bottom - h * (run_hi + 1), level)
		var run_bottom := bottom - h * run_lo
		for poly in Geometry2D.intersect_polygons(band, inner):
			var lit := _shift(poly, lift)
			if blotted:
				draw_colored_polygon(lit, INK)
			else:
				var cols := PackedColorArray()
				for p: Vector2 in poly:
					var k := clampf((p.y - run_top) / maxf(1.0, run_bottom - run_top), 0.0, 1.0)
					cols.append(col.lightened(0.2 * (1.0 - k)).darkened(0.14 * k))
				draw_polygon(lit, cols)
		if blotted:
			_draw_blot(Rect2(lx, y1, rx - lx, y0 - y1), i, lift)
		elif last:
			# The surface: a lighter rim where the light catches it.
			draw_line(Vector2(lx + 3, tl + 2) + lift, Vector2(rx - 3, tr + 2) + lift, Color(col.lightened(0.45), 0.9), 3.0)
		elif _drawn[i] != _drawn[i + 1]:
			draw_line(Vector2(lx, y1 + tilt) + lift, Vector2(rx, y1 - tilt) + lift, Color(0, 0, 0, 0.18), 2.0)
	# Bubbles drifting up through the liquid.
	for k in 4:
		var sd := float(index * 7 + k)
		var x := BODY_X + 18 + fmod(absf(sin(sd * 12.99)) * 997.0, SIZE.x - 2 * BODY_X - 36)
		var span := bottom - level
		if span < 20:
			continue
		var y := bottom - fmod(_t * (22.0 + k * 9.0) + sd * 53.0, span)
		draw_circle(Vector2(x + sin(_t * 3.0 + sd) * 2.0, y) + lift, 2.0 + k % 2, Color(1, 1, 1, 0.28))


## Ink with drips down over the layer below, a shine, and an Inkmite's mint eyes.
func _draw_blot(r: Rect2, i: int, lift: Vector2) -> void:
	r.position += lift
	if i > 0:
		for k in 3:
			draw_circle(Vector2(r.position.x + r.size.x * (0.2 + k * 0.3), r.end.y + 1), r.size.x * (0.09 - k * 0.02), INK)
	draw_circle(r.position + Vector2(r.size.x * 0.22, r.size.y * 0.32), r.size.x * 0.07, INK_SHINE)
	var c := r.get_center() + Vector2(0, r.size.y * 0.08)
	var blink := fmod(_t + i * 0.9, 3.6) < 0.14
	for sx: float in [-1.0, 1.0]:
		var e := c + Vector2(sx * r.size.x * 0.15, 0)
		draw_circle(e, 12.0, Color(MischiefArt.MINT, 0.18))
		if blink:
			draw_line(e - Vector2(6, 0), e + Vector2(6, 0), MischiefArt.MINT, 3.0)
		else:
			draw_circle(e, 6.0, MischiefArt.MINT)


func _draw_cork(lift: Vector2) -> void:
	var r := Rect2(NECK_X - 3, -14, NECK_W + 6, 34)
	r.position += lift
	var sb := StyleBoxFlat.new()
	sb.bg_color = CORK
	sb.set_corner_radius_all(6)
	draw_style_box(sb, r)
	draw_rect(Rect2(r.position.x, r.position.y, r.size.x * 0.3, r.size.y), Color(1, 1, 1, 0.15))
	for k in 3:
		draw_circle(r.position + Vector2(10 + k * 12, 8 + (k % 2) * 12), 2.0, CORK.darkened(0.3))
	draw_line(Vector2(LIP.position.x, LIP.end.y) + lift, Vector2(LIP.end.x, LIP.end.y) + lift, Color(UiTheme.GOLD, 0.8), 4.0)


## A little wisp rises from a bottle the moment it's finished.
func _draw_wisp(lift: Vector2) -> void:
	var age := _t - _wisp_t
	if age < 0.0 or age > 1.6 or _layers.is_empty():
		return
	var k := age / 1.6
	var p := Vector2(SIZE.x / 2 + sin(age * 6.0) * 10.0, -20 - k * 120.0) + lift
	var a := (1.0 - k) * 0.9
	var col: Color = Color(PALETTE[_layers[0]]).lerp(UiTheme.MINT, 0.5)
	for j in 5:
		draw_circle(p + Vector2(-sin(age * 6.0 - j) * 4.0, j * 7.0), 11.0 - j * 2.0, Color(col, a * (1.0 - j * 0.18)))
	draw_circle(p + Vector2(-3, -1), 1.8, Color(UiTheme.DARK, a))
	draw_circle(p + Vector2(3, -1), 1.8, Color(UiTheme.DARK, a))


func _draw_shadow() -> void:
	var pts := PackedVector2Array()
	var squash := 1.0 - _lift / LIFT * 0.3
	for k in 24:
		var a := TAU * k / 24.0
		pts.append(Vector2(SIZE.x / 2 + 8 + cos(a) * 56 * squash, BOTTOM + 4 + sin(a) * 9))
	draw_colored_polygon(pts, Color(0, 0, 0, 0.32 * squash))


static func _outline() -> PackedVector2Array:
	if _outline_cache.is_empty():
		_outline_cache = _shape(0.0, true)
	return _outline_cache


static func _inner() -> PackedVector2Array:
	if _inner_cache.is_empty():
		_inner_cache = _shape(INSET, false)
	return _inner_cache


## The vial as a polygon, clockwise from the top left of the neck. inset > 0
## gives the inside (where liquid goes); closed repeats the first point.
static func _shape(inset: float, closed: bool) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var l := BODY_X + inset
	var r := SIZE.x - BODY_X - inset
	var nl := NECK_X + inset * 0.5
	var nr := NECK_X + NECK_W - inset * 0.5
	var b := BOTTOM - inset
	var c := CORNER - inset * 0.5
	pts.append(Vector2(nl, LIP.end.y))
	pts.append(Vector2(nr, LIP.end.y))
	pts.append(Vector2(nr, SHOULDER_Y))
	for k in range(1, 7):   # right shoulder
		var t := k / 6.0
		pts.append(Vector2(lerpf(nr, r, sin(t * PI / 2)), lerpf(SHOULDER_Y, BODY_Y + inset, 1.0 - cos(t * PI / 2))))
	for k in 9:   # bottom right corner
		var a := PI / 2 * k / 8.0
		pts.append(Vector2(r - c + cos(a) * c, b - c + sin(a) * c))
	for k in 9:   # bottom left corner
		var a := PI / 2 + PI / 2 * k / 8.0
		pts.append(Vector2(l + c + cos(a) * c, b - c + sin(a) * c))
	for k in range(0, 6):   # left shoulder
		var t := 1.0 - k / 6.0
		pts.append(Vector2(lerpf(nl, l, sin(t * PI / 2)), lerpf(SHOULDER_Y, BODY_Y + inset, 1.0 - cos(t * PI / 2))))
	pts.append(Vector2(nl, SHOULDER_Y))
	if closed:
		pts.append(pts[0])
	return pts


static func _shift(pts: PackedVector2Array, by: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(pts.size())
	for k in pts.size():
		out[k] = pts[k] + by
	return out


static func _is_prefix(a: Array, b: Array) -> bool:
	if a.size() > b.size():
		return false
	for k in a.size():
		if a[k] != b[k]:
			return false
	return true

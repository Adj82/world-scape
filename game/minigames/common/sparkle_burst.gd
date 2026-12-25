class_name SparkleBurst
extends Control
## A full-screen overlay of little stars and sparks that burst out, fall and
## fade: level wins and other happy moments. Drawn in code, no input.

const GRAVITY := 900.0

var _parts: Array = []   # [pos, vel, life, max_life, size, colour, star?, spin]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


## Bursts `count` sparks out of a point (in this overlay's coordinates).
func burst(at: Vector2, count: int = 60, colors: Array = [], power: float = 900.0) -> void:
	if colors.is_empty():
		colors = [UiTheme.GOLD, UiTheme.MINT, Color("c9b6ff"), Color.WHITE]
	for k in count:
		var a := randf() * TAU
		var v := Vector2(cos(a), sin(a) - 0.6) * randf_range(0.3, 1.0) * power
		var life := randf_range(0.9, 1.7)
		_parts.append([at, v, life, life, randf_range(6.0, 15.0), colors[k % colors.size()], randf() < 0.55, randf() * TAU])
	set_process(true)


## Sparks drifting down from the top of the screen for a moment (a gentle shower).
func shower(count: int = 50, colors: Array = []) -> void:
	if colors.is_empty():
		colors = [UiTheme.GOLD, UiTheme.MINT, Color("c9b6ff")]
	for k in count:
		var life := randf_range(1.6, 2.6)
		var p := Vector2(randf() * size.x, -randf() * 300.0)
		_parts.append([p, Vector2(randf_range(-60, 60), randf_range(80, 260)), life, life,
				randf_range(6.0, 12.0), colors[k % colors.size()], true, randf() * TAU])
	set_process(true)


func _process(delta: float) -> void:
	for p in _parts:
		p[1].y += GRAVITY * delta * 0.35
		p[1] *= 1.0 - 1.2 * delta
		p[0] += p[1] * delta
		p[2] -= delta
		p[7] += delta * 4.0
	_parts = _parts.filter(func(p): return p[2] > 0.0)
	if _parts.is_empty():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	for p in _parts:
		var a: float = clampf(p[2] / p[3] * 1.6, 0.0, 1.0)
		var col: Color = Color(p[5], a)
		var s: float = p[4]
		if p[6]:
			_star(p[0], s, p[7], col)
		else:
			draw_circle(p[0], s * 0.4, col)


func _star(c: Vector2, s: float, spin: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 8:
		var r := s if k % 2 == 0 else s * 0.35
		var a := spin + TAU * k / 8.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, col)
	draw_circle(c, s * 0.9, Color(col, col.a * 0.15))

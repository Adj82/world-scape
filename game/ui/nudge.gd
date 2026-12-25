class_name Nudge
extends Control
## "Do this next", the way these games point at the next move: a soft pulsing gold
## ring around a button, optionally with Wisp's ghostly paw bobbing beside it.
## Never takes taps (everything here ignores the mouse). It draws at z 0, so a
## popup opened later always covers it.
##   Nudge.ring(button)                the hub's always-on "next action"
##   Nudge.paw(button, dir)            ring + a paw pointing at it, moving along dir
##                                     (UP: the paw sits below the button)
##   Nudge.paw_at(parent, point)       a paw tapping a spot (mini-game level-1 hints)
##   Nudge.paw_follow(parent, where)   the same, at where.call() every frame (a
##                                     global point; return null to hide it)
##   Nudge.clear(button)

const GOLD := Color("f4c77b")
const PAW := Color("eef7f3")
const PAW_EDGE := Color("9d8fc0")
const BEAN := Color("e9a7b8")

enum Mode { RING, PAW, SPOT }

var mode := Mode.RING
var dir := Vector2.UP   # from the paw toward what it points at
var _t := 0.0
var _where := Callable()


static func ring(target: Control) -> Nudge:
	return _attach(target, Mode.RING, Vector2.UP)


static func paw(target: Control, p_dir: Vector2 = Vector2.UP) -> Nudge:
	return _attach(target, Mode.PAW, p_dir)


## A paw tapping a global point, coming from the upper left.
static func paw_at(parent: Node, at: Vector2) -> Nudge:
	var n := Nudge.new()
	n.mode = Mode.SPOT
	n.dir = Vector2(0.45, 1.0).normalized()
	parent.add_child(n)
	n.global_position = at
	return n


## A tapping paw that follows a moving spot (a bottle that the layout places
## later, a vine inside a zoomable view).
static func paw_follow(parent: Node, where: Callable) -> Nudge:
	var n := paw_at(parent, Vector2.ZERO)
	n._where = where
	n._follow()
	return n


static func clear(target: Node) -> void:
	if target == null:
		return
	for c in target.get_children():
		if c is Nudge:
			c.queue_free()


static func has_nudge(target: Node) -> bool:
	return target != null and target.get_children().any(func(c): return c is Nudge and not c.is_queued_for_deletion())


static func _attach(target: Control, m: Mode, d: Vector2) -> Nudge:
	for c in target.get_children():
		if c is Nudge and not c.is_queued_for_deletion():
			if c.mode == m:
				c.dir = d
				return c
			c.queue_free()
	var n := Nudge.new()
	n.mode = m
	n.dir = d
	n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	target.add_child(n)
	return n


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	_follow()
	queue_redraw()


func _follow() -> void:
	if not _where.is_valid():
		return
	var at: Variant = _where.call()
	visible = at is Vector2
	if visible:
		global_position = at


func _draw() -> void:
	if mode == Mode.SPOT:
		_draw_tap()
		return
	var k := 0.5 + 0.5 * sin(_t * 4.0)
	_outline(Rect2(Vector2.ZERO, size).grow(14.0 + 4.0 * k), Color(GOLD, 0.12 + 0.1 * k), 10)
	_outline(Rect2(Vector2.ZERO, size).grow(5.0 + 3.0 * k), Color(GOLD, 0.45 + 0.4 * k), 4)
	if mode == Mode.PAW:
		var edge := Rect2(Vector2.ZERO, size).get_center() - dir * (Vector2(size.x, size.y) * 0.5 * dir.abs()).length()
		var bob := (0.5 + 0.5 * sin(_t * 5.0)) * 18.0
		_paw(edge - dir * (12.0 + bob), dir, 1.0)


## The paw taps the spot: in, press, out, with a ripple on each press.
func _draw_tap() -> void:
	var phase := fmod(_t, 1.3) / 1.3
	var reach := 0.0
	if phase < 0.35:
		reach = phase / 0.35
	elif phase < 0.55:
		reach = 1.0
	else:
		reach = 1.0 - (phase - 0.55) / 0.45
	reach = ease(reach, -1.8)
	if phase > 0.35:
		var r := (phase - 0.35) * 90.0
		draw_arc(Vector2.ZERO, 10.0 + r, 0.0, TAU, 40, Color(GOLD, 0.7 * (1.0 - (phase - 0.35) / 0.65)), 4.0, true)
	var press := 0.92 if phase > 0.35 and phase < 0.55 else 1.0
	_paw(-dir * (6.0 + 40.0 * (1.0 - reach)), dir, press)


func _outline(r: Rect2, col: Color, width: int) -> void:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = col
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(26)
	draw_style_box(sb, r)


## Wisp's paw: a soft glowing mitten whose toes end at `tip`, pointing along d.
func _paw(tip: Vector2, d: Vector2, s: float) -> void:
	var side := d.orthogonal()
	var pad := tip - d * 44.0 * s
	GameBackdrop.glow(self, pad, 80.0 * s, Color(0.66, 0.94, 0.88, 0.35))
	# A wispy arm trailing behind, fading out.
	var arm := PackedVector2Array([pad + side * 24.0 * s, pad - side * 24.0 * s,
			pad - d * 70.0 * s - side * 10.0 * s, pad - d * 70.0 * s + side * 10.0 * s])
	draw_polygon(arm, PackedColorArray([Color(PAW, 0.9), Color(PAW, 0.9), Color(PAW, 0.0), Color(PAW, 0.0)]))
	_oval(pad, Vector2(31, 27) * s, d, PAW_EDGE)
	_oval(pad, Vector2(28, 24) * s, d, PAW)
	_oval(pad - d * 4.0 * s, Vector2(12, 14) * s, d, BEAN)
	for i in 4:
		var x := (-1.5 + i) * 15.0 * s
		var back := (6.0 if i == 0 or i == 3 else 0.0) * s
		var c := tip - d * (12.0 * s + back) + side * x
		draw_circle(c, 11.5 * s, PAW_EDGE)
		draw_circle(c, 10.0 * s, PAW)
		draw_circle(c - d * 1.5 * s, 4.5 * s, BEAN)


## An ellipse with radii r (x across, y along d).
func _oval(c: Vector2, r: Vector2, d: Vector2, col: Color) -> void:
	var side := d.orthogonal()
	var pts := PackedVector2Array()
	for k in 32:
		var a := TAU * k / 32.0
		pts.append(c + side * cos(a) * r.x + d * sin(a) * r.y)
	draw_colored_polygon(pts, col)

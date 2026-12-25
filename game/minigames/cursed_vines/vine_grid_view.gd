class_name VineGridView
extends Control
## Draws the silhouette, the vines (with arrow tips) and their animations.
## Input comes from the ZoomPanArea around it (vine_at_point). Placeholder art.

const VINE_COLORS: Array[Color] = [
	Color("3f7a4a"), Color("58924a"), Color("2f6b5e"), Color("6a5a8f"), Color("4d8a6a"), Color("7a6aa0"),
]
const SILHOUETTE := Color("f4c77b")
const OVERGROWN := Color("3d3326")
const BLOCKED := Color(0.9, 0.2, 0.2)

var board: VineBoard
var hint := -1                   # vine to highlight
var _cell := 64.0
var _offset: Dictionary = {}     # vine index -> Vector2 px (slide / bump)
var _fade: Dictionary = {}       # vine index -> alpha while sliding out
var _red: Dictionary = {}        # vine index -> true during a failed tap
var _puffs: Array = []           # [point, start time]: thistledown from a loosened knot
var _t := 0.0

const PUFF_TIME := 0.7
const THISTLE := Color("9c8ab8")


func setup(p_board: VineBoard, grid_px: float) -> void:
	board = p_board
	hint = -1
	_offset.clear()
	_fade.clear()
	_red.clear()
	_puffs.clear()
	_cell = floorf(grid_px / board.n)
	custom_minimum_size = Vector2.ONE * _cell * board.n
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func cell_size() -> float:
	return _cell


## The alive, not-animating vine under a point in this view's coordinates, or -1.
func vine_at_point(pos: Vector2) -> int:
	if board == null or pos.x < 0 or pos.y < 0:
		return -1
	var cell := Vector2i(int(pos.x / _cell), int(pos.y / _cell))
	var v := board.vine_at(cell)
	if v >= 0 and _offset.has(v):
		return -1
	return v


## Centre of a vine's tip cell, in this view's coordinates.
func tip_point(i: int) -> Vector2:
	return (Vector2(board.tip(i)) + Vector2(0.5, 0.5)) * _cell


func _process(delta: float) -> void:
	_t += delta
	while not _puffs.is_empty() and _t - float(_puffs[0][1]) > PUFF_TIME:
		_puffs.pop_front()
	if hint >= 0 or not _offset.is_empty() or not _puffs.is_empty() or (board and (not board.knots.is_empty() or board.is_cleared())):
		queue_redraw()


## Where a vine's knot sits: halfway along it.
func knot_point(i: int) -> Vector2:
	var path: Array = board.vines[i]
	var m := (path.size() - 1) / 2.0
	var a: Vector2 = Vector2(path[floori(m)])
	var b: Vector2 = Vector2(path[ceili(m)])
	return (a.lerp(b, m - floorf(m)) + Vector2(0.5, 0.5)) * _cell


## The knot comes undone in a puff of thistledown; the vine gives a little shake.
func loosen(i: int) -> void:
	_puffs.append([knot_point(i), _t])
	var nrm := Vector2(board.direction(i)).orthogonal()
	_offset[i] = Vector2.ZERO
	var tw := create_tween()
	tw.tween_method(func(k: float):
		_offset[i] = nrm * _cell * 0.12 * sin(k * TAU * 2.0) * (1.0 - k)
		queue_redraw(), 0.0, 1.0, 0.35)
	tw.tween_callback(func():
		_offset.erase(i)
		queue_redraw())


## Vine leaves the board along its tip direction.
func slide_out(i: int) -> void:
	var dist: float = (board.exit_distance(i) + board.vines[i].size()) * _cell
	var dir := Vector2(board.direction(i))
	_offset[i] = Vector2.ZERO
	_fade[i] = 1.0
	var tw := create_tween()
	tw.tween_method(func(k: float):
		_offset[i] = dir * dist * k
		_fade[i] = 1.0 - k * k
		queue_redraw(), 0.0, 1.0, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func():
		_offset.erase(i)
		_fade.erase(i)
		queue_redraw())


## Vine lurches forward, hits something and snaps back, flashing red.
func bump(i: int) -> void:
	var dir := Vector2(board.direction(i))
	_red[i] = true
	_offset[i] = Vector2.ZERO
	var tw := create_tween()
	tw.tween_method(func(k: float):
		_offset[i] = dir * _cell * 0.35 * sin(k * PI)
		queue_redraw(), 0.0, 1.0, 0.3)
	tw.tween_callback(func():
		_offset.erase(i)
		_red.erase(i)
		queue_redraw())


func _draw() -> void:
	if board == null:
		return
	var n := board.n
	var cleared := board.is_cleared()
	draw_rect(Rect2(0, 0, n * _cell, n * _cell), Color("1d1a26"))
	for y in n:
		for x in n:
			var c := Vector2i(x, y)
			var rect := Rect2(x * _cell, y * _cell, _cell, _cell)
			var h := absf(sin(x * 12.9898 + y * 78.233) * 43758.5453)
			h -= floorf(h)
			if not board.mask.has(c):
				# Courtyard paving, each stone a touch different.
				_tile(rect.grow(-3), Color(0.42 + h * 0.06, 0.4 + h * 0.05, 0.52, 0.1), 0.04)
			elif board.vine_at(c) >= 0:
				# Hidden under overgrowth (soil and leaf litter) until its vine is pulled out.
				draw_rect(rect, Color("362b22"))
				draw_circle(rect.position + rect.size * Vector2(0.25 + h * 0.5, 0.3), _cell * 0.06, Color("4a3d2c"))
				draw_circle(rect.position + rect.size * Vector2(0.7 - h * 0.4, 0.75), _cell * 0.05, Color("2a2119"))
			else:
				# The picture underneath: a gilded mosaic tile, lit from the upper left.
				_tile(rect.grow(-1), SILHOUETTE.lerp(Color("e8a84a"), h * 0.5), 0.14)
				if cleared:   # a shimmer sweeps across the finished picture
					var band := fmod(_t * 1.2, 3.0) * n - (x + y) * 0.5
					if absf(band) < 1.2:
						draw_rect(rect.grow(-1), Color(1, 1, 1, 0.35 * (1.0 - absf(band) / 1.2)))
	for i in board.vines.size():
		if board.alive[i] or _offset.has(i):
			_draw_vine(i)
	for i: int in board.knots:
		if board.alive[i]:
			_draw_knot(i)
	for p in _puffs:
		_draw_puff(p[0], (_t - float(p[1])) / PUFF_TIME)


## A square tile with a light top-left edge and a dark bottom-right one.
func _tile(r: Rect2, col: Color, bevel: float) -> void:
	draw_rect(r, col)
	var e := maxf(2.0, r.size.x * 0.07)
	draw_rect(Rect2(r.position, Vector2(r.size.x, e)), Color(1, 1, 1, bevel * 1.6 * col.a / maxf(col.a, 0.01)))
	draw_rect(Rect2(r.position, Vector2(e, r.size.y)), Color(1, 1, 1, bevel * col.a / maxf(col.a, 0.01)))
	draw_rect(Rect2(r.position.x, r.end.y - e, r.size.x, e), Color(0, 0, 0, bevel * 2.0 * col.a / maxf(col.a, 0.01)))


func _draw_vine(i: int) -> void:
	var path: Array = board.vines[i]
	var off: Vector2 = _offset.get(i, Vector2.ZERO)
	var alpha: float = _fade.get(i, 1.0)
	var col := VINE_COLORS[i % VINE_COLORS.size()]
	if _red.has(i):
		col = BLOCKED
	col.a = alpha
	var pts := PackedVector2Array()
	for cell in path:
		pts.append((Vector2(cell) + Vector2(0.5, 0.5)) * _cell + off)
	var w := _cell * 0.42
	if i == hint:
		var glow := Color(UiTheme.MINT, 0.35 + 0.25 * sin(_t * 6.0))
		draw_polyline(pts, glow, w * 1.9)
		for p in pts:
			draw_circle(p, w * 0.95, glow)
	# A round stem: dark outline, the vine, a highlight toward the light (upper left).
	var dark := Color(col.darkened(0.55), alpha)
	draw_polyline(pts, dark, w * 1.25)
	for p in pts:
		draw_circle(p, w * 0.625, dark)
	draw_polyline(pts, col, w)
	for p in pts:
		draw_circle(p, w * 0.5, col)
	var shine := PackedVector2Array()
	for p in pts:
		shine.append(p + Vector2(-1, -1) * w * 0.18)
	draw_polyline(shine, Color(col.lightened(0.3), alpha * 0.7), w * 0.22)
	# Leaves on alternate sides, and a few thorns.
	var leaf := Color(col.lightened(0.12).lerp(Color("6b8f4e"), 0.4), alpha)
	var thorn := Color(col.darkened(0.45), alpha)
	for k in range(1, pts.size()):
		var mid := (pts[k - 1] + pts[k]) / 2.0
		var d := (pts[k] - pts[k - 1]).normalized()
		var nrm := d.orthogonal() * (1.0 if (k + i) % 2 == 0 else -1.0)
		_leaf(mid + nrm * w * 0.35, nrm.rotated(-0.5 * signf(nrm.dot(d.orthogonal()))), _cell * 0.36, leaf, dark)
		draw_line(mid - nrm * w * 0.45, mid - nrm * w * 0.85 + d * w * 0.15, thorn, 3.0)
	# Arrow head at the tip: a pointed bud with an outline.
	var dir := Vector2(board.direction(i))
	var tip_pt := pts[pts.size() - 1] + dir * _cell * 0.36
	var side := dir.orthogonal() * _cell * 0.32
	var base := tip_pt - dir * _cell * 0.42
	var head := PackedVector2Array([tip_pt, base + side, base + dir * _cell * 0.08, base - side])
	draw_colored_polygon(head, Color(col.lightened(0.25), alpha))
	head.append(tip_pt)
	draw_polyline(head, dark, 2.5)


func _leaf(at: Vector2, d: Vector2, s: float, col: Color, edge: Color) -> void:
	var n := d.orthogonal()
	var pts := PackedVector2Array([at, at + d * s * 0.5 + n * s * 0.26, at + d * s, at + d * s * 0.5 - n * s * 0.26])
	draw_colored_polygon(pts, col)
	pts.append(at)
	draw_polyline(pts, Color(edge, edge.a * 0.6), 1.5)
	draw_line(at, at + d * s * 0.85, Color(edge, edge.a * 0.5), 1.5)


## A Thistlewick's fluffy knot tied round the vine: a spiky lavender puff with mint eyes.
func _draw_knot(i: int) -> void:
	var c: Vector2 = knot_point(i) + _offset.get(i, Vector2.ZERO)
	var r := _cell * 0.36
	for k in 12:
		var a := TAU * k / 12.0 + 0.2
		draw_line(c + Vector2(cos(a), sin(a)) * r * 0.6, c + Vector2(cos(a), sin(a)) * r * 1.25, THISTLE.lightened(0.2), 3.0)
	draw_circle(c, r + 3.0, UiTheme.DARK)   # outline, so it shows on purple vines too
	draw_circle(c, r, THISTLE.lightened(0.15))
	draw_arc(c, r * 0.72, 0.3, 2.6, 10, THISTLE.darkened(0.25), 3.0)   # the loop of the knot
	var blink := fmod(_t + i * 0.53, 3.8) < 0.15
	for sx: float in [-1.0, 1.0]:
		var e := c + Vector2(sx * r * 0.36, -r * 0.08)
		draw_circle(e, r * 0.26, Color(MischiefArt.MINT, 0.2))
		if blink:
			draw_line(e - Vector2(r * 0.13, 0), e + Vector2(r * 0.13, 0), MischiefArt.MINT, 2.5)
		else:
			draw_circle(e, r * 0.13, MischiefArt.MINT)


func _draw_puff(c: Vector2, k: float) -> void:
	for s in 9:
		var a := TAU * s / 9.0 + s * 0.4
		var p := c + Vector2(cos(a), sin(a) - 0.6 * k) * _cell * (0.2 + 0.9 * k)
		draw_circle(p, _cell * 0.06, Color(THISTLE.lightened(0.35), 1.0 - k))
		draw_line(p, p + Vector2(0, _cell * 0.1), Color(THISTLE.lightened(0.35), 0.6 * (1.0 - k)), 1.5)

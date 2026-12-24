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
var _t := 0.0


func setup(p_board: VineBoard, grid_px: float) -> void:
	board = p_board
	hint = -1
	_offset.clear()
	_fade.clear()
	_red.clear()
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
	if hint >= 0 or not _offset.is_empty():
		queue_redraw()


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
	draw_rect(Rect2(0, 0, n * _cell, n * _cell), Color("241b30"))
	for y in n:
		for x in n:
			var c := Vector2i(x, y)
			var rect := Rect2(x * _cell, y * _cell, _cell, _cell)
			if board.mask.has(c):
				# Hidden under overgrowth until its vine is pulled out.
				draw_rect(rect.grow(-1), OVERGROWN if board.vine_at(c) >= 0 else SILHOUETTE)
			else:
				draw_circle(rect.get_center(), 2.5, Color(1, 1, 1, 0.12))
	for i in board.vines.size():
		if board.alive[i] or _offset.has(i):
			_draw_vine(i)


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
	draw_polyline(pts, col, w)
	for p in pts:
		draw_circle(p, w * 0.5, col)
	# Thorns.
	var thorn := Color(col.darkened(0.45), alpha)
	for k in range(1, pts.size()):
		var mid := (pts[k - 1] + pts[k]) / 2.0
		var nrm := (pts[k] - pts[k - 1]).normalized().orthogonal()
		draw_line(mid + nrm * w * 0.4, mid + nrm * w * 0.85, thorn, 3.0)
		draw_line(mid - nrm * w * 0.4, mid - nrm * w * 0.85, thorn, 3.0)
	# Arrow head at the tip.
	var d := Vector2(board.direction(i))
	var tip_pt := pts[pts.size() - 1] + d * _cell * 0.32
	var side := d.orthogonal() * _cell * 0.3
	var base := tip_pt - d * _cell * 0.38
	draw_colored_polygon(PackedVector2Array([tip_pt, base + side, base - side]), Color(col.lightened(0.25), alpha))

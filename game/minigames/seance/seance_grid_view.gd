class_name SeanceGridView
extends Control
## Draws the Séance grid and turns taps/drags into cell events.
## Every region has a colour AND a pattern, for colour-blind players (GDD §7.2).

signal cell_tapped(idx: int)
signal cell_dragged(idx: int)   # finger passed over this cell while dragging

const REGION_COLORS: Array[Color] = [
	Color("e8a0a0"), Color("f4c77b"), Color("a8d88a"), Color("8fb8ee"), Color("c9b6ff"),
	Color("a8f0e0"), Color("f2a96b"), Color("e8a6dc"), Color("d9cfa8"),
]
const LINE := Color("1b1424")
const MARK := Color(0.2, 0.15, 0.25, 0.7)
const FRAME := Color("4a3022")
const FRAME_LIT := Color("7a5236")
const FRAME_W := 30.0
const CONFLICT := Color(0.9, 0.1, 0.15, 0.55)
const HOLE := Color("1b1424")

var board: SeanceBoard
var conflicts: Dictionary = {}
var flash: Dictionary = {}       # idx -> true, briefly highlighted (hint)
var _cell := 80.0
var _press_idx := -1
var _dragging := false
var _t := 0.0


func _process(delta: float) -> void:
	if board != null and not board.holes.is_empty():
		_t += delta   # the Mothkin in the hole blinks
		queue_redraw()


func setup(p_board: SeanceBoard, grid_px: float) -> void:
	board = p_board
	_cell = floorf(grid_px / board.n)
	custom_minimum_size = Vector2.ONE * _cell * board.n
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if board == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press_idx = _idx_at(event.position)
			_dragging = false
		else:
			if not _dragging and _press_idx >= 0 and _idx_at(event.position) == _press_idx:
				cell_tapped.emit(_press_idx)
			_press_idx = -1
			_dragging = false
		accept_event()
	elif event is InputEventMouseMotion and _press_idx >= 0:
		var idx := _idx_at(event.position)
		if idx >= 0 and (idx != _press_idx or _dragging):
			if not _dragging:
				_dragging = true
				cell_dragged.emit(_press_idx)
			cell_dragged.emit(idx)
		accept_event()


## The centre of a cell, in this view's coordinates.
func cell_center(idx: int) -> Vector2:
	return Vector2((idx % board.n + 0.5) * _cell, (idx / board.n + 0.5) * _cell)


func _idx_at(pos: Vector2) -> int:
	var c := int(pos.x / _cell)
	var r := int(pos.y / _cell)
	if pos.x < 0 or pos.y < 0 or r >= board.n or c >= board.n:
		return -1
	return r * board.n + c


func _draw() -> void:
	if board == null:
		return
	var n := board.n
	var p := board.puzzle
	_draw_frame(n * _cell)
	for r in n:
		for c in n:
			var idx := r * n + c
			var rect := Rect2(c * _cell, r * _cell, _cell, _cell)
			var reg := p.region(r, c)
			var col: Color = REGION_COLORS[reg % REGION_COLORS.size()].lerp(Color("e9dcc0"), 0.12)   # aged paper
			# Lit from the upper left: lighter at the top of each cell.
			draw_polygon(PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]),
					PackedColorArray([col.lightened(0.1), col.lightened(0.04), col.darkened(0.1), col.darkened(0.04)]))
			_draw_pattern(rect, reg)
			if board.holes.has(idx):
				_draw_hole(rect, idx)
			if conflicts.has(idx):
				draw_rect(rect, CONFLICT)
			if flash.has(idx):
				draw_rect(rect.grow(-4), UiTheme.GOLD, false, 6.0)
			match board.cells[idx]:
				SeanceBoard.MARK:
					var m := _cell * 0.3
					var ctr := rect.get_center()
					draw_line(ctr - Vector2(m, m), ctr + Vector2(m, m), MARK, 5.0)
					draw_line(ctr + Vector2(-m, m), ctr + Vector2(m, -m), MARK, 5.0)
				SeanceBoard.GHOST:
					GhostArt.draw(self, rect.get_center() + Vector2(0, -_cell * 0.06), _cell / 230.0)
					if board.locked.has(idx):
						draw_rect(rect.grow(-3), UiTheme.GOLD, false, 4.0)
	# Thin grid lines, then thick borders where regions meet.
	for i in n + 1:
		draw_line(Vector2(i * _cell, 0), Vector2(i * _cell, n * _cell), Color(LINE, 0.35), 1.5)
		draw_line(Vector2(0, i * _cell), Vector2(n * _cell, i * _cell), Color(LINE, 0.35), 1.5)
	# Room walls: a dark line with a light edge beside it, like a floor plan.
	for r in n:
		for c in n:
			if c + 1 < n and p.region(r, c) != p.region(r, c + 1):
				var x := (c + 1) * _cell
				draw_line(Vector2(x + 4, r * _cell), Vector2(x + 4, (r + 1) * _cell), Color(1, 1, 1, 0.25), 2.0)
				draw_line(Vector2(x, r * _cell - 2.5), Vector2(x, (r + 1) * _cell + 2.5), LINE, 5.0)
			if r + 1 < n and p.region(r, c) != p.region(r + 1, c):
				var y := (r + 1) * _cell
				draw_line(Vector2(c * _cell, y + 4), Vector2((c + 1) * _cell, y + 4), Color(1, 1, 1, 0.25), 2.0)
				draw_line(Vector2(c * _cell - 2.5, y), Vector2((c + 1) * _cell + 2.5, y), LINE, 5.0)
	draw_rect(Rect2(0, 0, n * _cell, n * _cell), LINE, false, 6.0)


## The board's wooden frame on the table: a shadow, the wood lit from the upper
## left, a gold inlay line and little brass corners.
func _draw_frame(side: float) -> void:
	var outer := Rect2(-FRAME_W, -FRAME_W, side + FRAME_W * 2, side + FRAME_W * 2)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.45)
	sb.set_corner_radius_all(18)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 26
	sb.shadow_offset = Vector2(10, 16)
	draw_style_box(sb, outer)
	var pts := PackedVector2Array([outer.position, Vector2(outer.end.x, outer.position.y), outer.end, Vector2(outer.position.x, outer.end.y)])
	draw_polygon(pts, PackedColorArray([FRAME_LIT, FRAME, FRAME.darkened(0.3), FRAME]))
	for k in 7:   # wood grain
		var y := outer.position.y + 6 + k * (outer.size.y - 12) / 6.0
		draw_line(Vector2(outer.position.x + 6, y), Vector2(outer.position.x + 20, y + 30), Color(0, 0, 0, 0.12), 2.0)
		draw_line(Vector2(outer.end.x - 20, y), Vector2(outer.end.x - 6, y + 30), Color(0, 0, 0, 0.12), 2.0)
	draw_rect(Rect2(-9, -9, side + 18, side + 18), Color(UiTheme.GOLD, 0.7), false, 3.0)
	for corner in [Vector2(0, 0), Vector2(side, 0), Vector2(0, side), Vector2(side, side)]:
		var c: Vector2 = corner + (corner - Vector2.ONE * side / 2.0).sign() * FRAME_W * 0.5
		draw_circle(c, 11.0, Color("b98a3e"))
		draw_circle(c - Vector2(3, 3), 4.0, Color(1, 1, 1, 0.45))


## A moth-eaten hole: a ragged dark gap with a Mothkin's mint eyes inside.
func _draw_hole(rect: Rect2, idx: int) -> void:
	var c := rect.get_center()
	var s := rect.size.x
	var pts := PackedVector2Array()
	for k in 14:
		var a := TAU * k / 14.0
		var r := s * (0.36 + 0.07 * sin(k * 2.7 + idx))   # nibbled edge
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, HOLE)
	for k in 5:
		var a := TAU * (k / 5.0 + 0.1)
		draw_circle(c + Vector2(cos(a), sin(a)) * s * 0.41, s * 0.035, HOLE)   # loose crumbs of board
	var blink := fmod(_t + idx * 0.37, 4.0) < 0.15
	for sx: float in [-1.0, 1.0]:
		var e := c + Vector2(sx * s * 0.1, s * 0.02)
		draw_circle(e, s * 0.07, Color(MischiefArt.MINT, 0.18))
		if blink:
			draw_line(e - Vector2(s * 0.04, 0), e + Vector2(s * 0.04, 0), MischiefArt.MINT, 2.5)
		else:
			draw_circle(e, s * 0.035, MischiefArt.MINT)


## Light per-region pattern so regions differ by more than colour.
func _draw_pattern(rect: Rect2, reg: int) -> void:
	var col := Color(0, 0, 0, 0.12)
	var s := rect.size.x
	var o := rect.position
	match reg % 9:
		0: pass
		1:
			for i in 3:
				draw_line(o + Vector2(s * (0.25 + i * 0.25), 0), o + Vector2(s * (0.25 + i * 0.25), s), col, 2.0)
		2:
			for i in 3:
				draw_line(o + Vector2(0, s * (0.25 + i * 0.25)), o + Vector2(s, s * (0.25 + i * 0.25)), col, 2.0)
		3:
			draw_line(o, o + Vector2(s, s), col, 2.0)
			draw_line(o + Vector2(s * 0.5, 0), o + Vector2(s, s * 0.5), col, 2.0)
			draw_line(o + Vector2(0, s * 0.5), o + Vector2(s * 0.5, s), col, 2.0)
		4:
			for i in 2:
				for j in 2:
					draw_circle(o + Vector2(s * (0.3 + i * 0.4), s * (0.3 + j * 0.4)), s * 0.05, col)
		5:
			draw_line(o + Vector2(s, 0), o + Vector2(0, s), col, 2.0)
			draw_line(o + Vector2(s * 0.5, 0), o + Vector2(0, s * 0.5), col, 2.0)
			draw_line(o + Vector2(s, s * 0.5), o + Vector2(s * 0.5, s), col, 2.0)
		6:
			draw_rect(Rect2(o + Vector2(s * 0.2, s * 0.2), Vector2(s * 0.6, s * 0.6)), col, false, 2.0)
		7:
			draw_circle(o + Vector2(s * 0.5, s * 0.5), s * 0.28, col, false, 2.0)
		8:
			draw_line(o + Vector2(s * 0.5, s * 0.15), o + Vector2(s * 0.5, s * 0.85), col, 2.0)
			draw_line(o + Vector2(s * 0.15, s * 0.5), o + Vector2(s * 0.85, s * 0.5), col, 2.0)

class_name GameBackdrop
extends Control
## The scene behind a mini-game, drawn in code (docs/ART_STYLE.md palette,
## light from the upper left):
##   "lab"    (Potion Sort): stone wall, moonlit window, a shelf of jars, candles
##   "seance" (Séance): plum wallpaper, a round velvet table under the board, candles
##   "garden" (Cursed Vines): night sky and moon, a mossy garden wall, ivy, grass
## A painted picture replaces the drawn scene automatically:
## res://assets/art/minigames/<kind>_bg.png (scaled to cover the screen).
## The candles and the Séance table are separate pieces drawn over the scene, so they
## always sit at the board whatever the screen shape (painted: candle.png and
## seance_table.png in the same folder). The flames, dust, wisps, fireflies and the
## vignette stay on top.
##
## `focus` (global rect) is what the scene frames: the Séance table sits under it.
## `guide` draws only the still scene (no candles, table or moving parts), for the art
## guides (tools/render_sprite_guides.gd).

const ART_DIR := "res://assets/art/minigames/"

var kind := "lab"
var guide := false
var focus := Rect2():
	set(value):
		focus = value
		queue_redraw()
		if _live:
			_live.queue_redraw()

var _tex: Texture2D
var _live: _Live

static var _glow_tex: GradientTexture2D
static var _sprites := {}


## A soft round glow (light, candle halo) that fades smoothly to nothing.
static func glow(ci: CanvasItem, center: Vector2, radius: float, col: Color) -> void:
	if _glow_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
		_glow_tex = GradientTexture2D.new()
		_glow_tex.gradient = g
		_glow_tex.fill = GradientTexture2D.FILL_RADIAL
		_glow_tex.fill_from = Vector2(0.5, 0.5)
		_glow_tex.fill_to = Vector2(1.0, 0.5)
		_glow_tex.width = 128
		_glow_tex.height = 128
	ci.draw_texture_rect(_glow_tex, Rect2(center - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), false, col)


static func make(p_kind: String) -> GameBackdrop:
	var b := GameBackdrop.new()
	b.kind = p_kind
	return b


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	if guide:
		return
	var path := ART_DIR + kind + "_bg.png"
	if ResourceLoader.exists(path):
		_tex = load(path)
	_live = _Live.new()
	_live.back = self
	add_child(_live)


func _draw() -> void:
	if _tex:
		var s := maxf(size.x / _tex.get_width(), size.y / _tex.get_height())
		var ts := Vector2(_tex.get_width(), _tex.get_height()) * s
		draw_texture_rect(_tex, Rect2((size - ts) / 2.0, ts), false)
	else:
		match kind:
			"seance": _draw_seance()
			"garden": _draw_garden()
			_: _draw_lab()
	if guide:
		return
	if kind == "seance":
		table(self, _table_center(), _table_radius())
	for cd in candles():
		candle(self, cd[0], cd[1])


## A candle (unlit: the live layer adds the flame at p, the top of the wax), size s.
static func candle(ci: CanvasItem, p: Vector2, s: float) -> void:
	var w := 22.0 * s
	var h := 90.0 * s
	var tex := _sprite("candle")
	if tex:   # wick tip to the bottom of the holder
		var sh := h + w * 0.4 + 8.0 * s
		var sw := sh * tex.get_width() / float(tex.get_height())
		ci.draw_texture_rect(tex, Rect2(p.x - sw / 2.0, p.y - 8.0 * s, sw, sh), false)
		return
	ci.draw_rect(Rect2(p.x - w / 2, p.y, w, h), Color("efe3c8"))
	ci.draw_rect(Rect2(p.x - w / 2, p.y, w * 0.3, h), Color(1, 1, 1, 0.25))
	ci.draw_circle(p + Vector2(w * 0.1, 2), w * 0.28, Color("efe3c8"))   # a wax drip
	ci.draw_colored_polygon(_oval(p + Vector2(0, h), Vector2(w * 1.3, w * 0.4)), Color("6a4e38"))
	ci.draw_line(p, p - Vector2(0, 8 * s), Color("2a1f1a"), 2.0)


## The Séance table: a round velvet cloth with a gold fringe, centred at c, radius r.
static func table(ci: CanvasItem, c: Vector2, r: float, shadow: bool = true) -> void:
	if shadow:
		ci.draw_colored_polygon(_oval(c + Vector2(0, r * 0.1), Vector2(r * 1.04, r * 0.98)), Color(0, 0, 0, 0.35))
	var tex := _sprite("seance_table")
	if tex:   # fringe to fringe
		var tw := (r + 14.0) * 2.0
		var th := tw * tex.get_height() / float(tex.get_width())
		ci.draw_texture_rect(tex, Rect2(c - Vector2(tw, th) / 2.0, Vector2(tw, th)), false)
		return
	ci.draw_colored_polygon(_oval(c, Vector2(r, r * 0.94)), Color("3b1f4d"))
	ci.draw_colored_polygon(_oval(c - Vector2(r * 0.12, r * 0.14), Vector2(r * 0.8, r * 0.72)), Color("472659"))   # lit from the upper left
	for k in 72:
		var a := TAU * k / 72.0
		var p := c + Vector2(cos(a) * r, sin(a) * r * 0.94)
		ci.draw_line(p, p + Vector2(cos(a), sin(a)) * 14, Color("c9a35a", 0.55), 3.0)
	var ring := _oval(c, Vector2(r - 10, r * 0.94 - 10))
	ring.append(ring[0])
	ci.draw_polyline(ring, Color("c9a35a", 0.35), 3.0, true)


static func _sprite(name: String) -> Texture2D:
	if not _sprites.has(name):
		var path := ART_DIR + name + ".png"
		_sprites[name] = load(path) if ResourceLoader.exists(path) else null
	return _sprites[name]


static func _oval(c: Vector2, radii: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 48:
		var a := TAU * k / 48.0
		pts.append(c + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	return pts


## Candle flames (position, size) the live layer flickers.
func candles() -> Array:
	match kind:
		"lab":
			return [[Vector2(150, size.y - 150), 1.0], [Vector2(292, 537), 0.7]]
		"seance":
			# Just outside the board's corners: clear of the side columns.
			var c := _table_center()
			var half := maxf(focus.size.x, 400.0) / 2.0 + 62.0
			return [[c + Vector2(-half, -half * 0.55), 0.8], [c + Vector2(half, -half * 0.55), 0.8],
					[c + Vector2(-half, half - 90.0), 0.9], [c + Vector2(half, half - 90.0), 0.9]]
	return []


# ---------- the lab ----------

func _draw_lab() -> void:
	_gradient(Rect2(Vector2.ZERO, size), Color("2c2240"), Color("140f1c"))
	# Stone blocks, a little uneven.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var bh := 84.0
	for row in ceili(size.y / bh):
		var x := -rng.randf_range(0, 120) - (60.0 if row % 2 else 0.0)
		while x < size.x:
			var w := rng.randf_range(150, 230)
			var r := Rect2(x + 3, row * bh + 3, w - 6, bh - 6)
			var tint := rng.randf_range(-0.03, 0.04)
			_round_rect(r, 8, Color(0.6 + tint, 0.55 + tint, 0.75 + tint, 0.06))
			draw_line(Vector2(r.position.x + 6, r.position.y + 2), Vector2(r.end.x - 6, r.position.y + 2), Color(1, 1, 1, 0.04), 2.0)
			x += w
	# Moonlit arched window, upper left, with its beam across the room.
	var win := Rect2(70, 180, 250, 420)
	var beam := Color(0.66, 0.94, 0.88, 0.05)
	draw_polygon(PackedVector2Array([win.position + Vector2(win.size.x, 60), win.position + Vector2(0, 160),
			Vector2(900, size.y), Vector2(1450, size.y)]),
			PackedColorArray([beam, beam, Color(beam, 0.0), Color(beam, 0.0)]))
	_arch(win.grow(16), Color("2a2236"))
	_arch(win, Color("1a2645"), Color("2c4170"))
	glow(self, win.position + Vector2(win.size.x * 0.66, 120), 110, Color(0.9, 0.95, 0.85, 0.25))
	draw_circle(win.position + Vector2(win.size.x * 0.66, 120), 38, Color("e8eed8"))
	for k in 3:
		draw_circle(win.position + Vector2(40 + k * 70, 230 + (k % 2) * 60), 2.0, Color(1, 1, 1, 0.5))
	var mull := Color("3a2f4a")
	draw_line(win.position + Vector2(win.size.x / 2, 0), win.position + Vector2(win.size.x / 2, win.size.y), mull, 10.0)
	draw_line(win.position + Vector2(0, win.size.y * 0.55), win.position + Vector2(win.size.x, win.size.y * 0.55), mull, 10.0)
	draw_rect(Rect2(win.position.x - 28, win.end.y, win.size.x + 56, 22), Color("3b2d27"))   # sill
	draw_rect(Rect2(win.position.x - 28, win.end.y, win.size.x + 56, 5), Color("5a4536"))
	# A high shelf of jars and books, upper right.
	var shelf_y := 300.0
	var sx := size.x - 470
	draw_rect(Rect2(sx, shelf_y, 440, 18), Color("4a3628"))
	draw_rect(Rect2(sx, shelf_y, 440, 5), Color("6a4e38"))
	for b in 2:
		draw_rect(Rect2(sx + 50 + b * 320, shelf_y + 18, 12, 34), Color("3a2a20"))
	var jar_cols := [Color("4f8fe6"), Color("7cc35a"), Color("e66fd2"), Color("f4c77b")]
	var jx := sx + 20
	for k in 7:
		if k == 2 or k == 5:
			for bk in 3:   # a few books
				var bw := 18.0 + bk * 3
				draw_rect(Rect2(jx, shelf_y - 70 + bk * 6, bw, 70 - bk * 6), Color("5a3a4a").lerp(Color("3a4a5a"), bk / 2.0))
				jx += bw + 2
			jx += 14
			continue
		var jh := 46.0 + (k * 13) % 30
		var jw := 34.0 + (k * 7) % 14
		var jr := Rect2(jx, shelf_y - jh, jw, jh)
		_round_rect(jr, 8, Color(0.8, 0.9, 1.0, 0.12))
		_round_rect(Rect2(jr.position.x + 4, jr.position.y + jh * 0.4, jw - 8, jh * 0.6 - 4), 6, Color(jar_cols[k % 4], 0.45))
		draw_rect(Rect2(jx + jw * 0.25, jr.position.y - 8, jw * 0.5, 9), Color("6a4a32"))
		draw_line(jr.position + Vector2(6, 8), jr.position + Vector2(6, jh - 8), Color(1, 1, 1, 0.18), 3.0)
		jx += jw + 16


# ---------- the séance parlour ----------

func _table_center() -> Vector2:
	if focus.size == Vector2.ZERO:
		return size / 2.0
	return focus.get_center() - global_position


func _table_radius() -> float:
	return maxf(focus.size.x, 400.0) * 0.62


func _draw_seance() -> void:
	_gradient(Rect2(Vector2.ZERO, size), Color("2b1a33"), Color("150d19"))
	# Damask wallpaper: faint diamonds with little fleurs.
	var step := Vector2(120, 140)
	for row in ceili(size.y / step.y) + 1:
		for col in ceili(size.x / step.x) + 1:
			var c := Vector2(col * step.x + (step.x / 2.0 if row % 2 else 0.0), row * step.y)
			var d := PackedVector2Array([c + Vector2(0, -34), c + Vector2(22, 0), c + Vector2(0, 34), c + Vector2(-22, 0)])
			draw_colored_polygon(d, Color(0.8, 0.6, 0.9, 0.05))
			draw_circle(c + Vector2(0, -44), 5, Color(0.8, 0.6, 0.9, 0.05))
	# Wainscot panelling along the bottom.
	var wy := size.y * 0.72
	draw_rect(Rect2(0, wy, size.x, size.y - wy), Color("21131f"))
	draw_rect(Rect2(0, wy, size.x, 10), Color("3a2430"))
	for k in ceili(size.x / 240.0):
		_round_rect(Rect2(k * 240 + 24, wy + 40, 192, size.y - wy - 70), 6, Color(1, 1, 1, 0.025))


# ---------- the moonlit garden ----------

func _draw_garden() -> void:
	var wall_top := size.y * 0.3
	_gradient(Rect2(0, 0, size.x, wall_top + 40), Color("101a33"), Color("23314f"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for k in 60:
		var p := Vector2(rng.randf() * size.x, rng.randf() * wall_top)
		draw_circle(p, rng.randf_range(1.0, 2.4), Color(1, 1, 1, rng.randf_range(0.25, 0.7)))
	var moon := Vector2(size.x - 250, 130)
	glow(self, moon, 230, Color(0.9, 0.95, 0.85, 0.22))
	draw_circle(moon, 54, Color("eef2dc"))
	draw_circle(moon + Vector2(-16, -12), 14, Color(0.8, 0.82, 0.72, 0.5))
	draw_circle(moon + Vector2(20, 20), 9, Color(0.8, 0.82, 0.72, 0.5))
	# Far trees.
	for k in 9:
		var x := k * 240.0 + rng.randf_range(-40, 40)
		_ellipse(Vector2(x, wall_top + 10), Vector2(rng.randf_range(120, 190), rng.randf_range(90, 140)), Color("16233a"))
	# The garden wall: mossy stone, lit from the upper left.
	draw_rect(Rect2(0, wall_top, size.x, size.y - wall_top), Color("2e2a3a"))
	var bh := 70.0
	for row in ceili((size.y - wall_top) / bh):
		var x := -rng.randf_range(0, 100) - (50.0 if row % 2 else 0.0)
		while x < size.x:
			var w := rng.randf_range(120, 190)
			var rr := Rect2(x + 3, wall_top + row * bh + 3, w - 6, bh - 6)
			_round_rect(rr, 10, Color(0.55, 0.55, 0.7, 0.09 + rng.randf_range(-0.03, 0.03)))
			if rng.randf() < 0.3:
				_ellipse(rr.position + Vector2(rr.size.x * 0.5, 4), Vector2(rr.size.x * 0.35, 9), Color("4b6b3f", 0.5))
			x += w
	draw_rect(Rect2(0, wall_top - 14, size.x, 24), Color("3d384a"))
	draw_rect(Rect2(0, wall_top - 14, size.x, 6), Color("57516a"))
	# Ivy hanging down the wall in strands at the screen's edges, clear of the UI.
	for k in 10:
		var side := k % 2
		var x := rng.randf_range(8, 90)
		if side == 1:
			x = size.x - x
		var p := Vector2(x, wall_top - 6)
		var length := rng.randf_range(160, 520)
		var stem := PackedVector2Array([p])
		var drift := rng.randf_range(-0.6, 0.6)
		var y := 0.0
		while y < length:
			y += 22.0
			p += Vector2(sin(y * 0.03 + k) * 6.0 + drift * 4.0, 22.0)
			stem.append(p)
		draw_polyline(stem, Color("2f4a2c"), 3.0)
		for j in range(1, stem.size()):
			var a := (PI * 0.15 if j % 2 == 0 else PI * 0.85) + rng.randf_range(-0.3, 0.3)
			var s := rng.randf_range(16, 26) * (1.0 - 0.4 * j / stem.size())
			_leaf(stem[j], s, a, Color("3f6b44").lerp(Color("5a8a4a"), rng.randf()))
	# Grass along the bottom.
	var gy := size.y - 60
	draw_rect(Rect2(0, gy, size.x, 60), Color("22351f"))
	for k in 260:
		var x := rng.randf() * size.x
		var h := rng.randf_range(20, 54)
		draw_line(Vector2(x, size.y), Vector2(x + rng.randf_range(-10, 10), gy - h + 40), Color("33532c").lerp(Color("4f7a3e"), rng.randf()), 3.0)


# ---------- shapes ----------

func _gradient(r: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
			PackedColorArray([top, top, bottom, bottom]))


func _round_rect(r: Rect2, radius: float, col: Color) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(int(radius))
	draw_style_box(sb, r)


func _ellipse(c: Vector2, radii: Vector2, col: Color) -> void:
	draw_colored_polygon(_oval(c, radii), col)


## An arch-topped shape; with `bottom_col` it shades from col (top) to bottom_col.
func _arch(r: Rect2, col: Color, bottom_col: Color = Color(0, 0, 0, 0)) -> void:
	var pts := PackedVector2Array()
	var rad := r.size.x / 2.0
	for k in 17:
		var a := PI + PI * k / 16.0
		pts.append(Vector2(r.position.x + rad + cos(a) * rad, r.position.y + rad + sin(a) * rad))
	pts.append(r.end)
	pts.append(Vector2(r.position.x, r.end.y))
	if bottom_col.a == 0.0:
		draw_colored_polygon(pts, col)
		return
	var cols := PackedColorArray()
	for p in pts:
		cols.append(col.lerp(bottom_col, (p.y - r.position.y) / r.size.y))
	draw_polygon(pts, cols)


func _leaf(p: Vector2, s: float, a: float, col: Color) -> void:
	var d := Vector2(cos(a), sin(a))
	var n := d.orthogonal()
	draw_colored_polygon(PackedVector2Array([p, p + d * s * 0.5 + n * s * 0.32, p + d * s, p + d * s * 0.5 - n * s * 0.32]), col)
	draw_line(p, p + d * s * 0.9, col.darkened(0.3), 1.5)


## The moving parts over the scene: candle flames and their glow, floating dust
## (lab), drifting mint wisps (séance), fireflies (garden), then a soft vignette.
class _Live extends Control:
	var back: GameBackdrop
	var _t := 0.0

	func _ready() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		for cd in back.candles():
			_flame(cd[0], cd[1], cd[0].x)
		match back.kind:
			"lab": _motes(Color(1.0, 0.92, 0.75), 40, 1.6, 12.0)
			"seance": _wisps()
			"garden": _fireflies()
		_vignette()

	func _flame(p: Vector2, s: float, seed_x: float) -> void:
		var f := 1.0 + 0.08 * sin(_t * 9.0 + seed_x) + 0.05 * sin(_t * 23.0 + seed_x * 0.3)
		GameBackdrop.glow(self, p - Vector2(0, 14 * s), 230.0 * s * f, Color(1.0, 0.72, 0.38, 0.22))
		var tip := p - Vector2(sin(_t * 5.0 + seed_x) * 2.0 * s, 34 * s * f)
		draw_colored_polygon(PackedVector2Array([tip, p + Vector2(7, -8) * s, p + Vector2(0, -2) * s, p + Vector2(-7, -8) * s]), Color("ffb347"))
		draw_circle(p - Vector2(0, 10 * s), 5.0 * s, Color("fff1b0"))

	func _motes(col: Color, count: int, r: float, speed: float) -> void:
		for k in count:
			var h := float(k) * 12.9898
			var x := fmod(absf(sin(h) * 43758.5) * size.x + sin(_t * 0.3 + k) * 30.0, size.x)
			var y := fmod(absf(cos(h) * 24634.6) * size.y - _t * speed * (0.5 + fmod(h, 1.0)), size.y)
			if y < 0:
				y += size.y
			draw_circle(Vector2(x, y), r, Color(col, 0.18 + 0.12 * sin(_t * 2.0 + k)))

	func _wisps() -> void:
		for k in 7:
			var h := float(k) * 7.31
			var x := fmod(absf(sin(h) * 9931.7) * size.x + _t * 14.0 * (k % 2 * 2 - 1), size.x)
			if x < 0:
				x += size.x
			var y := size.y * (0.15 + 0.7 * fmod(absf(cos(h) * 413.1), 1.0)) + sin(_t * 0.7 + k) * 30.0
			var a := 0.06 + 0.05 * sin(_t * 1.3 + k)
			for j in 5:
				draw_circle(Vector2(x - j * 10.0 * (k % 2 * 2 - 1), y + j * 3.0), 18.0 - j * 3.0, Color(UiTheme.MINT, a))

	func _fireflies() -> void:
		for k in 26:
			var h := float(k) * 3.77
			var base := Vector2(fmod(absf(sin(h) * 5831.3), 1.0) * size.x, size.y * (0.3 + 0.65 * fmod(absf(cos(h) * 917.9), 1.0)))
			var p := base + Vector2(sin(_t * 0.6 + k) * 40.0, cos(_t * 0.8 + k * 1.7) * 26.0)
			var a := clampf(0.5 + 0.5 * sin(_t * 1.7 + k * 2.3), 0.0, 1.0)
			GameBackdrop.glow(self, p, 22.0, Color(0.95, 1.0, 0.6, 0.35 * a))
			draw_circle(p, 3.0, Color(0.95, 1.0, 0.65, 0.8 * a))

	## Darker edges, so the eye goes to the middle.
	func _vignette() -> void:
		var c := size / 2.0
		var inner := PackedVector2Array()
		var outer := PackedVector2Array()
		var n := 32
		for k in n:
			var a := TAU * k / n
			var d := Vector2(cos(a), sin(a))
			inner.append(c + d * size * 0.42)
			var t := minf(c.x / maxf(absf(d.x), 0.001), c.y / maxf(absf(d.y), 0.001)) * 1.5
			outer.append(c + d * t)
		var clear := Color(0, 0, 0, 0)
		var dark := Color(0.03, 0.01, 0.05, 0.6)
		for k in n:
			var j := (k + 1) % n
			draw_polygon(PackedVector2Array([inner[k], inner[j], outer[j], outer[k]]),
					PackedColorArray([clear, clear, dark, dark]))

class_name IconArt
extends RefCounted
## Small icons drawn in code, lit from the upper left (docs/ART_STYLE.md):
## the star and the coin, and one picture per mini-game for the game picker.
## A painted res://assets/art/ui/<name>.png replaces any of them automatically.

const ART_DIR := "res://assets/art/ui/"
const GOLD := Color("f4c77b")
const GOLD_DARK := Color("b8853a")
const GOLD_LIGHT := Color("fff0c4")

static var _tex := {}
## Art guides (tools/render_sprite_guides.gd): always the code drawing.
static var use_art := true


static func star(ci: CanvasItem, c: Vector2, r: float) -> void:
	if _art(ci, "star", c, r):
		return
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI / 2 + TAU * k / 10.0
		pts.append(c + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.46))
	var out := PackedVector2Array()
	for p in pts:
		out.append(c + (p - c) * 1.12)
	ci.draw_colored_polygon(out, GOLD_DARK)
	# Facets: wedges facing the upper left are lighter.
	for k in 10:
		var a := pts[k]
		var b := pts[(k + 1) % 10]
		var mid := ((a + b) / 2.0 - c).normalized()
		var lit := mid.dot(Vector2(-0.7, -0.7)) > 0.0
		ci.draw_colored_polygon(PackedVector2Array([c, a, b]), GOLD_LIGHT.lerp(GOLD, 0.35) if lit else GOLD)


static func coin(ci: CanvasItem, c: Vector2, r: float) -> void:
	if _art(ci, "coin", c, r):
		return
	ci.draw_circle(c + Vector2(0, r * 0.08), r, GOLD_DARK)
	ci.draw_circle(c, r * 0.94, GOLD)
	ci.draw_arc(c, r * 0.72, 0, TAU, 32, GOLD_DARK, maxf(1.5, r * 0.09), true)
	ci.draw_arc(c, r * 0.8, PI * 1.05, PI * 1.55, 12, Color(GOLD_LIGHT, 0.9), maxf(1.5, r * 0.12), true)
	# A little embossed wisp in the middle.
	var g := c + Vector2(0, -r * 0.08)
	ci.draw_circle(g, r * 0.26, GOLD_DARK)
	ci.draw_rect(Rect2(g.x - r * 0.26, g.y, r * 0.52, r * 0.3), GOLD_DARK)
	ci.draw_circle(g + Vector2(-r * 0.1, -r * 0.02), r * 0.05, GOLD)
	ci.draw_circle(g + Vector2(r * 0.1, -r * 0.02), r * 0.05, GOLD)


## One picture per mini-game (the game picker cards), fitting a square of side s.
static func game(ci: CanvasItem, game_id: String, c: Vector2, s: float, t: float) -> void:
	if _art(ci, game_id + "_icon", c, s / 2.0):
		return
	match game_id:
		"potion_sort": _potions(ci, c, s, t)
		"seance": _seance(ci, c, s, t)
		"cursed_vines": _vines(ci, c, s, t)


static func _potions(ci: CanvasItem, c: Vector2, s: float, t: float) -> void:
	var cols := [Color("e8505b"), Color("4f8fe6"), Color("7cc35a")]
	for k in 3:
		var x := c.x + (k - 1) * s * 0.3
		var tilt := sin(t * 2.0 + k) * 0.03
		var body := Rect2(x - s * 0.11, c.y - s * 0.2, s * 0.22, s * 0.56)
		GameBackdrop.glow(ci, body.get_center(), s * 0.3, Color(cols[k], 0.25))
		ci.draw_rect(body, Color(0.8, 0.9, 1.0, 0.12))
		var fill := 0.55 + 0.1 * k
		var liquid := Rect2(body.position.x + 4, body.end.y - body.size.y * fill, body.size.x - 8, body.size.y * fill - 4)
		ci.draw_rect(liquid, cols[k])
		ci.draw_rect(Rect2(liquid.position, Vector2(liquid.size.x, 4)), Color(cols[k]).lightened(0.4))
		ci.draw_rect(Rect2(x - s * 0.05, body.position.y - s * 0.12 + tilt, s * 0.1, s * 0.12), Color(0.8, 0.9, 1.0, 0.25))
		ci.draw_rect(body, Color(0.85, 0.93, 1.0, 0.6), false, 2.0)
		ci.draw_line(body.position + Vector2(6, 8), Vector2(body.position.x + 6, body.end.y - 8), Color(1, 1, 1, 0.35), 3.0)


static func _seance(ci: CanvasItem, c: Vector2, s: float, t: float) -> void:
	var cols := [Color("e8a0a0"), Color("f4c77b"), Color("a8d88a"), Color("8fb8ee"), Color("c9b6ff")]
	var cell := s * 0.24
	var o := c - Vector2.ONE * cell * 1.5
	for r in 3:
		for k in 3:
			var col: Color = cols[(r * 2 + k * 3 + (1 if r == k else 0)) % cols.size()]
			ci.draw_rect(Rect2(o + Vector2(k, r) * cell, Vector2.ONE * cell).grow(-1), col)
	ci.draw_rect(Rect2(o, Vector2.ONE * cell * 3), Color("1b1424"), false, 4.0)
	GhostArt.draw(ci, o + Vector2(1.5, 1.3 + 0.05 * sin(t * 2.0)) * cell, cell / 160.0)


static func _vines(ci: CanvasItem, c: Vector2, s: float, t: float) -> void:
	# A little 3×3 courtyard: gold mosaic showing where vines were pulled, one
	# vine still lying across it with its arrow bud pointing out.
	var cell := s * 0.24
	var o := c - Vector2.ONE * cell * 1.5
	var gold := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]
	for r in 3:
		for k in 3:
			var rect := Rect2(o + Vector2(k, r) * cell, Vector2.ONE * cell).grow(-2)
			if Vector2i(k, r) in gold:
				ci.draw_rect(rect, GOLD)
				ci.draw_rect(Rect2(rect.position, Vector2(rect.size.x, 4)), GOLD_LIGHT)
			else:
				ci.draw_rect(rect, Color("362b22"))
	ci.draw_rect(Rect2(o, Vector2.ONE * cell * 3), Color("1b1424"), false, 4.0)
	var pts := PackedVector2Array([o + Vector2(0.5, 2.5) * cell, o + Vector2(1.5, 2.5) * cell, o + Vector2(1.5, 1.5) * cell,
			o + Vector2(2.5, 1.5) * cell])
	var w := cell * 0.42
	ci.draw_polyline(pts, Color("1f3a24"), w * 1.3)
	ci.draw_polyline(pts, Color("58924a"), w)
	for p in pts:
		ci.draw_circle(p, w * 0.5, Color("58924a"))
	for k in range(1, pts.size()):
		var mid := (pts[k - 1] + pts[k]) / 2.0
		var d := (pts[k] - pts[k - 1]).normalized()
		var n := d.orthogonal() * (1.0 if k % 2 else -1.0)
		var a := mid + n * w * 0.35
		ci.draw_colored_polygon(PackedVector2Array([a, a + d * cell * 0.14 + n * cell * 0.12, a + n * cell * 0.34,
				a - d * cell * 0.14 + n * cell * 0.12]), Color("7cc35a"))
	var tip := pts[pts.size() - 1] + Vector2(cell * 0.36 + sin(t * 3.0) * cell * 0.05, 0)
	ci.draw_colored_polygon(PackedVector2Array([tip, tip + Vector2(-cell * 0.42, -cell * 0.32),
			tip + Vector2(-cell * 0.34, 0), tip + Vector2(-cell * 0.42, cell * 0.32)]), Color("8fd87a"))


static func _art(ci: CanvasItem, name: String, c: Vector2, r: float) -> bool:
	if not use_art:
		return false
	if not _tex.has(name):
		var path := ART_DIR + name + ".png"
		_tex[name] = load(path) if ResourceLoader.exists(path) else null
	var tex: Texture2D = _tex[name]
	if tex == null:
		return false
	var k := r * 2.0 / maxf(tex.get_width(), tex.get_height())   # fit the square, keep the shape
	var ts := Vector2(tex.get_width(), tex.get_height()) * k
	ci.draw_texture_rect(tex, Rect2(c - ts / 2.0, ts), false)
	return true

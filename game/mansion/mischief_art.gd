class_name MischiefArt
extends RefCounted
## The Mischiefs and their Hobs (docs/MISCHIEFS.md), drawn at a creature's feet.
## Real art drops in automatically: assets/art/mischiefs/<kind>_mischief.png and
## <kind>_hob.png (bottom-centre on the feet, scaled to the kind's height).
## Without it, a placeholder made of simple shapes in each creature's own colours.
## No draw_set_transform here (RoomView's camera owns it): sx/sy squash, stretch
## or flip (negative sx) by scaling every point by hand.

const ART_DIR := "res://assets/art/mischiefs/"
const MINT := Color("a8f0e0")
const GOLD := Color("f4c77b")
const EYE_DARK := Color("3a2a20")

## h = height in tiles; group = how many peek out together; motion = how they move
## (RoomView animates it); fly = they hover off the floor; sfx = tapped sound;
## hob_glow = the Hob glows (drawn behind painted art too, which has no halo of its own).
const KINDS := {
	"dustling": {"h": 0.34, "group": 4, "motion": "float", "fly": true, "sfx": "sneeze",
		"col": Color("a99fb8"), "hob_col": Color("f6eedc")},
	"crumblin": {"h": 0.4, "group": 3, "motion": "march", "fly": false, "sfx": "crunch",
		"col": Color("7a5534"), "hob_col": Color("d9a35b")},
	"inkmite": {"h": 0.36, "group": 2, "motion": "slide", "fly": false, "sfx": "blop",
		"col": Color("2b3566"), "hob_col": Color("8a5a3a")},
	"hushling": {"h": 0.42, "group": 1, "motion": "crawl", "fly": false, "sfx": "hum",
		"col": Color("6b4a6e"), "hob_col": Color("c98ba8"), "shell": Color("8c7a4a"), "hob_shell": Color("e8c25a")},
	"button_imp": {"h": 0.56, "group": 2, "motion": "hop", "fly": false, "sfx": "boing",
		"cols": [Color("c9a0a0"), Color("a0b8c9"), Color("c9c3a0")],
		"hob_cols": [Color("d9534f"), Color("3fa7d6"), Color("f2c14e")]},
	"thistlewick": {"h": 0.82, "group": 2, "motion": "tiptoe", "fly": false, "sfx": "poof",
		"col": Color("9c8ab8"), "hob_col": Color("f2c14e"), "legs": Color("7c8c74"), "hob_legs": Color("6b9a4a")},
	"mothkin": {"h": 0.36, "group": 3, "motion": "flutter", "fly": true, "sfx": "flutter",
		"col": Color("8e8a93"), "hob_col": Color("bdf5e6"), "hob_glow": Color(0.74, 0.96, 0.9, 0.3)},
	"shadow": {"h": 0.92, "group": 1, "motion": "twirl", "fly": false, "sfx": "swish",
		"col": Color("2a2350"), "hob_col": Color("f2a65a"), "hob_glow": Color(0.96, 0.78, 0.48, 0.28)},
}

## Where painted art goes, so it covers what the placeholder covers (the crumb on a
## Crumblin's head, the note over a Hummer): [height, lift off the feet, centre x], in
## creature heights, for [Mischief, Hob]. Measured from the guides: render_sprite_guides.gd
## prints any that no longer match the placeholders.
const ART_BOX := {
	"dustling": [[0.83, 0.05, -0.25], [0.88, 0.11, 0.13]],
	"crumblin": [[1.36, 0.0, 0.0], [1.16, 0.0, 0.1]],
	"inkmite": [[1.0, 0.0, 0.05], [1.08, -0.08, 0.05]],
	"hushling": [[0.95, 0.0, 0.06], [1.36, 0.0, -0.02]],
	"button_imp": [[1.08, 0.02, 0.01], [1.24, 0.02, 0.04]],
	"thistlewick": [[1.05, -0.02, 0.0], [1.09, -0.02, 0.0]],
	"mothkin": [[0.72, 0.18, 0.0], [0.72, 0.18, 0.0]],
	"shadow": [[1.0, 0.0, -0.07], [0.91, 0.1, -0.01]],
}

static var _tex_cache := {}
## Art guides (tools/render_sprite_guides.gd): always the placeholder, with no floor shadow.
static var guide := false


static func kinds() -> Array:
	return KINDS.keys()


static func info(kind: String) -> Dictionary:
	return KINDS.get(kind, KINDS.dustling)


## Height on screen at zoom 1 (world px).
static func height_px(kind: String) -> float:
	return float(info(kind).h) * Iso.Z_PX


## Draw one creature standing (or hovering) with its feet at `feet`.
## t drives small idle motions (blinks, wing flaps); sx/sy scale it (sx < 0 flips).
static func draw(ci: CanvasItem, feet: Vector2, kind: String, hob: bool, t: float,
		alpha: float = 1.0, size: float = 1.0, sx: float = 1.0, sy: float = 1.0) -> void:
	var u := height_px(kind) * size
	var tex := _texture("%s_%s.png" % [kind, "hob" if hob else "mischief"])
	if tex:
		if hob and info(kind).has("hob_glow"):
			GameBackdrop.glow(ci, feet - Vector2(0, u * 0.45), u * 0.75, Color(info(kind).hob_glow, info(kind).hob_glow.a * alpha))
		var box: Array = ART_BOX.get(kind, [[1.0, 0.0, 0.0], [1.0, 0.0, 0.0]])[1 if hob else 0]
		var h: float = u * box[0] * sy
		var w := h * tex.get_width() / float(tex.get_height()) * absf(sx) / maxf(sy, 0.01)
		var base := feet + Vector2(box[2] * u * sx, -box[1] * u * sy)
		var r := Rect2(base - Vector2(w * 0.5, h), Vector2(w, h))
		if sx < 0.0:   # a negative width mirrors the picture in place
			r.size.x = -r.size.x
		ci.draw_texture_rect(tex, r, false, Color(1, 1, 1, alpha))
		return
	var d := _Pen.new(ci, feet, u, sx, sy, alpha)
	match kind:
		"dustling": _dustling(d, hob, t)
		"crumblin": _crumblin(d, hob, t)
		"inkmite": _inkmite(d, hob, t)
		"hushling": _hushling(d, hob, t)
		"button_imp": _button_imp(d, hob, t)
		"thistlewick": _thistlewick(d, hob, t)
		"mothkin": _mothkin(d, hob, t)
		"shadow": _shadow(d, hob, t)


static func _texture(file: String) -> Texture2D:
	if guide:
		return null
	if not _tex_cache.has(file):
		var path := ART_DIR + file
		_tex_cache[file] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[file]


# ---------- the eight placeholders (units: u = the creature's height) ----------

static func _dustling(d: _Pen, hob: bool, t: float) -> void:
	var col: Color = info("dustling").hob_col if hob else info("dustling").col
	if not hob:   # a little dust trail
		for i in 3:
			var a := 1.0 if guide else 0.35 - i * 0.1   # guides: solid, so the sheet colour can't show through
			d.blob(Vector2(-0.55 - i * 0.22, -0.12 - i * 0.05), Vector2(0.09, 0.07) * (1.0 - i * 0.25), Color(col, a))
	d.blob(Vector2(-0.36, -0.68), Vector2(0.09, 0.22), col.darkened(0.12), -0.5)   # floppy ears
	d.blob(Vector2(0.36, -0.68), Vector2(0.09, 0.22), col.darkened(0.12), 0.5)
	for c in [[0.0, -0.42, 0.34], [-0.3, -0.36, 0.22], [0.31, -0.36, 0.22], [-0.15, -0.62, 0.22], [0.16, -0.64, 0.2]]:
		d.blob(Vector2(c[0], c[1]), Vector2(c[2], c[2] * 0.9), col)
	d.blob(Vector2(-0.08, -0.6), Vector2(0.14, 0.08), col.lightened(0.18))
	d.eyes(Vector2(0, -0.46), 0.13, 0.045, hob, t)
	if hob:   # a tiny gold feather duster
		d.line(Vector2(0.3, -0.35), Vector2(0.62, -0.78), Color("8a6a4a"), 0.04)
		d.blob(Vector2(0.66, -0.86), Vector2(0.1, 0.14), GOLD, 0.6)


static func _crumblin(d: _Pen, hob: bool, t: float) -> void:
	var col: Color = info("crumblin").hob_col if hob else info("crumblin").col
	d.shadow(0.4)
	for x in [-0.32, -0.12, 0.12, 0.32]:   # four stubby legs
		d.rect(Vector2(x - 0.05, -0.2), Vector2(0.1, 0.2), col.darkened(0.3))
	d.rect(Vector2(-0.45, -0.86), Vector2(0.9, 0.68), col)                     # the crouton
	d.rect(Vector2(-0.45, -0.86), Vector2(0.9, 0.14), col.lightened(0.18))     # toasted top
	d.rect(Vector2(-0.45, -0.3), Vector2(0.9, 0.12), col.darkened(0.15))
	for f in [[-0.3, -0.62], [0.28, -0.7], [-0.18, -0.36], [0.33, -0.42]]:      # crumb freckles
		d.blob(Vector2(f[0], f[1]), Vector2(0.035, 0.035), col.darkened(0.35))
	d.blob(Vector2(-0.24, -0.47), Vector2(0.09, 0.07), Color(1.0, 0.6, 0.55, 0.6))   # stuffed cheeks
	d.blob(Vector2(0.24, -0.47), Vector2(0.09, 0.07), Color(1.0, 0.6, 0.55, 0.6))
	d.eyes(Vector2(0, -0.6), 0.15, 0.05, hob, t)
	if hob:
		d.blob(Vector2(0, -0.5), Vector2(0.05, 0.035), Color.WHITE)                # flour on the nose
		d.blob(Vector2(0.05, -1.0), Vector2(0.3, 0.16), Color("fbf7ee"))           # floppy cook's cap
		d.blob(Vector2(0.28, -1.02), Vector2(0.14, 0.11), Color("fbf7ee"))
		d.rect(Vector2(-0.3, -0.9), Vector2(0.6, 0.06), Color("e8e0d0"))
		d.blob(Vector2(0.55, -0.32), Vector2(0.09, 0.09), Color("c8303a"))         # a cherry
		d.line(Vector2(0.55, -0.4), Vector2(0.62, -0.55), Color("4f6b3a"), 0.025)
	else:   # a stolen crumb bigger than its head
		d.poly([Vector2(-0.2, -1.32), Vector2(0.16, -1.36), Vector2(0.3, -1.12), Vector2(0.04, -0.94), Vector2(-0.26, -1.06)], Color("c8955a"))


static func _inkmite(d: _Pen, hob: bool, t: float) -> void:
	var col: Color = info("inkmite").hob_col if hob else info("inkmite").col
	d.shadow(0.3)
	d.poly([Vector2(0.18, -0.12), Vector2(0.44, -0.02), Vector2(0.2, -0.04)], col.darkened(0.3))   # quill-nib tail
	d.poly([Vector2(-0.3, -0.45), Vector2(0.0, -1.0), Vector2(0.3, -0.45)], col)                  # the point
	d.blob(Vector2(0, -0.33), Vector2(0.33, 0.33), col)
	d.blob(Vector2(-0.14, -0.52), Vector2(0.06, 0.1), Color(1, 1, 1, 0.55), -0.4)                  # glossy shine
	d.eyes(Vector2(0, -0.34), 0.12, 0.045, hob, t)
	if hob:   # round reading glasses and a ribbon-bookmark scarf
		for s in [-1.0, 1.0]:
			d.ring(Vector2(s * 0.12, -0.34), 0.085, EYE_DARK, 0.018)
		d.line(Vector2(-0.035, -0.35), Vector2(0.035, -0.35), EYE_DARK, 0.018)
		d.rect(Vector2(-0.26, -0.16), Vector2(0.52, 0.07), Color("c8303a"))
		d.poly([Vector2(0.14, -0.1), Vector2(0.24, 0.08), Vector2(0.06, 0.06)], Color("c8303a"))


static func _hushling(d: _Pen, hob: bool, t: float) -> void:
	var k := info("hushling")
	var col: Color = k.hob_col if hob else k.col
	var shell: Color = k.hob_shell if hob else k.shell
	d.shadow(0.62)
	d.blob(Vector2(0.06, -0.13), Vector2(0.62, 0.13), col)                     # long velvet foot
	d.blob(Vector2(0.52, -0.3), Vector2(0.18, 0.18), col)                      # head
	d.blob(Vector2(-0.08, -0.5), Vector2(0.37, 0.36), shell)                   # ear-trumpet shell
	var spiral := PackedVector2Array()
	for i in 26:
		var a := i * 0.5
		var r := 0.3 * (1.0 - i / 28.0)
		spiral.append(Vector2(-0.08 + cos(a) * r, -0.5 + sin(a) * r * 0.95))
	d.polyline(spiral, shell.darkened(0.35), 0.03)
	d.blob(Vector2(-0.44, -0.78), Vector2(0.11, 0.2), shell.darkened(0.15), 0.6)   # the trumpet's bell
	d.blob(Vector2(-0.46, -0.8), Vector2(0.06, 0.13), shell.darkened(0.5), 0.6)
	if not hob:
		for dent in [[-0.2, -0.65], [0.1, -0.38]]:   # tarnished dents
			d.blob(Vector2(dent[0], dent[1]), Vector2(0.04, 0.03), shell.darkened(0.3))
	d.eyes(Vector2(0.55, -0.33), 0.09, 0.04, hob, t, not hob)   # sleepy: closed while haunted
	if hob:   # it toots a note
		d.blob(Vector2(-0.68, -1.12), Vector2(0.06, 0.045), GOLD)
		d.line(Vector2(-0.63, -1.12), Vector2(-0.63, -1.36), GOLD, 0.025)


static func _button_imp(d: _Pen, hob: bool, t: float) -> void:
	var k := info("button_imp")
	var cols: Array = k.hob_cols if hob else k.cols
	d.shadow(0.26)
	var yarn: Color = Color("d97a8a") if hob else Color("9a8a9a")
	d.polyline(PackedVector2Array([Vector2(-0.16, -0.52), Vector2(-0.34, -0.6), Vector2(-0.38, -0.42)]), yarn, 0.035)   # yarn arms
	d.polyline(PackedVector2Array([Vector2(0.16, -0.52), Vector2(0.34, -0.62), Vector2(0.4, -0.78)]), yarn, 0.035)
	var stack := [[-0.2, 0.2, 4], [-0.52, 0.17, 2], [-0.8, 0.15, 0]]
	for i in stack.size():
		var y: float = stack[i][0]
		var r: float = stack[i][1]
		d.blob(Vector2(0, y), Vector2(r, r * 0.92), cols[i])
		d.ring(Vector2(0, y), r * 0.8, cols[i].darkened(0.2), 0.02)
		var holes: int = stack[i][2]
		for hi in holes:   # button holes (never on the face)
			var a := TAU * hi / holes + 0.8
			d.blob(Vector2(cos(a) * r * 0.32, y + sin(a) * r * 0.32), Vector2(0.025, 0.025), cols[i].darkened(0.45))
	d.eyes(Vector2(0, -0.8), 0.07, 0.035, hob, t)
	if hob:   # thimble helmet and a needle lance
		d.poly([Vector2(-0.13, -0.92), Vector2(-0.1, -1.08), Vector2(0.0, -1.13), Vector2(0.1, -1.08), Vector2(0.13, -0.92)], Color("c9ccd4"))
		d.line(Vector2(0.4, -0.78), Vector2(0.46, -1.25), Color("dfe3ea"), 0.02)
	else:   # sock-cuff hat
		d.rect(Vector2(-0.14, -1.02), Vector2(0.28, 0.1), Color("b8a0c8"))
		d.rect(Vector2(-0.14, -0.99), Vector2(0.28, 0.03), Color("e6dcec"))
		d.blob(Vector2(0.1, -1.05), Vector2(0.07, 0.05), Color("b8a0c8"))


static func _thistlewick(d: _Pen, hob: bool, t: float) -> void:
	var k := info("thistlewick")
	var col: Color = k.hob_col if hob else k.col
	var legs: Color = k.hob_legs if hob else k.legs
	d.shadow(0.22)
	d.line(Vector2(-0.07, -0.56), Vector2(-0.12, -0.02), legs, 0.035)   # stalk stilts
	d.line(Vector2(0.07, -0.56), Vector2(0.12, -0.02), legs, 0.035)
	d.blob(Vector2(-0.16, -0.01), Vector2(0.08, 0.03), legs)             # leaf feet
	d.blob(Vector2(0.16, -0.01), Vector2(0.08, 0.03), legs)
	d.poly([Vector2(-0.12, -0.6), Vector2(0.12, -0.6), Vector2(0.0, -0.5)], legs)   # the calyx
	if hob:   # bee wings behind
		d.blob(Vector2(-0.2, -0.98), Vector2(0.13, 0.08), Color(1, 1, 1, 0.6), -0.5)
		d.blob(Vector2(0.2, -0.98), Vector2(0.13, 0.08), Color(1, 1, 1, 0.6), 0.5)
	for i in 14:   # soft spikes, fluffy not sharp
		var a := TAU * i / 14.0
		d.line(Vector2(cos(a) * 0.14, -0.78 + sin(a) * 0.14), Vector2(cos(a) * 0.25, -0.78 + sin(a) * 0.25), col.lightened(0.2), 0.03)
	d.blob(Vector2(0, -0.78), Vector2(0.19, 0.19), col)
	if hob:
		for s in [-0.08, 0.06]:   # bee stripes on the gold fuzz
			d.rect(Vector2(-0.16, -0.78 + s), Vector2(0.32, 0.035), Color("5a4630", 0.55))
	d.eyes(Vector2(0, -0.8), 0.07, 0.035, hob, t)


static func _mothkin(d: _Pen, hob: bool, t: float) -> void:
	var col: Color = info("mothkin").hob_col if hob else info("mothkin").col
	var flap := 0.55 + 0.45 * absf(sin(t * (7.0 if hob else 13.0)))
	if hob and not guide:
		d.blob(Vector2(0, -0.45), Vector2(0.5, 0.42), Color(col, 0.16))       # soft glow
	for s in [-1.0, 1.0]:
		d.blob(Vector2(s * 0.25 * flap, -0.52), Vector2(0.27 * flap, 0.19), col, s * 0.3)
		d.blob(Vector2(s * 0.17 * flap, -0.3), Vector2(0.16 * flap, 0.12), col.darkened(0.08), -s * 0.3)
		if not hob:   # moth-holes in the lace
			for hole in [[0.26, -0.55], [0.34, -0.48], [0.16, -0.3]]:
				d.blob(Vector2(s * hole[0] * flap, hole[1]), Vector2(0.03 * flap, 0.03), col.darkened(0.45))
	d.blob(Vector2(0, -0.42), Vector2(0.09, 0.2), col.lightened(0.15))       # fluffy body
	d.line(Vector2(-0.03, -0.6), Vector2(-0.14, -0.82), col.darkened(0.3), 0.02)   # feathery antennae
	d.line(Vector2(0.03, -0.6), Vector2(0.14, -0.82), col.darkened(0.3), 0.02)
	d.blob(Vector2(-0.15, -0.84), Vector2(0.035, 0.06), col.darkened(0.2))
	d.blob(Vector2(0.15, -0.84), Vector2(0.035, 0.06), col.darkened(0.2))
	d.eyes(Vector2(0, -0.55), 0.05, 0.028, hob, t)


static func _shadow(d: _Pen, hob: bool, t: float) -> void:
	var col: Color = info("shadow").hob_col if hob else Color(info("shadow").col, 1.0 if guide else 0.88)
	d.shadow(0.4)
	if hob:   # paper-lantern dancers with a warm glow inside
		if not guide:
			d.blob(Vector2(0, -0.45), Vector2(0.48, 0.42), Color(GOLD, 0.14))
		for f in [[-0.18, -0.42, 0.18, 0.32], [0.18, -0.46, 0.16, 0.34]]:
			d.blob(Vector2(f[0], f[1]), Vector2(f[2], f[3]), col)
			d.blob(Vector2(f[0], f[1]), Vector2(f[2] * 0.55, f[3] * 0.8), col.lightened(0.3))
			for rib in [-0.16, 0.0, 0.16]:
				d.rect(Vector2(f[0] - f[2] * 0.95, f[1] + rib), Vector2(f[2] * 1.9, 0.02), col.darkened(0.25))
		d.blob(Vector2(-0.18, -0.86), Vector2(0.09, 0.09), col.darkened(0.1))
		d.blob(Vector2(0.18, -0.92), Vector2(0.09, 0.09), col.darkened(0.1))
	else:
		d.poly([Vector2(-0.24, -0.74), Vector2(-0.12, -0.74), Vector2(0.02, 0.0), Vector2(-0.42, 0.0)], col)   # her dress
		d.poly([Vector2(0.08, -0.8), Vector2(0.28, -0.8), Vector2(0.27, -0.28), Vector2(0.09, -0.28)], col)    # his coat
		d.line(Vector2(0.12, -0.3), Vector2(0.11, 0.0), col, 0.05)
		d.line(Vector2(0.24, -0.3), Vector2(0.26, 0.0), col, 0.05)
		d.line(Vector2(-0.12, -0.66), Vector2(0.1, -0.7), col, 0.05)   # holding hands
		d.blob(Vector2(-0.18, -0.85), Vector2(0.09, 0.09), col)
		d.blob(Vector2(0.18, -0.91), Vector2(0.09, 0.09), col)
	d.eyes(Vector2(-0.18, -0.86), 0.035, 0.02, hob, t)
	d.eyes(Vector2(0.18, -0.92), 0.035, 0.02, hob, t + 0.7)


## Draws in creature units: points are feet + (x * sx, y * sy) * u.
class _Pen:
	var ci: CanvasItem
	var feet: Vector2
	var u: float
	var sx: float
	var sy: float
	var alpha: float

	func _init(p_ci: CanvasItem, p_feet: Vector2, p_u: float, p_sx: float, p_sy: float, p_alpha: float) -> void:
		ci = p_ci
		feet = p_feet
		u = p_u
		sx = p_sx
		sy = p_sy
		alpha = p_alpha

	func p(v: Vector2) -> Vector2:
		return feet + Vector2(v.x * sx, v.y * sy) * u

	func c(col: Color) -> Color:
		return Color(col, col.a * alpha)

	## An ellipse at v with radii r (in units), optionally tilted.
	func blob(v: Vector2, r: Vector2, col: Color, tilt: float = 0.0) -> void:
		var pts := PackedVector2Array()
		for i in 20:
			var a := TAU * i / 20.0
			var q := Vector2(cos(a) * r.x, sin(a) * r.y).rotated(tilt)
			pts.append(p(v + q))
		ci.draw_colored_polygon(pts, c(col))

	func ring(v: Vector2, r: float, col: Color, w: float) -> void:
		var pts := PackedVector2Array()
		for i in 21:
			var a := TAU * i / 20.0
			pts.append(p(v + Vector2(cos(a), sin(a)) * r))
		ci.draw_polyline(pts, c(col), maxf(1.0, w * u))

	func rect(pos: Vector2, size: Vector2, col: Color) -> void:
		poly([pos, pos + Vector2(size.x, 0), pos + size, pos + Vector2(0, size.y)], col)

	func poly(pts: Array, col: Color) -> void:
		var out := PackedVector2Array()
		for v in pts:
			out.append(p(v))
		ci.draw_colored_polygon(out, c(col))

	func line(a: Vector2, b: Vector2, col: Color, w: float) -> void:
		ci.draw_line(p(a), p(b), c(col), maxf(1.0, w * u))

	func polyline(pts: PackedVector2Array, col: Color, w: float) -> void:
		var out := PackedVector2Array()
		for v in pts:
			out.append(p(v))
		ci.draw_polyline(out, c(col), maxf(1.0, w * u))

	## A soft contact shadow on the floor.
	func shadow(half_w: float) -> void:
		if MischiefArt.guide:
			return
		blob(Vector2(0, 0), Vector2(half_w, half_w * 0.22), Color(0, 0, 0, 0.22))

	## The family trait: glowing mint eyes on a Mischief; happy dark eyes with a
	## gold glint and a smile on a Hob. closed = sleepy arcs.
	func eyes(at: Vector2, gap: float, r: float, hob: bool, t: float, closed: bool = false) -> void:
		var blink := fmod(t + at.x * 3.0, 3.7) < 0.12
		for s in [-1.0, 1.0]:
			var e := at + Vector2(s * gap * 0.5, 0)
			if closed or (blink and not hob):
				line(e + Vector2(-r, 0), e + Vector2(r, 0), MINT.darkened(0.3) if not hob else MischiefArt.EYE_DARK, r * 0.6)
			elif hob:
				blob(e, Vector2(r, r * 1.1), MischiefArt.EYE_DARK)
				blob(e + Vector2(-r * 0.35, -r * 0.4), Vector2(r * 0.35, r * 0.35), MischiefArt.GOLD)
			else:
				blob(e, Vector2(r * 1.6, r * 1.6), Color(MischiefArt.MINT, 0.2))
				blob(e, Vector2(r, r), MischiefArt.MINT)
		if hob:   # a small smile
			var m := PackedVector2Array()
			for i in 7:
				var a := PI * (0.15 + 0.7 * i / 6.0)
				m.append(at + Vector2(cos(a) * gap * 0.35, r * 1.4 + sin(a) * gap * 0.25))
			polyline(m, MischiefArt.EYE_DARK, r * 0.5)

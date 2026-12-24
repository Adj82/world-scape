class_name CharacterArt
extends Control
## Placeholder character portraits for the whole cast, drawn in code from the
## character bible (docs/CHARACTERS.md): Wisp and the seven ghosts, each with
## their own silhouette, glow colour, keepsake and expression sheet.
##
##   var p := CharacterArt.new()
##   p.character_id = CharacterArt.id_for_speaker("The Cook")   # "cook"
##   p.expression = "happy"        # neutral/happy/sad/surprised/thinking + signature
##   p.freed = false               # haunted: cold, sleepy, flickering
##
## Real art drops in automatically: if res://assets/art/characters/<id>_<expression>.png
## exists it is drawn instead (falling back to <id>_neutral.png), and the game
## still adds the halo, haunted desaturation, flicker and sparkles on top.
## Drawing happens in a 200x200 design box scaled to fit the control.
## No autoloads are referenced, so this works in tests, tools and any scene.

const IDS := ["wisp", "doorkeeper", "cook", "scholar", "musician", "child", "gardener", "lady"]
const BASE_EXPRESSIONS := ["neutral", "happy", "sad", "surprised", "thinking"]
## Each character's signature expression (bible §6–13). "signature" also maps here.
const SIGNATURE := {
	"wisp": "purrfect", "doorkeeper": "hmph", "cook": "offering", "scholar": "eureka",
	"musician": "lost_in_music", "child": "peekaboo", "gardener": "grumble", "lady": "wistful",
}
## Dialogue speaker label (lower-cased) -> character id.
const SPEAKER_IDS := {
	"wisp": "wisp",
	"the doorkeeper": "doorkeeper", "doorkeeper": "doorkeeper",
	"the cook": "cook", "cook": "cook",
	"the scholar": "scholar", "scholar": "scholar",
	"the musician": "musician", "musician": "musician",
	"the child": "child", "child": "child", "pip": "child",
	"the gardener": "gardener", "gardener": "gardener",
	"the lady of the house": "lady", "lady of the house": "lady", "the lady": "lady", "lady": "lady",
}
## Freed glow colour per character (bible §1) and the matching soft outline.
const GLOW := {
	"wisp": Color("a8f0e0"), "doorkeeper": Color("c5ccd6"), "cook": Color("ffc49e"),
	"scholar": Color("c9b6ff"), "musician": Color("9fb8ff"), "child": Color("ffb3d4"),
	"gardener": Color("c6e59e"), "lady": Color("ece7f0"),
}
const OUTLINE := {
	"wisp": Color("4fb8a6"), "doorkeeper": Color("6d7888"), "cook": Color("d9865a"),
	"scholar": Color("8a72d9"), "musician": Color("5f79d6"), "child": Color("e0709f"),
	"gardener": Color("7fa457"), "lady": Color("a49db0"),
}
## Height in the line-up, Wisp = 1.0 (bible §4). Use it to scale full-body sprites.
const HEIGHT := {
	"wisp": 1.0, "doorkeeper": 2.8, "cook": 1.9, "scholar": 2.3,
	"musician": 2.6, "child": 1.4, "gardener": 1.7, "lady": 2.5,
}
const ART_DIR := "res://assets/art/characters/"
const DESIGN := 200.0

const PLUM := Color("1b1424")
const BLUSH := Color("ff9fb0")
const GOLD := Color("f4c77b")
const CREAM := Color("f6eedc")
const BRICK := Color("c8553d")
const LEAF := Color("6b8f4e")
const PIP_PINK := Color("f08ab4")
const COLD := Color("5e6b73")
const TARNISH := Color("9ea3ae")
const LADY_GOLD := Color("f4c77b")
const LADY_GOLD_LINE := Color("c9953f")

const _HAUNT_SHADER := """
shader_type canvas_item;
uniform float haunt = 0.0;
void fragment() {
	vec4 c = COLOR;
	float l = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 grey = mix(vec3(l), vec3(0.369, 0.42, 0.451), 0.30) * vec3(0.93, 0.98, 1.06);
	c.rgb = mix(c.rgb, grey, 0.55 * haunt);
	COLOR = c;
}
"""

## Which character to draw (see IDS). Unknown ids draw Wisp.
@export var character_id: String = "wisp":
	set(v):
		character_id = v
		_refresh()
## neutral, happy, sad, surprised, thinking, or the character's signature
## (or the word "signature"). Unknown expressions fall back to neutral.
@export var expression: String = "neutral":
	set(v):
		expression = v
		_refresh()
## false = haunted (room not yet restored): cold, sleepy, frayed tail, flicker.
## Wisp is never haunted and ignores this.
@export var freed: bool = true:
	set(v):
		freed = v
		_refresh()
## Finale state: the Lady glows lamp gold and Wisp's bell turns gold.
@export var finale: bool = false:
	set(v):
		finale = v
		_refresh()
## Idle bob, flicker and twinkle. Turn off for static thumbnails.
@export var animate: bool = true:
	set(v):
		animate = v
		set_process(v)
## Halo, sparkles and motes. Turn off for silhouettes or busy backgrounds.
@export var show_effects: bool = true:
	set(v):
		show_effects = v
		queue_redraw()
		if _fx != null:
			_fx.queue_redraw()

static var _shader: Shader
static var _tex_cache := {}
static var _halo_tex: GradientTexture2D

var _group: CanvasGroup
var _body: Painter
var _fx: FxLayer
var _tex: Texture2D
var _t := 0.0
var _phase := 0.0

# Per-draw state (set at the start of _paint).
var _ci: CanvasItem
var _id := "wisp"
var _e := "neutral"
var _haunted := false
var _g := Color.WHITE      # body glow
var _ln := Color.GRAY      # outline
var _dp := Color.GRAY      # deeper tint (ghost-matter clothes, hair)
var _lt := Color.WHITE     # lighter tint (aprons, ruffles)
var _sil := PackedVector2Array()


# ======================================================================
# Static helpers (usable anywhere, no instance needed)
# ======================================================================

## "The Cook" -> "cook", "The Lady of the House" -> "lady", "Pip" -> "child".
## Returns "" for speakers without a portrait (e.g. "A letter").
static func id_for_speaker(speaker: String) -> String:
	var k := speaker.strip_edges().to_lower()
	if SPEAKER_IDS.has(k):
		var id: String = SPEAKER_IDS[k]
		return id
	if k in IDS:
		return k
	return ""


## The character's glow colour: speaker labels, halos, album cards.
static func glow_color(id: String, is_finale: bool = false) -> Color:
	if id == "lady" and is_finale:
		return LADY_GOLD
	var c: Color = GLOW.get(id, GLOW["wisp"])
	return c


## The five shared expressions plus this character's signature.
static func expressions_for(id: String) -> PackedStringArray:
	var out := PackedStringArray(BASE_EXPRESSIONS)
	out.append(SIGNATURE.get(id, "neutral"))
	return out


static func texture_path(id: String, expr: String) -> String:
	return ART_DIR + "%s_%s.png" % [id, expr]


## Resolves "signature" and unknown names to a valid expression for `id`.
static func resolve_expression(id: String, expr: String) -> String:
	var sig: String = SIGNATURE.get(id, "")
	if expr == "signature":
		return sig if sig != "" else "neutral"
	if expr in BASE_EXPRESSIONS or expr == sig:
		return expr
	return "neutral"


# ======================================================================
# Node setup
# ======================================================================

func _init() -> void:
	custom_minimum_size = Vector2(200, 200)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_phase = randf() * TAU
	_group = CanvasGroup.new()
	_group.fit_margin = 4.0
	_group.clear_margin = 4.0
	add_child(_group, false, Node.INTERNAL_MODE_FRONT)
	_body = Painter.new()
	_body.paint = _paint
	if _shader == null:
		_shader = Shader.new()
		_shader.code = _HAUNT_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = _shader
	_body.material = mat
	_group.add_child(_body)
	_fx = FxLayer.new()
	_fx.owner_art = self
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx, false, Node.INTERNAL_MODE_BACK)
	resized.connect(_on_resized)


func _ready() -> void:
	set_process(animate)
	_refresh()
	_on_resized()


func _on_resized() -> void:
	if _fx != null:
		_fx.position = Vector2.ZERO
		_fx.size = size
	_place_body()
	_body.queue_redraw()


func _refresh() -> void:
	if _body == null:
		return
	_id = character_id if character_id in IDS else "wisp"
	_e = resolve_expression(_id, expression)
	_haunted = not freed and _id != "wisp"
	_tex = _find_texture(_id, _e)
	var mat := _body.material as ShaderMaterial
	mat.set_shader_parameter("haunt", 1.0 if _haunted else 0.0)
	_group.self_modulate.a = 1.0
	_place_body()
	_body.queue_redraw()
	_fx.queue_redraw()
	queue_redraw()


static func _find_texture(id: String, expr: String) -> Texture2D:
	for e in [expr, "neutral"]:
		var p := texture_path(id, e)
		if _tex_cache.has(p):
			var cached: Texture2D = _tex_cache[p]
			if cached != null:
				return cached
			continue
		var t: Texture2D = null
		if ResourceLoader.exists(p):
			t = load(p) as Texture2D
		_tex_cache[p] = t
		if t != null:
			return t
	return null


func _scale() -> float:
	return minf(size.x, size.y) / DESIGN if size.x > 0.0 and size.y > 0.0 else 1.0


func _origin() -> Vector2:
	return (size - Vector2(DESIGN, DESIGN) * _scale()) * 0.5


func _bob() -> float:
	if not animate:
		return 0.0
	if _haunted:
		return sin(_t * 1.6 + _phase) * 1.6 + 2.0
	return sin(_t * 2.4 + _phase) * 3.2 - 1.0


func _place_body() -> void:
	if _body == null:
		return
	var s := _scale()
	_body.position = _origin() + Vector2(0, _bob() * s)
	_body.scale = Vector2(s, s)


func _process(delta: float) -> void:
	_t += delta
	_place_body()
	if _haunted:
		# Irregular 1–2 Hz flicker between ~0.62 and ~0.86 (bible §3.5 asks 0.55–0.75
		# in rooms; portraits sit on dark panels, so a little brighter reads better).
		var n := sin(_t * 7.1 + _phase) * 0.5 + sin(_t * 11.3 + _phase * 2.0) * 0.3 + sin(_t * 2.3) * 0.6
		_group.self_modulate.a = 0.74 + 0.12 * clampf(n / 1.4, -1.0, 1.0)
	else:
		_group.self_modulate.a = 1.0
	queue_redraw()
	_fx.queue_redraw()


# ======================================================================
# Halo (behind) and effects (in front)
# ======================================================================

func _draw() -> void:
	if not show_effects:
		return
	var s := _scale()
	draw_set_transform(_origin() + Vector2(0, _bob() * s), 0.0, Vector2(s, s))
	var c := Vector2(100, 104)
	var col := glow_color(_id, finale)
	var a := 0.42 + 0.06 * sin(_t * 1.7 + _phase)
	if _haunted:
		col = col.lerp(COLD, 0.55)
		a = 0.22 + 0.08 * sin(_t * 5.0 + _phase)
	elif finale and _id == "lady":
		a = 0.62
	var tex := _halo_texture()
	draw_texture_rect(tex, Rect2(c - Vector2(100, 100), Vector2(200, 200)), false, Color(col, a))
	if not _haunted:
		draw_texture_rect(tex, Rect2(c + Vector2(-62, -70), Vector2(110, 110)), false, Color(GOLD, 0.14))


static func _halo_texture() -> Texture2D:
	if _halo_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.55))
		g.add_point(0.7, Color(1, 1, 1, 0.14))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 128
		t.height = 128
		_halo_tex = t
	return _halo_tex


func _draw_fx(ci: CanvasItem) -> void:
	if not show_effects:
		return
	var s := _scale()
	ci.draw_set_transform(_origin(), 0.0, Vector2(s, s))
	if _haunted:
		for i in 7:
			var fall := fmod(_t * (5.0 + i) + i * 31.0, 70.0)
			var p := Vector2(40 + fmod(i * 37.0, 130.0) + sin(_t + i) * 3.0, 120 + fall)
			var al := 0.45 * (1.0 - fall / 70.0)
			ci.draw_circle(p, 1.6 + (i % 3) * 0.6, Color(Color("b8c2cc"), al))
		return
	var spots := [Vector2(26, 44), Vector2(176, 34), Vector2(184, 128), Vector2(18, 142), Vector2(150, 12), Vector2(44, 190)]
	var gc := glow_color(_id, finale)
	for i in spots.size():
		var tw := 0.5 + 0.5 * sin(_t * 2.6 + i * 1.9 + _phase)
		var col := GOLD if i % 2 == 0 else gc.lightened(0.3)
		_sparkle_on(ci, spots[i], (3.0 + (i % 3) * 1.6) * (0.4 + 0.6 * tw), Color(col, 0.35 + 0.6 * tw))


static func _sparkle_on(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 8:
		var a := PI * 0.25 * k - PI * 0.5
		var rr := r if k % 2 == 0 else r * 0.32
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	ci.draw_colored_polygon(pts, col)


# ======================================================================
# Painting
# ======================================================================

func _paint(ci: CanvasItem) -> void:
	_ci = ci
	if _tex != null:
		var ts := _tex.get_size()
		var k := DESIGN / maxf(ts.x, ts.y)
		var d := ts * k
		ci.draw_texture_rect(_tex, Rect2((Vector2(DESIGN, DESIGN) - d) * 0.5, d), false)
		return
	_g = glow_color(_id, finale)
	_ln = OUTLINE.get(_id, OUTLINE["wisp"])
	if _id == "lady" and finale:
		_ln = LADY_GOLD_LINE
		_g = Color("fbe3b0")
	_dp = _g.lerp(_ln, 0.42)
	_lt = _g.lerp(Color.WHITE, 0.55)
	ci.draw_set_transform_matrix(_pose())
	match _id:
		"doorkeeper": _draw_doorkeeper()
		"cook": _draw_cook()
		"scholar": _draw_scholar()
		"musician": _draw_musician()
		"child": _draw_child()
		"gardener": _draw_gardener()
		"lady": _draw_lady()
		_: _draw_wisp()
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## Whole-body pose: tilt, hop and squash per expression (pivot near the waist).
func _pose() -> Transform2D:
	var rot := 0.0
	var off := Vector2.ZERO
	var sc := 1.0
	if _haunted:
		rot = 0.05
		off = Vector2(0, 4)
	match _id + ":" + _e:
		"wisp:surprised": sc = 1.08
		"wisp:thinking": rot = -0.12
		"doorkeeper:happy": rot = -0.07
		"doorkeeper:hmph": rot = 0.05
		"cook:offering": sc = 1.04; rot = -0.05
		"cook:happy": off.y -= 3
		"scholar:eureka": off.y -= 2
		"musician:neutral": rot = -0.04
		"musician:lost_in_music": rot = 0.09
		"musician:sad": rot = 0.05
		"child:happy": rot = PI * 0.94; off.y = -8
		"child:sad": sc = 0.88; off.y += 12
		"child:surprised": off.y -= 10; rot = -0.06
		"lady:neutral": rot = 0.035
		"lady:sad": rot = -0.04
		"lady:wistful": rot = -0.03
	var pivot := Vector2(100, 112)
	var t := Transform2D(rot, Vector2(sc, sc), 0.0, Vector2.ZERO)
	t.origin = pivot + off - t.basis_xform(pivot)
	return t


# ---------- shared body + face ----------

## Fills the silhouette with the glow, shades it (light from the upper left),
## outlines it, and remembers it so costume pieces can be clipped to it.
func _ghost(sil: PackedVector2Array) -> void:
	_sil = sil
	_fill(sil, _g)
	var r := _bounds(sil)
	# Shadow crescent on the lower right.
	for p in Geometry2D.clip_polygons(sil, _shift(sil, Vector2(-6, -8))):
		_fill(p, Color(_dp, 0.32))
	# Soft inner light at the upper left.
	var hl := _ellipse(r.position + r.size * Vector2(0.36, 0.3), r.size.x * 0.34, r.size.y * 0.26, -0.5)
	for p in Geometry2D.intersect_polygons(sil, hl):
		_fill(p, Color(_lt, 0.45))
	# Rim light: warm when freed.
	var rim := _lt.lerp(GOLD, 0.25) if not _haunted else _lt
	for p in Geometry2D.clip_polygons(sil, _shift(sil, Vector2(3.5, 4.5))):
		_fill(p, Color(rim, 0.65))
	_outline(sil, _ln, 2.4)


## Costume piece made of ghost: clipped to the body, no outline of its own
## except where `edge` > 0.
func _wear(region: PackedVector2Array, col: Color, edge: float = 0.0) -> void:
	for p in Geometry2D.intersect_polygons(_sil, region):
		_fill(p, col)
		if edge > 0.0:
			_outline(p, _ln, edge)


## Default face settings for the current expression and state.
func _face_spec() -> Dictionary:
	var f := {
		"eyes": "open", "look": Vector2.ZERO, "lid": 0.0, "lid_tilt": 0.0, "shine": false,
		"mouth": "smile", "mw": 6.0, "mo": Vector2(0, 17), "brow": "soft", "tilt": 0.0,
		"lift": 0.0, "asym": 0.0, "blush": 0.0 if _haunted else 0.45, "lashes": false, "hl": 1.0,
	}
	match _e:
		"happy":
			f.eyes = "happy"
			f.mouth = "open"
			f.mw = 7.5
			f.lift = -2.0
		"sad":
			f.look = Vector2(0, 2.5)
			f.mouth = "wobble"
			f.tilt = 1.0
			f.shine = true
		"surprised":
			f.eyes = "wide"
			f.mouth = "o"
			f.lift = -5.0
		"thinking":
			f.look = Vector2(-2.5, -2.5)
			f.mouth = "side"
			f.asym = -4.0
	if _haunted:
		f.lid = 0.38 if f.eyes == "open" else 0.0
		f.lid_tilt = 0.35
		f.hl = 0.7
		if _e == "neutral":
			f.mouth = "flat"
			f.tilt = 0.6
	return f


## c = midpoint between the eyes, sp = half the eye spacing, ew/eh = eye radii.
func _face(c: Vector2, sp: float, ew: float, eh: float, f: Dictionary) -> void:
	var look: Vector2 = f.look
	for side: int in [-1, 1]:
		var p: Vector2 = c + Vector2(side * sp, 0) + look
		_eye(p, ew, eh, f, side)
		_brow(c + Vector2(side * sp, 0), ew, eh, f, side)
		var blush: float = f.blush
		if blush > 0.0:
			_fill(_ellipse(c + Vector2(side * (sp + ew * 0.6), eh + 4.5), ew * 0.95, ew * 0.5), Color(BLUSH, blush))
	var mo: Vector2 = f.mo
	var mw: float = f.mw
	_mouth(c + mo, mw, f.mouth)


func _eye(p: Vector2, ew: float, eh: float, f: Dictionary, side: int) -> void:
	var mode: String = f.eyes
	var lw := maxf(2.2, ew * 0.36)
	match mode:
		"happy":   # closed, upside-down U
			_arc(p + Vector2(0, eh * 0.45), ew * 1.05, PI + 0.3, TAU - 0.3, PLUM, lw)
			return
		"content":   # squeezed shut, flatter
			_arc(p + Vector2(0, eh * 1.1), ew * 1.5, PI + 0.75, TAU - 0.75, PLUM, lw)
			return
		"closed":   # closed, U (calm, proud, listening)
			_arc(p + Vector2(0, -eh * 0.25), ew * 1.0, 0.35, PI - 0.35, PLUM, lw)
			return
		"none":
			return
	var w := ew * (1.15 if mode == "wide" else 1.0)
	var h := eh * (1.15 if mode == "wide" else 1.0)
	var eye := _ellipse(p, w, h, 0.0, 28)
	var lid: float = f.lid
	var hl: float = f.hl
	var hl_p := p + Vector2(-w * 0.32, -h * 0.36)
	if lid > 0.0:
		var tilt: float = f.lid_tilt
		var y_in := p.y - h + 2.0 * h * lid * (1.0 - tilt * 0.4)
		var y_out := p.y - h + 2.0 * h * lid * (1.0 + tilt * 0.4)
		var xi := p.x - side * (w + 2)
		var xo := p.x + side * (w + 2)
		var cut := PackedVector2Array([Vector2(xi, p.y - h - 3), Vector2(xo, p.y - h - 3), Vector2(xo, y_out), Vector2(xi, y_in)])
		for piece in Geometry2D.clip_polygons(eye, cut):
			_fill(piece, PLUM)
		_seg(Vector2(p.x - side * w * 1.05, y_in), Vector2(p.x + side * w * 1.15, y_out), _ln.darkened(0.15), 2.0)
		hl_p.y = maxf(hl_p.y, (y_in + y_out) * 0.5 + w * 0.42)
	else:
		_fill(eye, PLUM)
	_circle(hl_p, w * 0.36 * hl, Color.WHITE if not _haunted else Color("c9d0d8"))
	if f.shine:
		_circle(p + Vector2(w * 0.3, h * 0.35), w * 0.22, Color(1, 1, 1, 0.9))
		_arc(p, w * 0.78, 0.4, 1.4, Color(1, 1, 1, 0.5), 1.2)
	elif not _haunted:
		_circle(p + Vector2(w * 0.36, h * 0.42), w * 0.17, _g.lightened(0.2))
	if f.lashes:
		for i in 3:
			var a := -PI * 0.5 + side * (0.55 + i * 0.32)
			var base := p + Vector2(cos(a) * w, sin(a) * h)
			_seg(base, base + Vector2(cos(a), sin(a)) * 3.6, PLUM, 1.5)


func _brow(p: Vector2, ew: float, eh: float, f: Dictionary, side: int) -> void:
	var kind: String = f.brow
	var tilt: float = f.tilt
	var lift: float = f.lift
	var asym: float = f.asym
	var y := p.y - eh - 6.0 + lift + (asym if side == 1 else 0.0)
	var inner := Vector2(p.x - side * ew * 0.8, y - tilt * 3.2)
	var outer := Vector2(p.x + side * ew * 0.9, y + tilt * 2.2)
	match kind:
		"soft":
			_seg(inner, outer, _ln.darkened(0.1), 2.4)
		"long":
			_pline(PackedVector2Array([inner, (inner + outer) * 0.5 + Vector2(0, -1.6), outer + Vector2(side * 2.0, 1.0)]), _ln.darkened(0.1), 2.0)
		"bushy":
			var fill := Color("f6f7fa")
			var br: float = f.get("br", 1.0)
			var pts: Array = []
			for i in 4:
				pts.append(inner.lerp(outer, i / 3.0) + Vector2(0, -sin(i / 3.0 * PI) * 1.5 - (1.0 - br) * 4.0))
			_cloud(pts, [5.0 * br, 6.0 * br, 6.0 * br, 5.0 * br], fill, _ln.lerp(_g, 0.35))
		"none":
			pass


func _mouth(m: Vector2, w: float, kind: String) -> void:
	var lw := 2.4
	match kind:
		"smile":
			_arc(m + Vector2(0, -w * 0.75), w, 0.6, PI - 0.6, PLUM, lw)
		"half":
			_arc(m + Vector2(0, -w * 0.9), w * 0.8, 0.75, PI - 0.75, PLUM, lw)
		"flat":
			_seg(m + Vector2(-w * 0.55, 0), m + Vector2(w * 0.55, 0), PLUM, lw)
		"open", "grin_gap":
			var d := PackedVector2Array()
			d.append(m + Vector2(-w, -1))
			d.append(m + Vector2(w, -1))
			for i in range(1, 12):
				var a2 := PI * i / 12.0
				d.append(m + Vector2(cos(a2) * w, -1 + sin(a2) * w * 0.95))
			_fill(d, PLUM)
			_fill(_ellipse(m + Vector2(0, w * 0.55), w * 0.45, w * 0.22), Color(BLUSH, 0.55))
			if kind == "grin_gap":
				# The gap: a little notch in the top lip (never drawn teeth).
				_fill(PackedVector2Array([m + Vector2(-w * 0.32, -0.5), m + Vector2(-w * 0.12, -3.2), m + Vector2(w * 0.08, -0.5)]), PLUM)
		"o":
			_fill(_ellipse(m + Vector2(0, 1), w * 0.42, w * 0.55), PLUM)
		"wobble":
			var pts := PackedVector2Array()
			for i in 9:
				var x := -w * 0.6 + w * 1.2 * i / 8.0
				pts.append(m + Vector2(x, 1.0 + sin(i * PI / 2.0) * 1.1 - absf(x) * 0.12))
			_pline(pts, PLUM, 2.0)
		"frown":
			_arc(m + Vector2(0, w * 0.6), w * 0.75, PI + 0.7, TAU - 0.7, PLUM, lw)
		"side":
			_arc(m + Vector2(w * 0.5, -w * 0.5), w * 0.6, 0.5, PI - 0.9, PLUM, lw)
		"smirk":
			_pline(PackedVector2Array([m + Vector2(-w * 0.6, 0.5), m + Vector2(0, 1.2), m + Vector2(w * 0.55, -0.6), m + Vector2(w * 0.75, -2.0)]), PLUM, lw)
		"w":   # Wisp's cat mouth
			_arc(m + Vector2(-2.6, -0.6), 2.8, 0.2, PI - 0.1, PLUM, 2.0)
			_arc(m + Vector2(2.6, -0.6), 2.8, 0.1, PI - 0.2, PLUM, 2.0)
		"w_open":
			_arc(m + Vector2(-2.6, -0.6), 2.8, 0.2, PI - 0.1, PLUM, 2.0)
			_arc(m + Vector2(2.6, -0.6), 2.8, 0.1, PI - 0.2, PLUM, 2.0)
			var d2 := PackedVector2Array()
			for i in 11:
				var a3 := PI * i / 10.0
				d2.append(m + Vector2(cos(a3) * 4.0, 2.2 + sin(a3) * 4.4))
			_fill(d2, PLUM)
		"none":
			pass


## A mitten (short rounded arm end) on top of the body.
func _mitten(p: Vector2, ang: float, rx: float = 8.0, ry: float = 6.5) -> void:
	_shape(_ellipse(p, rx, ry, ang, 20), _g, _ln, 2.0)
	_fill(_ellipse(p + Vector2(-1.5, -1.8), rx * 0.5, ry * 0.4, ang), Color(_lt, 0.6))


## Folded arms across the chest: one forearm over the other, hand tucked in.
func _folded_arms(c: Vector2, hw: float) -> void:
	var lower := _round(PackedVector2Array([c + Vector2(-hw, -6), c + Vector2(hw, -9), c + Vector2(hw, 7), c + Vector2(-hw, 9)]), 7.0)
	_shape(lower, _g, _ln, 2.0)
	var upper := _round(PackedVector2Array([c + Vector2(hw + 1, -12), c + Vector2(-hw * 0.35, -9), c + Vector2(-hw * 0.35, 6), c + Vector2(hw + 1, 4)]), 7.5)
	_shape(upper, _g, _ln, 2.0)
	_fill(_ellipse(c + Vector2(hw * 0.25, -6), hw * 0.45, 2.6), Color(_lt, 0.6))
	_mitten(c + Vector2(-hw * 0.38, -1), 1.35, 7.5, 6.0)
	_arc(c + Vector2(hw * 0.92, -2), 6.0, -1.2, 1.2, Color(_ln, 0.7), 1.6)


## Two mittens clasped together in front (one soft shape, fingers implied).
func _clasped(c: Vector2) -> void:
	var hands := _union([_ellipse(c + Vector2(-5, 0), 9, 7, 0.3), _ellipse(c + Vector2(5, 0), 9, 7, -0.3)])
	_shape(hands, _g, _ln, 2.0)
	_arc(c + Vector2(0, -1), 5.0, PI * 0.15, PI * 0.85, Color(_ln, 0.75), 1.5)
	_fill(_ellipse(c + Vector2(-5, -3), 4, 2), Color(_lt, 0.6))


## High ruffled collar under the chin: one soft scalloped band.
func _ruff(c: Vector2, hw: float, col: Color) -> void:
	var circles: Array = [_rrect(Rect2(c + Vector2(-hw, -3), Vector2(hw * 2, 7)), 3.0)]
	var n := int(hw / 4.0)
	for i in n + 1:
		circles.append(_ellipse(c + Vector2(-hw + i * hw * 2.0 / n, 3.5), 3.4, 3.0, 0.0, 12))
	var band := _union(circles)
	_shape(band, col, _ln, 1.4)


## Arm that reaches outside the body: returns a polygon to merge into the silhouette.
func _arm_poly(from: Vector2, to: Vector2, w: float = 13.0, bend: float = 0.0) -> PackedVector2Array:
	var mid := (from + to) * 0.5 + (to - from).orthogonal().normalized() * bend
	var line := _smooth([from, mid, to], false, 6)
	return _union([_stroke(line, w, w * 0.85, true), _ellipse(to, w * 0.62, w * 0.55, (to - from).angle())])


## The house curl: one soft tail curling right; frays into strands when haunted.
func _tail(root: Vector2, k: float = 1.0, w0: float = 26.0, flip: bool = false) -> PackedVector2Array:
	var fx := -1.0 if flip else 1.0
	if _haunted:
		# One limp tail drooping down-right, its tip fraying into smoky wisps.
		var defs := [
			[[Vector2(0, 0), Vector2(8, 14), Vector2(20, 26), Vector2(32, 34), Vector2(38, 40)], w0, 7.0],
			[[Vector2(24, 29), Vector2(30, 40), Vector2(31, 50)], 8.0, 1.5],
			[[Vector2(30, 34), Vector2(42, 38), Vector2(50, 36)], 6.0, 1.5],
			[[Vector2(18, 24), Vector2(18, 38), Vector2(14, 46)], 7.0, 1.5],
		]
		var strands: Array = []
		for d in defs:
			var pts: Array = []
			for o in d[0]:
				var ov: Vector2 = o
				pts.append(root + Vector2(ov.x * fx, ov.y) * k)
			var wa: float = d[1]
			var wb: float = d[2]
			strands.append(_stroke(_smooth(pts, false, 6), wa * k, wb * k, true))
		return _union(strands)
	var c := [Vector2(0, 0), Vector2(6, 15), Vector2(20, 26), Vector2(37, 26), Vector2(45, 15), Vector2(40, 5), Vector2(31, 8)]
	var pts2: Array = []
	for o in c:
		var ov2: Vector2 = o
		pts2.append(root + Vector2(ov2.x * fx, ov2.y) * k)
	return _stroke(_smooth(pts2, false, 7), w0 * k, 4.0 * k, true)


func _note(p: Vector2, s: float, col: Color) -> void:
	_fill(_ellipse(p, 3.6 * s, 2.7 * s, -0.4), col)
	_seg(p + Vector2(3.0, -1.0) * s, p + Vector2(3.0, -13.0) * s, col, 1.6 * s)
	_pline(PackedVector2Array([p + Vector2(3.0, -13.0) * s, p + Vector2(7.5, -9.5) * s, p + Vector2(7.0, -6.0) * s]), col, 1.6 * s)


func _sparkle(c: Vector2, r: float, col: Color) -> void:
	_sparkle_on(_ci, c, r, col)


# ======================================================================
# Wisp — cat-loaf, mint, smoke-curl tail, pink ribbon + silver bell
# ======================================================================

func _draw_wisp() -> void:
	var e := _e
	var loaf := _smooth([Vector2(48, 106), Vector2(54, 70), Vector2(96, 54), Vector2(138, 66), Vector2(148, 104),
			Vector2(140, 140), Vector2(98, 152), Vector2(56, 142)])
	# Ears
	var le := [Vector2(54, 80), Vector2(58, 26), Vector2(92, 60)]
	var re := [Vector2(102, 58), Vector2(138, 26), Vector2(144, 82)]
	match e:
		"sad":
			le = [Vector2(58, 92), Vector2(16, 78), Vector2(64, 64)]
			re = [Vector2(132, 64), Vector2(180, 76), Vector2(140, 94)]
		"surprised":
			le = [Vector2(58, 76), Vector2(62, 16), Vector2(90, 58)]
			re = [Vector2(104, 58), Vector2(134, 16), Vector2(142, 78)]
		"thinking":
			re = [Vector2(104, 60), Vector2(146, 34), Vector2(144, 84)]
	var lear := _round(PackedVector2Array(le), 5.0)
	var rear := _round(PackedVector2Array(re), 5.0)
	# Ear notch (her left ear = viewer's right).
	var tip: Vector2 = re[1]
	var outer: Vector2 = re[2]
	var nb := tip.lerp(outer, 0.42)
	var notch := PackedVector2Array([nb + Vector2(6, -6), nb + Vector2(-5, 0), nb + Vector2(6, 6)])
	var cut := Geometry2D.clip_polygons(rear, notch)
	if cut.size() > 0:
		rear = _largest(cut)
	# Smoke tail
	var tl: Array
	match e:
		"sad": tl = [Vector2(132, 136), Vector2(152, 146), Vector2(162, 166), Vector2(164, 186)]
		"thinking": tl = [Vector2(132, 134), Vector2(160, 128), Vector2(172, 104), Vector2(164, 82), Vector2(148, 82), Vector2(144, 96)]
		"happy": tl = [Vector2(132, 134), Vector2(160, 136), Vector2(178, 116), Vector2(186, 92), Vector2(176, 78), Vector2(166, 86)]
		_: tl = [Vector2(132, 134), Vector2(158, 140), Vector2(176, 124), Vector2(178, 100), Vector2(166, 90), Vector2(156, 98)]
	var tail_line := _smooth(tl, false, 7)
	var tail := _stroke(tail_line, 20.0, 7.0, true)
	if e == "surprised":
		tail = _bristle(_stroke(tail_line, 24.0, 10.0, true), 3.0)
	var sil := _union([loaf, lear, rear, tail])
	_ghost(sil)
	var puff: Vector2 = tail_line[tail_line.size() - 1]
	_shape(_ellipse(puff, 8.5, 7.5), _g, _ln, 2.0)
	_fill(_ellipse(puff + Vector2(-2, -2), 4, 3), Color(_lt, 0.7))
	# Inner ears (lilac) and flame-light tips
	var tip_col := GOLD.lerp(Color("ddfbf4"), 0.35) if finale else Color("ddfbf4")
	var ear_polys := [lear, rear]
	for ei in 2:
		var ear: Array = [le, re][ei]
		var a: Vector2 = ear[0]
		var b: Vector2 = ear[1]
		var c2: Vector2 = ear[2]
		var cen := (a + b + c2) / 3.0
		var inner := PackedVector2Array([a.lerp(cen, 0.45), b.lerp(cen, 0.42), c2.lerp(cen, 0.45)])
		_fill(_round(inner, 2.0), Color("c9b6ff", 0.75))
		# Candle-flame tip: the top of the ear glows lighter (clipped to the ear).
		var ep: PackedVector2Array = ear_polys[ei]
		for p in Geometry2D.intersect_polygons(ep, _ellipse(b, 9.0, 11.0)):
			_fill(p, Color(tip_col, 0.85))
	# Chest star patch
	_star(Vector2(98, 136), 7.5, Color(Color("ddfbf4"), 0.75))
	# Paws
	match e:
		"happy":
			_mitten(Vector2(64, 112), -0.5, 8.5, 6.5)
			_mitten(Vector2(130, 110), 0.5, 8.5, 6.5)
		"thinking":
			_mitten(Vector2(80, 148), 0.1, 9, 6.5)
			_mitten(Vector2(110, 112), -0.6, 8, 6.5)
		"purrfect":
			pass
		_:
			_mitten(Vector2(80, 148), 0.1, 9, 6.5)
			_mitten(Vector2(112, 148), -0.1, 9, 6.5)
	# Face
	var f := _face_spec()
	f.brow = "none"
	f.mouth = "w"
	f.mo = Vector2(0, 17)
	match e:
		"happy": f.mouth = "w_open"
		"surprised": f.mouth = "w_open"
		"sad": f.mouth = "w"
		"thinking": f.look = Vector2(3, -3)
		"purrfect":
			f.eyes = "content"
	var fc := Vector2(95, 88)
	_face(fc, 17.0, 7.5, 10.0, f)
	# Nose
	var n := fc + Vector2(0, 9)
	_fill(PackedVector2Array([n + Vector2(-3.2, -1.6), n + Vector2(3.2, -1.6), n + Vector2(0, 2.0)]), Color("c9b6ff"))
	# Whiskers: drifting wisps of light
	for side: int in [-1, 1]:
		for i in 3:
			var st := fc + Vector2(side * 24.0, 8.0 + i * 4.5)
			var pts := PackedVector2Array()
			for j in 6:
				var x := side * (j * 4.2)
				pts.append(st + Vector2(x, (i - 1) * j * 0.9 + sin(j * 1.3 + i) * 1.2))
			_pline(pts, Color(Color("ddfbf4"), 0.85), 1.4)
	# Ribbon + bell keepsake
	var neck := Vector2(97, 116)
	var rib := Color("e8a3bf")
	_shape(_round(PackedVector2Array([neck, neck + Vector2(-13, -7), neck + Vector2(-13, 7)]), 2.0), rib, rib.darkened(0.25), 1.6)
	_shape(_round(PackedVector2Array([neck, neck + Vector2(13, -7), neck + Vector2(13, 7)]), 2.0), rib, rib.darkened(0.25), 1.6)
	var bell_c := neck + Vector2(0, 8)
	var bell := GOLD if finale else Color("d8dce6")
	_shape(_ellipse(bell_c, 5.4, 5.6), bell, bell.darkened(0.4), 1.5)
	_seg(bell_c + Vector2(-2.6, 1.6), bell_c + Vector2(2.6, 1.6), bell.darkened(0.55), 1.4)
	_circle(bell_c + Vector2(-1.8, -2.0), 1.4, Color.WHITE)
	_shape(_ellipse(neck, 3.6, 3.6), rib.darkened(0.1), rib.darkened(0.3), 1.2)
	if finale:
		_arc(bell_c, 9.5, -0.9, 0.9, Color(GOLD, 0.8), 1.4)
		_arc(bell_c, 13.0, -0.7, 0.7, Color(GOLD, 0.5), 1.2)
	if e == "purrfect":
		var sq := PackedVector2Array()
		for i in 10:
			sq.append(Vector2(150 + i * 3.0, 64 + sin(i * 1.4) * 3.0))
		_pline(sq, Color(Color("ddfbf4"), 0.9), 1.8)
		_sparkle(Vector2(46, 58), 6.0, Color(GOLD, 0.95))
		_sparkle(Vector2(156, 50), 4.5, Color(Color("ddfbf4"), 0.95))
	if e == "thinking":
		_fill(_ellipse(Vector2(150, 54), 3, 3), Color(_lt, 0.8))
		_fill(_ellipse(Vector2(158, 44), 4.4, 4.4), Color(_lt, 0.8))


# ======================================================================
# The Doorkeeper — the arched door, pewter, porter's cap, walrus moustache
# ======================================================================

func _draw_doorkeeper() -> void:
	var e := _e
	var body := _smooth([Vector2(62, 84), Vector2(66, 50), Vector2(100, 36), Vector2(134, 50), Vector2(138, 84),
			Vector2(139, 130), Vector2(132, 160), Vector2(112, 172), Vector2(88, 172), Vector2(68, 160), Vector2(61, 130)])
	var parts: Array = [body, _tail(Vector2(114, 164), 0.95, 24.0)]
	if e == "thinking":
		parts.append(_arm_poly(Vector2(126, 128), Vector2(124, 112), 13, 0))
	var sil := _union(parts)
	_ghost(sil)
	# Frock coat: centre seam, wing collar, double row of buttons, watch chain
	_seg(Vector2(100, 122), Vector2(101, 170), Color(_dp, 0.9), 2.0)
	_wear(_round(PackedVector2Array([Vector2(62, 118), Vector2(99, 122), Vector2(90, 176), Vector2(60, 170)]), 2.0), Color(_dp, 0.22))
	_fill(_round(PackedVector2Array([Vector2(86, 112), Vector2(99, 118), Vector2(88, 124)]), 1.5), Color("f6f7fa"))
	_fill(_round(PackedVector2Array([Vector2(114, 112), Vector2(101, 118), Vector2(112, 124)]), 1.5), Color("f6f7fa"))
	for y in [134, 147, 160]:
		_shape(_ellipse(Vector2(110, y), 2.6, 2.6), _dp, _ln, 1.0)
		if y != 134:
			_shape(_ellipse(Vector2(90, y), 2.6, 2.6), _dp, _ln, 1.0)
	_arc(Vector2(122, 136), 13.0, 0.3, 1.9, Color(_dp, 0.95), 1.8)
	# Keepsake: brass button sewn on with crooked pink thread
	var btn := Vector2(90, 134)
	var brass := GOLD if not _haunted else TARNISH
	_shape(_ellipse(btn, 4.6, 4.6), brass, brass.darkened(0.4), 1.4)
	var thread := PIP_PINK if not _haunted else Color("b9a0aa")
	_seg(btn + Vector2(-2.4, -2.0), btn + Vector2(2.2, 2.6), thread, 1.4)
	_seg(btn + Vector2(2.6, -2.4), btn + Vector2(-2.0, 1.8), thread, 1.4)
	if not _haunted:
		_sparkle(btn + Vector2(-4, -5), 3.2, Color.WHITE)
	# Keys at the hip
	var kp := Vector2(64, 150 + (5 if _haunted else 0))
	_ring(kp, 7.0, _dp.darkened(0.1), 2.4)
	for i in 3:
		var a := 1.2 + i * 0.45
		var k0 := kp + Vector2(cos(a), sin(a)) * 7.0
		var k1 := k0 + Vector2(cos(a), sin(a)) * 11.0
		_seg(k0, k1, _dp.darkened(0.1), 2.4)
		_circle(k1, 2.4, _dp.darkened(0.1))
	# Arms
	match e:
		"hmph":
			_folded_arms(Vector2(100, 140), 34.0)
		"thinking":
			var w := Vector2(122, 108)
			_shape(_ellipse(w, 7.5, 7.5), _dp, _ln, 1.6)
			_fill(_ellipse(w, 5.4, 5.4), _lt)
			_seg(w, w + Vector2(0, -3.6), PLUM, 1.2)
			_seg(w, w + Vector2(2.6, 0.6), PLUM, 1.2)
			_mitten(Vector2(126, 114), 0.4)
	# Face
	var f := _face_spec()
	f.brow = "bushy"
	f.br = 0.72
	f.blush = 0.0 if _haunted else 0.3
	f.mouth = "none"
	var fc := Vector2(98, 80)
	var eh := 8.5
	if e == "thinking":
		f.asym = -6.0
	if e == "hmph":
		f.eyes = "closed"
		f.tilt = -0.6
	_face(fc, 15.5, 6.6, eh, f)
	# Mutton chops: soft white whiskers down the sides of the face
	var white := Color("f6f7fa")
	for side: int in [-1, 1]:
		var chop := _union([_ellipse(Vector2(100 + side * 33, 90), 5.5, 8), _ellipse(Vector2(100 + side * 32, 100), 6, 7)])
		for p in Geometry2D.intersect_polygons(_sil, chop):
			_fill(p, Color(white, 0.85))
	# Walrus moustache: two fluffy lobes; lifts when he smiles, droops when sad
	var up := 0.0
	match e:
		"happy": up = 6.0
		"sad": up = -4.0
	if _haunted:
		up -= 2.5
	var puffk := 1.2 if e == "surprised" else 1.0
	if e == "surprised" or e == "sad":
		_mouth(fc + Vector2(0, 29), 5.0, "o" if e == "surprised" else "frown")
	var mc := fc + Vector2(0, 19)
	var lobes: Array = []
	var lobe_pts := [Vector2(4, -1), Vector2(11, 0), Vector2(18, 3), Vector2(23, 8)]
	var lobe_r := [6.0, 6.5, 6.0, 4.8]
	for side: int in [-1, 1]:
		for i in lobe_pts.size():
			var lp: Vector2 = lobe_pts[i]
			var droop := (8.0 - up) * (i / 3.0) * (i / 3.0) - lp.y * 0.6
			var lr: float = lobe_r[i]
			lobes.append(_ellipse(mc + Vector2(side * lp.x * puffk, lp.y + droop), lr * puffk, lr * 0.9 * puffk, 0.0, 16))
	var mus := _union(lobes)
	if e == "hmph":
		mus = _bristle(mus, 1.6)
	_shape(mus, white, _ln, 2.0)
	_fill(_ellipse(mc + Vector2(-8, -2), 7, 2.4), Color(1, 1, 1, 0.9))
	_seg(mc + Vector2(0, -4), mc + Vector2(0, 3), Color(_ln, 0.45), 1.2)
	if e == "hmph":
		for i in 4:
			_circle(Vector2(150 + i * 5.0, 108 - (i % 2) * 5.0), 3.0 + (i % 2), Color(Color("cfd3da"), 0.7))
	# Peaked porter's cap
	var cy := 0.0
	var crot := 0.0
	match e:
		"sad": cy = 12.0
		"surprised": cy = -14.0
	if _haunted:
		cy += 6.0
		crot = -0.12
	_cap(Vector2(100, 42 + cy), crot)


func _cap(c: Vector2, rot: float) -> void:
	var navy := Color("3b4a6b")
	var t := Transform2D(rot, c)
	var crown := _round(PackedVector2Array([Vector2(-36, 4), Vector2(36, 4), Vector2(44, -26), Vector2(-44, -26)]), 6.0)
	var band := _round(PackedVector2Array([Vector2(-37, -6), Vector2(37, -6), Vector2(36, 3), Vector2(-36, 3)]), 1.5)
	var brim := _smooth([Vector2(-44, 2), Vector2(10, 2), Vector2(4, 11), Vector2(-30, 13), Vector2(-52, 8)])
	_shape(t * crown, navy, navy.darkened(0.45), 2.2)
	_fill(t * _ellipse(Vector2(-14, -18), 18, 5, -0.05), Color(navy.lightened(0.25), 0.6))
	_fill(t * band, GOLD if not _haunted else TARNISH)
	_shape(t * brim, navy.darkened(0.3), navy.darkened(0.55), 2.0)
	_shape(t * _ellipse(Vector2(0, -12), 4.5, 4.5), GOLD if not _haunted else TARNISH, navy.darkened(0.4), 1.2)


# ======================================================================
# The Cook — the cottage loaf, apricot, mob cap, kerchief, wooden spoon
# ======================================================================

func _draw_cook() -> void:
	var e := _e
	var head := _ellipse(Vector2(96, 86), 44, 40)
	var lower := _ellipse(Vector2(101, 140), 60, 44)
	var parts: Array = [head, lower, _tail(Vector2(130, 168), 0.9, 24.0)]
	var puff_l := _ellipse(Vector2(48, 128), 13, 12)
	var puff_r := _ellipse(Vector2(152, 128), 13, 12)
	parts.append(puff_l)
	parts.append(puff_r)
	match e:
		"happy": parts.append(_arm_poly(Vector2(146, 126), Vector2(162, 96), 13, -4))
		"surprised":
			parts.append(_arm_poly(Vector2(56, 124), Vector2(62, 100), 13, 3))
			parts.append(_arm_poly(Vector2(144, 124), Vector2(132, 100), 13, -3))
	var sil := _union(parts)
	_ghost(sil)
	# Apron (lighter panel)
	var apron := _round(PackedVector2Array([Vector2(74, 128), Vector2(126, 128), Vector2(134, 190), Vector2(66, 190)]), 6.0)
	_wear(apron, Color(_lt, 0.85), 1.4)
	_wear(_rrect(Rect2(88, 156, 24, 14), 3.0), Color(_dp, 0.25))
	# Kerchief keepsake (brick red, cream dots)
	var red := BRICK if not _haunted else Color("8e8784")
	var ker := _round(PackedVector2Array([Vector2(74, 118), Vector2(122, 118), Vector2(98, 138)]), 3.0)
	_shape(ker, red, red.darkened(0.35), 1.6)
	for d in [Vector2(88, 123), Vector2(100, 127), Vector2(110, 122), Vector2(97, 133), Vector2(80, 120)]:
		_circle(d, 1.6, CREAM if not _haunted else Color("b9b6b4"))
	_shape(_ellipse(Vector2(112, 118), 4.2, 3.6), red.darkened(0.1), red.darkened(0.35), 1.2)
	_shape(_round(PackedVector2Array([Vector2(114, 119), Vector2(124, 128), Vector2(117, 130)]), 1.2), red, red.darkened(0.35), 1.2)
	# Hands, spoon, bun, pot
	var spoon_col := _dp.lerp(Color("c98a5a"), 0.35)
	match e:
		"neutral":
			_spoon(Vector2(136, 160), Vector2(146, 130), spoon_col)
			_clasped(Vector2(99, 152))
		"happy":
			_spoon(Vector2(160, 102), Vector2(172, 64), spoon_col)
			_mitten(Vector2(162, 98), -0.6)
			_mitten(Vector2(64, 140), 0.3)
		"sad":
			_pot(Vector2(100, 160))
			_mitten(Vector2(78, 158), 0.5)
			_mitten(Vector2(122, 158), -0.5)
		"surprised":
			_mitten(Vector2(64, 100), 1.1, 8, 7)
			_mitten(Vector2(130, 100), -1.1, 8, 7)
		"thinking":
			_spoon(Vector2(118, 140), Vector2(106, 112), spoon_col)
			_mitten(Vector2(120, 142), -0.4)
			_mitten(Vector2(80, 150), 0.3)
		"offering":
			var bc := Vector2(100, 150)
			_shape(_ellipse(bc, 17, 12), Color("e7a865"), Color("a8683a"), 1.8)
			_fill(_ellipse(bc + Vector2(-3, -4), 10, 5), Color("f4cd92"))
			_arc(bc + Vector2(0, -2), 8, PI + 0.5, TAU - 0.5, Color("a8683a"), 1.3)
			for i in 3:
				var sx := bc.x - 8 + i * 8
				var st := PackedVector2Array()
				for j in 6:
					st.append(Vector2(sx + sin(j * 1.2 + i) * 2.4, bc.y - 15 - j * 3.4))
				_pline(st, Color(1, 1, 1, 0.7), 1.6)
			_mitten(Vector2(82, 154), 0.5)
			_mitten(Vector2(118, 154), -0.5)
	# Face
	var f := _face_spec()
	f.mo = Vector2(0, 19)
	f.blush = 0.0 if _haunted else 0.6
	if e == "neutral" and not _haunted:
		f.mouth = "half"
		f.mw = 7.0
	if e == "happy":
		f.mw = 9.0
	if e == "thinking":
		f.mouth = "o"
		f.mw = 4.5
		f.mo = Vector2(4, 19)
	if e == "offering":
		f.eyes = "happy"
		f.mouth = "open"
		f.mw = 7.0
	if e == "sad":
		f.look = Vector2(0, 4)
	var fc := Vector2(95, 86)
	_face(fc, 16.0, 7.3, 9.5, f)
	if not _haunted:
		_fill(_ellipse(Vector2(70, 98), 7.5, 4.2), Color(BRICK, 0.28))
		_fill(_ellipse(Vector2(120, 98), 7.5, 4.2), Color(BRICK, 0.28))
	# Flour smudge on her cheek
	for p in [Vector2(124, 92), Vector2(128, 95), Vector2(122, 96)]:
		_circle(p, 2.0, Color(1, 1, 1, 0.75))
	# Mob cap: risen soufflé when happy, fallen when sad/haunted
	var cap_c := Vector2(94, 50)
	var ry := 24.0
	match e:
		"happy": cap_c.y -= 4
		"surprised": cap_c.y -= 12
		"sad": ry = 15.0; cap_c.y += 6
	if _haunted:
		ry = minf(ry, 16.0)
		cap_c.y += 5
	var cap := _ellipse(cap_c, 48, ry)
	var capcol := _g.lerp(Color.WHITE, 0.72)
	_shape(cap, capcol, _ln, 2.2)
	_fill(_ellipse(cap_c + Vector2(-14, -ry * 0.35), 18, ry * 0.35), Color(1, 1, 1, 0.6))
	var frill: Array = []
	var rads: Array = []
	for i in 9:
		frill.append(cap_c + Vector2(-44 + i * 11.0, ry * 0.62 + sin(i * 0.9) * 1.2))
		rads.append(6.5)
	_cloud(frill, rads, capcol, _ln)
	_seg(cap_c + Vector2(-38, ry * 0.25), cap_c + Vector2(38, ry * 0.25), Color(_dp, 0.6), 2.0)


func _spoon(handle_end: Vector2, bowl: Vector2, col: Color) -> void:
	_seg(handle_end, bowl, col.darkened(0.25), 5.0)
	_seg(handle_end, bowl, col, 3.0)
	var ang := (bowl - handle_end).angle()
	_shape(_ellipse(bowl + Vector2.from_angle(ang) * 6.0, 8.0, 5.2, ang), col, col.darkened(0.35), 1.6)


func _pot(c: Vector2) -> void:
	var col := _dp.lerp(COLD, 0.3)
	_shape(_rrect(Rect2(c + Vector2(-20, -8), Vector2(40, 22)), 6.0), col, col.darkened(0.35), 1.8)
	_shape(_ellipse(c + Vector2(0, -8), 22, 5), col.lightened(0.1), col.darkened(0.35), 1.6)
	_fill(_ellipse(c + Vector2(0, -8), 17, 3), col.darkened(0.3))


# ======================================================================
# The Scholar — the question mark, lilac, bun with pencils, round spectacles
# ======================================================================

func _draw_scholar() -> void:
	var e := _e
	# Eureka: light pours out of a book behind her
	if e == "eureka":
		var bc := Vector2(150, 66)
		for i in 7:
			var a := -PI * 0.95 + i * 0.32
			_fill(PackedVector2Array([bc, bc + Vector2.from_angle(a - 0.08) * 56, bc + Vector2.from_angle(a + 0.08) * 56]), Color(GOLD, 0.28))
		_book_open(bc, 1.0, -0.3, true)
	var body := _smooth([Vector2(54, 86), Vector2(60, 52), Vector2(90, 40), Vector2(122, 50), Vector2(132, 82),
			Vector2(128, 112), Vector2(134, 142), Vector2(124, 166), Vector2(104, 172), Vector2(86, 160),
			Vector2(80, 136), Vector2(66, 118)])
	var parts: Array = [body, _tail(Vector2(114, 162), 0.9, 24.0)]
	parts.append(_ellipse(Vector2(70, 126), 12, 11))   # puffed sleeve
	parts.append(_ellipse(Vector2(130, 120), 11, 11))
	match e:
		"eureka": parts.append(_arm_poly(Vector2(126, 116), Vector2(146, 84), 12, -3))
		"surprised":
			parts.append(_arm_poly(Vector2(66, 122), Vector2(46, 98), 12, 2))
			parts.append(_arm_poly(Vector2(132, 116), Vector2(152, 96), 12, -2))
	var sil := _union(parts)
	_ghost(sil)
	# Blouse: high neck with a small ruffle, skirt band fading into the tail
	_wear(_rrect(Rect2(40, 150, 120, 50), 4.0), Color(_dp, 0.2))
	_ruff(Vector2(98, 121), 15.0, _dp.lerp(_g, 0.35))
	# Hair: bun with two pencils and a quill
	var hair := _smooth([Vector2(56, 74), Vector2(60, 50), Vector2(90, 38), Vector2(122, 48), Vector2(130, 72),
			Vector2(118, 58), Vector2(96, 56), Vector2(74, 62)])
	_wear(hair, _dp, 0.0)
	_outline(_largest(Geometry2D.intersect_polygons(_sil, hair)), _ln, 1.6)
	var droop := e == "sad"
	_pencil(Vector2(110, 32), Vector2(132, 12) if not droop else Vector2(130, 46))
	_pencil(Vector2(100, 30), Vector2(90, 8))
	_quill(Vector2(116, 34), Vector2(140, 22))
	var bun := _ellipse(Vector2(106, 34), 16, 14)
	_shape(bun, _dp, _ln, 2.0)
	_arc(Vector2(106, 34), 8.0, PI * 1.1, PI * 1.9, Color(_ln, 0.7), 1.4)
	# Arms and books
	match e:
		"neutral":
			_book_open(Vector2(92, 150), 0.9, 0.1, false)
			_mitten(Vector2(70, 152), 0.6)
			_mitten(Vector2(114, 152), -0.6)
		"happy":
			_book_stack(Vector2(96, 146), 0.0)
			_mitten(Vector2(74, 140), 0.8)
			_mitten(Vector2(118, 140), -0.8)
		"sad":
			_book_open(Vector2(94, 156), 0.9, 0.15, false, true)
			_mitten(Vector2(72, 158), 0.6)
			_mitten(Vector2(116, 158), -0.6)
		"surprised":
			_book_closed(Vector2(34, 66), -0.6, Color("e5dcff"))
			_book_closed(Vector2(166, 70), 0.5, Color("d3c4ff"))
			_book_closed(Vector2(152, 30), 0.2, Color("bfaef5"))
		"thinking":
			_book_stack(Vector2(82, 152), 0.05)
			_pencil(Vector2(110, 114), Vector2(100, 104))
			_mitten(Vector2(112, 118), -0.4)
		"eureka":
			_book_closed(Vector2(82, 150), 0.1, Color("e5dcff"))
			_mitten(Vector2(72, 146), 0.6)
	# Face
	var f := _face_spec()
	f.brow = "long"
	f.mo = Vector2(0, 17)
	if e == "neutral" and not _haunted:
		f.mouth = "half"
		f.look = Vector2(-1, -2)
	if e == "eureka":
		f.eyes = "wide"
		f.mouth = "open"
		f.mw = 6.0
		f.lift = -4.0
	if e == "happy":
		f.mw = 6.0
	var fc := Vector2(90, 82)
	_face(fc, 15.0, 7.0, 9.5, f)
	# Ink dot on the cheek
	_circle(Vector2(114, 98), 1.8, Color(_ln.darkened(0.3), 0.8))
	# Keepsake: gold round spectacles (on her nose when freed, pushed up and forgotten when haunted)
	var rim := GOLD if not _haunted else TARNISH
	var gy := fc.y + 1.0
	if e == "neutral" and not _haunted:
		gy += 4.0
	if e == "surprised":
		gy += 8.0
	if _haunted:
		gy = 50.0
	var gl := Vector2(fc.x - 15, gy)
	var gr := Vector2(fc.x + 15, gy)
	_fill(_ellipse(gl, 11, 11), Color(1, 1, 1, 0.14))
	_fill(_ellipse(gr, 11, 11), Color(1, 1, 1, 0.14))
	_ring(gl, 11.0, rim.darkened(0.2), 3.2)
	_ring(gr, 11.0, rim.darkened(0.2), 3.2)
	_ring(gl, 11.0, rim, 1.8)
	_ring(gr, 11.0, rim, 1.8)
	_arc(fc + Vector2(0, gy - fc.y + 1), 4.5, PI + 0.4, TAU - 0.4, rim, 2.0)
	if not _haunted:
		_arc(gl, 8.0, PI * 1.05, PI * 1.35, Color(1, 1, 1, 0.8), 1.6)
		_arc(gr, 8.0, PI * 1.05, PI * 1.35, Color(1, 1, 1, 0.8), 1.6)
	if e == "eureka":
		_sparkle(gr + Vector2(8, -8), 7.0, Color.WHITE)


func _pencil(a: Vector2, b: Vector2) -> void:
	var col := _lt.lerp(Color("fff3c4"), 0.45)
	_seg(a, b, _ln, 5.0)
	_seg(a, b, col, 3.2)
	var dir := (b - a).normalized()
	_fill(PackedVector2Array([b + dir.orthogonal() * 2.4, b - dir.orthogonal() * 2.4, b + dir * 5.0]), _ln.darkened(0.2))


func _quill(a: Vector2, b: Vector2) -> void:
	var ang := (b - a).angle()
	var mid := (a + b) * 0.5
	_shape(_ellipse(mid + Vector2.from_angle(ang) * 4.0, (a - b).length() * 0.55, 4.5, ang), _lt, _ln, 1.4)
	_seg(a, b + Vector2.from_angle(ang) * 6.0, _ln, 1.2)


func _book_closed(c: Vector2, rot: float, col: Color) -> void:
	var t := Transform2D(rot, c)
	_shape(t * _rrect(Rect2(-13, -9, 26, 18), 2.5), col, _ln, 1.8)
	_fill(t * _rrect(Rect2(-13, -9, 5, 18), 2.0), col.darkened(0.2))
	_seg(t * Vector2(-6, 5), t * Vector2(10, 5), Color(_ln, 0.6), 1.2)


func _book_stack(c: Vector2, rot: float) -> void:
	var cols := [Color("bfaef5"), Color("e5dcff"), Color("d3c4ff")]
	for i in 3:
		var bc := c + Vector2((i % 2) * 4.0 - 2.0, -i * 11.0)
		var t := Transform2D(rot + (i - 1) * 0.06, bc)
		_shape(t * _rrect(Rect2(-20, -6, 40, 12), 2.5), cols[i], _ln, 1.8)
		_seg(t * Vector2(-16, 2), t * Vector2(16, 2), Color(_ln, 0.5), 1.2)


func _book_open(c: Vector2, s: float, rot: float, glowing: bool, blank: bool = false) -> void:
	var t := Transform2D(rot, Vector2(s, s), 0.0, c)
	var page := CREAM.lerp(_g, 0.25) if not glowing else Color("fff3d6")
	_shape(t * _smooth([Vector2(0, -8), Vector2(-14, -12), Vector2(-26, -9), Vector2(-26, 10), Vector2(-14, 7), Vector2(0, 11)], true, 4), page, _ln, 1.6)
	_shape(t * _smooth([Vector2(0, -8), Vector2(14, -12), Vector2(26, -9), Vector2(26, 10), Vector2(14, 7), Vector2(0, 11)], true, 4), page, _ln, 1.6)
	_seg(t * Vector2(0, -8), t * Vector2(0, 11), _ln, 1.4)
	if not blank:
		for i in 3:
			_seg(t * Vector2(-21, -4 + i * 4.5), t * Vector2(-5, -4 + i * 4.5), Color(_ln, 0.5), 1.0)
			_seg(t * Vector2(5, -4 + i * 4.5), t * Vector2(21, -4 + i * 4.5), Color(_ln, 0.5), 1.0)


# ======================================================================
# The Musician — the tuning fork, cornflower, two coat-tails, bow tie, score
# ======================================================================

func _draw_musician() -> void:
	var e := _e
	var body := _smooth([Vector2(66, 80), Vector2(70, 46), Vector2(100, 34), Vector2(130, 44), Vector2(136, 76),
			Vector2(128, 110), Vector2(122, 140), Vector2(110, 156), Vector2(92, 156), Vector2(80, 140), Vector2(74, 110)])
	var parts: Array = [body]
	var puffy := 1.25 if e == "surprised" else 1.0
	# Two swallow-tails side by side, both sweeping the same way (a tuning fork,
	# never a pair of legs): curled spirals when freed, a limp pool when haunted.
	if _haunted:
		parts.append(_stroke(_smooth([Vector2(92, 146), Vector2(92, 168), Vector2(100, 184), Vector2(116, 192)], false, 6), 16, 3, true))
		parts.append(_stroke(_smooth([Vector2(110, 146), Vector2(120, 166), Vector2(136, 180), Vector2(156, 186)], false, 6), 16, 3, true))
	else:
		parts.append(_stroke(_smooth([Vector2(92, 146), Vector2(89, 166), Vector2(93, 182), Vector2(103, 190), Vector2(112, 186), Vector2(110, 179)], false, 6), 15 * puffy, 4, true))
		parts.append(_stroke(_smooth([Vector2(110, 146), Vector2(117, 164), Vector2(128, 176), Vector2(142, 177), Vector2(147, 167), Vector2(139, 161)], false, 6), 17 * puffy, 4, true))
	match e:
		"happy": parts.append(_arm_poly(Vector2(76, 116), Vector2(44, 84), 12, 4))
		"surprised":
			parts.append(_arm_poly(Vector2(76, 114), Vector2(50, 86), 12, 3))
			parts.append(_arm_poly(Vector2(126, 114), Vector2(152, 86), 12, -3))
	var sil := _union(parts)
	_ghost(sil)
	# Tailcoat: lighter waistcoat V, deeper lapels
	_wear(PackedVector2Array([Vector2(86, 112), Vector2(116, 112), Vector2(101, 154)]), Color(_lt, 0.75))
	_wear(PackedVector2Array([Vector2(70, 108), Vector2(88, 110), Vector2(100, 152), Vector2(74, 150)]), Color(_dp, 0.35))
	_wear(PackedVector2Array([Vector2(132, 108), Vector2(114, 110), Vector2(102, 152), Vector2(128, 150)]), Color(_dp, 0.35))
	for y in [128, 140]:
		_circle(Vector2(101, y), 1.8, _dp)
	# Score keepsake
	var paper := CREAM if not _haunted else Color("b4b8bf")
	match e:
		"sad": _score(Vector2(100, 136), -0.1, paper)
		"thinking", "lost_in_music", "surprised", "happy": pass
		_: _score(Vector2(134, 132), 0.25, paper)
	if e == "happy":
		_score(Vector2(134, 132), 0.25, paper)
	# Arms
	match e:
		"neutral":
			_mitten(Vector2(126, 138), -0.4)
		"sad":
			_mitten(Vector2(86, 140), 0.5)
		"thinking":
			_score(Vector2(70, 140), -0.2, paper)
			_pencil(Vector2(112, 112), Vector2(103, 104))
			_mitten(Vector2(114, 116), -0.4)
			_note(Vector2(146, 50), 1.0, Color(_lt, 0.9))
		"lost_in_music":
			_mitten(Vector2(70, 128), 0.0, 9, 5.5)
			_mitten(Vector2(130, 126), 0.0, 9, 5.5)
			for i in 4:
				var a := -1.2 + i * 0.55
				_note(Vector2(100, 70) + Vector2(cos(a) * 66, sin(a) * 40 - i * 6), 0.85 + i * 0.08, Color(_lt.lerp(GOLD, 0.3 * (i % 2)), 0.9))
	# Big soft bow tie (deep navy)
	var navy := Color("2b3566")
	var bt := Vector2(101, 110)
	_shape(_smooth([bt, bt + Vector2(-10, -9), bt + Vector2(-19, -6), bt + Vector2(-19, 6), bt + Vector2(-10, 9)]), navy, navy.darkened(0.4), 1.6)
	_shape(_smooth([bt, bt + Vector2(10, -9), bt + Vector2(19, -6), bt + Vector2(19, 6), bt + Vector2(10, 9)]), navy, navy.darkened(0.4), 1.6)
	_fill(_ellipse(bt + Vector2(-11, -3), 4, 2), Color(navy.lightened(0.35), 0.7))
	_fill(_ellipse(bt + Vector2(11, -3), 4, 2), Color(navy.lightened(0.35), 0.7))
	_shape(_ellipse(bt, 4.5, 5.0), navy.lightened(0.1), navy.darkened(0.4), 1.4)
	# Face (heavy-lidded even when freed)
	var f := _face_spec()
	f.brow = "long"
	f.mo = Vector2(0, 17)
	if f.eyes == "open" and e != "surprised":
		f.lid = maxf(f.lid, 0.24)
		f.lid_tilt = 0.1 if not _haunted else 0.35
	if e == "neutral" and not _haunted:
		f.mouth = "half"
	if e == "lost_in_music":
		f.eyes = "closed"
		f.mouth = "half"
	if e == "happy":
		f.mw = 7.0
	var fc := Vector2(98, 78)
	if e == "sad":
		fc.x += 5
	_face(fc, 15.0, 7.0, 9.5, f)
	# Swept hair with a lock over one eye
	var hair := _smooth([Vector2(64, 70), Vector2(68, 44), Vector2(100, 32), Vector2(132, 42), Vector2(138, 66),
			Vector2(126, 54), Vector2(104, 52), Vector2(84, 58)])
	_wear(hair, _dp)
	var hp := Geometry2D.intersect_polygons(_sil, hair)
	if hp.size() > 0:
		_outline(_largest(hp), _ln, 1.6)
	_arc(Vector2(102, 54), 22, PI * 1.15, PI * 1.75, Color(_lt, 0.55), 1.6)
	var lock_down := e != "happy" and e != "surprised"
	if lock_down:
		var lk := _smooth([Vector2(78, 52), Vector2(90, 54), Vector2(88, 72), Vector2(80, 86), Vector2(76, 70)])
		if e == "sad":
			lk = _smooth([Vector2(88, 52), Vector2(100, 54), Vector2(102, 76), Vector2(94, 92), Vector2(88, 72)])
		_shape(lk, _dp, _ln, 1.6)
	else:
		_shape(_smooth([Vector2(72, 52), Vector2(84, 46), Vector2(70, 34), Vector2(60, 40)]), _dp, _ln, 1.6)
	if e == "sad":
		_mitten(Vector2(82, 78), 0.9, 9, 7)


func _score(c: Vector2, rot: float, paper: Color) -> void:
	var t := Transform2D(rot, c)
	_shape(t * _rrect(Rect2(-12, -15, 24, 30), 2.0), paper.darkened(0.06), _ln, 1.6)
	_shape(t * _rrect(Rect2(-14, -13, 24, 30), 2.0), paper, _ln, 1.6)
	for i in 4:
		_seg(t * Vector2(-11, -7 + i * 5.5), t * Vector2(7, -7 + i * 5.5), Color(_ln, 0.45), 0.9)
	if not _haunted:
		_circle(t * Vector2(-6, -4), 1.6, Color(GOLD, 0.95))
		_circle(t * Vector2(1, 2), 1.6, Color(GOLD, 0.95))
	_fill(t * _rrect(Rect2(-14, -1.5, 24, 4), 1.0), GOLD if not _haunted else TARNISH)


# ======================================================================
# Pip (The Child) — the bean with a big side bow, bubblegum, sailor collar,
# knitted mouse
# ======================================================================

func _draw_child() -> void:
	var e := _e
	var body := _smooth([Vector2(50, 98), Vector2(56, 60), Vector2(96, 44), Vector2(138, 58), Vector2(146, 98),
			Vector2(136, 132), Vector2(116, 148), Vector2(94, 150), Vector2(70, 142), Vector2(56, 124)])
	var parts: Array = [body, _tail(Vector2(112, 142), 0.85, 22.0)]
	match e:
		"thinking": parts.append(_arm_poly(Vector2(126, 126), Vector2(128, 104), 11, 0))
		"surprised":
			parts.append(_arm_poly(Vector2(62, 118), Vector2(38, 96), 11, 2))
			parts.append(_arm_poly(Vector2(134, 118), Vector2(158, 96), 11, -2))
	# Tousled tufts poking up out of the bob
	parts.append(_round(PackedVector2Array([Vector2(80, 50), Vector2(84, 34), Vector2(94, 48)]), 2.5))
	parts.append(_round(PackedVector2Array([Vector2(94, 48), Vector2(104, 32), Vector2(108, 50)]), 2.5))
	var sil := _union(parts)
	_ghost(sil)
	# Sailor collar: a V with a stripe along its edge, and a little neckerchief knot
	var collar := _round(PackedVector2Array([Vector2(56, 120), Vector2(80, 126), Vector2(96, 140), Vector2(112, 126),
			Vector2(138, 120), Vector2(134, 136), Vector2(96, 156), Vector2(60, 136)]), 3.0)
	_wear(collar, _dp, 1.4)
	_pline(PackedVector2Array([Vector2(62, 128), Vector2(80, 132), Vector2(96, 147), Vector2(112, 132), Vector2(132, 128)]), Color(_lt, 0.9), 1.6)
	_shape(_round(PackedVector2Array([Vector2(90, 138), Vector2(102, 138), Vector2(96, 150)]), 2.0), PIP_PINK.darkened(0.05), _ln, 1.3)
	_shape(_ellipse(Vector2(96, 139), 3.6, 3.0), PIP_PINK, _ln, 1.2)
	# Hair: tousled bob, short fringe of three bangs
	var hair := _union([_ellipse(Vector2(96, 56), 50, 20), _ellipse(Vector2(76, 70), 10, 8), _ellipse(Vector2(96, 72), 10, 7.5),
			_ellipse(Vector2(116, 70), 10, 8), _ellipse(Vector2(55, 82), 8, 14), _ellipse(Vector2(139, 82), 8, 14),
			_round(PackedVector2Array([Vector2(80, 50), Vector2(84, 34), Vector2(94, 48)]), 2.5),
			_round(PackedVector2Array([Vector2(94, 48), Vector2(104, 32), Vector2(108, 50)]), 2.5)])
	var hp := Geometry2D.intersect_polygons(_sil, hair)
	for p in hp:
		_fill(p, _dp)
	if hp.size() > 0:
		_outline(_largest(hp), _ln, 1.5)
	_arc(Vector2(96, 72), 34, PI * 1.2, PI * 1.55, Color(_lt, 0.6), 1.8)
	# Knitted mouse keepsake
	match e:
		"neutral", "thinking", "peekaboo":
			_mouse(Vector2(146, 140), -0.3, not _haunted)
		"happy":
			_mouse(Vector2(150, 132), 0.5, true)
		"sad":
			_mouse(Vector2(58, 150), 0.2, false)
		"surprised":
			_mouse(Vector2(170, 80), -0.5, true)
	# Face: biggest eyes, permanent blush, gap-tooth grin
	var f := _face_spec()
	f.blush = 0.32 if _haunted else 0.6
	f.mo = Vector2(0, 21)
	f.mouth = "grin_gap" if not _haunted else f.mouth
	f.mw = 7.5
	match e:
		"happy": f.eyes = "happy"; f.mw = 9.0
		"sad": f.mouth = "wobble"; f.mw = 6.0
		"surprised": f.mouth = "o"; f.mw = 8.0
		"thinking": f.mouth = "side"; f.mw = 6.0
		"peekaboo": f.mouth = "grin_gap"
	var fc := Vector2(96, 90)
	_face(fc, 18.0, 9.2, 12.0, f)
	if e == "peekaboo":
		_mitten(fc + Vector2(-18, 0), 0.3, 12, 10)
		_mitten(fc + Vector2(18, 8), -0.3, 12, 10)
	if e == "thinking":
		_mitten(Vector2(126, 104), -0.8, 9, 7)
	if e == "happy":
		_mitten(Vector2(58, 112), 0.6, 9, 7)
		_mitten(Vector2(134, 112), -0.6, 9, 7)
	# Big bow, always to one side
	var bc := Vector2(136, 50)
	var brot := -0.35
	match e:
		"sad": brot = 0.5; bc = Vector2(140, 58)
		"surprised": brot = -1.2; bc = Vector2(136, 44)
	_bow(bc, brot, 1.0)


func _bow(c: Vector2, rot: float, s: float) -> void:
	var t := Transform2D(rot, Vector2(s, s), 0.0, c)
	var pink := PIP_PINK if not _haunted else PIP_PINK.lerp(COLD, 0.2)
	var line := Color("c25587")
	var l := _smooth([Vector2(0, 0), Vector2(-14, -14), Vector2(-28, -10), Vector2(-28, 10), Vector2(-14, 12)])
	var r := _smooth([Vector2(0, 0), Vector2(14, -14), Vector2(28, -10), Vector2(28, 10), Vector2(14, 12)])
	_shape(t * PackedVector2Array([Vector2(-4, 4), Vector2(-14, 26), Vector2(-6, 24), Vector2(2, 6)]), pink.darkened(0.1), line, 1.6)
	_shape(t * PackedVector2Array([Vector2(4, 4), Vector2(16, 24), Vector2(8, 26), Vector2(0, 6)]), pink.darkened(0.1), line, 1.6)
	_shape(t * l, pink, line, 2.0)
	_shape(t * r, pink, line, 2.0)
	_fill(t * _ellipse(Vector2(-16, -4), 7, 3.5, -0.2), Color(1, 1, 1, 0.35))
	_fill(t * _ellipse(Vector2(16, -4), 7, 3.5, 0.2), Color(1, 1, 1, 0.35))
	_shape(t * _ellipse(Vector2.ZERO, 6, 7), pink.darkened(0.08), line, 1.6)


func _mouse(c: Vector2, rot: float, bright: bool) -> void:
	var t := Transform2D(rot, c)
	var wool := CREAM if bright else Color("a9a7a6")
	var pink := Color("f3a7c4") if bright else Color("b7a9ae")
	var line := Color("b78a74") if bright else Color("7f7c7c")
	if bright:
		_seg(t * Vector2(12, 2), t * Vector2(22, 8), pink.darkened(0.15), 2.0)
	else:
		_seg(t * Vector2(12, 4), t * Vector2(22, 6), pink.darkened(0.15), 2.0)
	var bodyp := t * _ellipse(Vector2.ZERO, 13, 9 if bright else 6.5)
	_shape(bodyp, wool, line, 1.6)
	for i in 3:
		_arc(t * Vector2(-6 + i * 5.0, 0), 4.0, 0.6, PI - 0.6, Color(line, 0.6), 1.0)
	_shape(t * _ellipse(Vector2(-9, -7), 4.2, 4.2), pink, line, 1.3)
	_shape(t * _ellipse(Vector2(-1, -8), 4.2, 4.2), pink, line, 1.3)
	_circle(t * Vector2(-9, -1), 1.6, PLUM)
	_circle(t * Vector2(-12.5, 1.5), 1.3, pink.darkened(0.25))


# ======================================================================
# The Gardener — flowerpot under a straw hat, sage, bushy brows, rosebud
# ======================================================================

func _draw_gardener() -> void:
	var e := _e
	var body := _smooth([Vector2(52, 92), Vector2(58, 64), Vector2(100, 56), Vector2(142, 64), Vector2(148, 92),
			Vector2(144, 124), Vector2(130, 152), Vector2(112, 164), Vector2(90, 164), Vector2(72, 152), Vector2(58, 124)])
	var parts: Array = [body, _tail(Vector2(114, 158), 0.85, 24.0)]
	if e == "grumble":
		parts.append(_ellipse(Vector2(66, 104), 14, 12))
		parts.append(_ellipse(Vector2(134, 104), 14, 12))
	if e == "happy" or e == "surprised":
		parts.append(_arm_poly(Vector2(136, 126), Vector2(160, 104), 12, -3))
	if e == "thinking":
		parts.append(_arm_poly(Vector2(130, 130), Vector2(118, 116), 12, 0))
	var sil := _union(parts)
	_ghost(sil)
	# Shirt, waistcoat panels, canvas apron with seed packets, soil smudges
	_wear(_rrect(Rect2(86, 104, 28, 40), 4.0), Color(_lt, 0.6))
	_wear(PackedVector2Array([Vector2(56, 104), Vector2(86, 104), Vector2(84, 140), Vector2(60, 140)]), Color(_dp, 0.45))
	_wear(PackedVector2Array([Vector2(144, 104), Vector2(114, 104), Vector2(116, 140), Vector2(140, 140)]), Color(_dp, 0.45))
	var canvas := Color("e6dcc0").lerp(_g, 0.35)
	_wear(_round(PackedVector2Array([Vector2(70, 136), Vector2(130, 136), Vector2(126, 172), Vector2(74, 172)]), 4.0), canvas, 1.4)
	_shape(_rrect(Rect2(84, 144, 32, 16), 3.0), canvas.darkened(0.06), _ln, 1.4)
	_fill(_rrect(Rect2(88, 138, 8, 10), 1.0), Color("e9c46a").lerp(_g, 0.3))
	_fill(_rrect(Rect2(98, 136, 8, 12), 1.0), Color("f2a7a7").lerp(_g, 0.3))
	_fill(_rrect(Rect2(108, 139, 7, 9), 1.0), Color("9fc7e8").lerp(_g, 0.3))
	for p in [Vector2(76, 160), Vector2(120, 166), Vector2(80, 166)]:
		_circle(p, 2.0, Color(Color("6e5a46"), 0.35))
	# Arms and shears
	var shears_col := _dp.lerp(COLD, 0.2)
	match e:
		"neutral", "grumble":
			_shears(Vector2(130, 116), -2.3, shears_col)
			_folded_arms(Vector2(100, 122), 36.0)
		"happy", "surprised":
			_shears(Vector2(160, 100), -0.9, shears_col)
			_mitten(Vector2(160, 104), -0.6)
		"sad":
			_shears(Vector2(140, 160), 1.9, shears_col)
			_mitten(Vector2(136, 146), 0.3)
		"thinking":
			_shears(Vector2(120, 112), 2.2, shears_col)
			_mitten(Vector2(118, 116), -0.4)
	# Face: enormous brows, no beard
	var f := _face_spec()
	f.brow = "bushy"
	f.mouth = "flat" if e == "neutral" else f.mouth
	f.mo = Vector2(0, 19)
	f.blush = 0.0 if _haunted else 0.35
	match e:
		"happy": f.mouth = "smirk"; f.lift = -5.0; f.eyes = "open"
		"surprised": f.lift = -9.0
		"thinking": f.asym = -6.0; f.tilt = -0.4
		"grumble": f.tilt = -1.4; f.mouth = "frown"; f.lift = 2.0
	var fc := Vector2(98, 90)
	_face(fc, 16.0, 6.6, 8.5, f)
	if e == "grumble":
		_cloud([Vector2(94, 78), Vector2(102, 78)], [5.0, 5.0], Color("f6f7fa"), _ln)
		for i in 6:
			_circle(Vector2(150 + (i % 3) * 6.0, 132 - floorf(i / 3.0) * 6.0 + (i % 2) * 2.0), 2.0, Color("f4d35e", 0.85))
	# Straw hat with a leaf-green band and the rose
	var hy := 0.0
	var hrot := 0.0
	match e:
		"sad": hy = 10.0; hrot = 0.1
		"surprised": hy = -10.0
		"happy": hy = -3.0; hrot = -0.05
	if _haunted:
		hy += 6.0
		hrot += 0.06
	_straw_hat(Vector2(100, 58 + hy), hrot, e)


func _straw_hat(c: Vector2, rot: float, e: String) -> void:
	var t := Transform2D(rot, c)
	var straw := Color("d9b86a")
	var line := Color("9c7a36")
	var brim := _ellipse(Vector2(0, 0), 86, 15, 0.0, 44)
	brim = _bristle(brim, 1.2)
	_shape(t * brim, straw, line, 2.2)
	_fill(t * _ellipse(Vector2(-10, -3), 60, 7), Color(straw.lightened(0.25), 0.6))
	for i in 9:
		var a := PI * 0.1 + i * 0.32
		_seg(t * Vector2(cos(a) * 50, sin(a) * 9), t * Vector2(cos(a) * 82, sin(a) * 14), Color(line, 0.35), 1.0)
	var crown := _round(PackedVector2Array([Vector2(-36, 2), Vector2(36, 2), Vector2(30, -34), Vector2(-28, -36)]), 10.0)
	_shape(t * crown, straw, line, 2.2)
	_fill(t * _ellipse(Vector2(-12, -22), 12, 6), Color(straw.lightened(0.3), 0.55))
	_fill(t * _rrect(Rect2(-36, -9, 72, 9), 2.0), LEAF)
	# Rose in the band: a wilted grey bud when haunted, a pink rose "the Pip" when freed
	var rp := Vector2(24, -6)
	if _haunted or e == "sad":
		_seg(t * (rp + Vector2(0, 2)), t * (rp + Vector2(8, -6)), Color("7d7a63"), 2.0)
		_shape(t * _ellipse(rp + Vector2(10, -3), 4, 5.5, 0.8), Color("9b8b80"), Color("6e625a"), 1.2)
	else:
		var bounce := -3.0 if e == "happy" else 0.0
		var rc := rp + Vector2(4, -8 + bounce)
		_shape(t * _ellipse(rc + Vector2(-6, 4), 5, 3, -0.5), LEAF.lightened(0.15), LEAF.darkened(0.3), 1.2)
		_shape(t * _ellipse(rc, 8.5, 8.0), PIP_PINK, Color("c25587"), 1.6)
		_arc(t * rc, 5.0, 0.0, PI * 1.5, Color("c25587"), 1.4)
		_arc(t * rc, 2.4, PI, TAU + 0.6, Color("c25587"), 1.2)
		_fill(t * _ellipse(rc + Vector2(-3, -3), 3, 2), Color(1, 1, 1, 0.45))


func _shears(c: Vector2, rot: float, col: Color) -> void:
	var t := Transform2D(rot, c)
	_shape(t * _round(PackedVector2Array([Vector2(0, -2), Vector2(26, -5), Vector2(30, -2), Vector2(4, 2)]), 1.0), col.lightened(0.2), _ln, 1.4)
	_shape(t * _round(PackedVector2Array([Vector2(0, 2), Vector2(26, 5), Vector2(30, 2), Vector2(4, -2)]), 1.0), col.lightened(0.1), _ln, 1.4)
	_ring(t * Vector2(-8, -5), 4.5, col, 2.6)
	_ring(t * Vector2(-8, 5), 4.5, col, 2.6)
	_circle(t * Vector2(2, 0), 1.8, _ln)


# ======================================================================
# The Lady of the House — the bell, pearl (gold in the finale), pompadour,
# small tiara, pearls and locket
# ======================================================================

func _draw_lady() -> void:
	var e := _e
	var body := _smooth([Vector2(66, 80), Vector2(70, 50), Vector2(98, 40), Vector2(126, 50), Vector2(130, 80),
			Vector2(122, 108), Vector2(118, 130), Vector2(134, 156), Vector2(150, 180), Vector2(126, 190),
			Vector2(98, 188), Vector2(68, 190), Vector2(46, 180), Vector2(62, 156), Vector2(78, 130), Vector2(74, 108)])
	var puff_y := 112.0 - (5.0 if e == "surprised" else 0.0)
	var parts: Array = [body, _ellipse(Vector2(64, puff_y), 16, 14), _ellipse(Vector2(132, puff_y), 16, 14)]
	parts.append(_tail(Vector2(140, 178), 0.85, 22.0))
	var sil := _union(parts)
	_ghost(sil)
	# An evening gown in a dusky lilac tint of her glow (never a white wedding
	# dress, bible §18): bodice, sash, skirt folds.
	var gown := Color("d6c8e8") if not finale else Color("f3cd8a")
	var sash := Color("a993c9") if not finale else Color("d99f4c")
	var gown_area := _rrect(Rect2(20, 104, 170, 100), 2.0)
	for gp in Geometry2D.intersect_polygons(_sil, gown_area):
		_fill(gp, Color(gown, 0.9))
		for p in Geometry2D.clip_polygons(gp, _shift(_sil, Vector2(-5, -7))):
			_fill(p, Color(_dp, 0.3))
	_wear(_round(PackedVector2Array([Vector2(80, 108), Vector2(116, 108), Vector2(110, 136), Vector2(86, 136)]), 4.0), Color(_lt, 0.5))
	_wear(_rrect(Rect2(60, 134, 80, 8), 3.0), sash, 1.2)
	_shape(_ellipse(Vector2(118, 138), 5.5, 4.5), sash.lightened(0.1), _ln, 1.2)
	for x in [76, 98, 120]:
		_seg(Vector2(x * 0.6 + 39.2, 146), Vector2(x * 1.3 - 29.4, 186), Color(sash, 0.45), 1.6)
	# Freed in the attic: warmth returns to her edges (a gold inner rim).
	if not _haunted and not finale:
		for p in Geometry2D.clip_polygons(sil, _shift(sil, Vector2(-3.0, -3.0))):
			_fill(p, Color(GOLD, 0.5))
	_outline(sil, _ln, 2.4)
	# High lace collar
	_ruff(Vector2(98, 107), 13.0, _lt.lerp(gown, 0.4))
	# Pearls and locket keepsake
	for i in 11:
		var tt := i / 10.0
		var p := Vector2(lerpf(76, 120, tt), 110 + sin(tt * PI) * 14)
		_shape(_ellipse(p, 2.3, 2.3), Color("fff8ec"), Color("c9bfb0"), 0.8)
	var lk := Vector2(98, 128)
	var gold := GOLD if not _haunted else TARNISH
	_shape(_ellipse(lk, 5.0, 6.4), gold, gold.darkened(0.4), 1.5)
	_fill(_ellipse(lk, 2.8, 3.8), gold.lightened(0.2))
	if not _haunted:
		_sparkle(lk + Vector2(5, -6), 3.4, Color.WHITE)
	# Hands
	match e:
		"neutral":
			_mitten(Vector2(91, 146), 0.4)
			_mitten(Vector2(105, 147), -0.4)
		"happy":
			_mitten(Vector2(84, 112), 0.9)
		"sad":
			_mitten(Vector2(102, 128), -0.4)
		"surprised":
			_mitten(Vector2(84, 100), 1.0)
		"thinking":
			_mitten(Vector2(112, 102), -0.9, 7.5, 6.0)
		"wistful":
			var dc := Vector2(92, 124)
			var leather := _dp.lerp(Color("6b4e7a"), 0.35)
			_shape(_rrect(Rect2(dc + Vector2(-14, -16), Vector2(28, 32)), 3.0), leather, _ln.darkened(0.2), 1.8)
			_fill(_rrect(Rect2(dc + Vector2(-14, -16), Vector2(5, 32)), 2.0), leather.darkened(0.2))
			_fill(_ellipse(dc + Vector2(2, 0), 4, 4), Color(GOLD, 0.7) if not _haunted else Color(TARNISH, 0.7))
			_mitten(dc + Vector2(-12, 6), 0.6)
			_mitten(dc + Vector2(13, 4), -0.6)
	# Face: calmest in the cast, long lashes
	var f := _face_spec()
	f.brow = "long"
	f.lashes = true
	f.hl = 0.8
	f.mo = Vector2(0, 15)
	if e == "neutral" and not _haunted:
		f.mouth = "half"
		f.mw = 6.0
	if e == "happy":
		f.mw = 6.0
	if e == "sad":
		f.look = Vector2(-2.5, 3)
		f.mouth = "half" if not _haunted else "wobble"
	if e == "thinking":
		f.mouth = "smirk"
		f.look = Vector2(3, -3)
	if e == "surprised":
		f.mouth = "o"
		f.mw = 5.0
	if e == "wistful":
		f.look = Vector2(-4, 0)
		f.mouth = "half"
		f.tilt = 0.7
		f.shine = true
	var fc := Vector2(97, 78)
	_face(fc, 14.5, 6.6, 9.0, f)
	if e == "surprised":
		_mitten(Vector2(108, 100), -1.0, 7.0, 5.5)
	# Pompadour with a silver streak, small low tiara
	var pomp := _smooth([Vector2(67, 66), Vector2(64, 42), Vector2(74, 20), Vector2(98, 8), Vector2(122, 18),
			Vector2(133, 40), Vector2(130, 66), Vector2(123, 50), Vector2(108, 44), Vector2(97, 48), Vector2(86, 44), Vector2(73, 50)])
	var hair := Color("b9aecb") if not finale else Color("e2ad58")
	_shape(pomp, hair, _ln, 2.0)
	_fill(_ellipse(Vector2(84, 26), 13, 6, -0.5), Color(1, 1, 1, 0.35))
	_arc(Vector2(98, 44), 26, PI * 1.12, PI * 1.45, Color(hair.darkened(0.15), 0.9), 1.5)
	_arc(Vector2(98, 46), 18, PI * 1.6, PI * 1.9, Color(hair.darkened(0.15), 0.9), 1.5)
	_pline(_smooth([Vector2(110, 14), Vector2(120, 24), Vector2(126, 38), Vector2(127, 52)], false, 5), Color(Color("f4f6fb"), 0.9), 2.4)
	var tg := GOLD if not _haunted else TARNISH
	var tc := Vector2(97, 36)
	var tiara := PackedVector2Array([tc + Vector2(-16, 4), tc + Vector2(-12, -2), tc + Vector2(-6, 1), tc + Vector2(0, -6),
			tc + Vector2(6, 1), tc + Vector2(12, -2), tc + Vector2(16, 4), tc + Vector2(0, 2)])
	_shape(tiara, tg, tg.darkened(0.4), 1.4)
	_shape(_ellipse(tc + Vector2(0, -2), 2.6, 2.6), Color("c9b6ff"), Color("8a72d9"), 1.0)


# ======================================================================
# Geometry + drawing primitives
# ======================================================================

func _fill(poly: PackedVector2Array, col: Color) -> void:
	# Clipping can leave zero-area slivers, which the renderer refuses to triangulate.
	if poly.size() >= 3 and absf(_area(poly)) > 0.25:
		_ci.draw_colored_polygon(poly, col)


func _outline(poly: PackedVector2Array, col: Color, w: float) -> void:
	if poly.size() < 3:
		return
	var closed := poly.duplicate()
	closed.append(poly[0])
	_ci.draw_polyline(closed, col, w, true)


func _shape(poly: PackedVector2Array, fill: Color, line: Color, w: float = 2.0) -> void:
	_fill(poly, fill)
	_outline(poly, line, w)


func _circle(c: Vector2, r: float, col: Color) -> void:
	_ci.draw_circle(c, r, col, true, -1.0, true)


func _ring(c: Vector2, r: float, col: Color, w: float) -> void:
	_ci.draw_arc(c, r, 0.0, TAU, 28, col, w, true)


func _arc(c: Vector2, r: float, a0: float, a1: float, col: Color, w: float) -> void:
	_ci.draw_arc(c, r, a0, a1, 16, col, w, true)


func _seg(a: Vector2, b: Vector2, col: Color, w: float) -> void:
	_ci.draw_line(a, b, col, w, true)


func _pline(pts: PackedVector2Array, col: Color, w: float) -> void:
	_ci.draw_polyline(pts, col, w, true)


## Outlined cloud of circles (bushy brows, frills, lace).
func _cloud(pts: Array, radii: Array, fill: Color, line: Color) -> void:
	for i in pts.size():
		var p: Vector2 = pts[i]
		var r: float = radii[i]
		_circle(p, r + 1.6, line)
	for i in pts.size():
		var p2: Vector2 = pts[i]
		var r2: float = radii[i]
		_circle(p2, r2, fill)


func _star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI * 0.5 + PI * k / 5.0
		var rr := r if k % 2 == 0 else r * 0.5
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	_fill(_round(pts, 1.2), col)


static func _ellipse(c: Vector2, rx: float, ry: float, rot: float = 0.0, n: int = 36) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		out.append(c + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))
	return out


static func _rrect(r: Rect2, rad: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var corners := [
		[r.position + Vector2(r.size.x - rad, rad), -PI * 0.5],
		[r.position + r.size - Vector2(rad, rad), 0.0],
		[r.position + Vector2(rad, r.size.y - rad), PI * 0.5],
		[r.position + Vector2(rad, rad), PI],
	]
	for cdef in corners:
		var cc: Vector2 = cdef[0]
		var a0: float = cdef[1]
		for i in 5:
			var a := a0 + PI * 0.5 * i / 4.0
			out.append(cc + Vector2(cos(a), sin(a)) * rad)
	return out


## Closed (or open) Catmull-Rom curve through the control points.
static func _smooth(pts: Array, closed: bool = true, steps: int = 8) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	var segs := n if closed else n - 1
	for i in segs:
		var p0: Vector2 = pts[(i - 1 + n) % n] if closed else pts[maxi(i - 1, 0)]
		var p1: Vector2 = pts[i]
		var p2: Vector2 = pts[(i + 1) % n]
		var p3: Vector2 = pts[(i + 2) % n] if closed else pts[mini(i + 2, n - 1)]
		for k in steps:
			var t := float(k) / steps
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (p2 - p0) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
					+ (3.0 * p1 - p0 - 3.0 * p2 + p3) * t3))
	if not closed:
		var last: Vector2 = pts[n - 1]
		out.append(last)
	return out


## Turns a centre line into a tapered polygon (w0 -> w1) with a round end cap.
static func _stroke(line: PackedVector2Array, w0: float, w1: float, round_end: bool = true) -> PackedVector2Array:
	var n := line.size()
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var nrm_end := Vector2.UP
	for i in n:
		var t := float(i) / float(n - 1)
		var w := lerpf(w0, w1, t) * 0.5
		var d: Vector2
		if i == 0:
			d = line[1] - line[0]
		elif i == n - 1:
			d = line[i] - line[i - 1]
		else:
			d = line[i + 1] - line[i - 1]
		var nrm := d.normalized().orthogonal()
		nrm_end = nrm
		left.append(line[i] + nrm * w)
		right.append(line[i] - nrm * w)
	var out := left
	if round_end:
		var e := line[n - 1]
		var r := w1 * 0.5
		for k in range(1, 6):
			out.append(e + nrm_end.rotated(PI * k / 6.0) * r)
	right.reverse()
	out.append_array(right)
	return out


## Union of several overlapping polygons; keeps the largest outer outline.
static func _union(polys: Array) -> PackedVector2Array:
	var acc: PackedVector2Array = polys[0]
	for i in range(1, polys.size()):
		var p: PackedVector2Array = polys[i]
		if p.size() < 3:
			continue
		var res := Geometry2D.merge_polygons(acc, p)
		if res.size() > 0:
			acc = _largest(res)
	return acc


static func _largest(polys: Array) -> PackedVector2Array:
	var best := PackedVector2Array()
	var best_a := -1.0
	for p in polys:
		var pp: PackedVector2Array = p
		var a := absf(_area(pp))
		if a > best_a:
			best_a = a
			best = pp
	return best


static func _area(p: PackedVector2Array) -> float:
	var a := 0.0
	for i in p.size():
		var j := (i + 1) % p.size()
		a += p[i].x * p[j].y - p[j].x * p[i].y
	return a * 0.5


## Rounds the corners of a polygon by r.
static func _round(p: PackedVector2Array, r: float) -> PackedVector2Array:
	var inner := Geometry2D.offset_polygon(p, -r)
	if inner.is_empty():
		return p
	var outer := Geometry2D.offset_polygon(_largest(inner), r, Geometry2D.JOIN_ROUND)
	return _largest(outer) if not outer.is_empty() else p


## Jagged edge (bristling fur, a frayed straw brim, a ruffled moustache).
static func _bristle(p: PackedVector2Array, amt: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var c := Vector2.ZERO
	for v in p:
		c += v
	c /= maxf(1.0, p.size())
	for i in p.size():
		var v2: Vector2 = p[i]
		var d := (v2 - c).normalized()
		out.append(v2 + d * (amt if i % 2 == 0 else -amt * 0.4))
	return out


static func _shift(p: PackedVector2Array, d: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v in p:
		out.append(v + d)
	return out


static func _bounds(p: PackedVector2Array) -> Rect2:
	var r := Rect2(p[0], Vector2.ZERO)
	for v in p:
		r = r.expand(v)
	return r


# ======================================================================
# Inner layers
# ======================================================================

## Draws the character (static until a property changes; bob moves the node).
class Painter extends Node2D:
	var paint: Callable

	func _draw() -> void:
		if paint.is_valid():
			paint.call(self)


## Sparkles (freed) and falling motes (haunted), in front of the character.
class FxLayer extends Control:
	var owner_art: CharacterArt

	func _draw() -> void:
		if owner_art != null:
			owner_art._draw_fx(self)

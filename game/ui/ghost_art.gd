class_name GhostArt
extends RefCounted
## Ghosts in the scene (room view, finale ring, ending card, Séance).
## Real art drops in automatically: res://assets/art/characters/<id>_full_<state>.png
## (state "haunted", "freed" or "gold"; Wisp is always wisp_full_freed.png), sized by the
## character's height in the line-up (CharacterArt.HEIGHT). Without it, a placeholder
## round ghost is drawn, and `who` (a speaker / room ghost name) adds that ghost's
## little accessory so the cast can be told apart.

const BODY := Color("e9fbf6")

## Speaker name -> accessory drawn on top of the round ghost.
const ACCESSORY := {
	"The Doorkeeper": "cap",
	"The Cook": "toque",
	"The Scholar": "spectacles",
	"The Musician": "bow_tie",
	"The Child": "hair_bow",
	"The Gardener": "straw_hat",
	"The Lady of the House": "tiara",
}


## Placeholder height (ears to tail) at s = 1, in pixels; sprites match it.
const HEIGHT_PX := 175.0

static var _sprites := {}


## Draws a friendly ghost centred at c. `cat` = Wisp. `state` picks the sprite
## ("haunted" for a room's own ghost, "freed", or "gold" for the Lady's finale).
static func draw(ci: CanvasItem, c: Vector2, s: float = 1.0, cat: bool = false, alpha: float = 1.0,
		who: String = "", state: String = "freed") -> void:
	var id := "wisp" if cat else CharacterArt.id_for_speaker(who)
	var tex := sprite(id, state)
	if tex != null:
		_draw_sprite(ci, tex, id, c, s, alpha, state)
		return
	var body := Color(BODY, alpha)
	var dark := Color(UiTheme.DARK, alpha)
	ci.draw_circle(c, 92 * s, Color(UiTheme.MINT, 0.18 * alpha))
	if cat:
		ci.draw_colored_polygon(_pts(c, s, [Vector2(-60, -40), Vector2(-40, -95), Vector2(-10, -55)]), body)
		ci.draw_colored_polygon(_pts(c, s, [Vector2(60, -40), Vector2(40, -95), Vector2(10, -55)]), body)
	ci.draw_circle(c, 62 * s, body)
	ci.draw_rect(Rect2(c.x - 62 * s, c.y, 124 * s, 60 * s), body)
	for i in 4:
		ci.draw_circle(Vector2(c.x + (-46 + i * 31) * s, c.y + 60 * s), 16 * s, body)
	ci.draw_circle(c + Vector2(-22, -8) * s, 9 * s, dark)
	ci.draw_circle(c + Vector2(22, -8) * s, 9 * s, dark)
	ci.draw_arc(c + Vector2(0, 12) * s, 14 * s, 0.3, PI - 0.3, 12, dark, 4.0 * s)
	if not cat:
		_accessory(ci, c, s, alpha, ACCESSORY.get(who, ""))


## The full-body sprite for a character id and state, or null (falls back to freed,
## then gold -> freed). Wisp never has a haunted sprite.
static func sprite(id: String, state: String = "freed") -> Texture2D:
	if id == "" or (id == "wisp" and state != "freed"):
		state = "freed"
	if id == "":
		return null
	for st in [state, "freed"]:
		var p := CharacterArt.ART_DIR + "%s_full_%s.png" % [id, st]
		if not _sprites.has(p):
			_sprites[p] = load(p) as Texture2D if ResourceLoader.exists(p) else null
		if _sprites[p] != null:
			return _sprites[p]
	return null


static func _draw_sprite(ci: CanvasItem, tex: Texture2D, id: String, c: Vector2, s: float, alpha: float, state: String) -> void:
	# Taller characters stand taller, but squeezed so the Doorkeeper doesn't fill a room.
	var k := 1.0 if id == "wisp" else clampf(sqrt(CharacterArt.HEIGHT.get(id, 2.2) / 2.2), 0.8, 1.15)
	var ts := tex.get_size()
	var h := HEIGHT_PX * s * k
	var d := Vector2(ts.x * h / ts.y, h)
	var glow := CharacterArt.glow_color(id, state == "gold")
	if state == "haunted":
		glow = glow.lerp(Color("5e6b73"), 0.5)
	ci.draw_circle(c, h * 0.55, Color(glow, 0.16 * alpha))
	ci.draw_texture_rect(tex, Rect2(c - d * 0.5 + Vector2(0, -6 * s), d), false, Color(1, 1, 1, alpha))


static func _accessory(ci: CanvasItem, c: Vector2, s: float, alpha: float, kind: String) -> void:
	match kind:
		"cap":   # doorkeeper's peaked cap with a gold band
			var navy := Color(Color("2c3a63"), alpha)
			ci.draw_colored_polygon(_pts(c, s, [Vector2(-44, -50), Vector2(44, -50), Vector2(52, -86), Vector2(-52, -86)]), navy)
			ci.draw_rect(Rect2(c + Vector2(-46, -60) * s, Vector2(92, 10) * s), Color(UiTheme.GOLD, alpha))
			ci.draw_colored_polygon(_pts(c, s, [Vector2(-48, -50), Vector2(30, -50), Vector2(10, -38), Vector2(-40, -40)]), Color(navy.darkened(0.3), alpha))
		"toque":   # cook's puffy chef hat
			var white := Color(Color("ffffff"), alpha)
			ci.draw_rect(Rect2(c + Vector2(-34, -78) * s, Vector2(68, 26) * s), white)
			for x in [-26, 0, 26]:
				ci.draw_circle(c + Vector2(x, -92) * s, 24 * s, white)
			ci.draw_line(c + Vector2(-34, -54) * s, c + Vector2(34, -54) * s, Color(Color("d8d0c8"), alpha), 4 * s)
		"spectacles":   # scholar's round glasses
			var rim := Color(Color("7a5a2e"), alpha)
			ci.draw_arc(c + Vector2(-22, -8) * s, 17 * s, 0, TAU, 20, rim, 4 * s)
			ci.draw_arc(c + Vector2(22, -8) * s, 17 * s, 0, TAU, 20, rim, 4 * s)
			ci.draw_line(c + Vector2(-5, -10) * s, c + Vector2(5, -10) * s, rim, 4 * s)
		"bow_tie":   # musician's bow tie
			var black := Color(Color("2a2030"), alpha)
			ci.draw_colored_polygon(_pts(c, s, [Vector2(0, 40), Vector2(-26, 26), Vector2(-26, 54)]), black)
			ci.draw_colored_polygon(_pts(c, s, [Vector2(0, 40), Vector2(26, 26), Vector2(26, 54)]), black)
			ci.draw_circle(c + Vector2(0, 40) * s, 7 * s, black)
		"hair_bow":   # child's big pink bow
			var pink := Color(Color("f08ab4"), alpha)
			ci.draw_colored_polygon(_pts(c, s, [Vector2(20, -62), Vector2(-8, -84), Vector2(-8, -44)]), pink)
			ci.draw_colored_polygon(_pts(c, s, [Vector2(20, -62), Vector2(48, -84), Vector2(48, -44)]), pink)
			ci.draw_circle(c + Vector2(20, -62) * s, 9 * s, Color(pink.darkened(0.2), alpha))
		"straw_hat":   # gardener's wide straw hat
			var straw := Color(Color("d9b86a"), alpha)
			ci.draw_colored_polygon(_ellipse(c + Vector2(0, -52) * s, Vector2(92, 18) * s), straw)
			ci.draw_colored_polygon(_pts(c, s, [Vector2(-40, -54), Vector2(40, -54), Vector2(30, -92), Vector2(-30, -92)]), straw)
			ci.draw_rect(Rect2(c + Vector2(-38, -66) * s, Vector2(76, 10) * s), Color(Color("6b8f4e"), alpha))
		"tiara":   # the Lady's tiara and pearls
			var gold := Color(UiTheme.GOLD, alpha)
			ci.draw_colored_polygon(_pts(c, s, [Vector2(-34, -54), Vector2(-24, -80), Vector2(-12, -60), Vector2(0, -92),
					Vector2(12, -60), Vector2(24, -80), Vector2(34, -54)]), gold)
			ci.draw_circle(c + Vector2(0, -80) * s, 6 * s, Color(Color("c9b6ff"), alpha))
			for i in 7:
				var a := PI * (0.2 + 0.6 * i / 6.0)
				ci.draw_circle(c + Vector2(cos(a) * 40, 22 + sin(a) * 22) * s, 6 * s, Color(Color("fff8ec"), alpha))


static func _ellipse(center: Vector2, radius: Vector2, n: int = 20) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n:
		var a := TAU * i / n
		out.append(center + Vector2(cos(a) * radius.x, sin(a) * radius.y))
	return out


static func _pts(c: Vector2, s: float, offsets: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for o in offsets:
		out.append(c + o * s)
	return out

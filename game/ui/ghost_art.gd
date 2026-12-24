class_name GhostArt
extends RefCounted
## Placeholder ghost drawing shared by the room view and dialogue portraits.
## Replace with real sprites when art lands (docs/ART_STYLE.md).

const BODY := Color("e9fbf6")


## Draws a round friendly ghost centred at c. `cat` adds ears (Wisp).
static func draw(ci: CanvasItem, c: Vector2, s: float = 1.0, cat: bool = false, alpha: float = 1.0) -> void:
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


static func _pts(c: Vector2, s: float, offsets: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for o in offsets:
		out.append(c + o * s)
	return out

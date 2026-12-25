class_name HobBadge
extends Control
## A room's three hidden Hobs as little icons (docs/MISCHIEFS.md): found ones in
## colour, missing ones faded. A full set gets a gold border and a "Hob-keeper" label. Used on
## the house map cards and the photo album.

const ICON_H := 30.0
const GAP := 34.0
const LABEL_H := 22.0

var kind := "dustling"
var found := 0


static func for_room(room: Dictionary) -> HobBadge:
	var b := HobBadge.new()
	b.kind = str(MansionData.mischief(room).get("kind", "dustling"))
	b.found = MansionData.hobs_found_in(GameState.hobs_found, str(room.id))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.custom_minimum_size = Vector2(GAP * Economy.HOBS_PER_ROOM + 8, ICON_H + 10 + LABEL_H)
	return b


func _draw() -> void:
	var n := Economy.HOBS_PER_ROOM
	var full := found >= n
	var w := GAP * n + 8
	var r := Rect2(Vector2(size.x - w, 0), Vector2(w, ICON_H + 10))
	var back := Rect2(r.position, r.size + Vector2(0, LABEL_H if full else 0.0))
	var box := StyleBoxFlat.new()
	box.bg_color = Color(UiTheme.DARK, 0.7)
	box.set_corner_radius_all(10)
	if full:
		box.border_color = UiTheme.GOLD
		box.set_border_width_all(2)
	draw_style_box(box, back)
	var s := ICON_H / maxf(1.0, MischiefArt.height_px(kind))
	for i in n:
		var feet := Vector2(r.position.x + 4 + GAP * (i + 0.5), r.end.y - 4)
		MischiefArt.draw(self, feet, kind, true, 0.3 * i, 1.0 if i < found else 0.22, s)
	if full:
		draw_string(ThemeDB.fallback_font, Vector2(r.position.x, r.end.y + LABEL_H - 6), "Hob-keeper", HORIZONTAL_ALIGNMENT_CENTER, w, 17, UiTheme.GOLD)

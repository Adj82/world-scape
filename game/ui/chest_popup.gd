class_name ChestPopup
extends RefCounted
## A room chest (Economy.CHEST_COINS, docs/PLAY_FLOW.md): the lid opens with a
## glow, then the coins and, in a room's 100% chest, the freed ghost's memento
## (lore.json). The caller has already paid it (GameState.open_chest).
## draw_chest() is the shared drawing (also the markers on the hub's room bar).

const WOOD := Color("7a4a2c")
const WOOD_DARK := Color("4e2d1b")
const BAND := Color("f4c77b")


static func open(parent: Node, title: String, wisp: String, coins: int, memento: Dictionary = {}) -> ModalPanel:
	var m := ModalPanel.open(parent, title, 1100.0)
	if wisp != "":
		var w := ModalPanel.label("Wisp: " + wisp, 28)
		w.add_theme_color_override("font_color", UiTheme.MINT)
		m.content.add_child(w)
	var view := _ChestView.new()
	view.custom_minimum_size = Vector2(1000, 250)
	m.content.add_child(view)
	var got := ModalPanel.label("+%d coins" % coins, 46)
	got.add_theme_color_override("font_color", UiTheme.GOLD)
	got.modulate.a = 0.0
	m.content.add_child(got)
	var parts: Array[Control] = [got]
	if not memento.is_empty():
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 24)
		var pic := LoreBook.Keepsake.new()
		pic.memento_id = str(memento.get("id", ""))
		pic.custom_minimum_size = Vector2(130, 130)
		row.add_child(pic)
		var col := VBoxContainer.new()
		col.custom_minimum_size.x = 760
		var name_l := ModalPanel.label("A keepsake: %s" % memento.get("name", ""), 34)
		name_l.add_theme_color_override("font_color", UiTheme.GOLD)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(name_l)
		# Only the memory's opening: the whole story is in the journal.
		var first := str(memento.get("memory", "")).get_slice("\n", 0)
		var memory := ModalPanel.label("\"%s…\"" % first.trim_suffix("."), 24)
		memory.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(memory)
		var where := ModalPanel.label("The whole story is in your journal (Map → Journal)", 22)
		where.add_theme_color_override("font_color", UiTheme.MINT)
		where.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(where)
		row.add_child(col)
		row.modulate.a = 0.0
		m.content.add_child(row)
		parts.append(row)
	m.add_button_row([ModalPanel.primary("Lovely!", m.close, Vector2(260, 80))])
	# The lid opens a moment after the popup lands, then the rewards fade in.
	var tw := view.create_tween()
	tw.tween_interval(0.35)
	tw.tween_callback(func():
		Audio.play("reward")
		Audio.play("coin", 1.1, -3.0))
	tw.tween_method(view.set_open, 0.0, 1.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for p in parts:
		tw.tween_property(p, "modulate:a", 1.0, 0.25)
	return m


## A wooden chest with gold bands, centred on c (about 120 x 95 at s = 1).
## open 0..1 swings the lid back; glow lights the inside.
static func draw_chest(ci: CanvasItem, c: Vector2, s: float, open: float = 0.0, glow: float = 0.0) -> void:
	var top := c.y - 8.0 * s
	if glow > 0.0:
		GameBackdrop.glow(ci, Vector2(c.x, top - 6.0 * s), 150.0 * s, Color(BAND, 0.55 * glow))
	# Body.
	var body := Rect2(c.x - 60.0 * s, top, 120.0 * s, 52.0 * s)
	var sb := StyleBoxFlat.new()
	sb.bg_color = WOOD
	sb.border_color = WOOD_DARK
	sb.set_border_width_all(maxi(2, int(3.0 * s)))
	sb.set_corner_radius_all(int(8.0 * s))
	ci.draw_style_box(sb, body)
	for y in [0.38, 0.7]:
		ci.draw_line(Vector2(body.position.x + 6.0 * s, top + body.size.y * y), Vector2(body.end.x - 6.0 * s, top + body.size.y * y), Color(WOOD_DARK, 0.6), maxf(1.0, 2.0 * s))
	for x in [-38.0, 38.0]:
		ci.draw_rect(Rect2(c.x + (x - 6.0) * s, top, 12.0 * s, body.size.y), BAND)
	# Lid: a rounded top hinged at its back edge; opening tips it up and back.
	var lid := PackedVector2Array()
	for k in 17:
		var a := PI * k / 16.0
		lid.append(Vector2(c.x - 60.0 * s * cos(a), top - 34.0 * s * sin(a)))
	var hinge := Vector2(c.x, top - 2.0 * s)
	var lift := Vector2(0, -26.0 * s * open)
	var squash := 1.0 - 0.55 * open   # seen from the front, an open lid looks shorter
	for i in lid.size():
		lid[i] = hinge + Vector2(lid[i].x - hinge.x, (lid[i].y - hinge.y) * squash) + lift
	if open > 0.05:
		# The open mouth of the chest, glowing gold.
		ci.draw_rect(Rect2(c.x - 54.0 * s, top - 2.0 * s, 108.0 * s, 8.0 * s), Color(BAND, 0.4 + 0.6 * glow))
	ci.draw_colored_polygon(lid, WOOD)
	ci.draw_polyline(lid, WOOD_DARK, maxf(1.5, 3.0 * s), true)
	for x in [-38.0, 38.0]:
		var bx: float = c.x + x * s
		var h: float = 34.0 * s * sqrt(maxf(0.0, 1.0 - pow(x / 60.0, 2))) * squash
		ci.draw_line(Vector2(bx, top - 2.0 * s + lift.y), Vector2(bx, top - 2.0 * s - h + lift.y), BAND, 12.0 * s)
	# The lock plate.
	if open < 0.5:
		ci.draw_rect(Rect2(c.x - 9.0 * s, top - 8.0 * s, 18.0 * s, 20.0 * s), BAND)
		ci.draw_circle(Vector2(c.x, top + 1.0 * s), 3.0 * s, WOOD_DARK)


class _ChestView extends Control:
	var _open := 0.0
	var _t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_open(k: float) -> void:
		_open = k
		queue_redraw()

	func _process(delta: float) -> void:
		_t += delta
		if _open > 0.0:
			queue_redraw()

	func _draw() -> void:
		var c := Vector2(size.x / 2.0, size.y * 0.66)
		var glow := clampf(_open, 0.0, 1.0) * (0.85 + 0.15 * sin(_t * 3.0))
		ChestPopup.draw_chest(self, c, 1.9, clampf(_open, 0.0, 1.0), glow)
		# Coins and sparkles rising out of it once open.
		if _open > 0.3:
			for i in 7:
				var ph := fmod(_t * 0.6 + i / 7.0, 1.0)
				var p := c + Vector2((i - 3) * 34.0 + sin(_t * 2.0 + i) * 8.0, -30.0 - ph * 150.0)
				var a := (1.0 - ph) * clampf((_open - 0.3) * 2.0, 0.0, 1.0)
				if i % 2 == 0:
					IconArt.coin(self, p, 15.0 * a + 2.0)
				else:
					IconArt.star(self, p, 9.0 * a + 1.0)

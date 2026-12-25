class_name HouseMap
extends RefCounted
## The house map: every room as a card inside a cross-section of the mansion
## (roof and attic on top, upper floor, ground floor, outdoor rooms in the
## yard beside the house). Rooms sit at their rooms.json "map" [col, row],
## row 0 = attic under the roof. Tap an open room to travel there; locked
## rooms sit under fog. on_pick(room_index) is called after the map closes.
## "Photos" opens the PhotoAlbum on top (before/after photos of restored rooms),
## "Journal" the found pages and keepsakes (LoreBook).
## Everything is placeholder drawing in code (docs/ART_STYLE.md).

const CARD := Vector2(320, 172)
const GAP := 20.0
const PAD := 24.0          # wall thickness around the cards
const ROOF_H := 290.0      # from the top of the upper floor to the roof's peak
const WING_W := 200.0      # faint "future wing" outline left of the house
const YARD_GAP := 70.0     # between the house and the outdoor rooms
const GROUND := 46.0       # grass strip under everything
const TOP := 16.0


static func open(parent: Node, current: int, on_pick: Callable) -> ModalPanel:
	var m := ModalPanel.open(parent, "", 1500.0)
	var canvas := MapCanvas.new()
	m.content.add_child(canvas)
	canvas.build(current, func(i: int):
		m.close()
		on_pick.call(i))
	var photos := ModalPanel.button("Photos", func(): PhotoAlbum.open(parent), Vector2(260, 76))
	photos.disabled = MansionData.rooms_restored(GameState.completed_tasks) == 0
	var unread := LoreBook.unread_count()
	var journal := ModalPanel.button("Journal" + ("  (%d new)" % unread if unread > 0 else ""),
			func(): LoreBook.open(parent), Vector2(320, 76))
	m.add_button_row([photos, journal, ModalPanel.button("Close", m.close, Vector2(260, 76))])
	return m


## The mansion silhouette with one button per room.
class MapCanvas extends Control:
	var rooms: Array = []
	var rects: Array[Rect2] = []
	var house := Rect2()           # the walls of the house (upper + ground floor)
	var yard := Rect2()            # the outdoor area right of the house
	var ground_y := 0.0
	var restored := 0
	var mood := 0.0                # 0 haunted .. 1 fully restored

	func build(current: int, on_pick: Callable) -> void:
		rooms = MansionData.rooms()
		var done := GameState.completed_tasks
		restored = MansionData.rooms_restored(done)
		mood = float(restored) / maxf(1.0, rooms.size())
		_layout()
		for i in rooms.size():
			var unlocked := MansionData.is_room_unlocked(i, done)
			var b := Button.new()
			b.position = rects[i].position
			b.size = rects[i].size
			b.disabled = not unlocked
			if i == current:
				b.add_theme_stylebox_override("normal", UiTheme._box(Color("4a3a63"), UiTheme.MINT, 5))
				b.add_theme_stylebox_override("hover", UiTheme._box(Color("564673"), UiTheme.MINT, 5))
			b.pressed.connect(on_pick.bind(i))
			var card := RoomCard.new()
			card.room = rooms[i]
			card.unlocked = unlocked
			card.current = i == current
			card.progress = MansionData.room_progress(rooms[i], done)
			card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			card.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(card)
			if MansionData.is_room_complete(rooms[i], done):   # the Hobs hidden in it
				var hb := HobBadge.for_room(rooms[i])
				hb.scale = Vector2(0.8, 0.8)
				hb.position = Vector2(b.size.x - hb.custom_minimum_size.x * 0.8 - 6, 6)
				hb.size = hb.custom_minimum_size
				b.add_child(hb)
			add_child(b)

	func _layout() -> void:
		var c_min := 1 << 20
		var c_max := 0
		var r_max := 1
		for room in rooms:
			r_max = maxi(r_max, int(room.map[1]))
			if not room.get("outdoor", false):
				c_min = mini(c_min, int(room.map[0]))
				c_max = maxi(c_max, int(room.map[0]))
		var out_cols := 0
		for room in rooms:
			if room.get("outdoor", false):
				out_cols = maxi(out_cols, int(room.map[0]) - c_max)
		var cols := c_max - c_min + 1
		var house_w := cols * CARD.x + (cols - 1) * GAP + 2 * PAD
		var house_x := WING_W + 40.0
		var floors_h := r_max * CARD.y + (r_max - 1) * GAP + 2 * PAD
		var w := house_x + house_w + (YARD_GAP + out_cols * (CARD.x + GAP) if out_cols > 0 else 0.0) + 20.0
		var h := TOP + ROOF_H + floors_h + GROUND
		custom_minimum_size = Vector2(w, h)
		ground_y = h - GROUND
		house = Rect2(house_x, ground_y - floors_h, house_w, floors_h)
		yard = Rect2(house.end.x, house.position.y, w - house.end.x, floors_h)
		rects.clear()
		for room in rooms:
			var c := int(room.map[0])
			var r := int(room.map[1])
			var x: float
			if c > c_max:
				x = house.end.x + YARD_GAP + (c - c_max - 1) * (CARD.x + GAP)
			else:
				x = house_x + PAD + (c - c_min) * (CARD.x + GAP)
			var y: float
			if r == 0:   # under the roof
				y = house.position.y - 16.0 - CARD.y
			else:
				y = ground_y - PAD - (r_max - r + 1) * CARD.y - (r_max - r) * GAP
			rects.append(Rect2(Vector2(x, y), CARD))

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var wall := Color("2e2838").lerp(Color("7a5644"), mood)
		var roof := Color("2a2236").lerp(Color("8a3c32"), mood)
		var trim := Color(UiTheme.GOLD, 0.35 + 0.5 * mood)

		# Moon (haunted) or warm sun (restored) in the sky.
		var sky_spot := Vector2(house.end.x + 150, TOP + 60)
		draw_circle(sky_spot, 40, Color("f3ecd2", 0.8 * (1.0 - mood)))
		draw_circle(sky_spot, 40, Color("ffd88a", 0.9 * mood))

		# Ground.
		draw_rect(Rect2(0, ground_y, size.x, GROUND), Color("2f3a2a").lerp(Color("4f7a3a"), mood))

		# Future wing: a faint dashed outline.
		var wing := Rect2(20, house.position.y + CARD.y * 0.6, WING_W, ground_y - house.position.y - CARD.y * 0.6)
		var dash := Color(1, 1, 1, 0.3)
		_dashed_rect(wing, dash)
		draw_dashed_line(Vector2(wing.position.x - 10, wing.position.y), Vector2(wing.get_center().x, wing.position.y - 70), dash, 3.0, 14.0)
		draw_dashed_line(Vector2(wing.get_center().x, wing.position.y - 70), Vector2(wing.end.x + 10, wing.position.y), dash, 3.0, 14.0)
		draw_string(font, Vector2(wing.position.x, wing.get_center().y - 6), "Future wing", HORIZONTAL_ALIGNMENT_CENTER, wing.size.x, 24, Color(1, 1, 1, 0.4))
		draw_string(font, Vector2(wing.position.x, wing.get_center().y + 22), "coming soon", HORIZONTAL_ALIGNMENT_CENTER, wing.size.x, 20, Color(1, 1, 1, 0.3))

		# Chimney (behind the roof), roof, house walls.
		var eave_l := Vector2(house.position.x - 40, house.position.y)
		var eave_r := Vector2(house.end.x + 40, house.position.y)
		var peak := Vector2(house.get_center().x, house.position.y - ROOF_H)
		var chim_x := peak.x + (eave_r.x - peak.x) * 0.55
		var chim_base := peak.y + (eave_r.y - peak.y) * 0.55
		draw_rect(Rect2(chim_x, chim_base - 110, 46, 120), wall.darkened(0.15))
		draw_rect(Rect2(chim_x - 6, chim_base - 122, 58, 16), wall.darkened(0.3))
		if mood >= 1.0:   # a cozy curl of smoke once everything is restored
			for k in 3:
				draw_circle(Vector2(chim_x + 23 + k * 14, chim_base - 140 - k * 26), 12 + k * 4, Color(1, 1, 1, 0.25))
		draw_colored_polygon(PackedVector2Array([eave_l, peak, eave_r]), roof)
		draw_polyline(PackedVector2Array([eave_l, peak, eave_r]), trim, 5.0)
		draw_rect(house, wall)
		draw_rect(house, trim, false, 4.0)
		# Floor line between storeys.
		var mid_y := house.position.y + PAD + CARD.y + GAP * 0.5
		draw_line(Vector2(house.position.x, mid_y), Vector2(house.end.x, mid_y), wall.darkened(0.35), 6.0)
		# Front steps under the middle of the ground floor.
		var door_x := house.get_center().x
		draw_colored_polygon(PackedVector2Array([Vector2(door_x - 80, ground_y), Vector2(door_x + 80, ground_y),
				Vector2(door_x + 100, ground_y + 22), Vector2(door_x - 100, ground_y + 22)]), Color("6a6070").lerp(Color("b8a88a"), mood))

		# The yard: picket fence and a round tree.
		if yard.size.x > YARD_GAP:
			var fence := Color("4a4252").lerp(Color("e8dcc0"), mood)
			var fy := ground_y - 36
			draw_line(Vector2(yard.position.x + 8, fy + 10), Vector2(yard.end.x - 8, fy + 10), fence, 4.0)
			draw_line(Vector2(yard.position.x + 8, fy + 26), Vector2(yard.end.x - 8, fy + 26), fence, 4.0)
			var x := yard.position.x + 12
			while x < yard.end.x - 8:
				draw_rect(Rect2(x, fy, 8, 36), fence)
				x += 24
			var tree := Vector2(yard.get_center().x + 60, yard.position.y + 20)
			draw_rect(Rect2(tree.x - 10, tree.y, 20, 140), Color("4a3428"))
			draw_circle(tree, 80, Color("3c3a4c").lerp(Color("4f7a3a"), mood))
			draw_circle(tree + Vector2(-60, 26), 56, Color("3c3a4c").lerp(Color("5f8a45"), mood))

		# Title.
		draw_string(font, Vector2(20, TOP + 40), "The mansion", HORIZONTAL_ALIGNMENT_LEFT, -1, 44, UiTheme.GOLD)
		var status := "Fully restored!" if restored >= rooms.size() else "%d of %d rooms restored" % [restored, rooms.size()]
		draw_string(font, Vector2(20, TOP + 78), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UiTheme.MINT)

	func _dashed_rect(r: Rect2, col: Color) -> void:
		var pts := [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position]
		for k in 4:
			draw_dashed_line(pts[k], pts[k + 1], col, 3.0, 14.0)


## A tiny isometric picture of a room for the map, tinted by progress.
class RoomCard extends Control:
	var room: Dictionary
	var unlocked := true
	var current := false
	var progress := 0.0

	func _draw() -> void:
		var W: float = room.size[0]
		var D: float = room.size[1]
		var H: float = room.get("wall_height", 4.5)
		var outdoor: bool = room.get("outdoor", false)
		if outdoor:
			H = RoomView.HEDGE_H
		var floor := Iso.poly([Vector3(0, 0, 0), Vector3(W, 0, 0), Vector3(W, D, 0), Vector3(0, D, 0)])
		var rwall := Iso.poly([Vector3(0, 0, 0), Vector3(W, 0, 0), Vector3(W, 0, H), Vector3(0, 0, H)])
		var lwall := Iso.poly([Vector3(0, 0, 0), Vector3(0, D, 0), Vector3(0, D, H), Vector3(0, 0, H)])
		var all := PackedVector2Array()
		all.append_array(floor)
		all.append_array(Iso.poly([Vector3(0, 0, 4.5), Vector3(W, 0, 4.5), Vector3(0, D, 4.5)]))   # same scale for every card
		var b := Iso.bounds(all)
		var area := Rect2(Vector2(14, 8), size - Vector2(28, 66))
		var s := minf(area.size.x / b.size.x, area.size.y / b.size.y)
		var off := area.get_center() - b.get_center() * s
		var xf := Transform2D(0.0, Vector2(s, s), 0.0, off)
		var wall: Color
		var flr: Color
		if outdoor:
			wall = RoomView.HEDGE_HAUNTED.lerp(RoomView.HEDGE, progress)
			flr = RoomView.GRASS_DEAD.lerp(RoomView.GRASS, progress)
		else:
			wall = RoomView.HAUNTED_WALL.lerp(RoomView.RESTORED_WALL, progress)
			flr = RoomView.HAUNTED_FLOOR.lerp(RoomView.CLEAN_FLOOR, progress)
		draw_colored_polygon(xf * floor, flr)
		draw_colored_polygon(xf * rwall, wall)
		draw_colored_polygon(xf * lwall, wall.darkened(0.18))
		if progress >= 1.0:   # warm window glow on restored rooms
			draw_colored_polygon(xf * Iso.poly([Vector3(W * 0.4, 0, H * 0.35), Vector3(W * 0.6, 0, H * 0.35),
					Vector3(W * 0.6, 0, H * 0.75), Vector3(W * 0.4, 0, H * 0.75)]), Color(UiTheme.GOLD, 0.8))
		if not unlocked:
			var fog := Color(0.55, 0.5, 0.7, 0.55)
			for poly in [floor, rwall, lwall]:
				draw_colored_polygon(xf * poly, fog)
		var font := ThemeDB.fallback_font
		var status := "Locked" if not unlocked else ("Restored!" if progress >= 1.0 else "%d%% restored" % roundi(progress * 100.0))
		if current:
			status = "You are here · " + status
		draw_string(font, Vector2(0, size.y - 34), room.name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, UiTheme.GOLD)
		draw_string(font, Vector2(0, size.y - 9), status, HORIZONTAL_ALIGNMENT_CENTER, size.x, 19, UiTheme.MINT if unlocked else Color(1, 1, 1, 0.6))

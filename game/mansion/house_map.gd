class_name HouseMap
extends RefCounted
## Zoomed-out map of the whole mansion (rooms placed by their "map" [col, row],
## row 0 = top floor). Tap a room to travel there; locked rooms sit under fog.
## on_pick(room_index) is called after the map closes.


static func open(parent: Node, current: int, on_pick: Callable) -> ModalPanel:
	var m := ModalPanel.open(parent, "The mansion", 1400.0)
	var rooms := MansionData.rooms()
	var cols := 1
	var rows := 1
	var by_spot := {}
	for i in rooms.size():
		var spot := Vector2i(int(rooms[i].map[0]), int(rooms[i].map[1]))
		by_spot[spot] = i
		cols = maxi(cols, spot.x + 1)
		rows = maxi(rows, spot.y + 1)

	var grid := GridContainer.new()
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 24)
	var center := CenterContainer.new()
	center.add_child(grid)
	m.content.add_child(center)

	var done := GameState.completed_tasks
	var shown_soon := false
	for r in rows:
		for c in cols:
			var spot := Vector2i(c, r)
			if by_spot.has(spot):
				var i: int = by_spot[spot]
				var unlocked := MansionData.is_room_unlocked(i, done)
				var b := Button.new()
				b.custom_minimum_size = Vector2(520, 300)
				b.disabled = not unlocked
				if i == current:
					b.add_theme_stylebox_override("normal", UiTheme._box(Color("4a3a63"), UiTheme.MINT, 5))
				b.pressed.connect(func():
					m.close()
					on_pick.call(i))
				var card := RoomCard.new()
				card.room = rooms[i]
				card.unlocked = unlocked
				card.progress = MansionData.room_progress(rooms[i], done)
				card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				card.mouse_filter = Control.MOUSE_FILTER_IGNORE
				b.add_child(card)
				grid.add_child(b)
			elif not shown_soon:
				shown_soon = true
				var soon := ModalPanel.label("More rooms\ncoming soon…", 30)
				soon.custom_minimum_size = Vector2(520, 300)
				soon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				soon.modulate.a = 0.55
				grid.add_child(soon)
			else:
				var gap := Control.new()
				gap.custom_minimum_size = Vector2(520, 300)
				grid.add_child(gap)
	m.add_button_row([ModalPanel.button("Close", m.close)])
	return m


## A tiny isometric picture of a room for the map, tinted by progress.
class RoomCard extends Control:
	var room: Dictionary
	var unlocked := true
	var progress := 0.0

	func _draw() -> void:
		var W: float = room.size[0]
		var D: float = room.size[1]
		var H: float = room.get("wall_height", 4.5)
		var floor := Iso.poly([Vector3(0, 0, 0), Vector3(W, 0, 0), Vector3(W, D, 0), Vector3(0, D, 0)])
		var rwall := Iso.poly([Vector3(0, 0, 0), Vector3(W, 0, 0), Vector3(W, 0, H), Vector3(0, 0, H)])
		var lwall := Iso.poly([Vector3(0, 0, 0), Vector3(0, D, 0), Vector3(0, D, H), Vector3(0, 0, H)])
		var all := PackedVector2Array()
		all.append_array(floor)
		all.append_array(rwall)
		all.append_array(lwall)
		var b := Iso.bounds(all)
		var area := Rect2(Vector2(20, 14), size - Vector2(40, 90))
		var s := minf(area.size.x / b.size.x, area.size.y / b.size.y)
		var off := area.get_center() - b.get_center() * s
		var xf := Transform2D(0.0, Vector2(s, s), 0.0, off)
		var wall := RoomView.HAUNTED_WALL.lerp(RoomView.RESTORED_WALL, progress)
		var flr := RoomView.HAUNTED_FLOOR.lerp(RoomView.CLEAN_FLOOR, progress)
		draw_colored_polygon(xf * floor, flr)
		draw_colored_polygon(xf * rwall, wall)
		draw_colored_polygon(xf * lwall, wall.darkened(0.18))
		if not unlocked:
			var fog := Color(0.55, 0.5, 0.7, 0.55)
			for poly in [floor, rwall, lwall]:
				draw_colored_polygon(xf * poly, fog)
		var font := ThemeDB.fallback_font
		var status := "Locked" if not unlocked else ("Restored!" if progress >= 1.0 else "%d%% restored" % roundi(progress * 100.0))
		draw_string(font, Vector2(0, size.y - 46), room.name, HORIZONTAL_ALIGNMENT_CENTER, size.x, 32, UiTheme.GOLD)
		draw_string(font, Vector2(0, size.y - 14), status, HORIZONTAL_ALIGNMENT_CENTER, size.x, 24, UiTheme.MINT if unlocked else Color(1, 1, 1, 0.6))

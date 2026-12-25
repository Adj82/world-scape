class_name PhotoAlbum
extends RefCounted
## The photo album (the living house). card() shows one room before and
## after, side by side as two old prints; it opens with a camera flash when a
## room is freed. open() lists every restored room and is reached from the
## Map. The pictures come from RoomPhoto and fill in once they're drawn.

const PAPER := Color("efe6d2")
const INK := Color("4a3b2e")
const PICTURE := Vector2(640, 400)
const THUMB := Vector2(300, 188)


## Await the returned panel's `closed`.
static func card(parent: Node, room_index: int, flash: bool = false) -> ModalPanel:
	var room: Dictionary = MansionData.rooms()[room_index]
	var m := ModalPanel.open(parent, "%s: before and after" % room.name, 1500.0)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 56)
	m.content.add_child(row)
	var before := _print("Before", PICTURE, -2.5)
	var after := _print("After", PICTURE, 2.0)
	before.picture.material = RoomPhoto.sepia()
	row.add_child(before.frame)
	row.add_child(after.frame)
	var note := ModalPanel.label("Wisp keeps these in the album: open the Map, then Photos.", 24)
	note.add_theme_color_override("font_color", UiTheme.MINT)
	m.content.add_child(note)
	m.add_button_row([ModalPanel.button("Lovely!", m.close)])
	if flash:
		_flash(parent)
	_fill(parent.get_tree().root, [[room_index, false, before.picture, Vector2i(RoomPhoto.SIZE)],
			[room_index, true, after.picture, Vector2i(RoomPhoto.SIZE)]])
	return m


## Every room: restored ones show their "after" photo and open their card.
static func open(parent: Node) -> ModalPanel:
	var m := ModalPanel.open(parent, "Photo album", 1500.0)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 26)
	m.content.add_child(grid)
	var rooms := MansionData.rooms()
	var jobs := []
	for i in rooms.size():
		var restored := MansionData.is_room_complete(rooms[i], GameState.completed_tasks)
		var b := Button.new()
		b.custom_minimum_size = THUMB + Vector2(36, 82)
		b.disabled = not restored
		var p := _print(rooms[i].name if restored else "Not restored yet", THUMB, 0.0, 22)
		p.frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		center.add_child(p.frame)
		b.add_child(center)
		if restored:
			var hb := HobBadge.for_room(rooms[i])   # the Hobs page: found ones in colour
			hb.position = Vector2(b.custom_minimum_size.x - hb.custom_minimum_size.x - 4, 2)
			hb.size = hb.custom_minimum_size
			b.add_child(hb)
			b.pressed.connect(func(): card(parent, i))
			jobs.append([i, true, p.picture, Vector2i(RoomPhoto.THUMB)])
		else:
			p.frame.modulate.a = 0.45
		grid.add_child(b)
	m.add_button_row([ModalPanel.button("Close", m.close)])
	_fill(parent.get_tree().root, jobs)
	return m


## A print: a picture on cream paper with a caption, tilted a little.
static func _print(caption: String, picture_size: Vector2, angle: float, font: int = 30) -> Dictionary:
	var frame := PanelContainer.new()
	var paper := StyleBoxFlat.new()
	paper.bg_color = PAPER
	paper.set_content_margin_all(16)
	paper.content_margin_bottom = 10
	paper.set_corner_radius_all(4)
	paper.shadow_color = Color(0, 0, 0, 0.45)
	paper.shadow_size = 10
	paper.shadow_offset = Vector2(4, 6)
	frame.add_theme_stylebox_override("panel", paper)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(box)
	var picture := TextureRect.new()
	picture.custom_minimum_size = picture_size
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var blank := StyleBoxFlat.new()   # shown until the photo is ready
	blank.bg_color = Color("2a2233")
	var holder := PanelContainer.new()
	holder.add_theme_stylebox_override("panel", blank)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(picture)
	box.add_child(holder)
	var l := ModalPanel.label(caption, font)
	l.add_theme_color_override("font_color", INK)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)
	if angle == 0.0:
		return {"frame": frame, "picture": picture}
	# Containers reset rotation, so a tilted print sits in a plain Control that takes its size.
	var tilt := Control.new()
	tilt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tilt.add_child(frame)
	frame.rotation_degrees = angle
	frame.resized.connect(func():
		frame.pivot_offset = frame.size / 2.0
		tilt.custom_minimum_size = frame.size)
	return {"frame": tilt, "picture": picture}


## Takes the photos one after another: [room index, restored, TextureRect, size].
static func _fill(host: Node, jobs: Array) -> void:
	for job in jobs:
		var tex: Texture2D = await RoomPhoto.take(host, job[0], job[1], job[3])
		var rect: TextureRect = job[2]
		if is_instance_valid(rect):
			rect.texture = tex


## Wisp's camera: a white flash and a click.
static func _flash(parent: Node) -> void:
	Audio.play("shutter")
	var white := ColorRect.new()
	white.color = Color(1, 1, 1, 0.85)
	white.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(white)
	var tw := white.create_tween()
	tw.tween_property(white, "color:a", 0.0, 0.45)
	tw.tween_callback(white.queue_free)

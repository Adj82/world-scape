class_name LoreBook
extends RefCounted
## The journal (docs/LORE.md, lore.json), opened from the house map: the
## ghosts' keepsakes (one per freed ghost, from each room's 100% chest) and the
## 24 found pages, grouped by room. Nothing new is saved: a page is found once
## its repair is done, a keepsake once its room is restored; read_<id> flags
## only clear the "new" marks. Locked entries never spoil which repair holds them.

const SEALED := "page_pip_letter"   # shows as a sealed envelope until it's found


## Pages found but not read yet (for the Map's Journal button).
static func unread_count() -> int:
	var n := 0
	for p in MansionData.pages():
		if MansionData.page_owned(p, GameState.completed_tasks) and not GameState.has_flag("read_" + str(p.id)):
			n += 1
	for mm in MansionData.mementos():
		if MansionData.memento_owned(mm, GameState.completed_tasks) and not GameState.has_flag("read_" + str(mm.id)):
			n += 1
	return n


static func open(parent: Node) -> ModalPanel:
	var done := GameState.completed_tasks
	var m := ModalPanel.open(parent, "Journal", 1560.0)
	var found_pages := MansionData.pages().filter(func(p): return MansionData.page_owned(p, done)).size()
	var found_keep := MansionData.mementos().filter(func(x): return MansionData.memento_owned(x, done)).size()
	var count := ModalPanel.label("Keepsakes %d / %d      Pages %d / %d" % [found_keep, MansionData.mementos().size(),
			found_pages, MansionData.pages().size()], 28)
	count.add_theme_color_override("font_color", UiTheme.MINT)
	m.content.add_child(count)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1480, 640)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	m.content.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 16)
	scroll.add_child(list)

	list.add_child(_heading("Keepsakes"))
	var keeps := HBoxContainer.new()
	keeps.alignment = BoxContainer.ALIGNMENT_CENTER
	keeps.add_theme_constant_override("separation", 14)
	list.add_child(keeps)
	for mm in MansionData.mementos():
		keeps.add_child(_keepsake_card(parent, mm, done, m))

	for room in MansionData.rooms():
		var room_pages := MansionData.pages().filter(func(p): return p.room == room.id)
		if room_pages.is_empty():
			continue
		list.add_child(_heading(str(room.name)))
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 14)
		grid.add_theme_constant_override("v_separation", 12)
		list.add_child(grid)
		for p in room_pages:
			grid.add_child(_page_button(parent, p, room, done, m))

	m.add_button_row([ModalPanel.button("Close", m.close, Vector2(260, 76))])
	return m


static func _heading(text: String) -> Label:
	var l := ModalPanel.label(text, 32)
	l.add_theme_color_override("font_color", UiTheme.GOLD)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	return l


static func _page_button(parent: Node, p: Dictionary, room: Dictionary, done: Dictionary, book: ModalPanel) -> Button:
	var owned := MansionData.page_owned(p, done)
	var text := str(p.title)
	if not owned:
		text = "Sealed: \"For the ballroom\"" if p.id == SEALED else "A page is hidden somewhere in the %s…" % room.name
	elif not GameState.has_flag("read_" + str(p.id)):
		text = "NEW  " + text
	var b := ModalPanel.button(text, func():
		book.close()
		await PagePopup.open(parent, p).closed
		LoreBook.open(parent), Vector2(480, 76))
	b.add_theme_font_size_override("font_size", 22)
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.disabled = not owned
	return b


static func _keepsake_card(parent: Node, mm: Dictionary, done: Dictionary, book: ModalPanel) -> Button:
	var owned := MansionData.memento_owned(mm, done)
	var b := ModalPanel.button("", func():
		book.close()
		await _memory(parent, mm).closed
		LoreBook.open(parent), Vector2(196, 262))
	b.disabled = not owned
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	var pic := Keepsake.new()
	pic.memento_id = str(mm.id)
	pic.locked = not owned
	pic.custom_minimum_size = Vector2(196, 104)
	box.add_child(pic)
	var name_l := ModalPanel.label(str(mm.name) if owned else "???", 20)
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if owned and not GameState.has_flag("read_" + str(mm.id)):
		name_l.text = "NEW  " + name_l.text
		name_l.add_theme_color_override("font_color", UiTheme.GOLD)
	box.add_child(name_l)
	var who := ModalPanel.label(str(mm.ghost), 18)
	who.add_theme_color_override("font_color", Color("9d8fc0"))
	who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(who)
	return b


## A keepsake's memory, in its ghost's words.
static func _memory(parent: Node, mm: Dictionary) -> ModalPanel:
	GameState.set_flag("read_" + str(mm.id))
	var m := ModalPanel.open(parent, str(mm.name), 1100.0)
	var pic := Keepsake.new()
	pic.memento_id = str(mm.id)
	pic.custom_minimum_size = Vector2(1000, 170)
	m.content.add_child(pic)
	var who := ModalPanel.label(str(mm.ghost), 28)
	who.add_theme_color_override("font_color", UiTheme.MINT)
	m.content.add_child(who)
	m.content.add_child(ModalPanel.label("\"%s\"" % mm.memory, 28))
	m.add_button_row([ModalPanel.button("Back", m.close, Vector2(260, 76))])
	return m


## A keepsake's picture: assets/art/album/<id>.png when painted, otherwise a
## glowing gold token. Locked = a dim silhouette.
class Keepsake extends Control:
	var memento_id := ""
	var locked := false
	var _t := 0.0
	var _tex: Texture2D

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var path := "res://assets/art/album/%s.png" % memento_id
		if ResourceLoader.exists(path):
			_tex = load(path)

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) * 0.4
		if locked:
			draw_circle(c, r * 0.8, Color(1, 1, 1, 0.08))
			draw_arc(c, r * 0.8, 0.0, TAU, 40, Color(1, 1, 1, 0.18), 3.0, true)
			return
		GameBackdrop.glow(self, c, r * 2.0, Color(UiTheme.GOLD, 0.3 + 0.08 * sin(_t * 2.0)))
		if _tex:
			var s := _tex.get_size()
			var k := (r * 2.0) / maxf(s.x, s.y)
			draw_texture_rect(_tex, Rect2(c - s * k / 2.0, s * k), false)
			return
		draw_circle(c, r * 0.78, Color("8a6a3a"))
		draw_circle(c, r * 0.68, UiTheme.GOLD)
		draw_arc(c, r * 0.55, 0.0, TAU, 40, Color("fff3d0", 0.8), 2.0, true)
		IconArt.star(self, c, r * 0.35)

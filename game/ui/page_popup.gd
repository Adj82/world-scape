class_name PagePopup
extends RefCounted
## A found page (lore.json "pages", docs/LORE.md): a letter, note or diary page
## on cream paper with dark ink. Opened when the repair that uncovers it is
## done (mansion_view), and again from the journal (LoreBook). Reading one sets
## the flag read_<id>, which clears its "new" mark in the journal.

const PAPER := Color("f6eedc")
const PAPER_EDGE := Color("d9c7a3")
const INK := Color("3a2c3f")
const FADED := Color("7d6a5a")
const WISP := Color("6b4f8c")



## wisp = her line before the page ("" for none).
static func open(parent: Node, page: Dictionary, wisp: String = "") -> ModalPanel:
	Audio.play("page")
	var m := ModalPanel.open(parent, "", 1120.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = PAPER
	sb.border_color = PAPER_EDGE
	sb.set_border_width_all(6)
	sb.set_corner_radius_all(10)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 18
	sb.content_margin_left = 70
	sb.content_margin_right = 70
	sb.content_margin_top = 44
	sb.content_margin_bottom = 40
	m.set_panel_style(sb)
	m.content.add_theme_constant_override("separation", 14)

	if wisp != "":
		m.content.add_child(_line("Wisp: " + wisp, 26, WISP))
	m.content.add_child(_line(str(MansionData.PAGE_KINDS.get(str(page.get("kind", "")), "A page")).to_upper(), 22, FADED))
	m.content.add_child(_line(str(page.get("title", "")), 38, INK))
	var parts := PackedStringArray()
	for k in ["from", "date"]:
		if page.get(k) != null and str(page.get(k)) != "":
			parts.append(str(page[k]))
	var by := "  ·  ".join(parts)
	if by != "":
		m.content.add_child(_line(by, 24, FADED))

	var text := _line(str(page.get("text", "")), 29, INK)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text.custom_minimum_size.x = 960
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(980, 470)
	scroll.add_child(text)
	m.content.add_child(scroll)

	m.add_button_row([ModalPanel.primary("Keep it", m.close, Vector2(260, 80))])
	GameState.set_flag("read_" + str(page.get("id", "")))
	return m


static func _line(text: String, size: int, col: Color) -> Label:
	var l := ModalPanel.label(text, size)
	l.add_theme_color_override("font_color", col)
	return l

class_name InfoPanel
extends RefCounted
## The soft dark panel behind a mini-game's info column (title, rules, lives),
## so the text stays readable over the drawn backdrops.


static func style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(UiTheme.DARK, 0.62)
	s.border_color = Color(UiTheme.GOLD, 0.18)
	s.set_border_width_all(2)
	s.set_corner_radius_all(24)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 14
	s.content_margin_bottom = 18
	return s

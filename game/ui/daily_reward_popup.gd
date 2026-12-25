class_name DailyRewardPopup
extends RefCounted
## Daily gift (GDD §6): a row of 7 coin gifts with today's highlighted and a
## Claim button. Coins only: stars are never given away.
##
## Call it when the mansion opens (awaitable; returns at once when there is
## nothing to claim today):
##   await DailyRewardPopup.maybe_show(self)

const CARD_SIZE := Vector2(176, 236)


static func maybe_show(parent: Node) -> void:
	var st: Dictionary = GameState.daily_gift_status()
	if not st.can_claim:
		return
	var rewards: Array = Economy.DAILY_GIFT_COINS
	var slot: int = st.slot

	var m := ModalPanel.open(parent, "Daily gift", 1460.0)
	# [DECIDE] Wisp's line is placeholder copy.
	var line := ModalPanel.label("Wisp found coins under the floorboards! Come back every day for a bigger gift.", 30)
	m.content.add_child(line)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	m.content.add_child(row)
	var cards: Array[DayCard] = []
	for i in rewards.size():
		var card := DayCard.new()
		card.day = i + 1
		card.coins = int(rewards[i])
		card.big = i == rewards.size() - 1
		card.claimed = i < slot
		card.today = i == slot
		row.add_child(card)
		cards.append(card)

	var state := {"claimed": false}
	var btn := ModalPanel.primary("Claim  +%d coins" % st.coins, func(): pass, Vector2(440, 92))
	btn.pressed.connect(func():
		if state.claimed:
			m.close()
			return
		state.claimed = true
		var got := GameState.claim_daily_gift()
		if got > 0:
			Audio.play("daily")
			Audio.vibrate(60)
			cards[slot].claimed = true
			cards[slot].pop()
			line.text = "+%d coins! See you tomorrow." % got
		else:
			line.text = "Already claimed today. See you tomorrow!"
		btn.text = "Lovely!")
	m.add_button_row([btn])
	await m.closed


## One day of the calendar, drawn in code (placeholder until real art).
class DayCard extends Control:
	var day := 1
	var coins := 0
	var big := false        # the last day: a bigger pile
	var claimed := false:
		set(v):
			claimed = v
			queue_redraw()
	var today := false
	var _bounce := 1.0:
		set(v):
			_bounce = v
			queue_redraw()

	func _init() -> void:
		custom_minimum_size = DailyRewardPopup.CARD_SIZE
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func pop() -> void:
		var t := create_tween()
		t.tween_property(self, "_bounce", 1.15, 0.12)
		t.tween_property(self, "_bounce", 1.0, 0.2)

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var bg := Color("3a2d4f") if today else Color("231a30")
		var border := UiTheme.GOLD if today else Color("4a3a63")
		_round_rect(r, bg, border, 5 if today else 3)

		var font := get_theme_default_font()
		var fs := 28
		var title := "Day %d" % day
		var title_col := UiTheme.GOLD if today else UiTheme.TEXT
		draw_string(font, Vector2(0, 44), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, title_col)

		var c := Vector2(size.x / 2.0, size.y * 0.5)
		var s := _bounce * (1.2 if big else 1.0)
		if big:
			_coin(c + Vector2(-26, 10) * s, 26 * s)
			_coin(c + Vector2(26, 10) * s, 26 * s)
			_coin(c + Vector2(0, -16) * s, 30 * s)
		else:
			_coin(c, 32 * s)

		var amount := "%d" % coins
		draw_string(font, Vector2(0, size.y - 30), amount, HORIZONTAL_ALIGNMENT_CENTER, size.x, 32, UiTheme.TEXT)

		if claimed:
			_round_rect(r, Color(0.06, 0.04, 0.09, 0.55), Color(0, 0, 0, 0), 0)
			var k := c + Vector2(0, 4)
			draw_polyline(PackedVector2Array([k + Vector2(-30, 0), k + Vector2(-8, 22), k + Vector2(34, -24)]),
					UiTheme.MINT, 10.0, true)

	func _coin(p: Vector2, radius: float) -> void:
		draw_circle(p, radius, Color("b8873b"))
		draw_circle(p, radius * 0.82, UiTheme.GOLD)
		draw_circle(p + Vector2(-radius * 0.25, -radius * 0.25), radius * 0.22, Color("fff1cc"))

	func _round_rect(r: Rect2, col: Color, border: Color, border_w: int) -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.border_color = border
		sb.set_border_width_all(border_w)
		sb.set_corner_radius_all(18)
		draw_style_box(sb, r)

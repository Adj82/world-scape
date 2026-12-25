class_name ResultPopup
extends RefCounted
## Result popup shown over a mini-game when a level ends (GDD §8.7).
## After a win it offers "×2 coins" for a rewarded ad (placement "double_coins"),
## once per result. The button is hidden when no ad is ready.
## The loop of these games is level, star, repair: when the player can now
## afford a repair, "Mansion" becomes the gold button and says so; otherwise
## "Next level" stays the main action.


static func show_for(parent: Node, result: MiniGameResult, game_name: String) -> ModalPanel:
	var title := "Level %d complete!" % result.level if result.won \
			else "Level %d not completed" % result.level
	var m := ModalPanel.open(parent, title)
	m.content.add_child(ModalPanel.label(game_name, 32))

	if result.won:
		Audio.play("coin")
		if result.perfect:
			var p := ModalPanel.label("Perfect!", 40)
			p.add_theme_color_override("font_color", UiTheme.MINT)
			m.content.add_child(p)
		var rewards := ModalPanel.label(_rewards_text(result.stars, result.coins), 48)
		m.content.add_child(rewards)
		var streak := _streak_text(result)
		if streak != "":
			var sl := ModalPanel.label(streak, 28)
			sl.add_theme_color_override("font_color", UiTheme.GOLD)
			m.content.add_child(sl)
		if result.haunted:
			var h := ModalPanel.label("Haunted level: coins ×%d!" % Economy.HAUNTED_COIN_MULTIPLIER, 28)
			h.add_theme_color_override("font_color", UiTheme.MINT)
			m.content.add_child(h)
		if GameState.has_flag("game_complete"):
			# [DECIDE] After the finale, stars wait for the next wing (CONTENT_PLAN.md §2.6).
			var saved := ModalPanel.label("Your stars are saved for the new wing!", 26)
			saved.add_theme_color_override("font_color", UiTheme.MINT)
			m.content.add_child(saved)
		_add_double_coins(m, result, rewards)

	var repair := result.won and not MansionData.affordable_now(GameState.completed_tasks, GameState.stars).is_empty()
	if repair:
		var l := ModalPanel.label("You can restore something now!", 30)
		l.add_theme_color_override("font_color", UiTheme.MINT)
		m.content.add_child(l)
	var again := "Next level" if result.won else "Try again"
	var go_home := ModalPanel.primary("Mansion", SceneRouter.go_to_hub) if repair \
			else ModalPanel.button("Mansion", SceneRouter.go_to_hub)
	var replay := ModalPanel.button(again, SceneRouter.start_minigame.bind(result.game_id)) if repair \
			else ModalPanel.primary(again, SceneRouter.start_minigame.bind(result.game_id))
	m.add_button_row([go_home, replay])
	return m


## The perfect streak (Economy.streak_bonus): its bonus, or what the next one pays.
static func _streak_text(result: MiniGameResult) -> String:
	if not result.perfect:
		return ""
	var next := Economy.streak_bonus(result.streak + 1)
	if result.streak_coins > 0:
		return "Perfect streak ×%d: +%d coins included" % [result.streak, result.streak_coins]
	return "Perfect streak started! Win the next one perfectly for +%d coins" % next


static func _rewards_text(stars: int, coins: int) -> String:
	return "+%d ★     +%d coins" % [stars, coins]


## "×2 coins (watch ad)": only after a win with coins, only when an ad is ready.
## Ads never touch stars: the extra goes through GameState.double_result_coins().
static func _add_double_coins(m: ModalPanel, result: MiniGameResult, rewards: Label) -> void:
	var ads := m.get_node_or_null("/root/Ads")
	if ads == null or result.coins <= 0 or not ads.is_rewarded_ready():
		return
	var mult := Economy.AD_COIN_MULTIPLIER
	var b := ModalPanel.button("×%d coins  (watch ad)" % mult, func(): pass, Vector2(480, 84))
	b.add_theme_color_override("font_color", UiTheme.GOLD)
	b.pressed.connect(func():
		b.disabled = true
		var ok: bool = await ads.show_rewarded("double_coins")
		if not is_instance_valid(b):
			return
		var extra := GameState.double_result_coins(result) if ok else 0
		if extra > 0:
			rewards.text = _rewards_text(result.stars, result.coins + extra)
			b.text = "Coins doubled!"
			Audio.play("coin")
		else:
			b.disabled = not ads.is_rewarded_ready()   # skipped the ad: may try again
	)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(b)
	m.content.add_child(row)

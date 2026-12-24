class_name SettingsPopup
extends RefCounted
## Settings (GDD §8.9): sound, music, vibration, language, privacy, reset.


static func open(parent: Node) -> ModalPanel:
	var m := ModalPanel.open(parent, "Settings", 760.0)
	m.content.add_child(_toggle("Sound effects", "sfx"))
	m.content.add_child(_toggle("Music", "music"))
	m.content.add_child(_toggle("Vibration", "vibration"))

	var lang := ModalPanel.label("Language: English", 28)
	lang.modulate.a = 0.7
	m.content.add_child(lang)

	var privacy := ModalPanel.button("Privacy policy (coming soon)", func(): pass, Vector2(560, 72))
	privacy.disabled = true   # TODO (M5): link the hosted privacy policy.
	m.content.add_child(privacy)

	var reset := ModalPanel.button("Reset progress…", func(): _confirm_reset(m), Vector2(560, 72))
	reset.add_theme_color_override("font_color", Color("e8a0a0"))
	m.content.add_child(reset)
	m.add_button_row([ModalPanel.button("Close", m.close)])
	return m


## A big "Sound effects: On" toggle (easier to hit and read than a tiny switch).
static func _toggle(text: String, key: String) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(560, 76)
	b.button_pressed = GameState.get_setting(key)
	var label := func(on: bool): b.text = "%s:  %s" % [text, "On" if on else "Off"]
	label.call(b.button_pressed)
	b.toggled.connect(func(on: bool):
		GameState.set_setting(key, on)
		Audio.refresh_settings()   # music fades out/in right away
		if on and key == "vibration":
			Audio.vibrate()          # a little buzz so the player feels it is on
		label.call(on))
	return b


static func _confirm_reset(settings: ModalPanel) -> void:
	var c := ModalPanel.open(settings.get_parent(), "Reset progress?")
	c.content.add_child(ModalPanel.label("All stars, coins, levels and restored rooms will be lost.", 30))
	c.add_button_row([
		ModalPanel.button("Cancel", c.close),
		ModalPanel.button("Reset", func():
			GameState.reset_progress()
			SceneRouter.go_to_hub()),
	])

class_name TaskPanel
extends RefCounted
## Task list for one room (GDD §8.3): the repairs the player can afford
## first, then the other available ones, then locked, then done.
## on_do(task_id) is called after the panel closes when the player buys a task;
## on_style(task_id) when they want to change a done decor slot. A task the
## player can't afford yet offers "Earn N ★" instead of a dead button, which
## closes the panel and calls on_play (the game hub). guide = the first-session
## guide is on: Wisp's paw points at the first repair the player can afford.


static func open(parent: Node, room: Dictionary, on_do: Callable, on_style: Callable,
		guide: bool = false, on_play: Callable = Callable()) -> ModalPanel:
	var done := GameState.completed_tasks
	var m := ModalPanel.open(parent, "%s: tasks" % room.name, 1000.0)
	var spent := 0
	for t in room.tasks:
		if done.has(t.id):
			spent += MansionData.cost(t)
	m.content.add_child(ModalPanel.label("%d / %d ★ restored      You have %d ★"
			% [spent, MansionData.room_total_cost(room), GameState.stars], 28))
	if MansionData.is_room_complete(room, done):
		var note := "Restored! %s is at peace." % room.ghost
		if MansionData.is_game_complete(done):
			note += "\nThe whole mansion is restored. New rooms are coming in a future update!"
		var l := ModalPanel.label(note, 26)
		l.add_theme_color_override("font_color", UiTheme.MINT)
		m.content.add_child(l)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(940, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	m.content.add_child(scroll)
	# A margin inside the scroll, so the glow around a pointed-at button isn't clipped.
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["top", "bottom", "right"]:
		pad.add_theme_constant_override("margin_" + side, 22)
	scroll.add_child(pad)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	pad.add_child(list)

	var available := []
	var locked := []
	var finished := []
	for t in room.tasks:
		if done.has(t.id):
			finished.append(t)
		elif MansionData.is_task_available(t, done):
			available.append(t)
		else:
			locked.append(t)

	available = MansionData.affordable_first(available, GameState.stars)

	var pointed := false
	for t in available:
		var cost := MansionData.cost(t)
		var b: Button
		if GameState.stars >= cost:
			b = ModalPanel.primary("Do it  %d ★" % cost, func():
				m.close()
				on_do.call(t.id), Vector2(240, 72))
			if guide and not pointed:
				Nudge.paw(b, Vector2.RIGHT)
				pointed = true
		elif on_play.is_valid():
			b = ModalPanel.button("Earn %d ★" % (cost - GameState.stars), func():
				m.close()
				on_play.call(), Vector2(240, 72))
		else:
			b = ModalPanel.primary("Do it  %d ★" % cost, func(): pass, Vector2(240, 72))
			b.disabled = true
		list.add_child(_row(t.name, "Costs %d ★" % cost if GameState.stars < cost else "", b))
	for t in locked:
		list.add_child(_row(t.name, "Needs: " + ", ".join(MansionData.missing_requirements(t, done)), null, 0.45))
	for t in finished:
		var b: Button = null
		if MansionData.style_count(t) > 0:
			b = ModalPanel.button("Change style", func():
				m.close()
				on_style.call(t.id), Vector2(240, 72))
		list.add_child(_row("✔ " + t.name, "", b, 0.7))

	if available.any(func(t): return GameState.stars < MansionData.cost(t)):
		var hint := ModalPanel.label("Win a puzzle, earn a ★", 26)
		hint.add_theme_color_override("font_color", UiTheme.MINT)
		m.content.add_child(hint)
	m.add_button_row([ModalPanel.button("Close", m.close)])
	return m


static func _row(title: String, subtitle: String, action: Button, alpha: float = 1.0) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.custom_minimum_size.y = 76
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(col)
	var l := ModalPanel.label(title, 30)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	col.add_child(l)
	if subtitle != "":
		var s := ModalPanel.label(subtitle, 22)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(s)
	if action:
		row.add_child(action)
	row.modulate.a = alpha
	return row

extends SceneTree
## Renders the code-drawn cast (CharacterArt) to art_guides/cast/<file>.png: one picture
## per character art file, so the image model sees each design and pose it has to paint.
## Needs a window (headless doesn't draw):
##   godot --path game -s res://tools/render_cast.gd
## make_flow_task.py 5 builds Part 5 (the cast) from these.

const SIZE := 512
const PAD := 160   # room around the 512 design box: tall ghosts' tails and hems run past it


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var out := ProjectSettings.globalize_path("res://").path_join("../art_guides/cast")
	DirAccess.make_dir_recursive_absolute(out)
	var shots := []   # [file, id, expression, freed, finale]
	for id in CharacterArt.IDS:
		for e in CharacterArt.expressions_for(id):
			shots.append(["%s_%s" % [id, e], id, e, true, false])
		if id != "wisp":
			shots.append(["%s_full_haunted" % id, id, "neutral", false, false])
		shots.append(["%s_full_freed" % id, id, "happy" if id != "wisp" else "neutral", true, false])
	shots.append(["lady_full_gold", "lady", "happy", true, true])
	shots.append(["lady_happy_gold", "lady", "happy", true, true])
	shots.append(["wisp_bell_ring", "wisp", "surprised", true, true])
	var vp := SubViewport.new()
	vp.size = Vector2i(SIZE + PAD * 2, SIZE + PAD * 2)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	for s in shots:
		var art := CharacterArt.new()
		art.animate = false
		art.show_effects = false
		art.character_id = s[1]
		art.expression = s[2]
		art.freed = s[3]
		art.finale = s[4]
		art.size = Vector2(SIZE, SIZE)
		art.position = Vector2(PAD, PAD)
		vp.add_child(art)
		await process_frame
		await process_frame
		RenderingServer.force_draw(false)
		var img := vp.get_texture().get_image()
		if "_full_" not in s[0]:   # portraits keep the design box's framing
			img = img.get_region(Rect2i(PAD, PAD, SIZE, SIZE))
		img.save_png(out.path_join(s[0] + ".png"))
		art.queue_free()
		await process_frame
	print("rendered %d cast pictures -> %s" % [shots.size(), out])
	quit()

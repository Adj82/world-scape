extends SceneTree
## Renders the code drawings that art Parts 6 and 7 are painted over
## (make_flow_task.py 6 / 7 build the sheets from them):
##   art_guides/mischiefs/<kind>_mischief.png, <kind>_hob.png     the MischiefArt placeholders
##   art_guides/minigames/star.png, coin.png, <game>_icon.png      IconArt
##   art_guides/minigames/candle.png, seance_table.png             GameBackdrop's pieces
##   art_guides/minigames/<lab|seance|garden>_bg_guide.png         each game's still scene, 1920x1080
## Always the code drawings, even once painted art exists. Needs a window (headless
## doesn't draw):
##   godot --path game -s res://tools/render_sprite_guides.gd

const SPRITE := 1024
const U := 400.0                  # a creature's height in its guide
const FEET := SPRITE * 0.8
const SCREEN := Vector2i(1920, 1080)
const GAMES := ["potion_sort", "seance", "cursed_vines"]


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var base := ProjectSettings.globalize_path("res://").path_join("../art_guides")
	MischiefArt.guide = true
	IconArt.use_art = false
	var vp := SubViewport.new()
	vp.size = Vector2i(SPRITE, SPRITE)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var n := 0
	var mid := Vector2.ONE * SPRITE / 2.0

	var out := base.path_join("mischiefs")
	DirAccess.make_dir_recursive_absolute(out)
	for kind: String in MischiefArt.kinds():
		for hob: bool in [false, true]:
			var t := 1.0   # eyes open
			if kind == "mothkin":   # wings spread wide
				t = PI / 14.0 if hob else PI * 5.0 / 26.0
			var size := U / MischiefArt.height_px(kind)
			var img := await _shot(vp, _Pic.new(func(ci: CanvasItem) -> void:
				MischiefArt.draw(ci, Vector2(SPRITE / 2.0, FEET), kind, hob, t, 1.0, size)),
				out.path_join("%s_%s.png" % [kind, "hob" if hob else "mischief"]))
			_check_box(img, kind, hob)
			n += 1

	out = base.path_join("minigames")
	DirAccess.make_dir_recursive_absolute(out)
	await _shot(vp, _Pic.new(func(ci: CanvasItem) -> void: IconArt.star(ci, mid, 400.0)), out.path_join("star.png"))
	await _shot(vp, _Pic.new(func(ci: CanvasItem) -> void: IconArt.coin(ci, mid, 400.0)), out.path_join("coin.png"))
	for g: String in GAMES:
		await _shot(vp, _Pic.new(func(ci: CanvasItem) -> void: IconArt.game(ci, g, mid, 800.0, 0.0)),
				out.path_join(g + "_icon.png"))
	await _shot(vp, _Pic.new(func(ci: CanvasItem) -> void: GameBackdrop.candle(ci, mid - Vector2(0, 300), 6.0)),
			out.path_join("candle.png"))
	await _shot(vp, _Pic.new(func(ci: CanvasItem) -> void: GameBackdrop.table(ci, mid, 440.0, false)),
			out.path_join("seance_table.png"))
	n += 7

	vp.size = SCREEN
	vp.transparent_bg = false
	for kind: String in ["lab", "seance", "garden"]:
		var b := GameBackdrop.make(kind)
		b.guide = true
		await _shot(vp, b, out.path_join(kind + "_bg_guide.png"))
		n += 1
	print("rendered %d guide pictures -> %s" % [n, base])
	quit()


func _shot(vp: SubViewport, node: Node, path: String) -> Image:
	vp.add_child(node)
	await process_frame
	await process_frame
	RenderingServer.force_draw(false)
	var img := vp.get_texture().get_image()
	img.save_png(path)
	node.queue_free()
	await process_frame
	return img


## MischiefArt.ART_BOX places painted art over what the placeholder covers: say so if
## a placeholder changed and its box no longer matches.
func _check_box(img: Image, kind: String, hob: bool) -> void:
	var r := img.get_used_rect()
	var got := [snappedf(r.size.y / U, 0.01), snappedf((FEET - r.end.y) / U, 0.01),
			snappedf((r.get_center().x - SPRITE / 2.0) / U, 0.01)]
	var want: Array = MischiefArt.ART_BOX[kind][1 if hob else 0]
	for i in 3:
		if absf(float(got[i]) - float(want[i])) > 0.03:
			print("ART_BOX[%s][%d] is %s, the placeholder measures %s: update MischiefArt.ART_BOX" % [kind, 1 if hob else 0, want, got])
			return


## Draws one picture with a callable.
class _Pic extends Node2D:
	var fn: Callable

	func _init(p_fn: Callable) -> void:
		fn = p_fn

	func _draw() -> void:
		fn.call(self)

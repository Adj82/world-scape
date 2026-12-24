extends SceneTree
## Renders the placeholder app icon (res://icon.svg) into the PNGs Android and
## the boot splash need. Re-run after changing icon.svg:
##   godot --path game --headless -s res://tools/make_icons.gd
## Outputs (res://assets/icon/):
##   icon_192.png                 launcher icon for old Android versions
##   adaptive_foreground_432.png  Wisp only, inside the adaptive-icon safe zone
##   adaptive_background_432.png  the purple backdrop
##   splash.png                   Wisp on transparent, centred on the boot splash colour

const SRC := "res://icon.svg"
const OUT := "res://assets/icon/"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var svg := FileAccess.get_file_as_string(SRC)
	var ok := true
	ok = _save(_render(svg, 192), "icon_192.png") and ok

	# Wisp alone: drop the backdrop and the sparkles.
	var lines := svg.split("\n")
	var ghost_lines := PackedStringArray()
	for l in lines:
		if l.strip_edges().begins_with("<rect") or l.strip_edges().begins_with("<circle cx=\"4") \
				or l.strip_edges().begins_with("<circle cx=\"96\""):
			continue
		ghost_lines.append(l)
	var ghost := "\n".join(ghost_lines)

	# Adaptive icons: 108 dp canvas, only the centre ~66 dp is always visible.
	var fg := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	var g := _render(ghost, 300)
	fg.blend_rect(g, Rect2i(Vector2i.ZERO, g.get_size()), Vector2i(66, 70))
	ok = _save(fg, "adaptive_foreground_432.png") and ok

	var bg := Image.create(432, 432, false, Image.FORMAT_RGBA8)
	bg.fill(Color("2a1f38"))
	ok = _save(bg, "adaptive_background_432.png") and ok

	ok = _save(_render(ghost, 360), "splash.png") and ok
	quit(0 if ok else 1)


func _render(svg: String, px: int) -> Image:
	var img := Image.new()
	var err := img.load_svg_from_string(svg, px / 512.0)
	if err != OK:
		printerr("SVG render failed: %d" % err)
	img.convert(Image.FORMAT_RGBA8)
	return img


func _save(img: Image, file: String) -> bool:
	var err := img.save_png(OUT + file)
	print("%s %s (%dx%d)" % ["wrote" if err == OK else "FAILED", OUT + file, img.get_width(), img.get_height()])
	return err == OK

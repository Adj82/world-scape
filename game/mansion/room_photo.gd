class_name RoomPhoto
extends RefCounted
## Before/after photos of a room (the living house). A RoomView in photo mode
## is drawn once into an offscreen SubViewport and kept as a texture:
##   before: none of the room's tasks done, its ghost still haunting it
##   after:  the room as it is now, with the player's decor choices
## Nothing is saved to disk: any photo can be retaken from the progress.
## PhotoAlbum shows them; the "before" photo is toned with SEPIA.

const SIZE := Vector2i(960, 600)
const THUMB := Vector2i(400, 250)
const CACHE_MAX := 6

## An old photo: sepia, a soft vignette and a little grain.
const SEPIA_CODE := """
shader_type canvas_item;
uniform float amount = 1.0;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float g = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	vec3 sep = vec3(g * 1.2 + 0.1, g * 1.0 + 0.06, g * 0.72 + 0.02);
	vec2 d = UV - 0.5;
	sep *= 1.0 - dot(d, d) * 1.2;
	float n = fract(sin(dot(floor(UV * 480.0), vec2(12.9898, 78.233))) * 43758.5453);
	sep += (n - 0.5) * 0.05;
	COLOR = vec4(mix(c.rgb, sep, amount), c.a * COLOR.a);
}
"""

static var _cache: Dictionary = {}     # key -> Texture2D, oldest first
static var _sepia: Shader


static func sepia() -> ShaderMaterial:
	if _sepia == null:
		_sepia = Shader.new()
		_sepia.code = SEPIA_CODE
	var m := ShaderMaterial.new()
	m.shader = _sepia
	return m


## Await it. `host` is any node in the tree (the viewport lives under it for a frame).
static func take(host: Node, room_index: int, restored: bool, size: Vector2i = SIZE) -> Texture2D:
	var room: Dictionary = MansionData.rooms()[room_index]
	var done: Dictionary = {}
	if restored:
		for t in room.tasks:
			if GameState.completed_tasks.has(t.id):
				done[t.id] = true
	var key := "%s|%s|%s|%s" % [room.id, size, JSON.stringify(done.keys()), _decor_key(room)]
	if _cache.has(key):
		return _cache[key]

	var vp := SubViewport.new()
	vp.size = size
	vp.transparent_bg = false
	vp.disable_3d = true
	var bg := ColorRect.new()
	bg.color = UiTheme.DARK
	bg.size = Vector2(size)
	vp.add_child(bg)
	var view := RoomView.new()
	view.photo = true
	view.photo_done = done
	view.setup(room, room_index)
	view.set_process(false)
	vp.add_child(view)
	host.add_child(vp)
	view.size = Vector2(size)                  # sets the fit; setup() centred the camera
	view._zoom = 1.1                           # a little closer than the hub view
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	while _cache.size() > CACHE_MAX:
		_cache.erase(_cache.keys()[0])
	return tex


static func _decor_key(room: Dictionary) -> String:
	var out := []
	for t in room.tasks:
		out.append(int(GameState.decor_choices.get(t.id, 0)))
	return str(out)

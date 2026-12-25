extends Node
## Autoload "SceneRouter": moves between the hub, the mansion and mini-games.

const HUB_SCENE := "res://main.tscn"   # the mansion view

## Registry of mini-games. Add a game here once its scene exists.
const MINIGAMES := {
	"potion_sort": {
		"name": "Potion Sort",
		"scene": "res://minigames/potion_sort/potion_sort.tscn",
	},
	"seance": {
		"name": "Séance",
		"scene": "res://minigames/seance/seance.tscn",
	},
	"cursed_vines": {
		"name": "Cursed Vines",
		"scene": "res://minigames/cursed_vines/cursed_vines.tscn",
	},
}


const FADE_OUT := 0.18
const FADE_IN := 0.3

var _fade: ColorRect
var _changing := false


func _ready() -> void:
	get_tree().root.theme = UiTheme.build()
	# Screen changes fade through dark (a layer above every scene).
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = UiTheme.DARK
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	layer.add_child(_fade)
	get_tree().node_added.connect(_on_node_added)


func is_available(game_id: String) -> bool:
	return MINIGAMES.has(game_id) and ResourceLoader.exists(MINIGAMES[game_id].scene)


func go_to_hub() -> void:
	_transition(func(): get_tree().change_scene_to_file(HUB_SCENE))


func start_minigame(game_id: String) -> void:
	if not is_available(game_id):
		push_warning("Mini-game '%s' is not built yet." % game_id)
		return
	_transition(_start_now.bind(game_id))


## Fade out, change the scene, fade back in. Taps are blocked meanwhile, and a
## second change asked for during one (a double tap) is ignored.
func _transition(change: Callable) -> void:
	if _changing:
		return
	_changing = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 1.0, FADE_OUT)
	await tw.finished
	change.call()
	await get_tree().process_frame
	await get_tree().process_frame
	tw = create_tween()
	tw.tween_property(_fade, "modulate:a", 0.0, FADE_IN)
	await tw.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_changing = false


## Every button gives a little squish when pressed.
func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		node.button_down.connect(_squish.bind(node, 0.94))
		node.button_up.connect(_squish.bind(node, 1.0))


func _squish(b: Control, to: float) -> void:
	if not is_instance_valid(b) or not b.is_inside_tree():
		return
	b.pivot_offset = b.size / 2.0
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector2.ONE * to, 0.06 if to < 1.0 else 0.14) \
			.set_trans(Tween.TRANS_BACK if to >= 1.0 else Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _start_now(game_id: String) -> void:
	var game: MiniGame = load(MINIGAMES[game_id].scene).instantiate()
	game.game_id = game_id
	game.finished.connect(_on_minigame_finished)

	var tree := get_tree()
	var old := tree.current_scene
	tree.root.add_child(game)
	tree.current_scene = game
	if old:
		old.queue_free()
	game.start(GameState.get_level(game_id))


## Rewards are applied immediately; the popup (over the game) offers
## Next level / Mansion, and both buttons route back through here.
func _on_minigame_finished(result: MiniGameResult) -> void:
	GameState.apply_result(result)
	var game := get_tree().current_scene
	ResultPopup.show_for(game, result, MINIGAMES[result.game_id].name)

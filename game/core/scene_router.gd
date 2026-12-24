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


func _ready() -> void:
	get_tree().root.theme = UiTheme.build()


func is_available(game_id: String) -> bool:
	return MINIGAMES.has(game_id) and ResourceLoader.exists(MINIGAMES[game_id].scene)


func go_to_hub() -> void:
	get_tree().change_scene_to_file(HUB_SCENE)


func start_minigame(game_id: String) -> void:
	if not is_available(game_id):
		push_warning("Mini-game '%s' is not built yet." % game_id)
		return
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

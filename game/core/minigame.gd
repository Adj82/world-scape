class_name MiniGame
extends Control
## Base class for every mini-game. The root node of each mini-game scene
## (e.g. minigames/potion_sort/potion_sort.tscn) should extend this.
##
## Lifecycle:
##   SceneRouter instantiates the scene, sets game_id, calls start(level).
##   The game plays, then calls finish(won, perfect) exactly once.
##   SceneRouter receives `finished`, applies rewards, and leaves the scene.

signal finished(result: MiniGameResult)

var game_id: String = ""
var level: int = 1
var haunted := false   ## every 10th level: one Mischief obstacle, double coins (docs/MISCHIEFS.md)
var _done := false


## Override in each mini-game to build or load the level; call super(p_level) first.
func start(p_level: int) -> void:
	level = p_level
	haunted = Economy.is_haunted(level)


## Call when the level ends. Rewards come from Economy, not from the game.
func finish(won: bool, perfect: bool = false) -> void:
	if _done:
		return
	_done = true
	var r := MiniGameResult.new()
	r.game_id = game_id
	r.level = level
	r.won = won
	r.perfect = won and perfect
	r.haunted = haunted
	var rewards := Economy.rewards_for(r.won, r.perfect, r.haunted)
	r.stars = rewards.stars
	r.coins = rewards.coins
	finished.emit(r)


## Call when the player quits mid-level (no rewards, level not advanced).
func quit() -> void:
	if _done:
		return
	_done = true
	SceneRouter.go_to_hub()

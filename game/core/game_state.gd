extends Node
## Autoload "GameState": currencies, progress and saving.
## Everything that must survive closing the game lives here.

signal currency_changed(stars: int, coins: int)
signal task_completed(task_id: String)

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1
const DEFAULT_SETTINGS := {"sfx": true, "music": true, "vibration": true}

var stars: int = 0
var coins: int = Economy.STARTING_COINS
var minigame_levels: Dictionary = {}   # game_id -> next level to play (int)
var completed_tasks: Dictionary = {}   # task_id -> true
var decor_choices: Dictionary = {}     # slot/task_id -> chosen style (int)
var flags: Dictionary = {}             # one-off story flags, e.g. "intro_seen" -> true
var settings: Dictionary = DEFAULT_SETTINGS.duplicate()
var last_result: MiniGameResult = null # not saved; for the result popup


func _ready() -> void:
	load_game()


# ---------- currencies ----------

func add_stars(amount: int) -> void:
	stars += amount
	_changed()


func spend_stars(amount: int) -> bool:
	if amount > stars:
		return false
	stars -= amount
	_changed()
	return true


func add_coins(amount: int) -> void:
	coins += amount
	_changed()


func spend_coins(amount: int) -> bool:
	if amount > coins:
		return false
	coins -= amount
	_changed()
	return true


func _changed() -> void:
	currency_changed.emit(stars, coins)
	save_game()


# ---------- mini-games ----------

func get_level(game_id: String) -> int:
	return int(minigame_levels.get(game_id, 1))


func apply_result(result: MiniGameResult) -> void:
	last_result = result
	if result.won:
		minigame_levels[result.game_id] = result.level + 1
		stars += result.stars
		coins += result.coins
		_changed()


# ---------- mansion ----------

func is_task_done(task_id: String) -> bool:
	return completed_tasks.has(task_id)


## Spends stars and marks the task done. Prerequisite checks belong to the mansion code.
func complete_task(task_id: String, cost: int, style: int = 0) -> bool:
	if is_task_done(task_id) or not spend_stars(cost):
		return false
	completed_tasks[task_id] = true
	decor_choices[task_id] = style
	save_game()
	task_completed.emit(task_id)
	return true


func set_decor(task_id: String, style: int) -> void:
	decor_choices[task_id] = style
	save_game()


# ---------- story flags ----------

func has_flag(flag: String) -> bool:
	return flags.has(flag)


func set_flag(flag: String) -> void:
	flags[flag] = true
	save_game()


# ---------- settings ----------

func get_setting(key: String):
	return settings.get(key, DEFAULT_SETTINGS.get(key))


func set_setting(key: String, value) -> void:
	settings[key] = value
	save_game()


# ---------- save / load ----------

func save_game() -> void:
	var data := {
		"version": SAVE_VERSION,
		"stars": stars,
		"coins": coins,
		"minigame_levels": minigame_levels,
		"completed_tasks": completed_tasks,
		"decor_choices": decor_choices,
		"flags": flags,
		"settings": settings,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_error("Could not write save: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(data))


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Save file unreadable; starting fresh.")
		return
	# JSON numbers load as floats, so cast back to int.
	stars = int(parsed.get("stars", 0))
	coins = int(parsed.get("coins", Economy.STARTING_COINS))
	minigame_levels = parsed.get("minigame_levels", {})
	completed_tasks = parsed.get("completed_tasks", {})
	decor_choices = parsed.get("decor_choices", {})
	flags = parsed.get("flags", {})
	settings = DEFAULT_SETTINGS.duplicate()
	settings.merge(parsed.get("settings", {}), true)
	for k in minigame_levels:
		minigame_levels[k] = int(minigame_levels[k])
	for k in decor_choices:
		decor_choices[k] = int(decor_choices[k])


## Debug helper: wipe progress.
func reset_progress() -> void:
	stars = 0
	coins = Economy.STARTING_COINS
	minigame_levels.clear()
	completed_tasks.clear()
	decor_choices.clear()
	flags.clear()
	_changed()

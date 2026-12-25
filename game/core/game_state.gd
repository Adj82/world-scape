extends Node
## Autoload "GameState": currencies, progress and saving.
## Everything that must survive closing the game lives here.

signal currency_changed(stars: int, coins: int)
signal task_completed(task_id: String)

const SAVE_PATH := "user://save.json"
## 2: added daily_gift and ad_log (older saves load with fresh defaults).
## 3: added hobs_found.
## 4: added perfect_streak and chests.
const SAVE_VERSION := 4
const DEFAULT_SETTINGS := {"sfx": true, "music": true, "vibration": true}

var stars: int = Economy.STARTING_STARS
var coins: int = Economy.STARTING_COINS
var minigame_levels: Dictionary = {}   # game_id -> next level to play (int)
var completed_tasks: Dictionary = {}   # task_id -> true
var decor_choices: Dictionary = {}     # slot/task_id -> chosen style (int)
var flags: Dictionary = {}             # one-off story flags, e.g. "intro_seen" -> true
var hobs_found: Dictionary = {}        # "<room_id>:<index>" -> true (MansionData.hob_key)
var chests: Dictionary = {}            # "<room_id>:<percent>" -> true: room chests opened (MansionData.chest_key)
var perfect_streak := 0                # perfect wins in a row (Economy.streak_bonus)
var settings: Dictionary = DEFAULT_SETTINGS.duplicate()
var daily_gift: Dictionary = DailyRewards.new_state()   # see core/daily_rewards.gd
var ad_log: Dictionary = _new_ad_log()  # rewarded ads seen today: {"day", "count", "last_unix"}
var last_result: MiniGameResult = null # not saved; for the result popup
var stars_to_show := 0                 # not saved; stars won since the mansion last showed them flying in
var _doubled_result: MiniGameResult = null  # not saved; the result whose coins an ad already doubled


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
	perfect_streak = perfect_streak + 1 if result.won and result.perfect else 0
	if result.won:
		result.streak = perfect_streak
		result.streak_coins = Economy.streak_bonus(perfect_streak) if result.perfect else 0
		result.coins += result.streak_coins
		minigame_levels[result.game_id] = result.level + 1
		stars += result.stars
		stars_to_show += result.stars
		coins += result.coins
	_changed()


## "×2 coins" ad reward: adds the level's coins again (Economy.AD_COIN_MULTIPLIER),
## at most once per result. Coins only, never stars. Returns the extra coins.
func double_result_coins(result: MiniGameResult) -> int:
	if result == null or not result.won or result.coins <= 0 or result == _doubled_result:
		return 0
	_doubled_result = result
	var extra := result.coins * (Economy.AD_COIN_MULTIPLIER - 1)
	add_coins(extra)
	return extra


# ---------- daily gift ----------

func daily_gift_status() -> Dictionary:
	return DailyRewards.status(daily_gift, DailyRewards.today())


## Claims today's coin gift if there is one. Returns the coins granted (0 = nothing to claim).
func claim_daily_gift() -> int:
	var r := DailyRewards.claim(daily_gift, DailyRewards.today())
	var got: int = r.coins
	if got <= 0:
		return 0
	daily_gift = r.state
	add_coins(got)   # also saves
	return got


# ---------- rewarded ads (counted for Economy.AD_DAILY_CAP / AD_COOLDOWN_SEC) ----------

func ads_watched_today() -> int:
	return int(ad_log.count) if int(ad_log.day) == DailyRewards.today() else 0


func seconds_since_last_ad() -> float:
	return Time.get_unix_time_from_system() - float(ad_log.last_unix)


func record_ad_watched() -> void:
	ad_log = {
		"day": DailyRewards.today(),
		"count": ads_watched_today() + 1,
		"last_unix": int(Time.get_unix_time_from_system()),
	}
	save_game()


static func _new_ad_log() -> Dictionary:
	return {"day": DailyRewards.NEVER, "count": 0, "last_unix": 0}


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


## Opens a room chest (MansionData.chest_due) once. Returns the coins granted.
func open_chest(room_id: String, percent: int) -> int:
	var key := MansionData.chest_key(room_id, percent)
	if chests.has(key):
		return 0
	chests[key] = true
	var got: int = Economy.CHEST_COINS.get(percent, 0)
	add_coins(got)   # also saves
	return got


## A Hob found in a restored room (docs/MISCHIEFS.md). Pays its coins once;
## returns the coins granted (0 if it was found before).
func find_hob(room_id: String, i: int) -> int:
	var got := MansionData.hob_reward(hobs_found, room_id, i)
	if got <= 0:
		return 0
	hobs_found[MansionData.hob_key(room_id, i)] = true
	add_coins(got)   # also saves
	return got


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
		"hobs_found": hobs_found,
		"chests": chests,
		"perfect_streak": perfect_streak,
		"settings": settings,
		"daily_gift": daily_gift,
		"ad_log": ad_log,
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
	stars = int(parsed.get("stars", 0))   # an old save keeps its own count, gift or not
	coins = int(parsed.get("coins", Economy.STARTING_COINS))
	minigame_levels = parsed.get("minigame_levels", {})
	completed_tasks = parsed.get("completed_tasks", {})
	decor_choices = parsed.get("decor_choices", {})
	flags = parsed.get("flags", {})
	hobs_found = parsed.get("hobs_found", {})   # save version 3
	chests = parsed.get("chests", {})           # save version 4
	perfect_streak = int(parsed.get("perfect_streak", 0))
	settings = DEFAULT_SETTINGS.duplicate()
	settings.merge(parsed.get("settings", {}), true)
	for k in minigame_levels:
		minigame_levels[k] = int(minigame_levels[k])
	for k in decor_choices:
		decor_choices[k] = int(decor_choices[k])
	# Added in save version 2; version 1 saves simply get the defaults.
	daily_gift = _int_fields(parsed.get("daily_gift", {}), DailyRewards.new_state())
	ad_log = _int_fields(parsed.get("ad_log", {}), _new_ad_log())


## Copies the known keys of `defaults` from `saved` (if it's a Dictionary), cast to int.
static func _int_fields(saved, defaults: Dictionary) -> Dictionary:
	var out := defaults.duplicate()
	if typeof(saved) == TYPE_DICTIONARY:
		for k in defaults:
			if saved.has(k):
				out[k] = int(saved[k])
	return out


## Wipe progress. Settings, the daily-gift calendar and today's ad count are
## kept: they're about the player and the clock, not about progress, and keeping
## them means a reset can't be used to claim today's gift or ads twice.
func reset_progress() -> void:
	stars = Economy.STARTING_STARS
	coins = Economy.STARTING_COINS
	perfect_streak = 0
	chests.clear()
	minigame_levels.clear()
	completed_tasks.clear()
	decor_choices.clear()
	flags.clear()
	hobs_found.clear()
	_changed()

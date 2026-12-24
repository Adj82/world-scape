extends SceneTree
## Headless checks for the shared mini-game helpers: LevelBrewer (background
## level generation) and AdBooster (the "watch an ad" booster option), using
## a fake Ads node so no real ad SDK is needed.
## Run: godot --path game --headless -s res://tests/test_minigame_helpers.gd

var _failures := 0


## Stands in for the "Ads" autoload (same dynamic contract).
class FakeAds:
	extends Node
	var loaded := true
	var reply := true
	var calls: Array[String] = []

	func is_rewarded_ready() -> bool:
		return loaded

	func show_rewarded(placement: String) -> bool:
		calls.append(placement)
		await get_tree().process_frame
		await get_tree().process_frame
		return reply


func _initialize() -> void:
	_run()


func _run() -> void:
	_test_brewer()
	await _test_ad_booster()
	LevelBrewer.clear()
	if _failures:
		printerr("Mini-game helpers: %d check(s) FAILED" % _failures)
	else:
		print("Mini-game helpers: all checks passed")
	quit(1 if _failures else 0)


func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: " + what)


func _test_brewer() -> void:
	LevelBrewer.clear()
	var work := PotionGenerator.generate.bind(30)
	LevelBrewer.poll("potion:30", work)   # first poll starts the job
	var b: PotionBoard = LevelBrewer.get_now("potion:30", work)
	_check(b != null and b.key() == PotionGenerator.generate(30).key(), "background result = direct result")
	_check(LevelBrewer.poll("potion:30", work) == b, "result is cached")
	_check(LevelBrewer.poll("potion:30", work, true) == b, "forget still returns it")
	_check(not LevelBrewer._results.has("potion:30"), "forget drops it from the cache")
	# Several at once, and the cache stays small.
	for lv in range(1, 10):
		LevelBrewer.request("potion:%d" % lv, PotionGenerator.generate.bind(lv))
	for lv in range(1, 10):
		var r: PotionBoard = LevelBrewer.get_now("potion:%d" % lv, PotionGenerator.generate.bind(lv))
		_check(r != null and r.key() == PotionGenerator.generate(lv).key(), "parallel level %d" % lv)
	_check(LevelBrewer._results.size() <= LevelBrewer.KEEP_RESULTS, "cache is bounded")
	var v: VineBoard = LevelBrewer.get_now("vines:9:piano", VineGenerator.generate.bind(9, "piano"), true)
	_check(v != null and str(v.vines) == str(VineGenerator.generate(9, "piano").vines), "vines brew too")
	LevelBrewer.clear()


func _test_ad_booster() -> void:
	await process_frame   # the root isn't in the tree yet during _initialize
	var game := Node.new()
	root.add_child(game)
	AdBooster.ads_path = "/root/FakeAdsForTest"
	_check(not AdBooster.available(game), "no Ads node → no ad option")
	var granted := [0]
	var ok: bool = await AdBooster.show(game, "seance_hint", func(): granted[0] += 1)
	_check(not ok and granted[0] == 0, "no Ads node → nothing granted")

	var ads := FakeAds.new()
	ads.name = "FakeAdsForTest"
	root.add_child(ads)
	ads.loaded = false
	_check(not AdBooster.available(game), "ad not loaded → no ad option")
	ads.loaded = true
	_check(AdBooster.available(game), "ad loaded → ad option")

	# Granted once; a second tap while the ad shows is ignored.
	AdBooster.show(game, "vines_hint", func(): granted[0] += 1)
	_check(AdBooster.is_showing() and not AdBooster.available(game), "while showing: no second ad")
	ok = await AdBooster.show(game, "vines_hint", func(): granted[0] += 100)
	_check(not ok, "double tap ignored")
	await _frames(4)
	_check(granted[0] == 1 and ads.calls.size() == 1 and ads.calls[0] == "vines_hint", "reward granted once (got %d)" % granted[0])
	_check(not AdBooster.is_showing(), "showing flag cleared")

	# Player skipped the ad: no reward.
	ads.reply = false
	ok = await AdBooster.show(game, "potion_extra_bottle", func(): granted[0] += 1)
	_check(not ok and granted[0] == 1, "skipped ad → no reward")

	# The game screen left while the ad was showing: no reward, no crash.
	ads.reply = true
	var leaving := Node.new()
	root.add_child(leaving)
	AdBooster.show(leaving, "vines_continue", func(): granted[0] += 1)
	leaving.queue_free()
	await _frames(4)
	_check(granted[0] == 1, "no reward after the screen is gone")
	_check(ads.calls.size() == 3, "placements reach the Ads node")

	AdBooster.ads_path = "/root/Ads"
	ads.queue_free()
	game.queue_free()
	await _frames(1)


func _frames(count: int) -> void:
	for i in count:
		await process_frame

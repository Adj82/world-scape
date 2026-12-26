extends Node
## Autoload "Ads": rewarded ads (GDD §6). The contract the rest of the game uses:
##
##   var ads := get_node_or_null("/root/Ads")      # look it up at runtime, don't name `Ads` in code
##   if ads and ads.is_rewarded_ready(): ...        # hide/disable ad buttons when false
##   var ok: bool = await ads.show_rewarded("double_coins")   # true only if the reward was earned
##
## The caller grants the reward (coins or a booster, never stars). This node
## only says whether the player earned it, plays the "reward" sound, and counts
## ads for Economy.AD_DAILY_CAP / AD_COOLDOWN_SEC (the count is saved in GameState).
##
## Providers, chosen once at startup:
## - ADMOB: Android with the Poing Studios "godot-admob-plugin" installed
##   (docs/ANDROID_BUILD.md). Its classes are looked up at runtime, so the game
##   builds and runs the same without the plugin.
## - STUB: debug builds without the plugin (editor, desktop, test phones). A
##   fake full-screen "ad" with a 3-second countdown. PLACEHOLDER for playtests.
## - NONE: release builds without the plugin (e.g. the PC build). Never ready,
##   so every ad button stays hidden.

signal reward_granted(placement: String)
## Emitted when an ad finishes loading or the ad state changes, so open screens
## can re-check is_rewarded_ready() (AdMob loads asynchronously).
signal availability_changed

enum Provider { NONE, STUB, ADMOB }

## Every placement in the game. Unknown ids still work but print a warning.
const PLACEMENTS := [
	"double_coins", "potion_extra_bottle", "seance_hint", "seance_autox", "vines_hint", "vines_continue",
]
const STUB_SECONDS := 3
## [DECIDE] Release builds without an ad SDK show no ads at all. Set true only
## for an internal build where testers should try the ad buttons.
const STUB_IN_RELEASE := false

var provider: Provider = Provider.NONE
var _showing := false
var _admob: AdMobAdapter = null


func _ready() -> void:
	if AdMobAdapter.available():
		provider = Provider.ADMOB
		_admob = AdMobAdapter.new()
		_admob.changed.connect(func(): availability_changed.emit())
		_admob.start()
	elif OS.is_debug_build() or STUB_IN_RELEASE:
		provider = Provider.STUB
	print("Ads: provider = %s" % Provider.keys()[provider])


func is_rewarded_ready() -> bool:
	if _showing or provider == Provider.NONE:
		return false
	if GameState.ads_watched_today() >= Economy.AD_DAILY_CAP:
		return false
	if Economy.AD_COOLDOWN_SEC > 0 and GameState.seconds_since_last_ad() < Economy.AD_COOLDOWN_SEC:
		return false
	if provider == Provider.ADMOB:
		return _admob.is_loaded()
	return true


## Shows a rewarded ad. Returns true only if the player watched it to the end.
func show_rewarded(placement: String) -> bool:
	if not placement in PLACEMENTS:
		push_warning("Ads: unknown placement '%s'" % placement)
	if not is_rewarded_ready():
		return false
	_showing = true
	availability_changed.emit()
	var master := AudioServer.get_bus_index("Master")
	var was_muted := AudioServer.is_bus_mute(master)
	AudioServer.set_bus_mute(master, true)   # the ad brings its own sound

	var earned := false
	if provider == Provider.ADMOB:
		earned = await _admob.show_ad()
	else:
		earned = await _show_stub(placement)

	AudioServer.set_bus_mute(master, was_muted)
	GameState.record_ad_watched()
	_showing = false
	if earned:
		Audio.play("reward")
		reward_granted.emit(placement)
	availability_changed.emit()
	return earned


## True if Settings must offer "Privacy choices" (EEA, UK, Switzerland).
func privacy_options_required() -> bool:
	return provider == Provider.ADMOB and _admob.consent.privacy_options_required()


## Lets the player change their ad consent answer.
func show_privacy_options() -> void:
	if provider == Provider.ADMOB:
		_admob.consent.show_privacy_options()


# ---------- dev stub (PLACEHOLDER) ----------

## A fake ad: full-screen overlay, countdown, close button. Closing before the
## countdown ends gives no reward, like a real rewarded ad.
func _show_stub(placement: String) -> bool:
	var layer := CanvasLayer.new()
	layer.layer = 100   # above every popup
	add_child(layer)

	var screen := Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(screen)

	var bg := ColorRect.new()
	bg.color = Color("0d0a12")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(center)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 24)
	center.add_child(col)
	col.add_child(_stub_label("Ad playing…", 64, UiTheme.TEXT))
	col.add_child(_stub_label("Placeholder ad (debug build) · %s" % placement, 28, Color("7d7389")))
	var countdown := _stub_label("", 44, UiTheme.GOLD)
	col.add_child(countdown)

	var close := Button.new()
	close.custom_minimum_size = Vector2(360, 84)
	close.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	close.position = Vector2(-400, 40)
	screen.add_child(close)

	var state := {"left": STUB_SECONDS, "earned": false}
	var refresh := func():
		if state.earned:
			countdown.text = "Reward earned!"
			close.text = "Close ✕"
		else:
			countdown.text = "Reward in %d…" % state.left
			close.text = "Skip (no reward)"
	refresh.call()

	var timer := Timer.new()
	timer.wait_time = 1.0
	layer.add_child(timer)
	timer.timeout.connect(func():
		state.left -= 1
		if state.left <= 0:
			state.earned = true
			timer.stop()
		refresh.call())
	timer.start()

	await close.pressed
	var earned: bool = state.earned
	layer.queue_free()
	return earned


static func _stub_label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


# ---------- AdMob (Poing Studios godot-admob-plugin) ----------

## Talks to the plugin entirely at runtime (class lookups + dynamic calls), so
## nothing here fails to compile or run when the plugin isn't installed.
## Checked against the source of plugin v5.1.0; not yet run on a real phone.
##
## Order matters: consent, then SDK start-up, then the first ad request. The SDK
## starts on its own thread, so an ad is only requested once it reports back.
class AdMobAdapter extends RefCounted:
	signal changed   # an ad loaded, or the loaded one was dropped
	signal _closed

	## Google's public TEST rewarded unit id: always serves test ads.
	## [DECIDE] Before release, put your own rewarded ad unit id here (AdMob
	## console → Apps → Ad units). Never click your own live ads while testing.
	## The AdMob APP id goes into the plugin's Android export settings, not here.
	const REWARDED_UNIT_ANDROID := "ca-app-pub-3940256099942544/5224354917"
	const ANDROID_SINGLETON := "PoingGodotAdMob"
	const NEEDED_CLASSES := [
		"MobileAds", "AdRequest", "RewardedAdLoader", "RewardedAdLoadCallback",
		"FullScreenContentCallback", "OnUserEarnedRewardListener", "OnInitializationCompleteListener",
	]
	const RETRY_SEC := 30.0
	## If the SDK never reports that it started, request ads anyway after this.
	const INIT_TIMEOUT_SEC := 15.0
	## [DECIDE] Ad content rating ("G" = general audiences). Keep "G" for a
	## cozy all-ages game; see docs/PRIVACY_POLICY.md on the Families policy.
	const MAX_AD_CONTENT_RATING := "G"
	## [DECIDE] true if the game is aimed at children (Google Play Families):
	## asks AdMob for child-directed, non-personalised ads.
	const CHILD_DIRECTED := false

	var consent: AdConsent
	var _ad = null        # the plugin's RewardedAd (untyped on purpose)
	var _init_listener: Object = null
	var _started := false     # the SDK was told to start
	var _sdk_ready := false
	var _loading := false
	var _generation := 0      # goes up when consent changes; older ads are dropped
	var _earned := false

	static func available() -> bool:
		if OS.get_name() != "Android" or not Engine.has_singleton(ANDROID_SINGLETON):
			return false
		for c in NEEDED_CLASSES:
			if _class(c) == null:
				return false
		return true

	static func _class(name: String) -> Script:
		for info in ProjectSettings.get_global_class_list():
			if info.get("class", "") == name:
				return load(info.path) as Script
		return null

	static func _has_func(script: Script, fn: String) -> bool:
		for m in script.get_script_method_list():
			if m.get("name", "") == fn:
				return true
		return false

	func start() -> void:
		var params_class := _class("ConsentRequestParameters")
		var params: Object = params_class.new() if params_class != null else null
		if params != null:
			params.set("tag_for_under_age_of_consent", CHILD_DIRECTED)
		consent = AdConsent.new(_class("UserMessagingPlatform"), params)
		consent.finished.connect(_on_consent_finished)
		consent.gather()

	## Runs after every consent round, including a changed answer in Settings.
	func _on_consent_finished() -> void:
		_drop_ad()   # it was requested under the old answer
		if not consent.can_request_ads():
			if consent.should_retry():
				_after(RETRY_SEC, func(): consent.gather(false))
		elif _started:
			load_ad()
		else:
			_start_sdk()

	func _start_sdk() -> void:
		_started = true
		_init_listener = _class("OnInitializationCompleteListener").new()
		_init_listener.set("on_initialization_complete", func(_status): _on_sdk_ready())
		_class("MobileAds").call("initialize", _init_listener)
		_after(INIT_TIMEOUT_SEC, _on_sdk_ready)

	func _on_sdk_ready() -> void:
		if _sdk_ready:
			return
		_sdk_ready = true
		_configure_requests()
		load_ad()

	func _drop_ad() -> void:
		_generation += 1
		_loading = false
		if _ad != null:
			_ad.call("destroy")
			_ad = null
			changed.emit()

	static func _after(seconds: float, what: Callable) -> void:
		(Engine.get_main_loop() as SceneTree).create_timer(seconds).timeout.connect(what)

	## Child-safety request settings. Guarded: skipped if this plugin version
	## names things differently.
	func _configure_requests() -> void:
		var rc_class := _class("RequestConfiguration")
		if rc_class == null:
			push_warning("Ads: RequestConfiguration not found; ad content rating not set")
			return
		var rc: Object = rc_class.new()
		if "max_ad_content_rating" in rc:
			rc.set("max_ad_content_rating", MAX_AD_CONTENT_RATING)
		if CHILD_DIRECTED and "tag_for_child_directed_treatment" in rc:
			rc.set("tag_for_child_directed_treatment", 1)   # 1 = TRUE in the AdMob SDK
		var mobile_ads := _class("MobileAds")
		if _has_func(mobile_ads, "set_request_configuration"):
			mobile_ads.call("set_request_configuration", rc)

	func is_loaded() -> bool:
		return _ad != null

	func load_ad() -> void:
		if _loading or _ad != null or not _sdk_ready or not consent.can_request_ads():
			return
		_loading = true
		var generation := _generation
		var cb: Object = _class("RewardedAdLoadCallback").new()
		cb.set("on_ad_failed_to_load", func(err):
			if generation != _generation:
				return
			_loading = false
			push_warning("Ads: rewarded ad failed to load: %s" % str(err.get("message") if err is Object else err))
			_after(RETRY_SEC, load_ad))
		cb.set("on_ad_loaded", func(ad):
			if generation != _generation:
				ad.call("destroy")
				return
			_loading = false
			_ad = ad
			changed.emit())
		var loader: Object = _class("RewardedAdLoader").new()
		loader.call("load", REWARDED_UNIT_ANDROID, _class("AdRequest").new(), cb)

	## Shows the loaded ad; returns true if the reward was earned.
	func show_ad() -> bool:
		if _ad == null:
			return false
		var ad = _ad
		_ad = null
		_earned = false
		var content: Object = _class("FullScreenContentCallback").new()
		content.set("on_ad_dismissed_full_screen_content", func(): _closed.emit())
		content.set("on_ad_failed_to_show_full_screen_content", func(_err): _closed.emit())
		ad.set("full_screen_content_callback", content)
		var listener: Object = _class("OnUserEarnedRewardListener").new()
		listener.set("on_user_earned_reward", func(_item): _earned = true)
		ad.call("show", listener)
		await _closed
		# The reward callback can arrive just after the dismiss callback.
		await (Engine.get_main_loop() as SceneTree).create_timer(0.3).timeout
		if ad.has_method("destroy"):
			ad.call("destroy")
		load_ad()
		return _earned

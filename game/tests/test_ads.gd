extends SceneTree
## Headless checks for ad consent (core/ad_consent.gd) with a fake UMP: no ad may
## be requested before the player's answer is known, and retries never show the
## message. The real plugin and a real ad still need a phone.
## Run: godot --path game --headless -s res://tests/test_ads.gd

var _failures := 0


class FakeForm:
	extends RefCounted
	var info: FakeInfo
	var shown := 0
	var error: Variant = null

	func show(on_dismissed: Callable) -> void:
		shown += 1
		if error == null:
			info.status = AdConsent.STATUS_OBTAINED
		on_dismissed.call(error)


class FakeInfo:
	extends RefCounted
	var status := 0
	var status_after_update := 0
	var form_available := true
	var privacy_options := 0
	var fails := false
	var updates := 0

	func update(_params: Object, ok: Callable, failed: Callable) -> void:
		updates += 1
		if fails:
			failed.call({"message": "offline (expected in this test)"})
			return
		status = status_after_update
		ok.call()

	func get_consent_status() -> int:
		return status

	func get_is_consent_form_available() -> bool:
		return form_available

	func get_privacy_options_requirement_status() -> int:
		return privacy_options


class FakeUmp:
	extends RefCounted
	var consent_information := FakeInfo.new()
	var form := FakeForm.new()
	var options_shown := 0

	func load_consent_form(ok: Callable, _failed: Callable) -> void:
		form.info = consent_information
		ok.call(form)

	func show_privacy_options_form(on_dismissed: Callable) -> void:
		options_shown += 1
		on_dismissed.call(null)


func _initialize() -> void:
	_test_not_required()
	_test_required()
	_test_no_answer()
	_test_offline_then_retry()
	_test_privacy_options()
	_test_missing_classes()
	if _failures:
		printerr("Ads: %d check(s) FAILED" % _failures)
	else:
		print("Ads: all checks passed")
	quit(1 if _failures else 0)


func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: " + what)


## [consent, ump, rounds]: rounds[0] counts `finished`.
func _make(status_after_update: int) -> Array:
	var ump := FakeUmp.new()
	ump.consent_information.status_after_update = status_after_update
	var consent := AdConsent.new(ump, RefCounted.new())
	var rounds := [0]
	consent.finished.connect(func(): rounds[0] += 1)
	return [consent, ump, rounds]


func _test_not_required() -> void:
	var t := _make(AdConsent.STATUS_NOT_REQUIRED)
	var c: AdConsent = t[0]
	_check(not c.can_request_ads(), "no ads before Google has answered")
	c.gather()
	_check(c.can_request_ads(), "ads allowed where consent isn't needed")
	_check(t[1].form.shown == 0, "no message where consent isn't needed")
	_check(t[2][0] == 1, "finished once")


func _test_required() -> void:
	var t := _make(AdConsent.STATUS_REQUIRED)
	var c: AdConsent = t[0]
	c.gather()
	_check(t[1].form.shown == 1, "message shown where consent is needed")
	_check(c.can_request_ads() and t[2][0] == 1, "ads allowed after the answer")


func _test_no_answer() -> void:
	var t := _make(AdConsent.STATUS_REQUIRED)
	var c: AdConsent = t[0]
	t[1].form.error = {"message": "closed without an answer (expected in this test)"}
	c.gather()
	_check(not c.can_request_ads() and t[2][0] == 1, "no ads without an answer")
	t = _make(AdConsent.STATUS_REQUIRED)
	c = t[0]
	t[1].consent_information.form_available = false
	c.gather()
	_check(not c.can_request_ads() and t[2][0] == 1, "no ads if the message isn't set up in AdMob")


func _test_offline_then_retry() -> void:
	var t := _make(AdConsent.STATUS_REQUIRED)
	var c: AdConsent = t[0]
	var info: FakeInfo = t[1].consent_information
	info.fails = true
	c.gather()
	_check(c.should_retry() and not c.can_request_ads(), "no ads while offline, and worth a retry")
	info.fails = false
	c.gather(false)
	_check(info.updates == 2 and t[1].form.shown == 0, "a retry never shows the message")
	_check(not c.can_request_ads(), "still no ads: consent is needed and not given")
	_check(not c.should_retry(), "no more retries once an answer is known to be needed")
	info.status_after_update = AdConsent.STATUS_NOT_REQUIRED
	c.gather(false)
	_check(c.can_request_ads(), "a retry can find that consent isn't needed")


func _test_privacy_options() -> void:
	var t := _make(AdConsent.STATUS_OBTAINED)
	var c: AdConsent = t[0]
	_check(not c.privacy_options_required(), "no Privacy choices button by default")
	t[1].consent_information.privacy_options = AdConsent.PRIVACY_OPTIONS_REQUIRED
	_check(c.privacy_options_required(), "Privacy choices button where required")
	c.show_privacy_options()
	_check(t[1].options_shown == 1 and t[2][0] == 1, "changing the answer ends in finished")


func _test_missing_classes() -> void:
	var c := AdConsent.new(null, null)
	var rounds := [0]
	c.finished.connect(func(): rounds[0] += 1)
	c.gather()
	_check(rounds[0] == 1 and not c.can_request_ads(), "no consent classes, no ads")

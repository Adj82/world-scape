class_name AdConsent
extends RefCounted
## Ad consent for the EEA, the UK and Switzerland, through Google's User
## Messaging Platform (UMP), which ships inside the Poing AdMob plugin.
## No ad may be requested until can_request_ads() is true.
##
## The plugin's classes are passed in, never named, so the game compiles without
## the plugin and test_ads.gd can pass fakes. The message itself is written in
## the AdMob console (Privacy & messaging); docs/ANDROID_BUILD.md §4.

## A gather() round ended (consent given, not needed, or no answer yet).
signal finished

# The plugin's ConsentInformation enums.
const STATUS_UNKNOWN := 0
const STATUS_NOT_REQUIRED := 1
const STATUS_REQUIRED := 2
const STATUS_OBTAINED := 3
const PRIVACY_OPTIONS_REQUIRED := 2

var _ump: Object      # UserMessagingPlatform: a class used through its static members
var _params: Object   # a ConsentRequestParameters
var _info: Object     # its ConsentInformation
var _show_form := true
var _busy := false


func _init(ump: Object, params: Object) -> void:
	_ump = ump
	_params = params
	if _ump != null:
		_info = _ump.get("consent_information")


## Asks Google whether this player needs a consent message, and shows it if so.
## show_form = false only refreshes the status: used by retries, so the message
## never pops up over a level.
func gather(show_form: bool = true) -> void:
	if _busy:
		return
	if _info == null or _params == null:
		push_warning("Ads: the plugin has no consent classes, so no ads will be requested")
		finished.emit()
		return
	_busy = true
	_show_form = show_form
	_info.call("update", _params, _on_updated, _on_failed)


## True once consent isn't needed here, or the player has answered the message.
## "Answered" includes "no": Google's SDK reads the answer and limits the ads.
func can_request_ads() -> bool:
	if _info == null:
		return false
	return int(_info.call("get_consent_status")) in [STATUS_NOT_REQUIRED, STATUS_OBTAINED]


## True if Google couldn't be reached, so asking again later can help. When an
## answer is needed but missing, the message comes back at the next launch.
func should_retry() -> bool:
	return _info != null and int(_info.call("get_consent_status")) == STATUS_UNKNOWN


## True where the law gives the player a way to change their answer later. The
## Settings popup then shows a "Privacy choices" button.
func privacy_options_required() -> bool:
	if _info == null:
		return false
	return int(_info.call("get_privacy_options_requirement_status")) == PRIVACY_OPTIONS_REQUIRED


## Opens the message again so the player can change their answer.
func show_privacy_options() -> void:
	if _busy or _ump == null:
		return
	_busy = true
	_ump.call("show_privacy_options_form", _on_form_closed)


func _on_updated() -> void:
	var needs_answer: bool = int(_info.call("get_consent_status")) == STATUS_REQUIRED
	if needs_answer and _show_form and bool(_info.call("get_is_consent_form_available")):
		_ump.call("load_consent_form", _on_form_loaded, _on_failed)
	else:
		_finish()


func _on_form_loaded(form: Object) -> void:
	form.call("show", _on_form_closed)


func _on_form_closed(error: Variant) -> void:
	if error != null:
		_warn(error)
	_finish()


func _on_failed(error: Variant) -> void:
	_warn(error)
	_finish()


func _finish() -> void:
	_busy = false
	finished.emit()


static func _warn(error: Variant) -> void:
	push_warning("Ads: consent: %s" % str(error.get("message") if error is Object else error))

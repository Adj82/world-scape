extends SceneTree
## Lists what still has to change before an upload to Google Play. Exits non-zero
## while anything is left. The steps are in docs/ANDROID_BUILD.md §7.
## Run: godot --path game --headless -s res://tools/release_check.gd

## Google Play, new apps and updates since 31 Aug 2026. Check it before a release:
## https://support.google.com/googleplay/android-developer/answer/11926878
const PLAY_TARGET_SDK := 36
## Google's own test ids start with this publisher number.
const TEST_PUBLISHER := "ca-app-pub-3940256099942544"

var _left := 0


func _initialize() -> void:
	var cfg := ConfigFile.new()
	if cfg.load("res://export_presets.cfg") != OK:
		_need(false, "export_presets.cfg can't be read", "")
		quit(1)
		return
	var o := "preset.0.options"
	var package := str(cfg.get_value(o, "package/unique_name", ""))
	_need(package != "" and not package.begins_with("com.example."), "Package name", "still %s; it can never change after the first upload" % package)
	var sdk := int(str(cfg.get_value(o, "gradle_build/target_sdk", "0")))
	_need(sdk >= PLAY_TARGET_SDK, "Target Android version", "is API %d, Google Play wants %d or higher" % [sdk, PLAY_TARGET_SDK])
	_need(int(cfg.get_value(o, "gradle_build/export_format", 0)) == 1, "Export format", "is APK, Google Play only takes AAB")
	_need(AppInfo.PRIVACY_POLICY_URL.begins_with("https://"), "Privacy policy link", "is empty in core/app_info.gd")

	# Read as text: ads.gd names autoloads, which -s scripts can't compile.
	var ads := FileAccess.get_file_as_string("res://core/ads.gd")
	_need(not ads.contains(TEST_PUBLISHER), "Rewarded ad unit id", "is Google's test id in core/ads.gd")
	_need(not ads.contains("STUB_IN_RELEASE := true"), "Fake ads", "are switched on for release builds")
	_need(DirAccess.dir_exists_absolute("res://addons/admob"), "AdMob plugin", "isn't installed, so a release build shows no ads")
	var app_id := str(ProjectSettings.get_setting("admob/general/android/app_id", ""))
	_need(app_id != "" and not app_id.begins_with(TEST_PUBLISHER), "AdMob app id", "is missing or Google's test id (Project Settings > AdMob)")

	print("Release check: %s" % ("ready" if _left == 0 else "%d thing(s) left" % _left))
	quit(1 if _left else 0)


func _need(ok: bool, what: String, problem: String) -> void:
	if not ok:
		_left += 1
	print("%s %s%s" % ["[ok]  " if ok else "[todo]", what, "" if ok else ": " + problem])

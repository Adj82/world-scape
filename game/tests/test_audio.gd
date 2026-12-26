extends SceneTree
## Headless checks for the audio assets and the music system.
## Run: godot --path game --headless -s res://tests/test_audio.gd
##
## 1. Every expected music track and sound effect exists, has the right format,
##    music loops seamlessly (import loop flag) and SFX do not loop.
## 2. The live "Audio" autoload follows scenes, respects the music setting,
##    does not restart a playing track, keeps an explicit track, and ducks.
##    Settings are changed in memory only (never saved), then restored.

const MUSIC := ["mansion", "potion_sort", "seance", "cursed_vines", "finale"]
const SFX := ["tap", "pour", "chime", "error", "swish", "coin", "win", "sparkle", "ghost",
	"fanfare", "unlock", "page", "daily", "reward",
	"tick", "note", "creak", "tinkle", "rustle", "knock", "boing", "shutter", "bong",
	"sneeze", "crunch", "blop", "hum", "poof", "flutter", "giggle"]
## Tracks that grow in layers: <track>_layer1 .. _layerN play in sync on top.
const LAYERED := {"mansion": 8}
const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"
## The shipped tracks are stereo OGG (docs/AUDIO.md); a WAV dropped in as a
## stand-in must stay short, mono 22050 Hz and under 2 MB.
const WAV_MUSIC := {"min_s": 30.0, "max_s": 45.0, "max_bytes": 2 * 1024 * 1024}
const OGG_MUSIC := {"min_s": 30.0, "max_s": 180.0, "max_bytes": 3 * 1024 * 1024}

var _failures := 0


func _initialize() -> void:
	_test_music_files()
	_test_layer_files()
	_test_sfx_files()
	await _test_music_system()
	if _failures:
		printerr("Audio: %d check(s) FAILED" % _failures)
	else:
		print("Audio: all checks passed")
	quit(1 if _failures else 0)


func _check(cond: bool, what: String) -> void:
	if not cond:
		_failures += 1
		printerr("FAIL: " + what)


func _find(dir: String, name: String) -> String:
	for ext in ["ogg", "wav"]:
		if ResourceLoader.exists(dir + name + "." + ext):
			return dir + name + "." + ext
	return ""


# ---------- assets ----------

func _test_music_files() -> void:
	for track in MUSIC:
		var path := _find(MUSIC_DIR, track)
		_check(path != "", "music '%s' exists" % track)
		if path == "":
			continue
		var lim: Dictionary = WAV_MUSIC if path.ends_with(".wav") else OGG_MUSIC
		var bytes := FileAccess.get_file_as_bytes(path).size()
		_check(bytes <= lim.max_bytes, "%s is at most %d bytes (%d)" % [path, lim.max_bytes, bytes])
		var s: AudioStream = load(path)
		_check(s != null, "%s loads" % path)
		if s == null:
			continue
		var length := s.get_length()
		_check(length >= lim.min_s and length <= lim.max_s,
			"%s is %d-%d s long (%.1f)" % [path, lim.min_s, lim.max_s, length])
		if s is AudioStreamWAV:
			var w := s as AudioStreamWAV
			_check(w.loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s imports with loop_mode Forward" % path)
			var frames := int(round(length * w.mix_rate))
			_check(w.loop_begin == 0, "%s loops from the first frame" % path)
			_check(abs(w.loop_end - frames) <= 1, "%s loops at its last frame (%d vs %d)" % [path, w.loop_end, frames])
			var fmt := _wav_format(path)
			_check(fmt == [1, 22050, 16], "%s is mono 22050 Hz 16-bit (got %s)" % [path, fmt])
		else:
			_check(bool(s.get("loop")), "%s imports with loop on" % path)


func _loops(s: AudioStream) -> bool:
	if s is AudioStreamWAV:
		return (s as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD
	return bool(s.get("loop"))


func _test_layer_files() -> void:
	for track in LAYERED:
		var base: AudioStream = load(_find(MUSIC_DIR, track))
		for i in range(1, LAYERED[track] + 1):
			var name := "%s_layer%d" % [track, i]
			var path := _find(MUSIC_DIR, name)
			_check(path != "", "layer '%s' exists" % name)
			if path == "":
				continue
			var s: AudioStream = load(path)
			_check(s != null and base != null and absf(s.get_length() - base.get_length()) < 0.001,
				"%s is exactly as long as %s" % [name, track])
			_check(s != null and _loops(s), "%s imports with loop on" % path)
			if s is AudioStreamWAV:
				_check((s as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD, "%s imports with loop_mode Forward" % path)
				_check(_wav_format(path) == [1, 22050, 16], "%s is mono 22050 Hz 16-bit" % path)
				_check(FileAccess.get_file_as_bytes(path).size() <= WAV_MUSIC.max_bytes, "%s is at most 2 MB" % path)
		_check(_find(MUSIC_DIR, "%s_layer%d" % [track, LAYERED[track] + 1]) == "", "%s has exactly %d layers" % [track, LAYERED[track]])


func _test_sfx_files() -> void:
	for sfx in SFX:
		var path := _find(SFX_DIR, sfx)
		_check(path != "", "sfx '%s' exists" % sfx)
		if path == "":
			continue
		var s: AudioStream = load(path)
		_check(s != null, "%s loads" % path)
		if s == null:
			continue
		_check(s.get_length() > 0.02 and s.get_length() <= 3.0, "%s is a short one-shot (%.2f s)" % [path, s.get_length()])
		if s is AudioStreamWAV:
			_check((s as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_FORWARD, "%s does not loop" % path)
			var fmt := _wav_format(path)
			_check(fmt.size() == 3 and fmt[0] <= 2 and fmt[1] >= 22050 and fmt[1] <= 48000 and fmt[2] == 16,
				"%s is 16-bit PCM, 22.05-48 kHz (got %s)" % [path, fmt])
		else:
			_check(not bool(s.get("loop")), "%s does not loop" % path)


## [channels, sample rate, bits] from the RIFF "fmt " chunk of the source
## file (not Godot's imported copy); [] if it is not a readable WAV.
func _wav_format(path: String) -> Array:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null or f.get_buffer(4).get_string_from_ascii() != "RIFF":
		return []
	f.get_32()
	if f.get_buffer(4).get_string_from_ascii() != "WAVE":
		return []
	while f.get_position() + 8 <= f.get_length():
		var id := f.get_buffer(4).get_string_from_ascii()
		var size := f.get_32()
		if id == "fmt ":
			f.get_16()   # format tag
			var ch := f.get_16()
			var rate := f.get_32()
			f.get_32()   # byte rate
			f.get_16()   # block align
			return [ch, rate, f.get_16()]
		f.seek(f.get_position() + size + (size & 1))
	return []


# ---------- the live music system ----------

func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _scene(path: String) -> Node:
	var n := Control.new()
	n.scene_file_path = path
	root.add_child(n)
	return n


func _test_music_system() -> void:
	await _frames(2)
	var audio: Node = root.get_node_or_null("Audio")
	var gs: Node = root.get_node_or_null("GameState")
	_check(audio != null and gs != null, "Audio and GameState autoloads are running")
	if audio == null or gs == null:
		return
	var saved: Dictionary = gs.settings.duplicate()
	gs.settings["music"] = true   # in memory only: never saved
	gs.settings["sfx"] = true
	await _frames(2)

	var hub := _scene("res://main.tscn")
	await _frames(1)
	_check(audio.current_track() == "mansion", "hub plays 'mansion' (got '%s')" % audio.current_track())

	hub.queue_free()
	var game := _scene("res://minigames/seance/seance.tscn")
	await _frames(1)
	_check(audio.current_track() == "seance", "Séance scene plays 'seance' (got '%s')" % audio.current_track())
	var players: Array = audio._music
	_check(players[audio._active].stream != null and _loops(players[audio._active].stream),
		"the playing music stream loops")

	game.queue_free()
	var unknown := _scene("res://minigames/not_a_game/not_a_game.tscn")
	await _frames(1)
	_check(audio.current_track() == "mansion", "a game without a track falls back to 'mansion'")

	audio.play_music("finale")
	var active: int = audio._active
	var stream: AudioStream = players[active].stream
	await _frames(5)
	_check(audio.current_track() == "finale", "an explicit track sticks while the scene stays")
	audio.play_music("finale")
	_check(audio._active == active and players[active].stream == stream, "same track again does not restart")

	gs.settings["music"] = false
	await _frames(2)
	_check(audio.current_track() == "", "music setting off stops the music")
	await create_timer(1.3).timeout
	_check(not players[0].playing and not players[1].playing, "both music players are stopped after the fade")
	gs.settings["music"] = true
	await _frames(2)
	_check(audio.current_track() == "finale", "music setting on resumes the wanted track")

	var bus := AudioServer.get_bus_index("Music")
	_check(bus >= 0 and AudioServer.get_bus_index("SFX") >= 0, "Music and SFX buses exist")
	var base := AudioServer.get_bus_volume_db(bus)
	audio.play("win")
	await create_timer(0.4).timeout
	_check(AudioServer.get_bus_volume_db(bus) < base - 5.0, "'win' ducks the music")
	await create_timer(1.6).timeout
	_check(absf(AudioServer.get_bus_volume_db(bus) - base) < 0.1, "music comes back after the duck")

	# Layers: the hub music plays its stems in sync and fades them in.
	var sync: AudioStream = audio._music_stream("mansion")
	_check(sync is AudioStreamSynchronized and (sync as AudioStreamSynchronized).stream_count == LAYERED.mansion + 1,
		"'mansion' plays as a base plus %d synced layers" % LAYERED.mansion)
	if sync is AudioStreamSynchronized:
		var ss := sync as AudioStreamSynchronized
		audio.set_music_layers("mansion", 3, 0.0)
		var ok := true
		for i in range(1, ss.stream_count):
			var db := ss.get_sync_stream_volume(i)
			ok = ok and ((db > -0.1) if i <= 3 else (db < -60.0))
		_check(ok and ss.get_sync_stream_volume(0) > -0.1, "set_music_layers(3) makes exactly layers 1-3 audible")
		audio.set_music_layers("mansion", 5, 0.3)
		await create_timer(0.5).timeout
		_check(ss.get_sync_stream_volume(5) > -0.1 and ss.get_sync_stream_volume(6) < -60.0, "layers fade in over time")
		# Finale solos: one ghost's layers forward, the base soft, the rest silent.
		audio.solo_music_layers("mansion", [7, 8], audio.SOLO_BASE, audio.SOLO_BOOST, 0.0)
		ok = absf(ss.get_sync_stream_volume(0) - linear_to_db(audio.SOLO_BASE)) < 0.1
		for i in range(1, ss.stream_count):
			var db := ss.get_sync_stream_volume(i)
			ok = ok and ((absf(db - linear_to_db(audio.SOLO_BOOST)) < 0.1) if i >= 7 else (db < -60.0))
		_check(ok, "solo_music_layers([7, 8]) plays only layers 7 and 8, boosted, over a soft base")
		audio.solo_music_layers("mansion", [], audio.SOLO_BASE, audio.SOLO_BOOST, 0.0)
		_check(ss.get_sync_stream_volume(0) > -0.1 and ss.get_sync_stream_volume(1) < -60.0 and ss.get_sync_stream_volume(8) < -60.0,
			"a solo with no layers leaves the base alone")
		audio.set_music_layers("mansion", 8, 0.0)
		_check(ss.get_sync_stream_volume(0) > -0.1 and absf(ss.get_sync_stream_volume(8)) < 0.1
			and is_equal_approx(audio.layer_gain("mansion", 8), 1.0), "set_music_layers() brings back the normal mix after a solo")
		audio.set_music_layers("mansion", 0, 0.0)
		_check(audio.get_music_layers("mansion") == 0, "layers can all be switched off")

	# Muffle: a low-pass on the Music bus, cleared by every new scene.
	audio.set_muffle(1.0, 0.0)
	var lp: AudioEffect = AudioServer.get_bus_effect(bus, 0) if AudioServer.get_bus_effect_count(bus) > 0 else null
	_check(lp is AudioEffectLowPassFilter, "the Music bus has a low-pass filter")
	if lp is AudioEffectLowPassFilter:
		_check(AudioServer.is_bus_effect_enabled(bus, 0) and absf((lp as AudioEffectLowPassFilter).cutoff_hz - 1100.0) < 1.0,
			"muffle 1 cuts the music at 1100 Hz (%.0f)" % (lp as AudioEffectLowPassFilter).cutoff_hz)
		audio.set_muffle(0.5, 0.0)
		var mid := (lp as AudioEffectLowPassFilter).cutoff_hz
		_check(mid > 3000.0 and mid < 6000.0, "muffle 0.5 sits in between (%.0f Hz)" % mid)
	var other := _scene("res://minigames/potion_sort/potion_sort.tscn")
	await _frames(1)
	_check(audio.get_muffle() == 0.0 and not AudioServer.is_bus_effect_enabled(bus, 0), "a new scene clears the muffle")
	other.queue_free()

	audio.stop_music(0.0)
	_check(audio.current_track() == "", "stop_music stops")
	unknown.queue_free()
	gs.settings = saved
	await _frames(2)

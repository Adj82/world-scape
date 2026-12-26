extends Node
## Autoload "Audio": sound effects, looping music and haptics, all respecting
## the player's settings (GameState "sfx", "music", "vibration").
##
## SFX:   Audio.play("<name>")  -> assets/audio/sfx/<name>.(ogg|wav)
## Music: Audio.play_music("<track>") / Audio.stop_music()
##        -> assets/audio/music/<track>.(ogg|wav), always looped.
## Placeholders come from tools/make_sfx.py and tools/make_music.py; drop in
## real files with the same names (docs/AUDIO.md). Missing files are skipped
## silently, so code may name sounds before they exist.
##
## Music follows the current scene by itself: the mansion hub plays
## `hub_track` ("mansion"), a mini-game plays the track named after its id
## (falling back to "mansion"). That switch happens only when a new scene
## enters the tree, so an explicit play_music() (e.g. "finale") lasts until
## the player changes screen. Every Button in the game clicks automatically.
##
## Layers: a track with stems <track>_layer1, _layer2 ... next to it plays
## them all in sync (AudioStreamSynchronized) on top of <track> itself, and
## set_music_layers(track, n) makes the first n audible, fading. The hub
## music grows this way, one instrument per freed ghost (tools/make_music.py).
##
## Muffle: set_muffle(0..1) puts a low-pass filter on the Music bus, so a
## haunted room's music sounds as if it plays behind a wall; the hub sets it
## from the room's progress and every new scene clears it.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const EXTENSIONS := ["ogg", "wav"]        # first one found wins
const VOICES := 8

const SFX_BUS := "SFX"
const MUSIC_BUS := "Music"
const MUSIC_VOLUME_DB := -3.0             # music sits under the SFX
const DEFAULT_FADE := 1.0                 # seconds
const DUCK_SFX := ["win", "fanfare"]      # these briefly lower the music
const DUCK_DB := -6.0
const DUCK_HOLD := 0.9
const DUCK_RELEASE := 0.6
const MUFFLE_HZ := 1100.0                 # low-pass cutoff at muffle 1 (a fully haunted room)
const CLEAR_HZ := 20000.0                 # ... and at muffle 0
const MAX_LAYERS := 16
const LAYER_FADE := 3.0                   # seconds for a layer to fade in or out
const SOLO_BASE := 0.2                    # the base under a solo (-14 dB)
const SOLO_BOOST := 2.0                   # a solo layer is +6 dB over its normal mix
const SOLO_FADE := 1.2

## Track the hub (and any non-mini-game screen) plays. The mansion view can
## set this to "finale" once the whole mansion is restored.
var hub_track := "mansion"

var _sfx_streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0

var _music: Array[AudioStreamPlayer] = []  # two players for crossfades
var _fades: Array[Tween] = [null, null]
var _active := 0                          # player holding the current track
var _wanted := ""                         # track the game asks for ("" = none)
var _playing := ""                        # track actually audible
var _music_on := true
var _resume := {}                         # track -> position when music was switched off
var _music_streams: Dictionary = {}
var _duck: Tween
var _music_base_db := MUSIC_VOLUME_DB     # Music bus level when not ducked
var _lowpass: AudioEffectLowPassFilter
var _muffle := 0.0
var _muffle_tween: Tween
var _layers: Dictionary = {}              # track -> how many layers are audible
var _layer_gain: Dictionary = {}          # "track:index" -> 0..1 gain now
var _layer_tweens: Dictionary = {}        # "track:index" -> Tween
var _layer_target: Dictionary = {}        # "track:index" -> gain the tween is heading to


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # keep fading while the game is paused
	_ensure_bus(SFX_BUS, 0.0)
	_ensure_bus(MUSIC_BUS, MUSIC_VOLUME_DB)
	_music_base_db = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(MUSIC_BUS))
	_lowpass = AudioEffectLowPassFilter.new()
	var music_bus := AudioServer.get_bus_index(MUSIC_BUS)
	AudioServer.add_bus_effect(music_bus, _lowpass, 0)
	_apply_muffle(0.0)
	# Fanfare, ghost and music can land together: catch the sum before it distorts.
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		p.bus = SFX_BUS
		add_child(p)
		_players.append(p)
	for i in 2:
		var m := AudioStreamPlayer.new()
		m.bus = MUSIC_BUS
		add_child(m)
		_music.append(m)
	_music_on = GameState.get_setting("music")
	get_tree().node_added.connect(_on_node_added)
	_pick_scene_track.call_deferred()


func _process(_delta: float) -> void:
	# Cheap live check, so music follows the setting whoever changes it.
	if bool(GameState.get_setting("music")) != _music_on:
		refresh_settings()


# ---------- sound effects ----------

func play(sfx: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if not GameState.get_setting("sfx"):
		return
	var stream := _sfx(sfx)
	if stream == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % VOICES
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.play()
	if sfx in DUCK_SFX:
		duck()


func vibrate(ms: int = 40) -> void:
	if GameState.get_setting("vibration"):
		Input.vibrate_handheld(ms)


# ---------- music ----------

## Crossfade to `track`. Asking for the track that is already playing does
## nothing (no restart). With music switched off it is remembered and starts
## when the player turns music back on.
func play_music(track: String, fade: float = DEFAULT_FADE) -> void:
	if track != "" and _music_stream(track) == null:
		push_warning("Audio: no music file for track '%s'." % track)
		return
	_wanted = track
	_apply_music(fade)


func stop_music(fade: float = DEFAULT_FADE) -> void:
	_wanted = ""
	_apply_music(fade)


func current_track() -> String:
	return _playing


func has_music(track: String) -> bool:
	return _find(MUSIC_DIR, track) != ""


## Re-read the settings now (the Settings popup calls this on every toggle).
func refresh_settings() -> void:
	var on := bool(GameState.get_setting("music"))
	if on == _music_on:
		return
	_music_on = on
	if not on and _playing != "":
		_resume[_playing] = _music[_active].get_playback_position()
	_apply_music(DEFAULT_FADE)


## Lower the music for a moment so a jingle can shine (-6 dB for ~1 s).
func duck(hold: float = DUCK_HOLD) -> void:
	var bus := AudioServer.get_bus_index(MUSIC_BUS)
	if bus < 0:
		return
	if _duck:
		_duck.kill()
	var set_db := func(db: float) -> void: AudioServer.set_bus_volume_db(bus, db)
	var low := _music_base_db + DUCK_DB
	_duck = create_tween()
	_duck.tween_method(set_db, AudioServer.get_bus_volume_db(bus), low, 0.12)
	_duck.tween_interval(hold)
	_duck.tween_method(set_db, low, _music_base_db, DUCK_RELEASE)


## Make the first `count` layers of a layered track audible (the rest fade
## out). Works before the track plays too: it starts at that mix.
func set_music_layers(track: String, count: int, fade: float = LAYER_FADE) -> void:
	_layers[track] = maxi(0, count)
	var stream: AudioStream = _music_streams.get(track)
	if not stream is AudioStreamSynchronized:
		return
	var sync := stream as AudioStreamSynchronized
	_fade_layer(track, sync, 0, 1.0, fade)
	for i in range(1, sync.stream_count):
		_fade_layer(track, sync, i, 1.0 if i <= count else 0.0, fade)


## Bring some layers forward on their own (louder by `boost`), the base soft
## underneath at `base` (0..1) and every other layer silent. An empty `layers`
## leaves the base alone at full. set_music_layers() returns to the normal mix.
## The finale uses it so each ghost's instrument plays under their farewell.
func solo_music_layers(track: String, layers: Array, base: float = SOLO_BASE, boost: float = SOLO_BOOST,
		fade: float = SOLO_FADE) -> void:
	var stream: AudioStream = _music_stream(track)
	if not stream is AudioStreamSynchronized:
		return
	var sync := stream as AudioStreamSynchronized
	_fade_layer(track, sync, 0, base if not layers.is_empty() else 1.0, fade)
	for i in range(1, sync.stream_count):
		_fade_layer(track, sync, i, boost if layers.has(i) else 0.0, fade)


## The gain (0..1, or more when boosted) a layer is at or heading to; 0 is the base.
func layer_gain(track: String, i: int) -> float:
	var key := "%s:%d" % [track, i]
	return _layer_target.get(key, _layer_gain.get(key, 1.0 if i == 0 else 0.0))


func get_music_layers(track: String) -> int:
	return _layers.get(track, 0)


## How many layer stems a track has (0 for a plain track).
func layer_count(track: String) -> int:
	var n := 0
	while n < MAX_LAYERS and _find(MUSIC_DIR, "%s_layer%d" % [track, n + 1]) != "":
		n += 1
	return n


func _fade_layer(track: String, sync: AudioStreamSynchronized, i: int, to: float, time: float) -> void:
	var key := "%s:%d" % [track, i]
	if _layer_tweens.get(key):
		(_layer_tweens[key] as Tween).kill()
	_layer_target[key] = to
	var set_gain := func(g: float) -> void:
		_layer_gain[key] = g
		sync.set_sync_stream_volume(i, linear_to_db(maxf(g, 0.0001)))
	var from: float = _layer_gain.get(key, 1.0 if i == 0 else 0.0)
	if time <= 0.0 or is_equal_approx(from, to):
		set_gain.call(to)
		_layer_tweens.erase(key)
		return
	var tw := create_tween()
	tw.tween_method(set_gain, from, to, time)
	_layer_tweens[key] = tw


## 0 = clear, 1 = muffled as if through a wall. Eases there over `time` s.
func set_muffle(amount: float, time: float = 0.8) -> void:
	amount = clampf(amount, 0.0, 1.0)
	if _muffle_tween:
		_muffle_tween.kill()
		_muffle_tween = null
	if time <= 0.0:
		_apply_muffle(amount)
		return
	_muffle_tween = create_tween()
	_muffle_tween.tween_method(_apply_muffle, _muffle, amount, time)


func get_muffle() -> float:
	return _muffle


func _apply_muffle(v: float) -> void:
	_muffle = v
	var bus := AudioServer.get_bus_index(MUSIC_BUS)
	if bus < 0 or _lowpass == null:
		return
	_lowpass.cutoff_hz = CLEAR_HZ * pow(MUFFLE_HZ / CLEAR_HZ, v)   # even steps to the ear
	AudioServer.set_bus_effect_enabled(bus, 0, v > 0.001)


func _apply_music(fade: float) -> void:
	var target := _wanted if _music_on else ""
	if target == _playing:
		return
	# Fade out whatever plays now (it stops at the end of its fade).
	if _playing != "":
		_fade(_active, 0.0, fade)
	_playing = target
	if target == "":
		return
	_active = 1 - _active
	var p := _music[_active]
	p.stream = _music_stream(target)
	p.volume_db = linear_to_db(0.0001) if fade > 0.0 else 0.0
	p.play(_resume.get(target, 0.0))
	_resume.erase(target)
	_fade(_active, 1.0, fade)


func _fade(index: int, to: float, time: float) -> void:
	if _fades[index]:
		_fades[index].kill()
	var p := _music[index]
	if time <= 0.0:
		p.volume_db = linear_to_db(maxf(to, 0.0001))
		if to <= 0.0:
			p.stop()
		_fades[index] = null
		return
	var set_vol := func(v: float) -> void: p.volume_db = linear_to_db(maxf(v, 0.0001))
	var t := create_tween()
	t.tween_method(set_vol, db_to_linear(p.volume_db), to, time)
	if to <= 0.0:
		t.tween_callback(p.stop)
	_fades[index] = t


func _music_stream(track: String) -> AudioStream:
	if not _music_streams.has(track):
		var path := _find(MUSIC_DIR, track)
		var s: AudioStream = load(path) if path != "" else null
		if s:
			_make_looping(s)
			var layers := layer_count(track)
			if layers > 0:
				s = _layered(track, s, layers)
		_music_streams[track] = s
	return _music_streams[track]


## The base track plus its layer stems, mixed in sync; stem 0 is the base.
func _layered(track: String, base: AudioStream, layers: int) -> AudioStreamSynchronized:
	var sync := AudioStreamSynchronized.new()
	sync.stream_count = layers + 1
	sync.set_sync_stream(0, base)
	_layer_gain["%s:0" % track] = 1.0
	sync.set_sync_stream_volume(0, 0.0)
	var on: int = _layers.get(track, 0)
	for i in range(1, layers + 1):
		var stem: AudioStream = load(_find(MUSIC_DIR, "%s_layer%d" % [track, i]))
		_make_looping(stem)
		sync.set_sync_stream(i, stem)
		var g := 1.0 if i <= on else 0.0
		_layer_gain["%s:%d" % [track, i]] = g
		sync.set_sync_stream_volume(i, linear_to_db(maxf(g, 0.0001)))
	return sync


## The .import files already loop the shipped WAVs; this also covers real
## files dropped in without touching their import settings.
static func _make_looping(s: AudioStream) -> void:
	if s is AudioStreamWAV:
		var w := s as AudioStreamWAV
		if w.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(round(w.get_length() * w.mix_rate))
	elif "loop" in s:   # AudioStreamOggVorbis, AudioStreamMP3
		s.set("loop", true)


# ---------- scene following ----------

## Which track a scene root wants: the hub (and any other screen) plays
## hub_track; a mini-game plays the track named after its id if there is one.
func track_for(scene: Node) -> String:
	var id := ""
	if scene is MiniGame:
		id = (scene as MiniGame).game_id
	var path := scene.scene_file_path
	if id == "" and path.begins_with("res://minigames/"):
		id = path.get_base_dir().get_file()
	if id != "" and has_music(id):
		return id
	return hub_track


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		node.pressed.connect(play.bind("tap", 1.0, -6.0))
	# A new scene root (from SceneRouter or change_scene_*) enters the tree
	# before its _ready(), so the scene can still override with play_music().
	elif node.get_parent() == get_tree().root and (node is MiniGame or node.scene_file_path != ""):
		set_muffle(0.0, 0.0)   # the hub sets its own in _ready()
		play_music(track_for(node))


func _pick_scene_track() -> void:
	var scene := get_tree().current_scene
	if scene and _wanted == "":
		play_music(track_for(scene))


func _sfx(sfx: String) -> AudioStream:
	if not _sfx_streams.has(sfx):
		var path := _find(SFX_DIR, sfx)
		_sfx_streams[sfx] = load(path) if path != "" else null
	return _sfx_streams[sfx]


static func _find(dir: String, name: String) -> String:
	for ext in EXTENSIONS:
		var path: String = dir + name + "." + ext
		if ResourceLoader.exists(path):
			return path
	return ""


static func _ensure_bus(bus_name: String, volume_db: float) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")
	AudioServer.set_bus_volume_db(idx, volume_db)

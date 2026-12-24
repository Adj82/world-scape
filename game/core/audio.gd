extends Node
## Autoload "Audio": one-shot sound effects and haptics, respecting the
## player's settings. Sounds are assets/audio/sfx/<name>.wav (placeholders
## made by tools/make_sfx.py; drop in real files with the same names).
## Every Button in the game clicks automatically.

const SFX_DIR := "res://assets/audio/sfx/"
const VOICES := 8

var _streams: Dictionary = {}
var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	get_tree().node_added.connect(_on_node_added)


func play(sfx: String, pitch: float = 1.0, volume_db: float = 0.0) -> void:
	if not GameState.get_setting("sfx"):
		return
	var stream := _stream(sfx)
	if stream == null:
		return
	var p := _players[_next]
	_next = (_next + 1) % VOICES
	p.stream = stream
	p.pitch_scale = pitch
	p.volume_db = volume_db
	p.play()


func vibrate(ms: int = 40) -> void:
	if GameState.get_setting("vibration"):
		Input.vibrate_handheld(ms)


func _stream(sfx: String) -> AudioStream:
	if not _streams.has(sfx):
		var path := SFX_DIR + sfx + ".wav"
		_streams[sfx] = load(path) if ResourceLoader.exists(path) else null
	return _streams[sfx]


func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		node.pressed.connect(play.bind("tap", 1.0, -6.0))

class_name PotionBottleView
extends Control
## Draws one bottle and reports taps. Placeholder art: plain shapes until real art lands.

signal pressed(index: int)

const SIZE := Vector2(110, 340)
const NECK_H := 36.0
const LIFT := 36.0
const GLASS := Color(0.9, 0.95, 1.0, 0.85)
const CORK := Color(0.545, 0.353, 0.169)

## Potion colours by id. Mint/lilac/gold/brick come from docs/ART_STYLE.md.
static var PALETTE: Array[Color] = [
	Color("e8505b"), Color("f4c77b"), Color("7cc35a"), Color("4f8fe6"),
	Color("c9b6ff"), Color("a8f0e0"), Color("ff9f43"), Color("e66fd2"),
	Color("8b5a2b"), Color("f6eedc"), Color("2f8f83"), Color("7a4fc9"),
]

var index := 0
var _layers: Array = []
var _complete := false
var _selected := false
var _tween: Tween
var _lift := 0.0:
	set(value):
		_lift = value
		queue_redraw()


func _init() -> void:
	custom_minimum_size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_contents(layers: Array, complete: bool) -> void:
	_layers = layers.duplicate()
	_complete = complete
	queue_redraw()


func set_selected(value: bool) -> void:
	if value == _selected:
		return
	_selected = value
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "_lift", LIFT if value else 0.0, 0.12)


## Quick pour gesture: lean toward the target (dir = -1 left, 1 right) and back.
func tilt_toward(dir: float) -> void:
	pivot_offset = Vector2(SIZE.x / 2.0, SIZE.y)
	var tw := create_tween()
	tw.tween_property(self, "rotation", dir * 0.35, 0.12).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "rotation", 0.0, 0.2).set_ease(Tween.EASE_IN_OUT)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit(index)
		accept_event()


func _draw() -> void:
	var y := -_lift
	var neck := Rect2(SIZE.x * 0.3, y, SIZE.x * 0.4, NECK_H)
	var body := Rect2(8, y + NECK_H, SIZE.x - 16, SIZE.y - NECK_H - 8)
	if _complete:
		draw_rect(body.grow(10), Color(PALETTE[_layers[0]], 0.25))
	var h := body.size.y / PotionBoard.CAPACITY
	for i in _layers.size():
		draw_rect(Rect2(body.position.x, body.end.y - h * (i + 1), body.size.x, h), PALETTE[_layers[i]])
	draw_rect(body, GLASS, false, 4.0)
	if _complete:
		draw_rect(neck, CORK)
	else:
		draw_rect(neck, GLASS, false, 4.0)

class_name ZoomPanArea
extends Control
## A clipped window onto one content Control that can be zoomed and panned:
## two-finger pinch/drag on phones, mouse wheel + drag on desktop, trackpad
## magnify/pan gestures. A short press without movement is a tap, reported in
## the content's own coordinates. The content can never leave the window.
## The content should ignore the mouse: this area handles all input.

signal tapped(content_pos: Vector2)
signal view_changed(zoom: float)

const DRAG_THRESHOLD := 18.0     # px the finger may move and still count as a tap
const WHEEL_STEP := 1.15
const PAN_GESTURE_SPEED := 12.0

var content: Control
var zoom := 1.0
var max_zoom := 2.5
var _pan := Vector2.ZERO          # content position inside the area
var _touches: Dictionary = {}     # touch index -> position
var _multi := false               # 2+ fingers since the gesture began: no tap
var _pinch_dist := 0.0
var _pinch_mid := Vector2.ZERO
var _press_pos := Vector2.ZERO
var _last_pos := Vector2.ZERO
var _pressed := false
var _dragging := false
var _tween: Tween


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP


## Shows `c` (sized to `view_size`) at zoom 1, filling the window.
func set_content(c: Control, view_size: Vector2) -> void:
	if content != c:
		if content:
			remove_child(content)
		content = c
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(content)
	custom_minimum_size = view_size
	size = view_size
	content.size = view_size
	reset_view(false)


func reset_view(animate: bool = true) -> void:
	if _tween:
		_tween.kill()
	if animate and is_inside_tree():
		var from_zoom := zoom
		var from_pan := _pan
		_tween = create_tween()
		_tween.tween_method(func(k: float):
			zoom = lerpf(from_zoom, 1.0, k)
			_pan = from_pan.lerp(Vector2.ZERO, k)
			_apply(), 0.0, 1.0, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	else:
		zoom = 1.0
		_pan = Vector2.ZERO
		_apply()


func is_zoomed() -> bool:
	return zoom > 1.01


## Zooms by `factor`, keeping the point under `focus` (area coords) still.
func zoom_at(factor: float, focus: Vector2) -> void:
	var new_zoom := clampf(zoom * factor, 1.0, max_zoom)
	var p := (focus - _pan) / zoom
	zoom = new_zoom
	_pan = focus - p * zoom
	_apply()


## When zoomed in, slides the view so `content_pos` is near the middle.
func focus_on(content_pos: Vector2) -> void:
	if not is_zoomed():
		return
	_pan = size / 2.0 - content_pos * zoom
	_apply()


func content_to_area(content_pos: Vector2) -> Vector2:
	return _pan + content_pos * zoom


func _apply() -> void:
	if content == null:
		return
	var scaled := size * zoom
	_pan.x = clampf(_pan.x, size.x - scaled.x, 0.0)
	_pan.y = clampf(_pan.y, size.y - scaled.y, 0.0)
	content.scale = Vector2(zoom, zoom)
	content.position = _pan
	view_changed.emit(zoom)


func _gui_input(event: InputEvent) -> void:
	if content == null:
		return
	if event is InputEventScreenTouch:
		_on_touch(event)
	elif event is InputEventScreenDrag:
		_on_touch_drag(event)
	elif event is InputEventMouseButton:
		_on_mouse_button(event)
	elif event is InputEventMouseMotion:
		_on_mouse_motion(event)
	elif event is InputEventMagnifyGesture:
		zoom_at(event.factor, event.position)
	elif event is InputEventPanGesture:
		_pan -= event.delta * PAN_GESTURE_SPEED
		_apply()
	else:
		return
	accept_event()


# ---------- touch: only used for two-finger pinch / pan ----------
# (one finger arrives as emulated mouse events, handled below)

func _on_touch(e: InputEventScreenTouch) -> void:
	if e.pressed:
		_touches[e.index] = e.position
	else:
		_touches.erase(e.index)
	if _touches.size() >= 2:
		_multi = true
		_start_pinch()
	elif _touches.is_empty():
		_multi = false


func _on_touch_drag(e: InputEventScreenDrag) -> void:
	_touches[e.index] = e.position
	if _touches.size() < 2:
		return
	var pts := _two_touches()
	var dist := pts[0].distance_to(pts[1])
	var mid := (pts[0] + pts[1]) / 2.0
	if _pinch_dist > 1.0:
		zoom_at(dist / _pinch_dist, mid)
	_pan += mid - _pinch_mid
	_apply()
	_pinch_dist = dist
	_pinch_mid = mid


func _start_pinch() -> void:
	var pts := _two_touches()
	_pinch_dist = pts[0].distance_to(pts[1])
	_pinch_mid = (pts[0] + pts[1]) / 2.0


func _two_touches() -> Array[Vector2]:
	var keys := _touches.keys()
	keys.sort()
	var out: Array[Vector2] = []
	out.append(_touches[keys[0]])
	out.append(_touches[keys[1]])
	return out


# ---------- mouse (and the first finger): tap, drag to pan, wheel ----------

func _on_mouse_button(e: InputEventMouseButton) -> void:
	match e.button_index:
		MOUSE_BUTTON_LEFT:
			if e.pressed:
				_pressed = true
				_dragging = false
				_press_pos = e.position
				_last_pos = e.position
			else:
				if _pressed and not _dragging and not _multi:
					tapped.emit((e.position - _pan) / zoom)
				_pressed = false
				_dragging = false
		MOUSE_BUTTON_WHEEL_UP:
			if e.pressed:
				zoom_at(WHEEL_STEP, e.position)
		MOUSE_BUTTON_WHEEL_DOWN:
			if e.pressed:
				zoom_at(1.0 / WHEEL_STEP, e.position)


func _on_mouse_motion(e: InputEventMouseMotion) -> void:
	if not _pressed or _multi:
		return
	if not _dragging and e.position.distance_to(_press_pos) > DRAG_THRESHOLD:
		_dragging = true
	if _dragging:
		_pan += e.position - _last_pos
		_apply()
	_last_pos = e.position

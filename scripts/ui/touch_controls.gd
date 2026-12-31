class_name TouchControls
extends Control
## Multitouch overlay: left virtual stick, right-side camera drag and action buttons.

const JOYSTICK_CENTER := Vector2(0.17, 0.80)
const JOYSTICK_RADIUS := 0.14
const BUTTON_LAYOUT := {
	&"sprint": Vector2(0.46, 0.84),
	&"interact": Vector2(0.63, 0.82),
	&"jump": Vector2(0.77, 0.64),
	&"attack": Vector2(0.90, 0.80)
}

var sprint_pressed := false
var _move_vector := Vector2.ZERO
var _look_delta := Vector2.ZERO
var _touch_roles: Dictionary = {}
var _pending_actions: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()

func get_move_vector() -> Vector2:
	return _move_vector

func consume_look_delta() -> Vector2:
	var result := _look_delta
	_look_delta = Vector2.ZERO
	return result

func consume_action(action: StringName) -> bool:
	if not bool(_pending_actions.get(action, false)):
		return false
	_pending_actions.erase(action)
	return true

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_touch(event)
	elif event is InputEventScreenDrag:
		_handle_drag(event)

func _handle_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		var role := _classify_touch(event.position)
		if role.is_empty():
			return
		_touch_roles[event.index] = role
		if role == "move":
			_update_move(event.position)
		elif role == "sprint":
			sprint_pressed = true
		elif role.begins_with("action:"):
			var action := StringName(role.trim_prefix("action:"))
			_pending_actions[action] = true
		queue_redraw()
	else:
		var role := String(_touch_roles.get(event.index, ""))
		_touch_roles.erase(event.index)
		if role == "move":
			_move_vector = Vector2.ZERO
		elif role == "sprint":
			sprint_pressed = false
		queue_redraw()

func _handle_drag(event: InputEventScreenDrag) -> void:
	var role := String(_touch_roles.get(event.index, ""))
	match role:
		"move":
			_update_move(event.position)
		"look":
			_look_delta += event.relative
		"sprint":
			pass

func _classify_touch(position: Vector2) -> String:
	var viewport_size := get_viewport_rect().size
	var button_radius := _button_radius()
	for action in BUTTON_LAYOUT:
		var center: Vector2 = Vector2(BUTTON_LAYOUT[action]) * viewport_size
		if position.distance_to(center) <= button_radius * 1.35:
			return "sprint" if action == &"sprint" else "action:" + String(action)
	var joystick_center := JOYSTICK_CENTER * viewport_size
	if position.x <= viewport_size.x * 0.36 and position.y >= viewport_size.y * 0.53:
		return "move"
	if position.x >= viewport_size.x * 0.48 and position.y <= viewport_size.y * 0.72:
		return "look"
	return ""

func _update_move(position: Vector2) -> void:
	var viewport_size := get_viewport_rect().size
	var center := JOYSTICK_CENTER * viewport_size
	var radius := minf(viewport_size.x, viewport_size.y) * JOYSTICK_RADIUS
	_move_vector = ((position - center) / maxf(radius, 1.0)).limit_length(1.0)
	queue_redraw()

func _button_radius() -> float:
	return clampf(minf(size.x, size.y) * 0.065, 34.0, 58.0)

func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	var joystick_center := JOYSTICK_CENTER * viewport_size
	var joystick_radius := minf(viewport_size.x, viewport_size.y) * JOYSTICK_RADIUS
	draw_circle(joystick_center, joystick_radius, Color(0.08, 0.10, 0.12, 0.30))
	draw_arc(joystick_center, joystick_radius, 0.0, TAU, 48, Color(0.85, 0.90, 0.95, 0.65), 3.0)
	draw_circle(joystick_center + _move_vector * joystick_radius, joystick_radius * 0.38, Color(0.85, 0.90, 0.95, 0.55))
	for action in BUTTON_LAYOUT:
		var center: Vector2 = Vector2(BUTTON_LAYOUT[action]) * viewport_size
		var pressed := (action == &"sprint" and sprint_pressed) or bool(_pending_actions.get(action, false))
		draw_circle(center, _button_radius(), Color(0.08, 0.10, 0.12, 0.48 if pressed else 0.30))
		draw_arc(center, _button_radius(), 0.0, TAU, 40, Color(0.90, 0.94, 0.98, 0.72), 2.5)
		var labels := {&"sprint": "RUN", &"interact": "USE", &"jump": "JMP", &"attack": "ATK"}
		var font := get_theme_default_font()
		if font != null:
			draw_string(font, center + Vector2(-16.0, 7.0), String(labels[action]), HORIZONTAL_ALIGNMENT_CENTER, 34.0, 16, Color.WHITE)

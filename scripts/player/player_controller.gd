extends CharacterBody3D
## Temporary third-person controller for the foundation sandbox.
@export_category("Movement")
@export_range(0.5, 12.0, 0.1) var walk_speed := 4.0
@export_range(1.0, 18.0, 0.1) var sprint_speed := 6.5
@export_range(1.0, 40.0, 0.5) var acceleration := 18.0
@export_range(1.0, 40.0, 0.5) var deceleration := 22.0
@export var jump_velocity := 4.5
@export_category("Camera")
@export_range(0.001, 0.02, 0.001) var mouse_sensitivity := 0.004
@export_range(-80.0, -10.0, 1.0) var min_pitch_degrees := -65.0
@export_range(10.0, 80.0, 1.0) var max_pitch_degrees := 55.0
@onready var camera_pivot: Node3D = $CameraPivot
var _gravity: float = float(ProjectSettings.get_setting("physics/3d/default_gravity"))
func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera_pivot.rotate_x(-event.relative.y * mouse_sensitivity)
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x, deg_to_rad(min_pitch_degrees), deg_to_rad(max_pitch_degrees))
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var move_direction := (global_basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	var target_speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	var horizontal_target := move_direction * target_speed
	var rate := acceleration if input_vector.length_squared() > 0.0 else deceleration
	velocity.x = move_toward(velocity.x, horizontal_target.x, rate * delta)
	velocity.z = move_toward(velocity.z, horizontal_target.z, rate * delta)
	move_and_slide()

class_name PlayerMotor
extends RefCounted
## Owns locomotion and camera input; PlayerController retains gameplay commands and state.

var body: CharacterBody3D
var camera_pivot: Node3D
var touch_controls: TouchControls
var walk_speed := 4.0
var sprint_speed := 6.5
var acceleration := 18.0
var deceleration := 22.0
var jump_velocity := 4.5
var mouse_sensitivity := 0.004
var gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity"))

func configure(
    owner: CharacterBody3D,
    camera: Node3D,
    p_walk_speed: float,
    p_sprint_speed: float,
    p_acceleration: float,
    p_deceleration: float,
    p_jump_velocity: float,
    p_mouse_sensitivity: float
) -> void:
    body = owner
    camera_pivot = camera
    walk_speed = p_walk_speed
    sprint_speed = p_sprint_speed
    acceleration = p_acceleration
    deceleration = p_deceleration
    jump_velocity = p_jump_velocity
    mouse_sensitivity = p_mouse_sensitivity

func process_look() -> void:
    if not is_instance_valid(body) or not is_instance_valid(camera_pivot) or not is_instance_valid(touch_controls):
        return
    var look_delta := touch_controls.consume_look_delta()
    if look_delta != Vector2.ZERO:
        _apply_look(look_delta)

func handle_input(event: InputEvent) -> void:
    if not is_instance_valid(body) or not is_instance_valid(camera_pivot):
        return
    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        _apply_look(event.relative)
    elif event.is_action_pressed("ui_cancel") and not OS.has_feature("mobile"):
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
    elif event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func physics_step(delta: float) -> void:
    if not is_instance_valid(body):
        return
    var jump_pressed := Input.is_action_just_pressed("jump") or _consume_touch_action(&"jump")
    if not body.is_on_floor():
        body.velocity.y -= gravity * delta
    elif jump_pressed:
        body.velocity.y = jump_velocity

    var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
    if is_instance_valid(touch_controls):
        var touch_vector := touch_controls.get_move_vector()
        if touch_vector.length_squared() > input_vector.length_squared():
            input_vector = touch_vector

    var direction := (body.global_basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
    var sprinting := Input.is_action_pressed("sprint") or (is_instance_valid(touch_controls) and touch_controls.sprint_pressed)
    var target_velocity := direction * (sprint_speed if sprinting else walk_speed)
    var rate := acceleration if input_vector.length_squared() > 0.0 else deceleration
    body.velocity.x = move_toward(body.velocity.x, target_velocity.x, rate * delta)
    body.velocity.z = move_toward(body.velocity.z, target_velocity.z, rate * delta)
    body.move_and_slide()

func _consume_touch_action(action: StringName) -> bool:
    return is_instance_valid(touch_controls) and touch_controls.consume_action(action)

func _apply_look(delta: Vector2) -> void:
    body.rotate_y(-delta.x * mouse_sensitivity)
    camera_pivot.rotate_x(-delta.y * mouse_sensitivity)
    camera_pivot.rotation.x = clampf(camera_pivot.rotation.x, deg_to_rad(-65.0), deg_to_rad(55.0))

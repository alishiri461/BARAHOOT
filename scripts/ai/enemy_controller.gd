class_name EnemyController
extends CharacterBody3D

signal defeated

@export var max_health := 45.0
@export var move_speed := 2.2
@export var detection_range := 13.0
@export var attack_range := 1.5
@export var attack_damage := 8.0
@export var attack_interval := 1.25

var health := 45.0
var state: int = EnemyState.ID.IDLE
var _attack_timer := 0.0
var _target: Node3D
var _gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity"))

func _ready() -> void:
	health = max_health
	add_to_group("enemies")

func _physics_process(delta: float) -> void:
	if state == EnemyState.ID.DEAD:
		return
	_attack_timer = maxf(0.0, _attack_timer - delta)
	if not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group("player") as Node3D
	if not is_on_floor():
		velocity.y -= _gravity * delta
	if not is_instance_valid(_target):
		_set_state(EnemyState.ID.IDLE)
		_stop_horizontal(delta)
		move_and_slide()
		return
	var offset := _target.global_position - global_position
	offset.y = 0.0
	var distance := offset.length()
	if distance > detection_range:
		_set_state(EnemyState.ID.IDLE)
		_stop_horizontal(delta)
	elif distance > attack_range:
		_set_state(EnemyState.ID.CHASE)
		var direction := offset.normalized()
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
		look_at(Vector3(_target.global_position.x, global_position.y, _target.global_position.z))
	else:
		_set_state(EnemyState.ID.ATTACK)
		_stop_horizontal(delta)
		if _attack_timer <= 0.0 and _target.has_method("receive_damage"):
			_target.receive_damage(attack_damage)
			_attack_timer = attack_interval
	move_and_slide()

func receive_damage(amount: float) -> void:
	if amount <= 0.0 or state == EnemyState.ID.DEAD:
		return
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		_set_state(EnemyState.ID.DEAD)
		defeated.emit()
		queue_free()

func apply_damage(info: DamageInfo) -> void:
	if info != null:
		receive_damage(info.amount)

func _stop_horizontal(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)

func _set_state(next_state: int) -> void:
	state = next_state

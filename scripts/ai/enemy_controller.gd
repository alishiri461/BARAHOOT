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
var _attack_timer := 0.0
var _target: Node3D
var _gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity"))

func _ready() -> void:
	health = max_health
	add_to_group("enemies")

func _physics_process(delta: float) -> void:
	_attack_timer = maxf(0.0, _attack_timer - delta)
	if not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group("player") as Node3D
	if not is_on_floor():
		velocity.y -= _gravity * delta
	if is_instance_valid(_target):
		var offset := _target.global_position - global_position
		offset.y = 0.0
		if offset.length() <= detection_range:
			if offset.length() > attack_range:
				var direction := offset.normalized()
				velocity.x = direction.x * move_speed
				velocity.z = direction.z * move_speed
				look_at(Vector3(_target.global_position.x, global_position.y, _target.global_position.z))
			else:
				velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
				velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
				if _attack_timer <= 0.0 and _target.has_method("receive_damage"):
					_target.receive_damage(attack_damage)
					_attack_timer = attack_interval
		else:
			velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)
	move_and_slide()

func receive_damage(amount: float) -> void:
	if amount <= 0.0 or health <= 0.0:
		return
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		defeated.emit()
		queue_free()

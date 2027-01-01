class_name EnemyController
extends CharacterBody3D

signal defeated
signal loot_dropped(item_id: String, amount: int)

@export var entity_id := "enemy_01"
@export var max_health := 45.0
@export var move_speed := 2.2
@export var detection_range := 13.0
@export var attack_range := 1.5
@export var attack_damage := 8.0
@export var attack_interval := 1.25
@export_range(0.2, 2.5, 0.1) var eye_height := 1.2
@export_range(0.2, 2.5, 0.1) var target_aim_height := 1.0

@onready var _navigation_agent: NavigationAgent3D = get_node_or_null("NavigationAgent3D") as NavigationAgent3D

var health := 45.0
var state: int = EnemyState.ID.IDLE
var _attack_timer := 0.0
var _target: Node3D
var _last_navigation_target := Vector3(INF, INF, INF)
var _gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity"))

func _ready() -> void:
	health = max_health
	add_to_group("enemies")
	if _navigation_agent != null:
		_navigation_agent.path_desired_distance = 0.45
		_navigation_agent.target_desired_distance = maxf(0.5, attack_range * 0.8)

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
		_last_navigation_target = Vector3(INF, INF, INF)
		_stop_horizontal(delta)
		move_and_slide()
		return
	var offset := _target.global_position - global_position
	offset.y = 0.0
	var distance := offset.length()
	if distance > detection_range or not can_see_target(_target):
		_set_state(EnemyState.ID.IDLE)
		_last_navigation_target = Vector3(INF, INF, INF)
		_stop_horizontal(delta)
	elif distance > attack_range:
		_set_state(EnemyState.ID.CHASE)
		var direction := _get_chase_direction(offset)
		velocity.x = direction.x * move_speed
		velocity.z = direction.z * move_speed
		if direction.length_squared() > 0.01:
			look_at(global_position + direction)
	else:
		_set_state(EnemyState.ID.ATTACK)
		_last_navigation_target = Vector3(INF, INF, INF)
		_stop_horizontal(delta)
		if _attack_timer <= 0.0 and _target.has_method("receive_damage"):
			_target.receive_damage(attack_damage)
			_attack_timer = attack_interval
	move_and_slide()

## Returns true only when the target is inside an unobstructed physics ray.
## The target body itself is an accepted hit; any other collider blocks perception.
func can_see_target(target: Node3D) -> bool:
	if not is_instance_valid(target) or not is_inside_tree() or get_world_3d() == null:
		return false
	var ray_start := global_position + Vector3.UP * eye_height
	var ray_end := target.global_position + Vector3.UP * target_aim_height
	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	var collider: Object = hit.get("collider")
	return collider == target

func _get_chase_direction(direct_offset: Vector3) -> Vector3:
	if _navigation_agent == null:
		return direct_offset.normalized()
	var target_position := _target.global_position
	if _last_navigation_target.distance_to(target_position) >= 0.65:
		_navigation_agent.target_position = target_position
		_last_navigation_target = target_position
	var next_path_position := _navigation_agent.get_next_path_position()
	var path_direction := next_path_position - global_position
	path_direction.y = 0.0
	if not _navigation_agent.is_navigation_finished() and path_direction.length_squared() > 0.04:
		return path_direction.normalized()
	return direct_offset.normalized()

func receive_damage(amount: float) -> void:
	if amount <= 0.0 or state == EnemyState.ID.DEAD:
		return
	health = maxf(0.0, health - amount)
	if health <= 0.0:
		_set_state(EnemyState.ID.DEAD)
		velocity = Vector3.ZERO
		collision_layer = 0
		collision_mask = 0
		visible = false
		defeated.emit()
		for drop in EnemyLootTable.get_drops("hostile_basic"):
			loot_dropped.emit(String(drop["item_id"]), int(drop["amount"]))

func apply_damage(info: DamageInfo) -> void:
	if info != null:
		receive_damage(info.amount)

func get_save_snapshot() -> Dictionary:
	return {"id": entity_id, "archetype_id": "hostile_basic", "position": [global_position.x, global_position.y, global_position.z], "health": health, "attack_cooldown_remaining": _attack_timer}

## Read-only preflight. The composition root runs this for every entity before mutating session state.
func can_restore_save_snapshot(snapshot: Dictionary) -> bool:
	if String(snapshot.get("id", "")) != entity_id:
		return false
	if String(snapshot.get("archetype_id", "hostile_basic")) != "hostile_basic":
		return false
	var position_data: Variant = snapshot.get("position")
	var health_value: Variant = snapshot.get("health")
	if not position_data is Array or position_data.size() != 3 or not SaveContract.is_finite_number(health_value):
		return false
	for component in position_data:
		if not SaveContract.is_finite_number(component):
			return false
	var restored_health := float(health_value)
	var cooldown: Variant = snapshot.get("attack_cooldown_remaining", 0.0)
	if not SaveContract.is_finite_number(cooldown) or float(cooldown) < 0.0 or float(cooldown) > attack_interval:
		return false
	if restored_health < 0.0 or restored_health > max_health:
		return false
	var restored_position := Vector3(float(position_data[0]), float(position_data[1]), float(position_data[2]))
	return absf(restored_position.x) <= 40.0 and absf(restored_position.z) <= 40.0 and restored_position.y >= 0.0 and restored_position.y <= 10.0

func restore_save_snapshot(snapshot: Dictionary) -> bool:
	if not can_restore_save_snapshot(snapshot):
		return false
	var position_data: Array = snapshot["position"]
	var restored_health := float(snapshot["health"])
	var restored_position := Vector3(float(position_data[0]), float(position_data[1]), float(position_data[2]))
	global_position = restored_position
	_target = null
	_attack_timer = float(snapshot.get("attack_cooldown_remaining", 0.0))
	_last_navigation_target = Vector3(INF, INF, INF)
	health = restored_health
	if health <= 0.0:
		_set_state(EnemyState.ID.DEAD)
		velocity = Vector3.ZERO
		collision_layer = 0
		collision_mask = 0
		visible = false
	else:
		_set_state(EnemyState.ID.IDLE)
		collision_layer = 1
		collision_mask = 1
		visible = true
	return true

func _stop_horizontal(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, 8.0 * delta)
	velocity.z = move_toward(velocity.z, 0.0, 8.0 * delta)

func _set_state(next_state: int) -> void:
	state = next_state

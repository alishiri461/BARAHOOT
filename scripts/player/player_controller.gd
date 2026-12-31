class_name PlayerController
extends CharacterBody3D

signal inventory_changed(snapshot: Dictionary)
signal player_died

@export_category("Movement")
@export var walk_speed := 4.0
@export var sprint_speed := 6.5
@export var acceleration := 18.0
@export var deceleration := 22.0
@export var jump_velocity := 4.5
@export_category("Combat")
@export var melee_damage := 25.0
@export var interaction_distance := 3.0
@export_category("Items")
@export var bandage_heal_amount := 35.0
@export_category("Camera")
@export var mouse_sensitivity := 0.004

@onready var camera_pivot: Node3D = $CameraPivot

var survival: SurvivalComponent
var inventory := InventoryService.new()
var crafting: CraftingService
var touch_controls: TouchControls
var building_service: BuildingService
var _gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity"))
var _attack_cooldown := 0.0
var _is_dead := false

func _ready() -> void:
	add_to_group("player")
	survival = SurvivalComponent.new()
	survival.name = "Survival"
	add_child(survival)
	survival.died.connect(_on_died)
	inventory.changed.connect(func(snapshot: Dictionary) -> void: inventory_changed.emit(snapshot))
	crafting = CraftingService.new(inventory)
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(_delta: float) -> void:
	if _is_dead or not is_instance_valid(touch_controls):
		return
	var look_delta := touch_controls.consume_look_delta()
	if look_delta != Vector2.ZERO:
		rotate_y(-look_delta.x * mouse_sensitivity)
		camera_pivot.rotate_x(-look_delta.y * mouse_sensitivity)
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x, deg_to_rad(-65.0), deg_to_rad(55.0))

func _unhandled_input(event: InputEvent) -> void:
	if _is_dead:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera_pivot.rotate_x(-event.relative.y * mouse_sensitivity)
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x, deg_to_rad(-65.0), deg_to_rad(55.0))
	elif event.is_action_pressed("ui_cancel") and not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	if _is_dead:
		velocity = Vector3.ZERO
		return
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	var jump_pressed := Input.is_action_just_pressed("jump") or _consume_touch_action(&"jump")
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif jump_pressed:
		velocity.y = jump_velocity

	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	if is_instance_valid(touch_controls):
		var touch_vector := touch_controls.get_move_vector()
		if touch_vector.length_squared() > input_vector.length_squared():
			input_vector = touch_vector
	var direction := (global_basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	var sprinting := Input.is_action_pressed("sprint") or (is_instance_valid(touch_controls) and touch_controls.sprint_pressed)
	var speed := sprint_speed if sprinting else walk_speed
	var target_velocity := direction * speed
	var rate := acceleration if input_vector.length_squared() > 0.0 else deceleration
	velocity.x = move_toward(velocity.x, target_velocity.x, rate * delta)
	velocity.z = move_toward(velocity.z, target_velocity.z, rate * delta)

	if Input.is_action_just_pressed("interact") or _consume_touch_action(&"interact"):
		_interact()
	if Input.is_action_just_pressed("attack") or _consume_touch_action(&"attack"):
		_attack()
	if Input.is_action_just_pressed("craft_axe"):
		crafting.craft("stone_axe")
	if Input.is_action_just_pressed("craft_campfire"):
		crafting.craft("campfire")
	if Input.is_action_just_pressed("craft_bandage"):
		crafting.craft("bandage")
	if Input.is_action_just_pressed("use_bandage"):
		use_bandage()
	move_and_slide()

func _consume_touch_action(action: StringName) -> bool:
	return is_instance_valid(touch_controls) and touch_controls.consume_action(action)

func is_dead() -> bool:
	return _is_dead

func receive_damage(amount: float) -> void:
	if survival != null and not _is_dead:
		survival.apply_damage(amount)

func use_bandage() -> bool:
	if _is_dead or survival.health >= survival.max_health or not inventory.has_item("bandage"):
		return false
	if not inventory.remove_item("bandage", 1):
		return false
	survival.restore_health(bandage_heal_amount)
	return true

func eat_dates() -> bool:
	if _is_dead or (survival.hunger >= 100.0 and survival.thirst >= 100.0) or not inventory.has_item("dried_dates"):
		return false
	if not inventory.remove_item("dried_dates", 1):
		return false
	survival.consume_food(35.0, 5.0)
	return true

func drink_water() -> bool:
	if _is_dead or survival.thirst >= 100.0 or not inventory.has_item("water_flask"):
		return false
	if not inventory.remove_item("water_flask", 1):
		return false
	survival.consume_food(0.0, 45.0)
	return true

func place_campfire() -> bool:
	if _is_dead or building_service == null or not inventory.has_item("campfire_kit"):
		return false
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var start := camera.global_position
	var finish := start + -camera.global_basis.z * 8.0
	var query := PhysicsRayQueryParameters3D.create(start, finish)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	var surface := hit.get("collider") as Node
	if surface == null or not surface.is_in_group("build_surfaces"):
		return false
	return building_service.place_campfire(hit["position"], inventory)

func get_save_snapshot() -> Dictionary:
	return {
		"position": [global_position.x, global_position.y, global_position.z],
		"rotation_y": rotation.y,
		"camera_pitch": camera_pivot.rotation.x,
		"inventory": inventory.get_snapshot(),
		"survival": survival.get_snapshot()
	}

func restore_save_snapshot(snapshot: Dictionary) -> bool:
	if not SaveContract.validate_player(snapshot):
		return false
	var position_data: Array = snapshot["position"]
	var inventory_candidate := InventoryService.new()
	if not inventory_candidate.restore(snapshot["inventory"]):
		return false
	if not survival.restore_snapshot(snapshot["survival"]):
		return false
	inventory = inventory_candidate
	inventory.changed.connect(func(state: Dictionary) -> void: inventory_changed.emit(state))
	crafting = CraftingService.new(inventory)
	global_position = Vector3(float(position_data[0]), float(position_data[1]), float(position_data[2]))
	rotation.y = float(snapshot.get("rotation_y", 0.0))
	camera_pivot.rotation.x = clampf(float(snapshot.get("camera_pitch", 0.0)), deg_to_rad(-65.0), deg_to_rad(55.0))
	_is_dead = survival.health <= 0.0
	inventory_changed.emit(inventory.get_snapshot())
	return true

func _interact() -> void:
	var target_node := _get_aim_target()
	if target_node == null or not target_node.is_in_group("interactables") or not target_node.has_method("interact"):
		return
	if target_node is ResourceNode:
		var resource_node := target_node as ResourceNode
		if not inventory.can_add_item(resource_node.resource_id, resource_node.yield_amount):
			return
	var result: Dictionary = target_node.interact(self)
	if result.get("ok", false):
		var item_id := String(result.get("item", ""))
		var amount := int(result.get("amount", 0))
		if not inventory.add_item(item_id, amount):
			push_error("Resource interaction violated inventory preflight invariant.")

func _attack() -> void:
	if _attack_cooldown > 0.0:
		return
	_attack_cooldown = 0.55
	var target_node := _get_aim_target()
	if target_node != null and target_node.is_in_group("enemies") and target_node.has_method("receive_damage"):
		target_node.receive_damage(melee_damage)

func _get_aim_target() -> Node3D:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	var start := camera.global_position
	var finish := start + -camera.global_basis.z * interaction_distance
	var query := PhysicsRayQueryParameters3D.create(start, finish)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.get("collider") as Node3D if not hit.is_empty() else null

func _on_died() -> void:
	_is_dead = true
	player_died.emit()

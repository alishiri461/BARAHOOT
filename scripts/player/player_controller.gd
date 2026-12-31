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
var _gravity := float(ProjectSettings.get_setting("physics/3d/default_gravity"))
var _attack_cooldown := 0.0

func _ready() -> void:
	add_to_group("player")
	survival = SurvivalComponent.new()
	survival.name = "Survival"
	add_child(survival)
	survival.died.connect(func() -> void: player_died.emit())
	crafting = CraftingService.new(inventory)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera_pivot.rotate_x(-event.relative.y * mouse_sensitivity)
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x, deg_to_rad(-65.0), deg_to_rad(55.0))
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	if not is_on_floor():
		velocity.y -= _gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = jump_velocity

	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	var direction := (global_basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	var speed := sprint_speed if Input.is_action_pressed("sprint") else walk_speed
	var target := direction * speed
	var rate := acceleration if input_vector.length_squared() > 0.0 else deceleration
	velocity.x = move_toward(velocity.x, target.x, rate * delta)
	velocity.z = move_toward(velocity.z, target.z, rate * delta)

	if Input.is_action_just_pressed("interact"):
		_interact()
	if Input.is_action_just_pressed("attack"):
		_attack()
	if Input.is_action_just_pressed("craft_axe"):
		_craft("stone_axe")
	if Input.is_action_just_pressed("craft_campfire"):
		_craft("campfire")
	if Input.is_action_just_pressed("craft_bandage"):
		_craft("bandage")
	if Input.is_action_just_pressed("use_bandage"):
		use_bandage()
	move_and_slide()

func receive_damage(amount: float) -> void:
	if survival != null:
		survival.apply_damage(amount)

func use_bandage() -> bool:
	if survival == null or survival.health >= survival.max_health or not inventory.has_item("bandage"):
		return false
	if not inventory.remove_item("bandage", 1):
		return false
	survival.restore_health(bandage_heal_amount)
	inventory_changed.emit(inventory.get_snapshot())
	return true

func get_save_snapshot() -> Dictionary:
	return {
		"position": [global_position.x, global_position.y, global_position.z],
		"rotation_y": rotation.y,
		"camera_pitch": camera_pivot.rotation.x,
		"inventory": inventory.get_snapshot(),
		"survival": survival.get_snapshot()
	}

func restore_save_snapshot(snapshot: Dictionary) -> bool:
	if not snapshot.has("position") or not snapshot["position"] is Array or snapshot["position"].size() != 3:
		return false
	if not snapshot.has("inventory") or not snapshot["inventory"] is Dictionary:
		return false
	if not snapshot.has("survival") or not snapshot["survival"] is Dictionary:
		return false
	var pos: Array = snapshot["position"]
	for component in pos:
		if not (component is int or component is float) or is_nan(float(component)) or is_inf(float(component)):
			return false
	var rotation_value := float(snapshot.get("rotation_y", 0.0))
	var pitch_value := float(snapshot.get("camera_pitch", 0.0))
	if is_nan(rotation_value) or is_inf(rotation_value) or is_nan(pitch_value) or is_inf(pitch_value):
		return false
	var inventory_candidate := InventoryService.new()
	if not inventory_candidate.restore(snapshot["inventory"]):
		return false
	var stats: Dictionary = snapshot["survival"]
	for key in ["health", "hunger", "thirst"]:
		if not stats.has(key):
			return false
		var value := float(stats[key])
		if is_nan(value) or is_inf(value) or value < 0.0 or value > 100.0:
			return false
	if not survival.restore_snapshot(stats):
		return false
	inventory = inventory_candidate
	crafting = CraftingService.new(inventory)
	global_position = Vector3(float(pos[0]), float(pos[1]), float(pos[2]))
	rotation.y = rotation_value
	camera_pivot.rotation.x = clampf(pitch_value, deg_to_rad(-65.0), deg_to_rad(55.0))
	inventory_changed.emit(inventory.get_snapshot())
	return true

func _craft(recipe_id: String) -> void:
	if crafting.craft(recipe_id):
		inventory_changed.emit(inventory.get_snapshot())
	else:
		push_warning("Cannot craft recipe: " + recipe_id)

func _interact() -> void:
	var target_node := _get_aim_target()
	if target_node == null or not target_node.has_method("interact"):
		return
	if target_node is ResourceNode and not inventory.can_add_item(target_node.resource_id, target_node.yield_amount):
		push_warning("Inventory full or stack limit reached.")
		return
	var result: Dictionary = target_node.interact(self)
	if result.get("ok", false) and inventory.add_item(String(result.get("item", "")), int(result.get("amount", 1))):
		inventory_changed.emit(inventory.get_snapshot())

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

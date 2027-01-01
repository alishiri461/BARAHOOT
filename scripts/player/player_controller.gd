class_name PlayerController
extends CharacterBody3D

signal inventory_changed(snapshot: Dictionary)
signal resource_gathered(item_id: String, amount: int)
signal crafted(recipe_id: StringName, output_item_id: StringName, amount: int)
signal player_died
signal storage_opened(storage: StorageContainer)
signal storage_closed
signal building_selection_changed(building_type: StringName)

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
var progression: QuestService
var motor: PlayerMotor
var selected_building_type := ""
var _storage_open := false
var _tool_pivot: Node3D
var _equipped_tool_id := ""
var _attack_cooldown := 0.0
var _is_dead := false

func _ready() -> void:
	add_to_group("player")
	motor = PlayerMotor.new()
	motor.configure(self, camera_pivot, walk_speed, sprint_speed, acceleration, deceleration, jump_velocity, mouse_sensitivity)
	survival = SurvivalComponent.new()
	survival.name = "Survival"
	add_child(survival)
	survival.died.connect(_on_died)
	inventory.changed.connect(func(snapshot: Dictionary) -> void: inventory_changed.emit(snapshot))
	_create_crafting_service()
	_build_tool_visual()
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _create_crafting_service() -> void:
	crafting = CraftingService.new(inventory, progression)
	crafting.crafted.connect(_on_crafted)

func set_progression(service: QuestService) -> void:
	progression = service
	_create_crafting_service()

func _on_crafted(recipe_id: StringName, output_item_id: StringName, amount: int) -> void:
	crafted.emit(recipe_id, output_item_id, amount)

func _build_tool_visual() -> void:
	var visual_root := get_node_or_null("VisualRoot") as Node3D
	if visual_root == null:
		return
	_tool_pivot = Node3D.new()
	_tool_pivot.name = "ToolPivot"
	_tool_pivot.position = Vector3(0.38, 0.92, -0.12)
	_tool_pivot.visible = false
	visual_root.add_child(_tool_pivot)
	var handle := MeshInstance3D.new()
	var handle_mesh := CylinderMesh.new()
	handle_mesh.top_radius = 0.045
	handle_mesh.bottom_radius = 0.055
	handle_mesh.height = 0.72
	handle.mesh = handle_mesh
	handle.rotation.z = deg_to_rad(-18.0)
	var handle_material := StandardMaterial3D.new()
	handle_material.albedo_color = Color(0.30, 0.16, 0.08)
	handle_material.roughness = 0.95
	handle.material_override = handle_material
	_tool_pivot.add_child(handle)
	var axe_head := MeshInstance3D.new()
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(0.34, 0.20, 0.16)
	axe_head.mesh = head_mesh
	axe_head.position = Vector3(0.09, 0.31, 0.0)
	var head_material := StandardMaterial3D.new()
	head_material.albedo_color = Color(0.42, 0.45, 0.48)
	head_material.metallic = 0.25
	head_material.roughness = 0.72
	axe_head.material_override = head_material
	_tool_pivot.add_child(axe_head)

func _process(_delta: float) -> void:
	if _is_dead or _storage_open or motor == null:
		return
	motor.touch_controls = touch_controls
	motor.process_look()

func _unhandled_input(event: InputEvent) -> void:
	if _is_dead:
		return
	if motor != null:
		motor.handle_input(event)

func _physics_process(delta: float) -> void:
	if _is_dead:
		velocity = Vector3.ZERO
		return
	if _storage_open:
		velocity = Vector3.ZERO
		move_and_slide()
		return
	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	if motor != null:
		motor.touch_controls = touch_controls
		motor.physics_step(delta)
	if not selected_building_type.is_empty():
		_update_build_preview()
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

func _consume_touch_action(action: StringName) -> bool:
	return is_instance_valid(touch_controls) and touch_controls.consume_action(action)

func is_dead() -> bool:
	return _is_dead

func is_tool_equipped() -> bool:
	return _equipped_tool_id == "stone_axe"

func equip_stone_axe() -> bool:
	if _is_dead or not inventory.has_item("stone_axe") or _tool_pivot == null:
		return false
	_equipped_tool_id = "" if is_tool_equipped() else "stone_axe"
	_tool_pivot.visible = is_tool_equipped()
	return true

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

func select_building(building_type: String) -> bool:
	if _is_dead or _storage_open or building_service == null or not BuildingCatalog.contains(building_type):
		return false
	selected_building_type = building_type
	building_selection_changed.emit(StringName(building_type))
	return true

func cancel_building_selection() -> void:
	selected_building_type = ""
	if building_service != null:
		building_service.hide_preview()
	building_selection_changed.emit(&"")

func _get_build_surface_hit() -> Dictionary:
	var camera := get_viewport().get_camera_3d()
	if camera == null or get_world_3d() == null:
		return {}
	var start := camera.global_position
	var finish := start + -camera.global_basis.z * 8.0
	var query := PhysicsRayQueryParameters3D.create(start, finish)
	query.exclude = [get_rid()]
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return {}
	var surface := hit.get("collider") as Node
	if surface == null or not surface.is_in_group("build_surfaces"):
		return {}
	return hit

func _update_build_preview() -> void:
	if building_service == null or selected_building_type.is_empty():
		return
	var hit := _get_build_surface_hit()
	if hit.is_empty():
		building_service.hide_preview()
		return
	var world_position: Vector3 = hit["position"]
	var item_id := BuildingCatalog.item_id(selected_building_type)
	var has_materials := inventory.has_item(item_id)
	var valid := has_materials and building_service.can_place_building(selected_building_type, world_position, rotation.y, get_rid())
	building_service.update_preview(selected_building_type, world_position, rotation.y, valid)

func place_selected_building() -> bool:
	if _is_dead or _storage_open or building_service == null or selected_building_type.is_empty():
		return false
	var hit := _get_build_surface_hit()
	if hit.is_empty():
		return false
	var placed := building_service.place_building(selected_building_type, hit["position"], rotation.y, inventory, get_rid())
	if placed and not inventory.has_item(BuildingCatalog.item_id(selected_building_type)):
		cancel_building_selection()
	return placed

func place_campfire() -> bool:
	if selected_building_type != "campfire":
		if not select_building("campfire"):
			return false
	return place_selected_building()

func dismantle_aimed_building() -> bool:
	if _is_dead or _storage_open or building_service == null:
		return false
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, camera.global_position + -camera.global_basis.z * interaction_distance)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	var target := hit.get("collider") as StaticBody3D
	return target != null and target.is_in_group("buildings") and building_service.dismantle_building(target, inventory)

func dismantle_aimed_campfire() -> bool:
	return dismantle_aimed_building()

func get_save_snapshot() -> Dictionary:
	return {"position": [global_position.x, global_position.y, global_position.z], "rotation_y": rotation.y, "camera_pitch": camera_pivot.rotation.x, "equipped_tool": _equipped_tool_id, "inventory": inventory.get_snapshot(), "survival": survival.get_snapshot()}

func restore_save_snapshot(snapshot: Dictionary) -> bool:
	if not SaveContract.validate_player(snapshot):
		return false
	close_storage()
	cancel_building_selection()
	var position_data: Array = snapshot["position"]
	var inventory_candidate := InventoryService.new()
	if not inventory_candidate.restore(snapshot["inventory"]):
		return false
	if not survival.restore_snapshot(snapshot["survival"]):
		return false
	inventory = inventory_candidate
	inventory.changed.connect(func(state: Dictionary) -> void: inventory_changed.emit(state))
	_create_crafting_service()
	global_position = Vector3(float(position_data[0]), float(position_data[1]), float(position_data[2]))
	rotation.y = float(snapshot.get("rotation_y", 0.0))
	camera_pivot.rotation.x = clampf(float(snapshot.get("camera_pitch", 0.0)), deg_to_rad(-65.0), deg_to_rad(55.0))
	_equipped_tool_id = String(snapshot.get("equipped_tool", ""))
	if _tool_pivot != null:
		_tool_pivot.visible = is_tool_equipped()
	_is_dead = survival.health <= 0.0
	inventory_changed.emit(inventory.get_snapshot())
	return true

func close_storage() -> void:
	if not _storage_open:
		return
	_storage_open = false
	storage_closed.emit()

func _interact() -> void:
	var target_node := _get_aim_target()
	if target_node == null:
		return
	if target_node.is_in_group("storage"):
		var storage := target_node.get_node_or_null("StorageContainer") as StorageContainer
		if storage != null:
			_storage_open = true
			storage_opened.emit(storage)
		return
	if not target_node.is_in_group("interactables") or not target_node.has_method("interact"):
		return
	if target_node is ResourceNode:
		var resource_node := target_node as ResourceNode
		var expected_amount := resource_node.yield_amount
		if resource_node.resource_id == "wood" and is_tool_equipped():
			expected_amount += 1
		if not inventory.can_add_item(resource_node.resource_id, expected_amount):
			return
	var result: Dictionary = target_node.interact(self)
	if result.get("ok", false):
		var item_id := String(result.get("item", ""))
		var amount := int(result.get("amount", 0))
		if item_id == "wood" and is_tool_equipped():
			amount += 1
		if inventory.add_item(item_id, amount):
			resource_gathered.emit(item_id, amount)
		else:
			push_error("Resource interaction violated inventory preflight invariant.")

func _attack() -> void:
	if _attack_cooldown > 0.0:
		return
	_attack_cooldown = 0.55
	var target_node := _get_aim_target()
	if target_node != null and target_node.is_in_group("enemies") and target_node.has_method("receive_damage"):
		target_node.receive_damage(melee_damage * (2.2 if is_tool_equipped() else 1.0))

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
	close_storage()
	cancel_building_selection()
	player_died.emit()

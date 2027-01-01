class_name PlayerInteractor
extends RefCounted
## Owns player-facing world interactions, melee attacks and consumable use.

signal resource_gathered(item_id: String, amount: int)
signal storage_opened(storage: StorageContainer)
signal storage_closed

var body: CharacterBody3D
var inventory: InventoryService
var survival: SurvivalComponent
var is_dead_callback: Callable
var is_tool_equipped_callback: Callable
var interaction_distance := 3.0
var melee_damage := 25.0
var bandage_heal_amount := 35.0
var _attack_cooldown := 0.0
var _storage_open := false

func configure(owner: CharacterBody3D, player_inventory: InventoryService, player_survival: SurvivalComponent, dead_callback: Callable, tool_equipped_callback: Callable, p_reach: float, p_melee_damage: float, p_bandage_heal_amount: float) -> void:
	body = owner
	inventory = player_inventory
	survival = player_survival
	is_dead_callback = dead_callback
	is_tool_equipped_callback = tool_equipped_callback
	interaction_distance = maxf(0.1, p_reach)
	melee_damage = maxf(0.0, p_melee_damage)
	bandage_heal_amount = maxf(0.0, p_bandage_heal_amount)

func set_inventory(value: InventoryService) -> void:
	inventory = value

func physics_step(delta: float) -> void:
	_attack_cooldown = maxf(0.0, _attack_cooldown - maxf(0.0, delta))

func is_storage_open() -> bool:
	return _storage_open

func close_storage() -> void:
	if not _storage_open:
		return
	_storage_open = false
	storage_closed.emit()

func interact() -> bool:
	if _is_dead() or _storage_open:
		return false
	var target := _get_aim_target()
	if target == null:
		return false
	if target.is_in_group("storage"):
		var storage := target.get_node_or_null("StorageContainer") as StorageContainer
		if storage == null:
			return false
		_storage_open = true
		storage_opened.emit(storage)
		return true
	if not target.is_in_group("interactables") or not target.has_method("interact"):
		return false
	if target is ResourceNode:
		var resource_node := target as ResourceNode
		var expected_amount := resource_node.yield_amount
		if resource_node.resource_id == "wood" and _is_tool_equipped():
			expected_amount += 1
		if not inventory.can_add_item(resource_node.resource_id, expected_amount):
			return false
	var result: Dictionary = target.interact(body)
	if not result.get("ok", false):
		return false
	var item_id := String(result.get("item", ""))
	var amount := int(result.get("amount", 0))
	if item_id == "wood" and _is_tool_equipped():
		amount += 1
	if amount <= 0 or not inventory.add_item(item_id, amount):
		push_error("World interaction violated inventory preflight invariant.")
		return false
	resource_gathered.emit(item_id, amount)
	return true

func attack() -> bool:
	if _is_dead() or _storage_open or _attack_cooldown > 0.0:
		return false
	_attack_cooldown = 0.55
	var target := _get_aim_target()
	if target == null or not target.is_in_group("enemies") or not target.has_method("receive_damage"):
		return false
	target.receive_damage(melee_damage * (2.2 if _is_tool_equipped() else 1.0))
	return true

func use_bandage() -> bool:
	if _is_dead() or survival == null or inventory == null:
		return false
	if survival.health >= survival.max_health or not inventory.has_item("bandage"):
		return false
	if not inventory.remove_item("bandage", 1):
		return false
	survival.restore_health(bandage_heal_amount)
	return true

func eat_dates() -> bool:
	if _is_dead() or survival == null or inventory == null:
		return false
	if (survival.hunger >= 100.0 and survival.thirst >= 100.0) or not inventory.has_item("dried_dates"):
		return false
	if not inventory.remove_item("dried_dates", 1):
		return false
	survival.consume_food(35.0, 5.0)
	return true

func drink_water() -> bool:
	if _is_dead() or survival == null or inventory == null:
		return false
	if survival.thirst >= 100.0 or not inventory.has_item("water_flask"):
		return false
	if not inventory.remove_item("water_flask", 1):
		return false
	survival.consume_food(0.0, 45.0)
	return true

func _get_aim_target() -> Node3D:
	if not is_instance_valid(body) or not body.is_inside_tree():
		return null
	var viewport := body.get_viewport()
	var world := body.get_world_3d()
	if viewport == null or world == null:
		return null
	var camera := viewport.get_camera_3d()
	if camera == null:
		return null
	var start := camera.global_position
	var finish := start + -camera.global_basis.z * interaction_distance
	var query := PhysicsRayQueryParameters3D.create(start, finish)
	query.exclude = [body.get_rid()]
	var hit := world.direct_space_state.intersect_ray(query)
	return hit.get("collider") as Node3D if not hit.is_empty() else null

func _is_dead() -> bool:
	return is_dead_callback.is_valid() and bool(is_dead_callback.call())

func _is_tool_equipped() -> bool:
	return is_tool_equipped_callback.is_valid() and bool(is_tool_equipped_callback.call())

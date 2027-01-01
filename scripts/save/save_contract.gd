class_name SaveContract
extends RefCounted

const CURRENT_SCHEMA_VERSION := 1
const MAX_SAVE_BYTES := 1048576
const MAX_BUILDINGS := 24

static func is_supported_version(version: int) -> bool:
	return version == CURRENT_SCHEMA_VERSION

static func is_finite_number(value: Variant) -> bool:
	return (value is int or value is float) and not is_nan(float(value)) and not is_inf(float(value))

static func validate_player(player: Variant) -> bool:
	if not player is Dictionary:
		return false
	if not player.has("position") or not player["position"] is Array or player["position"].size() != 3:
		return false
	for component in player["position"]:
		if not is_finite_number(component):
			return false
	for key in ["rotation_y", "camera_pitch"]:
		if player.has(key) and not is_finite_number(player[key]):
			return false
	if not player.has("inventory") or not player["inventory"] is Dictionary:
		return false
	if not InventoryService.validate_snapshot(player["inventory"]):
		return false
	if player.has("equipped_tool"):
		var equipped_tool := String(player["equipped_tool"])
		if equipped_tool != "" and equipped_tool != "stone_axe":
			return false
		if equipped_tool != "" and int(player["inventory"].get(equipped_tool, 0)) < 1:
			return false
	if player.has("weapon") and not validate_weapon(player["weapon"]):
		return false
	if not player.has("survival") or not player["survival"] is Dictionary:
		return false
	var stats: Dictionary = player["survival"]
	for key in ["health", "hunger", "thirst"]:
		if not stats.has(key) or not is_finite_number(stats[key]):
			return false
		if float(stats[key]) < 0.0 or float(stats[key]) > 100.0:
			return false
	return true

static func validate_payload(payload: Variant) -> bool:
	if not payload is Dictionary or not payload.has("player"):
		return false
	if not validate_player(payload["player"]):
		return false
	if payload.has("resources"):
		if not payload["resources"] is Dictionary:
			return false
		for resource_key in payload["resources"]:
			var count: Variant = payload["resources"][resource_key]
			if not resource_key is String or String(resource_key).is_empty():
				return false
			if not NumericValidation.is_integer_value(count) or int(count) < 0 or int(count) > 20:
				return false
	if payload.has("buildings"):
		if not payload["buildings"] is Array or payload["buildings"].size() > MAX_BUILDINGS:
			return false
		var positions: Array[Vector3] = []
		var building_types: Array[String] = []
		for building in payload["buildings"]:
			if not building is Dictionary:
				return false
			var building_type := String(building.get("type", ""))
			if not BuildingCatalog.contains(building_type):
				return false
			var position_data: Variant = building.get("position")
			if not position_data is Array or position_data.size() != 3:
				return false
			for component in position_data:
				if not is_finite_number(component):
					return false
			var position := Vector3(float(position_data[0]), float(position_data[1]), float(position_data[2]))
			if not BuildingCatalog.is_valid_ground_position(position):
				return false
			if building.has("rotation_y") and not is_finite_number(building["rotation_y"]):
				return false
			if building_type == "storage_crate":
				if not InventoryService.validate_snapshot(building.get("storage", {})):
					return false
			elif building.has("storage"):
				return false
			for index in range(positions.size()):
				var required_distance := BuildingCatalog.footprint_radius(building_type) + BuildingCatalog.footprint_radius(building_types[index])
				if positions[index].distance_to(position) < required_distance:
					return false
			positions.append(position)
			building_types.append(building_type)
	if payload.has("world_time"):
		if not payload["world_time"] is Dictionary or not is_finite_number(payload["world_time"].get("elapsed_seconds")):
			return false
		var elapsed := float(payload["world_time"]["elapsed_seconds"])
		if elapsed < 0.0 or elapsed > 315360000.0:
			return false
	if payload.has("progression"):
		if not QuestService.validate_snapshot(payload["progression"]):
			return false
	if payload.has("enemies"):
		if not payload["enemies"] is Array or payload["enemies"].size() > 64:
			return false
		var enemy_ids: Dictionary = {}
		for enemy in payload["enemies"]:
			if not enemy is Dictionary:
				return false
			var enemy_id_variant: Variant = enemy.get("id", "")
			var enemy_id := String(enemy_id_variant)
			var archetype_id := String(enemy.get("archetype_id", "hostile_basic"))
			var position_data: Variant = enemy.get("position")
			var health_value: Variant = enemy.get("health")
			if not enemy_id_variant is String or enemy_id.is_empty() or enemy_id.length() > 64 or enemy_ids.has(enemy_id):
				return false
			if archetype_id != "hostile_basic" or not position_data is Array or position_data.size() != 3 or not is_finite_number(health_value):
				return false
			for component in position_data:
				if not is_finite_number(component):
					return false
			var enemy_position := Vector3(float(position_data[0]), float(position_data[1]), float(position_data[2]))
			if absf(enemy_position.x) > 40.0 or absf(enemy_position.z) > 40.0 or enemy_position.y < 0.0 or enemy_position.y > 10.0:
				return false
			if float(health_value) < 0.0 or float(health_value) > 100.0:
				return false
			if enemy.has("attack_cooldown_remaining"):
				var cooldown: Variant = enemy["attack_cooldown_remaining"]
				if not is_finite_number(cooldown) or float(cooldown) < 0.0 or float(cooldown) > 10.0:
					return false
			enemy_ids[enemy_id] = true
	return true



static func validate_weapon(weapon: Variant) -> bool:
	if not weapon is Dictionary:
		return false
	var weapon_id := String(weapon.get("weapon_id", ""))
	var magazine: Variant = weapon.get("magazine_ammo", 0 if weapon_id.is_empty() else -1)
	var reserve: Variant = weapon.get("reserve_ammo", 0 if weapon_id.is_empty() else -1)
	if not NumericValidation.is_integer_value(magazine) or not NumericValidation.is_integer_value(reserve):
		return false
	var ammo_map: Variant = weapon.get("ammo_by_weapon", {})
	if not ammo_map is Dictionary:
		return false
	for saved_weapon_id in ammo_map:
		var saved_definition := WeaponCatalog.get_definition(String(saved_weapon_id))
		if saved_definition.is_empty() or not ammo_map[saved_weapon_id] is Dictionary:
			return false
		var saved_magazine: Variant = ammo_map[saved_weapon_id].get("magazine_ammo", -1)
		var saved_reserve: Variant = ammo_map[saved_weapon_id].get("reserve_ammo", -1)
		if not NumericValidation.is_integer_value(saved_magazine) or not NumericValidation.is_integer_value(saved_reserve):
			return false
		if int(saved_magazine) < 0 or int(saved_magazine) > int(saved_definition["magazine_size"]) or int(saved_reserve) < 0 or int(saved_reserve) > 600:
			return false
	if weapon_id.is_empty():
		return int(magazine) == 0 and int(reserve) == 0
	var definition := WeaponCatalog.get_definition(weapon_id)
	if definition.is_empty():
		return false
	var capacity := int(definition["magazine_size"])
	return int(magazine) >= 0 and int(magazine) <= capacity and int(reserve) >= 0 and int(reserve) <= 600

static func validate_resource_snapshot(resources: Variant, expected_keys: Array[String]) -> bool:
	if not resources is Dictionary or resources.size() != expected_keys.size():
		return false
	var expected: Dictionary = {}
	for resource_key in expected_keys:
		if resource_key.is_empty() or expected.has(resource_key) or not resources.has(resource_key):
			return false
		var count: Variant = resources[resource_key]
		if not NumericValidation.is_integer_value(count) or int(count) < 0 or int(count) > 20:
			return false
		expected[resource_key] = true
	for resource_key in resources:
		if not resource_key is String or not expected.has(String(resource_key)):
			return false
	return true

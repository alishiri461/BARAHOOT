class_name SaveContract
extends RefCounted

const CURRENT_SCHEMA_VERSION := 1
const MAX_SAVE_BYTES := 1048576
const MAX_BUILDINGS := 12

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
	var inventory_candidate := InventoryService.new()
	if not inventory_candidate.restore(player["inventory"]):
		return false
	if player.has("equipped_tool"):
		var equipped_tool := String(player["equipped_tool"])
		if equipped_tool != "" and equipped_tool != "stone_axe":
			return false
		if equipped_tool != "" and not inventory_candidate.has_item(equipped_tool):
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
			if not count is int or int(count) < 0 or int(count) > 20:
				return false
	if payload.has("buildings"):
		if not payload["buildings"] is Array or payload["buildings"].size() > MAX_BUILDINGS:
			return false
		for building in payload["buildings"]:
			if not building is Dictionary or String(building.get("type", "")) != "campfire":
				return false
			var position_data: Variant = building.get("position")
			if not position_data is Array or position_data.size() != 3:
				return false
			for component in position_data:
				if not is_finite_number(component):
					return false
			if absf(float(position_data[0])) > 35.0 or absf(float(position_data[2])) > 35.0:
				return false
			if float(position_data[1]) < 0.45 or float(position_data[1]) > 0.65:
				return false
			if building.has("rotation_y") and not is_finite_number(building["rotation_y"]):
				return false
	return true

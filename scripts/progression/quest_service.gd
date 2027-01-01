class_name QuestService
extends RefCounted

signal objective_changed(index: int, title: String, completed: bool)
signal progression_changed(snapshot: Dictionary)

const OBJECTIVES := [
	{"id": "gather_wood", "title": "Gather 5 wood", "target": 5},
	{"id": "gather_stone", "title": "Gather 3 stone", "target": 3},
	{"id": "craft_axe", "title": "Craft a Stone Axe", "target": 1},
	{"id": "defeat_enemy", "title": "Defeat the hostile creature", "target": 1},
	{"id": "build_campfire", "title": "Place a campfire", "target": 1}
]

var _counts: Dictionary = {"wood": 0, "stone": 0}
var _completed: Dictionary = {}
var _current_index := 0

func record_gather(item_id: String, amount: int) -> void:
	if amount <= 0 or not _counts.has(item_id):
		return
	_counts[item_id] = mini(int(_counts[item_id]) + amount, 9999)
	_advance_if_ready()

func record_craft(recipe_id: String) -> void:
	if recipe_id == "stone_axe":
		_completed["craft_axe"] = true
		_advance_if_ready()

func record_enemy_defeated() -> void:
	_completed["defeat_enemy"] = true
	_advance_if_ready()

func record_building_placed(building_type: String) -> void:
	if building_type == "campfire":
		_completed["build_campfire"] = true
		_advance_if_ready()

func get_current_objective() -> Dictionary:
	if is_complete():
		return {"id": "complete", "title": "Survival tutorial complete", "target": 1, "progress": 1, "completed": true}
	var objective: Dictionary = OBJECTIVES[_current_index]
	var objective_id := String(objective["id"])
	var progress := 0
	if objective_id == "gather_wood" or objective_id == "gather_stone":
		progress = int(_counts[objective_id.trim_prefix("gather_")])
	else:
		progress = 1 if bool(_completed.get(objective_id, false)) else 0
	return {"id": objective_id, "title": String(objective["title"]), "target": int(objective["target"]), "progress": mini(progress, int(objective["target"])), "completed": progress >= int(objective["target"])}

func is_recipe_unlocked(recipe_id: String) -> bool:
	match recipe_id:
		"bandage":
			return true
		"stone_axe":
			return int(_counts["wood"]) >= 5 and int(_counts["stone"]) >= 3
		"campfire":
			return bool(_completed.get("defeat_enemy", false))
		"wooden_wall", "storage_crate":
			return bool(_completed.get("craft_axe", false))
		_:
			return false

func is_complete() -> bool:
	return _current_index >= OBJECTIVES.size()

func get_snapshot() -> Dictionary:
	return {"current_index": _current_index, "counts": _counts.duplicate(true), "completed": _completed.duplicate(true)}

static func validate_snapshot(snapshot: Variant) -> bool:
	if not snapshot is Dictionary or not snapshot.has("current_index") or not NumericValidation.is_integer_value(snapshot["current_index"]):
		return false
	var index := int(snapshot["current_index"])
	if index < 0 or index > OBJECTIVES.size():
		return false
	var counts: Variant = snapshot.get("counts", {})
	var completed: Variant = snapshot.get("completed", {})
	if not counts is Dictionary or counts.size() != 2 or not completed is Dictionary or completed.size() > 3:
		return false
	for count_key in counts:
		if not count_key is String or not ["wood", "stone"].has(String(count_key)):
			return false
	for key in ["wood", "stone"]:
		var value: Variant = counts.get(key, 0)
		if not NumericValidation.is_integer_value(value) or int(value) < 0 or int(value) > 9999:
			return false
	for key in completed:
		if not key is String or not ["craft_axe", "defeat_enemy", "build_campfire"].has(String(key)) or not completed[key] is bool:
			return false
	var candidate_counts := {"wood": int(counts.get("wood", 0)), "stone": int(counts.get("stone", 0))}
	var candidate_completed: Dictionary = completed.duplicate(true)
	if index >= 1 and int(candidate_counts["wood"]) < 5:
		return false
	if index >= 2 and int(candidate_counts["stone"]) < 3:
		return false
	if index >= 3 and not bool(candidate_completed.get("craft_axe", false)):
		return false
	if index >= 4 and not bool(candidate_completed.get("defeat_enemy", false)):
		return false
	if index >= 5 and not bool(candidate_completed.get("build_campfire", false)):
		return false
	return true

func restore_snapshot(snapshot: Dictionary) -> bool:
	if not validate_snapshot(snapshot):
		return false
	_counts = {"wood": int(snapshot["counts"]["wood"]), "stone": int(snapshot["counts"]["stone"])}
	_completed = snapshot["completed"].duplicate(true)
	_current_index = int(snapshot["current_index"])
	return true

func _advance_if_ready() -> void:
	var previous := _current_index
	while _current_index < OBJECTIVES.size():
		var objective: Dictionary = OBJECTIVES[_current_index]
		var objective_id := String(objective["id"])
		var ready := false
		if objective_id == "gather_wood" or objective_id == "gather_stone":
			ready = int(_counts[objective_id.trim_prefix("gather_")]) >= int(objective["target"])
		else:
			ready = bool(_completed.get(objective_id, false))
		if not ready:
			break
		_current_index += 1
	if _current_index != previous:
		var current := get_current_objective()
		objective_changed.emit(_current_index, String(current["title"]), is_complete())
	progression_changed.emit(get_snapshot())

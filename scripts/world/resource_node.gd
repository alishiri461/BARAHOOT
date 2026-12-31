class_name ResourceNode
extends StaticBody3D

signal depleted(resource_id: StringName)

@export_enum("wood", "stone", "fiber", "dried_dates", "water_flask") var resource_id := "wood"
@export var resource_key := ""
@export_range(1, 20, 1) var remaining_yields := 5
@export_range(1, 5, 1) var yield_amount := 1

func _ready() -> void:
	var item_category := ItemCatalog.category(resource_id)
	if not ItemCatalog.contains(resource_id) or (item_category != "resource" and item_category != "consumable"):
		push_error("ResourceNode has an invalid resource_id: " + resource_id)
		set_physics_process(false)
	if resource_key.is_empty():
		push_error("ResourceNode requires a stable resource_key.")
	if remaining_yields <= 0:
		_set_depleted()

func can_interact() -> bool:
	var item_category := ItemCatalog.category(resource_id)
	return remaining_yields > 0 and not resource_key.is_empty() and ItemCatalog.contains(resource_id) and (item_category == "resource" or item_category == "consumable")

func interact(_actor: Node) -> Dictionary:
	if not can_interact():
		return {"ok": false, "reason": "depleted_or_invalid"}
	remaining_yields -= 1
	var result := {"ok": true, "item": resource_id, "amount": yield_amount}
	if remaining_yields == 0:
		_set_depleted()
		depleted.emit(StringName(resource_id))
	return result

func restore_remaining_yields(value: int) -> bool:
	if value < 0 or value > 20:
		return false
	remaining_yields = value
	if remaining_yields == 0:
		_set_depleted()
	else:
		visible = true
		collision_layer = 1
		collision_mask = 1
	return true

func _set_depleted() -> void:
	visible = false
	collision_layer = 0
	collision_mask = 0

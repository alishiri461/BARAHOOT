class_name ResourceNode
extends StaticBody3D

signal depleted(resource_id: StringName)

@export_enum("wood", "stone", "fiber") var resource_id := "wood"
@export var resource_key := ""
@export_range(1, 20, 1) var remaining_yields := 5
@export_range(1, 5, 1) var yield_amount := 1

func _ready() -> void:
	if not ItemCatalog.contains(resource_id) or ItemCatalog.category(resource_id) != "resource":
		push_error("ResourceNode has an invalid resource_id: " + resource_id)
		set_physics_process(false)
	if resource_key.is_empty():
		push_error("ResourceNode requires a stable resource_key.")

func can_interact() -> bool:
	return remaining_yields > 0 and not resource_key.is_empty() and ItemCatalog.contains(resource_id)

func interact(_actor: Node) -> Dictionary:
	if not can_interact():
		return {"ok": false, "reason": "depleted_or_invalid"}
	remaining_yields -= 1
	var result := {"ok": true, "item": resource_id, "amount": yield_amount}
	if remaining_yields == 0:
		depleted.emit(StringName(resource_id))
		queue_free()
	return result

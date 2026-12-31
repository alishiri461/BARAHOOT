class_name ResourceNode
extends StaticBody3D
signal depleted(resource_id: String)
@export_enum("wood", "stone", "fiber") var resource_id := "wood"
@export var resource_key := ""
@export_range(1, 20, 1) var remaining_yields := 5
@export_range(1, 5, 1) var yield_amount := 1

func interact(_actor: Node) -> Dictionary:
	if remaining_yields <= 0:
		return {"ok": false, "message": "Depleted"}
	remaining_yields -= 1
	var result := {"ok": true, "item": resource_id, "amount": yield_amount}
	if remaining_yields == 0:
		depleted.emit(resource_id)
		queue_free()
	return result

class_name InventoryService
extends RefCounted
## Contract stub. Inventory data and slot operations are not implemented.
func has_item(_item_id: StringName, _amount: int = 1) -> bool:
	return false
func add_item(_item_id: StringName, _amount: int) -> bool:
	push_warning("InventoryService is not implemented.")
	return false
func remove_item(_item_id: StringName, _amount: int) -> bool:
	push_warning("InventoryService is not implemented.")
	return false

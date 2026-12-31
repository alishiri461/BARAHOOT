class_name CraftingService
extends RefCounted
## Crafting must validate every ingredient before mutating inventory.
func can_craft(_recipe_id: StringName) -> bool:
	return false
func craft(_recipe_id: StringName) -> bool:
	push_warning("CraftingService is not implemented.")
	return false

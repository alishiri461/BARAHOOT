class_name CraftingService
extends RefCounted
const RECIPES := {
	"stone_axe": {"ingredients": {"wood": 3, "stone": 2}, "result": "stone_axe", "amount": 1},
	"campfire": {"ingredients": {"wood": 5, "stone": 4}, "result": "campfire_kit", "amount": 1},
	"bandage": {"ingredients": {"fiber": 3}, "result": "bandage", "amount": 1}
}
var inventory: InventoryService

func _init(p_inventory: InventoryService) -> void:
	inventory = p_inventory

func can_craft(recipe_id: String) -> bool:
	if inventory == null or not RECIPES.has(recipe_id):
		return false
	var recipe: Dictionary = RECIPES[recipe_id]
	for item_id in recipe["ingredients"]:
		if not inventory.has_item(item_id, int(recipe["ingredients"][item_id])):
			return false
	return true

func craft(recipe_id: String) -> bool:
	if not can_craft(recipe_id):
		return false
	var recipe: Dictionary = RECIPES[recipe_id]
	var result_id: String = recipe["result"]
	if inventory.get_amount(result_id) == 0 and inventory.get_snapshot().size() >= InventoryService.MAX_SLOTS:
		return false
	for item_id in recipe["ingredients"]:
		if not inventory.remove_item(item_id, int(recipe["ingredients"][item_id])):
			push_error("Craft transaction invariant failed: " + recipe_id)
			return false
	if not inventory.add_item(result_id, int(recipe["amount"])):
		push_error("Craft output insertion failed: " + recipe_id)
		return false
	return true

class_name CraftingService
extends RefCounted

signal crafted(recipe_id: StringName, output_item_id: StringName, amount: int)

const RECIPES := {
	"stone_axe": {"ingredients": {"wood": 3, "stone": 2}, "result": "stone_axe", "amount": 1},
	"campfire": {"ingredients": {"wood": 5, "stone": 4}, "result": "campfire_kit", "amount": 1},
	"bandage": {"ingredients": {"fiber": 3}, "result": "bandage", "amount": 1},
    "wooden_wall": {"ingredients": {"wood": 6, "fiber": 2}, "result": "wood_wall_kit", "amount": 1},
    "storage_crate": {"ingredients": {"wood": 8, "stone": 3}, "result": "storage_kit", "amount": 1}
}

var inventory: InventoryService
var progression: QuestService

func _init(p_inventory: InventoryService, p_progression: QuestService = null) -> void:
	inventory = p_inventory
	progression = p_progression

func is_recipe_unlocked(recipe_id: String) -> bool:
	if not RECIPES.has(recipe_id):
		return false
	return progression == null or progression.is_recipe_unlocked(recipe_id)

func can_craft(recipe_id: String) -> bool:
	if inventory == null or not is_recipe_unlocked(recipe_id):
		return false
	var recipe: Dictionary = RECIPES[recipe_id]
	var ingredients: Dictionary = recipe["ingredients"]
	for item_id in ingredients:
		if not inventory.has_item(String(item_id), int(ingredients[item_id])):
			return false
	var output_id := String(recipe["result"])
	var output_amount := int(recipe["amount"])
	var after_removal := inventory.get_snapshot()
	for item_id in ingredients:
		var remaining := int(after_removal.get(item_id, 0)) - int(ingredients[item_id])
		if remaining <= 0:
			after_removal.erase(item_id)
		else:
			after_removal[item_id] = remaining
	var current := int(after_removal.get(output_id, 0))
	return current + output_amount <= ItemCatalog.max_stack(output_id) and (current > 0 or after_removal.size() < InventoryService.MAX_SLOTS)

func craft(recipe_id: String) -> bool:
	if not can_craft(recipe_id):
		return false
	var recipe: Dictionary = RECIPES[recipe_id]
	var ingredients: Dictionary = recipe["ingredients"]
	var output_id := String(recipe["result"])
	var output_amount := int(recipe["amount"])
	if not inventory.apply_transaction(ingredients, {output_id: output_amount}):
		return false
	crafted.emit(StringName(recipe_id), StringName(output_id), output_amount)
	return true

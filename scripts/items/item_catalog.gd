class_name ItemCatalog
extends RefCounted
## Canonical item identifiers and domain constraints. Keep IDs stable for save compatibility.
const DEFINITIONS := {
	"wood": {"max_stack": 99, "category": "resource"},
	"stone": {"max_stack": 99, "category": "resource"},
	"fiber": {"max_stack": 99, "category": "resource"},
	"stone_axe": {"max_stack": 1, "category": "tool"},
	"campfire_kit": {"max_stack": 5, "category": "building"},
    "wood_wall_kit": {"max_stack": 20, "category": "building"},
    "storage_kit": {"max_stack": 10, "category": "building"},
	"bandage": {"max_stack": 20, "category": "consumable"},
	"dried_dates": {"max_stack": 12, "category": "consumable"},
	"water_flask": {"max_stack": 12, "category": "consumable"}
}
static func contains(item_id: String) -> bool:
	return DEFINITIONS.has(item_id)
static func max_stack(item_id: String) -> int:
	if not DEFINITIONS.has(item_id):
		return 0
	return int(DEFINITIONS[item_id]["max_stack"])
static func category(item_id: String) -> String:
	if not DEFINITIONS.has(item_id):
		return ""
	return String(DEFINITIONS[item_id]["category"])

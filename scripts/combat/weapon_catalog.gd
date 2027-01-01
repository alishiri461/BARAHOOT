class_name WeaponCatalog
extends RefCounted
## Canonical immutable-by-convention firearm definitions. IDs are save-data contracts.

const DEFINITIONS := {
	"pistol": {
		"display_name": "Pistol",
		"damage": 24.0,
		"range": 55.0,
		"fire_interval": 0.28,
		"reload_time": 1.35,
		"magazine_size": 12,
		"starting_reserve": 48
	},
	"akm": {
		"display_name": "AKM",
		"damage": 18.0,
		"range": 85.0,
		"fire_interval": 0.095,
		"reload_time": 2.15,
		"magazine_size": 30,
		"starting_reserve": 120
	}
}

static func contains(weapon_id: String) -> bool:
	return DEFINITIONS.has(weapon_id)

static func get_definition(weapon_id: String) -> Dictionary:
	if not DEFINITIONS.has(weapon_id):
		return {}
	return DEFINITIONS[weapon_id].duplicate(true)

static func get_weapon_ids() -> Array[String]:
	var ids: Array[String] = []
	for weapon_id in DEFINITIONS:
		ids.append(String(weapon_id))
	ids.sort()
	return ids

class_name EnemyLootTable
extends RefCounted
## Centralized deterministic loot definitions keyed by persisted enemy archetype ID.

const TABLE := {
	"hostile_basic": [
		{"item_id": "fiber", "amount": 1}
	]
}

static func get_drops(archetype_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var entries: Variant = TABLE.get(archetype_id, [])
	if not entries is Array:
		return result
	for entry in entries:
		if entry is Dictionary:
			result.append(entry.duplicate(true))
	return result

static func supports_archetype(archetype_id: String) -> bool:
	return TABLE.has(archetype_id)

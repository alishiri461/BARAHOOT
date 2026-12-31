class_name InventoryService
extends RefCounted
const MAX_SLOTS := 24
const MAX_STACK := 99
var _stacks: Dictionary = {}

func can_add_item(item_id: String, amount: int = 1) -> bool:
	if item_id.is_empty() or amount <= 0:
		return false
	var current := int(_stacks.get(item_id, 0))
	return current + amount <= MAX_STACK and (current > 0 or _stacks.size() < MAX_SLOTS)

func has_item(item_id: String, amount: int = 1) -> bool:
	return amount > 0 and int(_stacks.get(item_id, 0)) >= amount

func add_item(item_id: String, amount: int) -> bool:
	if not can_add_item(item_id, amount):
		return false
	_stacks[item_id] = int(_stacks.get(item_id, 0)) + amount
	return true

func remove_item(item_id: String, amount: int) -> bool:
	if amount <= 0 or not has_item(item_id, amount):
		return false
	var remaining := int(_stacks[item_id]) - amount
	if remaining == 0:
		_stacks.erase(item_id)
	else:
		_stacks[item_id] = remaining
	return true

func get_amount(item_id: String) -> int:
	return int(_stacks.get(item_id, 0))

func get_snapshot() -> Dictionary:
	return _stacks.duplicate(true)

func restore(snapshot: Dictionary) -> bool:
	if snapshot.size() > MAX_SLOTS:
		return false
	var candidate: Dictionary = {}
	for key in snapshot:
		if not key is String or String(key).is_empty():
			return false
		var amount := int(snapshot[key])
		if amount < 1 or amount > MAX_STACK:
			return false
		candidate[key] = amount
	_stacks = candidate
	return true

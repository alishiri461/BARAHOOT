class_name InventoryService
extends RefCounted

signal changed(snapshot: Dictionary)

const MAX_SLOTS := 24
var _stacks: Dictionary = {}

func can_add_item(item_id: String, amount: int = 1) -> bool:
	if amount <= 0 or not ItemCatalog.contains(item_id):
		return false
	var current := int(_stacks.get(item_id, 0))
	return current + amount <= ItemCatalog.max_stack(item_id) and (current > 0 or _stacks.size() < MAX_SLOTS)

func has_item(item_id: String, amount: int = 1) -> bool:
	return amount > 0 and int(_stacks.get(item_id, 0)) >= amount

func add_item(item_id: String, amount: int) -> bool:
	if not can_add_item(item_id, amount):
		return false
	_stacks[item_id] = int(_stacks.get(item_id, 0)) + amount
	changed.emit(get_snapshot())
	return true

func remove_item(item_id: String, amount: int) -> bool:
	if amount <= 0 or not has_item(item_id, amount):
		return false
	var remaining := int(_stacks[item_id]) - amount
	if remaining == 0:
		_stacks.erase(item_id)
	else:
		_stacks[item_id] = remaining
	changed.emit(get_snapshot())
	return true

## Applies all ingredient removals and outputs to a candidate state, then commits once.
## The live inventory is unchanged if any precondition or capacity check fails.
func apply_transaction(consumed: Dictionary, produced: Dictionary) -> bool:
	var candidate := _stacks.duplicate(true)
	for item_id_variant in consumed:
		if not item_id_variant is String:
			return false
		var item_id := String(item_id_variant)
		var amount_variant: Variant = consumed[item_id_variant]
		if not NumericValidation.is_integer_value(amount_variant) or int(amount_variant) <= 0 or not ItemCatalog.contains(item_id):
			return false
		var current := int(candidate.get(item_id, 0))
		if current < int(amount_variant):
			return false
		var remaining := current - int(amount_variant)
		if remaining == 0:
			candidate.erase(item_id)
		else:
			candidate[item_id] = remaining
	for item_id_variant in produced:
		if not item_id_variant is String:
			return false
		var item_id := String(item_id_variant)
		var amount_variant: Variant = produced[item_id_variant]
		if not amount_variant is int or int(amount_variant) <= 0 or not ItemCatalog.contains(item_id):
			return false
		var current := int(candidate.get(item_id, 0))
		if current + int(amount_variant) > ItemCatalog.max_stack(item_id):
			return false
		if current == 0 and candidate.size() >= MAX_SLOTS:
			return false
		candidate[item_id] = current + int(amount_variant)
	_stacks = candidate
	changed.emit(get_snapshot())
	return true

## Moves the complete source inventory to destination atomically or moves nothing.
func can_transfer_all_to(destination: InventoryService) -> bool:
    if destination == null or destination == self:
        return false
    var candidate: Dictionary = destination._stacks.duplicate(true)
    for item_id in _stacks:
        var amount := int(_stacks[item_id])
        var current := int(candidate.get(item_id, 0))
        if current + amount > ItemCatalog.max_stack(String(item_id)):
            return false
        if current == 0 and candidate.size() >= MAX_SLOTS:
            return false
        candidate[item_id] = current + amount
    return true

func transfer_all_to(destination: InventoryService) -> bool:
    if not can_transfer_all_to(destination):
        return false
    var candidate: Dictionary = destination._stacks.duplicate(true)
    for item_id in _stacks:
        candidate[item_id] = int(candidate.get(item_id, 0)) + int(_stacks[item_id])
    _stacks.clear()
    destination._stacks = candidate
    changed.emit(get_snapshot())
    destination.changed.emit(destination.get_snapshot())
    return true

func get_amount(item_id: String) -> int:
	return int(_stacks.get(item_id, 0))

func get_snapshot() -> Dictionary:
	return _stacks.duplicate(true)

static func validate_snapshot(snapshot: Variant) -> bool:
	if not snapshot is Dictionary or snapshot.size() > MAX_SLOTS:
		return false
	for key_variant in snapshot:
		if not key_variant is String:
			return false
		var item_id := String(key_variant)
		var amount_variant: Variant = snapshot[key_variant]
		if not ItemCatalog.contains(item_id) or not NumericValidation.is_integer_value(amount_variant):
			return false
		var amount := int(amount_variant)
		if amount < 1 or amount > ItemCatalog.max_stack(item_id):
			return false
	return true

func restore(snapshot: Dictionary) -> bool:
	if not validate_snapshot(snapshot):
		return false
	var candidate: Dictionary = {}
	for item_id in snapshot:
		candidate[String(item_id)] = int(snapshot[item_id])
	_stacks = candidate
	changed.emit(get_snapshot())
	return true

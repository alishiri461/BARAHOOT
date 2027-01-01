class_name StorageContainer
extends Node
## Persistent container inventory. Transfers are all-or-nothing across both inventories.

var inventory := InventoryService.new()

func get_snapshot() -> Dictionary:
    return inventory.get_snapshot()

func validate_snapshot(snapshot: Variant) -> bool:
    return InventoryService.validate_snapshot(snapshot)

func restore_snapshot(snapshot: Dictionary) -> bool:
    return inventory.restore(snapshot)

func store_all_from(source: InventoryService) -> bool:
    return source != null and source.transfer_all_to(inventory)

func take_all_to(destination: InventoryService) -> bool:
    return destination != null and inventory.transfer_all_to(destination)

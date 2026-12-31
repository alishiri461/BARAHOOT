extends Node
## Global gameplay event channel. Document payload contracts before use.
signal player_health_changed(current: float, maximum: float)
signal player_survival_changed(stat_id: StringName, value: float)
signal inventory_changed
signal item_collected(item_id: StringName, amount: int)
signal crafting_completed(recipe_id: StringName)
signal entity_died(entity_id: StringName)

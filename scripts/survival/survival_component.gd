class_name SurvivalComponent
extends Node
## Bounded survival values; depletion and balancing rules are not implemented.
signal stat_changed(stat_id: StringName, value: float)
@export_range(0.0, 100.0, 1.0) var health := 100.0
@export_range(0.0, 100.0, 1.0) var hunger := 100.0
@export_range(0.0, 100.0, 1.0) var thirst := 100.0
func apply_damage(amount: float) -> void:
	if amount <= 0.0:
		return
	health = clampf(health - amount, 0.0, 100.0)
	stat_changed.emit(&"health", health)

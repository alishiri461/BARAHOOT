class_name DamageInfo
extends RefCounted
## Shared damage payload; immutable by convention.
var amount: float
var source_id: StringName
var damage_type: StringName
func _init(p_amount: float, p_source_id: StringName, p_damage_type: StringName = &"physical") -> void:
	amount = maxf(0.0, p_amount)
	source_id = p_source_id
	damage_type = p_damage_type

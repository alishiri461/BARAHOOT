class_name SurvivalComponent
extends Node
signal stat_changed(stat_id: StringName, value: float)
signal died
@export_range(1.0, 100.0, 1.0) var max_health := 100.0
@export_range(0.0, 100.0, 1.0) var health := 100.0
@export_range(0.0, 100.0, 1.0) var hunger := 100.0
@export_range(0.0, 100.0, 1.0) var thirst := 100.0
@export_range(0.0, 5.0, 0.05) var hunger_loss_per_minute := 1.5
@export_range(0.0, 8.0, 0.05) var thirst_loss_per_minute := 2.5
@export_range(0.0, 20.0, 0.1) var starvation_damage_per_second := 2.0
var _dead := false

func _process(delta: float) -> void:
	if _dead:
		return
	_set_stat(&"hunger", hunger - hunger_loss_per_minute * delta / 60.0)
	_set_stat(&"thirst", thirst - thirst_loss_per_minute * delta / 60.0)
	if hunger <= 0.0 or thirst <= 0.0:
		apply_damage(starvation_damage_per_second * delta)

func apply_damage(amount: float) -> void:
	if _dead or amount <= 0.0:
		return
	_set_stat(&"health", health - amount)
	if health <= 0.0:
		_dead = true
		died.emit()

func restore_health(amount: float) -> void:
	if not _dead and amount > 0.0:
		_set_stat(&"health", health + amount)

func consume_food(hunger_restore: float, thirst_restore: float = 0.0) -> void:
	if _dead:
		return
	_set_stat(&"hunger", hunger + maxf(0.0, hunger_restore))
	_set_stat(&"thirst", thirst + maxf(0.0, thirst_restore))

func get_snapshot() -> Dictionary:
	return {"health": health, "hunger": hunger, "thirst": thirst}

func restore_snapshot(snapshot: Dictionary) -> bool:
	for key in ["health", "hunger", "thirst"]:
		if not snapshot.has(key):
			return false
		var value := float(snapshot[key])
		if is_nan(value) or is_inf(value) or value < 0.0 or value > 100.0:
			return false
	health = float(snapshot["health"])
	hunger = float(snapshot["hunger"])
	thirst = float(snapshot["thirst"])
	_dead = health <= 0.0
	if _dead:
		died.emit()
	return true

func _set_stat(stat_id: StringName, value: float) -> void:
	var bounded := clampf(value, 0.0, 100.0)
	match stat_id:
		&"health": health = bounded
		&"hunger": hunger = bounded
		&"thirst": thirst = bounded
	stat_changed.emit(stat_id, bounded)

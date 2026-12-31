class_name WorldClock
extends Node

signal time_changed(elapsed_seconds: float, day_number: int, hour: int, minute: int)

@export_range(1.0, 3600.0, 1.0) var game_seconds_per_real_second := 60.0
var elapsed_seconds := 8.0 * 60.0 * 60.0
var _emit_accumulator := 0.0

func _process(delta: float) -> void:
	elapsed_seconds += delta * game_seconds_per_real_second
	_emit_accumulator += delta
	if _emit_accumulator >= 1.0:
		_emit_accumulator = 0.0
		_emit_time()

func get_snapshot() -> Dictionary:
	return {"elapsed_seconds": elapsed_seconds}

func validate_snapshot(snapshot: Variant) -> bool:
	if not snapshot is Dictionary:
		return false
	var value: Variant = snapshot.get("elapsed_seconds")
	return SaveContract.is_finite_number(value) and float(value) >= 0.0 and float(value) <= 315360000.0

func restore_snapshot(snapshot: Dictionary) -> bool:
	if not validate_snapshot(snapshot):
		return false
	elapsed_seconds = float(snapshot["elapsed_seconds"])
	_emit_time()
	return true

func get_display_time() -> String:
	var total_minutes := int(floor(elapsed_seconds / 60.0))
	var minute := total_minutes % 60
	var hour := int(floor(float(total_minutes % 1440) / 60.0))
	var day := int(floor(elapsed_seconds / 86400.0)) + 1
	return "DAY %d  %02d:%02d" % [day, hour, minute]

func _emit_time() -> void:
	var total_minutes := int(floor(elapsed_seconds / 60.0))
	time_changed.emit(elapsed_seconds, int(floor(elapsed_seconds / 86400.0)) + 1, int(floor(float(total_minutes % 1440) / 60.0)), total_minutes % 60)

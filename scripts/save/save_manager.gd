extends Node
## Versioned JSON persistence with a temporary file and one recoverable backup.
const SCHEMA_VERSION := 1
const SAVE_DIR := "user://saves"
const SAVE_PATH := SAVE_DIR + "/slot_01.json"
const TEMP_PATH := SAVE_DIR + "/slot_01.tmp"
const BACKUP_PATH := SAVE_DIR + "/slot_01.bak"

func save_game(payload: Dictionary) -> bool:
	var validation := _validate_payload(payload)
	if not validation:
		push_warning("Save rejected: invalid payload.")
		return false
	var envelope := {"schema_version": SCHEMA_VERSION, "payload": payload}
	var encoded := JSON.stringify(envelope, "\t")
	if encoded.is_empty():
		push_error("Could not encode save data.")
		return false
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR)) != OK:
		push_error("Could not create save directory.")
		return false
	var file := FileAccess.open(TEMP_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Could not open temporary save file: " + str(FileAccess.get_open_error()))
		return false
	file.store_string(encoded)
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		_remove_if_exists(TEMP_PATH)
		push_error("Save write failed: " + str(write_error))
		return false
	if FileAccess.file_exists(SAVE_PATH):
		_remove_if_exists(BACKUP_PATH)
		var backup_error := DirAccess.copy_absolute(ProjectSettings.globalize_path(SAVE_PATH), ProjectSettings.globalize_path(BACKUP_PATH))
		if backup_error != OK:
			_remove_if_exists(TEMP_PATH)
			push_error("Could not preserve previous save as backup.")
			return false
		_remove_if_exists(SAVE_PATH)
	var rename_error := DirAccess.rename_absolute(ProjectSettings.globalize_path(TEMP_PATH), ProjectSettings.globalize_path(SAVE_PATH))
	if rename_error != OK:
		push_error("Could not finalize save file: " + str(rename_error))
		return false
	return true

func load_game() -> Dictionary:
	var primary := _read_file(SAVE_PATH)
	if primary.get("ok", false):
		return {"ok": true, "payload": primary["payload"], "recovered": false}
	var backup := _read_file(BACKUP_PATH)
	if backup.get("ok", false):
		push_warning("Primary save invalid; recovered from backup.")
		return {"ok": true, "payload": backup["payload"], "recovered": true}
	return {"ok": false, "error": "No valid save slot found."}

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(BACKUP_PATH)

func _read_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"ok": false}
	var raw := file.get_as_text()
	file.close()
	var parser := JSON.new()
	if parser.parse(raw) != OK or not parser.data is Dictionary:
		return {"ok": false}
	var envelope: Dictionary = parser.data
	var version := int(envelope.get("schema_version", -1))
	if version != SCHEMA_VERSION:
		return {"ok": false}
	var payload: Variant = envelope.get("payload")
	if not payload is Dictionary or not _validate_payload(payload):
		return {"ok": false}
	return {"ok": true, "payload": payload}

func _validate_payload(payload: Dictionary) -> bool:
	if not payload.has("player") or not payload["player"] is Dictionary:
		return false
	var player: Dictionary = payload["player"]
	if not player.has("position") or not player["position"] is Array or player["position"].size() != 3:
		return false
	for component in player["position"]:
		if not (component is int or component is float) or is_nan(float(component)) or is_inf(float(component)):
			return false
	if not player.has("inventory") or not player["inventory"] is Dictionary:
		return false
	if not player.has("survival") or not player["survival"] is Dictionary:
		return false
	var stats: Dictionary = player["survival"]
	for key in ["health", "hunger", "thirst"]:
		if not stats.has(key) or not (stats[key] is int or stats[key] is float):
			return false
		if is_nan(float(stats[key])) or is_inf(float(stats[key])) or float(stats[key]) < 0.0 or float(stats[key]) > 100.0:
			return false
	if payload.has("resources") and not payload["resources"] is Dictionary:
		return false
	return true

func _remove_if_exists(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

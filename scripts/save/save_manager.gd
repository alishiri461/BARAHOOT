extends Node
## Persistence application adapter. File operations are isolated behind SaveFileStore.
const SAVE_DIR := "user://saves"

var storage_directory := SAVE_DIR
var file_store: SaveFileStore = SaveFileStore.new()

func _primary_path() -> String:
    return storage_directory.path_join("slot_01.json")

func _temp_path() -> String:
    return storage_directory.path_join("slot_01.tmp")

func _backup_path() -> String:
    return storage_directory.path_join("slot_01.bak")

func save_game(payload: Dictionary) -> bool:
    if not SaveContract.validate_payload(payload):
        push_warning("Save rejected: payload failed schema validation.")
        return false
    var envelope := {
        "schema_version": SaveContract.CURRENT_SCHEMA_VERSION,
        "saved_at_unix": int(Time.get_unix_time_from_system()),
        "payload": payload
    }
    var encoded := JSON.stringify(envelope, "\t")
    if encoded.is_empty() or encoded.to_utf8_buffer().size() > SaveContract.MAX_SAVE_BYTES:
        push_error("Save serialization failed or exceeded the size limit.")
        return false
    if not file_store.ensure_directory(storage_directory):
        push_error("Could not create save directory.")
        return false
    if not _remove_if_exists(_temp_path()):
        return false
    if not file_store.write_text(_temp_path(), encoded):
        _remove_if_exists(_temp_path())
        push_error("Temporary save write failed.")
        return false

    if file_store.exists(_primary_path()):
        var previous_primary := _read_file(_primary_path())
        if previous_primary.get("ok", false):
            if not _remove_if_exists(_backup_path()):
                _remove_if_exists(_temp_path())
                return false
            if file_store.copy_file(_primary_path(), _backup_path()) != OK:
                _remove_if_exists(_temp_path())
                push_error("Could not preserve previous valid save.")
                return false
        if not _remove_if_exists(_primary_path()):
            _remove_if_exists(_temp_path())
            return false

    var rename_error := file_store.rename_file(_temp_path(), _primary_path())
    if rename_error != OK:
        if file_store.exists(_backup_path()) and not file_store.exists(_primary_path()):
            if file_store.copy_file(_backup_path(), _primary_path()) != OK:
                push_error("Save finalization failed and backup restoration also failed.")
        _remove_if_exists(_temp_path())
        push_error("Could not finalize save file: " + str(rename_error))
        return false
    return true

func load_game() -> Dictionary:
    var primary := _read_file(_primary_path())
    if primary.get("ok", false):
        return {"ok": true, "payload": primary["payload"], "recovered": false}
    var backup := _read_file(_backup_path())
    if backup.get("ok", false):
        push_warning("Primary save invalid; loaded the last known-good backup.")
        return {"ok": true, "payload": backup["payload"], "recovered": true}
    return {"ok": false, "error": "No valid save slot found."}

func has_save() -> bool:
    return file_store.exists(_primary_path()) or file_store.exists(_backup_path())

func clear_save() -> bool:
    for path in [_temp_path(), _primary_path(), _backup_path()]:
        if not _remove_if_exists(path):
            return false
    return true

func _read_file(path: String) -> Dictionary:
    var read_result := file_store.read_text(path, SaveContract.MAX_SAVE_BYTES)
    if not read_result.get("ok", false):
        return read_result
    var parser := JSON.new()
    if parser.parse(String(read_result["text"])) != OK or not parser.data is Dictionary:
        return {"ok": false, "error": "invalid_json"}
    var envelope: Dictionary = parser.data
    var version_variant: Variant = envelope.get("schema_version", -1)
    if not SaveContract.is_finite_number(version_variant):
        return {"ok": false, "error": "unsupported_schema"}
    var version_number := float(version_variant)
    if floorf(version_number) != version_number or not SaveContract.is_supported_version(int(version_number)):
        return {"ok": false, "error": "unsupported_schema"}
    if envelope.has("saved_at_unix"):
        var timestamp: Variant = envelope["saved_at_unix"]
        if not SaveContract.is_finite_number(timestamp) or floorf(float(timestamp)) != float(timestamp) or float(timestamp) < 0.0:
            return {"ok": false, "error": "invalid_timestamp"}
    var payload: Variant = envelope.get("payload")
    if not SaveContract.validate_payload(payload):
        return {"ok": false, "error": "invalid_payload"}
    return {"ok": true, "payload": payload}

func _remove_if_exists(path: String) -> bool:
    if not file_store.remove_file(path):
        push_error("Could not remove save file: " + path)
        return false
    return true

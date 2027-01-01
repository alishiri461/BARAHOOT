class_name SaveFileStore
extends RefCounted
## Narrow filesystem adapter so persistence behavior can be tested with deterministic failures.

func ensure_directory(path: String) -> bool:
    return DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path)) == OK

func exists(path: String) -> bool:
    return FileAccess.file_exists(path)

func read_text(path: String, max_bytes: int) -> Dictionary:
    if not exists(path):
        return {"ok": false, "error": "missing"}
    var file := FileAccess.open(path, FileAccess.READ)
    if file == null:
        return {"ok": false, "error": "unreadable"}
    if file.get_length() <= 0 or file.get_length() > max_bytes:
        file.close()
        return {"ok": false, "error": "invalid_size"}
    var content := file.get_as_text()
    file.close()
    return {"ok": true, "text": content}

func write_text(path: String, content: String) -> bool:
    var file := FileAccess.open(path, FileAccess.WRITE)
    if file == null:
        return false
    file.store_string(content)
    file.flush()
    var write_error := file.get_error()
    file.close()
    return write_error == OK

func copy_file(source: String, destination: String) -> int:
    return DirAccess.copy_absolute(ProjectSettings.globalize_path(source), ProjectSettings.globalize_path(destination))

func rename_file(source: String, destination: String) -> int:
    return DirAccess.rename_absolute(ProjectSettings.globalize_path(source), ProjectSettings.globalize_path(destination))

func remove_file(path: String) -> bool:
    if not exists(path):
        return true
    return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK

class_name SaveContract
extends RefCounted
## Save format contract only; serialization and disk I/O are not implemented.
const CURRENT_SCHEMA_VERSION := 1
const SAVE_ROOT := "user://saves"
static func is_supported_version(version: int) -> bool:
	return version > 0 and version <= CURRENT_SCHEMA_VERSION

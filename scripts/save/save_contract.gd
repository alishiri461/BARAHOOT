class_name SaveContract
extends RefCounted
const CURRENT_SCHEMA_VERSION := 1
static func is_supported_version(version: int) -> bool:
	return version == CURRENT_SCHEMA_VERSION

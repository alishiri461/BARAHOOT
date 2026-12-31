class_name WorldRegistry
extends Node
## Weak-reference registry for runtime world entities.
var _entities: Dictionary = {}
func register_entity(entity_id: StringName, entity: Node) -> bool:
	if entity_id == &"" or not is_instance_valid(entity) or _entities.has(entity_id):
		return false
	_entities[entity_id] = weakref(entity)
	return true
func unregister_entity(entity_id: StringName) -> void:
	_entities.erase(entity_id)
func get_entity(entity_id: StringName) -> Node:
	if not _entities.has(entity_id):
		return null
	var reference: WeakRef = _entities[entity_id]
	var entity := reference.get_ref() as Node
	if entity == null:
		_entities.erase(entity_id)
	return entity

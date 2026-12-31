class_name BuildingService
extends Node3D

signal building_placed(building_type: StringName)
signal building_removed(building_type: StringName)

const MAX_BUILDINGS := 12
const PLACEMENT_RADIUS := 0.48
var _buildings: Array[StaticBody3D] = []

func place_campfire(world_position: Vector3, inventory: InventoryService) -> bool:
	if inventory == null or not inventory.has_item("campfire_kit"):
		return false
	if _buildings.size() >= MAX_BUILDINGS or not _is_valid_placement(world_position):
		return false
	var building := _make_campfire()
	if not inventory.remove_item("campfire_kit", 1):
		building.free()
		return false
	building.global_position = world_position
	add_child(building)
	_buildings.append(building)
	building_placed.emit(&"campfire")
	return true

func dismantle_nearest_campfire(world_position: Vector3, max_distance: float = 2.5) -> bool:
	var nearest: StaticBody3D
	var nearest_distance := max_distance
	for building in _buildings:
		if not is_instance_valid(building):
			continue
		var distance := building.global_position.distance_to(world_position)
		if distance <= nearest_distance:
			nearest = building
			nearest_distance = distance
	if nearest == null:
		return false
	_buildings.erase(nearest)
	nearest.queue_free()
	building_removed.emit(&"campfire")
	return true

func get_snapshot() -> Array[Dictionary]:
	var snapshot: Array[Dictionary] = []
	for building in _buildings:
		if not is_instance_valid(building):
			continue
		snapshot.append({
			"type": "campfire",
			"position": [building.global_position.x, building.global_position.y, building.global_position.z],
			"rotation_y": building.rotation.y
		})
	return snapshot

func validate_snapshot(snapshot: Variant) -> bool:
	if not snapshot is Array or snapshot.size() > MAX_BUILDINGS:
		return false
	var candidate_positions: Array[Vector3] = []
	for entry in snapshot:
		if not entry is Dictionary or String(entry.get("type", "")) != "campfire":
			return false
		var position_data: Variant = entry.get("position")
		if not position_data is Array or position_data.size() != 3:
			return false
		for component in position_data:
			if not SaveContract.is_finite_number(component):
				return false
		var position := Vector3(float(position_data[0]), float(position_data[1]), float(position_data[2]))
		if not _is_position_in_world(position):
			return false
		if entry.has("rotation_y") and not SaveContract.is_finite_number(entry["rotation_y"]):
			return false
		for existing_position in candidate_positions:
			if existing_position.distance_to(position) < PLACEMENT_RADIUS * 2.0:
				return false
		candidate_positions.append(position)
	return true

func restore_snapshot(snapshot: Array) -> bool:
	if not validate_snapshot(snapshot):
		return false
	var candidate_positions: Array[Vector3] = []
	for entry in snapshot:
		var position_data: Array = entry["position"]
		candidate_positions.append(Vector3(float(position_data[0]), float(position_data[1]), float(position_data[2])))
	for building in _buildings:
		if is_instance_valid(building):
			building.queue_free()
	_buildings.clear()
	for index in range(snapshot.size()):
		var entry: Dictionary = snapshot[index]
		var building := _make_campfire()
		building.position = candidate_positions[index]
		building.rotation.y = float(entry.get("rotation_y", 0.0))
		add_child(building)
		_buildings.append(building)
	return true

func _is_valid_placement(world_position: Vector3) -> bool:
	if not _is_position_in_world(world_position) or get_world_3d() == null:
		return false
	var shape := SphereShape3D.new()
	shape.radius = PLACEMENT_RADIUS
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, world_position + Vector3.UP * 0.9)
	query.collision_mask = 1
	var overlaps := get_world_3d().direct_space_state.intersect_shape(query, 24)
	for overlap in overlaps:
		var collider: Object = overlap.get("collider")
		if collider is Node and ((collider as Node).is_in_group("player") or (collider as Node).is_in_group("build_surfaces")):
			continue
		return false
	for building in _buildings:
		if is_instance_valid(building) and building.global_position.distance_to(world_position) < PLACEMENT_RADIUS * 2.0:
			return false
	return true

func _is_position_in_world(position: Vector3) -> bool:
	return SaveContract.is_finite_number(position.x) \
		and SaveContract.is_finite_number(position.y) \
		and SaveContract.is_finite_number(position.z) \
		and absf(position.x) <= 35.0 \
		and absf(position.z) <= 35.0 \
		and position.y >= 0.45 \
		and position.y <= 0.65

func _make_campfire() -> StaticBody3D:
	var building := StaticBody3D.new()
	building.name = "Campfire_%02d" % _buildings.size()
	building.add_to_group("buildings")
	var collision := CollisionShape3D.new()
	var collision_shape := CylinderShape3D.new()
	collision_shape.radius = 0.52
	collision_shape.height = 0.42
	collision.shape = collision_shape
	collision.position.y = 0.21
	building.add_child(collision)
	var stone_ring := MeshInstance3D.new()
	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = 0.62
	ring_mesh.bottom_radius = 0.68
	ring_mesh.height = 0.18
	stone_ring.mesh = ring_mesh
	stone_ring.position.y = 0.09
	var stone_material := StandardMaterial3D.new()
	stone_material.albedo_color = Color(0.30, 0.31, 0.32)
	stone_material.roughness = 1.0
	stone_ring.material_override = stone_material
	building.add_child(stone_ring)
	for index in range(2):
		var log := MeshInstance3D.new()
		var log_mesh := CylinderMesh.new()
		log_mesh.top_radius = 0.09
		log_mesh.bottom_radius = 0.09
		log_mesh.height = 0.85
		log.mesh = log_mesh
		log.position = Vector3(0.0, 0.25, 0.0)
		log.rotation = Vector3(PI * 0.5, float(index) * PI * 0.5, 0.0)
		var log_material := StandardMaterial3D.new()
		log_material.albedo_color = Color(0.28, 0.15, 0.08)
		log_material.roughness = 1.0
		log.material_override = log_material
		building.add_child(log)
	var flame := MeshInstance3D.new()
	var flame_mesh := SphereMesh.new()
	flame_mesh.radius = 0.18
	flame_mesh.height = 0.42
	flame.mesh = flame_mesh
	flame.position.y = 0.48
	var flame_material := StandardMaterial3D.new()
	flame_material.albedo_color = Color(1.0, 0.34, 0.06)
	flame_material.emission_enabled = true
	flame_material.emission = Color(1.0, 0.16, 0.02)
	flame_material.emission_energy_multiplier = 1.2
	flame.material_override = flame_material
	building.add_child(flame)
	return building

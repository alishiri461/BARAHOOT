class_name BuildingService
extends Node3D
## Application service: validates placement, coordinates inventory transactions and owns building instances.

signal building_placed(building_type: StringName)
signal building_removed(building_type: StringName)
signal navigation_geometry_changed

const MAX_BUILDINGS := 24
const FACTORY := preload("res://scripts/building/building_factory.gd")
const PLACEMENT_VALIDATOR := preload("res://scripts/building/building_placement_validator.gd")

var _buildings: Array[StaticBody3D] = []
var _preview: MeshInstance3D
var _preview_type := ""
var _preview_valid := false

func can_place_building(
    building_type: String,
    world_position: Vector3,
    rotation_y: float,
    excluded_rid: RID = RID()
) -> bool:
    if _buildings.size() >= MAX_BUILDINGS:
        return false
    return PLACEMENT_VALIDATOR.can_place(self, building_type, world_position, rotation_y, excluded_rid)

func place_building(
    building_type: String,
    world_position: Vector3,
    rotation_y: float,
    inventory: InventoryService,
    excluded_rid: RID = RID()
) -> bool:
    var item_id := BuildingCatalog.item_id(building_type)
    if item_id.is_empty() or inventory == null or not inventory.has_item(item_id):
        return false
    if not can_place_building(building_type, world_position, rotation_y, excluded_rid):
        return false
    var building := FACTORY.create_building(building_type)
    if building == null:
        return false
    if not inventory.remove_item(item_id, 1):
        building.free()
        return false
    building.position = world_position
    building.rotation.y = rotation_y
    add_child(building)
    _buildings.append(building)
    hide_preview()
    building_placed.emit(StringName(building_type))
    navigation_geometry_changed.emit()
    return true

func place_campfire(world_position: Vector3, inventory: InventoryService) -> bool:
    return place_building("campfire", world_position, 0.0, inventory)

func dismantle_building(building: StaticBody3D, inventory: InventoryService) -> bool:
    if building == null or inventory == null or not _buildings.has(building):
        return false
    var building_type := String(building.get_meta("building_type", ""))
    var refund_item := BuildingCatalog.item_id(building_type)
    if refund_item.is_empty():
        return false
    var storage := building.get_node_or_null("StorageContainer") as StorageContainer
    if storage != null and not storage.get_snapshot().is_empty():
        return false
    if not inventory.can_add_item(refund_item, 1) or not inventory.add_item(refund_item, 1):
        return false
    _buildings.erase(building)
    building_removed.emit(StringName(building_type))
    building.queue_free()
    navigation_geometry_changed.emit()
    return true

func dismantle_nearest_campfire(world_position: Vector3, max_distance: float = 2.5) -> bool:
    for building in _buildings:
        if not is_instance_valid(building) or String(building.get_meta("building_type", "")) != "campfire":
            continue
        if building.global_position.distance_to(world_position) <= max_distance:
            return false
    return false

func get_snapshot() -> Array[Dictionary]:
    var snapshot: Array[Dictionary] = []
    for building in _buildings:
        if not is_instance_valid(building):
            continue
        var building_type := String(building.get_meta("building_type", ""))
        var entry := {
            "type": building_type,
            "position": [building.global_position.x, building.global_position.y, building.global_position.z],
            "rotation_y": building.rotation.y
        }
        var storage := building.get_node_or_null("StorageContainer") as StorageContainer
        if storage != null:
            entry["storage"] = storage.get_snapshot()
        snapshot.append(entry)
    return snapshot

func validate_snapshot(snapshot: Variant) -> bool:
    if not snapshot is Array or snapshot.size() > MAX_BUILDINGS:
        return false
    var candidate_positions: Array[Vector3] = []
    var candidate_types: Array[String] = []
    for entry in snapshot:
        if not entry is Dictionary:
            return false
        var building_type := String(entry.get("type", ""))
        if not BuildingCatalog.contains(building_type):
            return false
        var position_data: Variant = entry.get("position")
        if not position_data is Array or position_data.size() != 3:
            return false
        for component in position_data:
            if not SaveContract.is_finite_number(component):
                return false
        var position := Vector3(float(position_data[0]), float(position_data[1]), float(position_data[2]))
        if not BuildingCatalog.is_valid_ground_position(position):
            return false
        if entry.has("rotation_y") and not SaveContract.is_finite_number(entry["rotation_y"]):
            return false
        if building_type == "storage_crate":
            if not InventoryService.validate_snapshot(entry.get("storage", {})):
                return false
        elif entry.has("storage"):
            return false
        for index in range(candidate_positions.size()):
            var minimum_distance := BuildingCatalog.footprint_radius(building_type) + BuildingCatalog.footprint_radius(candidate_types[index])
            if candidate_positions[index].distance_to(position) < minimum_distance:
                return false
        candidate_positions.append(position)
        candidate_types.append(building_type)
    return true

## Builds every candidate off-tree first; existing world state is replaced only after all candidates validate.
func restore_snapshot(snapshot: Array) -> bool:
    if not validate_snapshot(snapshot):
        return false
    var candidates: Array[StaticBody3D] = []
    for entry in snapshot:
        var building_type := String(entry["type"])
        var building := FACTORY.create_building(building_type)
        if building == null:
            for candidate in candidates:
                candidate.free()
            return false
        var position_data: Array = entry["position"]
        building.position = Vector3(float(position_data[0]), float(position_data[1]), float(position_data[2]))
        building.rotation.y = float(entry.get("rotation_y", 0.0))
        var storage := building.get_node_or_null("StorageContainer") as StorageContainer
        if storage != null and not storage.restore_snapshot(entry.get("storage", {})):
            building.free()
            for candidate in candidates:
                candidate.free()
            return false
        candidates.append(building)

    for existing in _buildings:
        if is_instance_valid(existing):
            existing.queue_free()
    _buildings.clear()
    for candidate in candidates:
        add_child(candidate)
        _buildings.append(candidate)
    hide_preview()
    navigation_geometry_changed.emit()
    return true

func update_preview(
    building_type: String,
    world_position: Vector3,
    rotation_y: float,
    is_valid: bool
) -> void:
    if not BuildingCatalog.contains(building_type):
        hide_preview()
        return
    if _preview == null:
        _preview = MeshInstance3D.new()
        _preview.name = "BuildingPlacementPreview"
        _preview.add_to_group("building_preview")
        _preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        add_child(_preview)
    if _preview_type != building_type:
        _preview.mesh = FACTORY.create_preview_mesh(building_type)
        _preview_type = building_type
    if _preview_valid != is_valid or _preview.material_override == null:
        var material := StandardMaterial3D.new()
        material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
        material.albedo_color = Color(0.12, 0.85, 0.28, 0.42) if is_valid else Color(0.95, 0.12, 0.10, 0.42)
        _preview.material_override = material
        _preview_valid = is_valid
    _preview.position = world_position + Vector3.UP * FACTORY.preview_center_y(building_type)
    _preview.rotation.y = rotation_y
    _preview.visible = true

func hide_preview() -> void:
    if _preview != null:
        _preview.visible = false

func get_buildings() -> Array[StaticBody3D]:
    return _buildings.duplicate()

func _exit_tree() -> void:
    if _preview != null and is_instance_valid(_preview):
        _preview.free()

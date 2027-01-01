class_name BuildingPlacementValidator
extends RefCounted
## Read-only placement checks. Ground is an allowed support surface; all other colliders block placement.

static func can_place(
    owner: Node3D,
    building_type: String,
    world_position: Vector3,
    rotation_y: float,
    excluded_rid: RID,
    ignore_existing_buildings: bool = false
) -> bool:
    if owner == null or owner.get_world_3d() == null:
        return false
    if not BuildingCatalog.contains(building_type) or not BuildingCatalog.is_valid_ground_position(world_position):
        return false
    if not SaveContract.is_finite_number(rotation_y):
        return false

    var shape := BuildingCatalog.make_placement_shape(building_type)
    if shape == null:
        return false
    var query := PhysicsShapeQueryParameters3D.new()
    query.shape = shape
    query.transform = Transform3D(
        Basis(Vector3.UP, rotation_y),
        world_position + Vector3.UP * BuildingCatalog.shape_center_y(building_type)
    )
    query.collision_mask = 1
    if excluded_rid.is_valid():
        query.exclude = [excluded_rid]

    var overlaps := owner.get_world_3d().direct_space_state.intersect_shape(query, 32)
    for overlap in overlaps:
        var collider: Object = overlap.get("collider")
        if collider is Node:
            var collider_node := collider as Node
            if collider_node.is_in_group("build_surfaces") or collider_node.is_in_group("player"):
                continue
            if ignore_existing_buildings and collider_node.is_in_group("buildings"):
                continue
        return false
    return true

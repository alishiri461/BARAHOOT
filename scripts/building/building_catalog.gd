class_name BuildingCatalog
extends RefCounted
## Stable building IDs and their resource/geometry contracts.

const DEFINITIONS := {
    "campfire": {
        "item": "campfire_kit",
        "footprint_radius": 0.70,
        "shape": "cylinder",
        "shape_center_y": 0.21,
        "shape_height": 0.42,
        "shape_radius": 0.62
    },
    "wooden_wall": {
        "item": "wood_wall_kit",
        "footprint_radius": 1.05,
        "shape": "box",
        "shape_center_y": 0.90,
        "shape_size": Vector3(2.0, 1.8, 0.24)
    },
    "storage_crate": {
        "item": "storage_kit",
        "footprint_radius": 0.80,
        "shape": "box",
        "shape_center_y": 0.50,
        "shape_size": Vector3(1.1, 1.0, 1.1)
    }
}

static func contains(building_type: String) -> bool:
    return DEFINITIONS.has(building_type)

static func item_id(building_type: String) -> String:
    if not contains(building_type):
        return ""
    return String(DEFINITIONS[building_type]["item"])

static func footprint_radius(building_type: String) -> float:
    if not contains(building_type):
        return 0.0
    return float(DEFINITIONS[building_type]["footprint_radius"])

static func make_placement_shape(building_type: String) -> Shape3D:
    if not contains(building_type):
        return null
    var definition: Dictionary = DEFINITIONS[building_type]
    if String(definition["shape"]) == "cylinder":
        var cylinder := CylinderShape3D.new()
        cylinder.radius = float(definition["shape_radius"])
        cylinder.height = float(definition["shape_height"])
        return cylinder
    var box := BoxShape3D.new()
    box.size = definition["shape_size"]
    return box

static func shape_center_y(building_type: String) -> float:
    if not contains(building_type):
        return 0.0
    return float(DEFINITIONS[building_type]["shape_center_y"])

static func is_valid_ground_position(position: Vector3) -> bool:
    return not is_nan(position.x) and not is_inf(position.x) \
        and not is_nan(position.y) and not is_inf(position.y) \
        and not is_nan(position.z) and not is_inf(position.z) \
        and absf(position.x) <= 35.0 \
        and absf(position.z) <= 35.0 \
        and position.y >= 0.45 \
        and position.y <= 0.65

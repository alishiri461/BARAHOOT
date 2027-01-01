class_name BuildingFactory
extends RefCounted
## Creates runtime building nodes. No placement policy or inventory mutation lives here.

static func create_building(building_type: String) -> StaticBody3D:
    if not BuildingCatalog.contains(building_type):
        return null
    var building := StaticBody3D.new()
    building.name = "%s_%d" % [building_type.capitalize(), Time.get_ticks_msec()]
    building.set_meta("building_type", building_type)
    building.add_to_group("buildings")
    building.add_to_group("navigation_geometry")
    building.collision_layer = 1
    building.collision_mask = 1

    var collision := CollisionShape3D.new()
    collision.shape = BuildingCatalog.make_placement_shape(building_type)
    collision.position.y = BuildingCatalog.shape_center_y(building_type)
    building.add_child(collision)

    match building_type:
        "campfire":
            _add_campfire_visuals(building)
        "wooden_wall":
            _add_wall_visuals(building)
        "storage_crate":
            _add_storage_visuals(building)
            var storage := StorageContainer.new()
            storage.name = "StorageContainer"
            building.add_child(storage)
            building.add_to_group("storage")
    return building

static func create_preview_mesh(building_type: String) -> Mesh:
    match building_type:
        "campfire":
            var mesh := CylinderMesh.new()
            mesh.top_radius = 0.62
            mesh.bottom_radius = 0.68
            mesh.height = 0.18
            return mesh
        "wooden_wall":
            var mesh := BoxMesh.new()
            mesh.size = Vector3(2.0, 1.8, 0.24)
            return mesh
        "storage_crate":
            var mesh := BoxMesh.new()
            mesh.size = Vector3(1.1, 1.0, 1.1)
            return mesh
    return null

static func preview_center_y(building_type: String) -> float:
    match building_type:
        "campfire":
            return 0.10
        "wooden_wall":
            return 0.90
        "storage_crate":
            return 0.50
    return 0.0

static func _add_campfire_visuals(building: StaticBody3D) -> void:
    var ring := MeshInstance3D.new()
    var ring_mesh := CylinderMesh.new()
    ring_mesh.top_radius = 0.62
    ring_mesh.bottom_radius = 0.68
    ring_mesh.height = 0.18
    ring.mesh = ring_mesh
    ring.position.y = 0.09
    ring.material_override = _material(Color(0.30, 0.31, 0.32))
    building.add_child(ring)

    for index in range(2):
        var log := MeshInstance3D.new()
        var log_mesh := CylinderMesh.new()
        log_mesh.top_radius = 0.09
        log_mesh.bottom_radius = 0.09
        log_mesh.height = 0.85
        log.mesh = log_mesh
        log.position = Vector3(0.0, 0.25, 0.0)
        log.rotation = Vector3(PI * 0.5, float(index) * PI * 0.5, 0.0)
        log.material_override = _material(Color(0.28, 0.15, 0.08))
        building.add_child(log)

    var flame := MeshInstance3D.new()
    var flame_mesh := SphereMesh.new()
    flame_mesh.radius = 0.18
    flame_mesh.height = 0.42
    flame.mesh = flame_mesh
    flame.position.y = 0.48
    var flame_material := _material(Color(1.0, 0.34, 0.06))
    flame_material.emission_enabled = true
    flame_material.emission = Color(1.0, 0.16, 0.02)
    flame_material.emission_energy_multiplier = 1.2
    flame.material_override = flame_material
    building.add_child(flame)

static func _add_wall_visuals(building: StaticBody3D) -> void:
    var wall := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(2.0, 1.8, 0.24)
    wall.mesh = mesh
    wall.position.y = 0.90
    wall.material_override = _material(Color(0.34, 0.20, 0.11))
    building.add_child(wall)

static func _add_storage_visuals(building: StaticBody3D) -> void:
    var crate := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = Vector3(1.1, 1.0, 1.1)
    crate.mesh = mesh
    crate.position.y = 0.50
    crate.material_override = _material(Color(0.38, 0.23, 0.12))
    building.add_child(crate)
    for offset in [-0.27, 0.0, 0.27]:
        var slat := MeshInstance3D.new()
        var slat_mesh := BoxMesh.new()
        slat_mesh.size = Vector3(1.12, 0.06, 0.06)
        slat.mesh = slat_mesh
        slat.position = Vector3(0.0, 0.50 + float(offset), -0.56)
        slat.material_override = _material(Color(0.22, 0.13, 0.07))
        building.add_child(slat)

static func _material(color: Color) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.roughness = 0.95
    return material

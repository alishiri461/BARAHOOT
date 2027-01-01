class_name WorldBuilder
extends Node3D

const RESOURCE_DEFINITIONS := [
	{"id": "wood", "kind": 0, "count": 7},
	{"id": "stone", "kind": 1, "count": 6},
	{"id": "fiber", "kind": 2, "count": 5},
	{"id": "dried_dates", "kind": 3, "count": 4},
	{"id": "water_flask", "kind": 4, "count": 4}
]
@export var world_seed := 74129
@export var resource_inner_radius := 10.0
@export var resource_outer_radius := 24.0

var registry: WorldRegistry
var _navigation_region: NavigationRegion3D
var _navigation_bake_in_progress := false
var _navigation_bake_pending := false
var _built := false

func _ready() -> void:
	registry = WorldRegistry.new()
	registry.name = "WorldRegistry"
	add_child(registry)

func build() -> void:
	if _built:
		push_warning("WorldBuilder.build() called more than once; ignoring duplicate build.")
		return
	if registry == null:
		push_error("WorldBuilder must be inside the scene tree before build().")
		return
	_built = true
	_create_navigation_region()
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed
	var index := 0
	for definition in RESOURCE_DEFINITIONS:
		for _i in range(int(definition["count"])):
			var angle := rng.randf_range(0.0, TAU)
			var radius := rng.randf_range(resource_inner_radius, resource_outer_radius)
			var world_position := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
			_create_resource(world_position, String(definition["id"]), int(definition["kind"]), "resource_%02d" % index)
			index += 1
	_create_enemy(Vector3(7.0, 1.0, -5.0))
	call_deferred("request_navigation_rebake")

func _create_navigation_region() -> void:
	_navigation_region = NavigationRegion3D.new()
	_navigation_region.name = "NavigationRegion"
	var navigation_mesh := NavigationMesh.new()
	navigation_mesh.agent_radius = 0.55
	navigation_mesh.agent_height = 1.8
	navigation_mesh.agent_max_climb = 0.4
	navigation_mesh.agent_max_slope = 45.0
	navigation_mesh.cell_size = 0.25
	navigation_mesh.cell_height = 0.2
	navigation_mesh.filter_walkable_low_height_spans = true
	navigation_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	navigation_mesh.geometry_source_geometry_mode = NavigationMesh.SOURCE_GEOMETRY_GROUPS_EXPLICIT
	navigation_mesh.geometry_source_group_name = &"navigation_geometry"
	navigation_mesh.geometry_collision_mask = 1
	# Fallback walkable polygon remains available until the first asynchronous bake completes.
	navigation_mesh.vertices = PackedVector3Array([
		Vector3(-37.0, 0.51, 37.0), Vector3(37.0, 0.51, 37.0),
		Vector3(37.0, 0.51, -37.0), Vector3(-37.0, 0.51, -37.0)
	])
	navigation_mesh.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	_navigation_region.navigation_mesh = navigation_mesh
	_navigation_region.bake_finished.connect(_on_navigation_bake_finished)
	add_child(_navigation_region)

## Runtime baking parses only simple static collision geometry from the navigation_geometry group.
## Parsing is coalesced so rapid placement/removal does not queue redundant bakes.
func request_navigation_rebake() -> void:
	if _navigation_region == null or not is_instance_valid(_navigation_region):
		return
	if _navigation_bake_in_progress:
		_navigation_bake_pending = true
		return
	_navigation_bake_in_progress = true
	_navigation_region.bake_navigation_mesh(true)

func _on_navigation_bake_finished() -> void:
	_navigation_bake_in_progress = false
	if _navigation_bake_pending:
		_navigation_bake_pending = false
		call_deferred("request_navigation_rebake")

func _create_resource(world_position: Vector3, item_id: String, kind: int, resource_key: String) -> void:
	var node := ResourceNode.new()
	node.resource_id = item_id
	node.resource_key = resource_key
	node.position = world_position
	node.add_to_group("interactables")
	node.add_to_group("save_resources")
	node.add_to_group("navigation_geometry")
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.65
	shape.height = 1.6
	collision.shape = shape
	collision.position.y = 0.8
	node.add_child(collision)
	var visual := MeshInstance3D.new()
	if kind == 0:
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.height = 2.1
		trunk_mesh.top_radius = 0.18
		trunk_mesh.bottom_radius = 0.28
		visual.mesh = trunk_mesh
	elif kind == 1:
		visual.mesh = SphereMesh.new()
	elif kind == 2:
		var bush_mesh := CylinderMesh.new()
		bush_mesh.height = 1.1
		bush_mesh.top_radius = 0.45
		bush_mesh.bottom_radius = 0.55
		visual.mesh = bush_mesh
	elif kind == 3:
		var fruit_mesh := SphereMesh.new()
		fruit_mesh.radius = 0.32
		fruit_mesh.height = 0.64
		visual.mesh = fruit_mesh
	else:
		var flask_mesh := CylinderMesh.new()
		flask_mesh.height = 0.85
		flask_mesh.top_radius = 0.22
		flask_mesh.bottom_radius = 0.28
		visual.mesh = flask_mesh
	visual.position.y = 0.8
	var material := StandardMaterial3D.new()
	var colors := [Color(0.32, 0.20, 0.11), Color(0.42, 0.43, 0.45), Color(0.25, 0.38, 0.18), Color(0.68, 0.34, 0.12), Color(0.12, 0.38, 0.68)]
	material.albedo_color = colors[kind]
	material.roughness = 0.95
	visual.material_override = material
	node.add_child(visual)
	add_child(node)
	if not registry.register_entity(StringName(resource_key), node):
		push_error("WorldBuilder generated duplicate resource key: " + resource_key)

func _create_enemy(world_position: Vector3) -> void:
	var enemy := EnemyController.new()
	enemy.entity_id = "enemy_01"
	enemy.position = world_position
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.8
	collision.shape = capsule
	collision.position.y = 0.9
	enemy.add_child(collision)
	var visual := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.42
	mesh.height = 1.8
	visual.mesh = mesh
	visual.position.y = 0.9
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.38, 0.12, 0.10)
	material.roughness = 0.95
	visual.material_override = material
	enemy.add_child(visual)
	var navigation_agent := NavigationAgent3D.new()
	navigation_agent.name = "NavigationAgent3D"
	navigation_agent.path_desired_distance = 0.45
	navigation_agent.target_desired_distance = 1.0
	enemy.add_child(navigation_agent)
	add_child(enemy)

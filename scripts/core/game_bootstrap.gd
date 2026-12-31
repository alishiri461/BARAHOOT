extends Node3D
const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const ENEMY_SCRIPT := preload("res://scripts/ai/enemy_controller.gd")
const RESOURCE_SCRIPT := preload("res://scripts/world/resource_node.gd")
var _player: CharacterBody3D
var _status_label: Label
var _inventory_label: Label

func _ready() -> void:
	_create_world_props()
	_player = PLAYER_SCENE.instantiate()
	_player.position = Vector3(0.0, 1.1, 0.0)
	add_child(_player)
	_player.inventory_changed.connect(_on_inventory_changed)
	_player.player_died.connect(_on_player_died)
	_create_enemy(Vector3(7.0, 1.0, -5.0))
	_create_hud()
	print("BARAHOOT survival slice initialized; runtime QA pending.")

func _process(_delta: float) -> void:
	if not is_instance_valid(_player) or _status_label == null:
		return
	var stats: SurvivalComponent = _player.survival
	_status_label.text = "HEALTH %d   HUNGER %d   THIRST %d" % [roundi(stats.health), roundi(stats.hunger), roundi(stats.thirst)]

func _create_world_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 74129
	for i in range(18):
		var angle := TAU * float(i) / 18.0
		var radius := rng.randf_range(10.0, 24.0)
		var pos := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		_create_resource(pos, ["wood", "stone", "fiber"][i % 3], i % 3)

func _create_resource(pos: Vector3, item_id: String, kind: int) -> void:
	var node := StaticBody3D.new()
	node.set_script(RESOURCE_SCRIPT)
	node.resource_id = item_id
	node.position = pos
	node.add_to_group("interactables")
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.65
	shape.height = 1.6
	collision.shape = shape
	collision.position.y = 0.8
	node.add_child(collision)
	var visual := MeshInstance3D.new()
	var mesh: Mesh
	if kind == 0:
		var trunk := CylinderMesh.new()
		trunk.height = 2.1
		trunk.top_radius = 0.18
		trunk.bottom_radius = 0.28
		mesh = trunk
	elif kind == 1:
		mesh = SphereMesh.new()
	else:
		var bush := CylinderMesh.new()
		bush.height = 1.1
		bush.top_radius = 0.45
		bush.bottom_radius = 0.55
		mesh = bush
	visual.mesh = mesh
	visual.position.y = 0.8
	var material := StandardMaterial3D.new()
	material.albedo_color = [Color(0.32, 0.20, 0.11), Color(0.42, 0.43, 0.45), Color(0.25, 0.38, 0.18)][kind]
	material.roughness = 0.95
	visual.material_override = material
	node.add_child(visual)
	add_child(node)

func _create_enemy(pos: Vector3) -> void:
	var enemy := CharacterBody3D.new()
	enemy.set_script(ENEMY_SCRIPT)
	enemy.position = pos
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
	visual.material_override = material
	enemy.add_child(visual)
	add_child(enemy)

func _create_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(480, 90)
	layer.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	_status_label = Label.new()
	column.add_child(_status_label)
	_inventory_label = Label.new()
	_inventory_label.text = "WASD Move | Shift Sprint | E Gather | LMB Attack | Esc Mouse"
	column.add_child(_inventory_label)
	var help := Label.new()
	help.text = "Crafting recipes: Stone Axe (3 wood + 2 stone), Campfire Kit (5 wood + 4 stone), Bandage (3 fiber)."
	column.add_child(help)

func _on_inventory_changed(snapshot: Dictionary) -> void:
	var entries: Array[String] = []
	for item_id in snapshot:
		entries.append("%s: %d" % [item_id, snapshot[item_id]])
	_inventory_label.text = "INVENTORY  " + (" | ".join(entries) if not entries.is_empty() else "Empty")

func _on_player_died() -> void:
	_status_label.text = "YOU DIED — restart the game to try again."

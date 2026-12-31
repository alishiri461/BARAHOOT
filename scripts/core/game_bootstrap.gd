extends Node3D

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const RECIPE_LABELS := {
	"stone_axe": "Stone Axe  |  3 Wood + 2 Stone",
	"campfire": "Campfire Kit  |  5 Wood + 4 Stone",
	"bandage": "Bandage  |  3 Fiber"
}

var _player: PlayerController
var _status_label: Label
var _inventory_label: Label
var _recipe_buttons: Dictionary = {}
var _use_bandage_button: Button

func _ready() -> void:
	_create_world_props()
	# Reuse a scene-authored player if present; otherwise instantiate one.
	_player = get_node_or_null("Player") as PlayerController
	if _player == null:
		_player = PLAYER_SCENE.instantiate() as PlayerController
		_player.position = Vector3(0.0, 1.1, 0.0)
		add_child(_player)
	_player.inventory_changed.connect(_on_inventory_changed)
	_player.player_died.connect(_on_player_died)
	_create_enemy(Vector3(7.0, 1.0, -5.0))
	_create_hud()
	_on_inventory_changed(_player.inventory.get_snapshot())
	_try_load_game()
	print("BARAHOOT survival slice initialized; runtime QA pending.")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("save_game"):
		_save_game()
	elif event.is_action_pressed("load_game"):
		_load_game()

func _process(_delta: float) -> void:
	if not is_instance_valid(_player) or _status_label == null:
		return
	var stats: SurvivalComponent = _player.survival
	_status_label.text = "HEALTH %d   HUNGER %d   THIRST %d" % [roundi(stats.health), roundi(stats.hunger), roundi(stats.thirst)]
	if _use_bandage_button != null:
		_use_bandage_button.disabled = not _player.inventory.has_item("bandage") or stats.health >= stats.max_health

func _create_world_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 74129
	for i in range(18):
		var angle := TAU * float(i) / 18.0
		var radius := rng.randf_range(10.0, 24.0)
		var pos := Vector3(cos(angle) * radius, 0.0, sin(angle) * radius)
		_create_resource(pos, ["wood", "stone", "fiber"][i % 3], i % 3, "resource_%02d" % i)

func _create_resource(pos: Vector3, item_id: String, kind: int, resource_key: String) -> void:
	var node := ResourceNode.new()
	node.resource_id = item_id
	node.resource_key = resource_key
	node.position = pos
	node.add_to_group("interactables")
	node.add_to_group("save_resources")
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
	var enemy := EnemyController.new()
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
	layer.name = "HUD"
	add_child(layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(18.0, 18.0)
	panel.custom_minimum_size = Vector2(560.0, 205.0)
	layer.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	panel.add_child(column)

	_status_label = Label.new()
	_status_label.text = "HEALTH 100   HUNGER 100   THIRST 100"
	column.add_child(_status_label)

	_inventory_label = Label.new()
	_inventory_label.text = "INVENTORY  Empty"
	_inventory_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_inventory_label)

	var recipe_title := Label.new()
	recipe_title.text = "CRAFTING"
	column.add_child(recipe_title)

	var recipe_row := HBoxContainer.new()
	recipe_row.add_theme_constant_override("separation", 6)
	column.add_child(recipe_row)
	for recipe_id in ["stone_axe", "campfire", "bandage"]:
		var craft_button := Button.new()
		craft_button.text = String(RECIPE_LABELS[recipe_id])
		craft_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		craft_button.custom_minimum_size.y = 42.0
		craft_button.focus_mode = Control.FOCUS_NONE
		craft_button.pressed.connect(_on_craft_pressed.bind(recipe_id))
		recipe_row.add_child(craft_button)
		_recipe_buttons[recipe_id] = craft_button

	var action_row := HBoxContainer.new()
	column.add_child(action_row)
	_use_bandage_button = Button.new()
	_use_bandage_button.text = "Use Bandage (+35 HP)"
	_use_bandage_button.disabled = true
	_use_bandage_button.pressed.connect(_on_use_bandage_pressed)
	action_row.add_child(_use_bandage_button)

	var help := Label.new()
	help.text = "WASD Move | Shift Sprint | Space Jump | E Gather | LMB Attack | 1/2/3 Craft | 4 Use Bandage | F5 Save | F9 Load | Esc Mouse"
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(help)

func _on_inventory_changed(snapshot: Dictionary) -> void:
	var entries: Array[String] = []
	for item_id in snapshot:
		entries.append("%s: %d" % [item_id, snapshot[item_id]])
	_inventory_label.text = "INVENTORY  " + (" | ".join(entries) if not entries.is_empty() else "Empty")
	_refresh_crafting_buttons()

func _refresh_crafting_buttons() -> void:
	if not is_instance_valid(_player):
		return
	for recipe_id in _recipe_buttons:
		var button: Button = _recipe_buttons[recipe_id]
		button.disabled = not _player.crafting.can_craft(String(recipe_id))

func _on_craft_pressed(recipe_id: String) -> void:
	if not is_instance_valid(_player):
		return
	if _player.crafting.craft(recipe_id):
		_on_inventory_changed(_player.inventory.get_snapshot())
	else:
		_status_label.text = "CRAFT FAILED — check ingredients and inventory capacity."

func _on_use_bandage_pressed() -> void:
	if is_instance_valid(_player) and not _player.use_bandage():
		_status_label.text = "BANDAGE NOT USED — check health and inventory."

func _on_player_died() -> void:
	_status_label.text = "YOU DIED — restart the game to try again."

func _save_game() -> void:
	var resources: Dictionary = {}
	for node in get_tree().get_nodes_in_group("save_resources"):
		if is_instance_valid(node) and node is ResourceNode:
			resources[node.resource_key] = node.remaining_yields
	var payload := {"player": _player.get_save_snapshot(), "resources": resources}
	if SaveManager.save_game(payload):
		_status_label.text = "GAME SAVED"
	else:
		_status_label.text = "SAVE FAILED — check logs"

func _try_load_game() -> void:
	if SaveManager.has_save():
		_load_game()

func _load_game() -> void:
	var result: Dictionary = SaveManager.load_game()
	if not result.get("ok", false):
		_status_label.text = "NO VALID SAVE FOUND"
		return
	var payload: Dictionary = result["payload"]
	if not _player.restore_save_snapshot(payload["player"]):
		_status_label.text = "SAVE REJECTED — invalid player state"
		return
	var saved_resources: Dictionary = payload.get("resources", {})
	for node in get_tree().get_nodes_in_group("save_resources"):
		if is_instance_valid(node) and node is ResourceNode and saved_resources.has(node.resource_key):
			node.remaining_yields = clampi(int(saved_resources[node.resource_key]), 0, 20)
			if node.remaining_yields == 0:
				node.queue_free()
	_on_inventory_changed(_player.inventory.get_snapshot())
	_status_label.text = "SAVE RECOVERED" if result.get("recovered", false) else "GAME LOADED"

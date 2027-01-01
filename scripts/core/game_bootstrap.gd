extends Node3D

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const WORLD_BUILDER_SCRIPT := preload("res://scripts/world/world_builder.gd")
const BUILDING_SERVICE_SCRIPT := preload("res://scripts/building/building_service.gd")
const HUD_SCRIPT := preload("res://scripts/ui/game_hud.gd")
const QUEST_SERVICE_SCRIPT := preload("res://scripts/progression/quest_service.gd")
const WORLD_CLOCK_SCRIPT := preload("res://scripts/world/world_clock.gd")

var _player: PlayerController
var _world: WorldBuilder
var _buildings: BuildingService
var _hud: GameHUD
var _quests: QuestService
var _world_clock: WorldClock

func _ready() -> void:
	var ground := get_node_or_null("Ground") as StaticBody3D
	if ground != null:
		ground.add_to_group("build_surfaces")
		ground.add_to_group("navigation_geometry")
	_world_clock = WORLD_CLOCK_SCRIPT.new()
	_world_clock.name = "WorldClock"
	add_child(_world_clock)
	_quests = QUEST_SERVICE_SCRIPT.new()
	_world = WORLD_BUILDER_SCRIPT.new()
	_world.name = "World"
	add_child(_world)
	_world.build()
	_buildings = BUILDING_SERVICE_SCRIPT.new()
	_buildings.name = "BuildingService"
	add_child(_buildings)
	_buildings.building_placed.connect(_on_building_placed)
	_buildings.navigation_geometry_changed.connect(_on_navigation_geometry_changed)
	_player = get_node_or_null("Player") as PlayerController
	if _player == null:
		_player = PLAYER_SCENE.instantiate() as PlayerController
		_player.position = Vector3(0.0, 1.1, 0.0)
		add_child(_player)
	_player.building_service = _buildings
	_player.set_progression(_quests)
	_player.resource_gathered.connect(_quests.record_gather)
	_player.crafted.connect(_on_crafted)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy is EnemyController:
			enemy.defeated.connect(_quests.record_enemy_defeated)
			enemy.loot_dropped.connect(_on_enemy_loot_dropped)
	_hud = HUD_SCRIPT.new()
	_hud.name = "HUD"
	_hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_hud)
	_hud.bind_player(_player)
	_hud.save_requested.connect(_save_game)
	_hud.load_requested.connect(_load_game)
	_hud.restart_requested.connect(_start_new_run)
	_hud.pause_requested.connect(_toggle_pause)
	_world_clock.time_changed.connect(_hud.update_world_time)
	_quests.progression_changed.connect(_on_progression_changed)
	_hud.update_world_time(_world_clock.elapsed_seconds, 1, 8, 0)
	_update_objective_hud()
	await get_tree().physics_frame
	_try_load_game()
	print("BARAHOOT session initialized. Runtime qualification remains pending.")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("save_game"):
		_save_game()
	elif event.is_action_pressed("load_game"):
		_load_game()
	elif event.is_action_pressed("ui_cancel") and not _player.is_dead():
		_toggle_pause()

func _on_progression_changed(_snapshot: Dictionary) -> void:
	_update_objective_hud()

func _update_objective_hud() -> void:
	var objective: Dictionary = _quests.get_current_objective()
	_hud.update_objective(
		int(_quests.get_snapshot()["current_index"]),
		String(objective["title"]),
		bool(objective["completed"]),
		int(objective["progress"]),
		int(objective["target"])
	)

func _on_crafted(recipe_id: StringName, _output_item_id: StringName, _amount: int) -> void:
	_quests.record_craft(String(recipe_id))

func _on_building_placed(building_type: StringName) -> void:
	_quests.record_building_placed(String(building_type))

func _on_navigation_geometry_changed() -> void:
	if is_instance_valid(_world):
		_world.call_deferred("request_navigation_rebake")

func _on_enemy_loot_dropped(item_id: String, amount: int) -> void:
	if not is_instance_valid(_player):
		return
	if _player.inventory.add_item(item_id, amount):
		_hud.show_message("LOOT COLLECTED: %s × %d" % [item_id.to_upper(), amount])
	else:
		_hud.show_message("LOOT LOST — inventory is full.")

func _toggle_pause() -> void:
	if _player != null and _player.is_dead():
		return
	var should_pause := not get_tree().paused
	get_tree().paused = should_pause
	_hud.set_paused(should_pause)
	if not OS.has_feature("mobile"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if should_pause else Input.MOUSE_MODE_CAPTURED

func _get_enemy_snapshots() -> Array[Dictionary]:
	var snapshots: Array[Dictionary] = []
	for node in get_tree().get_nodes_in_group("enemies"):
		if node is EnemyController:
			snapshots.append(node.get_save_snapshot())
	return snapshots

func _get_enemy_registry() -> Dictionary:
	var enemies: Dictionary = {}
	for node in get_tree().get_nodes_in_group("enemies"):
		if node is EnemyController:
			if node.entity_id.is_empty() or enemies.has(node.entity_id):
				return {}
			enemies[node.entity_id] = node
	return enemies

func _validate_enemy_snapshots(snapshots: Variant) -> bool:
	if not snapshots is Array:
		return false
	var enemies := _get_enemy_registry()
	if enemies.size() != get_tree().get_nodes_in_group("enemies").size() or snapshots.size() != enemies.size():
		return false
	var seen: Dictionary = {}
	for snapshot in snapshots:
		if not snapshot is Dictionary:
			return false
		var enemy_id := String(snapshot.get("id", ""))
		if seen.has(enemy_id) or not enemies.has(enemy_id):
			return false
		if not enemies[enemy_id].can_restore_save_snapshot(snapshot):
			return false
		seen[enemy_id] = true
	return seen.size() == enemies.size()

func _restore_enemy_snapshots(snapshots: Array) -> bool:
	if not _validate_enemy_snapshots(snapshots):
		return false
	var enemies := _get_enemy_registry()
	for snapshot in snapshots:
		var enemy_id := String(snapshot["id"])
		if not enemies[enemy_id].restore_save_snapshot(snapshot):
			push_error("Enemy restore failed after successful preflight: " + enemy_id)
			return false
	return true

func _preflight_session_restore(payload: Dictionary) -> bool:
	if not SaveContract.validate_payload(payload):
		return false
	if payload.has("resources") and not _validate_resource_snapshot(payload["resources"]):
		return false
	if payload.has("buildings") and not _buildings.validate_snapshot(payload["buildings"]):
		return false
	if payload.has("world_time") and not _world_clock.validate_snapshot(payload["world_time"]):
		return false
	if payload.has("progression") and not QuestService.validate_snapshot(payload["progression"]):
		return false
	if payload.has("enemies") and not _validate_enemy_snapshots(payload["enemies"]):
		return false
	return true

func _save_game() -> void:
	var resources: Dictionary = {}
	for node in get_tree().get_nodes_in_group("save_resources"):
		if is_instance_valid(node) and node is ResourceNode:
			resources[node.resource_key] = node.remaining_yields
	var payload := {
		"player": _player.get_save_snapshot(),
		"resources": resources,
		"buildings": _buildings.get_snapshot(),
		"world_time": _world_clock.get_snapshot(),
		"progression": _quests.get_snapshot(),
		"enemies": _get_enemy_snapshots()
	}
	if SaveManager.save_game(payload):
		_hud.show_message("GAME SAVED")
	else:
		_hud.show_message("SAVE FAILED — inspect the runtime log.")

func _try_load_game() -> void:
	if SaveManager.has_save():
		_load_game()

func _validate_resource_snapshot(saved_resources: Variant) -> bool:
	var expected_keys: Array[String] = []
	for node in get_tree().get_nodes_in_group("save_resources"):
		if not is_instance_valid(node) or not node is ResourceNode:
			continue
		if node.resource_key.is_empty() or expected_keys.has(node.resource_key):
			return false
		expected_keys.append(node.resource_key)
	return SaveContract.validate_resource_snapshot(saved_resources, expected_keys)

func _load_game() -> void:
	var result := SaveManager.load_game()
	if not result.get("ok", false):
		_hud.show_message("NO VALID SAVE FOUND")
		return
	var payload: Dictionary = result["payload"]
	# Complete read-only preflight before mutating any live session state.
	if not _preflight_session_restore(payload):
		_hud.show_message("SAVE REJECTED — session snapshot is incompatible.")
		return
	if not _player.restore_save_snapshot(payload["player"]):
		_hud.show_message("SAVE REJECTED — invalid player state.")
		return
	var saved_resources: Dictionary = payload.get("resources", {})
	for node in get_tree().get_nodes_in_group("save_resources"):
		if is_instance_valid(node) and node is ResourceNode and saved_resources.has(node.resource_key):
			if not node.restore_remaining_yields(int(saved_resources[node.resource_key])):
				_hud.show_message("SAVE REJECTED — invalid resource state.")
				return
	if not _buildings.restore_snapshot(payload.get("buildings", [])):
		_hud.show_message("SAVE REJECTED — invalid building state.")
		return
	if payload.has("world_time") and not _world_clock.restore_snapshot(payload["world_time"]):
		_hud.show_message("SAVE REJECTED — invalid world clock.")
		return
	if payload.has("progression") and not _quests.restore_snapshot(payload["progression"]):
		_hud.show_message("SAVE REJECTED — invalid progression state.")
		return
	if payload.has("enemies") and not _restore_enemy_snapshots(payload["enemies"]):
		_hud.show_message("SAVE REJECTED — invalid enemy state.")
		return
	_hud.refresh_from_player()
	_update_objective_hud()
	_hud.show_message("SAVE RECOVERED" if result.get("recovered", false) else "GAME LOADED")

func _start_new_run() -> void:
	get_tree().paused = false
	if not SaveManager.clear_save():
		_hud.show_message("RESTART FAILED — save files could not be cleared.")
		return
	get_tree().reload_current_scene()

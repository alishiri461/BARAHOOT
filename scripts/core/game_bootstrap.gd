extends Node3D

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const WORLD_BUILDER_SCRIPT := preload("res://scripts/world/world_builder.gd")
const BUILDING_SERVICE_SCRIPT := preload("res://scripts/building/building_service.gd")
const HUD_SCRIPT := preload("res://scripts/ui/game_hud.gd")

var _player: PlayerController
var _world: WorldBuilder
var _buildings: BuildingService
var _hud: GameHUD

func _ready() -> void:
	var ground := get_node_or_null("Ground") as StaticBody3D
	if ground != null:
		ground.add_to_group("build_surfaces")

	_world = WORLD_BUILDER_SCRIPT.new()
	_world.name = "World"
	add_child(_world)
	_world.build()

	_buildings = BUILDING_SERVICE_SCRIPT.new()
	_buildings.name = "BuildingService"
	add_child(_buildings)

	_player = get_node_or_null("Player") as PlayerController
	if _player == null:
		_player = PLAYER_SCENE.instantiate() as PlayerController
		_player.position = Vector3(0.0, 1.1, 0.0)
		add_child(_player)
	_player.building_service = _buildings

	_hud = HUD_SCRIPT.new()
	_hud.name = "HUD"
	add_child(_hud)
	_hud.bind_player(_player)
	_hud.save_requested.connect(_save_game)
	_hud.load_requested.connect(_load_game)
	_hud.restart_requested.connect(_start_new_run)
	_try_load_game()
	print("BARAHOOT session initialized. Runtime qualification remains pending.")

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("save_game"):
		_save_game()
	elif event.is_action_pressed("load_game"):
		_load_game()

func _save_game() -> void:
	var resources: Dictionary = {}
	for node in get_tree().get_nodes_in_group("save_resources"):
		if is_instance_valid(node) and node is ResourceNode:
			resources[node.resource_key] = node.remaining_yields
	var payload := {
		"player": _player.get_save_snapshot(),
		"resources": resources,
		"buildings": _buildings.get_snapshot()
	}
	if SaveManager.save_game(payload):
		_hud.show_message("GAME SAVED")
	else:
		_hud.show_message("SAVE FAILED — inspect the runtime log.")

func _try_load_game() -> void:
	if SaveManager.has_save():
		_load_game()

func _load_game() -> void:
	var result := SaveManager.load_game()
	if not result.get("ok", false):
		_hud.show_message("NO VALID SAVE FOUND")
		return
	var payload: Dictionary = result["payload"]
	if not _player.restore_save_snapshot(payload["player"]):
		_hud.show_message("SAVE REJECTED — invalid player state.")
		return
	var saved_resources: Dictionary = payload.get("resources", {})
	for node in get_tree().get_nodes_in_group("save_resources"):
		if is_instance_valid(node) and node is ResourceNode and saved_resources.has(node.resource_key):
			if not node.restore_remaining_yields(clampi(int(saved_resources[node.resource_key]), 0, 20)):
				_hud.show_message("SAVE REJECTED — invalid resource state.")
				return
	var saved_buildings: Array = payload.get("buildings", [])
	if not _buildings.restore_snapshot(saved_buildings):
		_hud.show_message("SAVE REJECTED — invalid building state.")
		return
	_hud.refresh_from_player()
	_hud.show_message("SAVE RECOVERED" if result.get("recovered", false) else "GAME LOADED")

func _start_new_run() -> void:
	if not SaveManager.clear_save():
		_hud.show_message("RESTART FAILED — save files could not be cleared.")
		return
	get_tree().reload_current_scene()

class_name GameHUD
extends CanvasLayer

signal save_requested
signal load_requested
signal restart_requested
signal pause_requested

var _player: PlayerController
var _status_label: Label
var _inventory_label: Label
var _message_label: Label
var _objective_label: Label
var _clock_label: Label
var _recipe_buttons: Dictionary = {}
var _use_bandage_button: Button
var _eat_dates_button: Button
var _drink_water_button: Button
var _place_campfire_button: Button
var _dismantle_button: Button
var _equip_axe_button: Button
var _touch_controls: TouchControls
var _death_overlay: Control
var _pause_overlay: Control
var _pause_button: Button

func bind_player(player: PlayerController) -> void:
	_player = player
	_player.touch_controls = _touch_controls
	_player.inventory_changed.connect(_on_inventory_changed)
	_player.survival.stat_changed.connect(_on_survival_changed)
	_player.crafted.connect(_on_crafted)
	_player.player_died.connect(_on_player_died)
	_on_inventory_changed(_player.inventory.get_snapshot())
	_refresh_status()
	if _player.is_dead():
		_on_player_died()

func show_message(message: String) -> void:
	if _message_label != null:
		_message_label.text = message

func update_objective(_index: int, title: String, completed: bool, progress: int = 0, target: int = 0) -> void:
	if _objective_label != null:
		var progress_text := " (%d/%d)" % [mini(progress, target), target] if target > 1 and not completed else ""
		_objective_label.text = "OBJECTIVE  " + ("COMPLETE — " if completed else "") + title + progress_text

func update_world_time(_elapsed: float, day_number: int, hour: int, minute: int) -> void:
	if _clock_label != null:
		_clock_label.text = "DAY %d  %02d:%02d" % [day_number, hour, minute]

func set_paused(paused: bool) -> void:
	if _pause_overlay != null:
		_pause_overlay.visible = paused
	if _touch_controls != null:
		_touch_controls.visible = OS.has_feature("mobile") and not paused
	if _pause_button != null:
		_pause_button.text = "RESUME" if paused else "PAUSE"

func refresh_from_player() -> void:
	if is_instance_valid(_player):
		_on_inventory_changed(_player.inventory.get_snapshot())
		_refresh_status()
		if _player.is_dead():
			_on_player_died()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and get_tree().paused:
		pause_requested.emit()
		get_viewport().set_input_as_handled()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_layout()
	_build_touch_controls()
	_build_death_overlay()
	_build_pause_overlay()

func _build_layout() -> void:
	var root := MarginContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("margin_left", 18)
	root.add_theme_constant_override("margin_top", 18)
	root.add_theme_constant_override("margin_right", 18)
	root.add_theme_constant_override("margin_bottom", 18)
	add_child(root)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(500.0, 0.0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	root.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 7)
	panel.add_child(column)
	var top_row := HBoxContainer.new()
	column.add_child(top_row)
	_clock_label = Label.new()
	_clock_label.text = "DAY 1  08:00"
	top_row.add_child(_clock_label)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)
	_pause_button = Button.new()
	_pause_button.text = "PAUSE"
	_pause_button.pressed.connect(func() -> void: pause_requested.emit())
	top_row.add_child(_pause_button)
	_status_label = Label.new()
	_status_label.text = "HEALTH 100   HUNGER 100   THIRST 100"
	column.add_child(_status_label)
	_objective_label = Label.new()
	_objective_label.text = "OBJECTIVE  Gather 5 wood"
	_objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_objective_label)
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
	var labels := {"stone_axe": "Stone Axe\n3 Wood + 2 Stone", "campfire": "Campfire Kit\n5 Wood + 4 Stone", "bandage": "Bandage\n3 Fiber"}
	for recipe_id in ["stone_axe", "campfire", "bandage"]:
		var button := Button.new()
		button.text = String(labels[recipe_id])
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 52.0
		button.pressed.connect(_on_craft_pressed.bind(recipe_id))
		recipe_row.add_child(button)
		_recipe_buttons[recipe_id] = button
	_equip_axe_button = Button.new()
	_equip_axe_button.text = "Equip Stone Axe"
	_equip_axe_button.disabled = true
	_equip_axe_button.pressed.connect(_on_equip_axe_pressed)
	column.add_child(_equip_axe_button)
	_use_bandage_button = Button.new()
	_use_bandage_button.text = "Use Bandage (+35 HP)"
	_use_bandage_button.disabled = true
	_use_bandage_button.pressed.connect(_on_use_bandage_pressed)
	column.add_child(_use_bandage_button)
	var consumable_row := HBoxContainer.new()
	consumable_row.add_theme_constant_override("separation", 6)
	column.add_child(consumable_row)
	_eat_dates_button = Button.new()
	_eat_dates_button.text = "Eat Dates (+35 Hunger)"
	_eat_dates_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_eat_dates_button.pressed.connect(_on_eat_dates_pressed)
	consumable_row.add_child(_eat_dates_button)
	_drink_water_button = Button.new()
	_drink_water_button.text = "Drink Water (+45 Thirst)"
	_drink_water_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drink_water_button.pressed.connect(_on_drink_water_pressed)
	consumable_row.add_child(_drink_water_button)
	_place_campfire_button = Button.new()
	_place_campfire_button.text = "Place Campfire (1 Kit)"
	_place_campfire_button.disabled = true
	_place_campfire_button.pressed.connect(_on_place_campfire_pressed)
	column.add_child(_place_campfire_button)
	_dismantle_button = Button.new()
	_dismantle_button.text = "Dismantle Target Campfire"
	_dismantle_button.disabled = true
	_dismantle_button.pressed.connect(_on_dismantle_pressed)
	column.add_child(_dismantle_button)
	_message_label = Label.new()
	_message_label.text = "Gather resources and survive."
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_message_label)
	var save_row := HBoxContainer.new()
	column.add_child(save_row)
	var save_button := Button.new()
	save_button.text = "Save"
	save_button.pressed.connect(func() -> void: save_requested.emit())
	save_row.add_child(save_button)
	var load_button := Button.new()
	load_button.text = "Load"
	load_button.pressed.connect(func() -> void: load_requested.emit())
	save_row.add_child(load_button)
	var help := Label.new()
	help.text = "WASD Move | Shift Sprint | Space Jump | E Gather | LMB Attack | 1/2/3 Craft | 4 Bandage | F5 Save | F9 Load | ESC Pause | Android: virtual controls"
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(help)

func _build_touch_controls() -> void:
	_touch_controls = TouchControls.new()
	_touch_controls.name = "TouchControls"
	_touch_controls.visible = OS.has_feature("mobile")
	add_child(_touch_controls)

func _build_death_overlay() -> void:
	var center := CenterContainer.new()
	center.name = "DeathOverlay"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.visible = false
	add_child(center)
	_death_overlay = center
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(300.0, 150.0)
	center.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var title := Label.new()
	title.text = "YOU DIED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	column.add_child(title)
	var detail := Label.new()
	detail.text = "Your survival session has ended."
	detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(detail)
	var restart_button := Button.new()
	restart_button.text = "START NEW RUN"
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	column.add_child(restart_button)

func _build_pause_overlay() -> void:
	var center := CenterContainer.new()
	center.name = "PauseOverlay"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.visible = false
	add_child(center)
	_pause_overlay = center
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(280.0, 180.0)
	center.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var title := Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	column.add_child(title)
	var resume_button := Button.new()
	resume_button.text = "RESUME"
	resume_button.pressed.connect(func() -> void: pause_requested.emit())
	column.add_child(resume_button)
	var save_button := Button.new()
	save_button.text = "SAVE GAME"
	save_button.pressed.connect(func() -> void: save_requested.emit())
	column.add_child(save_button)
	var restart_button := Button.new()
	restart_button.text = "START NEW RUN"
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	column.add_child(restart_button)

func _on_inventory_changed(snapshot: Dictionary) -> void:
	var entries: Array[String] = []
	for item_id in snapshot:
		entries.append("%s: %d" % [String(item_id).to_upper(), int(snapshot[item_id])])
	_inventory_label.text = "INVENTORY  " + (" | ".join(entries) if not entries.is_empty() else "Empty")
	_refresh_actions()

func _on_survival_changed(_stat_id: StringName, _value: float) -> void:
	_refresh_status()
	_refresh_actions()

func _on_crafted(_recipe_id: StringName, output_item_id: StringName, amount: int) -> void:
	show_message("CRAFTED %s × %d" % [String(output_item_id).to_upper(), amount])

func _on_player_died() -> void:
	show_message("YOU DIED — start a new run to continue.")
	if _death_overlay != null:
		_death_overlay.visible = true
	if _pause_overlay != null:
		_pause_overlay.visible = false
	if _touch_controls != null:
		_touch_controls.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _refresh_status() -> void:
	if not is_instance_valid(_player) or _status_label == null:
		return
	var stats := _player.survival
	_status_label.text = "HEALTH %d   HUNGER %d   THIRST %d" % [roundi(stats.health), roundi(stats.hunger), roundi(stats.thirst)]

func _refresh_actions() -> void:
	if not is_instance_valid(_player) or _use_bandage_button == null:
		return
	for recipe_id in _recipe_buttons:
		var button: Button = _recipe_buttons[recipe_id]
		button.disabled = _player.is_dead() or not _player.crafting.can_craft(String(recipe_id))
		button.tooltip_text = "Recipe locked: complete the required survival objectives." if not _player.crafting.is_recipe_unlocked(String(recipe_id)) else ""
	_equip_axe_button.disabled = _player.is_dead() or not _player.inventory.has_item("stone_axe")
	_equip_axe_button.text = "Unequip Stone Axe" if _player.is_tool_equipped() else "Equip Stone Axe"
	_use_bandage_button.disabled = _player.is_dead() or not _player.inventory.has_item("bandage") or _player.survival.health >= _player.survival.max_health
	_eat_dates_button.disabled = _player.is_dead() or not _player.inventory.has_item("dried_dates") or (_player.survival.hunger >= 100.0 and _player.survival.thirst >= 100.0)
	_drink_water_button.disabled = _player.is_dead() or not _player.inventory.has_item("water_flask") or _player.survival.thirst >= 100.0
	_place_campfire_button.disabled = _player.is_dead() or not _player.inventory.has_item("campfire_kit")
	_dismantle_button.disabled = _player.is_dead() or _player.building_service == null

func _on_craft_pressed(recipe_id: String) -> void:
	if not is_instance_valid(_player) or _player.is_dead() or not _player.crafting.craft(recipe_id):
		show_message("CRAFT FAILED — insufficient ingredients or inventory capacity.")

func _on_equip_axe_pressed() -> void:
	if is_instance_valid(_player) and not _player.equip_stone_axe():
		show_message("STONE AXE NOT EQUIPPED — craft or carry one first.")
	_refresh_actions()

func _on_use_bandage_pressed() -> void:
	if is_instance_valid(_player) and not _player.use_bandage():
		show_message("BANDAGE NOT USED — check health and inventory.")

func _on_eat_dates_pressed() -> void:
	if is_instance_valid(_player) and not _player.eat_dates():
		show_message("DATES NOT USED — check hunger and inventory.")

func _on_drink_water_pressed() -> void:
	if is_instance_valid(_player) and not _player.drink_water():
		show_message("WATER NOT USED — check thirst and inventory.")

func _on_place_campfire_pressed() -> void:
	if not is_instance_valid(_player) or not _player.place_campfire():
		show_message("CAMPFIRE NOT PLACED — aim at clear ground and carry a kit.")

func _on_dismantle_pressed() -> void:
	if not is_instance_valid(_player) or not _player.dismantle_aimed_campfire():
		show_message("NO CAMPFIRE IN RANGE TO DISMANTLE.")

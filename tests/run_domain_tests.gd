extends SceneTree
## Lightweight dependency-free domain regression suite.
const SAVE_MANAGER_SCRIPT := preload("res://scripts/save/save_manager.gd")
const WEAPON_CONTROLLER_SCRIPT := preload("res://scripts/combat/weapon_controller.gd")

class WriteFailingStore extends SaveFileStore:
    func write_text(_path: String, _content: String) -> bool:
        return false

class RenameFailingStore extends SaveFileStore:
    func rename_file(_source: String, _destination: String) -> int:
        return ERR_CANT_CREATE

class CopyFailingStore extends SaveFileStore:
    func copy_file(_source: String, _destination: String) -> int:
        return ERR_CANT_CREATE

class TestDamageTarget extends StaticBody3D:
    var health := 100.0
    func receive_damage(amount: float) -> void:
        health = maxf(0.0, health - amount)

class RemoveFailingStore extends SaveFileStore:
    func remove_file(path: String) -> bool:
        if path.ends_with("slot_01.json"):
            return false
        return super.remove_file(path)

var _passed := 0
var _failed := 0

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    _test_inventory_validation()
    _test_inventory_transaction_rollback()
    _test_inventory_transfer()
    _test_storage_container()
    await _test_building_runtime()
    _test_crafting()
    _test_survival_consumables()
    await _test_player_interactor_consumables()
    await _test_weapon_controller()
    _test_save_contract()
    _test_save_manager_filesystem()
    _test_save_manager_failure_recovery()
    _test_resource_snapshot_contract()
    _test_quest_progression()
    await _test_enemy_line_of_sight()
    _test_enemy_loot_table()
    _test_enemy_snapshot_restore()
    _test_world_clock()
    print("BARAHOOT DOMAIN TESTS: %d passed, %d failed" % [_passed, _failed])
    quit(1 if _failed > 0 else 0)

func _expect(condition: bool, label: String) -> void:
    if condition:
        _passed += 1
        print("PASS: " + label)
    else:
        _failed += 1
        push_error("FAIL: " + label)

func _test_inventory_validation() -> void:
    var inventory := InventoryService.new()
    _expect(inventory.add_item("wood", 99), "inventory accepts maximum valid stack")
    _expect(not inventory.add_item("wood", 1), "inventory rejects stack overflow")
    _expect(not inventory.add_item("unknown_item", 1), "inventory rejects unknown item IDs")
    _expect(not inventory.restore({"wood": 1.5}), "restore rejects fractional stack counts")
    _expect(not inventory.restore({"unknown_item": 1}), "restore rejects unknown item IDs")
    _expect(InventoryService.validate_snapshot({"wood": 10}), "inventory snapshot validator accepts a valid snapshot")
    _expect(not InventoryService.validate_snapshot({"wood": 1000}), "inventory snapshot validator rejects invalid stack bounds")
    _expect(InventoryService.validate_snapshot({"wood": 10.0}), "inventory validator accepts JSON-decoded integral floats")
    _expect(not InventoryService.validate_snapshot({"wood": 10.5}), "inventory validator rejects fractional JSON values")
    _expect(inventory.add_item("dried_dates", 2), "inventory accepts dried dates consumables")
    _expect(inventory.add_item("water_flask", 2), "inventory accepts water flask consumables")

func _test_inventory_transaction_rollback() -> void:
    var inventory := InventoryService.new()
    inventory.add_item("wood", 3)
    var before := inventory.get_snapshot()
    _expect(not inventory.apply_transaction({"wood": 4}, {"bandage": 1}), "transaction rejects insufficient ingredients")
    _expect(inventory.get_snapshot() == before, "failed transaction leaves inventory unchanged")
    inventory.add_item("stone_axe", 1)
    var full_stack_snapshot := inventory.get_snapshot()
    _expect(not inventory.apply_transaction({}, {"stone_axe": 1}), "transaction rejects output stack overflow")
    _expect(inventory.get_snapshot() == full_stack_snapshot, "output overflow leaves inventory unchanged")

func _test_inventory_transfer() -> void:
    var source := InventoryService.new()
    var destination := InventoryService.new()
    source.add_item("wood", 3)
    destination.add_item("wood", 98)
    var source_before := source.get_snapshot()
    var destination_before := destination.get_snapshot()
    var empty_source := InventoryService.new()
    _expect(not empty_source.transfer_all_to(destination), "empty inventory transfer is rejected")
    _expect(not source.transfer_all_to(destination), "inventory transfer rejects destination stack overflow")
    _expect(source.get_snapshot() == source_before and destination.get_snapshot() == destination_before, "failed cross-inventory transfer leaves both inventories unchanged")
    destination.remove_item("wood", 98)
    destination.add_item("stone", 2)
    _expect(source.transfer_all_to(destination), "inventory transfer commits all source stacks atomically")
    _expect(source.get_snapshot().is_empty() and destination.get_amount("wood") == 3 and destination.get_amount("stone") == 2, "inventory transfer moves exact quantities")

func _test_storage_container() -> void:
    var player_inventory := InventoryService.new()
    player_inventory.add_item("wood", 8)
    player_inventory.add_item("bandage", 2)
    var storage := StorageContainer.new()
    _expect(storage.store_all_from(player_inventory), "storage accepts an all-or-nothing deposit")
    _expect(player_inventory.get_snapshot().is_empty() and storage.get_snapshot() == {"wood": 8, "bandage": 2}, "storage persists exact deposited contents")
    var restored := StorageContainer.new()
    _expect(restored.restore_snapshot(storage.get_snapshot()), "storage restores its inventory snapshot")
    var destination := InventoryService.new()
    destination.add_item("stone", 4)
    _expect(restored.take_all_to(destination), "storage supports an all-or-nothing withdrawal")
    _expect(restored.get_snapshot().is_empty() and destination.get_amount("wood") == 8 and destination.get_amount("stone") == 4, "storage withdrawal preserves unrelated inventory items")
    storage.free()
    restored.free()

func _test_building_runtime() -> void:
    var test_world := Node3D.new()
    root.add_child(test_world)
    var ground := StaticBody3D.new()
    ground.add_to_group("build_surfaces")
    var ground_collision := CollisionShape3D.new()
    var ground_shape := BoxShape3D.new()
    ground_shape.size = Vector3(80.0, 1.0, 80.0)
    ground_collision.shape = ground_shape
    ground.add_child(ground_collision)
    test_world.add_child(ground)
    var buildings := BuildingService.new()
    test_world.add_child(buildings)

    var campfire_inventory := InventoryService.new()
    campfire_inventory.add_item("campfire_kit", 1)
    await physics_frame
    _expect(buildings.can_place_building("campfire", Vector3(0.0, 0.5, 0.0), 0.0), "placement validator accepts a clear build surface")
    _expect(buildings.place_building("campfire", Vector3(0.0, 0.5, 0.0), 0.0, campfire_inventory), "building service places a campfire")
    _expect(not campfire_inventory.has_item("campfire_kit"), "building placement consumes exactly one kit")
    await physics_frame
    _expect(not buildings.can_place_building("wooden_wall", Vector3(0.0, 0.5, 0.0), 0.0), "placement validator rejects collision with an existing building")

    var wall_inventory := InventoryService.new()
    wall_inventory.add_item("wood_wall_kit", 1)
    _expect(buildings.place_building("wooden_wall", Vector3(4.0, 0.5, 0.0), 0.0, wall_inventory), "building service places a wooden wall")
    await physics_frame
    var storage_inventory := InventoryService.new()
    storage_inventory.add_item("storage_kit", 1)
    _expect(buildings.place_building("storage_crate", Vector3(-4.0, 0.5, 0.0), 0.0, storage_inventory), "building service places a storage crate")

    var storage_building: StaticBody3D
    var wall_building: StaticBody3D
    for building in buildings.get_buildings():
        match String(building.get_meta("building_type", "")):
            "storage_crate":
                storage_building = building
            "wooden_wall":
                wall_building = building
    var storage := storage_building.get_node("StorageContainer") as StorageContainer
    storage.inventory.add_item("wood", 6)
    var snapshot := buildings.get_snapshot()
    _expect(buildings.validate_snapshot(snapshot), "building service validates a world-aware snapshot")
    _expect(not buildings.dismantle_building(storage_building, storage_inventory), "non-empty storage cannot be dismantled")
    _expect(buildings.restore_snapshot(snapshot), "building service restores all building candidates as one commit")
    var restored_storage_building: StaticBody3D
    var restored_wall: StaticBody3D
    for building in buildings.get_buildings():
        match String(building.get_meta("building_type", "")):
            "storage_crate":
                restored_storage_building = building
            "wooden_wall":
                restored_wall = building
    var restored_storage := restored_storage_building.get_node("StorageContainer") as StorageContainer
    _expect(restored_storage.get_snapshot() == {"wood": 6}, "storage contents survive building snapshot restore")
    _expect(buildings.dismantle_building(restored_wall, wall_inventory), "wooden wall can be dismantled")
    _expect(wall_inventory.has_item("wood_wall_kit"), "dismantling refunds one matching building kit")
    var player_inventory := InventoryService.new()
    _expect(restored_storage.take_all_to(player_inventory), "storage contents can be withdrawn before dismantling")
    _expect(buildings.dismantle_building(restored_storage_building, storage_inventory), "empty storage crate can be dismantled")
    _expect(storage_inventory.has_item("storage_kit"), "storage dismantling refunds its kit")
    test_world.queue_free()
    await process_frame

func _test_crafting() -> void:
    var inventory := InventoryService.new()
    var crafting := CraftingService.new(inventory)
    inventory.add_item("wood", 3)
    inventory.add_item("stone", 2)
    _expect(crafting.can_craft("stone_axe"), "craft availability validates ingredients and output")
    _expect(crafting.craft("stone_axe"), "craft commits valid recipe")
    _expect(inventory.has_item("stone_axe"), "craft output appears in inventory")
    _expect(inventory.get_amount("wood") == 0 and inventory.get_amount("stone") == 0, "craft consumes exact ingredients")
    _expect(not crafting.craft("stone_axe"), "craft rejects duplicate without materials")
    var gated_quests := QuestService.new()
    var gated_inventory := InventoryService.new()
    gated_inventory.add_item("wood", 5)
    gated_inventory.add_item("stone", 3)
    var gated_crafting := CraftingService.new(gated_inventory, gated_quests)
    _expect(not gated_crafting.is_recipe_unlocked("stone_axe"), "stone axe remains locked until gather objectives are recorded")
    gated_quests.record_gather("wood", 5)
    gated_quests.record_gather("stone", 3)
    _expect(gated_crafting.is_recipe_unlocked("stone_axe") and gated_crafting.can_craft("stone_axe"), "stone axe unlocks after gathering objectives")
    _expect(not gated_crafting.is_recipe_unlocked("campfire"), "campfire remains locked before enemy defeat")
    gated_quests.record_craft("stone_axe")
    gated_quests.record_enemy_defeated()
    _expect(gated_crafting.is_recipe_unlocked("campfire"), "campfire unlocks after enemy defeat")
    _expect(gated_crafting.is_recipe_unlocked("wooden_wall") and gated_crafting.is_recipe_unlocked("storage_crate"), "base building recipes unlock after the stone axe objective")
    _expect(gated_crafting.can_craft("campfire") == false, "campfire crafting still requires its resource costs")

func _test_player_interactor_consumables() -> void:
    var player_scene := load("res://scenes/player/player.tscn") as PackedScene
    _expect(player_scene != null, "player scene is available for interactor integration tests")
    if player_scene == null:
        return
    var player := player_scene.instantiate() as PlayerController
    root.add_child(player)
    await process_frame
    player.survival.health = 50.0
    player.survival.hunger = 40.0
    player.survival.thirst = 30.0
    player.inventory.add_item("bandage", 1)
    player.inventory.add_item("dried_dates", 1)
    player.inventory.add_item("water_flask", 1)
    _expect(player.interactor.use_bandage(), "PlayerInteractor consumes a bandage when injured")
    _expect(is_equal_approx(player.survival.health, 85.0) and not player.inventory.has_item("bandage"), "bandage effect and inventory debit are applied together")
    _expect(player.interactor.eat_dates(), "PlayerInteractor consumes dried dates")
    _expect(is_equal_approx(player.survival.hunger, 75.0) and is_equal_approx(player.survival.thirst, 35.0), "dried dates restore configured hunger and hydration")
    _expect(player.interactor.drink_water(), "PlayerInteractor consumes a water flask")
    _expect(is_equal_approx(player.survival.thirst, 80.0) and not player.inventory.has_item("water_flask"), "water restores thirst and consumes one flask")
    _expect(not player.interactor.use_bandage(), "PlayerInteractor rejects consumables that are not in inventory")
    player.survival.apply_damage(100.0)
    _expect(not player.interactor.eat_dates() and not player.interactor.drink_water(), "dead players cannot consume food or water")
    player.queue_free()
    await process_frame

func _test_survival_consumables() -> void:
    var survival := SurvivalComponent.new()
    _expect(survival.restore_snapshot({"health": 80.0, "hunger": 40.0, "thirst": 30.0}), "survival restores a valid state")
    survival.consume_food(35.0, 5.0)
    _expect(is_equal_approx(survival.hunger, 75.0) and is_equal_approx(survival.thirst, 35.0), "food restores hunger and hydration")
    survival.consume_food(0.0, 45.0)
    _expect(is_equal_approx(survival.thirst, 80.0), "water restores thirst")
    survival.free()

func _test_quest_progression() -> void:
    var quests := QuestService.new()
    _expect(String(quests.get_current_objective()["id"]) == "gather_wood", "new run starts with wood objective")
    quests.record_gather("wood", 5)
    _expect(String(quests.get_current_objective()["id"]) == "gather_stone", "wood objective advances at target")
    quests.record_gather("stone", 3)
    quests.record_craft("stone_axe")
    _expect(String(quests.get_current_objective()["id"]) == "defeat_enemy", "crafting objective advances")
    quests.record_enemy_defeated()
    quests.record_building_placed("campfire")
    _expect(quests.is_complete(), "tutorial progression completes after campfire placement")
    var restored := QuestService.new()
    _expect(restored.restore_snapshot(quests.get_snapshot()) and restored.is_complete(), "progression snapshot restores completed state")
    var invalid := quests.get_snapshot()
    invalid["counts"]["unknown"] = 5
    _expect(not restored.restore_snapshot(invalid), "progression rejects unknown counter keys")
    var inconsistent := {"current_index": 3, "counts": {"wood": 5, "stone": 3}, "completed": {}}
    _expect(not restored.restore_snapshot(inconsistent), "progression rejects skipped objectives without completion evidence")
    _expect(QuestService.validate_snapshot(quests.get_snapshot()), "progression validator accepts a completed snapshot")
    _expect(not QuestService.validate_snapshot(inconsistent), "progression validator rejects inconsistent snapshots")
    var json_progression := {"current_index": 0.0, "counts": {"wood": 0.0, "stone": 0.0}, "completed": {}}
    _expect(QuestService.validate_snapshot(json_progression), "progression validator accepts JSON-decoded integral floats")

func _test_enemy_line_of_sight() -> void:
    var test_world := Node3D.new()
    root.add_child(test_world)
    var enemy := EnemyController.new()
    enemy.position = Vector3.ZERO
    test_world.add_child(enemy)
    var player := CharacterBody3D.new()
    player.position = Vector3(0.0, 0.0, -6.0)
    player.add_to_group("player")
    var player_collision := CollisionShape3D.new()
    var player_shape := CapsuleShape3D.new()
    player_shape.radius = 0.4
    player_shape.height = 1.8
    player_collision.shape = player_shape
    player_collision.position.y = 0.9
    player.add_child(player_collision)
    test_world.add_child(player)
    await physics_frame
    _expect(enemy.can_see_target(player), "enemy has line of sight to an unobstructed player")
    var blocker := StaticBody3D.new()
    blocker.position = Vector3(0.0, 1.0, -3.0)
    var blocker_collision := CollisionShape3D.new()
    var blocker_shape := BoxShape3D.new()
    blocker_shape.size = Vector3(2.0, 2.0, 0.5)
    blocker_collision.shape = blocker_shape
    blocker.add_child(blocker_collision)
    test_world.add_child(blocker)
    await physics_frame
    _expect(not enemy.can_see_target(player), "solid geometry blocks enemy line of sight")
    blocker.queue_free()
    await physics_frame
    _expect(enemy.can_see_target(player), "enemy reacquires line of sight after obstruction is removed")
    test_world.queue_free()
    await process_frame

func _test_enemy_loot_table() -> void:
    _expect(EnemyLootTable.supports_archetype("hostile_basic"), "loot table recognizes the basic hostile archetype")
    var drops := EnemyLootTable.get_drops("hostile_basic")
    _expect(drops.size() == 1 and String(drops[0]["item_id"]) == "fiber" and int(drops[0]["amount"]) == 1, "basic hostile resolves its configured Fiber drop")
    drops[0]["amount"] = 99
    _expect(int(EnemyLootTable.get_drops("hostile_basic")[0]["amount"]) == 1, "loot table returns defensive copies of drop definitions")
    _expect(EnemyLootTable.get_drops("unknown_archetype").is_empty(), "unknown archetypes resolve to no loot instead of an invalid reward")

func _test_enemy_snapshot_restore() -> void:
    var enemy := EnemyController.new()
    root.add_child(enemy)
    enemy.entity_id = "enemy_test_01"
    var snapshot := {
        "id": "enemy_test_01",
        "archetype_id": "hostile_basic",
        "position": [2.0, 1.0, -3.0],
        "health": 30.0,
        "attack_cooldown_remaining": 0.65
    }
    _expect(enemy.can_restore_save_snapshot(snapshot), "enemy accepts a valid archetype and cooldown snapshot")
    _expect(enemy.restore_save_snapshot(snapshot), "enemy restores health, transform and combat cooldown")
    _expect(is_equal_approx(enemy.health, 30.0) and is_equal_approx(float(enemy.get_save_snapshot()["attack_cooldown_remaining"]), 0.65), "enemy snapshot roundtrip preserves combat cooldown")
    var invalid_cooldown := snapshot.duplicate(true)
    invalid_cooldown["attack_cooldown_remaining"] = 5.0
    _expect(not enemy.can_restore_save_snapshot(invalid_cooldown), "enemy rejects cooldown beyond its attack interval")
    var loot: Dictionary = {}
    enemy.loot_dropped.connect(func(item_id: String, amount: int) -> void:
        loot["item"] = item_id
        loot["amount"] = amount
    )
    enemy.receive_damage(enemy.health)
    _expect(String(loot.get("item", "")) == "fiber" and int(loot.get("amount", 0)) == 1, "defeated hostile emits the configured Fiber loot reward")
    _expect(enemy.get_save_snapshot()["health"] == 0.0, "defeated hostile snapshot records zero health")
    enemy.free()

func _test_world_clock() -> void:
    var clock := WorldClock.new()
    clock.elapsed_seconds = 90061.0
    _expect(clock.get_display_time() == "DAY 2  01:01", "world clock formats day rollover")
    var restored := WorldClock.new()
    _expect(restored.restore_snapshot(clock.get_snapshot()), "world clock restores valid elapsed time")
    _expect(not restored.restore_snapshot({"elapsed_seconds": INF}), "world clock rejects non-finite elapsed time")
    clock.free()
    restored.free()


func _test_weapon_controller() -> void:
    var player := CharacterBody3D.new()
    var camera := Camera3D.new()
    root.add_child(player)
    player.add_child(camera)
    var target := TestDamageTarget.new()
    target.position = Vector3(0.0, 0.0, -5.0)
    var target_shape := CollisionShape3D.new()
    var sphere := SphereShape3D.new()
    sphere.radius = 0.6
    target_shape.shape = sphere
    target.add_child(target_shape)
    root.add_child(target)
    var weapon := WEAPON_CONTROLLER_SCRIPT.new() as Node3D
    root.add_child(weapon)
    await physics_frame
    weapon.call("configure", player, camera)
    _expect(bool(weapon.call("equip_weapon", "pistol")), "weapon controller equips the Pistol definition")
    _expect(int(weapon.get("magazine_ammo")) == 12 and int(weapon.get("reserve_ammo")) == 48, "Pistol starts with its configured magazine and reserve")
    _expect(bool(weapon.call("fire")), "Pistol fires when equipped and ready")
    _expect(int(weapon.get("magazine_ammo")) == 11, "Pistol shot consumes exactly one round")
    _expect(is_equal_approx(target.health, 76.0), "Pistol hitscan applies configured damage to the first damage receiver")
    _expect(not bool(weapon.call("fire")), "Pistol fire-rate gate rejects a shot during cooldown")
    _expect(bool(weapon.call("equip_weapon", "akm")) and bool(weapon.call("equip_weapon", "pistol")), "weapon switching returns to a previously used weapon")
    _expect(int(weapon.get("magazine_ammo")) == 11 and int(weapon.get("reserve_ammo")) == 48, "switching weapons preserves each weapon ammunition state")
    _expect(bool(weapon.call("reload")), "Pistol begins reload when magazine is not full")
    await create_timer(1.5).timeout
    _expect(not bool(weapon.get("is_reloading")) and int(weapon.get("magazine_ammo")) == 12 and int(weapon.get("reserve_ammo")) == 47, "Pistol reload transfers only the missing round")
    _expect(bool(weapon.call("equip_weapon", "akm")), "weapon controller equips the AKM definition")
    _expect(int(weapon.get("magazine_ammo")) == 30 and int(weapon.get("reserve_ammo")) == 120, "AKM starts with its configured magazine and reserve")
    _expect(bool(weapon.call("fire")), "AKM fires when equipped and ready")
    _expect(int(weapon.get("magazine_ammo")) == 29 and is_equal_approx(target.health, 58.0), "AKM consumes one round and applies its configured damage")
    var snapshot: Dictionary = weapon.call("get_save_snapshot")
    _expect(SaveContract.validate_weapon(snapshot), "weapon save snapshot satisfies persistence contract")
    _expect(int(snapshot["ammo_by_weapon"]["pistol"]["magazine_ammo"]) == 12 and int(snapshot["ammo_by_weapon"]["akm"]["magazine_ammo"]) == 29, "save snapshot preserves independent ammunition for both weapons")
    var restored_weapon := WEAPON_CONTROLLER_SCRIPT.new() as Node3D
    root.add_child(restored_weapon)
    restored_weapon.call("configure", player, camera)
    _expect(bool(restored_weapon.call("restore_save_snapshot", snapshot)), "weapon controller restores current and holstered weapon ammunition")
    _expect(int(restored_weapon.get("magazine_ammo")) == 29 and int(restored_weapon.get("reserve_ammo")) == 120, "weapon restore applies AKM magazine and reserve exactly")
    var invalid := snapshot.duplicate(true)
    invalid["magazine_ammo"] = 31
    _expect(not SaveContract.validate_weapon(invalid), "weapon save contract rejects magazine overflow")
    invalid = snapshot.duplicate(true)
    invalid["weapon_id"] = "unknown_weapon"
    _expect(not SaveContract.validate_weapon(invalid), "weapon save contract rejects unknown weapon IDs")
    invalid = snapshot.duplicate(true)
    invalid["ammo_by_weapon"]["pistol"]["magazine_ammo"] = 13
    _expect(not SaveContract.validate_weapon(invalid), "weapon save contract rejects invalid holstered weapon ammunition")
    restored_weapon.free()
    weapon.free()
    player.free()
    target.free()

func _test_save_contract() -> void:
    var valid_player := {"position": [0.0, 1.0, -2.0], "rotation_y": 0.5, "camera_pitch": -0.2, "inventory": {"wood": 4, "bandage": 1, "dried_dates": 2, "water_flask": 1}, "survival": {"health": 75.0, "hunger": 90.0, "thirst": 80.0}}
    var valid_buildings := [{"type": "campfire", "position": [3.0, 0.5, -4.0], "rotation_y": 0.3}]
    _expect(SaveContract.validate_payload({"player": valid_player, "resources": {"resource_01": 3}, "buildings": valid_buildings, "world_time": {"elapsed_seconds": 28800.0}, "progression": {"current_index": 0, "counts": {"wood": 0, "stone": 0}, "completed": {}}, "enemies": [{"id": "enemy_01", "position": [7.0, 1.0, -5.0], "health": 45.0}]}), "save contract accepts valid player, resources and buildings")
    var equipped_player := valid_player.duplicate(true)
    equipped_player["inventory"]["stone_axe"] = 1
    equipped_player["equipped_tool"] = "stone_axe"
    _expect(SaveContract.validate_player(equipped_player), "save contract accepts an owned equipped stone axe")
    var invalid_equipped_player := equipped_player.duplicate(true)
    invalid_equipped_player["equipped_tool"] = "unknown_tool"
    _expect(not SaveContract.validate_player(invalid_equipped_player), "save contract rejects unknown equipped tools")
    var missing_tool_player := valid_player.duplicate(true)
    missing_tool_player["equipped_tool"] = "stone_axe"
    _expect(not SaveContract.validate_player(missing_tool_player), "save contract rejects equipped tools absent from inventory")
    var invalid_player := valid_player.duplicate(true)
    invalid_player["position"][0] = INF
    _expect(not SaveContract.validate_payload({"player": invalid_player}), "save contract rejects non-finite transforms")
    _expect(not SaveContract.validate_payload({"player": valid_player, "resources": {"resource_01": -1}}), "save contract rejects invalid resource depletion")
    _expect(SaveContract.validate_payload({"player": valid_player, "resources": {"resource_01": 3.0}}), "save contract accepts JSON-decoded integral resource counts")
    _expect(not SaveContract.validate_payload({"player": valid_player, "buildings": [{"type": "unknown", "position": [0.0, 0.5, 0.0]}]}), "save contract rejects unknown building types")
    _expect(not SaveContract.validate_payload({"player": valid_player, "buildings": [{"type": "campfire", "position": [50.0, 0.5, 0.0]}]}), "save contract rejects out-of-bounds building positions")
    _expect(not SaveContract.validate_payload({"player": valid_player, "enemies": [{"id": "enemy_01", "position": [0.0, 1.0, 0.0], "health": 101.0}]}), "save contract rejects enemy health above maximum")
    _expect(SaveContract.validate_payload({"player": valid_player, "enemies": []}), "save contract accepts an empty enemy set for a world without enemies")
    var multi_enemy_payload := {"player": valid_player, "enemies": [
        {"id": "enemy_01", "archetype_id": "hostile_basic", "position": [7.0, 1.0, -5.0], "health": 45.0},
        {"id": "enemy_02", "archetype_id": "hostile_basic", "position": [-7.0, 1.0, 5.0], "health": 30.0}
    ]}
    _expect(SaveContract.validate_payload(multi_enemy_payload), "save contract accepts multiple unique stable enemy IDs")
    var duplicate_enemy_payload: Dictionary = multi_enemy_payload.duplicate(true)
    duplicate_enemy_payload["enemies"][1]["id"] = "enemy_01"
    _expect(not SaveContract.validate_payload(duplicate_enemy_payload), "save contract rejects duplicate enemy IDs")
    var unknown_archetype_payload: Dictionary = multi_enemy_payload.duplicate(true)
    unknown_archetype_payload["enemies"][1]["archetype_id"] = "unknown"
    _expect(not SaveContract.validate_payload(unknown_archetype_payload), "save contract rejects unknown enemy archetypes")
    var base_buildings := [
        {"type": "wooden_wall", "position": [-4.0, 0.5, 4.0], "rotation_y": 0.0},
        {"type": "storage_crate", "position": [4.0, 0.5, -4.0], "rotation_y": 0.5, "storage": {"wood": 12, "bandage": 1}}
    ]
    _expect(SaveContract.validate_payload({"player": valid_player, "buildings": base_buildings}), "save contract accepts walls and storage with persisted contents")
    var overlapping_buildings := base_buildings.duplicate(true)
    overlapping_buildings[1]["position"] = [-4.0, 0.5, 4.0]
    _expect(not SaveContract.validate_payload({"player": valid_player, "buildings": overlapping_buildings}), "save contract rejects overlapping building footprints")
    var invalid_storage := base_buildings.duplicate(true)
    invalid_storage[1]["storage"] = {"unknown_item": 1}
    _expect(not SaveContract.validate_payload({"player": valid_player, "buildings": invalid_storage}), "save contract rejects invalid storage contents")
    var cooldown_enemy_payload := {"player": valid_player, "enemies": [{"id": "enemy_01", "archetype_id": "hostile_basic", "position": [7.0, 1.0, -5.0], "health": 40.0, "attack_cooldown_remaining": 0.75}]}
    _expect(SaveContract.validate_payload(cooldown_enemy_payload), "save contract accepts bounded enemy attack cooldown")
    cooldown_enemy_payload["enemies"][0]["attack_cooldown_remaining"] = 99.0
    _expect(not SaveContract.validate_payload(cooldown_enemy_payload), "save contract rejects out-of-range enemy attack cooldown")



func _test_save_manager_filesystem() -> void:
    var save_manager := SAVE_MANAGER_SCRIPT.new() as Node
    root.add_child(save_manager)
    var previous_directory := String(save_manager.get("storage_directory"))
    save_manager.set("storage_directory", "user://barahoot_test_saves")
    _expect(bool(save_manager.call("clear_save")), "save manager clears the isolated test slot before running")
    var first_payload := {
        "player": {
            "position": [0.0, 1.0, 0.0],
            "inventory": {"wood": 2},
            "survival": {"health": 80.0, "hunger": 90.0, "thirst": 70.0}
        }
    }
    var second_payload: Dictionary = first_payload.duplicate(true)
    second_payload["player"]["survival"]["health"] = 60.0
    _expect(bool(save_manager.call("save_game", first_payload)), "save manager writes a valid primary save")
    _expect(bool(save_manager.call("save_game", second_payload)), "save manager replaces primary while preserving last known-good backup")
    var latest: Dictionary = save_manager.call("load_game")
    _expect(latest.get("ok", false) and not latest.get("recovered", true) and is_equal_approx(float(latest["payload"]["player"]["survival"]["health"]), 60.0), "save manager loads a valid primary save")
    var test_directory := String(save_manager.get("storage_directory"))
    var primary_file := FileAccess.open(test_directory.path_join("slot_01.json"), FileAccess.WRITE)
    _expect(primary_file != null, "save manager test can corrupt the isolated primary file")
    if primary_file != null:
        primary_file.store_string("{ invalid json")
        primary_file.close()
    var recovered: Dictionary = save_manager.call("load_game")
    _expect(recovered.get("ok", false) and recovered.get("recovered", false) and is_equal_approx(float(recovered["payload"]["player"]["survival"]["health"]), 80.0), "save manager recovers corrupt primary from last known-good backup")
    _expect(bool(save_manager.call("clear_save")) and not bool(save_manager.call("has_save")), "save manager clears primary and backup files")
    save_manager.set("storage_directory", previous_directory)
    save_manager.free()

func _test_save_manager_failure_recovery() -> void:
    var save_manager := SAVE_MANAGER_SCRIPT.new() as Node
    root.add_child(save_manager)
    var previous_directory := String(save_manager.get("storage_directory"))
    var previous_store: SaveFileStore = save_manager.get("file_store")
    save_manager.set("storage_directory", "user://barahoot_test_failure_saves")
    save_manager.set("file_store", SaveFileStore.new())
    _expect(bool(save_manager.call("clear_save")), "failure test clears its isolated save directory")
    var old_payload := {
        "player": {
            "position": [0.0, 1.0, 0.0],
            "inventory": {"wood": 2},
            "survival": {"health": 80.0, "hunger": 90.0, "thirst": 70.0}
        }
    }
    var new_payload: Dictionary = old_payload.duplicate(true)
    new_payload["player"]["survival"]["health"] = 40.0
    _expect(bool(save_manager.call("save_game", old_payload)), "failure test creates a known-good primary save")

    save_manager.set("file_store", WriteFailingStore.new())
    _expect(not bool(save_manager.call("save_game", new_payload)), "save manager reports temporary write failure")
    var after_write_failure: Dictionary = save_manager.call("load_game")
    _expect(after_write_failure.get("ok", false) and is_equal_approx(float(after_write_failure["payload"]["player"]["survival"]["health"]), 80.0), "temporary write failure leaves previous primary intact")

    save_manager.set("file_store", CopyFailingStore.new())
    _expect(not bool(save_manager.call("save_game", new_payload)), "save manager reports backup-copy failure")
    var after_copy_failure: Dictionary = save_manager.call("load_game")
    _expect(after_copy_failure.get("ok", false) and is_equal_approx(float(after_copy_failure["payload"]["player"]["survival"]["health"]), 80.0), "backup-copy failure leaves previous primary intact")

    save_manager.set("file_store", RenameFailingStore.new())
    _expect(not bool(save_manager.call("save_game", new_payload)), "save manager reports temporary-file rename failure")
    save_manager.set("file_store", SaveFileStore.new())
    var after_rename_failure: Dictionary = save_manager.call("load_game")
    _expect(after_rename_failure.get("ok", false) and is_equal_approx(float(after_rename_failure["payload"]["player"]["survival"]["health"]), 80.0), "rename failure restores the last known-good backup")
    save_manager.set("file_store", RemoveFailingStore.new())
    _expect(not bool(save_manager.call("clear_save")), "save manager reports primary deletion failure")
    _expect(bool(save_manager.call("has_save")), "failed save deletion preserves a recoverable save slot")
    save_manager.set("file_store", SaveFileStore.new())
    _expect(bool(save_manager.call("clear_save")), "failure test clears primary and backup after recovery")
    save_manager.set("storage_directory", previous_directory)
    save_manager.set("file_store", previous_store)
    save_manager.free()

func _test_resource_snapshot_contract() -> void:
    var expected_keys: Array[String] = ["resource_00", "resource_01"]
    _expect(SaveContract.validate_resource_snapshot({"resource_00": 3, "resource_01": 0}, expected_keys), "resource snapshot accepts exact current-world registry")
    _expect(not SaveContract.validate_resource_snapshot({"resource_00": 3}, expected_keys), "resource snapshot rejects missing world entities")
    _expect(not SaveContract.validate_resource_snapshot({"resource_00": 3, "resource_01": 0, "resource_99": 1}, expected_keys), "resource snapshot rejects unknown world entities")
    _expect(not SaveContract.validate_resource_snapshot({"resource_00": 21, "resource_01": 0}, expected_keys), "resource snapshot rejects out-of-range yield counts")

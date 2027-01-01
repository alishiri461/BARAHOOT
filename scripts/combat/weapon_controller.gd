class_name WeaponController
extends Node3D
## Data-driven hitscan firearm runtime. Presentation is a procedural placeholder until authored rigs/assets exist.

signal weapon_changed(weapon_id: StringName)
signal ammo_changed(current: int, reserve: int, capacity: int)
signal shot_fired(weapon_id: StringName, hit: bool)
signal reload_started(weapon_id: StringName)
signal reload_completed(weapon_id: StringName)

const MAX_RESERVE := 600
const HIP_FOV := 70.0
const AIM_FOV := 52.0

var owner_body: CharacterBody3D
var camera: Camera3D
var equipped_weapon_id := ""
var magazine_ammo := 0
var reserve_ammo := 0
var _ammo_by_weapon: Dictionary = {}
var is_aiming := false
var is_reloading := false
var _fire_cooldown := 0.0
var _reload_remaining := 0.0
var _muzzle_remaining := 0.0
var _visual_root: Node3D
var _muzzle_light: OmniLight3D

func configure(body: CharacterBody3D, view_camera: Camera3D) -> void:
	owner_body = body
	camera = view_camera
	if _visual_root == null:
		_visual_root = Node3D.new()
		_visual_root.name = "WeaponVisual"
		add_child(_visual_root)

func _process(delta: float) -> void:
	_fire_cooldown = maxf(0.0, _fire_cooldown - delta)
	if _muzzle_remaining > 0.0:
		_muzzle_remaining = maxf(0.0, _muzzle_remaining - delta)
		if _muzzle_light != null:
			_muzzle_light.visible = _muzzle_remaining > 0.0
	if is_reloading:
		_reload_remaining = maxf(0.0, _reload_remaining - delta)
		if _reload_remaining <= 0.0:
			_finish_reload()

func has_weapon() -> bool:
	return WeaponCatalog.contains(equipped_weapon_id)

func equip_weapon(weapon_id: String) -> bool:
	if not WeaponCatalog.contains(weapon_id) or not is_instance_valid(owner_body) or not is_instance_valid(camera):
		return false
	if equipped_weapon_id == weapon_id:
		return true
	_store_current_ammo()
	equipped_weapon_id = weapon_id
	var definition: Dictionary = WeaponCatalog.get_definition(weapon_id)
	if _ammo_by_weapon.has(weapon_id):
		magazine_ammo = int(_ammo_by_weapon[weapon_id].get("magazine_ammo", definition["magazine_size"]))
		reserve_ammo = int(_ammo_by_weapon[weapon_id].get("reserve_ammo", definition["starting_reserve"]))
	else:
		magazine_ammo = int(definition["magazine_size"])
		reserve_ammo = int(definition["starting_reserve"])
	_store_current_ammo()
	is_reloading = false
	_reload_remaining = 0.0
	is_aiming = false
	camera.fov = HIP_FOV
	_build_weapon_visual(weapon_id)
	weapon_changed.emit(StringName(weapon_id))
	_emit_ammo()
	return true

func holster() -> void:
	_store_current_ammo()
	equipped_weapon_id = ""
	is_aiming = false
	is_reloading = false
	if is_instance_valid(_visual_root):
		_visual_root.visible = false
	if is_instance_valid(camera):
		camera.fov = HIP_FOV
	weapon_changed.emit(&"")

func set_aiming(value: bool) -> void:
	if not has_weapon() or is_reloading:
		value = false
	is_aiming = value
	if is_instance_valid(camera):
		camera.fov = AIM_FOV if is_aiming else HIP_FOV
	if is_instance_valid(_visual_root):
		_visual_root.position = Vector3(0.18, -0.16, -0.38) if is_aiming else Vector3(0.28, -0.24, -0.48)

func fire() -> bool:
	if not has_weapon() or is_reloading or _fire_cooldown > 0.0 or magazine_ammo <= 0:
		return false
	var definition: Dictionary = WeaponCatalog.get_definition(equipped_weapon_id)
	magazine_ammo -= 1
	_store_current_ammo()
	_fire_cooldown = float(definition["fire_interval"])
	_show_muzzle_flash()
	var hit := _perform_hitscan(float(definition["range"]), float(definition["damage"]))
	_emit_ammo()
	shot_fired.emit(StringName(equipped_weapon_id), hit)
	return true

func reload() -> bool:
	if not has_weapon() or is_reloading or reserve_ammo <= 0:
		return false
	var capacity := int(WeaponCatalog.get_definition(equipped_weapon_id)["magazine_size"])
	if magazine_ammo >= capacity:
		return false
	is_reloading = true
	_reload_remaining = float(WeaponCatalog.get_definition(equipped_weapon_id)["reload_time"])
	set_aiming(false)
	reload_started.emit(StringName(equipped_weapon_id))
	return true

func _finish_reload() -> void:
	if not has_weapon():
		is_reloading = false
		return
	var capacity := int(WeaponCatalog.get_definition(equipped_weapon_id)["magazine_size"])
	var needed := maxi(0, capacity - magazine_ammo)
	var transferred := mini(needed, reserve_ammo)
	magazine_ammo += transferred
	reserve_ammo -= transferred
	_store_current_ammo()
	is_reloading = false
	_reload_remaining = 0.0
	_emit_ammo()
	reload_completed.emit(StringName(equipped_weapon_id))

func _perform_hitscan(max_range: float, damage: float) -> bool:
	if not is_instance_valid(camera) or not is_instance_valid(owner_body) or not owner_body.is_inside_tree():
		return false
	var origin := camera.global_position
	var direction := -camera.global_basis.z.normalized()
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * max_range)
	query.exclude = [owner_body.get_rid()]
	query.collide_with_areas = true
	var hit := owner_body.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return false
	var target := hit.get("collider") as Node
	var cursor := target
	while cursor != null:
		if cursor.has_method("receive_damage"):
			cursor.call("receive_damage", damage)
			return true
		cursor = cursor.get_parent()
	return false

func _show_muzzle_flash() -> void:
	if _muzzle_light == null:
		return
	_muzzle_light.visible = true
	_muzzle_remaining = 0.055

func _emit_ammo() -> void:
	if not has_weapon():
		ammo_changed.emit(0, 0, 0)
		return
	ammo_changed.emit(magazine_ammo, reserve_ammo, int(WeaponCatalog.get_definition(equipped_weapon_id)["magazine_size"]))

func get_save_snapshot() -> Dictionary:
	return {
		"weapon_id": equipped_weapon_id,
		"magazine_ammo": magazine_ammo,
		"reserve_ammo": reserve_ammo,
		"ammo_by_weapon": _ammo_by_weapon.duplicate(true)
	}

func restore_save_snapshot(snapshot: Variant) -> bool:
	if not snapshot is Dictionary:
		return false
	var weapon_id := String(snapshot.get("weapon_id", ""))
	if weapon_id.is_empty():
		var empty_mag: Variant = snapshot.get("magazine_ammo", 0)
		var empty_reserve: Variant = snapshot.get("reserve_ammo", 0)
		if not NumericValidation.is_integer_value(empty_mag) or not NumericValidation.is_integer_value(empty_reserve) or int(empty_mag) != 0 or int(empty_reserve) != 0:
			return false
		holster()
		return true
	if not WeaponCatalog.contains(weapon_id):
		return false
	var magazine_value: Variant = snapshot.get("magazine_ammo", -1)
	var reserve_value: Variant = snapshot.get("reserve_ammo", -1)
	var capacity := int(WeaponCatalog.get_definition(weapon_id)["magazine_size"])
	if not NumericValidation.is_integer_value(magazine_value) or not NumericValidation.is_integer_value(reserve_value):
		return false
	if int(magazine_value) < 0 or int(magazine_value) > capacity or int(reserve_value) < 0 or int(reserve_value) > MAX_RESERVE:
		return false
	var ammo_map: Variant = snapshot.get("ammo_by_weapon", {})
	if not _validate_ammo_map(ammo_map):
		return false
	_ammo_by_weapon = ammo_map.duplicate(true)
	_ammo_by_weapon[weapon_id] = {"magazine_ammo": int(magazine_value), "reserve_ammo": int(reserve_value)}
	if not equip_weapon(weapon_id):
		return false
	magazine_ammo = int(magazine_value)
	reserve_ammo = int(reserve_value)
	_store_current_ammo()
	is_reloading = false
	is_aiming = false
	_emit_ammo()
	return true


func _store_current_ammo() -> void:
	if not WeaponCatalog.contains(equipped_weapon_id):
		return
	_ammo_by_weapon[equipped_weapon_id] = {
		"magazine_ammo": magazine_ammo,
		"reserve_ammo": reserve_ammo
	}

func _validate_ammo_map(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	for weapon_id in value:
		if not WeaponCatalog.contains(String(weapon_id)) or not value[weapon_id] is Dictionary:
			return false
		var definition := WeaponCatalog.get_definition(String(weapon_id))
		var saved_magazine: Variant = value[weapon_id].get("magazine_ammo", -1)
		var saved_reserve: Variant = value[weapon_id].get("reserve_ammo", -1)
		if not NumericValidation.is_integer_value(saved_magazine) or not NumericValidation.is_integer_value(saved_reserve):
			return false
		if int(saved_magazine) < 0 or int(saved_magazine) > int(definition["magazine_size"]) or int(saved_reserve) < 0 or int(saved_reserve) > MAX_RESERVE:
			return false

	return true

func _build_weapon_visual(weapon_id: String) -> void:
	for child in _visual_root.get_children():
		child.queue_free()
	_visual_root.visible = true
	_visual_root.position = Vector3(0.28, -0.24, -0.48)
	_visual_root.rotation = Vector3.ZERO
	var dark := _material(Color(0.075, 0.085, 0.09), 0.72, 0.15)
	var metal := _material(Color(0.22, 0.24, 0.25), 0.48, 0.65)
	var wood := _material(Color(0.22, 0.105, 0.045), 0.92, 0.0)
	if weapon_id == "pistol":
		_add_box("Slide", Vector3(0.0, 0.035, -0.13), Vector3(0.09, 0.075, 0.31), metal)
		_add_box("Grip", Vector3(0.0, -0.075, -0.015), Vector3(0.075, 0.18, 0.10), dark)
		_add_box("TriggerGuard", Vector3(0.0, -0.055, -0.12), Vector3(0.065, 0.045, 0.075), dark)
	else:
		_add_box("Receiver", Vector3(0.0, 0.015, -0.23), Vector3(0.105, 0.105, 0.34), dark)
		_add_box("Barrel", Vector3(0.0, 0.025, -0.49), Vector3(0.045, 0.045, 0.28), metal)
		_add_box("Stock", Vector3(0.0, 0.015, 0.10), Vector3(0.075, 0.09, 0.30), wood)
		_add_box("Foregrip", Vector3(0.0, -0.09, -0.38), Vector3(0.075, 0.13, 0.15), wood)
		_add_box("Magazine", Vector3(0.0, -0.12, -0.22), Vector3(0.075, 0.20, 0.11), dark)
	_muzzle_light = OmniLight3D.new()
	_muzzle_light.name = "MuzzleFlash"
	_muzzle_light.position = Vector3(0.0, 0.035, -0.66 if weapon_id == "akm" else -0.31)
	_muzzle_light.light_color = Color(1.0, 0.66, 0.25)
	_muzzle_light.light_energy = 2.8
	_muzzle_light.omni_range = 2.2
	_muzzle_light.visible = false
	_visual_root.add_child(_muzzle_light)

func _add_box(node_name: String, local_position: Vector3, dimensions: Vector3, material: Material) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	mesh_instance.position = local_position
	mesh_instance.material_override = material
	_visual_root.add_child(mesh_instance)

func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

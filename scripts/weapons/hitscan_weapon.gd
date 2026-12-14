extends Node

@export var magazine_size: int = 30
@export var reserve_ammo: int = 90
@export var damage: float = 27.0
@export var fire_rate: float = 0.105
@export var range_meters: float = 120.0

var ammo_in_magazine: int
var can_fire := true
var reloading := false
var bloom := 0.0
var shot_count := 0
var current_weapon := "RIFLE"
var base_spread := 0.0015
var sway_time := 0.0
var base_rig_position := Vector3(0.38, -0.34, -1.0)
var base_rig_rotation := Vector3.ZERO
var aiming := false
var aim_blend := 0.0
var normal_fov := 75.0
var aim_fov := 52.0
var aim_rig_position := Vector3(0.10, -0.245, -0.72)
var weapon_rig: Node3D
var muzzle_flash: MeshInstance3D
var muzzle_light: OmniLight3D
var reload_tween: Tween
var recoil_tween: Tween

@onready var camera: Camera3D = get_parent() as Camera3D
@onready var ammo_label: Label = get_tree().current_scene.get_node_or_null("HUD/Ammo")
@onready var player: CharacterBody3D = camera.get_parent().get_parent() as CharacterBody3D
@onready var crosshair: Label = get_tree().current_scene.get_node_or_null("HUD/Crosshair")
@onready var hit_marker: Label = get_tree().current_scene.get_node_or_null("HUD/HitMarker")

func _ready() -> void:
    ammo_in_magazine = magazine_size
    _build_weapon_model()
    if is_instance_valid(weapon_rig):
        equip_weapon("RIFLE")
    _update_hud()

func _process(delta: float) -> void:
    if is_instance_valid(player) and player.get("is_dead"):
        if is_instance_valid(weapon_rig):
            weapon_rig.visible = false
        return

    if is_instance_valid(weapon_rig):
        weapon_rig.visible = true
        _update_weapon_sway(delta)

    aiming = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_action_pressed("aim") and bool(get_tree().current_scene.get("round_active"))
    aim_blend = move_toward(aim_blend, 1.0 if aiming else 0.0, delta * 9.0)
    camera.fov = lerpf(normal_fov, aim_fov, aim_blend)
    bloom = move_toward(bloom, 0.0, delta * (2.8 if aiming else 1.8))
    if is_instance_valid(weapon_rig) and (recoil_tween == null or not recoil_tween.is_running()):
        weapon_rig.position = weapon_rig.position.lerp(base_rig_position.lerp(aim_rig_position, aim_blend), minf(delta * 14.0, 1.0))
    _update_crosshair()

    if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_action_pressed("fire"):
        fire()
    if Input.is_action_just_pressed("reload"):
        reload_weapon()

func _build_weapon_model() -> void:
    # O modelo principal fica declarado na cena do jogador, não é criado em runtime.
    weapon_rig = camera.get_node_or_null("WeaponModel") as Node3D
    if weapon_rig == null:
        push_error("WeaponModel não encontrado como filho da Camera3D.")
        return

    weapon_rig.position = base_rig_position
    weapon_rig.visible = true
    normal_fov = camera.fov

    muzzle_flash = MeshInstance3D.new()
    muzzle_flash.name = "MuzzleFlash"
    var flash_mesh := SphereMesh.new()
    flash_mesh.radius = 0.11
    flash_mesh.height = 0.22
    muzzle_flash.mesh = flash_mesh
    muzzle_flash.position = Vector3(0.0, 0.015, -1.55)
    var flash_material := StandardMaterial3D.new()
    flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    flash_material.albedo_color = Color(1.0, 0.68, 0.22)
    flash_material.emission_enabled = true
    flash_material.emission = Color(1.0, 0.35, 0.06)
    flash_material.emission_energy_multiplier = 3.5
    muzzle_flash.material_override = flash_material
    muzzle_flash.visible = false
    weapon_rig.add_child(muzzle_flash)

    muzzle_light = OmniLight3D.new()
    muzzle_light.position = Vector3(0.0, 0.015, -1.52)
    muzzle_light.light_color = Color(1.0, 0.58, 0.24)
    muzzle_light.light_energy = 2.2
    muzzle_light.omni_range = 4.0
    muzzle_light.visible = false
    weapon_rig.add_child(muzzle_light)

func _make_material(color: Color, metallic_value: float, roughness_value: float) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = metallic_value
    material.roughness = roughness_value
    return material

func _add_box_part(part_name: String, dimensions: Vector3, local_position: Vector3, material: Material, local_rotation: Vector3 = Vector3.ZERO) -> void:
    var part := MeshInstance3D.new()
    part.name = part_name
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    part.mesh = mesh
    part.position = local_position
    part.rotation = local_rotation
    part.material_override = material
    weapon_rig.add_child(part)

func _add_cylinder_part(part_name: String, radius: float, length: float, local_position: Vector3, material: Material) -> void:
    var part := MeshInstance3D.new()
    part.name = part_name
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = length
    part.mesh = mesh
    part.position = local_position
    part.rotation.x = PI / 2.0
    part.material_override = material
    weapon_rig.add_child(part)

func _update_weapon_sway(delta: float) -> void:
    var speed := 0.0
    if is_instance_valid(player):
        speed = Vector2(player.velocity.x, player.velocity.z).length()
    sway_time += delta * (8.0 if speed > 5.5 else 5.0)
    var movement_factor := clampf(speed / 8.0, 0.0, 1.0)
    var bob := Vector3(sin(sway_time) * 0.012, absf(cos(sway_time)) * 0.012, 0.0) * movement_factor
    if recoil_tween == null or not recoil_tween.is_running():
        weapon_rig.position = base_rig_position + bob
        weapon_rig.rotation = base_rig_rotation

func _play_muzzle_flash() -> void:
    muzzle_flash.visible = true
    muzzle_light.visible = true
    get_tree().create_timer(0.055).timeout.connect(_hide_muzzle_flash)

func _hide_muzzle_flash() -> void:
    if is_instance_valid(muzzle_flash):
        muzzle_flash.visible = false
    if is_instance_valid(muzzle_light):
        muzzle_light.visible = false

func _play_recoil() -> void:
    if recoil_tween != null and recoil_tween.is_running():
        recoil_tween.kill()
    weapon_rig.position = base_rig_position + Vector3(0.0, 0.035, 0.105)
    weapon_rig.rotation = Vector3(deg_to_rad(-9.0), deg_to_rad(randf_range(-1.2, 1.2)), 0.0)
    recoil_tween = create_tween()
    recoil_tween.set_parallel(true)
    recoil_tween.tween_property(weapon_rig, "position", base_rig_position, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    recoil_tween.tween_property(weapon_rig, "rotation", base_rig_rotation, 0.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

func fire() -> void:
    var manager := get_tree().current_scene
    if not bool(manager.get("round_active")):
        return
    if not can_fire or reloading or (is_instance_valid(player) and player.get("is_dead")):
        return
    if ammo_in_magazine <= 0:
        SoundManager.play_sound("empty")
        reload_weapon()
        return

    ammo_in_magazine -= 1
    can_fire = false
    shot_count += 1
    bloom = minf(bloom + 0.22, 1.0)
    _update_hud()
    SoundManager.play_sound("gunshot")
    _play_muzzle_flash()
    _play_recoil()

    var movement_spread := 0.0
    if is_instance_valid(player):
        var speed := Vector2(player.velocity.x, player.velocity.z).length()
        movement_spread = clampf(speed / 8.0, 0.0, 1.0) * 0.009
        if not player.is_on_floor():
            movement_spread += 0.012
        if player.get("is_crouching"):
            movement_spread *= 0.55

    var aim_accuracy := lerpf(1.0, 0.32, aim_blend)
    movement_spread *= lerpf(1.0, 0.45, aim_blend)
    var spread := (base_spread + movement_spread + bloom * base_spread * 2.6) * aim_accuracy
    var direction := -camera.global_transform.basis.z
    direction += camera.global_transform.basis.x * randf_range(-spread, spread)
    direction += camera.global_transform.basis.y * randf_range(-spread, spread)
    direction = direction.normalized()

    var origin := camera.global_position
    var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * range_meters)
    query.exclude = [camera.get_parent().get_parent().get_rid()]
    var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)

    if not hit.is_empty():
        var collider: Object = hit.get("collider")
        if collider and collider.has_method("take_damage"):
            var shot_damage := damage
            var impact: Vector3 = hit.get("position", Vector3.ZERO)
            var is_headshot := false

            if collider.is_in_group("enemies"):
                var impact_height := impact.y - (collider as Node3D).global_position.y
                if impact_height >= 1.58:
                    shot_damage *= 2.5
                    is_headshot = true
                    print("HEADSHOT! Dano: ", shot_damage)

            collider.take_damage(shot_damage)
            _show_hit_marker(is_headshot)

    await get_tree().create_timer(fire_rate).timeout
    can_fire = true

func _update_crosshair() -> void:
    var manager := get_tree().current_scene
    var root := manager.get_node_or_null("HUD/CrosshairRoot")
    if root == null:
        return
    var speed := 0.0
    if is_instance_valid(player):
        speed = Vector2(player.velocity.x, player.velocity.z).length()
    var movement_gap := clampf(speed / 8.0, 0.0, 1.0) * 5.0
    var air_gap := 3.0 if is_instance_valid(player) and not player.is_on_floor() else 0.0
    var gap := 4.0 + movement_gap + air_gap + bloom * 5.0
    manager.call("_position_crosshair", gap)
    root.visible = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and bool(manager.get("round_active")) and not aiming

func _show_hit_marker(is_headshot: bool) -> void:
    if not is_instance_valid(hit_marker):
        return
    hit_marker.text = "✕"
    hit_marker.add_theme_color_override("font_color", Color(1.0, 0.68, 0.18) if is_headshot else Color(1.0, 0.28, 0.24))
    hit_marker.visible = true
    if is_instance_valid(crosshair):
        crosshair.visible = false
    await get_tree().create_timer(0.12).timeout
    if is_instance_valid(hit_marker):
        hit_marker.visible = false
    if is_instance_valid(crosshair):
        crosshair.visible = true

func reload_weapon() -> void:
    if reloading or ammo_in_magazine == magazine_size or reserve_ammo <= 0:
        return
    if is_instance_valid(player) and player.get("is_dead"):
        return

    reloading = true
    can_fire = false
    SoundManager.play_sound("reload")
    _update_hud()

    if reload_tween != null and reload_tween.is_running():
        reload_tween.kill()
    reload_tween = create_tween()
    reload_tween.tween_property(weapon_rig, "position", base_rig_position + Vector3(0.0, -0.2, 0.12), 0.28)
    reload_tween.parallel().tween_property(weapon_rig, "rotation", Vector3(deg_to_rad(22.0), 0.0, deg_to_rad(-8.0)), 0.28)
    reload_tween.tween_interval(0.72)
    reload_tween.tween_property(weapon_rig, "position", base_rig_position, 0.3)
    reload_tween.parallel().tween_property(weapon_rig, "rotation", base_rig_rotation, 0.3)

    await get_tree().create_timer(1.5).timeout
    if not is_inside_tree() or (is_instance_valid(player) and player.get("is_dead")):
        reloading = false
        return

    var needed := magazine_size - ammo_in_magazine
    var loaded: int = min(needed, reserve_ammo)
    ammo_in_magazine += loaded
    reserve_ammo -= loaded
    reloading = false
    can_fire = true
    _update_hud()

func equip_weapon(weapon_id: String) -> void:
    current_weapon = weapon_id
    match weapon_id:
        "PISTOLA":
            damage = 34.0
            fire_rate = 0.24
            range_meters = 65.0
            magazine_size = 15
            base_spread = 0.0032
            weapon_rig.scale = Vector3(0.76, 0.78, 0.72)
        "SMG":
            damage = 19.0
            fire_rate = 0.065
            range_meters = 75.0
            magazine_size = 35
            base_spread = 0.0038
            weapon_rig.scale = Vector3(0.92, 0.92, 0.88)
        "RIFLE":
            damage = 27.0
            fire_rate = 0.105
            range_meters = 120.0
            magazine_size = 30
            base_spread = 0.0015
            weapon_rig.scale = Vector3.ONE
        "SHOTGUN":
            damage = 72.0
            fire_rate = 0.82
            range_meters = 32.0
            magazine_size = 8
            base_spread = 0.012
            weapon_rig.scale = Vector3(1.12, 1.08, 0.92)
        "SNIPER":
            damage = 85.0
            fire_rate = 1.05
            range_meters = 220.0
            magazine_size = 5
            base_spread = 0.00035
            weapon_rig.scale = Vector3(0.92, 1.0, 1.22)
    ammo_in_magazine = magazine_size
    reserve_ammo = magazine_size * 3
    reloading = false
    can_fire = true
    _update_hud()

func body_sniper_damage() -> float:
    return 85.0

func _update_hud() -> void:
    if is_instance_valid(ammo_label):
        ammo_label.text = "%s  |  %d / %d%s" % [current_weapon, ammo_in_magazine, reserve_ammo, "  (RECARREGANDO)" if reloading else ""]

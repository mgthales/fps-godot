extends Node

const WeaponData := preload("res://scripts/weapons/weapon_data.gd")
const WeaponModels := preload("res://scripts/weapons/weapon_models.gd")
const WeaponEffects := preload("res://scripts/weapons/weapon_effects.gd")
const WeaponHud := preload("res://scripts/ui/weapon_hud.gd")

# O modelo é reduzido em torno da câmera: na tela fica idêntico, mas não
# atravessa paredes, pois fica dentro do raio de colisão do jogador.
const VIEW_SCALE := 0.35
const HEADSHOT_HEIGHT := 1.58
const HEADSHOT_MULTIPLIER := 2.5
const EQUIP_TIME := 0.32

var current_weapon := "RIFLE"
var stats: Dictionary
var magazine_size := 30
var ammo_in_magazine := 30
var reserve_ammo := 90
var reloading := false
var aiming := false

var _cooldown := 0.0
var _reload_time := 0.0
var _equip_time := 0.0
var _aim := 0.0            # 0 = quadril, 1 = mirando (linear)
var _bloom := 0.0
var _bob_time := 0.0
var _kick := 0.0           # recuo visual do modelo
var _sway := Vector2.ZERO
var _last_look := Vector2.ZERO
var _recoil_target := Vector2.ZERO
var _recoil := Vector2.ZERO
var _flash_time := 0.0
var _base_fov := 85.0

var _rig: Node3D
var _model: Dictionary
var _action_base := Vector3.ZERO
var _mag_base := Vector3.ZERO
var _muzzle_flash: Node3D
var _muzzle_light: OmniLight3D
var _hud: Control

@onready var camera: Camera3D = get_parent() as Camera3D
@onready var player: CharacterBody3D = camera.get_parent().get_parent() as CharacterBody3D
@onready var ammo_label: Label = get_tree().current_scene.get_node_or_null("HUD/Ammo")

func _ready() -> void:
	_base_fov = camera.fov
	_rig = camera.get_node("WeaponModel")
	_build_muzzle_flash()
	var layer := get_tree().current_scene.get_node_or_null("HUD")
	if layer:
		_hud = WeaponHud.new()
		_hud.name = "WeaponHud"
		layer.add_child.call_deferred(_hud)
		# A luneta fica por baixo dos textos do HUD.
		layer.move_child.call_deferred(_hud, 0)
	equip_weapon("RIFLE")

# ---------------------------------------------------------------- API usada pela partida

func equip_weapon(weapon_id: String) -> void:
	if not WeaponData.WEAPONS.has(weapon_id):
		return
	current_weapon = weapon_id
	stats = WeaponData.WEAPONS[weapon_id]
	magazine_size = stats.magazine

	if _model:
		_model.root.queue_free()
	_model = WeaponModels.build(weapon_id)
	_rig.add_child(_model.root)
	_action_base = _model.root.get_node("Action").position
	_mag_base = _model.root.get_node("Mag").position
	_muzzle_flash.position = _model.muzzle
	_muzzle_light.position = _model.muzzle
	refill()

# Carregador cheio e estado limpo (nova arma ou novo round).
func refill() -> void:
	ammo_in_magazine = magazine_size
	reserve_ammo = magazine_size * 3
	reloading = false
	_reload_time = 0.0
	_cooldown = 0.0
	_bloom = 0.0
	_aim = 0.0
	aiming = false
	_recoil = Vector2.ZERO
	_recoil_target = Vector2.ZERO
	_equip_time = EQUIP_TIME
	_update_hud()

func add_ammo(amount: int) -> void:
	reserve_ammo += amount
	_update_hud()

# ---------------------------------------------------------------- ciclo

func _process(delta: float) -> void:
	var dead: bool = player.get("is_dead")
	var active := bool(get_tree().current_scene.get("round_active")) and not dead
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED

	_cooldown = maxf(_cooldown - delta, 0.0)
	_equip_time = maxf(_equip_time - delta, 0.0)
	_update_reload(delta, dead)

	aiming = active and captured and not reloading and _equip_time <= 0.0 and Input.is_action_pressed("aim")
	_aim = move_toward(_aim, 1.0 if aiming else 0.0, delta / float(stats.ads_time))
	var blend := smoothstep(0.0, 1.0, _aim)

	camera.fov = lerpf(_base_fov, stats.ads_fov, blend)
	player.set("is_aiming", aiming)
	# Mantém a sensibilidade proporcional ao zoom.
	player.set("look_scale", tan(deg_to_rad(camera.fov) * 0.5) / tan(deg_to_rad(_base_fov) * 0.5))

	_bloom = move_toward(_bloom, 0.0, delta * (0.015 + _bloom * 4.0))
	_update_recoil(delta)

	if active and captured:
		var trigger := Input.is_action_pressed("fire") if stats.auto else Input.is_action_just_pressed("fire")
		if trigger:
			fire()
		if Input.is_action_just_pressed("reload"):
			reload_weapon()

	var scoped := bool(stats.get("scope", false)) and _aim > 0.9
	_rig.visible = not dead and not scoped
	_update_view_model(delta, blend)
	_update_muzzle_flash(delta)

	if is_instance_valid(_hud):
		_hud.visible_crosshair = active and captured
		_hud.spread = current_spread()
		_hud.camera_fov = camera.fov
		_hud.circle_style = int(stats.pellets) > 1
		_hud.ads_blend = blend
		_hud.scope_alpha = 1.0 if scoped else 0.0

# Meio-ângulo do cone de tiro neste instante (rad). A retícula usa o mesmo valor.
func current_spread() -> float:
	var blend := smoothstep(0.0, 1.0, _aim)
	var spread := lerpf(stats.hip, stats.ads, blend)
	var movement := clampf(Vector2(player.velocity.x, player.velocity.z).length() / 8.0, 0.0, 1.0) * 0.030
	if not player.is_on_floor():
		movement += 0.050
	spread += movement * lerpf(1.0, 0.4, blend)
	spread += _bloom * lerpf(1.0, 0.6, blend)
	if player.get("is_crouching"):
		spread *= 0.7
	return spread

func fire() -> void:
	if _cooldown > 0.0 or reloading or _equip_time > 0.0 or player.get("is_dead"):
		return
	if not bool(get_tree().current_scene.get("round_active")):
		return
	if ammo_in_magazine <= 0:
		_cooldown = 0.25
		SoundManager.play_sound("empty")
		reload_weapon()
		return

	ammo_in_magazine -= 1
	_cooldown = stats.fire_rate
	_update_hud()
	SoundManager.play_sound("gunshot", null, stats.sound_db)

	_cast_shots(current_spread())

	_bloom = minf(_bloom + float(stats.bloom), 0.05)
	var strength := lerpf(1.0, 0.7, _aim) * (0.8 if player.get("is_crouching") else 1.0)
	_recoil_target.x += deg_to_rad(stats.kick) * strength
	_recoil_target.y += deg_to_rad(randf_range(-stats.drift, stats.drift)) * strength
	_kick = 1.0
	_flash_time = 0.045
	_muzzle_flash.rotation.z = randf() * TAU

func _cast_shots(spread: float) -> void:
	var world := get_tree().current_scene
	var space := camera.get_world_3d().direct_space_state
	var origin := camera.global_position
	var view := camera.global_transform.basis
	var muzzle: Vector3 = _model.root.to_global(_model.muzzle)
	# Dano somado por alvo: os bagos da escopeta contam como um único acerto.
	var damage_by_target: Dictionary = {}
	var headshot := false

	for i in int(stats.pellets):
		var radius := tan(sqrt(randf()) * spread)
		var angle := randf() * TAU
		var direction := (-view.z + view.x * cos(angle) * radius + view.y * sin(angle) * radius).normalized()
		var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * float(stats.range))
		query.exclude = [player.get_rid()]
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			WeaponEffects.tracer(world, muzzle, origin + direction * float(stats.range))
			continue

		var point: Vector3 = hit.position
		var collider: Object = hit.collider
		var is_target := collider.has_method("take_damage")
		WeaponEffects.tracer(world, muzzle, point)
		WeaponEffects.impact(world, point, hit.normal, is_target)
		if not is_target or _is_ally(collider):
			continue

		var damage: float = stats.damage
		if point.y - (collider as Node3D).global_position.y >= HEADSHOT_HEIGHT:
			damage *= HEADSHOT_MULTIPLIER
			headshot = true
		damage_by_target[collider] = damage_by_target.get(collider, 0.0) + damage

	for target: Object in damage_by_target:
		target.take_damage(damage_by_target[target])
		if is_instance_valid(_hud):
			_hud.show_hit(headshot, bool(target.get("is_dead")))

func _is_ally(target: Object) -> bool:
	var team := "team_1" if player.is_in_group("team_1") else "team_2"
	return target is Node and (target as Node).is_in_group(team)

func reload_weapon() -> void:
	if reloading or ammo_in_magazine >= magazine_size or reserve_ammo <= 0 or player.get("is_dead"):
		return
	reloading = true
	_reload_time = 0.0
	SoundManager.play_sound("reload")
	_update_hud()

func _update_reload(delta: float, dead: bool) -> void:
	if not reloading:
		return
	if dead:
		reloading = false
		return
	_reload_time += delta
	if _reload_time < float(stats.reload):
		return
	var loaded := mini(magazine_size - ammo_in_magazine, reserve_ammo)
	ammo_in_magazine += loaded
	reserve_ammo -= loaded
	reloading = false
	_update_hud()

# ---------------------------------------------------------------- visual

func _update_recoil(delta: float) -> void:
	_recoil = _recoil.lerp(_recoil_target, 1.0 - exp(-28.0 * delta))
	_recoil_target = _recoil_target.lerp(Vector2.ZERO, 1.0 - exp(-7.0 * delta))
	camera.rotation.x = _recoil.x
	camera.rotation.y = _recoil.y

func _update_view_model(delta: float, blend: float) -> void:
	var free := 1.0 - blend

	# Atraso da arma ao girar a câmera.
	var look := Vector2(player.rotation.y, (camera.get_parent() as Node3D).rotation.x)
	var turn := Vector2(angle_difference(_last_look.x, look.x), look.y - _last_look.y)
	_last_look = look
	_sway = _sway.lerp((turn * 1.2).limit_length(0.07), 1.0 - exp(-10.0 * delta))

	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var moving := clampf(speed / 8.0, 0.0, 1.0) if player.is_on_floor() else 0.0
	_bob_time += delta * (13.0 if speed > 6.0 else 9.0)
	var bob := Vector3(sin(_bob_time) * 0.022, -absf(cos(_bob_time)) * 0.022, 0.0) * moving

	var eye_position := Vector3(0, -_model.sight.y, -float(stats.eye) - _model.sight.z)
	var position: Vector3 = (_model.hip as Vector3).lerp(eye_position, blend)
	position += bob * lerpf(1.0, 0.08, blend)
	position += Vector3(_sway.x, -_sway.y, 0.0) * lerpf(1.0, 0.1, blend)
	var rotation := Vector3(_sway.y * 0.8, _sway.x * 1.2, _sway.x * 1.5) * free

	_kick = move_toward(_kick, 0.0, delta * maxf(_kick * 12.0, 1.0))
	var heavy := 2.0 if float(stats.kick) > 3.0 else 1.0
	position.z += _kick * 0.07 * heavy
	position.y += _kick * 0.012 * free
	rotation.x += _kick * deg_to_rad(5.0) * heavy * lerpf(1.0, 0.15, blend)

	# Troca de arma e recarga abaixam o modelo.
	var lowered := _equip_time / EQUIP_TIME
	position.y -= lowered * 0.30
	rotation.x -= lowered * 0.6

	var mag: Node3D = _model.root.get_node("Mag")
	mag.position = _mag_base
	if reloading:
		var progress := clampf(_reload_time / float(stats.reload), 0.0, 1.0)
		var dip := smoothstep(0.0, 0.2, progress) * (1.0 - smoothstep(0.8, 1.0, progress))
		position += Vector3(-0.03, -0.12, 0.05) * dip
		rotation += Vector3(deg_to_rad(18.0), deg_to_rad(8.0), deg_to_rad(-22.0)) * dip
		# Carregador sai e o novo entra.
		var out := smoothstep(0.2, 0.4, progress) * (1.0 - smoothstep(0.55, 0.75, progress))
		mag.position = _mag_base + Vector3(0, -0.45 * out, 0)

	# Ferrolho / bomba.
	var action: Node3D = _model.root.get_node("Action")
	var cycle := 0.0
	var fire_rate: float = stats.fire_rate
	if _cooldown > 0.0:
		var progress := 1.0 - _cooldown / fire_rate
		if fire_rate > 0.5:
			cycle = sin(clampf((progress - 0.25) / 0.55, 0.0, 1.0) * PI) * 0.14
		else:
			cycle = sin(progress * PI) * 0.06
	action.position = _action_base + Vector3(0, 0, cycle)

	_rig.position = position * VIEW_SCALE
	_rig.rotation = rotation
	_rig.scale = Vector3.ONE * VIEW_SCALE

func _build_muzzle_flash() -> void:
	_muzzle_flash = Node3D.new()
	_muzzle_flash.name = "MuzzleFlash"
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color(1.0, 0.72, 0.25, 0.9)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for angle: float in [0.0, 60.0, 120.0]:
		var petal := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.24, 0.035, 0.004)
		petal.mesh = mesh
		petal.material_override = material
		petal.rotation_degrees.z = angle
		petal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_muzzle_flash.add_child(petal)
	_muzzle_flash.visible = false
	_rig.add_child(_muzzle_flash)

	_muzzle_light = OmniLight3D.new()
	_muzzle_light.light_color = Color(1.0, 0.62, 0.28)
	_muzzle_light.light_energy = 1.6
	_muzzle_light.omni_range = 5.0
	_muzzle_light.visible = false
	_rig.add_child(_muzzle_light)

func _update_muzzle_flash(delta: float) -> void:
	_muzzle_flash.visible = _flash_time > 0.0
	_muzzle_light.visible = _flash_time > 0.0
	_flash_time = maxf(_flash_time - delta, 0.0)

func _update_hud() -> void:
	if is_instance_valid(ammo_label):
		ammo_label.text = "%s  |  %d / %d%s" % [current_weapon, ammo_in_magazine, reserve_ammo, "  (RECARREGANDO)" if reloading else ""]

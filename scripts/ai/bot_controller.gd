extends CharacterBody3D

signal died(bot: Node)

enum BotState { PATROL, CHASE, ATTACK, SEEK_COVER, FLANK }

@export var team_id: int = 2
@export var max_health: float = 100.0
@export var move_speed: float = 3.2
@export var detection_range: float = 32.0
@export var attack_range: float = 22.0
@export var damage: float = 8.0
@export var fire_interval: float = 0.85
@export_enum("Fácil", "Médio", "Difícil") var difficulty: int = 1

var health: float
var is_dead := false
var player: CharacterBody3D
var fire_cooldown := 1.0
var strafe_direction := 1.0
var strafe_timer := 0.0
var state: BotState = BotState.PATROL
var state_timer := 0.0
var cover_cooldown := 0.0
var cover_target := Vector3.ZERO
var patrol_index := 0
var accuracy := 0.65
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var health_bar: MeshInstance3D

var cover_points: Array[Vector3] = [
    Vector3(-10.0, 0.0, -11.0), Vector3(-12.0, 0.0, 4.5),
    Vector3(-19.0, 0.0, -12.0), Vector3(11.0, 0.0, -11.0),
    Vector3(20.0, 0.0, -11.0), Vector3(10.0, 0.0, 5.0),
    Vector3(15.0, 0.0, 7.5), Vector3(-7.0, 0.0, 6.0),
    Vector3(7.0, 0.0, 9.0), Vector3(0.0, 0.0, 13.0)
]

var patrol_points: Array[Vector3] = [
    Vector3(-18.0, 0.0, -17.0), Vector3(-21.0, 0.0, 8.0),
    Vector3(-10.0, 0.0, 16.0), Vector3(0.0, 0.0, 17.0),
    Vector3(18.0, 0.0, 10.0), Vector3(21.0, 0.0, -4.0),
    Vector3(16.0, 0.0, -17.0), Vector3(0.0, 0.0, -18.0)
]

func _ready() -> void:
    health = max_health
    _apply_difficulty()
    _build_visual()
    add_to_group("team_%d" % team_id)
    add_to_group("bots")
    if team_id == 2:
        add_to_group("enemies")
    player = _find_target()
    patrol_index = randi_range(0, patrol_points.size() - 1)

func _find_target() -> CharacterBody3D:
    var opposing_team := 1 if team_id == 2 else 2
    var candidates := get_tree().get_nodes_in_group("team_%d" % opposing_team)
    var nearest: CharacterBody3D
    var nearest_distance := INF
    for candidate in candidates:
        if candidate == self or not candidate is CharacterBody3D:
            continue
        if candidate.has_method("get") and candidate.get("is_dead") == true:
            continue
        var distance := global_position.distance_squared_to(candidate.global_position)
        if distance < nearest_distance:
            nearest_distance = distance
            nearest = candidate as CharacterBody3D
    return nearest

func _apply_difficulty() -> void:
    match difficulty:
        0:
            move_speed = 2.7
            damage = 5.0
            fire_interval = 1.2
            accuracy = 0.38
        1:
            move_speed = 3.2
            damage = 8.0
            fire_interval = 0.85
            accuracy = 0.62
        2:
            move_speed = 3.7
            damage = 11.0
            fire_interval = 0.68
            accuracy = 0.82

func _physics_process(delta: float) -> void:
    if not is_instance_valid(player):
        player = _find_target()
        _apply_gravity(delta)
        move_and_slide()
        return

    fire_cooldown -= delta
    strafe_timer -= delta
    state_timer -= delta
    cover_cooldown = maxf(cover_cooldown - delta, 0.0)

    var to_player := player.global_position - global_position
    to_player.y = 0.0
    var distance := to_player.length()
    var sees_player := distance <= detection_range and _has_line_of_sight()

    if state == BotState.SEEK_COVER:
        _move_to_cover(delta)
        if global_position.distance_to(cover_target) < 1.4 or state_timer <= 0.0:
            state = BotState.ATTACK if sees_player else BotState.PATROL
            state_timer = 0.0
    elif sees_player:
        if distance <= attack_range:
            if state != BotState.FLANK and state != BotState.ATTACK:
                state = BotState.ATTACK
                state_timer = randf_range(2.0, 4.0)
            _fight_player(delta, to_player, distance)
        else:
            state = BotState.CHASE
            _move_toward_position(player.global_position, delta)
    else:
        if state == BotState.FLANK or state == BotState.CHASE or state == BotState.ATTACK:
            state = BotState.PATROL
        _patrol(delta)

    _apply_gravity(delta)
    move_and_slide()

func _fight_player(delta: float, to_player: Vector3, distance: float) -> void:
    if distance > 0.1:
        look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z), Vector3.UP)

    if strafe_timer <= 0.0:
        strafe_direction = -1.0 if randf() < 0.5 else 1.0
        strafe_timer = randf_range(1.0, 2.1)

    var move_direction := Vector3.ZERO
    if distance < 6.0:
        move_direction = -to_player.normalized()
    elif distance > attack_range * 0.9:
        move_direction = to_player.normalized()
    elif randf() < 0.72:
        move_direction = to_player.normalized().rotated(Vector3.UP, deg_to_rad(90.0) * strafe_direction) * 0.55

    velocity.x = move_direction.x * move_speed
    velocity.z = move_direction.z * move_speed

    if state_timer <= 0.0 and distance > 8.0:
        state = BotState.FLANK
        state_timer = randf_range(2.0, 3.5)
        strafe_direction = -1.0 if randf() < 0.5 else 1.0

    if state == BotState.FLANK:
        var flank_target := player.global_position + to_player.normalized().rotated(
            Vector3.UP, deg_to_rad(65.0) * strafe_direction
        ) * 7.0
        _move_toward_position(flank_target, delta)
        if state_timer <= 0.0:
            state = BotState.ATTACK
            state_timer = randf_range(1.5, 3.0)

    if distance <= attack_range and fire_cooldown <= 0.0:
        _try_shoot()
        fire_cooldown = fire_interval

func _patrol(delta: float) -> void:
    if patrol_points.is_empty():
        velocity.x = move_toward(velocity.x, 0.0, move_speed * delta * 2.0)
        velocity.z = move_toward(velocity.z, 0.0, move_speed * delta * 2.0)
        return

    var destination: Vector3 = patrol_points[patrol_index]
    if global_position.distance_to(destination) < 1.8:
        patrol_index = (patrol_index + 1) % patrol_points.size()
        destination = patrol_points[patrol_index]
    _move_toward_position(destination, delta)

func _move_toward_position(destination: Vector3, delta: float) -> void:
    var direction := destination - global_position
    direction.y = 0.0
    if direction.length() > 0.15:
        direction = direction.normalized()
        velocity.x = direction.x * move_speed
        velocity.z = direction.z * move_speed
        look_at(Vector3(destination.x, global_position.y, destination.z), Vector3.UP)
    else:
        velocity.x = move_toward(velocity.x, 0.0, move_speed * delta * 2.0)
        velocity.z = move_toward(velocity.z, 0.0, move_speed * delta * 2.0)

func _move_to_cover(delta: float) -> void:
    _move_toward_position(cover_target, delta)
    if is_instance_valid(player):
        look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z), Vector3.UP)

func _choose_cover() -> void:
    var best_score := INF
    var best_point := global_position
    for point in cover_points:
        var distance_from_bot := global_position.distance_to(point)
        var distance_from_player := player.global_position.distance_to(point)
        if distance_from_bot > 18.0 or distance_from_player < 5.0:
            continue
        var score := distance_from_bot - minf(distance_from_player, 20.0) * 0.18
        if score < best_score:
            best_score = score
            best_point = point
    if best_score < INF:
        cover_target = best_point
        state = BotState.SEEK_COVER
        state_timer = 4.0
        cover_cooldown = 5.0

func _has_line_of_sight() -> bool:
    if not is_instance_valid(player):
        return false
    var origin := global_position + Vector3.UP * 1.35
    var target := player.global_position + Vector3.UP * 1.2
    var query := PhysicsRayQueryParameters3D.create(origin, target)
    query.exclude = [get_rid()]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    return not hit.is_empty() and hit.get("collider") == player

func _try_shoot() -> void:
    if not is_instance_valid(player) or randf() > accuracy:
        return
    SoundManager.play_sound("enemy_fire", global_position + Vector3.UP * 1.3, -3.0)
    var origin := global_position + Vector3.UP * 1.35
    var target := player.global_position + Vector3.UP * 1.2
    var query := PhysicsRayQueryParameters3D.create(origin, target)
    query.exclude = [get_rid()]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty() and hit.get("collider") == player and player.has_method("take_damage"):
        player.take_damage(damage)

func take_damage(amount: float) -> void:
    health = maxf(health - amount, 0.0)
    _update_health_bar()
    if health <= 0.0:
        is_dead = true
        died.emit(self)
        queue_free()
        return
    if cover_cooldown <= 0.0 and is_instance_valid(player):
        _choose_cover()

func _apply_gravity(delta: float) -> void:
    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = 0.0

func _build_visual() -> void:
    # Materiais de uniforme tático, placas balísticas e detalhes.
    var uniform := _bot_material(Color(0.19, 0.23, 0.19), 0.0, 0.88)
    var armor := _bot_material(Color(0.075, 0.09, 0.085), 0.12, 0.62)
    var armor_edge := _bot_material(Color(0.27, 0.29, 0.25), 0.28, 0.55)
    var boots_material := _bot_material(Color(0.045, 0.05, 0.048), 0.0, 0.92)
    var skin := _bot_material(Color(0.43, 0.32, 0.24), 0.0, 0.9)
    var visor_material := _bot_material(Color(0.035, 0.12, 0.13), 0.45, 0.22)
    var team_material := _bot_material(Color(0.12, 0.42, 0.88) if team_id == 1 else Color(0.72, 0.19, 0.10), 0.05, 0.7)
    var weapon_material := _bot_material(Color(0.055, 0.065, 0.065), 0.55, 0.42)

    # Pernas, joelheiras e botas.
    _add_bot_box("LeftLeg", Vector3(0.24, 0.72, 0.28), Vector3(-0.16, 0.48, 0.015), uniform)
    _add_bot_box("RightLeg", Vector3(0.24, 0.72, 0.28), Vector3(0.16, 0.48, 0.015), uniform)
    _add_bot_box("LeftKneePad", Vector3(0.19, 0.19, 0.09), Vector3(-0.16, 0.63, -0.16), armor_edge)
    _add_bot_box("RightKneePad", Vector3(0.19, 0.19, 0.09), Vector3(0.16, 0.63, -0.16), armor_edge)
    _add_bot_box("LeftBoot", Vector3(0.27, 0.17, 0.39), Vector3(-0.16, 0.085, -0.055), boots_material)
    _add_bot_box("RightBoot", Vector3(0.27, 0.17, 0.39), Vector3(0.16, 0.085, -0.055), boots_material)

    # Tronco com colete modular.
    _add_bot_box("Torso", Vector3(0.62, 0.72, 0.34), Vector3(0, 1.25, 0.015), uniform)
    _add_bot_box("PlateCarrier", Vector3(0.57, 0.56, 0.13), Vector3(0, 1.29, -0.205), armor)
    _add_bot_box("ChestPlate", Vector3(0.38, 0.30, 0.045), Vector3(0, 1.39, -0.28), armor_edge)
    _add_bot_box("Belt", Vector3(0.64, 0.12, 0.37), Vector3(0, 0.91, 0.015), armor)
    _add_bot_box("LeftPouch", Vector3(0.15, 0.21, 0.13), Vector3(-0.22, 1.08, -0.27), armor_edge)
    _add_bot_box("RightPouch", Vector3(0.15, 0.21, 0.13), Vector3(0.22, 1.08, -0.27), armor_edge)
    _add_bot_box("Backpack", Vector3(0.43, 0.55, 0.20), Vector3(0, 1.34, 0.255), armor)

    # Ombros, braços, cotoveleiras e luvas.
    _add_bot_box("LeftShoulder", Vector3(0.27, 0.25, 0.32), Vector3(-0.43, 1.52, 0.0), armor)
    _add_bot_box("RightShoulder", Vector3(0.27, 0.25, 0.32), Vector3(0.43, 1.52, 0.0), armor)
    _add_bot_box("LeftArm", Vector3(0.20, 0.54, 0.23), Vector3(-0.47, 1.16, -0.015), uniform, Vector3(0, 0, deg_to_rad(-7.0)))
    _add_bot_box("RightArm", Vector3(0.20, 0.54, 0.23), Vector3(0.47, 1.16, -0.11), uniform, Vector3(deg_to_rad(-12.0), 0, deg_to_rad(7.0)))
    _add_bot_box("LeftElbow", Vector3(0.22, 0.18, 0.25), Vector3(-0.48, 1.0, -0.04), armor_edge)
    _add_bot_box("RightElbow", Vector3(0.22, 0.18, 0.25), Vector3(0.43, 1.0, -0.17), armor_edge)
    _add_bot_box("LeftGlove", Vector3(0.19, 0.16, 0.20), Vector3(-0.40, 0.88, -0.13), boots_material)
    _add_bot_box("RightGlove", Vector3(0.19, 0.16, 0.20), Vector3(0.31, 0.91, -0.35), boots_material)

    # Cabeça, capacete, viseira e identificação da equipe.
    _add_bot_sphere("Head", Vector3(0, 1.91, 0), 0.205, skin)
    _add_bot_sphere("Helmet", Vector3(0, 2.045, 0.015), 0.235, armor)
    _add_bot_box("HelmetFront", Vector3(0.31, 0.075, 0.20), Vector3(0, 2.02, -0.15), armor_edge)
    _add_bot_box("FaceShield", Vector3(0.27, 0.105, 0.035), Vector3(0, 1.94, -0.194), visor_material)
    _add_bot_box("TeamPatch", Vector3(0.13, 0.12, 0.035), Vector3(-0.315, 1.49, -0.015), team_material)
    # Identificação de equipe em áreas grandes e visíveis do uniforme.
    _add_bot_box("LeftTeamShoulder", Vector3(0.30, 0.12, 0.34), Vector3(-0.43, 1.62, -0.015), team_material)
    _add_bot_box("RightTeamShoulder", Vector3(0.30, 0.12, 0.34), Vector3(0.43, 1.62, -0.015), team_material)
    _add_bot_box("TeamChestStripe", Vector3(0.39, 0.10, 0.045), Vector3(0.0, 1.57, -0.286), team_material)

    # Nome da equipe flutuando acima da cabeça, sempre voltado para a câmera.
    var team_marker := Label3D.new()
    team_marker.name = "TeamMarker"
    team_marker.text = "ALIADO" if team_id == 1 else "INIMIGO"
    team_marker.position = Vector3(0.0, 2.72, 0.0)
    team_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    team_marker.no_depth_test = true
    team_marker.font_size = 48
    team_marker.outline_size = 12
    team_marker.modulate = Color(0.20, 0.62, 1.0) if team_id == 1 else Color(1.0, 0.22, 0.16)
    team_marker.pixel_size = 0.004
    add_child(team_marker)
    _add_bot_box("HelmetMark", Vector3(0.10, 0.045, 0.035), Vector3(0, 2.20, -0.08), team_material)

    # Rifle compacto visível nas mãos, apontado para a frente do bot (-Z).
    _add_bot_box("EnemyRifleBody", Vector3(0.14, 0.14, 0.58), Vector3(0.22, 1.13, -0.43), weapon_material)
    _add_bot_box("EnemyRifleHandguard", Vector3(0.12, 0.12, 0.32), Vector3(0.22, 1.13, -0.78), armor_edge)
    _add_bot_box("EnemyRifleStock", Vector3(0.12, 0.13, 0.22), Vector3(0.22, 1.13, -0.08), armor)
    _add_bot_box("EnemyRifleMagazine", Vector3(0.11, 0.25, 0.13), Vector3(0.22, 0.94, -0.39), armor)
    _add_bot_box("EnemyRifleSight", Vector3(0.08, 0.08, 0.09), Vector3(0.22, 1.23, -0.43), team_material)

    # Mantém a cápsula de colisão independente do visual.
    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    shape.radius = 0.38
    shape.height = 2.1
    collision.shape = shape
    collision.position.y = 1.0
    add_child(collision)

    var bar_back := MeshInstance3D.new()
    var back_mesh := BoxMesh.new()
    back_mesh.size = Vector3(0.9, 0.09, 0.06)
    bar_back.mesh = back_mesh
    bar_back.position = Vector3(0, 2.35, 0)
    var back_material := _bot_material(Color(0.035, 0.035, 0.035), 0.0, 0.9)
    bar_back.material_override = back_material
    add_child(bar_back)

    health_bar = MeshInstance3D.new()
    var bar_mesh := BoxMesh.new()
    bar_mesh.size = Vector3(0.86, 0.055, 0.07)
    health_bar.mesh = bar_mesh
    health_bar.position = Vector3(0, 2.35, -0.01)
    var health_material := _bot_material(Color(0.2, 0.85, 0.28), 0.0, 0.8)
    health_bar.material_override = health_material
    add_child(health_bar)

func _bot_material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = metallic
    material.roughness = roughness
    return material

func _add_bot_box(part_name: String, dimensions: Vector3, local_position: Vector3, material: Material, local_rotation: Vector3 = Vector3.ZERO) -> void:
    var part := MeshInstance3D.new()
    part.name = part_name
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    part.mesh = mesh
    part.position = local_position
    part.rotation = local_rotation
    part.material_override = material
    add_child(part)

func _add_bot_sphere(part_name: String, local_position: Vector3, radius: float, material: Material) -> void:
    var part := MeshInstance3D.new()
    part.name = part_name
    var mesh := SphereMesh.new()
    mesh.radius = radius
    mesh.height = radius * 2.0
    part.mesh = mesh
    part.position = local_position
    part.material_override = material
    add_child(part)

func _update_health_bar() -> void:
    if is_instance_valid(health_bar):
        var ratio := health / max_health
        health_bar.scale.x = maxf(ratio, 0.01)
        health_bar.position.x = -(1.0 - ratio) * 0.43

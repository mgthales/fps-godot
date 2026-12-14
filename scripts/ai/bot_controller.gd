extends CharacterBody3D

signal died(bot: Node)

enum BotState { PATROL, CHASE, ATTACK, SEEK_COVER, FLANK }

@export var max_health: float = 100.0
@export var move_speed: float = 3.2
@export var detection_range: float = 32.0
@export var attack_range: float = 22.0
@export var damage: float = 8.0
@export var fire_interval: float = 0.85
@export_enum("Fácil", "Médio", "Difícil") var difficulty: int = 1

var health: float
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

# Pontos posicionados junto às coberturas existentes no mapa.
var cover_points: Array[Vector3] = [
    Vector3(-10.0, 0.0, -11.0),
    Vector3(-12.0, 0.0, 4.5),
    Vector3(-19.0, 0.0, -12.0),
    Vector3(11.0, 0.0, -11.0),
    Vector3(20.0, 0.0, -11.0),
    Vector3(10.0, 0.0, 5.0),
    Vector3(15.0, 0.0, 7.5),
    Vector3(-7.0, 0.0, 6.0),
    Vector3(7.0, 0.0, 9.0),
    Vector3(0.0, 0.0, 13.0)
]

var patrol_points: Array[Vector3] = [
    Vector3(-18.0, 0.0, -17.0),
    Vector3(-21.0, 0.0, 8.0),
    Vector3(-10.0, 0.0, 16.0),
    Vector3(0.0, 0.0, 17.0),
    Vector3(18.0, 0.0, 10.0),
    Vector3(21.0, 0.0, -4.0),
    Vector3(16.0, 0.0, -17.0),
    Vector3(0.0, 0.0, -18.0)
]

func _ready() -> void:
    health = max_health
    _apply_difficulty()
    _build_visual()
    player = get_tree().get_first_node_in_group("player") as CharacterBody3D
    add_to_group("enemies")
    patrol_index = randi_range(0, patrol_points.size() - 1)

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
        player = get_tree().get_first_node_in_group("player") as CharacterBody3D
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

    # Alterna entre manter posição e deslocar lateralmente para dificultar a mira.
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

    # Em alguns ciclos tenta contornar a posição do jogador.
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
        died.emit(self)
        queue_free()
        return

    # Ao ser atingido, procura uma cobertura próxima antes de voltar ao combate.
    if cover_cooldown <= 0.0 and is_instance_valid(player):
        _choose_cover()

func _apply_gravity(delta: float) -> void:
    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = 0.0

func _build_visual() -> void:
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.38
    capsule.height = 1.65
    var body_mesh := MeshInstance3D.new()
    body_mesh.mesh = capsule
    body_mesh.position.y = 0.9
    var uniform := StandardMaterial3D.new()
    uniform.albedo_color = Color(0.48, 0.16, 0.12)
    uniform.roughness = 0.82
    body_mesh.material_override = uniform
    add_child(body_mesh)

    var head := MeshInstance3D.new()
    var head_mesh := SphereMesh.new()
    head_mesh.radius = 0.23
    head_mesh.height = 0.46
    head.mesh = head_mesh
    head.position = Vector3(0, 1.82, 0)
    head.material_override = uniform
    add_child(head)

    var weapon := MeshInstance3D.new()
    var weapon_mesh := BoxMesh.new()
    weapon_mesh.size = Vector3(0.16, 0.16, 0.75)
    weapon.mesh = weapon_mesh
    weapon.position = Vector3(0.32, 1.25, -0.35)
    var weapon_material := StandardMaterial3D.new()
    weapon_material.albedo_color = Color(0.08, 0.09, 0.1)
    weapon.material_override = weapon_material
    add_child(weapon)

    var collision := CollisionShape3D.new()
    var shape := CapsuleShape3D.new()
    # A hitbox cobre também a cabeça visível do bot.
    # Antes terminava em Y=1.8, enquanto a cabeça chegava a Y=2.05.
    shape.radius = 0.38
    shape.height = 2.1
    collision.shape = shape
    collision.position.y = 1.0
    add_child(collision)

    var bar_back := MeshInstance3D.new()
    var back_mesh := BoxMesh.new()
    back_mesh.size = Vector3(0.9, 0.09, 0.06)
    bar_back.mesh = back_mesh
    bar_back.position = Vector3(0, 2.15, 0)
    var back_material := StandardMaterial3D.new()
    back_material.albedo_color = Color(0.12, 0.12, 0.12)
    bar_back.material_override = back_material
    add_child(bar_back)

    health_bar = MeshInstance3D.new()
    var bar_mesh := BoxMesh.new()
    bar_mesh.size = Vector3(0.86, 0.055, 0.07)
    health_bar.mesh = bar_mesh
    health_bar.position = Vector3(0, 2.15, -0.01)
    var health_material := StandardMaterial3D.new()
    health_material.albedo_color = Color(0.2, 0.85, 0.28)
    health_bar.material_override = health_material
    add_child(health_bar)

func _update_health_bar() -> void:
    if is_instance_valid(health_bar):
        var ratio := health / max_health
        health_bar.scale.x = maxf(ratio, 0.01)
        health_bar.position.x = -(1.0 - ratio) * 0.43

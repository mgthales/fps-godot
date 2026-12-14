extends CharacterBody3D

@export var max_health: float = 100.0
@export var move_speed: float = 3.2
@export var detection_range: float = 32.0
@export var attack_range: float = 22.0
@export var damage: float = 8.0
@export var fire_interval: float = 0.85

var health: float
var player: CharacterBody3D
var fire_cooldown := 1.0
var strafe_direction := 1.0
var strafe_timer := 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var body_mesh: MeshInstance3D
var health_bar: MeshInstance3D

func _ready() -> void:
    health = max_health
    _build_visual()
    player = get_tree().get_first_node_in_group("player") as CharacterBody3D
    add_to_group("enemies")

func _physics_process(delta: float) -> void:
    if not is_instance_valid(player):
        player = get_tree().get_first_node_in_group("player") as CharacterBody3D
        return

    fire_cooldown -= delta
    strafe_timer -= delta
    if strafe_timer <= 0.0:
        strafe_direction = -1.0 if randf() < 0.5 else 1.0
        strafe_timer = randf_range(1.2, 2.5)

    var to_player := player.global_position - global_position
    to_player.y = 0.0
    var distance := to_player.length()

    if distance <= detection_range:
        var desired_direction := to_player.normalized()
        var move_direction := Vector3.ZERO
        if distance > attack_range * 0.72:
            move_direction = desired_direction
        elif distance < 7.0:
            move_direction = -desired_direction
        else:
            move_direction = desired_direction.rotated(Vector3.UP, deg_to_rad(90.0) * strafe_direction) * 0.65

        velocity.x = move_direction.x * move_speed
        velocity.z = move_direction.z * move_speed
        if distance > 0.1:
            look_at(Vector3(player.global_position.x, global_position.y, player.global_position.z), Vector3.UP)

        if distance <= attack_range and fire_cooldown <= 0.0:
            _try_shoot()
            fire_cooldown = fire_interval
    else:
        velocity.x = move_toward(velocity.x, 0.0, move_speed * delta * 2.0)
        velocity.z = move_toward(velocity.z, 0.0, move_speed * delta * 2.0)

    if not is_on_floor():
        velocity.y -= gravity * delta
    else:
        velocity.y = 0.0
    move_and_slide()

func _try_shoot() -> void:
    var origin := global_position + Vector3.UP * 1.35
    var target := player.global_position + Vector3.UP * 1.35
    var query := PhysicsRayQueryParameters3D.create(origin, target)
    query.exclude = [get_rid()]
    var hit := get_world_3d().direct_space_state.intersect_ray(query)
    if not hit.is_empty() and hit.get("collider") == player:
        player.take_damage(damage)

func take_damage(amount: float) -> void:
    health = maxf(health - amount, 0.0)
    _update_health_bar()
    if health <= 0.0:
        queue_free()

func _build_visual() -> void:
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.38
    capsule.height = 1.65
    body_mesh = MeshInstance3D.new()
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
    shape.radius = 0.38
    shape.height = 1.8
    collision.shape = shape
    collision.position.y = 0.9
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

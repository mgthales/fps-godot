extends CharacterBody3D

@export var walk_speed: float = 5.2
@export var sprint_speed: float = 8.0
@export var crouch_speed: float = 2.8
@export var jump_velocity: float = 7.0
@export var mouse_sensitivity: float = 0.0022
@export var acceleration: float = 18.0
@export var max_health: float = 100.0
var armor: float = 0.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var health_label: Label = get_tree().current_scene.get_node_or_null("HUD/Health")

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var is_crouching := false
var is_aiming := false
var look_scale := 1.0 # ajustado pela arma conforme o zoom
var standing_head_height := 1.62
var crouching_head_height := 1.05
var health: float
var is_dead := false
var footstep_timer := 0.0
var damage_overlay: ColorRect
var damage_tween: Tween

func _ready() -> void:
    health = max_health
    add_to_group("player")
    add_to_group("team_1")
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    _create_damage_overlay()
    _update_health_hud()

func _unhandled_input(event: InputEvent) -> void:
    if is_dead:
        return

    if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotate_y(-event.relative.x * mouse_sensitivity * look_scale)
        head.rotate_x(-event.relative.y * mouse_sensitivity * look_scale)
        head.rotation.x = clamp(head.rotation.x, deg_to_rad(-88), deg_to_rad(88))

    if event.is_action_pressed("pause"):
        Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED

    if event is InputEventMouseButton and event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not _shop_is_open():
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _physics_process(delta: float) -> void:
    if is_dead:
        velocity = Vector3.ZERO
        return

    if not is_on_floor():
        velocity.y -= gravity * delta
    elif Input.is_action_just_pressed("jump") and not is_crouching:
        velocity.y = jump_velocity
        SoundManager.play_sound("jump")

    is_crouching = Input.is_action_pressed("crouch")
    head.position.y = move_toward(head.position.y, crouching_head_height if is_crouching else standing_head_height, 5.0 * delta)

    var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
    var target_speed := crouch_speed if is_crouching else (sprint_speed if Input.is_action_pressed("sprint") else walk_speed)
    if is_aiming:
        target_speed = minf(target_speed, walk_speed * 0.6)

    if direction:
        velocity.x = move_toward(velocity.x, direction.x * target_speed, acceleration * delta)
        velocity.z = move_toward(velocity.z, direction.z * target_speed, acceleration * delta)
    else:
        velocity.x = move_toward(velocity.x, 0.0, acceleration * delta)
        velocity.z = move_toward(velocity.z, 0.0, acceleration * delta)

    move_and_slide()

    var horizontal_speed := Vector2(velocity.x, velocity.z).length()
    if is_on_floor() and horizontal_speed > 0.8:
        footstep_timer -= delta
        if footstep_timer <= 0.0:
            SoundManager.play_sound("footstep", global_position, -8.0)
            footstep_timer = 0.34 if Input.is_action_pressed("sprint") else 0.48
    else:
        footstep_timer = 0.0

func _shop_is_open() -> bool:
    var shop := get_tree().current_scene.get_node_or_null("HUD/BuyMenu") as Control
    return shop != null and shop.visible

func take_damage(amount: float) -> void:
    if is_dead or amount <= 0.0:
        return

    var absorbed := minf(armor, amount * 0.5)
    armor -= absorbed
    health = maxf(health - (amount - absorbed), 0.0)
    SoundManager.play_sound("hit")
    _play_damage_feedback()
    _update_health_hud()

    if health <= 0.0:
        _die()

func _create_damage_overlay() -> void:
    var hud := get_tree().current_scene.get_node_or_null("HUD") as CanvasLayer
    if hud == null:
        return

    damage_overlay = ColorRect.new()
    damage_overlay.name = "DamageFeedback"
    damage_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    damage_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
    damage_overlay.color = Color(0.85, 0.015, 0.025, 0.0)
    damage_overlay.z_index = 100
    hud.add_child(damage_overlay)

func _play_damage_feedback() -> void:
    if not is_instance_valid(damage_overlay):
        return

    if damage_tween and damage_tween.is_running():
        damage_tween.kill()

    damage_overlay.color = Color(0.85, 0.015, 0.025, 0.34)
    damage_tween = create_tween()
    damage_tween.tween_property(
        damage_overlay,
        "color",
        Color(0.85, 0.015, 0.025, 0.0),
        0.42
    ).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _die() -> void:
    if is_dead:
        return
    is_dead = true
    velocity = Vector3.ZERO
    var manager := get_tree().current_scene
    if manager.has_method("on_player_eliminated"):
        manager.call("on_player_eliminated")
    SoundManager.play_sound("death")
    if is_instance_valid(health_label):
        health_label.text = "VOCÊ FOI ELIMINADO\nAguarde o próximo round"
        health_label.add_theme_color_override("font_color", Color(1.0, 0.22, 0.18))
        health_label.add_theme_font_size_override("font_size", 28)

func _update_health_hud() -> void:
    if is_instance_valid(health_label):
        health_label.text = "VIDA  %d / %d" % [int(health), int(max_health)]
        health_label.add_theme_color_override("font_color", Color(0.35, 1.0, 0.4))
        health_label.add_theme_font_size_override("font_size", 22)

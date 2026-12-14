extends Node

@export var magazine_size: int = 30
@export var reserve_ammo: int = 90
@export var damage: float = 25.0
@export var fire_rate: float = 0.11
@export var range_meters: float = 120.0

var ammo_in_magazine: int
var can_fire := true
var reloading := false

@onready var camera: Camera3D = get_parent() as Camera3D
@onready var ammo_label: Label = get_tree().current_scene.get_node_or_null("HUD/Ammo")
@onready var player: CharacterBody3D = camera.get_parent().get_parent() as CharacterBody3D

func _ready() -> void:
    ammo_in_magazine = magazine_size
    _update_hud()

func _process(_delta: float) -> void:
    if is_instance_valid(player) and player.get("is_dead"):
        return

    if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_action_pressed("fire"):
        fire()
    if Input.is_action_just_pressed("reload"):
        reload_weapon()

func fire() -> void:
    if not can_fire or reloading or (is_instance_valid(player) and player.get("is_dead")):
        return
    if ammo_in_magazine <= 0:
        SoundManager.play_sound("empty")
        reload_weapon()
        return

    ammo_in_magazine -= 1
    can_fire = false
    _update_hud()
    SoundManager.play_sound("gunshot")

    var origin := camera.global_position
    var direction := -camera.global_transform.basis.z
    var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * range_meters)
    query.exclude = [camera.get_parent().get_parent().get_rid()]
    var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)

    if not hit.is_empty():
        var collider: Object = hit.get("collider")
        if collider and collider.has_method("take_damage"):
            var shot_damage := damage
            var impact: Vector3 = hit.get("position", Vector3.ZERO)

            if collider.is_in_group("enemies"):
                var impact_height := impact.y - (collider as Node3D).global_position.y
                if impact_height >= 1.58:
                    shot_damage *= 2.5
                    print("HEADSHOT! Dano: ", shot_damage)

            collider.take_damage(shot_damage)

    await get_tree().create_timer(fire_rate).timeout
    can_fire = true

func reload_weapon() -> void:
    if reloading or ammo_in_magazine == magazine_size or reserve_ammo <= 0:
        return
    if is_instance_valid(player) and player.get("is_dead"):
        return

    reloading = true
    SoundManager.play_sound("reload")
    _update_hud()
    await get_tree().create_timer(1.5).timeout
    if not is_inside_tree() or (is_instance_valid(player) and player.get("is_dead")):
        reloading = false
        return

    var needed := magazine_size - ammo_in_magazine
    var loaded: int = min(needed, reserve_ammo)
    ammo_in_magazine += loaded
    reserve_ammo -= loaded
    reloading = false
    _update_hud()

func _update_hud() -> void:
    if is_instance_valid(ammo_label):
        ammo_label.text = "MUNIÇÃO  %d / %d%s" % [ammo_in_magazine, reserve_ammo, "  (RECARREGANDO)" if reloading else ""]

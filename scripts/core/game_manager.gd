extends Node3D

func _ready() -> void:
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    _build_training_arena()

func _build_training_arena() -> void:
    _add_box("Ground", Vector3(42, 0.5, 42), Vector3(0, -0.25, 0), Color(0.19, 0.21, 0.22))
    _add_box("LeftBoundary", Vector3(1, 3, 24), Vector3(-12, 1.5, -4), Color(0.31, 0.32, 0.33))
    _add_box("RightBoundary", Vector3(1, 3, 24), Vector3(12, 1.5, -4), Color(0.31, 0.32, 0.33))
    _add_box("BackBoundary", Vector3(24, 3, 1), Vector3(0, 1.5, -16), Color(0.31, 0.32, 0.33))
    _add_box("CoverA", Vector3(3, 1.6, 1), Vector3(-5, 0.8, 4), Color(0.38, 0.34, 0.28))
    _add_box("CoverB", Vector3(1, 1.6, 4), Vector3(5, 0.8, 0), Color(0.38, 0.34, 0.28))
    _add_box("CenterBlock", Vector3(4, 2.2, 2), Vector3(0, 1.1, -7), Color(0.28, 0.31, 0.34))
    _add_box("SideCrateA", Vector3(1.5, 1.2, 1.5), Vector3(-8, 0.6, -8), Color(0.42, 0.32, 0.22))
    _add_box("SideCrateB", Vector3(1.5, 1.2, 1.5), Vector3(8, 0.6, -5), Color(0.42, 0.32, 0.22))

func _add_box(box_name: String, box_size: Vector3, box_position: Vector3, box_color: Color) -> void:
    var body := StaticBody3D.new()
    body.name = box_name
    body.position = box_position

    var mesh_instance := MeshInstance3D.new()
    var box_mesh := BoxMesh.new()
    box_mesh.size = box_size
    mesh_instance.mesh = box_mesh

    var material := StandardMaterial3D.new()
    material.albedo_color = box_color
    material.roughness = 0.88
    mesh_instance.material_override = material
    body.add_child(mesh_instance)

    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = box_size
    collision.shape = shape
    body.add_child(collision)

    add_child(body)

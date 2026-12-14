extends RefCounted

# Traçantes e marcas de impacto. Os nós se removem sozinhos.

static func tracer(world: Node, from: Vector3, to: Vector3) -> void:
	var length := from.distance_to(to)
	if length < 2.0:
		return
	var direction := (to - from) / length
	var node := _unshaded_box(Vector3(0.012, 0.012, minf(length, 7.0)), Color(1.0, 0.82, 0.45, 0.75))
	world.add_child(node)
	var up := Vector3.UP if absf(direction.y) < 0.98 else Vector3.RIGHT
	var half := minf(length, 7.0) * 0.5
	node.look_at_from_position(from + direction * half, to, up)
	var tween := node.create_tween()
	tween.tween_property(node, "global_position", to - direction * half, clampf(length / 300.0, 0.02, 0.12))
	tween.tween_callback(node.queue_free)

static func impact(world: Node, position: Vector3, normal: Vector3, on_target: bool) -> void:
	var spark := _unshaded_box(Vector3.ONE * (0.09 if on_target else 0.06), Color(0.85, 0.05, 0.05) if on_target else Color(1.0, 0.75, 0.3))
	world.add_child(spark)
	spark.global_position = position + normal * 0.04
	var flash := spark.create_tween()
	flash.tween_property(spark, "scale", Vector3.ONE * 0.1, 0.14)
	flash.tween_callback(spark.queue_free)

	if on_target:
		return
	var hole := _unshaded_box(Vector3(0.055, 0.055, 0.055), Color(0.03, 0.03, 0.03))
	world.add_child(hole)
	hole.global_position = position - normal * 0.022
	var fade := hole.create_tween()
	fade.tween_interval(5.0)
	fade.tween_callback(hole.queue_free)

static func _unshaded_box(size: Vector3, color: Color) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

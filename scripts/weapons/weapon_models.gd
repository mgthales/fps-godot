extends RefCounted

# Modelos das armas em primeira pessoa, montados por código.
# Convenção: -Z é a frente. "sight" é o ponto que fica no centro da tela ao mirar,
# por isso toda peça de mira deve ter o topo (ou o ponto) exatamente nesse Y.

static var _materials: Dictionary = {}

static func build(weapon_id: String) -> Dictionary:
	var root := Node3D.new()
	root.name = weapon_id
	var info: Dictionary
	match weapon_id:
		"PISTOLA":
			info = _pistol(root)
		"SMG":
			info = _smg(root)
		"SHOTGUN":
			info = _shotgun(root)
		"SNIPER":
			info = _sniper(root)
		_:
			info = _rifle(root)
	info["root"] = root
	return info

# ---------------------------------------------------------------- armas

static func _pistol(r: Node3D) -> Dictionary:
	var action := _group(r, "Action")
	_box(action, Vector3(0.11, 0.095, 0.46), Vector3(0, 0.045, -0.06), "steel")
	_box(action, Vector3(0.114, 0.012, 0.40), Vector3(0, 0.02, -0.07), "gunmetal")
	for i in 4:
		_box(action, Vector3(0.116, 0.07, 0.012), Vector3(0, 0.05, 0.08 + i * 0.022), "black")
	_box(action, Vector3(0.012, 0.035, 0.02), Vector3(0, 0.110, -0.27), "black")
	_box(action, Vector3(0.006, 0.006, 0.004), Vector3(0, 0.122, -0.258), "green_dot")
	for side: float in [-1.0, 1.0]:
		_box(action, Vector3(0.026, 0.038, 0.025), Vector3(side * 0.026, 0.1085, 0.15), "black")
		_box(action, Vector3(0.006, 0.006, 0.004), Vector3(side * 0.024, 0.120, 0.164), "green_dot")
	_box(r, Vector3(0.10, 0.06, 0.42), Vector3(0, -0.03, -0.05), "polymer")
	_cyl(r, 0.024, 0.05, Vector3(0, 0.045, -0.31), "black")
	_box(r, Vector3(0.095, 0.26, 0.13), Vector3(0, -0.16, 0.10), "polymer", Vector3(-14, 0, 0))
	_box(r, Vector3(0.022, 0.012, 0.16), Vector3(0, -0.135, -0.06), "black")
	_box(r, Vector3(0.022, 0.08, 0.012), Vector3(0, -0.095, -0.14), "black")
	_box(r, Vector3(0.016, 0.05, 0.016), Vector3(0, -0.085, -0.02), "steel", Vector3(15, 0, 0))
	var mag := _group(r, "Mag")
	_box(mag, Vector3(0.082, 0.05, 0.14), Vector3(0, -0.30, 0.135), "black", Vector3(-14, 0, 0))
	_hand(r, Vector3(0.015, -0.17, 0.12), Vector3(0.20, -0.42, 0.62))
	_hand(r, Vector3(-0.055, -0.20, 0.08), Vector3(-0.34, -0.45, 0.55))
	return {"sight": Vector3(0, 0.1275, 0.15), "muzzle": Vector3(0, 0.045, -0.35), "hip": Vector3(0.27, -0.27, -0.82)}

static func _smg(r: Node3D) -> Dictionary:
	_box(r, Vector3(0.15, 0.15, 0.50), Vector3(0, 0, -0.04), "gunmetal")
	_box(r, Vector3(0.09, 0.025, 0.46), Vector3(0, 0.0875, -0.05), "black")
	_box(r, Vector3(0.14, 0.12, 0.20), Vector3(0, -0.005, -0.39), "polymer")
	for i in 3:
		_box(r, Vector3(0.146, 0.022, 0.028), Vector3(0, 0.0, -0.33 - i * 0.055), "black")
	_cyl(r, 0.028, 0.16, Vector3(0, 0.01, -0.56), "black")
	_cyl(r, 0.048, 0.20, Vector3(0, 0.01, -0.72), "polymer")
	_box(r, Vector3(0.09, 0.22, 0.11), Vector3(0, -0.17, 0.12), "polymer", Vector3(-12, 0, 0))
	var mag := _group(r, "Mag")
	_box(mag, Vector3(0.07, 0.34, 0.10), Vector3(0, -0.23, -0.14), "black")
	_box(mag, Vector3(0.078, 0.03, 0.108), Vector3(0, -0.41, -0.14), "accent")
	var action := _group(r, "Action")
	_box(action, Vector3(0.05, 0.025, 0.05), Vector3(0.095, 0.035, -0.10), "steel")
	_box(r, Vector3(0.025, 0.025, 0.18), Vector3(-0.05, 0.03, 0.29), "black")
	_box(r, Vector3(0.025, 0.025, 0.18), Vector3(0.05, 0.03, 0.29), "black")
	_box(r, Vector3(0.13, 0.16, 0.035), Vector3(0, -0.02, 0.39), "polymer")
	_reflex(r, Vector3(0, 0.185, -0.02), Vector2(0.11, 0.09), "green_dot")
	_hand(r, Vector3(0.015, -0.17, 0.14), Vector3(0.22, -0.42, 0.66))
	_hand(r, Vector3(-0.03, -0.09, -0.39), Vector3(-0.44, -0.40, 0.22))
	return {"sight": Vector3(0, 0.185, -0.02), "muzzle": Vector3(0, 0.01, -0.83), "hip": Vector3(0.30, -0.31, -0.92)}

static func _rifle(r: Node3D) -> Dictionary:
	_box(r, Vector3(0.14, 0.14, 0.46), Vector3(0, 0, 0), "gunmetal")
	_box(r, Vector3(0.085, 0.025, 0.46), Vector3(0, 0.0825, 0), "black")
	_box(r, Vector3(0.006, 0.06, 0.14), Vector3(0.072, 0.01, -0.03), "black")
	_box(r, Vector3(0.135, 0.125, 0.44), Vector3(0, 0.005, -0.45), "tan")
	for i in 5:
		_box(r, Vector3(0.141, 0.028, 0.035), Vector3(0, 0.005, -0.31 - i * 0.072), "black")
	_box(r, Vector3(0.07, 0.02, 0.44), Vector3(0, 0.0775, -0.45), "black")
	_cyl(r, 0.027, 0.30, Vector3(0, 0.01, -0.80), "black")
	_cyl(r, 0.042, 0.12, Vector3(0, 0.01, -0.99), "steel")
	_box(r, Vector3(0.022, 0.09, 0.03), Vector3(0, 0.075, -0.70), "black")
	_box(r, Vector3(0.09, 0.22, 0.11), Vector3(0, -0.165, 0.17), "polymer", Vector3(-14, 0, 0))
	_box(r, Vector3(0.022, 0.012, 0.14), Vector3(0, -0.13, 0.07), "black")
	_box(r, Vector3(0.09, 0.09, 0.22), Vector3(0, -0.005, 0.33), "gunmetal")
	_box(r, Vector3(0.11, 0.17, 0.22), Vector3(0, -0.035, 0.52), "tan")
	_box(r, Vector3(0.115, 0.19, 0.035), Vector3(0, -0.035, 0.645), "black")
	var mag := _group(r, "Mag")
	_box(mag, Vector3(0.08, 0.16, 0.13), Vector3(0, -0.14, -0.10), "black", Vector3(8, 0, 0))
	_box(mag, Vector3(0.08, 0.15, 0.13), Vector3(0, -0.27, -0.135), "black", Vector3(20, 0, 0))
	var action := _group(r, "Action")
	_box(action, Vector3(0.05, 0.025, 0.06), Vector3(0.09, 0.03, 0.08), "steel")
	_reflex(r, Vector3(0, 0.19, -0.04), Vector2(0.12, 0.10), "red_dot")
	_hand(r, Vector3(0.015, -0.17, 0.19), Vector3(0.22, -0.42, 0.72))
	_hand(r, Vector3(-0.03, -0.09, -0.46), Vector3(-0.46, -0.40, 0.18))
	return {"sight": Vector3(0, 0.19, -0.04), "muzzle": Vector3(0, 0.01, -1.06), "hip": Vector3(0.30, -0.31, -0.86)}

static func _shotgun(r: Node3D) -> Dictionary:
	_box(r, Vector3(0.14, 0.15, 0.40), Vector3(0, 0, 0.02), "gunmetal")
	_box(r, Vector3(0.006, 0.055, 0.16), Vector3(0.072, 0.02, 0.0), "steel")
	_cyl(r, 0.038, 0.82, Vector3(0, 0.035, -0.59), "steel")
	_cyl(r, 0.032, 0.70, Vector3(0, -0.045, -0.53), "gunmetal")
	_box(r, Vector3(0.022, 0.012, 0.78), Vector3(0, 0.079, -0.57), "black")
	_box(r, Vector3(0.012, 0.055, 0.012), Vector3(0, 0.1125, -0.97), "brass")
	for side: float in [-1.0, 1.0]:
		_box(r, Vector3(0.024, 0.065, 0.03), Vector3(side * 0.025, 0.1075, 0.17), "black")
	var action := _group(r, "Action")
	_box(action, Vector3(0.14, 0.11, 0.26), Vector3(0, -0.045, -0.50), "wood")
	for i in 5:
		_box(action, Vector3(0.147, 0.115, 0.012), Vector3(0, -0.045, -0.59 + i * 0.045), "black")
	_box(r, Vector3(0.09, 0.20, 0.11), Vector3(0, -0.15, 0.20), "wood", Vector3(-22, 0, 0))
	_box(r, Vector3(0.022, 0.012, 0.14), Vector3(0, -0.12, 0.09), "black")
	_box(r, Vector3(0.11, 0.15, 0.42), Vector3(0, -0.10, 0.46), "wood", Vector3(-9, 0, 0))
	_box(r, Vector3(0.115, 0.18, 0.035), Vector3(0, -0.135, 0.68), "black", Vector3(-9, 0, 0))
	for i in 4:
		_cyl(r, 0.018, 0.085, Vector3(-0.088, 0.0, -0.10 + i * 0.06), "shell", Vector3.ZERO)
	var mag := _group(r, "Mag")
	_cyl(mag, 0.022, 0.09, Vector3(0, -0.12, -0.04), "shell")
	_hand(r, Vector3(0.015, -0.16, 0.22), Vector3(0.22, -0.42, 0.74))
	_hand(action, Vector3(-0.03, -0.12, -0.50), Vector3(-0.48, -0.42, 0.14))
	return {"sight": Vector3(0, 0.140, 0.17), "muzzle": Vector3(0, 0.035, -1.02), "hip": Vector3(0.30, -0.29, -0.86)}

static func _sniper(r: Node3D) -> Dictionary:
	_box(r, Vector3(0.14, 0.13, 0.56), Vector3(0, 0, 0), "olive")
	_box(r, Vector3(0.12, 0.09, 0.34), Vector3(0, -0.02, -0.44), "olive")
	_cyl(r, 0.033, 0.82, Vector3(0, 0.02, -0.85), "gunmetal")
	_box(r, Vector3(0.10, 0.075, 0.14), Vector3(0, 0.02, -1.30), "black")
	_box(r, Vector3(0.09, 0.21, 0.11), Vector3(0, -0.155, 0.22), "polymer", Vector3(-18, 0, 0))
	_box(r, Vector3(0.11, 0.14, 0.40), Vector3(0, -0.045, 0.47), "olive")
	_box(r, Vector3(0.09, 0.05, 0.22), Vector3(0, 0.05, 0.45), "black")
	_box(r, Vector3(0.115, 0.18, 0.04), Vector3(0, -0.045, 0.69), "black")
	var mag := _group(r, "Mag")
	_box(mag, Vector3(0.085, 0.15, 0.15), Vector3(0, -0.13, -0.08), "black")
	# Luneta
	for z: float in [-0.14, 0.12]:
		_box(r, Vector3(0.04, 0.07, 0.04), Vector3(0, 0.09, z), "black")
	_cyl(r, 0.048, 0.46, Vector3(0, 0.165, -0.02), "black")
	_cyl(r, 0.072, 0.14, Vector3(0, 0.165, -0.30), "black")
	_cyl(r, 0.062, 0.11, Vector3(0, 0.165, 0.24), "black")
	_cyl(r, 0.063, 0.008, Vector3(0, 0.165, -0.374), "glass")
	_cyl(r, 0.052, 0.008, Vector3(0, 0.165, 0.298), "glass")
	_box(r, Vector3(0.035, 0.035, 0.05), Vector3(0, 0.225, -0.02), "steel")
	var action := _group(r, "Action")
	_box(action, Vector3(0.09, 0.022, 0.022), Vector3(0.105, 0.015, 0.14), "steel")
	_box(action, Vector3(0.04, 0.04, 0.04), Vector3(0.165, 0.0, 0.14), "black")
	# Bipé recolhido
	for side: float in [-1.0, 1.0]:
		_cyl(r, 0.012, 0.34, Vector3(side * 0.05, -0.085, -0.55), "black")
	_hand(r, Vector3(0.015, -0.165, 0.24), Vector3(0.22, -0.42, 0.76))
	_hand(r, Vector3(-0.03, -0.10, -0.45), Vector3(-0.46, -0.40, 0.18))
	return {"sight": Vector3(0, 0.165, 0.29), "muzzle": Vector3(0, 0.02, -1.39), "hip": Vector3(0.31, -0.31, -0.90)}

# ---------------------------------------------------------------- peças

# Mira reflexa: moldura vazada para não tapar o alvo.
static func _reflex(r: Node3D, center: Vector3, size: Vector2, dot: String) -> void:
	var t := 0.012
	var half := size * 0.5
	_box(r, Vector3(size.x + t, t, 0.035), center + Vector3(0, half.y, 0), "black")
	_box(r, Vector3(size.x + 0.02, 0.028, 0.09), center + Vector3(0, -half.y, 0), "black")
	for side: float in [-1.0, 1.0]:
		_box(r, Vector3(t, size.y, 0.035), center + Vector3(side * half.x, 0, 0), "black")
	_box(r, Vector3(size.x, size.y, 0.002), center + Vector3(0, 0, -0.012), "lens")
	_ball(r, 0.0035, center, dot)

# Mão enluvada + antebraço até fora da tela.
static func _hand(r: Node3D, palm: Vector3, elbow: Vector3) -> void:
	_box(r, Vector3(0.13, 0.10, 0.13), palm, "glove")
	var wrist := palm.lerp(elbow, 0.12)
	_limb(r, wrist, wrist.lerp(elbow, 0.18), 0.108, "glove")
	_limb(r, wrist.lerp(elbow, 0.18), elbow, 0.12, "sleeve")

static func _limb(r: Node3D, from: Vector3, to: Vector3, width: float, material: String) -> void:
	var direction := to - from
	var part := _box(r, Vector3(width, width, direction.length()), (from + to) * 0.5, material)
	part.basis = Basis.looking_at(direction.normalized(), Vector3.UP)

static func _group(parent: Node3D, group_name: String) -> Node3D:
	var node := Node3D.new()
	node.name = group_name
	parent.add_child(node)
	return node

static func _box(parent: Node3D, size: Vector3, position: Vector3, material: String, rotation_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _part(parent, mesh, position, material, rotation_deg)

# Cilindro deitado ao longo do eixo Z (use rotation_deg = ZERO para ficar em pé).
static func _cyl(parent: Node3D, radius: float, length: float, position: Vector3, material: String, rotation_deg: Vector3 = Vector3(90, 0, 0)) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 20
	return _part(parent, mesh, position, material, rotation_deg)

static func _ball(parent: Node3D, radius: float, position: Vector3, material: String) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return _part(parent, mesh, position, material, Vector3.ZERO)

static func _part(parent: Node3D, mesh: Mesh, position: Vector3, material: String, rotation_deg: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = position
	part.rotation_degrees = rotation_deg
	part.material_override = _material(material)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

static func _material(key: String) -> StandardMaterial3D:
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	match key:
		"gunmetal": _surface(m, Color(0.20, 0.22, 0.25), 0.45, 0.42)
		"steel": _surface(m, Color(0.46, 0.48, 0.52), 0.55, 0.34)
		"black": _surface(m, Color(0.055, 0.06, 0.068), 0.25, 0.55)
		"polymer": _surface(m, Color(0.12, 0.13, 0.14), 0.0, 0.80)
		"tan": _surface(m, Color(0.52, 0.40, 0.25), 0.05, 0.70)
		"olive": _surface(m, Color(0.24, 0.29, 0.17), 0.05, 0.72)
		"wood": _surface(m, Color(0.40, 0.21, 0.09), 0.0, 0.55)
		"brass": _surface(m, Color(0.85, 0.65, 0.25), 0.6, 0.30)
		"shell": _surface(m, Color(0.70, 0.11, 0.08), 0.1, 0.50)
		"accent": _surface(m, Color(0.85, 0.45, 0.10), 0.1, 0.55)
		"glove": _surface(m, Color(0.09, 0.09, 0.085), 0.0, 0.92)
		"sleeve": _surface(m, Color(0.17, 0.22, 0.20), 0.0, 0.95)
		"glass": _surface(m, Color(0.10, 0.30, 0.45), 0.4, 0.08)
		"lens":
			_surface(m, Color(0.45, 0.75, 0.85, 0.07), 0.0, 0.1)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"red_dot": _glow(m, Color(1.0, 0.12, 0.06))
		"green_dot": _glow(m, Color(0.25, 1.0, 0.35))
	_materials[key] = m
	return m

static func _surface(m: StandardMaterial3D, color: Color, metallic: float, roughness: float) -> void:
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness

static func _glow(m: StandardMaterial3D, color: Color) -> void:
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color

class_name Shapes
## Builds simple things out of the part lists in the data files.

static func material(color: String, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color)
	m.roughness = 0.75
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = Color(color)
		m.emission_energy_multiplier = glow
	return m

static func part(p: Dictionary) -> MeshInstance3D:
	var s: Array = p.size
	var mesh: PrimitiveMesh
	match p.shape:
		"box":
			mesh = BoxMesh.new()
			mesh.size = Vector3.ONE
		"sphere":
			mesh = SphereMesh.new()
		"cylinder":
			mesh = CylinderMesh.new()
			mesh.top_radius = 0.5
			mesh.bottom_radius = 0.5
			mesh.height = 1.0
		"cone":
			mesh = CylinderMesh.new()
			mesh.top_radius = 0.0
			mesh.bottom_radius = 0.5
			mesh.height = 1.0
		"capsule":
			mesh = CapsuleMesh.new()
			mesh.radius = 0.25
			mesh.height = 1.0
			s = [s[0] * 2.0, s[1], s[2] * 2.0]
		_:
			push_error("unknown shape: %s" % p.shape)
			return null
	mesh.material = material(p.color, p.get("glow", 0.0))
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.scale = Vector3(s[0], s[1], s[2])
	node.rotation.z = deg_to_rad(p.get("tilt", 0.0))
	node.position = Vector3(p.at[0], p.at[1], p.at[2])
	return node

## One box around all parts: cheap, steady collision.
static func bounds(parts: Array) -> AABB:
	var box := AABB()
	for i in parts.size():
		var size := Vector3(parts[i].size[0], parts[i].size[1], parts[i].size[2])
		var at := Vector3(parts[i].at[0], parts[i].at[1], parts[i].at[2])
		var b := AABB(at - size / 2.0, size)
		box = b if i == 0 else box.merge(b)
	return box

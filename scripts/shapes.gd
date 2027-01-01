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

static var _meshes := {}
static var _materials := {}

static func _unit(shape: String) -> PrimitiveMesh:
	if _meshes.has(shape):
		return _meshes[shape]
	var mesh: PrimitiveMesh
	match shape:
		"box":
			mesh = BoxMesh.new()
			mesh.size = Vector3.ONE
		"sphere":
			mesh = SphereMesh.new()
			mesh.radial_segments = 24
			mesh.rings = 12
		"cylinder", "cone":
			mesh = CylinderMesh.new()
			mesh.top_radius = 0.0 if shape == "cone" else 0.5
			mesh.bottom_radius = 0.5
			mesh.height = 1.0
			mesh.radial_segments = 24
			mesh.rings = 1
		"capsule":
			mesh = CapsuleMesh.new()
			mesh.radius = 0.25
			mesh.height = 1.0
			mesh.radial_segments = 20
			mesh.rings = 5
		_:
			push_error("unknown shape: %s" % shape)
			mesh = BoxMesh.new()
	_meshes[shape] = mesh
	return mesh

## One thing out of a part list. Meshes and materials are shared: never change them, take a new one.
static func part(p: Dictionary) -> MeshInstance3D:
	var s: Array = p.size
	if p.shape == "capsule":
		s = [s[0] * 2.0, s[1], s[2] * 2.0]
	var look := "%s %s" % [p.color, p.get("glow", 0.0)]
	if not _materials.has(look):
		_materials[look] = material(p.color, p.get("glow", 0.0))
	var node := MeshInstance3D.new()
	node.mesh = _unit(p.shape)
	node.material_override = _materials[look]
	if maxf(s[0], maxf(s[1], s[2])) < 0.45:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # too small to matter
	node.scale = Vector3(s[0], s[1], s[2])
	node.rotation.z = deg_to_rad(p.get("tilt", 0.0))
	node.position = Vector3(p.at[0], p.at[1], p.at[2])
	return node

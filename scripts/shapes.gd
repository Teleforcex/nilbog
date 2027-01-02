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
	if glow < 0.3:
		grain(m)
	return m

static var _grains := {}

## What a plain colour is made of: brown is wood, grey is scratched metal, pale is old bone, anything else is cloth or skin.
static func stuff(c: Color) -> String:
	if c.s > 0.35 and c.h > 0.03 and c.h < 0.125 and c.v < 0.68:
		return "wood"
	if c.s < 0.17 and c.v > 0.22 and c.v < 0.85:
		return "metal"
	if c.s < 0.45 and c.v >= 0.6 and c.h > 0.06 and c.h < 0.2:
		return "bone"
	return "cloth"

## Gives a plain material that surface. It is laid over from three sides, so no shape needs a map for it.
static func grain(m: StandardMaterial3D) -> void:
	var what := stuff(m.albedo_color)
	if not _grains.has(what):
		_grains[what] = _weave(what)
	m.albedo_texture = _grains[what][0]
	m.albedo_color = (m.albedo_color * 1.22).clamp()     # the grain takes that much away again
	m.albedo_color.a = 1.0
	m.normal_enabled = true
	m.normal_texture = _grains[what][1]
	m.normal_scale = {"wood": 0.9, "metal": 0.5, "bone": 0.8, "cloth": 0.45}[what]
	m.uv1_triplanar = true
	m.uv1_offset = Vector3(0.5, 0.5, 0.5)

## [the picture, its bumps]
static func _weave(what: String) -> Array:
	var n := FastNoiseLite.new()
	n.seed = what.length()
	n.noise_type = FastNoiseLite.TYPE_CELLULAR if what == "bone" else FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = {"wood": 0.09, "metal": 0.16, "bone": 0.09, "cloth": 0.11}[what]
	n.fractal_octaves = 4
	# noise that is drawn short and then pulled long is a grain
	var high: int = {"wood": 10, "metal": 40, "bone": 128, "cloth": 128}[what]
	var img := n.get_seamless_image(128, high)
	img.resize(128, 128, Image.INTERPOLATE_CUBIC)
	img.convert(Image.FORMAT_RGB8)
	var bumps: Image = img.duplicate()
	bumps.bump_map_to_normal_map(2.5)
	var low: float = {"wood": 0.42, "metal": 0.6, "bone": 0.55, "cloth": 0.66}[what]
	img.adjust_bcs(1.0 - low, 1.0, 1.0)
	for y in 128:
		for x in 128:
			var c := img.get_pixel(x, y)
			img.set_pixel(x, y, Color(c.r + low, c.r + low, c.r + low))
	img.generate_mipmaps()
	bumps.generate_mipmaps()
	return [ImageTexture.create_from_image(img), ImageTexture.create_from_image(bumps)]

static var yaw := PI / 4       # which way the camera looks: what faces it asks here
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
		"ring":
			mesh = TorusMesh.new()
			mesh.inner_radius = 0.38
			mesh.outer_radius = 0.5
			mesh.rings = 24
			mesh.ring_segments = 8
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

static var _tuned := {}

## A sculpted thing from models/props. There is nothing for metal to mirror down here,
## so it gets less shine, more colour and a bright edge.
static func prop(name: String) -> Node3D:
	var scene: PackedScene = load("res://models/props/%s.glb" % name)
	var n: Node3D = scene.instantiate()
	if not _tuned.has(name):
		_tuned[name] = true
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count():
				var mat := m.mesh.surface_get_material(i) as StandardMaterial3D
				if mat and not (name == "henrietta" and mat.rim_enabled):   # her parts share one: once is enough. The others look right as they are
					mat.albedo_color *= 1.0 if name == "hoard" else 1.25 if name.begins_with("pan") else 1.9 if mat.metallic > 0.2 else 1.35
					mat.metallic *= 0.35
					mat.rim_enabled = true
					mat.rim = 0.6
					mat.rim_tint = 0.5
	return n

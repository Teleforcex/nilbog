class_name Cave
extends Node3D
## Dirt and rock around the squares of the map, with props and torches. Only looks: the rules use the squares.

const STEP := 0.16
const PIECE := 28        # steps
const EDGE := 7          # rock beyond the map, in squares

var fires: Array[OmniLight3D] = []
var dug := {}            # squares outside the hall that Nilbog has dug out
var _earth: Array[MeshInstance3D] = []
var _house: House
var _doors: Array[Vector2i]
var _noise := FastNoiseLite.new()
var _rock: Mesh
var _stone: ShaderMaterial
var _time := 0.0
var _gems: Array[OmniLight3D] = []
var rats: Array[Rat] = []
const GEMS := ["40e0d0", "a060ff", "60ff90", "ff5090"]

func build(house: House, doors: Array[Vector2i], torches: Array) -> void:
	_house = house
	_doors = doors
	_noise.seed = 7
	_noise.frequency = 0.45
	_stone = ShaderMaterial.new()
	_stone.shader = preload("res://shaders/cave.gdshader")
	_stone.set_shader_parameter("dirt", preload("res://textures/brown_mud_dry-Diffuse.jpg"))
	_stone.set_shader_parameter("dirt_normal", preload("res://textures/brown_mud_dry-nor_gl.jpg"))
	_stone.set_shader_parameter("rock", preload("res://textures/rock_face_03-Diffuse.jpg"))
	_stone.set_shader_parameter("rock_rough", preload("res://textures/rock_face_03-Rough.jpg"))
	_ground()
	_props()
	var lit: Array[Vector3] = []
	for i in torches.size():
		var t: Array = torches[i]
		var at := Vector3(t[0], 0, t[1])
		var in_ := Vector3(t[2], 0, t[3]) if t.size() > 2 else Vector3(_house.area.get_center().x, 0, _house.area.get_center().y) - at
		lit.append(at)
		if i % 3 == 2:
			_gem(at, in_, Color(GEMS[i / 3 % GEMS.size()]))
		else:
			_torch(at, in_)
	_relics(lit)
	_mist()
	for i in 7:
		var r := Rat.new()
		r.house = _house
		r.luck.seed = 40 + i
		add_child(r)
		rats.append(r)

## Opens these squares as well, and only these.
func dig(cells: Array[Vector2i]) -> void:
	if cells.size() == dug.size() and cells.all(func(c: Vector2i) -> bool: return dug.has(c)):
		return
	dug.clear()
	for c in cells:
		dug[c] = true
	for m in _earth:
		remove_child(m)
		m.queue_free()
	_earth.clear()
	_ground()

func _solid(x: int, z: int) -> float:
	if dug.has(Vector2i(x, z)):
		return 0.0
	var far := Vector2i(x, z) - _doors[0]
	if far.x * _house.way_out.x + far.y * _house.way_out.y > 0 and absi(far.x * _house.way_out.y) + absi(far.y * _house.way_out.x) < _doors.size() and far.x * absi(_house.way_out.y) + far.y * absi(_house.way_out.x) >= 0:
		return 0.0   # the way out
	var c := Vector2i(x, z)
	return 1.0 if not _house.grid.is_in_boundsv(c) or _house.grid.is_point_solid(c) else 0.0

func height(x: float, z: float) -> float:
	var x0 := floori(x)
	var z0 := floori(z)
	var u := x - x0
	var v := z - z0
	var s := lerpf(lerpf(_solid(x0, z0), _solid(x0 + 1, z0), u), lerpf(_solid(x0, z0 + 1), _solid(x0 + 1, z0 + 1), u), v)
	var rough := _noise.get_noise_2d(x * 3.0, z * 3.0)
	var wall := smoothstep(0.46, 0.8, s + rough * 0.22)
	return wall * (1.35 + 0.5 * _noise.get_noise_2d(x * 1.3 + 50, z * 1.3) + 0.25 * rough) + 0.02 * rough

func _ground() -> void:
	var area := _house.area
	var nx := int((area.size.x + 2 * EDGE) / STEP)
	var nz := int((area.size.y + 2 * EDGE) / STEP)
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var high := PackedFloat32Array()
	for j in nz:
		for i in nx:
			var x := i * STEP - EDGE
			var z := area.position.y + j * STEP - EDGE
			high.append(height(x, z))
			points.append(Vector3(x, high[-1], z))
	for j in nz:
		for i in nx:
			var l := high[j * nx + maxi(i - 1, 0)]
			var r := high[j * nx + mini(i + 1, nx - 1)]
			var a := high[maxi(j - 1, 0) * nx + i]
			var b := high[mini(j + 1, nz - 1) * nx + i]
			normals.append(Vector3(l - r, 2.0 * STEP, a - b).normalized())
	# In pieces, because only so many lights may shine on one.
	for cj in range(0, nz - 1, PIECE):
		for ci in range(0, nx - 1, PIECE):
			var some := PackedVector3Array()
			var ups := PackedVector3Array()
			var wide := mini(PIECE, nx - 1 - ci) + 1
			var deep := mini(PIECE, nz - 1 - cj) + 1
			var order := PackedInt32Array()
			for j in deep:
				for i in wide:
					var k := (cj + j) * nx + ci + i
					some.append(points[k])
					ups.append(normals[k])
					if i < wide - 1 and j < deep - 1:
						var n := j * wide + i
						order.append_array([n, n + 1, n + wide, n + 1, n + wide + 1, n + wide])
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = some
			arrays[Mesh.ARRAY_NORMAL] = ups
			arrays[Mesh.ARRAY_INDEX] = order
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			var m := MeshInstance3D.new()
			m.mesh = mesh
			m.material_override = _stone
			add_child(m)
			_earth.append(m)

## Rubble at the foot of the walls, bones, and posts that hold the roof up.
func _props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var ball := SphereMesh.new()
	ball.radial_segments = 9
	ball.rings = 5
	var a := ball.get_mesh_arrays()
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	for i in p.size():
		p[i] *= 1.0 + 0.5 * _noise.get_noise_3dv(p[i] * 5.0)
	a[Mesh.ARRAY_VERTEX] = p
	_rock = ArrayMesh.new()
	_rock.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var rubble := {}
	for z in range(_house.area.position.y, _house.area.end.y):
		for x in _house.area.size.x:
			if _solid(x, z) > 0.0:
				continue
			for side in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if _solid(x + side.x, z + side.y) == 0.0:
					continue
				var along := Vector3(side.y, 0, side.x)
				var foot := Vector3(x, 0, z) + Vector3(side.x, 0, side.y) * 0.45
				for i in rng.randi_range(0, 3):
					var turn := Basis.from_euler(Vector3(rng.randf() * 3, rng.randf() * 6, 0))
					var big := Vector3.ONE * rng.randf_range(0.12, 0.42) * Vector3(1, 0.7, 1)
					var key := Vector2i(x / 5, (z - _house.area.position.y) / 5)   # one batch for each patch of floor
					if not rubble.has(key):
						rubble[key] = []
					rubble[key].append(Transform3D(turn * Basis.from_scale(big), foot + along * rng.randf_range(-0.5, 0.5) + Vector3.UP * 0.05))
				if rng.randf() < 0.1:
					_bones(foot + Vector3(-side.x, 0, -side.y) * 0.15, rng)
				if rng.randf() < 0.14:
					_post(foot, along, rng)
	for patch: Array in rubble.values():
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = _rock
		many.instance_count = patch.size()
		for i in patch.size():
			many.set_instance_transform(i, patch[i])
		var m := MultiMeshInstance3D.new()
		m.multimesh = many
		m.material_override = _stone
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)

func _bones(where: Vector3, rng: RandomNumberGenerator) -> void:
	var n := Node3D.new()
	n.position = where + Vector3.UP * 0.05
	n.rotation.y = rng.randf() * TAU
	add_child(n)
	n.child_entered_tree.connect(func(c: Node) -> void:
		if c is GeometryInstance3D:
			c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	n.add_child(Shapes.part({"shape": "sphere", "size": [0.17, 0.17, 0.2], "at": [0, 0.05, 0], "color": "b0a488"}))
	for s in [-1, 1]:
		n.add_child(Shapes.part({"shape": "sphere", "size": [0.05, 0.05, 0.04], "at": [s * 0.04, 0.06, 0.09], "color": "100c08"}))
	for i in 4:
		n.add_child(Shapes.part({"shape": "capsule", "size": [0.035, 0.32, 0.035], "at": [0.15 + i * 0.07, 0.01, 0.05 * (i % 2)], "color": "a89c80", "tilt": 82 + i * 5}))

func _post(where: Vector3, along: Vector3, rng: RandomNumberGenerator) -> void:
	var b := Shapes.part({"shape": "box", "size": [0.16, 1.7, 0.16], "at": [where.x, 0.8, where.z], "color": "3a2616", "tilt": rng.randf_range(-5, 5)})
	add_child(b)
	var beam := Shapes.part({"shape": "box", "size": [0.15 + absf(along.x) * 0.9, 0.14, 0.15 + absf(along.z) * 0.9], "at": [where.x, 1.6, where.z], "color": "2e1e12"})
	add_child(beam)

## Old bones in the walls: whoever lived here before, and what lived here before them.
func _relics(lit: Array[Vector3]) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var taken := lit.duplicate()
	var eye := _house.loot_at + Vector3(0.5, 0, -2.5)   # the title is seen from there
	var ways: Array = _house.plots.values().map(func(r: Array) -> Vector3: return Vector3(r[2], 0, r[1]))
	var spots := []
	for z in range(_house.area.position.y, _house.area.end.y):
		for x in _house.area.size.x:
			if _solid(x, z) > 0.0:
				continue
			for side: Vector2i in [Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN, Vector2i.RIGHT]:
				if _solid(x + side.x, z + side.y) > 0.0:
					spots.append([Vector3(x, 0, z), Vector3(side.x, 0, side.y)])
	for i in spots.size():   # shuffled, and every time the same
		var j := rng.randi_range(i, spots.size() - 1)
		var s: Array = spots[i]
		spots[i] = spots[j]
		spots[j] = s
	var many := 0
	for s: Array in spots:
		var at: Vector3 = s[0] + s[1] * 0.6
		if many >= 14 or at.distance_to(eye) < 3.2 or taken.any(func(t: Vector3) -> bool: return t.distance_to(at) < 1.9) or ways.any(func(w: Vector3) -> bool: return w.distance_to(at) < 1.6):
			continue
		taken.append(at)
		var n := Shapes.prop("relic%d" % (many % 3))
		n.position = at + Vector3.UP * rng.randf_range(-0.1, 0.08)
		n.rotation = Vector3(rng.randf_range(-0.05, 0.12), atan2(-s[1].x, -s[1].z) + rng.randf_range(-0.25, 0.25), rng.randf_range(-0.2, 0.2))
		n.scale = Vector3.ONE * rng.randf_range(0.9, 1.1)
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		many += 1

## Low mist that creeps along the floor. The torches colour it.
func _mist() -> void:
	for i in 4:   # four thin sheets: no hard line where a stone or a boot stands in one
		var m := MeshInstance3D.new()
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(_house.area.size) + Vector2(4, 4)
		m.mesh = sheet
		var c := Vector2(_house.area.position) + Vector2(_house.area.size) / 2.0
		m.position = Vector3(c.x, 0.08 + 0.1 * i, c.y)
		var fog := ShaderMaterial.new()
		fog.shader = preload("res://shaders/mist.gdshader")
		fog.set_shader_parameter("drift", Vector2(0.05, 0.03) if i % 2 == 0 else Vector2(-0.035, 0.05))
		fog.set_shader_parameter("thick", 0.42 - 0.07 * i)
		m.material_override = fog
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)

func _gem(where: Vector3, inward: Vector3, color: Color) -> void:
	where.y = clampf(height(where.x, where.z), 0.0, 0.9) * 0.5
	var n := Shapes.prop("gems")
	n.position = where - inward.normalized() * 0.1
	n.rotation.y = atan2(inward.x, inward.z)
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i) as StandardMaterial3D
			if mat and mat.resource_name == "gem":
				var own: StandardMaterial3D = mat.duplicate()
				own.albedo_color = color.darkened(0.25)
				own.emission_enabled = true
				own.emission = color
				own.emission_energy_multiplier = 0.9
				m.set_surface_override_material(i, own)
	add_child(n)
	var l := OmniLight3D.new()
	l.position = where + Vector3.UP * 0.9 + inward.normalized() * 0.4
	l.light_color = color.lightened(0.25)
	l.omni_range = 5.0
	l.omni_attenuation = 1.3
	add_child(l)
	_gems.append(l)

func _torch(where: Vector3, inward: Vector3) -> void:
	where.y = clampf(height(where.x, where.z), 0.0, 0.9)
	add_child(Shapes.part({"shape": "cylinder", "size": [0.07, 0.7, 0.07], "at": [where.x, where.y + 0.3, where.z], "color": "3a2414", "tilt": 8}))
	var fire := CPUParticles3D.new()
	fire.position = where + Vector3(-0.05, 0.68, 0)
	fire.amount = 14
	fire.lifetime = 0.55
	fire.mesh = QuadMesh.new()
	fire.mesh.size = Vector2(0.34, 0.34)
	fire.direction = Vector3.UP
	fire.spread = 12
	fire.gravity = Vector3(0, 1.2, 0)
	fire.initial_velocity_min = 0.5
	fire.initial_velocity_max = 0.9
	fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fire.emission_sphere_radius = 0.05
	var small := Curve.new()
	small.add_point(Vector2(0, 1))
	small.add_point(Vector2(1, 0.1))
	fire.scale_amount_curve = small
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color(1, 0.75, 0.35, 0.6), Color(0.9, 0.3, 0.06, 0.45), Color(0.4, 0.05, 0.0, 0.0)])
	ramp.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	fire.color_ramp = ramp
	fire.material_override = glow()
	add_child(fire)
	var l := OmniLight3D.new()
	l.position = where + Vector3.UP * 1.15 + inward.normalized() * 0.35
	l.light_color = Color("ffa562")
	l.omni_range = 5.5
	l.omni_attenuation = 1.3
	l.shadow_enabled = fires.size() % 5 == 0
	add_child(l)
	fires.append(l)

## Soft round additive dot, for fire and sparks.
static var _glow: StandardMaterial3D
## Like glow, but it covers what is behind it instead of lighting it up.
static var _fog: StandardMaterial3D
static func fog() -> StandardMaterial3D:
	if _fog == null:
		_fog = glow().duplicate()
		_fog.blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		_fog.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		var puff := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		var n := FastNoiseLite.new()
		n.frequency = 0.06
		for y in 64:
			for x in 64:
				var d := clampf(1.0 - Vector2(x - 31.5, y - 31.5).length() / 31.5, 0.0, 1.0)
				var k := clampf(0.75 + 0.6 * n.get_noise_2d(x, y), 0.0, 1.0)
				puff.set_pixel(x, y, Color(k, k, k, smoothstep(0.0, 0.7, d) * k))
		_fog.albedo_texture = ImageTexture.create_from_image(puff)
	return _fog

static func glow() -> StandardMaterial3D:
	if _glow == null:
		var dot := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in 32:
			for x in 32:
				var d := 1.0 - minf(1.0, Vector2(x - 15.5, y - 15.5).length() / 15.5)
				dot.set_pixel(x, y, Color(d * d, d * d, d * d, d))
		var t := ImageTexture.create_from_image(dot)
		_glow = StandardMaterial3D.new()
		_glow.albedo_texture = t
		_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_glow.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_glow.billboard_keep_scale = true
		_glow.vertex_color_use_as_albedo = true
	return _glow

func _process(delta: float) -> void:
	_time += delta
	for i in fires.size():
		fires[i].light_energy = 1.15 + 0.18 * sin(_time * (8 + i)) + 0.1 * sin(_time * 19.0 + i)
	for i in _gems.size():   # these breathe
		_gems[i].light_energy = 0.95 + 0.2 * sin(_time * 0.9 + i * 1.7)

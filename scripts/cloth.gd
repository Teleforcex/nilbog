class_name Cloth
extends MeshInstance3D
## A cape that hangs. It is fixed at the shoulders only: whatever his back does, the rest follows its weight, and trails when he runs.
## It takes the cut, the colour and the place of the stiff one in the model, which is then no longer drawn.

static var _sheet: ArrayMesh
static var _gone: ShaderMaterial      # for the stiff cloth of a cape whose collar stays

var _stiff: MeshInstance3D
var _bones: Skeleton3D
var _bone := -1
var _pin := Vector3.ZERO     # the middle of its upper edge, as the torso sees it
var _rest := Basis()
var _look: Material
var _was := Vector3.INF
var _fly := Vector2.ZERO     # back and aside
var _pull := Vector2.ZERO
var _paint := ShaderMaterial.new()

static func sheet() -> ArrayMesh:
	if _sheet == null:
		var wide := 14
		var deep := 12
		var points := PackedVector3Array()
		var ups := PackedVector3Array()
		var uvs := PackedVector2Array()
		var order := PackedInt32Array()
		for j in deep + 1:
			for i in wide + 1:
				var at := Vector2(float(i) / wide - 0.5, float(j) / deep)
				points.append(Vector3(at.x, -at.y, 0))
				ups.append(Vector3.BACK)
				uvs.append(at)
				if i < wide and j < deep:
					var k := j * (wide + 1) + i
					order.append_array([k, k + 1, k + wide + 1, k + 1, k + wide + 2, k + wide + 1])
		var all := []
		all.resize(Mesh.ARRAY_MAX)
		all[Mesh.ARRAY_VERTEX] = points
		all[Mesh.ARRAY_NORMAL] = ups
		all[Mesh.ARRAY_TEX_UV] = uvs
		all[Mesh.ARRAY_INDEX] = order
		_sheet = ArrayMesh.new()
		_sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
	return _sheet

func setup(stiff: MeshInstance3D, bones: Skeleton3D, bone := "torso") -> void:
	_stiff = stiff
	_bones = bones
	_bone = bones.find_bone(bone)
	mesh = sheet()
	top_level = true
	extra_cull_margin = 3.0
	var box := stiff.mesh.get_aabb()
	var of: PackedVector3Array = stiff.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	box = AABB(of[0], Vector3.ZERO)
	for p in of:
		box = box.expand(p)
	var unit := box.size.y / 2.42
	var held := bones.get_bone_global_rest(_bone).affine_inverse()      # from the model to the bone, as the skin has it
	for i in stiff.skin.get_bind_count():
		if stiff.skin.get_bind_name(i) == bone or stiff.skin.get_bind_bone(i) == _bone:
			held = stiff.skin.get_bind_pose(i)
	_rest = held.basis.orthonormalized()
	_pin = held * Vector3(0, box.end.y - 0.04 * unit, box.end.z - 0.22 * unit)
	# The old cape was cut to his back: where it lies at the shoulders, and how it goes down from there
	var near_ := INF
	var low_ := INF
	for p in of:
		if absf(p.x) < box.size.x * 0.2:
			var t := (box.end.y - p.y) / box.size.y
			if t < 0.12:
				near_ = minf(near_, p.z)
			elif t > 0.36 and t < 0.5:
				low_ = minf(low_, p.z)
	if near_ < INF and low_ < INF:
		_pin = held * Vector3(0, box.end.y - 0.04 * unit, near_ - 0.05 * unit)
		_paint.set_shader_parameter("slope", atan(maxf(0.0, near_ - low_) / (box.size.y * 0.42)) + 0.04)
	_paint.shader = preload("res://shaders/cloth.gdshader")
	_paint.set_shader_parameter("long", box.size.y * 0.97)
	_paint.set_shader_parameter("hem", box.size.x)
	_paint.set_shader_parameter("top", box.size.x * 0.56)
	_paint.set_shader_parameter("seed", randf() * 6.0)
	material_override = _paint
	if stiff.mesh.get_surface_count() == 1:
		stiff.layers = 0
	elif _gone == null:
		_gone = ShaderMaterial.new()
		_gone.shader = Shader.new()
		_gone.shader.code = "shader_type spatial;\nvoid vertex() { VERTEX = vec3(0.0); }"

func hang(delta: float) -> void:
	visible = _stiff.is_visible_in_tree()
	if not visible:
		_was = Vector3.INF
		return
	var look := _stiff.get_active_material(0)
	if look != _gone and _gone and _stiff.mesh.get_surface_count() > 1:
		_stiff.set_surface_override_material(0, _gone)      # dressed again: take the colour, and hide it again
	if look != _look and look != _gone:
		_look = look
		var of := look as StandardMaterial3D
		_paint.set_shader_parameter("color", of.albedo_color if of else Color.WHITE)
		_paint.set_shader_parameter("weave", of.albedo_texture if of else null)
	material_overlay = _stiff.material_overlay
	transparency = _stiff.transparency
	var base := _bones.global_transform
	var pose := _bones.get_bone_global_pose(_bone)
	var at := base * (pose * _pin)
	var turned := (base.basis.orthonormalized() * pose.basis.orthonormalized() * _rest).orthonormalized()
	var up := turned.y
	var ahead := turned.z
	var upright := smoothstep(0.1, 0.5, up.y)          # when he lies down it lies down with him
	var high := up.lerp(Vector3.UP, upright).normalized()
	ahead = (ahead - high * ahead.dot(high)).normalized()
	var big := base.basis.get_scale()
	var place := Basis(high.cross(ahead), high, ahead)
	global_transform = Transform3D(place * Basis.from_scale(big), at)
	if delta > 0.0:
		var went := (at - _was) / delta if _was != Vector3.INF and at.distance_to(_was) < 1.5 else Vector3.ZERO
		_was = at
		var want := Vector2(clampf(went.dot(ahead) * 0.3, -0.15, 1.1), clampf(-went.dot(place.x) * 0.14, -0.4, 0.4))
		var step := minf(delta, 0.05)
		_pull += ((want - _fly) * 60.0 - _pull * 9.0) * step
		_fly += _pull * step
	set_instance_shader_parameter("bent", clampf(asin(clampf(up.dot(ahead), -1.0, 1.0)), -0.2, 1.2) * upright)
	set_instance_shader_parameter("trail", clampf(_fly.x, -0.1, 1.2))
	set_instance_shader_parameter("aside", _fly.y)
	set_instance_shader_parameter("wind", 0.25 + minf(_fly.length(), 1.0))

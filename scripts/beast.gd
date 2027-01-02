class_name Beast
extends Doll
## A creature from models/props with a body, a head and two sets of legs (or arms). Does what a Doll does.

const NECK := {"troll": Vector3(0, 1.45, -0.05), "kobold": Vector3(0, 0.5, 0), "grub": Vector3(0, 0.15, 0.25), "bones": Vector3(0, 0.7, 0), "golem": Vector3(0, 1.4, 0), "fire": Vector3(0, 1.05, 0), "ice": Vector3(0, 1.05, 0), "wolf": Vector3(0, 0.7, 0.3), "bear": Vector3(0, 0.7, 0.3), "ghost": Vector3(0, 1.1, 0), "spider": Vector3(0, 0.28, 0.1)}
const HIP := {"troll": 1.34, "kobold": 0.28, "grub": 0.1, "bones": 0.33, "golem": 1.2, "fire": 0.92, "ice": 0.92, "wolf": 0.62, "bear": 0.62, "ghost": 1.0, "spider": 0.28}
var kind := ""
var _parts := {}
var _when := 9.0
var _lands := 0.3
var _still := 0.0
var _dead := false
var _pose := 0.0            # -1 drawn back, 1 bitten
static var _mist: Dictionary = {}

func build(d: Dictionary) -> void:
	kind = d.beast
	tall = d.height
	add_child(_body)
	var model := Shapes.prop(kind)
	_body.add_child(model)
	for n in ["moves", "left", "right", "head"]:
		_parts[n] = model.find_child(n, true, false)
	if kind == "ghost":
		_fade(model)
	elif kind in ["fire", "ice"]:
		_light(Color("ff7028") if kind == "fire" else Color("60b8ff"), 3.5, 1.6)

static func hat_on(on: Node3D, at: Vector3, big: float) -> void:
	var hat := Shapes.prop("hardhat")
	hat.name = "hardhat"
	hat.scale = Vector3.ONE * big
	hat.position = at
	on.add_child(hat)

## On top of whatever it has for a head.
func hard_hat() -> void:
	var on: Node3D = _parts.head if _parts.head else _parts.moves
	var box := AABB()
	for m: MeshInstance3D in on.find_children("*", "MeshInstance3D", true, false) + ([on] if on is MeshInstance3D else []):
		var b := m.get_aabb() if m == on else m.transform * m.get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	var hat := Shapes.prop("hardhat")
	hat.name = "hardhat"
	on.add_child(hat)
	var fit: Array = {"kobold": [0.95, 0.5, 0.42], "grub": [0.8, 0.8, 0.6], "troll": [1.7, 0.62, 0.42], "spider": [0.7, 0.8, 0.7]}.get(kind, [1.0, 0.9, 0.5])   # size, how high, how far to the front
	hat.scale = Vector3.ONE * float(fit[0])
	hat.position = Vector3(box.get_center().x, box.position.y + box.size.y * float(fit[1]), box.position.z + box.size.z * float(fit[2]))

## One can nearly see through him.
func _fade(model: Node3D) -> void:
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i) as StandardMaterial3D
			if mat.resource_name.begins_with("wet"):
				continue   # the holes in his head stay black
			if not _mist.has(mat):
				var n: StandardMaterial3D = mat.duplicate()
				n.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
				n.albedo_color = Color(n.albedo_color, 0.62)
				n.emission_enabled = true
				if mat.emission_enabled == false:
					n.emission = Color("2c6a78")
					n.emission_energy_multiplier = 0.5
				_mist[mat] = n
			m.set_surface_override_material(i, _mist[mat])
	_light(Color("80e0e8"), 2.6, 0.7)

func _light(color: Color, far: float, strong: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.omni_range = far
	l.light_energy = strong
	l.position.y = 0.9
	_body.add_child(l)

func attack(_what: String, lands: float, _lasts: float) -> void:
	_when = 0.0
	_lands = lands

func attacking() -> bool:
	return _when < _lands + 0.25

func drop() -> void:
	_when = 9.0

func swing() -> void:
	attack("bite", 0.3, 0.7)

func hold(seconds: float) -> void:
	_still = seconds

func take_off(_what: String, _onto: Node3D) -> bool:
	return false   # he never had any

func die() -> void:
	moving = false
	_dead = true
	var t := create_tween()
	if kind in ["ghost", "fire", "ice"]:   # gone, like a candle
		t.tween_property(_body, "scale", Vector3(1.4, 0.02, 1.4), 0.5)
	else:
		t.tween_property(_body, "rotation:z", PI / 2, 0.35).set_ease(Tween.EASE_IN)
		t.parallel().tween_property(_body, "position:y", 0.14, 0.35)

func _turned(part: String, hinge: Vector3, angle: float, side := 0.0) -> void:
	var b := Basis(Vector3.UP, side) * Basis(Vector3.RIGHT, angle)
	_parts[part].transform = Transform3D(b, hinge - b * hinge)

func _process(delta: float) -> void:
	if _still > 0.0:
		_still -= delta
		return
	_time += delta
	_when += delta
	if _dead:
		return
	var goal := 0.0
	if _when < _lands * 0.75:
		goal = -1.0
	elif _when < _lands + 0.15:
		goal = 1.0
	_pose = lerpf(_pose, goal, minf(1.0, delta * (28.0 if goal > 0.0 else 9.0)))
	var neck: Vector3 = NECK[kind]
	var hip := Vector3(0, HIP[kind], 0)
	var step := sin(_time * (13.0 if kind != "bear" else 8.0))
	match kind:
		"bones":
			_turned("left", hip, step * 0.6 * float(moving))
			_turned("right", hip, -step * 0.6 * float(moving))
			_body.rotation = Vector3(0.45 * _pose, 0.6 * _pose, step * 0.06 * float(moving))
		"kobold":
			_turned("left", hip, step * 0.7 * float(moving))
			_turned("right", hip, -step * 0.7 * float(moving))
			_turned("head", neck, 0.5 * _pose, 0.35 * sin(_time * 1.7))
			_body.position.y = absf(step) * 0.04 * float(moving)
			_body.rotation.x = 0.25 * maxf(0.0, _pose)
		"grub":   # long and short, long and short
			var wave := sin(_time * 7.0) * float(moving)
			_body.scale = Vector3(1.0 - 0.06 * wave, 1.0 - 0.12 * wave, 1.0 + 0.17 * wave)
			_turned("head", neck, 0.15 * sin(_time * 3.0), 0.25 * sin(_time * 1.4))
		"golem":   # both fists up, and down
			for n in ["left", "right"]:
				_turned(n, hip, 2.2 * minf(0.0, _pose) - 0.6 * maxf(0.0, _pose) + (1.0 if n == "left" else -1.0) * sin(_time * 5.0) * 0.3 * float(moving))
			_turned("head", neck, 0.3 * maxf(0.0, _pose), 0.2 * sin(_time * 0.8))
			_body.rotation = Vector3(0.3 * maxf(0.0, _pose), 0, sin(_time * 5.0) * 0.07 * float(moving))
			_body.position.y = absf(sin(_time * 5.0)) * 0.05 * float(moving)
		"troll":   # the tree goes up, he thinks about it, and then it comes down
			_turned("right", hip, 2.3 * minf(0.0, _pose) - 0.25 * maxf(0.0, _pose) - sin(_time * 4.5) * 0.2 * float(moving))
			_turned("left", hip, 0.5 * _pose + sin(_time * 4.5) * 0.4 * float(moving))
			_turned("head", neck, 0.25 * maxf(0.0, _pose), 0.25 * sin(_time * 0.7))
			_body.rotation = Vector3(0.38 * maxf(0.0, _pose) - 0.12 * maxf(0.0, -_pose), -0.25 * _pose, sin(_time * 4.5) * 0.09 * float(moving))
			_body.position.y = absf(sin(_time * 4.5)) * 0.05 * float(moving)
		"ghost", "fire", "ice":   # both arms up, then down on him
			for n in ["left", "right"]:
				_turned(n, hip, 0.9 * _pose + 0.1 * sin(_time * 2.0 + (1.0 if n == "left" else 0.0)))
			_turned("head", neck, 0.25 * _pose, 0.25 * sin(_time * 1.3))
			_body.position = Vector3(0, 0.12 + 0.08 * sin(_time * 2.2), 0.25 * maxf(0.0, _pose))
			if kind == "fire":   # it flickers
				_body.scale = Vector3(1.0 + 0.06 * sin(_time * 19.0), 1.0 + 0.1 * sin(_time * 13.0 + 1.0), 1.0 + 0.06 * sin(_time * 23.0))
			_body.rotation.x = 0.22 * float(moving) + 0.2 * _pose
		"spider":
			for n in ["left", "right"]:
				var s := 1.0 if n == "left" else -1.0
				_parts[n].rotation.y = s * step * 0.22 * float(moving)
				_parts[n].position.y = maxf(0.0, s * step) * 0.07 * float(moving)
			_turned("head", neck, 0.5 * _pose, 0.1 * sin(_time * 3.0))
			_body.position = Vector3(0, 0.02 * sin(_time * 4.0), 0.22 * _pose)
			_body.rotation.x = -0.35 * maxf(0.0, -_pose)
		_:
			_turned("left", hip, step * 0.55 * float(moving))
			_turned("right", hip, -step * 0.55 * float(moving))
			var rear := maxf(0.0, -_pose) * (0.55 if kind == "bear" else 0.12)   # a bear stands up first
			_turned("head", neck, -0.35 * maxf(0.0, -_pose) + 0.4 * maxf(0.0, _pose) + 0.05 * sin(_time * 2.0), 0.12 * sin(_time * 1.1))
			var b := Basis(Vector3.RIGHT, -rear)
			var hind := Vector3(0, 0.0, -0.35)
			_body.transform = Transform3D(b, hind - b * hind + Vector3(0, absf(step) * 0.05 * float(moving), 0.3 * maxf(0.0, _pose)))

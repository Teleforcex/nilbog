class_name Beast
extends Doll
## A creature from models/props with a body, a head and two sets of legs (or arms). Does what a Doll does.

const NECK := {"troll": Vector3(0, 1.45, -0.05), "kobold": Vector3(0, 0.5, 0), "grub": Vector3(0, 0.15, 0.25), "bones": Vector3(0, 0.7, 0), "golem": Vector3(0, 1.4, 0), "fire": Vector3(0, 1.05, 0), "ice": Vector3(0, 1.05, 0), "wolf": Vector3(0, 0.7, 0.3), "bear": Vector3(0, 0.7, 0.3), "ghost": Vector3(0, 1.1, 0), "spider": Vector3(0, 0.28, 0.1)}
const HIP := {"troll": 1.34, "kobold": 0.28, "grub": 0.1, "bones": 0.33, "golem": 1.2, "fire": 0.92, "ice": 0.92, "wolf": 0.62, "bear": 0.62, "ghost": 1.0, "spider": 0.28}
## Other coats: [colour of the hide, what hangs on him]. The first one is how the model is.
const COATS := {
	"wolf": [["ffffff", ""], ["5a5660", "collar"], ["d8e0ec", ""], ["e07848", "rag"]],
	"bear": [["ffffff", ""], ["56505a", "collar"], ["ffc870", "honey"], ["!e0e4ec", "rag"]],
	"ghost": [["ffffff", ""], ["b070ff", "chain"], ["60ffb8", "tophat"]],
	"golem": [["ffffff", ""], ["d87858", "bucket"], ["98b880", "moss"]],
}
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
	if COATS.has(kind):
		var coat: Array = COATS[kind][int(d.get("coat", randi())) % COATS[kind].size()]
		_coat(model, coat[0])
		_hang(coat[1])
		if kind == "ghost":
			_fade(model, coat[0])
	if kind in ["fire", "ice"]:
		_light(Color("ff7028") if kind == "fire" else Color("60b8ff"), 3.5, 1.6)

static var _coats := {}

func _coat(model: Node3D, color: String) -> void:
	if color == "ffffff":
		return
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i) as StandardMaterial3D
			if mat == null or not mat.resource_name.begins_with("hide"):
				continue
			var key := "%s %d %s" % [mat.get_instance_id(), i, color]
			if not _coats.has(key):
				var n: StandardMaterial3D = mat.duplicate()
				n.albedo_color *= Color(color.trim_prefix("!")) * (2.4 if color.begins_with("!") else 1.0)     # with a ! far lighter than he was
				n.albedo_color.a = 1.0
				_coats[key] = n
			m.set_surface_override_material(i, _coats[key])

## Small things that make one of them somebody.
func _hang(what: String) -> void:
	var at: Vector3 = NECK[kind]
	var big := 1.0 if kind != "bear" else 1.35
	var list := []
	match what:
		"collar":      # somebody's, once
			list.append({"shape": "ring", "size": [0.44 * big, 0.7 * big, 0.5 * big], "at": [0, 0, 0], "color": "4a2c1c", "lean": 70.0})
			for i in 7:
				var a := i * TAU / 7.0
				list.append({"shape": "cone", "size": [0.05, 0.11, 0.05], "at": [cos(a) * 0.24 * big, sin(a) * 0.26 * big, 0.04], "color": "b8bcc4", "tilt": rad_to_deg(a) - 90.0})
		"rag":
			list.append({"shape": "ring", "size": [0.44 * big, 0.7 * big, 0.5 * big], "at": [0, 0, 0], "color": "b02c28", "lean": 70.0})
			list.append({"shape": "box", "size": [0.16, 0.2, 0.02], "at": [0.02, -0.27, 0.16], "color": "b02c28", "tilt": 45.0})
		"honey":       # he has been at somebody's hives
			list.append({"shape": "cylinder", "size": [0.3, 0.24, 0.3], "at": [0, 0.42, 0.12], "color": "c08838", "tilt": 12.0})
			list.append({"shape": "cylinder", "size": [0.34, 0.05, 0.34], "at": [0.02, 0.54, 0.12], "color": "8a5a24", "tilt": 12.0})
			for i in 4:
				list.append({"shape": "sphere", "size": [0.05, 0.12, 0.05], "at": [0.13 * cos(i * 1.6), 0.3 - 0.03 * i, 0.12 + 0.13 * sin(i * 1.6)], "color": "ffb020", "glow": 0.5})
		"chain":
			for i in 9:
				list.append({"shape": "ring", "size": [0.1, 0.2, 0.1], "at": [0.28 * sin(i * 0.7), -0.25 - 0.06 * i, 0.26 * cos(i * 0.7)], "color": "7c8290", "tilt": 90.0 * (i % 2)})
			list.append({"shape": "sphere", "size": [0.2, 0.2, 0.2], "at": [-0.1, -0.86, 0.34], "color": "3c4048"})
		"tophat":
			list.append({"shape": "cylinder", "size": [0.44, 0.03, 0.44], "at": [0, 0.46, 0.02], "color": "241c2c", "tilt": 9.0})
			list.append({"shape": "cylinder", "size": [0.28, 0.3, 0.28], "at": [-0.02, 0.61, 0.02], "color": "241c2c", "tilt": 9.0})
			list.append({"shape": "cylinder", "size": [0.29, 0.06, 0.29], "at": [-0.01, 0.5, 0.02], "color": "a03040", "tilt": 9.0})
		"bucket":      # from a well that is not there any more
			list.append({"shape": "cylinder", "size": [0.5, 0.36, 0.5], "at": [-0.04, 0.5, 0.08], "color": "5a636c", "tilt": 10.0})
			for y: float in [0.38, 0.6]:
				list.append({"shape": "cylinder", "size": [0.54, 0.05, 0.54], "at": [-0.04 - 0.18 * (y - 0.5), y, 0.08], "color": "7a4a2c", "tilt": 10.0})
		"moss":
			for i in 12:
				var a := i * 2.4
				list.append({"shape": "sphere", "size": [0.22 - 0.01 * i, 0.09, 0.2], "at": [0.4 * cos(a), 0.02 + 0.03 * (i % 3), 0.28 * sin(a)], "color": ["5c8a34", "48702c", "7aa040"][i % 3]})
	for p: Dictionary in list:
		var one := Shapes.part(p)
		one.position += at
		one.rotation.x = deg_to_rad(p.get("lean", 0.0))
		_body.add_child(one)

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
func _fade(model: Node3D, color: String) -> void:
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i) as StandardMaterial3D
			if mat.resource_name.begins_with("wet"):
				continue   # the holes in his head stay black
			var key := "%d %s" % [mat.get_instance_id(), color]
			if not _mist.has(key):
				var n: StandardMaterial3D = mat.duplicate()
				n.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
				n.albedo_color = Color(n.albedo_color * Color(color), 0.62)
				n.emission_enabled = true
				if mat.emission_enabled == false:
					n.emission = Color("2c6a78") if color == "ffffff" else Color(color).darkened(0.5)
					n.emission_energy_multiplier = 0.5
				_mist[key] = n
			m.set_surface_override_material(i, _mist[key])
	_light(Color("80e0e8") if color == "ffffff" else Color(color), 2.6, 0.7)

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

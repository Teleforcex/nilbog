class_name Customer
extends Node3D
## Walks up to the counter, waits, and takes the first loose thing that reaches them.

signal arrived(who: Customer)
signal given(who: Customer, item: Item)

var id := ""
var data: Dictionary
var asks := ""
var slot := 0
var waiting := false
var patience := 0.0
var patience_full := 1.0
var _goal := Vector3.ZERO
var _speed := 2.2
var _moving := false
var _leaving := false
var _time := randf() * 9.0
var _talk := 0.0
var _joy := 0.0
var _body := Node3D.new()
var _lift := 0.0   # short customers stand on a crate at the desk
var _up := 0.0
var _crate: Node3D
var _mouth: Node3D
var _area := Area3D.new()

func setup(customer_id: String, d: Dictionary, words: String, speed: float, wait: float) -> void:
	id = customer_id
	data = d
	asks = words
	name = customer_id
	_speed = speed
	patience_full = wait
	patience = wait
	add_child(_body)
	_build()
	var h: float = d.height
	_lift = maxf(0.0, 1.45 - h)
	if _lift > 0.0:
		_crate = Shapes.part({"shape": "box", "size": [0.7, _lift, 0.55], "at": [0, _lift / 2, 0], "color": "8a6038"})
		_crate.hide()
		add_child(_crate)
	var col := CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	col.shape.size = Vector3(0.95, h + _lift + 0.7, 0.7)
	col.position.y = (h + _lift) * 0.5
	_area.add_child(col)
	add_child(_area)

func _add(shape: String, size: Array, at: Array, color: String, tilt := 0.0, glow := 0.0) -> Node3D:
	var n := Shapes.part({"shape": shape, "size": size, "at": at, "color": color, "tilt": tilt, "glow": glow})
	_body.add_child(n)
	return n

func _build() -> void:
	var h: float = data.height
	var skin: String = data.skin
	var coat: String = data.color
	var w := clampf(0.36 + h * 0.13, 0.4, 0.75)
	var head := h * 0.86
	var r := clampf(h * 0.24, 0.26, 0.48)
	_add("capsule", [w, h * 0.78, w * 0.85], [0, h * 0.38, 0], coat)
	_add("cylinder", [w * 1.12, h * 0.3, w], [0, h * 0.16, 0], coat)
	for s in [-1, 1]:
		_add("capsule", [w * 0.24, h * 0.42, w * 0.24], [s * w * 0.58, h * 0.44, 0.1], coat, s * 14.0)
		_add("sphere", [w * 0.26, w * 0.26, w * 0.26], [s * w * 0.68, h * 0.25, 0.14], skin)
		_add("sphere", [w * 0.34, 0.12, w * 0.5], [s * w * 0.28, 0.05, 0.08], "241c18")
	var front := r * 0.47
	if data.hat != "headless":
		_add("sphere", [r, r * 1.08, r], [0, head, 0], skin)
		for s in [-1, 1]:
			_add("sphere", [r * 0.24, r * 0.28, r * 0.14], [s * r * 0.22, head + r * 0.08, front * 0.88], "f6f2e8")
			_add("sphere", [r * 0.12, r * 0.16, r * 0.1], [s * r * 0.2, head + r * 0.07, front * 1.03], "14100e")
			_add("box", [r * 0.28, r * 0.06, r * 0.08], [s * r * 0.22, head + r * 0.29, front * 0.95], "3a2a20", s * 10.0)
		_mouth = _add("sphere", [r * 0.3, r * 0.08, r * 0.1], [0, head - r * 0.28, front * 0.86], "4a1a1a")
		if data.get("snout", 0):
			_add("sphere", [r * 0.5, r * 0.34, r * 0.7], [0, head - r * 0.1, front], skin)
			_add("sphere", [r * 0.14, r * 0.12, r * 0.12], [0, head - r * 0.02, front + r * 0.34], "1c1414")
		else:
			_add("sphere", [r * 0.2, r * 0.24, r * 0.26], [0, head - r * 0.07, front * 1.05], skin)
	if data.get("beard", 0):
		_add("cone", [r * 0.8, r * 1.1, r * 0.5], [0, head - r * 0.75, r * 0.26], "c8c4b8", 180.0)
	if data.get("moustache", 0):
		for s in [-1, 1]:
			_add("capsule", [r * 0.2, r * 0.55, r * 0.18], [s * r * 0.24, head - r * 0.2, front * 1.2 + (r * 0.3 if data.get("snout", 0) else 0.0)], "0e0a08", s * 68.0)
	_hat(head + r * 0.45, r)
	if data.get("ghost", 0):
		for n in _body.get_children():
			var m: StandardMaterial3D = n.mesh.material
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color.a = 0.45
			m.emission_enabled = true
			m.emission = Color("90b0ff")
			m.emission_energy_multiplier = 0.4

func _hat(y: float, r: float) -> void:
	match data.hat:
		"helmet":
			_add("sphere", [r * 1.18, r * 1.1, r * 1.18], [0, y - r * 0.1, -0.03], "aab4bd")
			_add("box", [0.05, r * 0.6, r * 1.0], [0, y + r * 0.6, 0], "b83232")
		"veil":
			_add("cone", [r * 1.3, r * 1.9, r * 1.2], [0, y + r * 0.1, -0.08], "2c1f3a")
			_add("sphere", [r * 0.3, r * 0.3, r * 0.3], [r * 0.45, y + r * 0.1, r * 0.25], "b03060")
		"horns":
			for s in [-1, 1]:
				_add("cone", [r * 0.28, r * 0.85, r * 0.28], [s * r * 0.36, y + r * 0.2, 0], "f0dfb0", -s * 22.0)
				_add("box", [r * 1.3, r * 1.5, 0.04], [s * r * 1.3, y - r * 2.0, -0.25], data.color, s * 35.0)
		"hood", "shawl":
			_add("sphere", [r * 1.3, r * 1.35, r * 1.1], [0, y - r * 0.38, -r * 0.24], data.color)
			if data.hat == "shawl":
				for s in [-1, 1]:
					_add("cone", [r * 0.3, r * 1.0, r * 0.16], [s * r * 0.78, y - r * 0.4, 0.02], data.skin, -s * 78.0)
				_add("box", [0.16, 0.1, 0.02], [r * 0.7, y - r * 2.0, 0.24], "f0d890", 0.0, 0.5)
		"cap":
			_add("sphere", [r * 1.1, r * 0.6, r * 1.1], [0, y, 0], "6a4a2c")
			_add("box", [r * 0.8, r * 0.08, r * 0.5], [0, y - r * 0.05, r * 0.6], "54391f")
		"bonnet":
			_add("sphere", [r * 1.25, r * 1.0, r * 1.15], [0, y - r * 0.15, -r * 0.15], "f0eadc")
		"antennae":
			for s in [-1, 1]:
				_add("cylinder", [0.02, r * 1.2, 0.02], [s * r * 0.35, y + r * 0.5, 0], "5a4a3a", -s * 25.0)
				_add("sphere", [0.08, 0.08, 0.08], [s * r * 0.62, y + r * 1.05, 0], "5a4a3a")
				_add("sphere", [r * 2.0, r * 2.8, 0.04], [s * r * 1.3, y - r * 2.0, -0.24], "c8b890", s * 20.0)
		"straw":
			_add("cylinder", [r * 2.1, 0.03, r * 2.1], [0, y - r * 0.05, 0], "d8b860")
			_add("cylinder", [r * 1.0, r * 0.5, r * 1.0], [0, y + r * 0.2, 0], "d8b860")
		"widow":
			_add("sphere", [r * 1.06, r * 0.7, r * 1.04], [0, y - r * 0.1, -0.04], "101014")
			for s in [-1, 1]:
				_add("cone", [r * 0.9, r * 1.4, 0.05], [s * r * 0.75, y - r * 1.5, -0.1], "701828", -s * 18.0)
		"bow":
			_add("sphere", [r * 1.1, r * 0.8, r * 1.1], [0, y - r * 0.1, -0.03], "a8602c")
			for s in [-1, 1]:
				_add("cone", [r * 0.4, r * 0.4, r * 0.2], [s * r * 0.2, y + r * 0.35, 0], "e04870", s * 90.0)
		"witch":
			_add("cylinder", [r * 2.0, 0.04, r * 2.0], [0, y - r * 0.05, 0], "241a34")
			_add("cone", [r * 1.1, r * 2.0, r * 1.1], [0, y + r * 0.9, 0], "241a34")
		"feathercap":
			_add("sphere", [r * 1.2, r * 0.5, r * 1.2], [0, y, 0], "2c6a50")
			_add("sphere", [0.05, r * 1.4, r * 0.2], [r * 0.45, y + r * 0.6, 0], "f0e0f0", -25.0)
		"goggles":
			_add("sphere", [r * 1.1, r * 0.8, r * 1.1], [0, y - r * 0.05, -0.03], "70482a")
			for s in [-1, 1]:
				_add("sphere", [r * 0.36, r * 0.36, r * 0.2], [s * r * 0.22, y, r * 0.5], "80d0e0", 0.0, 0.6)
		"bowler":
			_add("cylinder", [r * 1.5, 0.03, r * 1.5], [0, y - r * 0.02, 0], "1c1c22")
			_add("sphere", [r * 1.0, r * 1.0, r * 1.0], [0, y + r * 0.1, 0], "1c1c22")
		"tophat":
			_add("cylinder", [r * 1.5, 0.03, r * 1.5], [0, y - r * 0.02, 0], "1c1c22")
			_add("cylinder", [r * 0.95, r * 1.1, r * 0.95], [0, y + r * 0.5, 0], "1c1c22")
			_add("cylinder", [r * 0.98, r * 0.2, r * 0.98], [0, y + r * 0.12, 0], "a03040")
		"chef":
			_add("cylinder", [r * 0.95, r * 0.7, r * 0.95], [0, y + r * 0.2, 0], "fbfaf4")
			_add("sphere", [r * 1.4, r * 0.8, r * 1.4], [0, y + r * 0.7, 0], "fbfaf4")
		"ears":
			for s in [-1, 1]:
				_add("cone", [r * 0.45, r * 0.6, r * 0.25], [s * r * 0.32, y + r * 0.15, 0], data.skin, -s * 12.0)
			_add("capsule", [0.14, 0.7, 0.14], [0.3, 0.4, -0.3], data.skin, -35.0)

func walk_to(goal: Vector3, leaving := false) -> void:
	_goal = goal
	_moving = true
	if _crate:
		_crate.hide()
	_leaving = leaving

func talk(text: String) -> void:
	_talk = clampf(text.length() * 0.045, 0.8, 3.5)

func react(coins: int) -> void:
	_joy = 1.2 if coins >= 4 else 0.0
	if coins == 0:
		create_tween().tween_property(_body, "scale", Vector3(1.06, 0.9, 1.06), 0.3)

func carry(thing: Node3D) -> void:
	_body.add_child(thing)
	thing.position = Vector3(0.1, float(data.height) * 0.45, 0.42)
	thing.scale = Vector3.ONE * 0.8

func take(item: Item) -> void:
	if waiting:
		waiting = false
		given.emit(self, item)

func _physics_process(delta: float) -> void:
	_time += delta
	_talk -= delta
	_joy -= delta
	if _mouth:
		_mouth.scale.y = (0.035 + 0.05 * absf(sin(_time * 16.0))) if _talk > 0.0 else 0.025
	_up = move_toward(_up, 0.0 if _moving else _lift, delta * 4.0)
	_body.position.y = _up + absf(sin(_time * 9.0)) * (0.07 if _moving else 0.0) + absf(sin(_time * 8.0)) * 0.25 * clampf(_joy, 0.0, 1.0)
	_body.rotation.z = sin(_time * 1.7) * 0.02
	if waiting:
		patience -= delta
		for b in _area.get_overlapping_bodies():
			if b is Item and not b.held:
				take(b)
				break
	if _moving:
		var way := _goal - position
		if way.length() > 0.01:
			_body.rotation.y = lerp_angle(_body.rotation.y, atan2(way.x, way.z), minf(1.0, delta * 6.0))
		position = position.move_toward(_goal, _speed * delta)
		if position.is_equal_approx(_goal):
			_moving = false
			if _crate:
				_crate.show()
			if _leaving:
				queue_free()
			else:
				arrived.emit(self)
	else:
		_body.rotation.y = lerp_angle(_body.rotation.y, 0.0, minf(1.0, delta * 6.0))

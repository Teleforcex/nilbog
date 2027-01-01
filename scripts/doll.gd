class_name Doll
extends Node3D
## A little person out of simple shapes: walks, hops, swings, loses its pants.

var tall := 1.2
var moving := false
var joy := 0.0
var _time := randf() * 9.0
var _legs: Array[Node3D] = []
var _arm := Node3D.new()
var _pants: Array[Node3D] = []
var _body := Node3D.new()

func _add(shape: String, size: Array, at: Array, color: String, parent: Node3D = _body, tilt := 0.0, glow := 0.0) -> Node3D:
	var n := Shapes.part({"shape": shape, "size": size, "at": at, "color": color, "tilt": tilt, "glow": glow})
	parent.add_child(n)
	return n

func build(d: Dictionary) -> void:
	add_child(_body)
	tall = d.height
	var h := tall
	var r := h * 0.36
	var w := h * 0.34
	for s in [-1, 1]:
		var leg := Node3D.new()
		leg.position = Vector3(s * w * 0.27, h * 0.27, 0)
		_body.add_child(leg)
		_add("capsule", [w * 0.3, h * 0.28, w * 0.3], [0, -h * 0.11, 0], d.skin, leg)
		_add("sphere", [w * 0.36, h * 0.08, w * 0.52], [0, -h * 0.23, 0.04], "2a1f18", leg)
		if d.has("pants"):
			_pants.append(_add("cylinder", [w * 0.42, h * 0.2, w * 0.42], [0, -h * 0.07, 0], d.pants, leg))
		_legs.append(leg)
	_add("cylinder", [w * 0.98, h * 0.15, w * 0.8], [0, h * 0.28, 0], "f6f2ee")  # boxers
	for p in [[-0.25, 0.3, 0.37], [0.22, 0.26, 0.38], [0.0, 0.31, 0.41], [-0.2, 0.28, -0.38], [0.2, 0.3, -0.38]]:
		_heart(Vector3(w * p[0], h * p[1], w * p[2]), h * 0.045)
	if d.has("pants"):
		_pants.append(_add("cylinder", [w * 1.06, h * 0.17, w * 0.9], [0, h * 0.28, 0], d.pants))
	_add("capsule", [w, h * 0.42, w * 0.78], [0, h * 0.5, 0], d.color)
	_add("capsule", [w * 0.28, h * 0.32, w * 0.28], [-w * 0.6, h * 0.48, 0.02], d.skin, _body, -14)
	_arm.position = Vector3(w * 0.58, h * 0.58, 0)
	_body.add_child(_arm)
	_add("capsule", [w * 0.28, h * 0.32, w * 0.28], [0, -h * 0.08, 0.05], d.skin, _arm, 14)
	if d.get("tool", "sword") == "pan":
		_add("cylinder", [0.06, 0.36, 0.06], [0.06, 0.1, 0.1], "5a3a22", _arm)
		_add("sphere", [0.4, 0.4, 0.09], [0.06, 0.44, 0.1], "30343c", _arm)
	else:
		_add("box", [0.06, 0.55, 0.03], [0.06, 0.2, 0.1], "c8d2da", _arm)
		_add("box", [0.2, 0.04, 0.05], [0.06, -0.05, 0.1], "a07830", _arm)
	var head := h * 0.84
	_add("sphere", [r, r, r], [0, head, 0], d.skin)
	for s in [-1, 1]:
		_add("sphere", [r * 0.26, r * 0.3, r * 0.14], [s * r * 0.2, head + r * 0.06, r * 0.43], "fbf7ea")
		_add("sphere", [r * 0.13, r * 0.17, r * 0.1], [s * r * 0.18, head + r * 0.05, r * 0.5], "14100e")
	_add("sphere", [r * 0.2, r * 0.2, r * 0.28], [0, head - r * 0.1, r * 0.5], d.skin)
	match d.hat:
		"helmet":
			_add("sphere", [r * 1.12, r * 0.95, r * 1.12], [0, head + r * 0.2, -0.03], "aab4bd")
			_add("box", [0.05, r * 0.4, r * 0.9], [0, head + r * 0.72, 0], "c03a3a")
		"goblin":
			for s in [-1, 1]:
				_add("cone", [r * 0.34, r * 0.95, r * 0.16], [s * r * 0.82, head + r * 0.1, 0], d.skin, _body, -s * 75.0)
			_add("sphere", [r * 0.3, r * 0.25, r * 0.3], [0, head + r * 0.5, 0], "2c3a18")

func _heart(at: Vector3, s: float) -> void:
	for x in [-0.45, 0.45]:
		_add("sphere", [s, s, s * 0.5], [at.x + x * s, at.y + s * 0.3, at.z], "d8203c")
	_add("sphere", [s * 1.1, s * 1.3, s * 0.5], [at.x, at.y - s * 0.3, at.z], "d8203c")

func swing() -> void:
	var t := create_tween()
	t.tween_property(_arm, "rotation:x", 1.9, 0.09)
	t.tween_property(_arm, "rotation:x", 0.0, 0.22)

## Off they come. Returns false if there were none left to lose.
func drop_pants(onto: Node3D) -> bool:
	if _pants.is_empty():
		return false
	var heap := Node3D.new()
	onto.add_child(heap)
	heap.global_position = global_position + Vector3.UP * 0.3
	for p in _pants:
		p.reparent(heap)
	_pants.clear()
	var t := heap.create_tween()
	t.tween_property(heap, "position:y", 1.3, 0.2).set_ease(Tween.EASE_OUT)
	t.tween_property(heap, "position:y", -0.1, 0.35).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(heap, "rotation:x", 1.4, 0.35)
	return true

func feather() -> void:
	for i in 14:
		var a := randf() * TAU
		_add("sphere", [0.07, 0.2, 0.03], [cos(a) * tall * 0.19, randf_range(0.3, 0.95) * tall, sin(a) * tall * 0.19], "fdfbf2", _body, randf_range(-70, 70))

func _process(delta: float) -> void:
	_time += delta
	joy -= delta
	for i in 2:
		_legs[i].rotation.x = sin(_time * 13.0 + i * PI) * 0.75 if moving else 0.0
	_body.position.y = absf(sin(_time * 13.0)) * 0.06 * float(moving) + absf(sin(_time * 9.0)) * 0.3 * clampf(joy, 0.0, 1.0)

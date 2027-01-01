class_name Doll
extends Node3D
## A little person out of simple shapes: walks, hops, swings, loses its pants.

var tall := 1.2
var moving := false
var joy := 0.0
var _time := randf() * 9.0
var _legs: Array[Node3D] = []
var _arm := Node3D.new()
var _off := {}       # pants, robe, crown: what can come off
var _worn := {}      # slot -> node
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
			_loose("pants", _add("cylinder", [w * 0.42, h * 0.2, w * 0.42], [0, -h * 0.07, 0], d.pants, leg))
		_legs.append(leg)
	var hearts: bool = d.get("boxers", "") == "hearts"
	_add("cylinder", [w * 0.98, h * 0.15, w * 0.8], [0, h * 0.28, 0], "f6f2ee" if hearts else ["b8c8d8", "d8c8a8", "c0d0b0"].pick_random())
	for p in [[-0.25, 0.3, 0.37], [0.22, 0.26, 0.38], [0.0, 0.31, 0.41], [-0.2, 0.28, -0.38], [0.2, 0.3, -0.38]]:
		if hearts:
			_heart(Vector3(w * p[0], h * p[1], w * p[2]), h * 0.045)
	if d.has("pants"):
		_loose("pants", _add("cylinder", [w * 1.06, h * 0.17, w * 0.9], [0, h * 0.28, 0], d.pants))
	_add("capsule", [w, h * 0.42, w * 0.78], [0, h * 0.5, 0], d.color)
	_add("capsule", [w * 0.28, h * 0.32, w * 0.28], [-w * 0.6, h * 0.48, 0.02], d.skin, _body, -14)
	_arm.position = Vector3(w * 0.58, h * 0.58, 0)
	_body.add_child(_arm)
	_add("capsule", [w * 0.28, h * 0.32, w * 0.28], [0, -h * 0.08, 0.05], d.skin, _arm, 14)
	if d.has("cape"):
		_add("box", [w * 1.1, h * 0.5, 0.04], [0, h * 0.45, -w * 0.46], d.cape)
	_tool(d.get("tool", "sword"))
	var head := h * 0.84
	_add("sphere", [r, r, r], [0, head, 0], d.skin)
	for s in [-1, 1]:
		_add("sphere", [r * 0.26, r * 0.3, r * 0.14], [s * r * 0.2, head + r * 0.06, r * 0.43], "fbf7ea")
		_add("sphere", [r * 0.13, r * 0.17, r * 0.1], [s * r * 0.18, head + r * 0.05, r * 0.5], "14100e")
	_add("sphere", [r * 0.2, r * 0.2, r * 0.28], [0, head - r * 0.1, r * 0.5], d.skin)
	_hat(d, head, r, w, h)

func _tool(tool: String) -> void:
	match tool:
		"pan":
			_add("cylinder", [0.06, 0.36, 0.06], [0.06, 0.1, 0.1], "5a3a22", _arm)
			_add("sphere", [0.4, 0.4, 0.09], [0.06, 0.44, 0.1], "30343c", _arm)
		"staff":
			_add("cylinder", [0.05, 1.1, 0.05], [0.06, 0.15, 0.1], "6a4a2c", _arm)
			_add("sphere", [0.17, 0.17, 0.17], [0.06, 0.74, 0.1], "80c0ff", _arm, 0.0, 2.0)
		"mace":
			_add("cylinder", [0.05, 0.45, 0.05], [0.06, 0.12, 0.1], "6a4a2c", _arm)
			_add("sphere", [0.2, 0.2, 0.2], [0.06, 0.38, 0.1], "d8b850", _arm)
		"fork":
			_add("cylinder", [0.05, 1.0, 0.05], [0.06, 0.1, 0.1], "8a6a3c", _arm)
			for x in [-0.07, 0.0, 0.07]:
				_add("box", [0.025, 0.2, 0.025], [0.06 + x, 0.68, 0.1], "a8aeb4", _arm)
		_:
			_add("box", [0.06, 0.3 if tool == "dagger" else 0.55, 0.03], [0.06, 0.2, 0.1], "c8d2da", _arm)
			_add("box", [0.2, 0.04, 0.05], [0.06, -0.05, 0.1], "a07830", _arm)

func _loose(what: String, n: Node3D) -> void:
	if not _off.has(what):
		_off[what] = []
	_off[what].append(n)

func _hat(d: Dictionary, head: float, r: float, w: float, h: float) -> void:
	var metal := "e0b848" if d.get("gold", false) else "aab4bd"
	match d.hat:
		"helmet":
			_add("sphere", [r * 1.12, r * 0.95, r * 1.12], [0, head + r * 0.2, -0.03], metal)
			_add("box", [0.05, r * 0.4, r * 0.9], [0, head + r * 0.72, 0], "c03a3a")
		"knight":
			_add("sphere", [r * 1.2, r * 1.2, r * 1.2], [0, head + r * 0.1, -0.05], "e0b848")
			_add("sphere", [0.08, r * 1.0, r * 0.3], [0, head + r * 0.95, -0.08], "9a2034" if d.get("gold", false) else "f0f0f0")
			for s in [-1, 1]:
				_add("sphere", [w * 0.5, w * 0.4, w * 0.5], [s * w * 0.58, h * 0.64, 0], "e0b848")
		"hood":
			_add("sphere", [r * 1.25, r * 1.25, r * 1.1], [0, head + r * 0.1, -r * 0.2], d.color)
			_add("box", [r * 0.9, r * 0.2, 0.04], [0, head + r * 0.06, r * 0.41], "1c1a22")
		"wizard":
			_add("cylinder", [r * 1.9, 0.04, r * 1.9], [0, head + r * 0.36, 0], d.color)
			_add("cone", [r * 1.0, r * 1.7, r * 1.0], [0, head + r * 1.15, 0], d.color)
			_add("cone", [r * 0.7, r * 1.1, r * 0.4], [0, head - r * 0.65, r * 0.3], "e8e8ee", _body, 180.0)
		"mitre":
			_add("sphere", [r * 0.95, r * 1.5, r * 0.6], [0, head + r * 0.6, 0], "fbf7ea")
			_add("box", [r * 0.14, r * 0.7, 0.03], [0, head + r * 0.75, r * 0.3], "d8b040")
		"straw":
			_add("cylinder", [r * 1.9, 0.03, r * 1.9], [0, head + r * 0.38, 0], "d8b860")
			_add("cylinder", [r * 0.9, r * 0.4, r * 0.9], [0, head + r * 0.55, 0], "d8b860")
		"crown":
			_add("sphere", [r * 1.04, r * 0.8, r * 1.0], [0, head + r * 0.2, -0.04], "b06a30")
			_loose("crown", _add("cylinder", [r * 1.1, r * 0.35, r * 1.1], [0, head + r * 0.6, 0], "f0c038", _body, 0.0, 0.4))
			for k in 5:
				var a := k * TAU / 5
				_loose("crown", _add("cone", [r * 0.24, r * 0.4, r * 0.24], [sin(a) * r * 0.46, head + r * 0.92, cos(a) * r * 0.46], "f0c038", _body, 0.0, 0.4))
			_loose("robe", _add("cylinder", [w * 1.35, h * 0.44, w * 1.15], [0, h * 0.44, -0.02], d.color))
			_loose("robe", _add("cylinder", [w * 1.45, h * 0.07, w * 1.25], [0, h * 0.24, -0.02], "fbf7ea"))
			_loose("robe", _add("sphere", [w * 1.3, h * 0.12, w * 1.1], [0, h * 0.66, 0], "fbf7ea"))
		"goblin":
			for s in [-1, 1]:
				_add("cone", [r * 0.34, r * 0.95, r * 0.16], [s * r * 0.82, head + r * 0.1, 0], d.skin, _body, -s * 75.0)
			_add("sphere", [r * 0.3, r * 0.25, r * 0.3], [0, head + r * 0.5, 0], "2c3a18")

func bare() -> void:
	for slot in _worn:
		_worn[slot].queue_free()
	_worn.clear()

## Nilbog puts something on; what was in that place comes off.
func wear(slot: String, what: String, color: String) -> void:
	if _worn.has(slot):
		_worn[slot].queue_free()
	var n := Node3D.new()
	_body.add_child(n)
	_worn[slot] = n
	var h := tall
	var r := h * 0.36
	var w := h * 0.34
	var top := h * 0.84
	match slot:
		"head":
			match what:
				"pointy":
					_add("cylinder", [r * 1.9, 0.04, r * 1.9], [0, top + r * 0.4, 0], color, n)
					_add("cone", [r * 1.0, r * 1.6, r * 1.0], [0, top + r * 1.15, 0], color, n, 8.0)
				"bucket":
					_add("cylinder", [r * 1.15, r * 0.9, r * 1.15], [0, top + r * 0.55, 0], color, n)
				"crown":
					_add("cylinder", [r * 1.1, r * 0.35, r * 1.1], [0, top + r * 0.6, 0], color, n, 0.0, 0.5)
				_:
					_add("sphere", [r * 1.15, r * 0.95, r * 1.15], [0, top + r * 0.25, -0.03], color, n)
		"body":
			_add("capsule", [w * 1.1, h * 0.36, w * 0.9], [0, h * 0.5, 0], color, n)
			if what == "pauldrons":
				for s in [-1, 1]:
					_add("sphere", [w * 0.6, w * 0.45, w * 0.6], [s * w * 0.62, h * 0.66, 0], color, n)
		"legs":
			_add("cylinder", [w * 1.12, h * 0.18, w * 0.98], [0, h * 0.27, 0], color, n)
		"feet":
			for s in [-1, 1]:
				_add("sphere", [w * 0.5, h * 0.13, w * 0.7], [s * w * 0.27, h * 0.05, 0.05], color, n)

func _heart(at: Vector3, s: float) -> void:
	for x in [-0.45, 0.45]:
		_add("sphere", [s, s, s * 0.5], [at.x + x * s, at.y + s * 0.3, at.z], "d8203c")
	_add("sphere", [s * 1.1, s * 1.3, s * 0.5], [at.x, at.y - s * 0.3, at.z], "d8203c")

func play(_what: String, _speed := 1.0) -> void:
	set_process(true)
	rotation.x = 0.0

func die() -> void:
	moving = false
	set_process(false)
	create_tween().tween_property(self, "rotation:x", -PI / 2, 0.3).set_ease(Tween.EASE_IN)

## Stands still for a blink when a blow lands.
func hold(_seconds: float) -> void:
	pass

func drop() -> void:
	pass

func attack(_what: String, _lands: float, _lasts: float) -> void:
	swing()

func swing() -> void:
	var t := create_tween()
	t.tween_property(_arm, "rotation:x", 1.9, 0.09)
	t.tween_property(_arm, "rotation:x", 0.0, 0.22)

## Off it comes: pants, robe or crown. Returns false if it was gone already.
func take_off(what: String, onto: Node3D) -> bool:
	if not _off.has(what):
		return false
	var heap := Node3D.new()
	onto.add_child(heap)
	heap.global_position = global_position + Vector3.UP * 0.3
	for p in _off[what]:
		p.reparent(heap)
	_off.erase(what)
	var t := heap.create_tween()
	t.tween_property(heap, "position:y", 1.4, 0.2).set_ease(Tween.EASE_OUT)
	t.tween_property(heap, "position:y", -0.1, 0.35).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(heap, "rotation:x", 1.4, 0.35)
	t.tween_interval(25.0)
	t.tween_callback(heap.queue_free)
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

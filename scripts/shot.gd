class_name Shot
extends Node3D
## Something a trap throws at one hero. Forks, porridge and wasps follow him; soup comes down where he was going.

signal landed(at: Vector3, who: Hero)

var looks := "fork"
var speed := 10.0
var who: Hero
var lob := false
var from := Vector3.ZERO
var to := Vector3.ZERO
var through := 0.0          # so far it flies, whoever is in the way
var house: House
var heroes: Array[Hero]
var _had := []
var _time := 0.0
var _flight := 1.0
var _body := Node3D.new()

func _ready() -> void:
	add_child(_body)
	match looks:
		"fork":
			for x in [-0.05, 0.0, 0.05]:
				_bit("box", [0.018, 0.018, 0.16], [x, 0, 0.16], "d8d0c0")
			_bit("box", [0.13, 0.02, 0.03], [0, 0, 0.08], "d8d0c0")
			_bit("box", [0.03, 0.02, 0.26], [0, 0, -0.06], "b0a890")
		"porridge":
			_bit("sphere", [0.26, 0.2, 0.34], [0, 0, 0], "d8c8a0")
			_bit("sphere", [0.12, 0.1, 0.14], [0.08, 0.05, -0.2], "d8c8a0")
		"wasps":
			for i in 6:
				_bit("sphere", [0.07, 0.07, 0.1], [cos(i * 2.1) * 0.2, sin(i * 1.7) * 0.16, sin(i * 2.9) * 0.2], "f0b820" if i % 2 else "2a1a08")
		"bone":
			_bit("capsule", [0.06, 0.06, 0.36], [0, 0, 0], "f0e6cc")
			for end in [-0.17, 0.17]:
				for x in [-0.035, 0.035]:
					_bit("sphere", [0.08, 0.07, 0.08], [x, 0, end], "f0e6cc")
		"spear":
			_bit("cylinder", [0.045, 0.045, 1.5], [0, 0, 0], "6a4a2c")
			_body.get_child(-1).rotation.x = PI / 2
			_bit("box", [0.11, 0.03, 0.2], [0, 0, 0.8], "b8c0c8")
			_bit("cone", [0.11, 0.24, 0.03], [0, 0, 1.0], "d0d8e0")
			_body.get_child(-1).rotation.x = PI / 2
			_bit("box", [0.14, 0.14, 0.05], [0, 0, 0.66], "a02020")
		"dart":
			_bit("box", [0.018, 0.018, 0.26], [0, 0, 0.05], "3a2a1a")
			_bit("sphere", [0.05, 0.05, 0.07], [0, 0, 0.19], "70e040")
			_bit("cone", [0.1, 0.12, 0.1], [0, 0, -0.1], "c03828")
			_body.get_child(-1).rotation.x = PI / 2
		"frost":
			for i in 5:
				_bit("sphere", [0.16, 0.14, 0.2], [cos(i * 2.4) * 0.12, sin(i * 1.9) * 0.1, sin(i * 3.1) * 0.14], ["c8ecff", "90d0f8"][i % 2])
		"soup":
			_bit("sphere", [0.36, 0.3, 0.36], [0, 0, 0], "7a9a30")
	position = from
	if lob:
		_flight = maxf(0.5, from.distance_to(who.position) / speed)
		to = who.position
	else:
		to = who.position + Vector3.UP * 0.8
	if through > 0.0:
		to = from + (to - from).normalized() * through
		look_at_from_position(from, from * 2.0 - to)

func _bit(shape: String, size: Array, at: Array, color: String) -> void:
	_body.add_child(Shapes.part({"shape": shape, "size": size, "at": at, "color": color}))

func _physics_process(delta: float) -> void:
	_time += delta
	if lob:
		var t := minf(1.0, _time / _flight)
		position = from.lerp(to, t) + Vector3.UP * sin(t * PI) * 2.6
		_body.rotation.x += delta * 6.0
		if t >= 1.0:
			landed.emit(to, null)
			queue_free()
		return
	if through > 0.0:
		position = position.move_toward(to, speed * delta)
		for h: Hero in heroes.duplicate():
			if h.is_up() and h not in _had and Vector2(h.position.x - position.x, h.position.z - position.z).length() < 0.55:
				_had.append(h)
				landed.emit(h.position, h)
		if position.distance_to(to) < 0.05 or house.grid.is_in_boundsv(house.cell(position)) and house.grid.is_point_solid(house.cell(position)) and _time > 0.1:
			set_physics_process(false)   # stuck in the wall for a while
			get_tree().create_timer(1.5, false).timeout.connect(queue_free)
		return
	if is_instance_valid(who) and who.is_up():
		to = who.position + Vector3.UP * 0.8
	elif looks == "wasps" or not is_instance_valid(who):
		queue_free()   # nobody left to be angry at
		return
	var way := to - position
	if looks == "wasps":
		_body.rotation.y += delta * 9.0
	elif way.length() > 0.05 and absf(way.normalized().y) < 0.99:
		look_at(global_position - way)
	position = position.move_toward(to, speed * delta)
	if position.distance_to(to) < 0.15:
		landed.emit(Vector3(to.x, 0, to.z), who)
		queue_free()
	elif _time > 4.0:
		queue_free()

class_name Minion
extends Node3D
## Bones of a hero, back on their feet. Goes for the nearest hero, gets in his way, and is a heap of bones by morning.

signal struck(who: Hero)
signal fell(at: Vector3)

var house: House
var heroes: Array[Hero]
var tuning: Dictionary
var health := 1.0
var _wait := 0.0
var _time := randf() * 9.0
var _rise := 0.0
var _way: PackedVector3Array
var _look := 0.0
var _swing := 0.0
var _body: Node3D
var _legs: Array[Node3D] = []

func _ready() -> void:
	health = tuning.minion_health
	var looks := Shapes.prop("bones")
	add_child(looks)
	_body = looks.find_child("moves", true, false)
	for n in ["left", "right"]:
		_legs.append(looks.find_child(n, true, false))
	scale = Vector3(1, 0.05, 1)

func _physics_process(delta: float) -> void:
	_time += delta
	_wait -= delta
	_look -= delta
	_swing = maxf(0.0, _swing - delta * 4.0)
	if _rise < 1.0:   # climbing out of the floor
		_rise += delta * 1.6
		scale.y = clampf(_rise, 0.05, 1.0)
		return
	var foe: Hero = null
	var near: float = tuning.minion_reach
	for h in heroes:
		if not h.is_up():
			continue
		var far := h.position.distance_to(position)
		if h.data.has("melee") and far < 1.2:
			health -= h.data.hit * 0.4 * delta
		if far < near:
			near = far
			foe = h
	if health <= 0.0:
		fell.emit(position)
		queue_free()
		return
	var walks := false
	if foe:
		if near < 0.95:
			_way.clear()
			_turn(foe.position - position, delta)
			if _wait <= 0.0:
				_wait = 1.1
				_swing = 1.0
				struck.emit(foe)
		elif _look <= 0.0:
			_look = 0.4
			_way = house.path(position, foe.position)
			if _way.size() > 1:
				_way.remove_at(0)
	if not _way.is_empty():
		walks = true
		_turn(_way[0] - position, delta)
		position = position.move_toward(_way[0], 2.3 * delta)
		if position.distance_to(_way[0]) < 0.05:
			_way.remove_at(0)
	for i in 2:
		_legs[i].rotation.x = sin(_time * 11.0 + i * PI) * 0.6 if walks else 0.0
	_body.rotation = Vector3(0.5 * _swing, 0, sin(_time * 11.0) * 0.06 if walks else 0.0)

func _turn(way: Vector3, delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(way.x, way.z), minf(1.0, delta * 12.0))

class_name Rat
extends Node3D
## It lives here too, along the walls. Nobody gets near one, least of all Nilbog, who has recipes. Only looks.

var house: House
var luck := RandomNumberGenerator.new()
var _way: PackedVector3Array = []
var _rest := 0.0
var _scared := 0.0
var _time := 0.0
var _body: Node3D
var _legs: Array[Node3D] = []
var _head: Node3D

func _ready() -> void:
	_body = Shapes.prop("rat")
	add_child(_body)
	for m: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for n in ["left", "right"]:
		_legs.append(_body.find_child(n, true, false))
	_head = _body.find_child("head", true, false)
	position = _somewhere()

func _somewhere() -> Vector3:
	for i in 60:
		var c := Vector2i(luck.randi_range(house.area.position.x, house.area.end.x - 1), luck.randi_range(house.area.position.y, house.area.end.y - 1))
		if house.tile(c) != ".":
			continue
		for side in House.SIDES:
			if house.tile(c + side) == "#":
				return house.at(c) + Vector3(side.x, 0, side.y) * 0.3
	return house.at(house.door_cell)

## Somebody is near: away from there.
func scare(from: Vector3) -> void:
	if _scared > 0.0 or position.distance_to(from) > 2.3:
		return
	_scared = 1.2
	var best := position
	for i in 6:
		var to := _somewhere()
		if to.distance_to(from) > best.distance_to(from) and to.distance_to(position) < 14.0:
			best = to
	_go(best)

func _go(to: Vector3) -> void:
	_way = house.path(position, to)
	if not _way.is_empty():
		_way.append(to)

func _process(delta: float) -> void:
	_time += delta
	_scared = maxf(0.0, _scared - delta)
	_head.rotation.y = sin(_time * 3.1 + luck.seed) * 0.25
	if _way.is_empty():
		_head.rotation.x = absf(sin(_time * 9.0)) * 0.12   # it smells something
		_rest -= delta
		if _rest <= 0.0:
			_rest = luck.randf_range(2.0, 9.0)
			_go(_somewhere())
		return
	for i in 2:
		_legs[i].rotation.x = sin(_time * 38.0 + i * PI) * 0.5
	var goal := _way[0]
	var to := goal - position
	if to.length() > 0.02:
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1.0, delta * 14.0))
	position = position.move_toward(goal, (4.6 if _scared > 0.0 else 1.9) * delta)
	if position.distance_to(goal) < 0.05:
		_way.remove_at(0)

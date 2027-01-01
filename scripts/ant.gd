class_name Ant
extends Node3D
## Finds dropped scrap and hauls it home to the hoard.

signal delivered(amount: int)

var house: House
var scraps: Node3D
var speed := 2.6
var _target: Node3D
var _amount := 0
var _way: PackedVector3Array = []
var _load: Node3D
var _time := randf() * 9.0
var _legs: Array[Node3D] = []

func _ready() -> void:
	var looks := Shapes.prop("ant")
	add_child(looks)
	for n in ["left", "right"]:
		_legs.append(looks.find_child(n, true, false))
	_load = Shapes.prop("scrap")
	_load.position = Vector3(0, 0.24, -0.14)
	_load.scale = Vector3.ONE * 0.85
	_load.hide()
	add_child(_load)

func _physics_process(delta: float) -> void:
	_time += delta
	for i in 2:
		_legs[i].rotation.y = 0.0 if _way.is_empty() else sin(_time * 22.0 + i * PI) * 0.28
	if _amount == 0 and not is_instance_valid(_target):
		_target = null
		for s in scraps.get_children():
			if not s.has_meta("claimed") and (_target == null or position.distance_to(s.position) < position.distance_to(_target.position)):
				_target = s
		if _target:
			_target.set_meta("claimed", true)
			_way = house.path(position, _target.position)
	if _way.is_empty():
		return
	var goal := _way[0]
	if (goal - position).length() > 0.01:
		rotation.y = atan2(goal.x - position.x, goal.z - position.z)
	position = position.move_toward(goal, speed * delta)
	position.y = absf(sin(_time * 20.0)) * 0.03
	if Vector2(position.x - goal.x, position.z - goal.z).length() < 0.05:
		_way.remove_at(0)
		if _way.is_empty():
			if _amount > 0:
				delivered.emit(_amount)
				_amount = 0
				_load.hide()
			elif is_instance_valid(_target):
				_amount = _target.get_meta("amount")
				_target.queue_free()
				_target = null
				_load.show()
				_way = house.path(position, house.loot_at)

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

func _ready() -> void:
	for p in [["sphere", [0.2, 0.15, 0.24], [0, 0.13, -0.18]], ["sphere", [0.13, 0.12, 0.14], [0, 0.13, 0]], ["sphere", [0.17, 0.15, 0.16], [0, 0.15, 0.15]]]:
		add_child(Shapes.part({"shape": p[0], "size": p[1], "at": p[2], "color": "8a3c24"}))
	for s in [-1, 1]:
		for z in 3:
			add_child(Shapes.part({"shape": "cylinder", "size": [0.02, 0.2, 0.02], "at": [s * 0.11, 0.07, z * 0.1 - 0.1], "color": "3a1c14", "tilt": s * 50.0}))
	_load = Shapes.part({"shape": "box", "size": [0.22, 0.16, 0.2], "at": [0, 0.34, 0], "color": "b8a078"})
	_load.hide()
	add_child(_load)

func _physics_process(delta: float) -> void:
	_time += delta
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

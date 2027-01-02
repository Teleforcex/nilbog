class_name Ant
extends Node3D
## Finds dropped scrap, and gear that Nilbog leaves lying, and hauls it home to the hoard.

signal delivered(amount: int)
signal brought(what: Node3D)

var house: House
var scraps: Node3D
var speed := 2.6
var finds: Array[Node3D] = []   # gear on the floor
var patience := 360              # so long it is left to Nilbog, in steps of the clock
var _gear: Node3D
var _target: Node3D
var _amount := 0
var _way: PackedVector3Array = []
var _load: Node3D
var _time := randf() * 9.0
var _legs: Array[Node3D] = []

func _ready() -> void:
	var looks := Shapes.prop("ant")
	add_child(looks)
	Beast.hat_on(looks, Vector3(0, 0.27, 0.27), 0.5)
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
	if _gear != null and not is_instance_valid(_gear):   # Nilbog took it off his back
		_gear = null
		_way = PackedVector3Array()
	if _amount == 0 and _gear == null and not is_instance_valid(_target):
		_target = null
		_way = PackedVector3Array()
		for g in finds:   # the better find
			if is_instance_valid(g) and not g.has_meta("claimed") and Engine.get_physics_frames() - int(g.get_meta("since")) > patience:
				_target = g
				break
		for s in scraps.get_children() if _target == null else []:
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
	if _gear:
		_gear.position = position + Vector3.UP * 0.3
	if Vector2(position.x - goal.x, position.z - goal.z).length() < 0.05:
		_way.remove_at(0)
		if _way.is_empty():
			if _gear:
				brought.emit(_gear)
				_gear = null
			elif _amount > 0:
				delivered.emit(_amount)
				_amount = 0
				_load.hide()
			elif is_instance_valid(_target):
				if _target.has_meta("gear"):
					_gear = _target
				else:
					_amount = _target.get_meta("amount")
					_target.queue_free()
					_load.show()
				_target = null
				_way = house.path(position, house.loot_at)

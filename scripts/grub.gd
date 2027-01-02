class_name Grub
extends Node3D
## Looks for fallen heroes, drags them to the nest by the collar, and leaves them there.

signal delivered(who: Hero)

var house: House
var fallen: Array           # shared with the game: who lies about
var nest := Vector3.ZERO
var speed := 1.7
var _who: Hero
var _dragging := false
var _way: PackedVector3Array = []
var _doll := Beast.new()

func _ready() -> void:
	add_child(_doll)
	_doll.build({"beast": "grub", "height": 0.3})
	_doll.hard_hat()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(_who):
		_who = null
		_dragging = false
		for h: Variant in fallen:
			if is_instance_valid(h) and not h.has_meta("fetched") and (_who == null or h.position.distance_to(position) < _who.position.distance_to(position)):
				_who = h
		if _who:
			_who.set_meta("fetched", true)
			_way = house.path(position, _who.position)
		elif position.distance_to(nest) > 1.2 and _way.is_empty():
			_way = house.path(position, nest)
	_doll.moving = not _way.is_empty()
	if not _way.is_empty():
		var goal := Vector3(_way[0].x, 0, _way[0].z)
		var to := goal - position
		if to.length() > 0.02:
			rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1.0, delta * 8.0))
		position = position.move_toward(goal, speed * (0.7 if _dragging else 1.0) * delta)
		if position.distance_to(goal) < 0.05:
			_way.remove_at(0)
	if _dragging:   # a little behind, face down
		var back := _who.position - position
		back.y = 0.0
		if back.length() > 0.75:
			_who.position = position + back.normalized() * 0.75
	if _way.is_empty() and _who:
		if _dragging:
			fallen.erase(_who)
			delivered.emit(_who)
			_who = null
		else:
			_dragging = true
			_way = house.path(position, nest)
			if _way.is_empty():
				_way = [nest]

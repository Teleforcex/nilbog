class_name Bolt
extends Node3D
## A wizard's bolt: flies straight to where Nilbog stood. Step aside.

signal hit(damage: float)

var way := Vector3.ZERO
var speed := 6.0
var damage := 7.0
var nilbog: Nilbog
var house: House
var _left := 1.6

func _ready() -> void:
	add_child(Shapes.part({"shape": "sphere", "size": [0.26, 0.26, 0.26], "at": [0, 0.7, 0], "color": "90c8ff", "glow": 4.0}))

func _physics_process(delta: float) -> void:
	position += way * speed * delta
	_left -= delta
	var c := house.cell(position)
	if not house.grid.is_in_boundsv(c) or house.grid.is_point_solid(c):
		queue_free()
		return
	if nilbog.up() and position.distance_to(nilbog.position) < 0.5:
		hit.emit(damage)
		_left = 0.0
	if _left <= 0.0:
		queue_free()

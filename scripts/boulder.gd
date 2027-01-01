class_name Boulder
extends Node3D
## Rolls from Nilbog down the hall to the door, over everybody in its way, once each.

signal hit(who: Hero)

var way: PackedVector3Array = []
var heroes: Array[Hero] = []
var _met := {}
var _step := 1
var _looks: MeshInstance3D

func _ready() -> void:
	_looks = Shapes.part({"shape": "sphere", "size": [1.0, 0.92, 0.96], "at": [0, 0.48, 0], "color": "6e6256"})
	add_child(_looks)

func _physics_process(delta: float) -> void:
	if _step >= way.size():
		queue_free()
		return
	var to := way[_step] - position
	position = position.move_toward(way[_step], 7.0 * delta)
	if to.length() < 0.15:
		_step += 1
	else:
		_looks.global_rotate(Vector3.UP.cross(to.normalized()), 12.0 * delta)
	for h in heroes.duplicate():
		if h.is_up() and not _met.has(h) and h.position.distance_to(position) < 0.85:
			_met[h] = true
			hit.emit(h)

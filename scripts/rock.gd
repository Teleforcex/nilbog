class_name Rock
extends Node3D
## A thrown rock: hits the first hero in its way, or a wall.

signal hit(who: Hero, way: Vector3)
signal broke(at: Vector3)

var way := Vector3.ZERO
var speed := 15.0
var left := 9.0          # metres still to fly
var heroes: Array[Hero] = []
var house: House
var not_him: Hero        # it has just bounced off him
var pot := false
var _looks: MeshInstance3D

func _ready() -> void:
	_looks = Shapes.part({"shape": "sphere", "size": [0.42, 0.36, 0.42] if pot else [0.24, 0.19, 0.21], "at": [0, 0.8, 0], "color": "3a3634" if pot else "8a7c6c"})
	add_child(_looks)

func _physics_process(delta: float) -> void:
	position += way * speed * delta
	left -= speed * delta
	_looks.rotation += Vector3(14, 9, 0) * delta
	_looks.position.y = minf(0.8, 0.25 + left * 0.3)
	for h in heroes:
		var to := h.position - position
		to.y = 0
		if h != not_him and h.is_up() and to.length() < 0.5:
			hit.emit(h, way)
			queue_free()
			return
	var c := house.cell(position)
	if left <= 0.0 or not house.grid.is_in_boundsv(c) or house.grid.is_point_solid(c):
		broke.emit(position)
		queue_free()

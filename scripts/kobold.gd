class_name Kobold
extends Node3D
## Lives in the draught behind the hoard. Goes out for loot when he is sent; otherwise he admires the King (Nilbog).

var house: House
var laden := 0.0            # so long he still carries what he brought
var _doll := Beast.new()
var _sack: Node3D
var _way: PackedVector3Array = []
var pushed := 0.0          # somebody has just stood in his way: see Crowd
var _wait := randf_range(0.5, 4.0)

func _ready() -> void:
	add_child(_doll)
	_doll.build({"beast": "kobold", "height": 0.85})
	_doll.hard_hat()
	_sack = Shapes.prop("sack")
	_sack.position = Vector3(0, 0.34, -0.2)
	_sack.scale = Vector3.ONE * 0.8
	_sack.hide()
	add_child(_sack)

func _physics_process(delta: float) -> void:
	laden -= delta
	_sack.visible = laden > 0.0
	_wait -= delta
	pushed -= delta
	if _way.is_empty():
		_doll.moving = false
		if _wait <= 0.0:
			_wait = randf_range(2.0, 7.0)
			_way = house.path(position, house.standing(house.loot_at + Vector3(randf_range(-2.4, 2.4), 0, randf_range(-2.4, 2.4))))
			if randf() < 0.3:
				_doll.attack("bite", 0.4, 0.8)   # he bows
		return
	_doll.moving = true
	var to := _way[0] - position
	to.y = 0.0
	if to.length() > 0.02:
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), minf(1.0, delta * 9.0))
	position = position.move_toward(Vector3(_way[0].x, 0, _way[0].z), 1.9 * delta)
	if position.distance_to(Vector3(_way[0].x, 0, _way[0].z)) < (0.45 if pushed > 0.0 else 0.05):
		_way.remove_at(0)

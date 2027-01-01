class_name Item
extends RigidBody3D
## One piece of lost property. Living stock hops about until it is picked up.

signal noise(what: String, pitch: float)

var id := ""
var title := ""
var traits: Array = []
var curse := ""
var held := false
var hop_scale := 1.0
var _hop_every := 3.5
var _hop_strength := 2.6
var _next_hop := 0.0
var _over := 0.0
var _speed := 0.0
var _looks := Node3D.new()

func setup(item_id: String, data: Dictionary, tuning: Dictionary) -> void:
	id = item_id
	name = item_id
	title = data.name
	traits = data.traits
	curse = data.get("curse", "")
	mass = data.mass
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 2
	_hop_every = tuning.hop_every_seconds
	_hop_strength = tuning.hop_strength
	_next_hop = randf_range(1.0, _hop_every)
	add_child(_looks)
	for p in data.parts:
		_looks.add_child(Shapes.part(p))
	var box := Shapes.bounds(data.parts)
	var col := CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	col.shape.size = box.size.max(Vector3.ONE * 0.06)
	col.position = box.get_center()
	add_child(col)
	body_entered.connect(func(_b: Node) -> void:
		if _speed > 2.0 and not held:
			noise.emit("thud", clampf(1.5 - mass * 0.25, 0.6, 1.5)))

## The customer walks off with a copy of its looks.
func looks() -> Node3D:
	return _looks.duplicate()

func fall_again() -> void:
	_over = 0.0
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3(randf(), randf(), randf()) * 4.0
	global_position = World.CHUTE + Vector3(randf_range(-0.2, 0.2), -0.3, randf_range(-0.2, 0.2))
	reset_physics_interpolation()

func _physics_process(delta: float) -> void:
	_speed = linear_velocity.length()
	if held:
		_over = 0.0
		return
	# Over the counter with nobody to take it: it is lost, so it falls down here again.
	_over = _over + delta if position.z < -1.15 else 0.0
	if _over > 3.0 or position.y < -2.0 or absf(position.x) > 5.0 or position.z > 5.4:
		fall_again()
	if not traits.has("alive"):
		return
	_next_hop -= delta
	if _next_hop <= 0.0:
		_next_hop = randf_range(0.5, 1.5) * _hop_every / hop_scale
		var way := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
		if position.z < 0.6:
			way = Vector3.BACK
		apply_central_impulse((way * 0.5 + Vector3.UP) * _hop_strength * mass)
		noise.emit("hop", clampf(1.4 - mass * 0.4, 0.7, 1.6))

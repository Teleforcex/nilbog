class_name Sprout
extends Node3D
## Sprout Tinker: stands by traps, sets disarmed ones again one at a time, hurries the rest. Hides when heroes come close.

var cell := Vector2i.ZERO
var hiding := 0.0
var ring: MeshInstance3D     # how far it reaches
var house: House             # only when they have learned to walk
var _job: Trap
var _mends := 0.0
var _way: PackedVector3Array = []
var _look := randf() * 0.5
var _looks := Node3D.new()
var _time := randf() * 9.0

func _ready() -> void:
	add_child(_looks)
	_looks.add_child(Shapes.prop("sprout"))
	Beast.hat_on(_looks, Vector3(0, 0.55, 0.02), 1.0)
	ring.hide()
	add_child(ring)

static func circle(reach: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = TorusMesh.new()
	m.mesh.inner_radius = reach - 0.05
	m.mesh.outer_radius = reach
	m.mesh.rings = 48
	m.mesh.ring_segments = 6
	m.material_override = Shapes.material("80e060", 1.2)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position.y = 0.04
	return m

func work(delta: float, traps: Dictionary, heroes: Array[Hero], tuning: Dictionary) -> void:
	hiding -= delta
	for h in heroes:
		if h.is_up() and h.position.distance_to(position) < tuning.sprout_scare:
			hiding = tuning.sprout_hide
	if hiding > 0.0:
		return
	if house:
		_walk(delta, traps, tuning)
	var busy := false
	for t: Trap in traps.values():
		if t.position.distance_to(position) < tuning.sprout_reach:
			if t.state == "disarmed" and not busy:
				busy = true
				t.touch(delta * 0.3)
			elif t.state == "broken" and house and not busy:   # those in boots can mend as well, in their own time
				busy = true
				_mends += delta
				if _mends > float(tuning.sprout_mends):
					_mends = 0.0
					t.mend()
			elif t.state == "set" and t.wait > 0.0:
				t.wait -= delta * 0.5

## With boots on: to the nearest trap that needs somebody, anywhere in the house, and home again.
func _walk(delta: float, traps: Dictionary, tuning: Dictionary) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.5
		_job = null
		var near := INF
		for t: Trap in traps.values():
			var far := t.position.distance_to(position)
			if t.state in ["disarmed", "broken"] and far < near:
				near = far
				_job = t
		var to: Vector3 = _job.position if _job else house.at(cell)
		if to.distance_to(position) < (float(tuning.sprout_reach) * 0.5 if _job else 0.1):
			_way.clear()
		else:
			_way = house.path(position, house.standing(to))
			if _way.size() > 1:
				_way.remove_at(0)
	if not _way.is_empty():
		var goal := Vector3(_way[0].x, 0, _way[0].z)
		_looks.rotation.y = lerp_angle(_looks.rotation.y, atan2(goal.x - position.x, goal.z - position.z), minf(1.0, delta * 9.0))
		position = position.move_toward(goal, float(tuning.sprout_speed) * delta)
		if position.distance_to(goal) < 0.05:
			_way.remove_at(0)

func _process(delta: float) -> void:
	_time += delta
	_looks.scale = _looks.scale.lerp(Vector3.ONE * (1.0 if hiding <= 0.0 else 0.3), minf(1.0, delta * 8.0))
	_looks.rotation.z = sin(_time * (5.0 if _way.is_empty() else 15.0)) * (0.08 if _way.is_empty() else 0.16)
	_looks.position.y = 0.0 if _way.is_empty() else absf(sin(_time * 15.0)) * 0.07

class_name Mender
extends Node3D
## Hired with golden eggs. Trots to whatever trap is disarmed or broken and hammers until it works. Hides from nobody: nobody looks at him.

signal mended(t: Trap)
signal hammered

var house: House
var traps: Dictionary       # the game's own: square -> trap
var busy: Dictionary        # trap -> who is on his way there, shared by all menders
var tuning: Dictionary
var post := Vector3.ZERO
var doll := Figure.new()
var job: Trap
var of := {}               # a gremlin: data/kin.json
var pushed := 0.0          # somebody has just stood in his way: see Crowd
var _left := 0.0
var _knock := 0.0
var _way: PackedVector3Array = []
var _look := 0.0

func _ready() -> void:
	position = post
	add_child(doll)
	doll.build({"figure": "goblin", "height": of.height, "tool": "hammer"})
	doll.outfit(["gear_apron"])
	doll.hard_hat()

func _needs(t: Variant) -> bool:
	return is_instance_valid(t) and not t.is_queued_for_deletion() and t.visible and t.state != "set"

func _physics_process(delta: float) -> void:
	_look -= delta
	pushed -= delta
	if not _needs(job):
		_drop()
		if _look <= 0.0:
			_look = 0.4
			_find()
	if job == null:
		_walk(post, delta, 0.3)
		return
	if not _walk(job.position, delta, 0.85):
		return
	var way := job.position - position
	doll.rotation.y = lerp_angle(doll.rotation.y, atan2(way.x, way.z), minf(1.0, delta * 12.0))
	_left -= delta
	_knock -= delta
	if _knock <= 0.0:
		_knock = 0.55
		doll.attack("chop", 0.25, 0.5)
		hammered.emit()
	if _left <= 0.0:
		var t := job
		_drop()
		t.mend()
		mended.emit(t)

func _drop() -> void:
	if job != null and is_instance_valid(job) and busy.get(job) == self:
		busy.erase(job)
	job = null

func _find() -> void:
	var near := INF
	for t: Trap in traps.values():
		if _needs(t) and not busy.has(t) and position.distance_to(t.position) < near:
			near = position.distance_to(t.position)
			job = t
	if job:
		busy[job] = self
		_left = (float(tuning.mender_broken) if job.state == "broken" else float(tuning.mender_disarmed)) / float(of.mends)
		_way.clear()

## True when he is there.
func _walk(goal: Vector3, delta: float, close: float) -> bool:
	if position.distance_to(goal) < close:
		_way.clear()
		doll.moving = false
		return true
	if _way.is_empty():
		_way = house.path(position, house.standing(goal))
		if _way.size() > 1:
			_way.remove_at(0)
		if _way.is_empty():
			doll.moving = false
			return false
	doll.moving = true
	var way := _way[0] - position
	if way.length() > 0.02:
		doll.rotation.y = lerp_angle(doll.rotation.y, atan2(way.x, way.z), minf(1.0, delta * 12.0))
	position = position.move_toward(_way[0], float(tuning.mender_speed) * float(of.speed) * delta)
	if position.distance_to(_way[0]) < (0.45 if pushed > 0.0 else 0.05):
		_way.remove_at(0)
		if _way.is_empty() and position.distance_to(goal) < 1.3:
			return true
	return false

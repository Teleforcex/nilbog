class_name Trap
extends Node3D
## Sits on one square and never blocks it. Goes off under a hero, then resets.
## Disarmed: walk over it to set it again. Broken: mend it between raids.

var kind := ""
var data: Dictionary
var cell := Vector2i.ZERO
var ups: Array = []
var state := "set"        # set, disarmed, broken
var wait := 0.0
var haste := 1.0          # rooms, skills and Sprouts make this bigger
var _touch := 0.0
var _moves := Node3D.new()
var _still := Node3D.new()
var _flag := Node3D.new()
var _marks := Node3D.new()

func setup(k: String, d: Dictionary, at: Vector2i) -> void:
	kind = k
	data = d
	cell = at
	for n in [_still, _moves, _flag, _marks]:
		add_child(n)
	var model: Node3D = Shapes.prop(kind)
	for part in [["still", _still], ["moves", _moves]]:
		var n := model.find_child(part[0], true, false)
		n.owner = null
		n.reparent(part[1], false)
	model.free()
	_part("box", [0.5, 0.06, 0.08], [0, 0.5, 0], "f0c040", _flag, 45.0)
	_part("box", [0.5, 0.06, 0.08], [0, 0.5, 0], "f0c040", _flag, -45.0)
	_flag.hide()

func _part(shape: String, size: Array, at: Array, color: String, parent: Node3D = _moves, tilt := 0.0) -> void:
	parent.add_child(Shapes.part({"shape": shape, "size": size, "at": at, "color": color, "tilt": tilt}))

func add_up(id: String) -> void:
	ups.append(id)
	var color: String = {"quick": "58c0f0", "brutal": "f05040", "hidden": "8868c0", "chaining": "f0c040"}[id]
	_part("sphere", [0.15, 0.15, 0.15], [-0.4 + 0.2 * (ups.size() - 1), 0.1, 0.42], color, _marks)

func ready_to_go() -> bool:
	return state == "set" and wait <= 0.0 and visible   # not while it is being carried

func sprung() -> void:
	wait = data.reset

func spoil(how: String) -> void:
	state = how
	_touch = 0.0

func mend() -> void:
	state = "set"
	wait = 0.0

func worth() -> int:
	return int(data.cost) + 20 * ups.size()

func _physics_process(delta: float) -> void:
	wait -= delta * haste * (2.0 if "quick" in ups else 1.0)
	if state == "disarmed" and "quick" in ups:
		touch(delta * 0.12)
	_moves.visible = state != "broken"
	_flag.visible = state != "set"
	_flag.rotation.y += delta * 2.0
	_moves.scale.y = lerpf(_moves.scale.y, 1.0 if ready_to_go() else 0.25, minf(1.0, delta * 9.0))
	if kind == "feathers" or kind == "cauldron":   # these hang from the ceiling
		_moves.visible = ready_to_go()
		_moves.scale.y = 1.0

## Somebody is standing over it, setting it again. True when it is done.
func touch(seconds: float) -> bool:
	if state != "disarmed":
		return false
	_touch += seconds
	if _touch < 0.5:
		return false
	mend()
	return true

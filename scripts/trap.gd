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
	match kind:
		"spikes":
			_part("box", [0.86, 0.06, 0.86], [0, 0.03, 0], "6a4a2c", _still)
			for x in 3:
				for z in 3:
					_part("box", [0.05, 0.4, 0.03], [x * 0.26 - 0.26, 0.22, z * 0.26 - 0.26], "c4ccd4")
					_part("box", [0.14, 0.12, 0.03], [x * 0.26 - 0.26, 0.42, z * 0.26 - 0.26], "c4ccd4")
		"glue":
			_part("cylinder", [0.9, 0.05, 0.8], [0, 0.03, 0], "d8c890", _still)
			_part("sphere", [0.4, 0.14, 0.34], [0.15, 0.06, 0.1], "e6d8a4")
			_part("sphere", [0.26, 0.12, 0.24], [-0.22, 0.05, -0.14], "e6d8a4")
		"feathers":
			_part("box", [0.5, 0.02, 0.5], [0, 0.02, 0], "a04848", _still)
			_part("cylinder", [0.02, 1.4, 0.02], [0, 2.4, 0], "c8b080", _still)
			_part("sphere", [0.7, 0.34, 0.5], [0, 1.75, 0], "f0ecf8")
		"marbles":
			_part("sphere", [0.34, 0.2, 0.3], [-0.3, 0.1, -0.3], "8a5a34", _still)
			var colors := ["e04848", "48a0e0", "58c060", "f0c040", "c060d0"]
			for i in 14:
				var a := i * 2.4
				_part("sphere", [0.12, 0.12, 0.12], [cos(a) * 0.1 * sqrt(i), 0.07, sin(a) * 0.1 * sqrt(i)], colors[i % 5])
		"goose":
			_part("cylinder", [0.7, 0.06, 0.7], [0, 0.03, 0], "b09048", _still)
			_part("sphere", [0.42, 0.38, 0.6], [0, 0.34, 0], "f4f4f0")
			_part("cylinder", [0.11, 0.5, 0.11], [0, 0.66, 0.24], "f4f4f0")
			_part("sphere", [0.19, 0.17, 0.24], [0, 0.94, 0.28], "f4f4f0")
			_part("cone", [0.1, 0.1, 0.16], [0, 0.92, 0.43], "f08820")
			for s in [-1, 1]:
				_part("box", [0.1, 0.03, 0.03], [s * 0.06, 1.0, 0.38], "201410", _moves, s * 25.0)
		"cauldron":
			_part("cylinder", [0.03, 1.6, 0.03], [0, 2.7, 0], "c8b080", _still)
			_part("cylinder", [0.6, 0.02, 0.6], [0, 0.02, 0], "3a2c28", _still)
			_part("sphere", [0.72, 0.62, 0.72], [0, 1.7, 0], "2c2f36")
			_part("cylinder", [0.6, 0.06, 0.6], [0, 1.95, 0], "78a838")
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
	return state == "set" and wait <= 0.0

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

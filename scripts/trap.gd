class_name Trap
extends Node3D
## Sits on one square and never blocks it. Goes off under a hero, then resets.
## Disarmed: walk over it to set it again. Broken: mend it between raids.

var kind := ""
var data: Dictionary
var cell := Vector2i.ZERO
var face := Vector2i.ZERO   # a trap on a wall looks this way
var ups: Array = []
var paid := 0             # what the improvements cost him
var state := "set"        # set, disarmed, broken
var wait := 0.0
var haste := 1.0          # rooms, skills and Sprouts make this bigger
var fuse := -1.0          # a chest bites when this runs out
signal bitten
const HIDES := ["feathers", "cauldron", "floor", "chili", "thrower", "boneshooter", "spear"]   # gone until they are set again
var twin: Trap            # the second trap on the same square; it goes off together with this one
var boost := 1.0          # a good recipe hurts more
var _sub := false
var _touch := 0.0
var _swing := 9.0         # seconds since the log came down
var _lid := 0.0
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

## Two in one. The other keeps nothing of its own: state, waiting and improvements are this one's.
func join(k: String, d: Dictionary, more := 1.0) -> void:
	twin = Trap.new()
	twin._sub = true
	add_child(twin)
	twin.setup(k, d, cell)
	boost = more
	for it: Array in [[self, -0.16], [twin, 0.18]]:
		if it[0].kind in ["feathers", "cauldron", "log"]:
			continue
		if data.has("wall"):   # side by side
			it[0]._shift(Vector3(it[1] * 1.6, 0, 0))
			continue
		it[0]._shift(Vector3(it[1], 0, -it[1]))

func _shift(by: Vector3) -> void:
	var box := Node3D.new()
	box.position = by
	box.scale = Vector3.ONE * 0.72
	add_child(box)
	_still.reparent(box, false)
	_moves.reparent(box, false)

func kinds() -> Array:
	return [kind] if twin == null else [kind, twin.kind]

func parts() -> Array:
	return [data] if twin == null else [data, twin.data]

func add_up(id: String) -> void:
	ups.append(id)
	paid += 20 * ups.size()
	var color: String = {"quick": "58c0f0", "brutal": "f05040", "hidden": "8868c0", "chaining": "f0c040"}[id]
	_part("sphere", [0.15, 0.15, 0.15], [-0.4 + 0.2 * (ups.size() - 1), 0.1, 0.42], color, _marks)

func ready_to_go() -> bool:
	return state == "set" and wait <= 0.0 and (visible or _sub)   # not while it is being carried

func sprung() -> void:
	_swing = 0.0
	for d: Dictionary in parts():
		wait = maxf(wait, d.reset)
		fuse = maxf(fuse, d.get("fuse", -1.0))
	if twin:
		twin.sprung()

func spoil(how: String) -> void:
	state = how
	_touch = 0.0

func mend() -> void:
	state = "set"
	wait = 0.0

func worth() -> int:
	return parts().reduce(func(n: int, d: Dictionary) -> int: return n + int(d.cost), 0) + paid

func bones() -> int:
	return parts().reduce(func(n: int, d: Dictionary) -> int: return n + int(d.get("bones", 0)), 0)

func _physics_process(delta: float) -> void:
	if twin:
		twin.state = state
		twin.wait = wait
	if fuse > 0.0:
		fuse -= delta
		if fuse <= 0.0 and not _sub:
			bitten.emit()
	wait -= delta * haste * (2.0 if "quick" in ups else 1.0)
	if state == "disarmed" and "quick" in ups and not _sub:
		touch(delta * 0.12)
	_moves.visible = state != "broken"
	_flag.visible = state != "set" and not _sub
	_flag.rotation.y += delta * 2.0
	match kind:
		"log":   # waits under the roof, comes down, swings out
			_swing += delta
			var high := 1.5 if ready_to_go() or _swing > 3.5 else 0.0
			var lift := lerpf(_hung, high, minf(1.0, delta * (14.0 if high == 0.0 else 2.0)))
			_hung = lift
			_about(Vector3(0, 3.2 + lift, 0), sin(_swing * 5.0) * 1.1 * exp(-_swing * 0.9), lift)
		"chest":   # open wide, then shut
			_lid = lerpf(_lid, 1.15 if fuse > 0.0 else 0.0 if state == "set" else 0.5, minf(1.0, delta * (5.0 if fuse > 0.0 else 22.0)))
			_about(Vector3(0, 0.33, -0.235), -_lid, 0.0)
		"glove":   # the spring comes out of the wall
			_swing += delta
			_moves.position.z = lerpf(_moves.position.z, 0.95 if _swing < 0.22 else 0.0, minf(1.0, delta * (30.0 if _swing < 0.22 else 3.0)))
		"spoon":   # wound back, then over
			_swing += delta
			_lid = lerpf(_lid, 1.5 if _swing < 0.4 else 0.0, minf(1.0, delta * (26.0 if _swing < 0.4 else 1.5)))
			_about(Vector3(0, 0.3, 0.1), _lid, 0.0)
		"wasps":
			_moves.rotation.z = sin(Time.get_ticks_msec() * 0.006) * (0.05 if ready_to_go() else 0.25)
		"boot":   # jaws up
			_moves.scale = _moves.scale.lerp(Vector3.ONE if ready_to_go() else Vector3(0.8, 3.0, 0.45), minf(1.0, delta * (4.0 if ready_to_go() else 25.0)))
		_:
			_moves.scale.y = lerpf(_moves.scale.y, 1.0 if ready_to_go() else 0.25, minf(1.0, delta * 9.0))
	if kind in HIDES:
		_moves.visible = ready_to_go()
		_moves.scale.y = 1.0

var _hung := 1.5

func _about(hinge: Vector3, angle: float, up: float) -> void:
	var turn := Basis(Vector3.RIGHT, angle)
	_moves.transform = Transform3D(turn, hinge - turn * (hinge - Vector3.UP * up))

## Somebody is standing over it, setting it again. True when it is done.
func touch(seconds: float) -> bool:
	if state != "disarmed":
		return false
	_touch += seconds
	if _touch < 0.5:
		return false
	mend()
	return true

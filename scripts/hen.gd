class_name Hen
extends Node3D
## Henrietta. She never quite sits still: she looks about in jerks, tilts her head, pecks, settles on her eggs, and flaps when it gets serious.

const JOINTS := {"head": Vector3(0, 0.57, 0.15), "tail": Vector3(0, 0.5, -0.2), "left": Vector3(-0.17, 0.52, 0.06), "right": Vector3(0.17, 0.52, 0.06)}

var nest: Node3D               # stays where it is when she goes
var carried := false
var out := false               # off her nest, on her own feet
var walking := false
var watch := Vector3.INF       # whom she keeps an eye on
var _parts := {}
var _time := randf() * 9.0
var _look := Vector3.ZERO      # of her head: down, round, over to the side
var _wants := Vector3.ZERO
var _next_look := 0.0
var _pecks := 0.0
var _settles := 0.0
var _next_settle := 4.0
var _flick := 0.0
var _upset := 0.0
var _talks := 0.0
var _up := 0.0

func _init() -> void:
	var looks := Shapes.prop("henrietta")
	add_child(looks)
	for n in ["body", "head", "tail", "left", "right", "feet", "nest"]:
		_parts[n] = looks.find_child(n, true, false)
	nest = _parts.nest

func talk(seconds: float) -> void:
	_talks = seconds

## Something happened to her: an egg, a hand.
func fuss(seconds: float) -> void:
	_upset = maxf(_upset, seconds)

func _process(delta: float) -> void:
	_time += delta
	for t in ["_next_look", "_pecks", "_settles", "_next_settle", "_flick", "_upset", "_talks"]:
		set(t, get(t) - delta)
	nest.visible = not carried and not out
	_parts.feet.visible = carried or out
	var worried := carried or _upset > 0.0
	if _next_look <= 0.0:   # a hen's head jumps from one thing to the next
		_next_look = randf_range(0.18, 0.5) if worried else randf_range(0.5, 2.4)
		_wants = Vector3(randf_range(-0.2, 0.25), randf_range(-1.15, 1.15), randf_range(-0.35, 0.35))
		if watch.is_finite() and not carried and randf() < 0.75:
			var to := to_local(watch) if is_inside_tree() else watch
			_wants = Vector3(0.1, clampf(atan2(to.x, to.z), -1.3, 1.3), randf_range(-0.3, 0.3))
		elif not worried and randf() < 0.16:
			_pecks = 1.1
			_next_look = 1.2
		if randf() < 0.3:
			_flick = 0.35
	if _next_settle <= 0.0 and not carried and not out:
		_next_settle = randf_range(5.0, 12.0)
		_settles = 0.9
	_look = _look.lerp(_wants, minf(1.0, delta * 20.0))
	var head := _look
	if _pecks > 0.0:   # three times, at something in the straw
		head = Vector3(0.9 * absf(sin(_pecks * 8.5)), _look.y * 0.4, 0)
	if _talks > 0.0:
		head.x += 0.16 * sin(_time * 19.0)
	var breath := sin(_time * (5.5 if worried else 2.1)) * 0.012
	var wriggle := sin(_settles * 24.0) * 0.1 * clampf(_settles * 2.0, 0.0, 1.0) if _settles > 0.0 else 0.0
	_up = lerpf(_up, 0.07 if _settles > 0.35 or _upset > 0.0 else 0.0, minf(1.0, delta * 9.0))
	var all := Transform3D(Basis(Vector3.UP, wriggle) * Basis.from_scale(Vector3(1.0 + breath, 1.0 + breath * 0.6, 1.0 + breath)), Vector3.UP * _up)
	if walking:   # she rocks from foot to foot, and the head goes ahead and waits
		all = Transform3D(Basis(Vector3.BACK, 0.09 * sin(_time * 11.0)), Vector3(0, 0.02 * absf(sin(_time * 11.0)), 0)) * all
		_parts.feet.rotation.x = 0.3 * sin(_time * 11.0)
		head = Vector3(0.2 * sin(_time * 22.0), _look.y * 0.3, 0)
	else:
		_parts.feet.rotation.x = 0.0
	_parts.body.transform = all
	_joint("head", all, Basis(Vector3.UP, head.y) * Basis(Vector3.RIGHT, head.x) * Basis(Vector3.BACK, head.z))
	_joint("tail", all, Basis(Vector3.UP, 0.35 * sin(_flick * 40.0) if _flick > 0.0 else 0.05 * sin(_time * 1.3)))
	var open := 0.0
	if worried:
		open = 0.75 + 0.75 * sin(_time * 30.0)
	elif _settles > 0.0:
		open = 0.28 * absf(sin(_settles * 11.0))
	for s in [-1.0, 1.0]:
		_joint("left" if s < 0.0 else "right", all, Basis(Vector3.BACK, s * open))

func _joint(what: String, all: Transform3D, turn: Basis) -> void:
	var at: Vector3 = JOINTS[what]
	_parts[what].transform = all * Transform3D(turn, at - turn * at)

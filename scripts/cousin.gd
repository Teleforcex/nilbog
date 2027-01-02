class_name Cousin
extends Node3D
## Hired with golden eggs. Wanders about the hall and hits whoever he meets, with whatever he found in the shed; the panaxe is Nilbog's alone.
## Hurt, he goes to the healing spores. Felled beside them he gets up again; felled anywhere else, that was it.

signal struck(who: Hero)
signal perished(at: Vector3)

var house: House
var heroes: Array[Hero]
var post := Vector3.ZERO
var tuning: Dictionary
var doll := Figure.new()
var health := 1.0
var _wait := 0.0
var _out := 0.0
var _blow := 0.0
var _side := false
var _moves: Array = []
var _life: Node3D
var _gone := false
var inside: Trap            # the mimic he hides in
var pushed := 0.0          # somebody has just stood in his way: see Crowd
var _tired := false
var hall := PackedVector3Array()   # where he may wander; empty: he stays at his post
var _stroll := randf_range(4.0, 10.0)   # until he feels like going somewhere else

func setup(number: int) -> void:
	health = tuning.cousin_health
	position = post
	add_child(doll)
	doll.build({"figure": "goblin", "height": 0.86, "tool": ["club", "fork", "hammer"][number % 3]})
	_moves = [["slash", "chop"], ["thrust", "thrust"], ["chop", "backhand"]][number % 3]
	_life = Shapes.part({"shape": "box", "size": [0.8, 0.07, 0.02], "at": [0, 1.35, 0], "color": "50c040", "glow": 0.6})
	_life.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_life.hide()
	add_child(_life)
	doll.outfit([["gear_straw"], ["gear_bucket"], ["gear_hood", "gear_apron"]][number % 3])

## The long way, round corners.
func _go(to: Vector3, delta: float, speed := 3.2) -> void:
	var way := house.path(position, to)
	var next := way[1] if way.size() > 1 else to
	var step := next - position
	step.y = 0.0
	doll.moving = true
	if step.length() > 0.05:
		doll.rotation.y = lerp_angle(doll.rotation.y, atan2(step.x, step.z), minf(1.0, delta * 12.0))
		position += step.normalized() * minf(speed * delta, step.length())

func up() -> bool:
	return _out <= 0.0 and not _gone and inside == null

func hide_in(t: Trap) -> void:
	inside = t
	visible = false
	post = t.position
	position = post

func jump_out() -> void:
	inside = null
	visible = true
	doll.joy = 1.0
	_wait = 0.0

## The nearest healing spores, or nowhere.
func _spores() -> Variant:
	var best: Variant = null
	for s: Vector3 in house.spores:
		if best == null or s.distance_to(position) < (best as Vector3).distance_to(position):
			best = s
	return best

func hurt(n: float) -> void:
	health -= n * 0.9

func _physics_process(delta: float) -> void:
	_wait -= delta
	if _gone:
		return
	if inside:
		if is_instance_valid(inside):   # somebody moves the box about
			position = inside.position
			post = position
		else:
			jump_out()
		return
	var full: float = tuning.cousin_health
	var ring: Variant = _spores()
	var beside: bool = ring != null and position.distance_to(ring) < float(tuning.spore_reach)
	_life.visible = health < full - 0.5 and up()
	_life.rotation.y = Shapes.yaw
	_life.scale.x = clampf(health / full, 0.02, 1.0)
	if not up():
		_out -= delta
		if up():
			health = tuning.cousin_health
			doll.play("")
		return
	var foe: Hero = null
	var near: float = tuning.cousin_reach
	for h in heroes:
		if not h.is_up():
			continue
		if h.position.distance_to(position) < near and house.sees(position, h.position):
			near = h.position.distance_to(position)
			foe = h
	if health <= 0.0:
		doll.moving = false
		doll.die()
		_life.hide()
		if beside:
			_out = tuning.cousin_rest
		else:
			_gone = true
			perished.emit(position)
		return
	if beside:
		health = minf(full, health + float(tuning.cousin_mends) * delta)
	_tired = ring != null and health < full * (0.9 if _tired else 0.35)
	if _tired:
		foe = null
		if not beside:
			_go(ring, delta)
		else:
			doll.moving = false
		return
	if foe == null and not hall.is_empty() and position.distance_to(post) < 2.0:
		_stroll -= delta
		if _stroll <= 0.0:
			_stroll = float(tuning.cousin_stays) * randf_range(0.5, 1.5)
			post = hall[randi_range(mini(8, hall.size() - 1), maxi(hall.size() - 5, 0))]
	var goal := foe.position if foe else post
	var way := goal - position
	way.y = 0.0
	doll.moving = way.length() > (1.1 if foe else 0.1)
	if way.length() > 0.05:
		doll.rotation.y = lerp_angle(doll.rotation.y, atan2(way.x, way.z), minf(1.0, delta * 12.0))
	if doll.moving and not foe and way.length() > 2.0:
		_go(post, delta, 2.2)
	elif doll.moving:
		position += way.normalized() * minf(3.2 * delta, way.length())
	elif foe and _wait <= 0.0:
		_wait = 1.2
		_side = not _side
		doll.attack(_moves[int(_side)], 0.26, 0.55)
		_blow = 0.26
	if _blow > 0.0:
		_blow -= delta
		if _blow <= 0.0 and foe and foe.position.distance_to(position) < 1.5:
			struck.emit(foe)

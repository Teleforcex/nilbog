class_name Cousin
extends Node3D
## Hired with golden eggs. Wanders about the hall and hits whoever he meets, with whatever he found in the shed; the panaxe is Nilbog's alone.
## Hurt, he goes to the healing spores. Felled beside them he soon gets up again; felled anywhere else, he is carried home and comes back later.
## With a nurse's apron he looks after Nilbog and the others instead.

signal struck(who: Hero)
signal perished(at: Vector3)
signal returned
signal healed(at: Vector3)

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
var job := "fighter"
var nilbog: Nilbog
var family: Array[Cousin] = []
var home := Vector3.ZERO
var quicker := 1.0         # a good nursery has him back on his feet sooner
var cares := 4.0           # hit points a second, from a healer
var _far := false          # felled far from any spores: he comes back from home
var _drip := 0.0
var inside: Trap            # the mimic he hides in
var pushed := 0.0          # somebody has just stood in his way: see Crowd
var _tired := false
var hall := PackedVector3Array()   # where he may wander; empty: he stays at his post
var _stroll := randf_range(4.0, 10.0)   # until he feels like going somewhere else

var kin := "goblin"
var of := {}               # what his kind is good at: data/kin.json
var full := 1.0

static func kin_of(job_: String, number: int) -> String:
	return "gremlin" if job_ == "mender" else "hobgoblin" if job_ == "fighter" and number % 2 == 1 else "goblin"

func setup(number: int, all: Dictionary) -> void:
	kin = kin_of(job, number)
	of = all[kin]
	full = float(tuning.cousin_health) * float(of.health)
	health = full
	position = post
	add_child(doll)
	doll.build({"figure": "goblin", "height": of.height, "tool": "none" if job == "healer" else of.tool if of.has("tool") else ["club", "fork", "hammer"][number % 3]})
	_moves = [["slash", "chop"], ["thrust", "thrust"], ["chop", "backhand"]][number % 3]
	_life = Shapes.part({"shape": "box", "size": [0.8, 0.07, 0.02], "at": [0, float(of.height) + 0.49, 0], "color": "50c040", "glow": 0.6})
	_life.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_life.hide()
	add_child(_life)
	doll.outfit(["gear_mitre", "gear_apron", "gear_gloves"] if job == "healer" else of.wears if of.has("wears") else [[], ["gear_apron"], []][number % 3])
	doll.hard_hat(float(of.get("hat", 1.0)))

## How it stands with him, for when he changes his job: [is he up, where, his health as a share, how long he is out, carried home, in which box].
func state() -> Array:
	return [up(), position, health / full, _out, _far, inside]

func resume(s: Array) -> void:
	position = s[1]
	health = s[2] * full
	_out = s[3]
	_far = s[4]
	if s[5]:
		hide_in(s[5])
	if _out > 0.0:
		doll.die()
		visible = not _far

## The long way, round corners.
func _go(to: Vector3, delta: float, speed := 3.2 * float(of.speed)) -> void:
	var way := house.path(position, to)
	var next := way[1] if way.size() > 1 else to
	var step := next - position
	step.y = 0.0
	doll.moving = true
	if step.length() > 0.05:
		doll.rotation.y = lerp_angle(doll.rotation.y, atan2(step.x, step.z), minf(1.0, delta * 12.0))
		_step(step.normalized() * minf(speed * delta, step.length()))

## A straight line may cut a corner: then along the wall. Whoever is in the wall already may walk out of it.
func _step(by: Vector3) -> void:
	for go: Vector3 in [by, Vector3(by.x, 0, 0), Vector3(0, 0, by.z)]:
		if not go.is_zero_approx() and (not house.solid(house.cell(position + go)) or house.solid(house.cell(position))):
			position += go
			return

func up() -> bool:
	return _out <= 0.0 and inside == null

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

## Whoever of the family is worst off, himself left out. True while there is somebody to look after.
func _nurse(delta: float) -> bool:
	var worst: Node3D = null
	var least := 0.92
	for who: Node3D in [nilbog as Node3D] + family.map(func(c: Cousin) -> Node3D: return c):
		if who == self or who == null or not who.up() or who.health <= 0.0:
			continue
		if who.health / who.full < least:
			least = who.health / who.full
			worst = who
	if worst == null:
		return false
	if worst.position.distance_to(position) > 1.5:
		_go(worst.position, delta)
		return true
	doll.moving = false
	var way := worst.position - position
	doll.rotation.y = lerp_angle(doll.rotation.y, atan2(way.x, way.z), minf(1.0, delta * 12.0))
	worst.health = minf(worst.full, worst.health + cares * delta)
	_drip -= delta
	if _drip <= 0.0:
		_drip = 0.5
		doll.attack("cast", 0.2, 0.45)
		healed.emit(worst.position)
	return true

func hurt(n: float) -> void:
	health -= n * 0.9

func _physics_process(delta: float) -> void:
	_wait -= delta
	if inside:
		if is_instance_valid(inside):   # somebody moves the box about
			position = inside.position
			post = position
		else:
			jump_out()
		return
	var ring: Variant = _spores()
	var beside: bool = ring != null and position.distance_to(ring) < float(tuning.spore_reach)
	_life.visible = health < full - 0.5 and up()
	_life.rotation.y = Shapes.yaw
	_life.scale.x = clampf(health / full, 0.02, 1.0)
	if not up():
		_out -= delta
		if up():
			health = full
			doll.play("")
			if _far:
				_far = false
				position = home
				visible = true
				returned.emit()
		elif _far and _out < float(tuning.cousin_back) / quicker - 3.0:
			visible = false      # somebody has carried him off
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
			_far = true
			_out = float(tuning.cousin_back) / quicker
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
	if job == "healer" and _nurse(delta):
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
		_go(post, delta, 2.2 * float(of.speed))
	elif doll.moving:
		_step(way.normalized() * minf(3.2 * float(of.speed) * delta, way.length()))
	elif foe and _wait <= 0.0:
		_wait = 1.2
		_side = not _side
		doll.attack(_moves[int(_side)], 0.26, 0.55)
		_blow = 0.26
	if _blow > 0.0:
		_blow -= delta
		if _blow <= 0.0 and foe and foe.position.distance_to(position) < 1.5:
			struck.emit(foe)

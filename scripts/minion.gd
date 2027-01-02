class_name Minion
extends Node3D
## Bones of a hero, back on their feet. Goes for the nearest hero, gets in his way, and is a heap of bones by morning.

signal struck(who: Hero)
signal fell(at: Vector3)

var house: House
var heroes: Array[Hero]
var tuning: Dictionary
var kind: Dictionary        # whose bones they were
var whose := ""             # fighter, rogue...
var nilbog: Nilbog
var health := 1.0
var pushed := 0.0          # somebody has just stood in his way: see Crowd
var _wait := 0.0
var _time := randf() * 9.0
var _rise := 0.0
var _way: PackedVector3Array
var _look := 0.0
var _swing := 0.0
var _blow := 0.0
var _hits := false
var _side := 1.0
var _beast: Beast
var post := Vector3.ZERO
var _body: Node3D
var _legs: Array[Node3D] = []

func _ready() -> void:
	post = position
	health = kind.health
	if kind.has("prop"):   # not bones: a beast of ours
		_beast = Beast.new()
		add_child(_beast)
		_beast.build({"beast": kind.prop, "height": 0.6})
		_beast.hard_hat()
		_rise = 1.0
		_grow()
		return
	var looks := Shapes.prop("bones")
	add_child(looks)
	_body = looks.find_child("moves", true, false)
	for n in ["left", "right"]:
		_legs.append(looks.find_child(n, true, false))
	if kind.has("golem"):
		_pile()
	else:
		_hat()
	if kind.has("shines"):    # the magic in him
		for x in [-0.06, 0.06]:
			_body.add_child(Shapes.part({"shape": "sphere", "size": [0.07, 0.07, 0.06], "at": [x, 0.92, 0.16], "color": kind.shines, "glow": 2.5}))
		_body.add_child(Shapes.part({"shape": "sphere", "size": [0.16, 0.2, 0.12], "at": [0, 0.6, 0.0], "color": kind.shines, "glow": 1.8}))
	elif kind.get("glows", false):   # strong magic: one sees it from afar
		var l := OmniLight3D.new()
		l.light_color = Color("b050ff")
		l.omni_range = 1.5
		l.light_energy = 1.1
		l.position = Vector3(0, 0.95, 0.35)
		_body.add_child(l)
		for x in [-0.06, 0.06]:
			_body.add_child(Shapes.part({"shape": "sphere", "size": [0.05, 0.05, 0.05], "at": [x, 0.92, 0.16], "color": "d890ff", "glow": 2.0}))
	scale = Vector3(kind.size, 0.05, kind.size)

var _age := 0.0
var _stage := -1

## Spiders: small, then not so small, then nobody laughs any more. Each time all its wounds are gone.
func _grow() -> void:
	if whose != "spider":
		scale = Vector3.ONE * float(kind.size)
		return
	var steps: Array = tuning.hatch_grows
	var at := 0
	for i in steps.size():
		if _age >= float(steps[i][0]):
			at = i
	if at == _stage:
		return
	_stage = at
	var grown := kind.duplicate() if kind.has("born") else kind.merged({"born": [kind.health, kind.power, kind.size]})
	grown.health = float(grown.born[0]) * float(steps[at][2])
	grown.power = float(grown.born[1]) * float(steps[at][2])
	grown.size = float(grown.born[2]) * float(steps[at][1])
	kind = grown
	health = kind.health
	create_tween().tween_property(self, "scale", Vector3.ONE * float(kind.size), 0.4).set_trans(Tween.TRANS_BACK)

func _physics_process(delta: float) -> void:
	_age += delta
	if whose == "spider":
		_grow()
	_time += delta
	_wait -= delta
	_look -= delta
	pushed -= delta
	if _blow > 0.0:   # back, back, and then all at once
		var before := _blow
		_blow -= delta
		_swing = lerpf(_swing, -0.9, minf(1.0, delta * 9.0))
		if before > 0.12 and _blow <= 0.12:
			_hits = true
	else:
		_swing = move_toward(_swing, 0.0, delta * 3.5)
	if _blow <= 0.12 and _blow > 0.0:
		_swing = 1.3
	if _rise < 1.0:   # climbing out of the floor
		_rise += delta * 1.6
		scale.y = clampf(_rise, 0.05, 1.0) * float(kind.size)
		return
	if kind.has("regrows"):
		health = minf(float(kind.health), health + float(kind.regrows) * delta)
	if kind.has("heals") and nilbog and nilbog.up() and nilbog.position.distance_to(position) < 3.5:
		nilbog.health = minf(nilbog.full, nilbog.health + float(kind.heals) * delta)
	var foe: Hero = null
	var near: float = tuning.minion_reach
	for h in heroes:
		if not h.is_up():
			continue
		var far := h.position.distance_to(position)
		if far < near:
			near = far
			foe = h
	if health <= 0.0:
		fell.emit(position)
		queue_free()
		return
	if _hits:
		_hits = false
		_side = -_side
		if foe and near < float(kind.get("far", 1.3)):
			struck.emit(foe)
	var walks := false
	if foe:
		if near < float(kind.get("far", 1.3)) - 0.35:
			_way.clear()
			_turn(foe.position - position, delta)
			if _wait <= 0.0:
				_wait = float(kind.get("every", 1.1))
				_blow = float(kind.get("draws", 0.4))
				if _beast:
					_beast.attack("bite", _blow - 0.1, 0.6)
		elif _look <= 0.0:
			_look = 0.4
			_way = house.path(position, foe.position)
			if _way.size() > 1:
				_way.remove_at(0)
	elif kind.has("stays") and _way.is_empty() and position.distance_to(post) > 0.6:   # back to where he stands
		_way = house.path(position, post)
		if _way.size() > 1:
			_way.remove_at(0)
	if not _way.is_empty():
		walks = true
		_turn(_way[0] - position, delta)
		position = position.move_toward(_way[0], float(kind.speed) * delta)
		if position.distance_to(_way[0]) < (0.45 if pushed > 0.0 else 0.05):
			_way.remove_at(0)
	if _beast:
		_beast.moving = walks
		return
	for i in 2:
		_legs[i].rotation.x = sin(_time * 11.0 + i * PI) * 0.6 if walks else 0.0
	_body.rotation = Vector3(0.5 * _swing, 0.7 * _swing * _side, sin(_time * 11.0) * 0.06 if walks else 0.0)

func up() -> bool:
	return _rise >= 1.0 and health > 0.0

func hurt(n: float) -> void:
	health -= n
	_swing = -0.5

## Too many bones for one man: extra arms of ribs, a skull on each shoulder, and spikes down his back.
func _pile() -> void:
	for s in [-1, 1]:
		_body.add_child(Shapes.part({"shape": "sphere", "size": [0.26, 0.24, 0.26], "at": [s * 0.3, 0.82, 0.02], "color": "e0d4b4"}))
		for x in [-0.05, 0.05]:
			_body.add_child(Shapes.part({"shape": "sphere", "size": [0.06, 0.06, 0.04], "at": [s * 0.3 + x, 0.83, 0.14], "color": "1a1008"}))
		for i in 3:
			_body.add_child(Shapes.part({"shape": "capsule", "size": [0.07, 0.42, 0.07], "at": [s * 0.34, 0.66 - 0.11 * i, 0.05], "color": "d8caa4", "tilt": s * (62.0 + 9.0 * i)}))
	for i in 5:
		_body.add_child(Shapes.part({"shape": "cone", "size": [0.09, 0.26, 0.09], "at": [0, 0.95 - 0.13 * i, -0.17], "color": "c8b890"}))
		_body.get_child(-1).rotation.x = -1.1

## What he still has on: that is how one knows who it was. His face looks along +z here.
func _hat() -> void:
	var bits: Array = {
		"straw": [["cylinder", [0.5, 0.03, 0.5], 0.93, "b08a3c"], ["sphere", [0.27, 0.2, 0.27], 0.95, "b08a3c"]],
		"helm": [["sphere", [0.34, 0.28, 0.34], 0.93, "8890a0"], ["cylinder", [0.38, 0.04, 0.38], 0.89, "5c5048"]],
		"hood": [["sphere", [0.35, 0.36, 0.3], 0.92, "5a3878", -0.07], ["cone", [0.2, 0.24, 0.2], 1.1, "5a3878", -0.09]],
		"point": [["cylinder", [0.56, 0.03, 0.56], 0.94, "243a90"], ["cone", [0.3, 0.5, 0.3], 1.18, "243a90"]],
		"mitre": [["cylinder", [0.28, 0.24, 0.28], 1.03, "ece4d0"], ["box", [0.05, 0.18, 0.3], 1.05, "d8a030"]],
		"plume": [["sphere", [0.36, 0.34, 0.36], 0.92, "b8c0cc"], ["sphere", [0.08, 0.34, 0.3], 1.16, "b02020"]]}[kind.hat]
	for b: Array in bits:
		_body.add_child(Shapes.part({"shape": b[0], "size": b[1], "at": [0, b[2], b[4] if b.size() > 4 else 0], "color": b[3]}))

func _turn(way: Vector3, delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, atan2(way.x, way.z), minf(1.0, delta * 12.0))

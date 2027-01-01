class_name Cousin
extends Node3D
## Hired with golden eggs. Guards one stretch of the hall with a small pan, and needs a lie-down when it gets too much.

signal struck(who: Hero)

var house: House
var heroes: Array[Hero]
var post := Vector3.ZERO
var tuning: Dictionary
var doll := Figure.new()
var health := 1.0
var _wait := 0.0
var _out := 0.0

func setup(number: int) -> void:
	health = tuning.cousin_health
	position = post
	add_child(doll)
	doll.build({"figure": "goblin", "height": 0.86, "tool": "pan"})
	doll.outfit([["gear_straw"], ["gear_bucket"], ["gear_hood", "gear_apron"]][number % 3] + ["no_beard"])

func up() -> bool:
	return _out <= 0.0

func _physics_process(delta: float) -> void:
	_wait -= delta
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
		if h.data.has("melee") and h.position.distance_to(position) < 1.3:
			health -= h.data.hit * 0.35 * delta
		if h.position.distance_to(post) < near and house.sees(position, h.position):
			near = h.position.distance_to(post)
			foe = h
	if health <= 0.0:
		_out = tuning.cousin_rest
		doll.moving = false
		doll.die()
		return
	var goal := foe.position if foe else post
	var way := goal - position
	way.y = 0.0
	doll.moving = way.length() > (1.1 if foe else 0.1)
	if way.length() > 0.05:
		doll.rotation.y = lerp_angle(doll.rotation.y, atan2(way.x, way.z), minf(1.0, delta * 12.0))
	if doll.moving:
		position += way.normalized() * minf(3.2 * delta, way.length())
	elif foe and _wait <= 0.0:
		_wait = 1.2
		doll.play(["left", "right"].pick_random(), 2.0)
		struck.emit(foe)

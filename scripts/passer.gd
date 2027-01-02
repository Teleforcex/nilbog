class_name Passer
extends Node3D
## Anybody on the road: villagers and the king's guards. Much simpler than a hero: he stands, runs, hits and falls.

signal fell(who: Passer)

var looks := Figure.new()
var nerve := 3            # so many blows, and he has had enough
var mood := "stand"       # stand, go, chase, throw, slide, flee, down
var goal := Vector3.ZERO
var speed := 3.4
var foe: Nilbog
var helmet := false
var _wait := 0.0
var _push := Vector3.ZERO
var _left := 0.0

static func make(figure: String, tool := "none") -> Passer:
	var p := Passer.new()
	var d := {"figure": figure, "height": randf_range(1.66, 1.82), "tool": "sword" if figure == "fighter" else tool}
	p.helmet = figure == "fighter"
	p.add_child(p.looks)
	p.looks.build(d)
	return p

## Where Nilbog is, as the road counts.
func _foe_at() -> Vector3:
	return foe.position - (get_parent() as Node3D).position

func up() -> bool:
	return mood not in ["down", "flee", "slide"]

func face(at: Vector3) -> void:
	looks.rotation.y = atan2(at.x - position.x, at.z - position.z)

func go(to: Vector3, fast := 3.4) -> void:
	goal = to
	speed = fast
	mood = "go"

func hit(way: Vector3, heavy := false) -> void:
	if not up():
		return
	nerve -= 2 if heavy else 1
	_push = way * (3.5 if heavy else 1.6)
	looks.hold(0.07)
	if nerve <= 0:
		drop()

func drop() -> void:
	if mood == "down":
		return
	mood = "down"
	looks.moving = false
	looks.die()
	fell.emit(self)

## Porridge: his feet go on, he does not.
func slide(to: Vector3) -> void:
	mood = "slide"
	goal = to
	looks.moving = false
	looks.tumble(0.9)

func flee() -> void:
	mood = "flee"
	_left = 6.0

func _process(delta: float) -> void:
	_wait -= delta
	position += _push * delta
	_push = _push.lerp(Vector3.ZERO, minf(1.0, delta * 7.0))
	var to := goal - position
	to.y = 0.0
	match mood:
		"go", "slide":
			if to.length() < 0.12:
				if mood == "slide":
					drop()
				else:
					mood = "stand"
					looks.moving = false
				return
			position += to.normalized() * minf(speed * delta, to.length())
			if mood == "go":
				_turn(to, delta)
				looks.moving = true
		"chase":
			to = _foe_at() - position
			to.y = 0.0
			_turn(to, delta)
			looks.moving = to.length() > 1.25
			if looks.moving:
				position += to.normalized() * speed * delta
			elif _wait <= 0.0:
				_wait = 1.5
				looks.swing()
				foe.hurt(3.0)
		"throw":
			_turn(_foe_at() - position, delta)
		"flee":
			_left -= delta
			position += Vector3(signf(position.x - _foe_at().x + 0.01) * 0.4, 0, -1).normalized() * 4.4 * delta
			_turn(Vector3(0, 0, -1), delta)
			looks.moving = true
			if _left <= 0.0:
				queue_free()

func _turn(way: Vector3, delta: float) -> void:
	if way.length() > 0.05:
		looks.rotation.y = lerp_angle(looks.rotation.y, atan2(way.x, way.z), minf(1.0, delta * 9.0))

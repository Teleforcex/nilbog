class_name Nilbog
extends CharacterBody3D
## The goblin himself: walk, dash, frying pan. Knocked out, he gets up again.

signal swung(at: Vector3, way: Vector3)
signal knocked_out

var tuning: Dictionary
var active := false
var health := 1.0
var steer: Variant = null   # Murphy's hand on the stick
var facing := Vector3.LEFT
var doll := Doll.new()
var full := 30.0        # these five change with skills, rooms and clothes
var mends := 0.8
var walk := 4.6
var dash_more := 1.0
var _out := 0.0
var _dash := 0.0
var _dash_wait := 0.0
var _pan_wait := 0.0

func setup(t: Dictionary) -> void:
	tuning = t
	health = t.nilbog_health
	var col := CollisionShape3D.new()
	col.shape = CapsuleShape3D.new()
	col.shape.radius = 0.28
	col.shape.height = 1.0
	col.position.y = 0.55
	add_child(col)
	add_child(doll)
	doll.build({"height": 1.05, "color": "7a9c44", "skin": "86ac4c", "hat": "goblin", "tool": "pan", "boxers": "hearts"})

func up() -> bool:
	return _out <= 0.0

func hurt(amount: float) -> void:
	if not up() or _dash > 0.0:
		return
	health -= amount
	if health <= 0.0:
		_out = tuning.knocked_out_seconds
		knocked_out.emit()

func swing() -> void:
	if active and up() and _pan_wait <= 0.0:
		_pan_wait = tuning.pan_every
		doll.swing()
		swung.emit(position, facing)

func dash() -> void:
	if active and up() and _dash_wait <= 0.0:
		_dash = tuning.dash_seconds * dash_more
		_dash_wait = tuning.dash_every

func _physics_process(delta: float) -> void:
	# Time slows while placing traps; Nilbog slows with it.
	_dash -= delta
	_dash_wait -= delta
	_pan_wait -= delta
	if not up():
		_out -= delta
		doll.rotation.x = -PI / 2
		doll.moving = false
		if up():
			health = full
			doll.rotation.x = 0.0
		return
	health = minf(full, health + mends * delta)
	var move := Input.get_vector("left", "right", "forward", "back") if active else Vector2.ZERO
	if steer != null and active:
		move = steer
	var way := Vector3(move.x, 0, move.y)
	if way.length() > 0.1:
		facing = way.normalized()
	velocity = facing * float(tuning.dash_speed) if _dash > 0.0 else way * walk
	move_and_slide()
	position.y = 0.0
	doll.moving = velocity.length() > 0.3
	doll.rotation.y = lerp_angle(doll.rotation.y, atan2(facing.x, facing.z), minf(1.0, delta * 14.0))

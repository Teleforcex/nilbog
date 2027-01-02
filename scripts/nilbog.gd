class_name Nilbog
extends CharacterBody3D
## The goblin himself: walk, dash, frying pan. Knocked out, he gets up again.

signal swung(at: Vector3, way: Vector3, blow: int)

# The three blows: animation, when it lands, how long it takes.
const BLOWS := [["pan_side", 0.17, 0.36], ["pan_back", 0.17, 0.36], ["pan_over", 0.32, 0.6], ["right", 0.14, 0.32]]
const THROW := 3
signal threw(at: Vector3, way: Vector3)
signal knocked_out

var tuning: Dictionary
var active := false
var health := 1.0
var steer: Variant = null   # Murphy's hand on the stick
var facing := Vector3.LEFT
var turn := 0.0             # which way the camera looks: forward is up the screen
var doll: Doll = Figure.new()
var full := 30.0        # these five change with skills, rooms and clothes
var mends := 0.0
var walk := 4.6
var dash_more := 1.0
var _out := 0.0
var _dash := 0.0
var _dash_wait := 0.0
var _blow := -1            # which blow is going on
var _next := 0             # which comes next
var _blow_time := 0.0
var _chance := 0.0         # so long the next blow still belongs to the same combo
var _want := 0.0           # a press a moment too early still counts
var chilled := 0.0         # ice: slower for so long
var sick := 0.0            # poison: so many seconds more
var sick_rate := 0.0
var quick := 1.0           # a pan that was ground light swings faster
var rage := 0.0            # so long he swings twice as fast
var throws := 1.0          # how fast he throws
var _want_rock := 0.0
var _rock_wait := 0.0
var _life: Node3D
var wish := Vector3.ZERO   # where he is being sent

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
	doll.build({"figure": "goblin", "height": 1.02, "tool": "pan"})
	_life = Shapes.part({"shape": "box", "size": [0.9, 0.08, 0.02], "at": [0, 1.75, 0], "color": "50c040", "glow": 0.6})
	_life.rotation.y = Shapes.yaw
	_life.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_life)

func up() -> bool:
	return _out <= 0.0

## Can a hero see him?
func seen() -> bool:
	return up()

## Heroes stand in his way: he gets round them, not through. A roll goes between their legs, and grease helps.
var against := []          # [which way the hero is, how far he is inside him, who]
## His own people let him through, but slowly.
var squeezed := 0.0        # 0 nobody touches him, 1 as tight as it gets
var falls := 0             # tonight
var helped := true         # Henrietta is near: see rise_for

func hurt(amount: float) -> void:
	if not up() or _dash > 0.0:
		return
	health -= amount
	if health <= 0.0:
		falls += 1
		_out = (float(tuning.knocked_out_seconds) + float(tuning.knocked_out_more) * (falls - 1)) * (1.0 if helped else 2.0)
		doll.die()
		knocked_out.emit()

## Straight back on his feet, half mended.
func rise() -> void:
	_out = 0.05
	health = full * 0.5

func swing() -> void:
	_want = 0.2

func throw_rock() -> void:
	_want_rock = 0.1

func rock_ready() -> bool:
	return _rock_wait <= 0.0 and _blow < 0

func busy() -> bool:
	return _blow >= 0

## Only the arm stops for a blink; his feet keep going.
func hold(seconds: float) -> void:
	doll.hold(seconds)

func _fight(delta: float) -> void:
	rage -= delta
	if rage > 0.0:
		delta *= 2.0
	if _blow >= 0 and _blow != THROW:
		delta *= quick
	_want -= delta
	_want_rock -= delta
	_rock_wait -= delta
	_chance -= delta
	if _blow < 0:
		if not active or _dash > 0.0:
			return
		if _want_rock > 0.0 and _rock_wait <= 0.0:
			_blow = THROW
			_rock_wait = float(tuning.rock_every) / throws
		elif _want > 0.0:
			_blow = _next if _chance > 0.0 else 0
		else:
			return
		_blow_time = 0.0
		var fast := (0.5 if rage > 0.0 else 1.0) / (quick if _blow != THROW else 1.0)
		if _blow == THROW:   # with the free hand
			doll.play("right", 2.1 / fast)
		else:
			doll.attack(BLOWS[_blow][0], BLOWS[_blow][1] * fast, BLOWS[_blow][2] * fast)
	var before := _blow_time
	_blow_time += delta
	if before < BLOWS[_blow][1] and _blow_time >= BLOWS[_blow][1]:
		if _blow == THROW:
			threw.emit(position, facing)
		else:
			swung.emit(position, facing, _blow)
	if _blow_time >= BLOWS[_blow][2]:
		if _blow != THROW:
			_next = (_blow + 1) % THROW
			_chance = 0.6
		_blow = -1

func dash() -> void:
	if active and up() and _dash_wait <= 0.0:
		_dash = tuning.dash_seconds * dash_more
		_dash_wait = tuning.dash_every
		_blow = -1      # a dash breaks off a blow
		doll.tumble(_dash)
		_want = 0.0

func _physics_process(delta: float) -> void:
	# Time slows while placing traps; Nilbog slows with it.
	_dash -= delta
	_dash_wait -= delta
	if not up():
		_life.hide()
		_out -= delta
		doll.moving = false
		if up():
			health = full * float(tuning.up_again)
			_blow = -1
			doll.play("")
		return
	chilled -= delta
	sick -= delta
	if sick > 0.0 and health > 1.0:   # poison alone does not fell him
		health = maxf(1.0, health - sick_rate * delta)
	health = minf(full, health + mends * delta)   # the game says when: see healing() there
	var move := Input.get_vector("left", "right", "forward", "back") if active else Vector2.ZERO
	var way := Vector3(move.x, 0, move.y).rotated(Vector3.UP, turn)
	if steer != null and active:
		way = Vector3(steer.x, 0, steer.y)
	wish = way
	if chilled > 0.0:
		way *= float(tuning.chill)
	_life.visible = active and health < full - 0.5
	_life.rotation.y = Shapes.yaw
	_life.scale.x = 0.9 * clampf(health / full, 0.02, 1.0)
	_fight(delta)
	if way.length() > 0.1 and _blow < 0:
		facing = way.normalized()
	velocity = facing * float(tuning.dash_speed) if _dash > 0.0 else way * walk
	if _blow >= 0 and _dash <= 0.0:
		velocity = way * walk * 0.8
	if _dash <= 0.0:
		velocity *= 1.0 - float(tuning.squeeze) * squeezed
		for a: Array in against:
			var into := velocity.dot(a[0])
			if into > 0.0:   # not a step further, but a little aside
				velocity += -a[0] * into + (a[0] as Vector3).cross(Vector3.UP) * into * 0.3
		for a: Array in against:   # and out again, if he ended up inside one
			velocity -= a[0] * minf(2.2, a[1] * 9.0)
	var was := position
	move_and_slide()
	for a: Array in against:   # a wall behind him must not press him into anybody
		if _dash <= 0.0 and is_instance_valid(a[2]):
			var far: float = (a[2].position - position).slide(Vector3.UP).length()
			if far < 0.45 and far < (a[2].position - was).slide(Vector3.UP).length():
				position = was
	position.y = 0.0
	doll.moving = velocity.length() > 0.3
	doll.rotation.y = lerp_angle(doll.rotation.y, atan2(facing.x, facing.z), minf(1.0, delta * 22.0))

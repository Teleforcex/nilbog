class_name Hero
extends Node3D
## Walks the hall, grabs loot, carries it out. Beaten when health OR nerve runs out.

signal reached_loot(who: Hero)
signal gone(who: Hero)
signal beaten(who: Hero)
signal hit_nilbog(damage: float)

var data: Dictionary
var title := ""
var health := 1.0
var health_full := 1.0
var morale := 1.0
var morale_full := 1.0
var loot := 0
var state := "in"   # in, out, beaten
var nilbog: Node3D
var doll := Doll.new()
var _way: PackedVector3Array = []
var _step := 1
var _slow := 1.0
var _slow_left := 0.0
var _hit_wait := 0.0
var _burst := 0.0
var _chain := {}    # trap kind -> when it hit
var _clock := 0.0
var _bars: Array[MeshInstance3D] = []
var _bag: Node3D
var feathered := false

func setup(d: Dictionary, level: Dictionary, way: PackedVector3Array, called := "") -> void:
	data = d
	title = called if called != "" else d.name
	health_full = d.health * level.power
	morale_full = d.morale * level.power
	health = health_full
	morale = morale_full
	_way = way.duplicate()   # each hero turns round on their own
	position = way[0]
	_burst = randf_range(2.0, d.burst_every)
	add_child(doll)
	doll.build(d)
	doll.scale = Vector3.ONE * level.size
	for i in 2:
		var b := Shapes.part({"shape": "box", "size": [0.7, 0.07, 0.02], "at": [0, d.height + 0.5 - i * 0.1, 0], "color": ["e04040", "50a8f0"][i], "glow": 0.6})
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(b)
		_bars.append(b)

func is_slow() -> bool:
	return _slow_left > 0.0

## Different traps soon after each other count for more.
func chain(kind: String, t: Dictionary) -> float:
	_chain[kind] = _clock
	var n := 0
	for k in _chain:
		if _clock - _chain[k] <= t.chain_seconds:
			n += 1
	return minf(1.0 + t.chain_step * (n - 1), t.chain_most)

func slow(amount: float, seconds: float) -> void:
	_slow = amount
	_slow_left = seconds

func hurt(damage: float, nerve: float) -> void:
	if state == "beaten":
		return
	health -= damage
	morale -= nerve
	doll.scale = Vector3.ONE * 1.25
	create_tween().tween_property(doll, "scale", Vector3.ONE, 0.2)
	if health <= 0.0 or morale <= 0.0:
		state = "beaten"
		_slow_left = 0.0
		for b in _bars:
			b.hide()
		if _bag:
			_bag.hide()
		beaten.emit(self)
		_turn_back()

func push_back(by: float) -> void:
	if state != "beaten" and _step > 0:
		position = position.move_toward(_way[_step - 1], by)

func grab(n: int) -> void:
	loot = n
	state = "out"
	_bag = Shapes.part({"shape": "sphere", "size": [0.5, 0.45, 0.45], "at": [0, data.height * 0.6, -0.35], "color": "c89a3c", "glow": 0.3})
	doll.add_child(_bag)
	_turn_back()

func _turn_back() -> void:
	if _way[-1].x > _way[0].x:   # still facing in
		_way.reverse()
		_step = clampi(_way.size() - _step, 1, _way.size() - 1)

func _physics_process(delta: float) -> void:
	_clock += delta
	_slow_left -= delta
	_hit_wait -= delta
	var speed: float = data.speed
	if state == "beaten":
		speed *= 2.6
	else:
		if is_slow():
			speed *= _slow
		_burst -= delta
		if _burst < 0.0:
			speed *= data.burst
			if _burst < -data.burst_seconds:
				_burst = data.burst_every
		if nilbog and nilbog.up() and position.distance_to(nilbog.position) < 1.15:
			doll.moving = false
			_face(nilbog.position - position, delta)
			if _hit_wait <= 0.0:
				_hit_wait = 1.3
				doll.swing()
				hit_nilbog.emit(data.hit)
			_show_bars()
			return
	doll.moving = true
	var goal := _way[_step]
	_face(goal - position, delta)
	position = position.move_toward(goal, speed * delta)
	if position.distance_to(goal) < 0.01:
		_step += 1
		if _step >= _way.size():
			_step = _way.size() - 1
			if state == "in":
				reached_loot.emit(self)
			else:
				set_physics_process(false)
				gone.emit(self)
				queue_free()
	_show_bars()

func _face(way: Vector3, delta: float) -> void:
	if way.length() > 0.01:
		doll.rotation.y = lerp_angle(doll.rotation.y, atan2(way.x, way.z), minf(1.0, delta * 10.0))

func _show_bars() -> void:
	_bars[0].scale.x = maxf(0.01, 0.7 * health / health_full)
	_bars[1].scale.x = maxf(0.01, 0.7 * morale / morale_full)

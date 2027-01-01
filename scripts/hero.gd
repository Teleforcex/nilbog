class_name Hero
extends Node3D
## Walks the hall, grabs loot (or Henrietta) and carries it out. Beaten when health OR nerve runs out.
## What a class can do is in heroes.json: melee, disarm, cast, zap, revive, sturdy, wants, king.

signal reached_loot(who: Hero)
signal gone(who: Hero)
signal beaten(who: Hero)
signal hit_nilbog(damage: float)
signal snooped(who: Hero, room: String)
signal cast(who: Hero)
signal undressed(what: String, line: String)

var data: Dictionary
var level: Dictionary
var title := ""
var health := 1.0
var health_full := 1.0
var morale := 1.0
var morale_full := 1.0
var loot := 0
var henrietta := false      # is he carrying her?
var state := "in"           # in, out, beaten
var cursed := 0.0           # traps hurt him twice as much
var _fear := 0.0
var _ail := 0.0
var _ail_rate := 0.0
var risen := false          # a cleric has put him back on his feet once
var counted := false        # his pants are in the tally
var look_for := 3.0
var nilbog: Nilbog
var house: House
var slain := false          # struck down for good: no fleeing, no getting up
var doll: Doll
var _aim := -1.0            # a blow is on its way
var _way: PackedVector3Array = []
var _step := 1
var _stops: Array = []        # [place, room or ""] he wants to see before the hoard
var _snoop := 0.0           # having a look around
var snooping := ""
var pocket := {}            # what he took from a room: {"what", "many"}
var _slow := 1.0
var _slow_left := 0.0
var _stun := 0.0
var _hit_wait := 0.0
var _pan_wait := 0.0       # the pan knocks him back only now and then
var _cast_wait := 2.0
var _burst := 0.0
var _chain := {}            # trap kind -> [when, how much it counts]
var _clock := 0.0
var _stage := 0
var _rethink := false       # after a shove: find the way again
var _bars: Array[MeshInstance3D] = []
var _bag: Node3D

func setup(d: Dictionary, lv: Dictionary, in_house: House, called := "") -> void:
	data = d
	level = lv
	house = in_house
	title = called if called != "" else d.name
	var tough: float = lv.power * lv.get("tough", 1.0)
	health_full = d.health * tough
	morale_full = d.morale * tough
	health = health_full
	morale = morale_full
	position = house.at(house.door_cell)
	go(house.loot_at)
	_burst = randf_range(2.0, d.burst_every)
	doll = Figure.new() if d.has("figure") else Doll.new()
	add_child(doll)
	doll.build(d.merged(lv))
	doll.scale = Vector3.ONE * lv.size
	for i in 2:
		var b := Shapes.part({"shape": "box", "size": [_bar_width(), 0.07, 0.02], "at": [0, d.height * lv.size + 0.55 - i * 0.1, 0], "color": ["b02020", "4878a8"][i], "glow": 0.5})
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.rotation.y = PI / 4   # square to the camera
		b.visible = not d.has("king")   # his hangs across the screen
		add_child(b)
		_bars.append(b)

	if d.has("king"):   # the Radiant: he pays two men and a mirror for this
		var glory := OmniLight3D.new()
		glory.position = Vector3(0, 3.0, 0.9)
		glory.light_color = Color("ffd890")
		glory.light_energy = 0.4
		glory.omni_range = 4.5
		add_child(glory)

func _bar_width() -> float:
	return 0.7

## On his way in he wanders: a little to the left, a little to the right, and now and then into a room.
func plan(rooms: Dictionary, curious: float) -> void:
	_stops.clear()
	if data.has("king"):
		return
	var way: int = randi() % maxi(1, house.routes.size())
	var base: PackedVector3Array = house.path(position, house.loot_at) if way == 0 else house.routes[way]
	var i := randi_range(3, 7)
	while i < base.size() - 5:
		var c := house.cell(base[i]) + Vector2i(randi_range(-2, 2), randi_range(-2, 2))
		if house.can_place(c) and house.room_at(c) == "" and house.sees(base[i], house.at(c)):
			_stops.append([house.at(c), ""])
		elif way > 0:   # or he would take the short way after all
			_stops.append([base[i], ""])
		i += randi_range(5, 9)
	if not rooms.is_empty() and randf() < curious:
		var id: String = rooms.keys().pick_random()
		var at: Vector3 = rooms[id]
		var best := 0   # on the way, where it is nearest
		for k in _stops.size() + 1:
			if k < _stops.size() and _stops[k][0].distance_to(at) < (_stops[best][0].distance_to(at) if best < _stops.size() else INF):
				best = k
		_stops.insert(mini(best + 1, _stops.size()), [at, id])
	_onward()

func _onward() -> void:
	go(house.loot_at if _stops.is_empty() else _stops[0][0])

func go(to: Vector3) -> void:
	_way = house.path(position, to)
	_step = mini(1, _way.size() - 1)

func is_slow() -> bool:
	return _slow_left > 0.0

func is_up() -> bool:
	return state != "beaten"

func carrying() -> bool:
	return loot > 0 or henrietta

## Different traps soon after each other count for more.
func chain(kind: String, weight: int, t: Dictionary, most: float) -> float:
	_chain[kind] = [_clock, weight]
	var n := 0
	var kinds := 0
	for k in _chain:
		if _clock - _chain[k][0] <= t.chain_seconds:
			n += _chain[k][1]
			kinds += 1
	if kinds < 2:
		return 1.0   # one trap alone is no chain
	return minf(1.0 + t.chain_step * (n - 1), most)

func slow(amount: float, seconds: float) -> void:
	_slow = amount
	_slow_left = seconds * (0.6 if data.has("sturdy") else 1.0)

func panned(by: float) -> void:
	if _pan_wait <= 0.0:
		_pan_wait = 2.5
		shove(by)

## Down a hole up to the chest. Strong ones are out sooner.
func sink(seconds: float) -> void:
	_slow_left = maxf(_slow_left, seconds)   # as stuck as in porridge
	_slow = 0.5
	stun(seconds)
	var t := create_tween()
	t.tween_property(doll, "position:y", -float(data.height) * level.size * 0.45, 0.12)
	t.tween_interval(maxf(0.1, _stun - 0.3))
	t.tween_property(doll, "position:y", 0.0, 0.25)

func stun(seconds: float) -> void:
	_stun = maxf(_stun, seconds * (0.5 if data.has("sturdy") else 1.0))

## Knocked back along the way he came, over whatever lies there.
func shove(by: float) -> void:
	if not is_up() or _way.is_empty():
		return
	by *= 0.4 if data.has("sturdy") else 1.0
	var back := house.path(position, house.at(house.door_cell) if state == "in" else house.loot_at)
	var at := position
	for p in back:
		var d := at.distance_to(p)
		if d >= by:
			at = at.move_toward(p, by)
			break
		at = p
		by -= d
	create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).tween_property(self, "position", at, 0.18)
	_stun = maxf(_stun, 0.22)
	_rethink = true

## Burning or poisoned: so much health a second.
func ail(rate: float, seconds: float) -> void:
	_ail_rate = maxf(rate, _ail_rate if _ail > 0.0 else 0.0)
	_ail = maxf(_ail, seconds)

## Runs back the way he came for a while.
func scare(seconds: float) -> void:
	if state == "in" and not data.has("king"):
		_fear = seconds * (0.6 if data.has("sturdy") else 1.0)
		_snoop = 0.0
		snooping = ""
		_aim = -1.0
		go(house.at(house.door_cell))

## Knocked out of what he was doing.
func flinch(seconds: float) -> void:
	stun(seconds)
	doll.hold(0.07)
	if _aim > 0.0 and not data.has("king"):
		_aim = -1.0
		_hit_wait = 0.5

func hurt(damage: float, nerve: float, deadly := false) -> void:
	if not is_up():
		return
	health -= damage
	if data.has("king"):
		health -= nerve * 0.5
	else:
		morale -= nerve
	doll.scale = Vector3.ONE * level.size * (1.04 if data.has("figure") else 1.2)
	create_tween().tween_property(doll, "scale", Vector3.ONE * level.size, 0.2)
	if data.has("king"):
		var stages: Array = data.stages
		while _stage < stages.size() and health <= health_full * (1.0 - float(_stage + 1) / stages.size()):
			undressed.emit(stages[_stage][0], stages[_stage][1])
			_stage += 1
			_stun = 2.2
	if health <= 0.0 or morale <= 0.0:
		state = "beaten"
		_slow_left = 0.0
		_stun = 0.0
		for b in _bars:
			b.hide()
		if _bag:
			_bag.queue_free()
			_bag = null
		slain = deadly and health <= 0.0 and not data.has("king")
		if slain:
			_fall()
		else:
			go(house.at(house.door_cell))
		beaten.emit(self)

func _fall() -> void:
	set_physics_process(false)
	doll.die()
	var t := create_tween()
	t.tween_interval(1.0)
	t.tween_callback(func() -> void: gone.emit(self))
	t.tween_interval(14.0)
	t.tween_property(self, "position:y", -0.8, 2.0)
	t.tween_callback(queue_free)

## A cleric's doing: back on his feet, half well, and no pants.
func rise() -> void:
	risen = true
	state = "in"
	health = health_full * 0.5
	morale = morale_full * 0.5
	_bars[0].show()
	_bars[1].visible = not data.has("king")
	_stun = 1.0
	_stops.clear()
	go(house.loot_at)

func grab(n: int, bird: Node3D = null) -> void:
	state = "out"
	loot = n
	if bird:
		henrietta = true
		bird.reparent(doll)
		bird.position = Vector3(0, float(data.height) * 1.15, 0)
	elif n > 0:
		_bag = Shapes.prop("sack")
		_bag.position = Vector3(0, data.height * 0.5, -0.36)
		doll.add_child(_bag)
	go(house.at(house.door_cell))

func _physics_process(delta: float) -> void:
	_clock += delta
	_slow_left -= delta
	_hit_wait -= delta
	_cast_wait -= delta
	_pan_wait -= delta
	_stun -= delta
	cursed -= delta
	_show_bars()
	if _ail > 0.0 and is_up():
		_ail -= delta
		health -= _ail_rate * delta
		if health <= 0.0:
			hurt(0.0, 0.0)
	if _fear > 0.0:
		_fear -= delta
		if _fear <= 0.0:
			_rethink = true
	if _stun > 0.0:
		doll.moving = false
		return
	if _rethink:
		_rethink = false
		_snoop = 0.0
		snooping = ""
		if state == "in" and _fear <= 0.0:
			_onward()
		else:
			go(house.at(house.door_cell))
	var speed: float = data.speed
	if not is_up():
		speed = maxf(speed, 1.6) * 2.4
	else:
		if is_slow():
			speed *= _slow
		if henrietta:
			speed *= 0.6
		_burst -= delta
		if _burst < 0.0:
			speed *= data.burst
			if _burst < -data.burst_seconds:
				_burst = data.burst_every
		if _fear > 0.0:
			speed *= 1.8
		elif _aim > 0.0:
			doll.moving = false
			_aim -= delta
			if _aim <= 0.0 and nilbog.seen() and position.distance_to(nilbog.position) < 1.5:
				hit_nilbog.emit(data.hit * sqrt(level.power))
			return
		if nilbog and nilbog.seen() and _fear <= 0.0:
			var away := position.distance_to(nilbog.position)
			if data.has("cast") and away < data.reach and _cast_wait <= 0.0 and house.sees(position, nilbog.position):
				_cast_wait = data.cast
				_stun = 0.5
				_face(nilbog.position - position, 1.0)
				doll.swing()
				cast.emit(self)
				return
			if data.has("melee") and away < 1.15 and not henrietta:
				doll.moving = false
				_face(nilbog.position - position, delta)
				if _hit_wait <= 0.0:
					_hit_wait = 1.5
					_aim = 0.42   # you can see it coming: step away or hit him first
					doll.swing()
				return
	if _snoop > 0.0 and is_up() and _fear <= 0.0:
		_snoop -= delta
		doll.moving = false
		_face(Vector3.FORWARD, delta)
		if _snoop <= 0.0:
			snooped.emit(self, snooping)
			snooping = ""
			_onward()
		return
	if _way.is_empty():
		return
	doll.moving = true
	var goal := _way[_step]
	_face(goal - position, delta)
	position = position.move_toward(goal, speed * delta)
	if position.distance_to(goal) < 0.01:
		_step += 1
		if _step >= _way.size():
			_step = _way.size() - 1
			if _fear > 0.0:
				return   # at the door, until he dares again
			if state == "in" and not _stops.is_empty():
				var stop: Array = _stops.pop_front()
				if stop[1] != "":
					snooping = stop[1]
					_snoop = look_for
				else:
					_onward()
			elif state == "in":
				reached_loot.emit(self)
			else:
				set_physics_process(false)
				gone.emit(self)
				queue_free()

func _face(way: Vector3, delta: float) -> void:
	if way.length() > 0.01:
		doll.rotation.y = lerp_angle(doll.rotation.y, atan2(way.x, way.z), minf(1.0, delta * 10.0))

func _show_bars() -> void:
	_bars[0].scale.x = maxf(0.01, _bar_width() * health / health_full)
	_bars[1].scale.x = maxf(0.01, _bar_width() * morale / morale_full)

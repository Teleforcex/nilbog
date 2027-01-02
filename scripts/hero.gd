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
signal called(who: Hero)
signal ached(n: float, kind: String, much: float)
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
var cursed := 0.0           # traps hurt him more: tuning.curse_harm
var bruised := 0.0          # the pan was here: and so do these, by the pan path
var _fear := 0.0
var ails := {}              # kind of damage -> [so much a second, so many seconds, not shown yet]
var caller: Hero            # who called him up: without that one he does not stay
var bolts := 0
var fooled: Array = []      # false hoards he has seen: he falls for each only once
var trick: Trap
var paid := 0               # how often a chain on him has paid
var breaking: Trap          # the false gold he is hitting
var _blows := 0
var _next_blow := 0.0
signal dodged               # he has seen a trap and goes round it
signal shown                # she was not there a moment ago
signal battered(who: Hero, what: Trap)
var _trick_seconds := 2.0
var bury: Tween
var last := "plain"         # the kind of damage that hit him last
var _call_wait := 3.0
var _stays := 999.0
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
var booty := {}             # a thing Nilbog wore, until he was down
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
var _badge := Node3D.new()
var pushed := 0.0           # somebody has just stood in his way: see Crowd
var wary := {}              # squares with traps he has made up his mind about: true, he goes round
var tumbling := 0.0         # over a trap, on his shoulder
var _tumbled := false
var _seen_for := 0.0        # who hides in plain sight shows when something hits him
var _blink_wait := 0.0
var _glow: OmniLight3D
const NAMES := {"rookie": "ff6a54", "adventurer": "ff8a24", "veteran": "c890ff", "top": "ffe256"}   # how good he is: red, orange, violet, and gold for the best
var _name: Label3D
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
	_stays = d.get("stays", 999.0)
	doll = Beast.new() if d.has("beast") else Figure.new() if d.has("figure") else Doll.new()
	add_child(doll)
	doll.build(d.merged(lv))
	doll.scale = Vector3.ONE * lv.size
	for i in 2:
		var b := Shapes.part({"shape": "box", "size": [_bar_width(), 0.07, 0.02], "at": [0, d.height * lv.size + 0.55 - i * 0.1, 0], "color": ["b02020", "4878a8"][i], "glow": 0.5})
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.rotation.y = Shapes.yaw   # square to the camera
		b.visible = not d.has("king")   # his hangs across the screen
		add_child(b)
		_bars.append(b)

	if not d.has("king"):   # his hangs across the screen
		var heard: bool = d.has("epic") or called != ""   # somebody one has heard of
		_name = Label3D.new()
		_name.text = title
		_name.font_size = 44 if heard else 30
		_name.pixel_size = 0.0055
		_name.outline_size = 14 if heard else 11
		_name.modulate = Color(NAMES.top if heard else NAMES.get(lv.get("rank", "rookie"), NAMES.rookie))
		_name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_name.no_depth_test = true
		_name.position.y = d.height * lv.size + (0.85 if heard else 0.78)
		_name.set_meta("low", _name.position.y)
		add_child(_name)
	if d.has("resist") and not d.has("king"):   # what he is made of, and what hurts that most
		_badge.position.y = d.height * lv.size + 0.52
		add_child(_badge)
		var worst := ""
		for k: String in d.resist:
			if float(d.resist[k]) > float(d.resist.get(worst, 1.0)):
				worst = k
		var best := ""
		for k: String in d.resist:
			if k != "plain" and float(d.resist[k]) < float(d.resist.get(best, 1.0)):
				best = k
		for it: Array in [["shield", -0.5, 0.3], [best, -0.5, 0.17], [worst, 0.48, 0.24]]:   # on the shield: what hardly gets through
			if it[0] == "":
				continue
			var s := Sprite3D.new()
			s.texture = load("res://textures/damage/%s.png" % it[0])
			s.pixel_size = float(it[2]) / s.texture.get_width()
			s.position = Vector3(it[1], 0, 0.02)
			s.no_depth_test = true
			s.render_priority = 2 if it[0] == best else 1
			s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED if it[0] == best else SpriteBase3D.ALPHA_CUT_DISCARD   # drawn later: on top of the shield
			_badge.add_child(s)
	if d.has("epic"):
		_glow = OmniLight3D.new()
		_glow.position = Vector3(0, d.height * 0.75, 0.5)
		_glow.light_color = Color(d.epic.light)
		_glow.light_energy = d.epic.bright
		_glow.omni_range = 4.0
		add_child(_glow)
		if d.epic.has("at_once"):
			_call_wait = 0.4
		_show_or_hide()
	if d.has("king"):   # the Nearly Solvent: he pays two men and a mirror for this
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
	if data.has("hunts"):
		_roam()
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
	var soup: bool = data.has("hungry") and rooms.has("kitchen")
	if not rooms.is_empty() and (soup or randf() < curious):
		var id: String = "kitchen" if soup else rooms.keys().pick_random()
		var at: Vector3 = rooms[id]
		var best := 0   # on the way, where it is nearest
		for k in _stops.size() + 1:
			if k < _stops.size() and _stops[k][0].distance_to(at) < (_stops[best][0].distance_to(at) if best < _stops.size() else INF):
				best = k
		_stops.insert(mini(best + 1, _stops.size()), [at, id])
	_onward()

## Beasts do not care for the hoard: they look for a goblin, and wander until they find one.
func _roam() -> void:
	var base: PackedVector3Array = house.path(house.at(house.door_cell), house.loot_at) if house.routes.size() < 2 or randf() < 0.3 else house.routes[randi_range(1, house.routes.size() - 1)]
	go(base[randi_range(mini(4, base.size() - 1), base.size() - 1)])

func _hunt(delta: float) -> void:
	_stays -= delta
	_look -= delta
	if _stays <= 0.0 and state == "in":
		state = "out"
		go(house.at(house.door_cell))
	elif state == "in" and _look <= 0.0 and nilbog and nilbog.seen() and position.distance_to(nilbog.position) < 8.0:
		_look = 0.4
		var c := house.cell(nilbog.position)
		if house.grid.is_in_boundsv(c) and not house.grid.is_point_solid(c):
			go(nilbog.position)

var _look := 0.0

func _onward() -> void:
	if data.has("hunts"):
		_roam()
		return
	go(house.loot_at if _stops.is_empty() else _stops[0][0])

## In plain sight, and nobody sees her.
func unseen() -> bool:
	return data.get("epic", {}).has("unseen") and is_up() and _seen_for <= 0.0

func _show_or_hide() -> void:
	if not data.get("epic", {}).has("unseen"):
		return
	var on := not unseen()
	doll.visible = on
	_badge.visible = on and is_up()
	_name.visible = on and is_up()
	_glow.visible = on
	for b in _bars:
		b.visible = on and is_up()

## Over the trap, and a few steps further along his way. False: he did it a moment ago, or there is nowhere to go.
func blink(every: float, far: int) -> bool:
	if _blink_wait > 0.0 or _stun > 0.0 or _way.is_empty():
		return false
	_blink_wait = every
	var i := mini(_step, _way.size() - 1)
	for n in far:
		i = mini(i + 1, _way.size() - 1)
	position = _way[i]
	_step = i
	return true

func go(to: Vector3) -> void:
	_way = house.path_round(position, to, wary)
	_step = mini(1, _way.size() - 1)

## There is a trap ahead. Now and then he sees it and steps round it, if there is room. He thinks about each only once.
func beware(c: Vector2i, keen: float) -> void:
	if wary.has(c):
		return
	wary[c] = false
	if randf() >= keen or _way.is_empty():
		return
	wary[c] = true
	var round_ := house.path_round(position, _way[-1], wary)
	if round_.is_empty() or Vector2i(house.cell(round_[mini(1, round_.size() - 1)])) == c or Array(round_).any(func(p: Vector3) -> bool: return house.cell(p) == c):
		wary[c] = false   # the hall is full of it: then through
		return
	_way = round_
	_step = mini(1, _way.size() - 1)
	dodged.emit()

## The next square on his way, and the one after.
func ahead() -> Array:
	var out := []
	for i in 2:
		if _step + i >= 0 and _step + i < _way.size():
			out.append(house.cell(_way[_step + i]))
	return out

## Head over heels past one trap. Once.
func tumble() -> bool:
	if _tumbled or _stun > 0.0 or _way.is_empty() or not data.get("epic", {}).has("rolls"):
		return false
	_tumbled = true
	tumbling = 0.55
	doll.tumble(tumbling)
	return true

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
	_slow_left = seconds * (0.6 if data.has("sturdy") else 1.0) * float(data.get("plods", 1.0))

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
	if _aim > 0.0:
		if data.has("king"):
			return   # he finishes what he began
		_break()
	_stun = maxf(_stun, seconds * (0.5 if data.has("sturdy") else 1.0))

## Knocked back along the way he came, over whatever lies there.
func shove(by: float) -> void:
	if not is_up() or _way.is_empty():
		return
	by *= (0.4 if data.has("sturdy") else 1.0) * float(data.get("heavy", 1.0))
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

## Something turns his stomach: it takes his nerve and nothing else.
func sicken(n: float) -> void:
	if is_up():
		morale -= n
		if morale <= 0.0:
			hurt(0.0, 0.01)

## Burning or poisoned: so much health a second.
func ail(rate: float, seconds: float, kind := "poison") -> void:
	var was: Array = ails.get(kind, [0.0, 0.0, 0.0, by])
	ails[kind] = [maxf(rate, was[0]), maxf(seconds, was[1]), was[2], by if rate >= was[0] else was[3]]

var _full_of := {}          # kind of damage -> [when last, how often]
var _soft := 0.0            # acid: for so long everything hurts more
var _softer := 0.0
var _frozen := 0.0
var _block: MeshInstance3D

## Every hit of the same kind soon after the last makes it likelier that it gets the better of him.
func fills(kind: String, d: Dictionary, t: Dictionary) -> bool:
	if not d.has("first") or soak(kind) < 0.1 or data.has("king") and kind in ["ice", "blunt", "evil"]:
		return false
	var was: Array = _full_of.get(kind, [-99.0, 0])
	var n: int = was[1] + 1 if _clock - was[0] < float(t.build_seconds) else 1
	_full_of[kind] = [_clock, n]
	if randf() >= (float(d.first) + float(d.more) * (n - 1)) * soak(kind) * (0.5 if data.has("king") or data.has("epic") else 1.0):
		return false
	_full_of.erase(kind)
	return true

func soften(seconds: float, by_: float) -> void:
	_soft = seconds
	_softer = by_

func frozen() -> bool:
	return _frozen > 0.0

## Solid: he neither walks nor hits. Strong ones thaw sooner.
func freeze(seconds: float) -> void:
	stun(seconds)
	_frozen = _stun
	if _block == null:
		_block = MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.75, float(data.height) + 0.25, 0.7)
		_block.mesh = b
		_block.material_override = _ice()
		_block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_block.position.y = b.size.y * 0.5
		_block.rotation.y = randf() * 0.6
		add_child(_block)
	_block.show()

static func _ice() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.55, 0.85, 1.0, 0.42)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.08
	m.metallic_specular = 0.9
	m.emission_enabled = true
	m.emission = Color("3080c0")
	m.emission_energy_multiplier = 0.35
	m.rim_enabled = true
	m.rim = 0.8
	return m

func _thaw(delta: float) -> void:
	_soft -= delta
	if _frozen > 0.0:
		_frozen -= delta
		if _frozen <= 0.0 or not is_up():
			_frozen = 0.0
			_block.hide()

func _suffer(delta: float) -> void:
	for kind: String in ails.keys():
		var a: Array = ails[kind]
		var n: float = a[0] * minf(delta, a[1]) * soak(kind)
		a[1] -= delta
		a[2] += n
		note(a[3], clampf(n, 0.0, maxf(0.0, health)) / health_full, 0, int(health > 0.0 and health <= n))
		health -= n
		if kind == "fire" and data.has("beard"):    # it is in his beard!
			morale -= n * float(data.beard)
		by = a[3]
		last = kind
		if a[2] >= 4.0 or a[1] <= 0.0:
			ached.emit(a[2], kind, soak(kind))
			a[2] = 0.0
		if a[1] <= 0.0:
			ails.erase(kind)
	if health <= 0.0 or morale <= 0.0 and not data.has("king"):
		hurt(0.0, 0.0)

## How much of a kind of damage gets through to him: 1 is all of it, 0 nothing, 2 twice.
func soak(kind: String) -> float:
	return float(data.get("resist", {}).get(kind, 1.0)) * (1.0 + _softer if _soft > 0.0 else 1.0)

## Runs back the way he came for a while.
func scare(seconds: float) -> void:
	if state == "in" and not data.has("king"):
		if _aim > 0.0:
			_break()
		_fear = seconds * (0.6 if data.has("sturdy") else 1.0)
		_snoop = 0.0
		snooping = ""
		_aim = -1.0
		go(house.at(house.door_cell))

# --- blows: every kind of hero has his own sequence, in data/attacks.json ---

signal swiped(hit: bool)
static var plays: Dictionary = {}
var helpers: Array = []     # minions and cousins: shared with the game
var _foe: Node3D
var _blow: Array = []       # the one going on: [move, lands, rest, strength, reach]
var _turn := 0              # where he is in his sequence

func _pace() -> float:
	return pow(level.power, 0.25)   # practice makes quick

func _moves() -> Array:
	if plays.is_empty():
		plays = JSON.parse_string(FileAccess.get_file_as_string("res://data/attacks.json")).heroes
	return plays[data.get("beast", data.get("figure", "fighter"))]

func _begin(foe: Node3D) -> void:
	var play := _moves()
	_blow = play[_turn % play.size()]
	_turn += 1
	_foe = foe
	_aim = float(_blow[1]) / _pace()
	doll.attack(_blow[0], _aim, _aim + minf(0.4, float(_blow[2]) / _pace()))

func _break() -> void:
	_aim = -1.0
	_hit_wait = maxf(_hit_wait, 0.4)
	_turn = 0
	doll.drop()

## Drawing back he still turns after the other one; once the blow is on its way he does not.
func _press(delta: float) -> void:
	if not is_instance_valid(_foe):
		_aim = -1.0
		return
	_aim -= delta
	var way := _foe.position - position
	way.y = 0.0
	if _aim > float(_blow[1]) / _pace() * 0.35:
		_face(way, delta * 1.4)
	elif not data.has("cast") and way.length() > 0.75:   # a step into it
		var next := position + doll.basis.z.normalized() * Vector3(1, 0, 1) * 1.6 * delta
		if house.tile(house.cell(next)) == ".":
			position = next
	if _aim > 0.0:
		return
	_hit_wait = float(_blow[2]) / _pace()
	if data.has("cast"):
		cast.emit(self)
		return
	var hit: bool = way.length() < float(_blow[4]) and (way.length() < 0.4 or doll.basis.z.normalized().dot(way.normalized()) > 0.45)
	if _foe is Nilbog:
		hit = hit and _foe.seen()
		if hit:
			hit_nilbog.emit(float(data.hit) * float(_blow[3]) * sqrt(level.power))
	elif hit:
		_foe.hurt(float(data.hit) * float(_blow[3]) * 0.5)
	swiped.emit(hit)

func _helper_near() -> Node3D:
	for n: Variant in helpers:
		if is_instance_valid(n) and n.up() and n.position.distance_to(position) < 1.15:
			return n
	return null

## Knocked out of what he was doing.
func flinch(seconds: float) -> void:
	if _aim > 0.0 and seconds < 0.3 and (seconds <= 0.1 or _aim < float(_blow[1]) / _pace() * 0.55):
		doll.hold(0.05)   # a tap does not stop a blow that is on its way; a heavy one does
		return
	stun(seconds)
	doll.hold(0.07)

## For the balance report (tools/balance.py): who has done how much harm, in heroes. One whole bar emptied is 1.
static var ledger := {}     # who -> [harm, times, heroes finished]
static var by := ""         # who is at it at this moment

static func note(who: String, harm: float, times := 1, done := 0) -> void:
	var was: Array = ledger.get_or_add(who, [0.0, 0, 0])
	was[0] += harm
	was[1] += times
	was[2] += done

func hurt(damage: float, nerve: float, deadly := false, kind := "plain") -> void:
	if not is_up():
		return
	var much := soak(kind)
	if damage > 0.0:
		last = kind
	damage *= much
	nerve *= much if data.has("beast") or much < 1.0 else 1.0
	if damage + nerve >= 1.0 or much < 0.1:
		ached.emit(damage + nerve, kind, much)
	note(by, clampf(damage, 0.0, maxf(0.0, health)) / health_full + (0.0 if data.has("king") else clampf(nerve, 0.0, maxf(0.0, morale)) / morale_full), 1, int(health <= damage or morale <= nerve and not data.has("king")))
	if data.get("epic", {}).has("unseen"):
		var hidden := unseen()
		_seen_for = float(data.epic.unseen)
		if hidden:
			_show_or_hide()
			shown.emit()
	health -= damage
	if data.has("king"):
		health -= nerve * 0.5
	else:
		morale -= nerve
	doll.scale = Vector3.ONE * level.size * (1.2 if data.has("king") and not data.has("figure") else 1.04)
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
		_badge.hide()
		if _name:
			_name.hide()
		for b in _bars:
			b.hide()
		if _bag:
			_bag.queue_free()
			_bag = null
		slain = deadly and health <= 0.0 and not data.has("king") or data.has("boneless")
		if slain:
			_fall()
		else:
			go(house.at(house.door_cell))
		beaten.emit(self)

## Gold! Over there! Everything else can wait.
func fool(t: Trap, seconds: float) -> void:
	trick = t
	_trick_seconds = seconds
	_snoop = 0.0
	snooping = ""
	_stops.push_front([t.position, "@trick"])
	go(t.position)

## It is paint. Now he wants to hurt it.
func smash(t: Trap, blows: int) -> void:
	breaking = t
	_blows = blows
	_next_blow = 0.5

func _batter(delta: float) -> void:
	if not is_instance_valid(breaking) or breaking.state != "set" or _fear > 0.0 or _blows < 1:
		breaking = null
		_onward()
		return
	doll.moving = false
	_face(breaking.position - position, delta)
	_next_blow -= delta
	if _next_blow <= 0.0:
		_next_blow = 0.9
		_blows -= 1
		var play := _moves()
		doll.attack(play[_blows % play.size()][0], 0.15, 0.5)
		battered.emit(self, breaking)

func _fall() -> void:
	set_physics_process(false)
	doll.die()
	var t := create_tween()
	bury = t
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
	_badge.show()
	if _name:
		_name.show()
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
	bruised -= delta
	_blink_wait -= delta
	pushed -= delta
	tumbling -= delta
	if _seen_for > 0.0:
		_seen_for -= delta
		if _seen_for <= 0.0:
			_show_or_hide()
	_show_bars()
	_thaw(delta)
	if not ails.is_empty() and is_up():
		_suffer(delta)
	if data.has("calls") and is_up():
		_call_wait -= delta
		if _call_wait <= 0.0 and _stun <= 0.0 and _aim <= 0.0:
			_call_wait = float(data.calls.every)
			called.emit(self)
	if data.has("hunts") and is_up() and _fear <= 0.0:
		_hunt(delta)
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
	var speed: float = data.speed * level.get("quick", 1.0)
	if not is_up():
		speed = maxf(speed, 1.6) * 2.4
	else:
		if is_slow():
			speed *= _slow
		if henrietta:
			speed *= 0.6
		if data.has("rushes") and state == "in" and position.distance_to(house.loot_at) < float(data.rushes):
			speed *= 1.5      # he can smell it
		_burst -= delta
		if _burst < 0.0:
			speed *= data.burst
			if _burst < -data.burst_seconds:
				_burst = data.burst_every
		if _fear > 0.0:
			speed *= 1.8
		elif tumbling > 0.0:
			speed = maxf(speed, 1.6) * 2.6
		elif _aim > 0.0:
			doll.moving = false
			_press(delta)
			return
		if nilbog and nilbog.seen() and _fear <= 0.0 and tumbling <= 0.0:
			var away := position.distance_to(nilbog.position)
			if data.has("cast") and away < data.reach and _cast_wait <= 0.0 and house.sees(position, nilbog.position):
				_cast_wait = data.cast
				_begin(nilbog)
				return
			if data.has("melee") and away < 1.15 and not henrietta:
				doll.moving = false
				_face(nilbog.position - position, delta)
				if _hit_wait <= 0.0:   # you can see it coming: step away or hit him first
					_begin(nilbog)
				return
		if data.has("melee") and _hit_wait <= 0.0 and _fear <= 0.0 and not henrietta and tumbling <= 0.0:
			var other := _helper_near()   # he does not stop for those for long
			if other:
				_begin(other)
				return
	if breaking != null and is_up():
		_batter(delta)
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
	if position.distance_to(goal) < (0.45 if pushed > 0.0 else 0.01):
		_step += 1
		if _step >= _way.size():
			_step = _way.size() - 1
			if _fear > 0.0:
				return   # at the door, until he dares again
			if state == "in" and not _stops.is_empty():
				var stop: Array = _stops.pop_front()
				if stop[1] != "":
					snooping = stop[1]
					_snoop = _trick_seconds if stop[1] == "@trick" else look_for
				else:
					_onward()
			elif data.has("hunts") and state == "in":
				_roam()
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
	_badge.rotation.y = Shapes.yaw
	for b in _bars:
		b.rotation.y = Shapes.yaw
	_bars[0].scale.x = maxf(0.01, _bar_width() * health / health_full)
	_bars[1].scale.x = maxf(0.01, _bar_width() * morale / morale_full)

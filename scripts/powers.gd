class_name Powers
extends Node
## Experience, the three paths, and what their powers do. The numbers are in paths.json and tuning.json.

var game: Node
var cloud_wait := 0.0
var _stare_wait := 0.0
var _told_off := false     # she has said her piece tonight
var _throws := 0
var _boulder_wait := 0.0
var _clouds: Array = []    # {node, left, rate, size, linger, spell}
var _light: OmniLight3D      # on Henrietta, and gone with the house she sat in

# --- experience ---

## What the next point costs when there are so many already.
static func need(points: int) -> int:
	return 40 + 66 * (points + 1)

func earned() -> int:
	var left := float(game.run.xp)
	var n := 0
	while left >= need(n):
		left -= need(n)
		n += 1
	return n

func part_way() -> float:
	var left := float(game.run.xp)
	var n := 0
	while left >= need(n):
		left -= need(n)
		n += 1
	return left / need(n)

func points(path: String) -> int:
	return int(game.run.paths.get(path, 0))

func spent() -> int:
	return points("pan") + points("rock") + points("hex")

func open() -> int:
	return earned() - spent()

## A power needs its rank, and the stat that belongs to its path. The first one of each is free.
func has(path: String, at: int) -> bool:
	return points(path) >= at and lacks(path, at) <= 0

## 1, 3, 5 and 7 for the second to the fifth.
func needs(at: int) -> int:
	return maxi(0, at - 2) * int(game.tuning.power_stat)

const STAT := {"pan": "beef", "rock": "nimble", "hex": "nasty"}

## How many points of that stat are still missing for the power at this rank.
func lacks(path: String, at: int) -> int:
	return needs(at) - int(game.run.stats.get(STAT[path], 0))

func gain(xp: float) -> void:
	var before := earned()
	game.run.xp = float(game.run.xp) + xp * (float(game.tuning.room_xp) if game.room else 1.0)
	if earned() > before:
		var me: Nilbog = game.nilbog
		me.health = me.full
		game.levelled()
		game.sound.play("good", 1.2)
		game.pop("LEVEL %d" % (earned() + 1), me.position + Vector3.UP * 0.6, "ffd060")
		game.spray(me.position + Vector3.UP, Vector3.UP, Color("ffd060"), 30, true)

func text(path: String) -> String:
	var d: Dictionary = game.paths[path]
	var n := points(path)
	var out := "%s %d\n%s" % [d.name, n, d.text]
	for at in d.powers:
		if int(at) > n:
			return out + "\nAt %s: %s,\n%s" % [at, d.powers[at][0], d.powers[at][1]]
	return out

# --- pan ---

var _on := false            # a blow that has gone on already does not go on again

func after_blow(h: Hero, heavy: bool) -> void:
	if has("pan", 1) and not _on:
		var away: Vector3 = (h.position - game.nilbog.position).slide(Vector3.UP).normalized()
		for other: Hero in game.heroes.duplicate():
			var to: Vector3 = (other.position - h.position).slide(Vector3.UP)
			if other != h and other.is_up() and to.length() < float(game.tuning.seconds_reach) and (to.length() < 0.2 or to.normalized().dot(away) > 0.4):
				_on = true
				Hero.by = "pan"
				other.flinch(0.16)
				game.bleed(other.position, away, 0.6)
				other.hurt(float(game.tuning.pan_damage) * 0.5 * (1.0 + game.more("pan_damage")), float(game.tuning.pan_morale) * 0.5, false, "blunt")
				_on = false
				break
	if has("pan", 5) and h.is_up():
		Hero.by = "pan"
		h.ail(float(game.tuning.burn), 3.0, "fire")
		game.spray(h.position + Vector3.UP, Vector3.UP, Color("ff7020"), 10, true)
	if heavy and h.slain and has("pan", 7):
		game.nilbog.rage = 5.0

# --- rock ---

func throw_rock(from: Vector3, way: Vector3) -> void:
	_throws += 1
	if has("rock", 7) and _boulder_wait <= 0.0:
		_boulder_wait = game.tuning.boulder_every
		var b := Boulder.new()
		b.position = from
		b.way = game.house.path(from, game.house.at(game.house.door_cell))
		b.heroes = game.heroes
		b.hit.connect(func(h: Hero) -> void:
			game.sound.play("slam")
			game.bleed(h.position, Vector3.UP, 1.8)
			h.flinch(0.5)
			Hero.by = "boulder"
			h.hurt(float(game.tuning.boulder_damage) * (1.0 + game.more("rock_damage")), 6.0, true, "blunt"))
		game.things.add_child(b)
		return
	var bombs := int(game.more("bombs"))
	if bombs > 0 and _throws % maxi(3, 9 - bombs) == 0:
		_rock(from + way * 0.3, way, null, false, true)
		return
	_rock(from + way * 0.3, way, null, has("rock", 5) and _throws % 4 == 0)
	if has("rock", 9) and _throws % 3 == 0:   # the other one goes a little aside
		_rock(from + way * 0.3, way.rotated(Vector3.UP, 0.12), null)

func _rock(from: Vector3, way: Vector3, not_him: Hero, pot := false, bomb := false) -> void:
	var t: Dictionary = game.tuning
	var r := Rock.new()
	r.position = from
	r.way = way
	r.speed = t.rock_speed
	r.left = t.rock_reach if not_him == null else 5.0
	r.heroes = game.heroes
	r.house = game.house
	r.not_him = not_him
	r.pot = pot
	r.looks = game.rocks[game.rock_rank()].duplicate()
	if bomb:
		r.looks = {"shape": "bomb", "size": 1.5, "shine": "ffb040"}
	elif game.element() != "" and not pot:   # magic in his hands goes into what he throws
		r.looks.color = Color(r.looks.color).lerp(Color(game.damage[game.element()].color), 0.55).to_html(false)
		r.looks.glow = float(r.looks.get("glow", 0.0)) + 0.7
		r.looks.shine = game.damage[game.element()].color
	r.through = int(game.rank_gives("rocks", "through")) if not_him == null and not bomb else 0
	r.broke.connect(func(at: Vector3) -> void:
		if bomb:
			for i in 8:      # out of the wall it has just hit
				if game.house.sees(at, at + Vector3(0.01, 0, 0)):
					break
				at -= way * 0.1
			_bang(at)
		elif pot:
			_burst(at)
		else:
			game.spray(at + Vector3.UP * 0.3, -way, Color("6a5c4c"), 5))
	r.hit.connect(func(h: Hero, to: Vector3) -> void:
		if pot or bomb:
			if bomb:
				_bang(h.position)
			else:
				_burst(h.position)
			return
		var at := h.position
		game.sound.play("hit", 1.25)
		game.bleed(at, to, 0.6)
		h.flinch(0.14)
		Hero.by = "rock"
		var harm: float = float(t.rock_damage) * (1.0 + game.more("rock_damage") + float(game.rocks[game.rock_rank()].damage))
		if has("rock", 1) and h.health >= h.health_full - 0.01:
			harm *= 1.5
		var push: float = game.rank_gives("rocks", "push")
		var daze: float = game.rank_gives("rocks", "stun")
		var burst: float = game.rank_gives("rocks", "burst")
		if push > 0.0:
			h.shove(push)
		if daze > 0.0:
			h.stun(daze)
		if game.rank_gives("rocks", "burn") > 0.0:
			h.ail(float(t.burn), 2.0, "fire")
		if burst > 0.0:
			game.spray(at + Vector3.UP * 0.6, Vector3.UP, Color("b890ff"), 18, true)
			for other: Hero in game.heroes.duplicate():
				if other != h and other.is_up() and other.position.distance_to(at) < burst:
					other.hurt(harm * 0.6, t.rock_morale, false, "evil")
		h.hurt(harm, t.rock_morale, false, "blunt")
		game.imbue(h, harm, "rocks")
		game.use_weapon("rocks", 1)
		if has("rock", 3) and not_him == null:
			for other: Hero in game.heroes:
				if other != h and other.is_up() and other.position.distance_to(at) < 4.0 and game.house.sees(at, other.position):
					_rock(at, (other.position - at).normalized(), h)
					return)
	game.things.add_child.call_deferred(r)

## One of his own bombs. He is used to it.
func _bang(at: Vector3) -> void:
	var wide := float(game.tuning.bomb_reach)
	game.sound.play("slam", 1.1)
	game.call("_blast", at, wide)
	for h: Hero in game.heroes.duplicate():
		if h.is_up() and h.position.distance_to(at) < wide and game.house.sees(at, h.position):
			h.flinch(0.4)
			h.shove(1.2)
			Hero.by = "bomb"
			h.hurt(float(game.tuning.rock_damage) * float(game.tuning.bomb_harm) * (1.0 + game.more("rock_damage") + game.more("bomb_harm")), 6.0, false, "fire")

func _burst(at: Vector3) -> void:
	game.sound.play("splosh")
	game.spray(at + Vector3.UP * 0.5, Vector3.UP, Color("d8c890"), 24)
	for h: Hero in game.heroes.duplicate():
		if h.is_up() and h.position.distance_to(at) < 1.8:
			h.slow(0.5, 2.5)
			h.flinch(0.3)
			Hero.by = "porridge pot"
			h.hurt(float(game.tuning.rock_damage) * 2.2 * (1.0 + game.more("rock_damage")), 4.0, false, "blunt")

# --- hex ---

## It bursts out of him, all round, and a black skull of smoke goes through it for every point he has in magic.
func cloud() -> bool:
	if game.phase != "raid" or not has("hex", 1) or cloud_wait > 0.0 or not game.nilbog.up():
		return false
	var at: Vector3 = game.nilbog.position.slide(Vector3.UP)
	cloud_wait = float(game.tuning.cloud_every) * (1.0 - minf(0.7, game.more("cloud_rest")))
	var wide: float = float(game.tuning.cloud_size) * (1.0 + game.more("cloud") + float(game.tuning.cloud_each) * (points("hex") - 1))
	game.sound.play("splosh", 0.6)
	game.sound.play("slam", 1.3)
	game._shake = maxf(game._shake, 0.3)
	_gas(at, {"left": float(game.tuning.cloud_seconds), "size": wide, "linger": 1.5, "spell": true, "fire": false}, Color(0.2, 0.34, 0.07, 0.86))
	var gas: Node3D = _clouds[-1].node
	gas.scale = Vector3.ONE * 0.2
	gas.create_tween().tween_property(gas, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var skulls := Skulls.new()
	skulls.many = points("hex")
	skulls.wide = wide
	gas.add_child(skulls)
	for i in 20:   # a ring that runs out along the floor
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * i / 20.0)
		game.spray(at + way * 0.4 + Vector3.UP * 0.15, way, Color("8ac030"), 3, true)
	for h: Hero in game.heroes:
		if h.is_up() and h.position.distance_to(at) < wide:
			h.flinch(0.25)
			h.shove(0.5)
	if has("hex", 7):
		for h: Hero in game.heroes:
			if h.position.distance_to(at) < wide:
				h.scare(2.5)
	return true

## What bad mushrooms breathe out: poison for everybody who walks through, and nothing more.
func fumes(at: Vector3, seconds: float, rate: float, size: float, linger: float, fire := false, kind := "poison") -> void:
	_gas(at, {"left": seconds, "rate": rate, "size": size, "linger": linger, "spell": false, "fire": fire, "kind": "fire" if fire else kind}, Color(0.75, 0.24, 0.04, 0.5) if fire else Color(0.5, 0.62, 0.04, 0.5) if kind == "acid" else Color(0.3, 0.12, 0.34, 0.5))

func _gas(at: Vector3, cloud_is: Dictionary, color: Color) -> void:
	var p := CPUParticles3D.new()
	p.amount = 44
	p.lifetime = 1.6
	p.preprocess = 0.5
	p.mesh = QuadMesh.new()
	p.mesh.size = Vector2.ONE * float(cloud_is.size) * 0.7
	p.material_override = Cave.glow()
	p.color = color
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = float(cloud_is.size) * 0.85
	p.gravity = Vector3(0, 0.3, 0)
	p.position = at + Vector3.UP * 0.4
	if cloud_is.fire:
		p.lifetime = 0.7
		p.gravity = Vector3(0, 2.6, 0)
		p.mesh.size *= 0.55
		p.position.y = 0.15
		p.scale_amount_min = 0.4
		var l := OmniLight3D.new()
		l.light_color = Color("ff8030")
		l.omni_range = 4.0
		l.light_energy = 1.6
		l.position.y = 0.8
		p.add_child(l)
	if cloud_is.spell:   # heavy fog: thick, low, slow, and only where he could walk to: never through a wall
		var spots := PackedVector3Array()
		for i in 260:
			var to := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * sqrt(randf()) * float(cloud_is.size)
			if game.house.sees(at, at + to * 1.12):
				spots.append(to + Vector3.UP * randf_range(-0.25, 0.75))
		if spots.is_empty():
			spots.append(Vector3.ZERO)
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
		p.emission_points = spots
		p.material_override = Cave.fog()
		p.amount = 170
		p.lifetime = 3.0
		p.preprocess = 2.0
		p.mesh.size = Vector2.ONE * 1.35
		p.gravity = Vector3(0, 0.03, 0)
		p.angle_max = 360.0
		p.scale_amount_min = 0.7
		p.scale_amount_max = 1.3
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 0))
		fade.set_color(1, Color(1, 1, 1, 0))
		fade.add_point(0.25, Color.WHITE)
		fade.add_point(0.7, Color.WHITE)
		p.color_ramp = fade
	game.things.add_child(p)
	cloud_is.node = p
	cloud_is.by = "stink cloud" if cloud_is.spell else Hero.by
	_clouds.append(cloud_is)

func _out(c: Dictionary) -> void:
	_clouds.erase(c)
	c.node.emitting = false
	for l in c.node.get_children():
		l.queue_free()
	c.node.create_tween().tween_callback(c.node.queue_free).set_delay(1.6)

## What stinks, burns. Every cloud that a fire touches goes up at once, his own stink cloud too.
func _burn() -> void:
	for fire: Dictionary in _clouds.filter(func(c: Dictionary) -> bool: return c.fire):
		for c: Dictionary in _clouds.filter(func(g: Dictionary) -> bool: return not g.fire and g.get("kind", "") != "acid"):
			var apart: Vector3 = fire.node.position - c.node.position
			if Vector2(apart.x, apart.z).length() < (fire.size + c.size) * 0.85:
				_out(c)
				_boom(c.node.position)

func _boom(at: Vector3) -> void:
	var t: Dictionary = game.tuning
	game.sound.play("slam", 0.6)
	game._shake = 0.45
	game.pop("BOOM!", at + Vector3.UP * 0.6, "ff8030")
	for i in 3:
		game.spray(at + Vector3.UP * (0.3 + 0.4 * i), Vector3.UP, Color(1.0, 0.45 + 0.15 * i, 0.15), 26, true)
	var flash := OmniLight3D.new()
	flash.position = at + Vector3.UP * 1.2
	flash.light_color = Color("ffa050")
	flash.omni_range = 7.0
	flash.light_energy = 7.0
	game.things.add_child(flash)
	var fade := flash.create_tween()
	fade.tween_property(flash, "light_energy", 0.0, 0.45)
	fade.tween_callback(flash.queue_free)
	for h: Hero in game.heroes.duplicate():
		if h.is_up() and Vector2(h.position.x - at.x, h.position.z - at.z).length() < t.boom_size:
			var many: float = float(game.tuning.trap_harm) * (1.0 + game.more("trap_damage"))
			Hero.by = "boom"
			h.hurt(t.boom_damage * many, t.boom_morale * many, false, "fire")
			h.shove(1.0)

## Magic 9: she sits on her nest and looks. Whoever comes near wishes he had not. Nobody has to press anything.
func _stare(delta: float) -> void:
	var on: bool = has("hex", 9) and game.at_home()
	if on and (not is_instance_valid(_light) or _light.is_queued_for_deletion() or not game.house.henrietta.is_ancestor_of(_light)):
		_halo()
	if is_instance_valid(_light):
		_light.visible = on
	_stare_wait -= delta
	if not on or _stare_wait > 0.0:
		return
	_stare_wait = 0.8
	var at: Vector3 = game.house.nest().slide(Vector3.UP)
	for h: Hero in game.heroes.duplicate():
		if h.is_up() and h.position.distance_to(at) < float(game.tuning.stare_reach) and game.house.sees(at, h.position):
			if not _told_off:
				_told_off = true
				game.say("henrietta", game.words.possessed.pick_random())
			game.spray(h.position + Vector3.UP, Vector3.UP, Color("b050ff"), 8, true)
			h.slow(0.6, 1.0)
			var harm: float = float(game.tuning.stare_damage) * (1.0 + game.more("hex"))
			Hero.by = "henrietta"
			h.hurt(harm, 2.0, true, "evil")
			game._fill(h, "evil", harm)

## Violet light, and wisps that go slowly round her as far as it reaches.
func _halo() -> void:
	_light = OmniLight3D.new()
	_light.light_color = Color("b050ff")
	_light.omni_range = float(game.tuning.stare_reach) + 0.6
	_light.light_energy = 1.8
	game.house.henrietta.add_child(_light)
	var p := CPUParticles3D.new()
	p.amount = 60
	p.lifetime = 2.4
	p.preprocess = 2.0
	p.mesh = QuadMesh.new()
	p.mesh.size = Vector2.ONE * 0.34
	p.material_override = Cave.glow()
	p.color = Color(0.5, 0.18, 0.8, 0.7)
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_axis = Vector3.UP
	p.emission_ring_height = 0.2
	p.emission_ring_radius = float(game.tuning.stare_reach)
	p.emission_ring_inner_radius = float(game.tuning.stare_reach) * 0.55
	p.gravity = Vector3(0, 0.25, 0)
	p.orbit_velocity_min = 0.0
	p.tangential_accel_min = 0.5
	p.tangential_accel_max = 0.9
	p.scale_amount_min = 0.4
	_light.add_child(p)
	p.global_position = game.house.nest().slide(Vector3.UP) + Vector3.UP * 0.2

func clear() -> void:
	_clouds.clear()
	cloud_wait = 0.0
	_told_off = false
	_boulder_wait = 0.0

func _physics_process(delta: float) -> void:
	if game.phase != "raid":
		return
	cloud_wait -= delta
	_boulder_wait -= delta
	_burn()
	for c: Dictionary in _clouds.duplicate():
		c.left -= delta
		if c.left <= 0.0:
			_clouds.erase(c)
			_out(c)
			continue
		for h: Hero in game.heroes:
			if not h.is_up() or Vector2(h.position.x - c.node.position.x, h.position.z - c.node.position.z).length() >= c.size or c.spell and not game.house.sees(c.node.position.slide(Vector3.UP), h.position):
				continue
			Hero.by = c.by
			h.ail(float(game.tuning.poison) * (1.0 + game.more("hex")) if c.spell else c.rate, c.linger, c.get("kind", "poison"))
			if c.spell:
				h.slow(0.55, 0.3)
				h.sicken(float(h.data.get("nose", 0.0)) * delta)
				if has("hex", 3):
					h.cursed = 6.0
	_stare(delta)

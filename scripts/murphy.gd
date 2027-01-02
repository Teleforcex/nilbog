class_name Murphy
extends Node
## Murphy, a bot made for playtesting this game. She plays through the same doors a person does: place, improve, swing, dash, taunt, choose.
## Start her with  -- --watch  or, in a browser,  ?watch

const PATTERN := ["glue", "shrooms", "feathers", "floor", "spikes", "chest", "marbles", "chili", "glue", "cauldron", "boot", "goose", "log", "spikes", "bonespikes"]

var game: Node
var story: Array = []      # one line for each night she played: [night, won, seconds, hoard, beaten, chain]
var finished := 0          # whole games
var _plan: Array = []      # [kind, square], in the order she wants them
var _wait := 0.0
var _seen := ""
var _seconds := 0.0
var _think := 0
var path: String = ["pan", "rock", "hex"].pick_random()   # what she puts her levels in
var _second: String = ["pan", "rock", "hex"].filter(func(p: String) -> bool: return p != path).pick_random()
var _way: PackedVector3Array
var _sick := false

## Three players. think: looks around every so many steps; flees: goes to heal below this; plan: lays traps where they belong, or anywhere;
## improve: uses the trap menu; shop: how often she minds the shops; tricks: sack, cloud and minions; thieves: knows who matters.
const SKILLS := {
	"good": {"think": 6, "flees": 0.4, "plan": 1.0, "improve": true, "shop": 1.0, "tricks": 1.0, "thieves": true},
	"average": {"think": 14, "flees": 0.25, "plan": 0.65, "improve": true, "shop": 0.6, "tricks": 0.4, "thieves": true},
	"clumsy": {"think": 26, "flees": 0.12, "plan": 0.2, "improve": false, "shop": 0.3, "tricks": 0.1, "thieves": false}}
var skill: Dictionary = SKILLS.good
var _minds := true          # the shops, this evening

static func wanted() -> bool:
	if OS.has_feature("web"):
		return "watch" in str(JavaScriptBridge.eval("location.search"))
	return "--watch" in OS.get_cmdline_user_args()

func _new_plan() -> void:
	_plan.clear()
	_way = game.house.path(game.house.at(game.house.door_cell), game.house.loot_at)
	var kinds: Array = PATTERN.filter(func(k: String) -> bool: return k in game.unlocked())
	for id: String in game.house.looks_at:   # somebody always goes and has a look
		var gate := Vector2i(int(game.house.plots[id][2]), int(game.house.plots[id][1]))
		_plan.append(["glue", gate, Vector2i.ZERO])
		_plan.append(["spikes", gate + Vector2i.UP, Vector2i.ZERO])
	var far: Array = game.unlocked().filter(func(k: String) -> bool: return game.traps_data[k].has("range"))
	for start in [8, 20, 31]:
		for i in kinds.size():
			if start + i < _way.size() - 3:
				_plan.append([kinds[i], game.house.cell(_way[start + i]), Vector2i.ZERO])
			if i % 2 and not far.is_empty() and start + i < _way.size() - 3:
				var k: String = far[(i / 2 + start) % far.size()]
				var hook: Array = [Vector2i.ZERO, Vector2i.ZERO] if not game.on_wall(k) else game.house.wall_near(_way[start + i], 2.4)
				if k == "spoon":
					hook = [game.house.cell(_way[start + i]) + Vector2i(1, 0), Vector2i.ZERO]
				if hook:
					_plan.append([k, hook[0], hook[1]])
	if skill.plan < 1.0:   # the rest goes wherever there is room
		var floor_: Array = []
		for x in range(1, game.house.area.size.x):
			for z in range(game.house.area.position.y, game.house.area.end.y):
				if game.house.can_place(Vector2i(x, z)):
					floor_.append(Vector2i(x, z))
		for p: Array in _plan:
			if randf() > skill.plan and not game.on_wall(p[0]):
				p[1] = floor_.pick_random()
		_plan.shuffle()

func _physics_process(delta: float) -> void:
	_wait -= delta
	if game.phase in ["prep", "raid"]:
		_seconds += delta
	if game.phase != _seen:
		_seen = game.phase
		_wait = {"title": 3.0, "card": 8.0, "prep": 1.0, "won": 9.0, "lost": 7.0, "dig": 3.0, "skill": 3.0, "end": 20.0}.get(_seen, 0.4)
		if _seen == "skill":
			_minds = randf() < skill.shop
		if _seen == "card":
			_new_plan()
			_seconds = 0.0
		elif _seen in ["won", "lost", "end"]:
			story.append([int(game.run.night) + 1, _seen != "lost", int(_seconds), game.loot, game.beaten_count, game.best_chain])
	_think += 1
	if game.phase in ["prep", "raid"] and _think % int(skill.think) == 0:   # ten times a second is quick enough
		_walk()
	if _wait > 0.0:
		return
	match game.phase:
		"title":
			game._draw_map()
		"map":   # a ready-made house or one by chance, and she looks at it first
			if game.mapper.trouble() != "":
				if randf() < 0.5:
					game.mapper.use(Plan.from_map(game.maps.pick_random()))
				else:
					game.mapper.by_chance()
				_wait = 3.0
			else:
				game.mapper.accept()
		"card":
			game.start_prep()
		"prep":
			_wait = 0.9
			if not _build() and not _improve():
				game.start_raid()
		"raid":
			_wait = 0.5
			if randf() > skill.tricks:
				_build()
				return
			if game.can_raise() and game.nearest(6.0):
				game.raise_bones()
			if _bag_it():
				game.hide_him()
			var foe: Hero = game.nearest(game.tuning.cloud_reach)
			if foe:
				game.powers.cloud(foe.position)
				game.powers.possess()
			_build()
		"won" when game.room:
			game.level_up(game._room_again)
		"won":
			game._dig()
		"lost":
			# Once more; then on, poorer.
			if game.powers.open() > 0:
				game.level_up(game.start_night)
			elif story.size() > 1 and story[-2][0] == story[-1][0] and int(game.run.night) < game.nights.size() - 1:
				game._poorer()
			else:
				game.start_night()
		"dig":
			var open: Array = game.rooms.keys().filter(func(id: String) -> bool: return not game.run.rooms.has(id))
			game.dig("farm" if "farm" in open else "workshop" if "workshop" in open else (open if not open.is_empty() else game.rooms.keys()).pick_random())
		"skill":
			_wait = 1.0
			if game.powers.open() > 0:
				game.grow(path if game.powers.points(path) < 8 else _second)
			elif _minds and _shop():
				_wait = 0.3
			else:
				game._after.call()
		"end":
			finished += 1
			game.run = game.new_run()
			game.title()

func _build() -> bool:
	if "spores" in game.offers() and game.can_pay("spores") and game.patches.size() < 2:
		var c: Vector2i = game.house.cell(_way[_way.size() - 6 - 9 * game.patches.size()]) + Vector2i(1, 0)
		if game.is_free(c):
			return game.place("spores", c)
	if "sprout" in game.offers() and game.can_pay("sprout"):
		for i in [6, 12, 17, 24]:
			var c: Vector2i = game.house.cell(_way[mini(i, _way.size() - 4)])
			if game.is_free(c):
				return game.place("sprout", c)
	while not _plan.is_empty() and not game.fits(_plan[0][0], _plan[0][1], _plan[0][2]):
		_plan.pop_front()
	while not _plan.is_empty() and _plan[0][0] != "sprout" and int(game.traps_data[_plan[0][0]].get("bones", 0)) > 0 and game.bones < int(game.traps_data[_plan[0][0]].get("bones", 0)):
		_plan.pop_front()   # no bones yet: on with something else
	if _plan.is_empty() or not game.can_pay(_plan[0][0]):
		return false
	var next: Array = _plan.pop_front()
	return game.place(next[0], next[1], next[2])

## Somebody is on his way, but not here yet.
func _bag_it() -> bool:
	var near := 99.0
	for h: Hero in game.heroes:
		if h.is_up() and not h.carrying():
			near = minf(near, h.position.distance_to(game.nilbog.position))
	return near > 2.2 and near < 6.0 and game._ambush_wait <= 0.0 and not game.nilbog.lurking

func _shop() -> bool:
	if not game.spare().is_empty():
		game.wear_best()
		for r in Items.ranks.size() - 1:
			if game.forge.three(r).size() >= 3 and not game.forge.blend(r).is_empty():
				return true
		for it: Dictionary in game.spare():   # what is left over goes in the pot
			if not Items.melts_for(it).is_empty():
				game.melt(it)
	if game.stat_left() > 0:
		game.share_stats()
		return true
	for id in ["mender", "cousin", "kobold", "grub", "smith", "cook", "ant", "breakfast", "grease"]:
		if game.hire(id):
			return true
	if game.kobolds() > 0 and game.run.trip.is_empty():
		game.send("mine" if int(game.run.night) < 4 else "camp")
		return true
	for what in ["pan", "rocks"]:
		if game.forge.beat(what):
			return true
	for m in ["moonsilver", "steel"]:
		if game.forge.smelt(m):
			return true
	if game._purse() > 220 and game.forge.smelt("iron"):
		return true
	return int(game.run.scrap) > 320 and game.swap_scrap()

func _improve() -> bool:
	if not skill.improve:
		return false
	for t: Trap in game.traps.values():
		if t.state != "set":
			return game.mend(t)
	if not _plan.is_empty():
		return false
	for t: Trap in game.traps.values():
		for id in (["quick", "chaining"] if t.kind in ["glue", "marbles"] else ["brutal", "quick"]):
			if game.improve(t, id):
				return true
	for t: Trap in game.traps.values():   # then she cooks: known pairs only
		if t.twin == null and game.scrap > 90:
			for id: String in game.recipes:
				var two := id.split("+")
				if t.kind in two and game.combine(t, two[1] if t.kind == two[0] else two[0]):
					return true
	return false

func _walk() -> void:
	var me: Nilbog = game.nilbog
	me.steer = Vector2.ZERO
	if me.lurking:
		return
	var goal: Vector3 = game.house.standing(game.house.loot_at + Vector3(-1, 0, -3))
	var foe: Hero = null
	for h: Hero in game.heroes:
		if h.is_up() and (foe == null or _worry(h) > _worry(foe)):
			foe = h
	_sick = me.health < me.full * (0.85 if _sick else skill.flees)   # once she goes to the spores, she stays a while
	if _sick and not game.house.spores.is_empty() and not (foe and foe.carrying()):
		goal = game.house.spores[0]
	elif foe and (me.health > me.full * 0.3 or foe.henrietta):
		goal = foe.position
		var far := me.position.distance_to(goal)
		if far < 1.35:
			return
		if far > 3.0 and not foe.carrying():   # let them come over the traps
			goal = _way[mini(18, _way.size() - 1)]
	elif not foe:
		for t: Trap in game.traps.values():
			if t.state == "disarmed":
				goal = t.position
	if me.position.distance_to(goal) < 0.3:
		return
	var way: PackedVector3Array = game.house.path(me.position, goal)
	var to: Vector3 = (way[1] if way.size() > 1 else goal) - me.position
	me.steer = Vector2(to.x, to.z).normalized()
	if foe and foe.carrying() and me.position.distance_to(goal) > 4.0:
		me.dash()

## Who matters most: whoever has Henrietta, then thieves, then clerics, then the nearest.
func _worry(h: Hero) -> float:
	if not skill.thieves:
		return -h.position.distance_to(game.nilbog.position)
	return 100.0 * float(h.henrietta) + 50.0 * float(h.loot > 0) + 5.0 * float(h.data.has("revive")) - h.position.distance_to(game.nilbog.position)

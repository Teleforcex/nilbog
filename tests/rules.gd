extends SceneTree
## The rules one by one. godot --headless --path . --fixed-fps 60 -s tests/rules.gd   Exit 0 = passed.
## In five parts that can run side by side: -s tests/rules.gd -- 2

var failed := 0
var checked := 0
var main: Node

func check(ok: bool, what: String) -> void:
	checked += 1
	if not ok:
		failed += 1
		printerr("FAIL: " + what)

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func _initialize() -> void:
	_run()

## Empty hall, raid on, nobody due for a while, Nilbog out of the way.
## With `luck` off no kind of damage gets the better of anybody: numbers stay the same from run to run.
func quiet(night: int, luck := false) -> void:
	for k: String in main.damage:
		if main.damage[k].has("first"):
			main.damage[k].first = KINDS[k].first if luck else 0.0
			main.damage[k].more = KINDS[k].more if luck else 0.0
	main.tuning.power_stat = 0         # paths alone, as most of these tests were written
	main.tuning.races_often = 0.0      # who comes must not be a matter of luck
	main.run = main.new_run()
	main.run.night = night
	main.run.scrap = 1000
	main.run.mushrooms = 9
	main.start_night()
	main.start_prep()
	main.start_raid()
	main._parties = [[["fighter", "rookie"]]]
	main._party_wait = 9999.0
	main._file.clear()
	main.nilbog.position = Vector3(19, 0, 1)

var KINDS: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/damage.json"))

func bad_data(nights: Array) -> Array:
	var bad := []
	for n in nights:
		if not main.gear.has(n.gear):
			bad.append(n.title + " gear")
		for p in n.parties + [[[n.featured.class, n.featured.level]]]:
			for h in p:
				if not main.heroes_data.has(h[0]) or not main.levels.has(h[1]):
					bad.append("%s %s" % [n.title, h])
	return bad

func _run() -> void:
	seed(11)
	main = load("res://main.tscn").instantiate()
	main.level_stops = false
	main.save_path = "user://test-rules-%d.json" % OS.get_process_id()   # two runs may not share one
	root.add_child(main)
	await process_frame
	main.tuning.wary = 0.0   # nobody looks where he walks, but where that is the question
	main.auto = false   # he hits back only where that is the question
	var only := OS.get_cmdline_user_args()
	for part: Callable in [_one, _two, _three, _four, _five, _six, _seven, _eight]:
		if only.is_empty() or part == [_one, _two, _three, _four, _five, _six, _seven, _eight][int(only[0]) - 1]:
			await part.call()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.save_path))
	print("rules: %d checks, %d failed" % [checked, failed])
	quit(1 if failed or checked < 15 else 0)

func _one() -> void:
	check(main.nights.size() == 9 and main.paths.size() == 3 and main.traps_data.size() == 17, "nine nights, three paths, seventeen traps")
	check(bad_data(main.nights).is_empty(), str(bad_data(main.nights)))
	var broken: Array = main.nights.duplicate(true)
	broken[2].parties[0][0][0] = "plumber"
	check(bad_data(broken).size() == 1, "a planted wrong hero is found")
	for s in main.paths.values() + main.gear.values() + main.rooms.values():
		for k in s.gives:
			check(k in ["health", "mend", "walk", "dash", "prep", "reset", "pan_push", "pan_damage", "pan_morale", "trap_damage", "bruise", "hex", "rock_damage", "rock_haste", "thorns", "bombs", "slow_seconds", "hero_scrap", "chain", "mushrooms", "workshop", "night_scrap", "ants", "ant_speed", "ambush", "minion_power", "slip"], "%s does something: %s" % [s.name, k])
	var way: PackedVector3Array = main.house.path(main.house.at(main.house.door_cell), main.house.loot_at)
	check(way.size() > 25, "the hall is long")

	# Traps
	quiet(8)
	var spot: Vector2i = main.house.cell(way[6])
	check(not main.place("spikes", Vector2i(5, 1)) and not main.place("spikes", main.house.loot_cells[0]), "no trap in a wall or on the hoard")
	check(main.place("glue", spot) and not main.place("spikes", spot), "one trap to a square")
	check(main.scrap == 985, "it costs")
	var h: Hero = main.enter("fighter", "rookie")
	while not h.is_slow() and main.heroes.size() > 0:
		await physics_frame
	check(h.is_slow() and h.chain("x", 1, main.tuning, 9.0) > 1.0, "porridge slows, a second trap chains")
	var was: Vector3 = h.position
	h.shove(2.0)
	await ticks(20)
	check(h.position.distance_to(was) > 1.0, "a shove moves him back")
	var t: Trap = main.traps[spot]
	t.spoil("broken")
	check(not t.ready_to_go() and main.mend(t) and t.ready_to_go(), "mended, it works again")
	# Picked up and moved: free, and it stays what it was
	var purse: int = main.scrap
	var to := spot + Vector2i(0, 1)
	while not main.is_free(to):
		to += Vector2i(1, 0)
	main.pick_up(t)
	check(not t.ready_to_go(), "a trap in hand catches nobody")
	main.choose("")
	check(main.traps.get(spot) == t and t.visible, "put back, it never left")
	main.pick_up(t)
	check(main.place(t.kind, to) and main.traps.get(to) == t and not main.traps.has(spot), "moved")
	check(main.scrap == purse and t.ready_to_go() and main.chosen == "", "for nothing")
	check(t.position.distance_to(main.house.at(to)) < 0.01, "and it stands there")
	var value: int = t.worth()
	main.sell(to)
	check(not main.traps.has(to) and main.scrap == purse + value, "taken away: every scrap comes back")
	quiet(0)
	check(not main.place("shrooms", spot), "no mushrooms on the first night")

	# Rogue disarms; Nilbog sets it again
	quiet(1)
	main.place("spikes", spot)
	t = main.traps[spot]
	main.heroes_data.rogue.disarm = 9.0
	h = main.enter("rogue", "rookie")
	while t.state == "set" and main.heroes.size() > 0:
		await physics_frame
	check(t.state == "disarmed" and h.health == h.health_full, "a rogue disarms and is not hurt")
	h.hurt(99999, 0)
	main.nilbog.position = t.position
	await ticks(60)
	check(t.state == "set", "Nilbog sets it again")
	main.nilbog.position = Vector3(19, 0, 1)
	await ticks(400)

	# Wizard
	quiet(2)
	main.place("spikes", main.house.cell(way[9]))
	h = main.enter("wizard", "adventurer")
	h.set_meta("zap", 0.0)
	main.nilbog.position = way[6]
	var full: float = main.nilbog.health
	for i in 600:
		await physics_frame
		if main.nilbog.health < full and main.traps.values()[0].state == "broken":
			break
	check(main.nilbog.health < full, "a wizard's bolt hits a goblin who stands still")
	check(main.traps.values()[0].state == "broken", "and he breaks a trap: %s" % [[main.traps.values()[0].state, h.position if is_instance_valid(h) else "gone", h.state if is_instance_valid(h) else "", way[9], way[6]]])

	# Cleric
	quiet(3)
	var c: Hero = main.enter("cleric", "rookie")
	h = main.enter("fighter", "rookie")
	h.hurt(99999, 0)
	check(h.is_up() and h.risen and main.beaten_count == 1, "a cleric puts him back on his feet")
	h.hurt(99999, 0)
	check(not h.is_up() and main.beaten_count == 1, "but only once, and his pants count once")
	c.hurt(0, 99999)
	check(not c.is_up(), "nerve breaks a hero too")

	# Loot and Henrietta
	quiet(5)
	h = main.enter("fighter", "rookie")
	main._on_loot(h)
	check(main.loot == 5 and h.loot == 1, "he takes some")
	h.hurt(99999, 0)
	check(main.loot == 6, "beaten, he drops it")
	h = main.enter("knight", "rookie")
	main._on_loot(h)
	check(h.henrietta and not main.at_home(), "a knight takes Henrietta")
	h.hurt(99999, 999)
	check(main.at_home(), "beaten, he lets her go")
	h = main.enter("knight", "rookie")
	main._on_loot(h)
	h.position = main.house.at(main.house.door_cell)
	h.go(main.house.at(main.house.door_cell))
	await ticks(10)
	check(main.phase == "lost" and main._taken, "carried out, the night is lost")
	check(is_instance_valid(main.house.henrietta) and not main.house.henrietta.is_queued_for_deletion(), "and she is still there for another try")
	main.start_night()
	await ticks(3)
	check(main.phase == "card" and main.at_home(), "trying again brings her home")

	# The king
	quiet(8)
	h = main.enter("king", "rookie")
	var lost := []
	h.undressed.connect(func(what: String, _line: String) -> void: lost.append(what))
	h.hurt(h.health_full * 0.34, 0)
	check(lost == ["crown"] and h.is_up(), "first the crown")
	h.hurt(h.health_full * 0.34, 0)
	h.hurt(h.health_full * 0.34, 0)
	check(lost == ["crown", "robe", "pants"] and not h.is_up(), "then the robe, then the pants")

	# Skills, rooms, clothes, saving
	quiet(4)
	check(not main.powers.cloud(), "no spells before they are learned")
	main.run.paths = {"pan": 4}
	main.run.rooms = {"kitchen": 2}
	main.own("helmet")
	check(main.nilbog.full == 40 + 4 * 4 + 30 + 5, "health adds up, %s" % main.nilbog.full)
	quiet(0)
	main.place("glue", spot)
	main._finish(true)
	check(main.phase == "won" and main.worn_in("head").get("id") == "helmet", "winning brings a helmet")
	main._dig()
	main.dig("farm")
	check(main.phase == "dig", "two rooms a night")
	main.dig("kitchen")
	check(main.phase == "skill", "then a level")
	main.next_night()
	check(main.run.night == 1 and main.traps.has(spot), "the trap is still there the next night")
	var before := JSON.stringify(main.run)
	main.run = main.new_run()
	main._load()
	check(JSON.parse_string(before) == JSON.parse_string(JSON.stringify(main.run)), "saving and loading keeps the game")
	main.start_night()
	check(main.traps.has(spot), "and the trap, from the file")
	FileAccess.open(main.save_path, FileAccess.WRITE).store_string("{ half a fi")
	main.run = main.new_run()
	main._load()
	check(main.run.night == 0, "a damaged file means a new game, not a crash")
	quiet(2)
	main._finish(false)
	var aching: float = main.hangover()
	main._poorer()
	check(aching > 0.0 and main.hangover() == aching, "whoever goes on poorer still meets sore heads: %.2f, then %.2f" % [aching, main.hangover()])
	check(main.phase == "skill" and main.run.poorer == 1 and main.run.rooms.is_empty(), "carrying on poorer: a level, no room")
	# From the code review
	main.run = main.new_run()
	main.start_night()
	main.start_prep()
	main.choose("glue")
	check(Engine.time_scale == 1.0, "no slow time in preparation")
	main.start_raid()
	check(Engine.time_scale == 1.0, "a trap in hand does not slow the raid")
	main._holding = true
	main._pace()
	check(Engine.time_scale < 1.0, "laying it does")
	main._holding = false
	main.choose("")
	main.nilbog.position = Vector3(4.2, 0, 3)
	h = main.enter("fighter", "rookie")
	h.position = Vector3(5.8, 0, 3)
	main._on_swung(main.nilbog.position, Vector3.RIGHT)
	check(h.health == h.health_full, "the pan does not reach through a wall")
	h.position = Vector3(3, 0, 3)
	main._on_swung(main.nilbog.position, Vector3.LEFT)
	check(h.health < h.health_full, "but it does without one")
	main.run.night = 3
	main.run.format = 0
	main._save()
	main.run = main.new_run()
	main._load()
	check(main.run.night == 0, "a save from an older format is not loaded")
	check(not FileAccess.file_exists(main.save_path + ".new"), "saving leaves no half file")
	var answered := [0]
	main.ui.card("x", "x", [["ok", func() -> void: answered[0] += 1]], true)
	main.ui._buttons.get_child(0).pressed.emit()
	check(answered[0] == 0, "a card does not take an answer at once")
	main.ui._open_at = 0
	main.ui._buttons.get_child(0).pressed.emit()
	check(answered[0] == 1, "a moment later it does")
	# From the second review
	quiet(8)
	h = main.enter("king", "rookie")
	main._on_loot(h)
	check(h.henrietta, "and then takes her")
	quiet(8)
	h = main.enter("king", "rookie")
	main._featured = true
	main._on_gone(h)
	check(main.phase == "lost", "a king who leaves unbeaten is no victory")
	quiet(0)
	h = main.enter("fighter", "rookie")
	check(h.chain("glue", 2, main.tuning, 9.0) == 1.0, "one chaining trap alone is no chain")
	check(h.chain("spikes", 1, main.tuning, 9.0) > 1.3, "with another it counts double")
	quiet(2)
	h = main.enter("wizard", "rookie")
	h.position = Vector3(4.2, 0, 3)
	main.nilbog.position = Vector3(6, 0, 3)
	main.nilbog.health = main.nilbog.full
	main._on_cast(h)
	h.position = Vector3(19, 0, 1)
	await ticks(60)
	check(main.nilbog.health == main.nilbog.full, "a bolt stops at a wall")
	quiet(0)
	var without: int = main._scrap_left()
	for a in main.things.get_children():
		if a is Ant:
			a._amount = 7
			break
	check(main._scrap_left() == without + 7, "what an ant carries is not lost")
	main._finish(true)
	main.run = main.new_run()
	main._load()
	check(main.run.step == "dig" and main.run.worn.has("head"), "a won night is saved at once")
	main.title()
	main.go_on()
	check(main.phase == "dig", "going on leads to the choice that was open")
	main.dig("farm")
	main.dig("farm")
	main.run = main.new_run()
	main._load()
	main.go_on()
	check(main.phase == "skill" and int(main.run.rooms.farm) == 2, "a dug room is not dug twice")
	main.next_night()
	check(main.run.step == "" and main.run.night == 1, "then the next night")
	# The fighting
	quiet(0)
	var blows := []
	main.nilbog.swung.connect(func(_f: Vector3, _w: Vector3, blow: int) -> void: blows.append(blow))
	for i in 120:
		main.nilbog.swing()
		await physics_frame
	check(blows.slice(0, 4) == [0, 1, 2, 0], "held down: two quick blows and a heavy one, over and over: %s" % [blows])
	await ticks(60)
	blows.clear()
	main.nilbog.swing()
	await ticks(3)
	main.nilbog.dash()
	await ticks(30)
	check(blows.is_empty(), "a dash breaks off a blow")
	h = main.enter("fighter", "rookie")
	h.position = main.nilbog.position + Vector3(-1, 0, 0)
	full = main.nilbog.health
	await ticks(12)
	check(h._aim > 0.0 and main.nilbog.health >= full, "a fighter's blow can be seen coming")
	h.flinch(0.45)
	check(h._aim < 0.0 and not h.doll.attacking(), "hit hard, he does not land it")
	for i in 240:
		await physics_frame
		if main.nilbog.health < full:
			break
	check(main.nilbog.health < full, "left alone, he does")
	c = main.enter("cleric", "rookie")
	c.position = h.position
	h.hurt(999, 0, true)
	check(h.slain and not h.is_up() and not h.risen, "struck down by the heavy blow, no cleric gets him up")
	await ticks(70)
	check(h not in main.heroes, "the dead don't hold up the night")
	quiet(0)
	main.nilbog.position = Vector3(3, 0, 4)
	await ticks(5)
	blows.clear()
	h = main.enter("fighter", "rookie")
	h.health = 500.0
	h.morale = 500.0
	h.health_full = 500.0
	main.auto = true
	h.position = Vector3(1.6, 0, 4)
	h.set_physics_process(false)
	await ticks(60)
	check(blows.size() >= 2 and h.health < h.health_full, "he swings by himself when somebody is close")
	main.auto = false
	await ticks(60)   # until the last knock is over
	for other in main.heroes.duplicate():   # the next party has come in
		if other != h:
			main.heroes.erase(other)
			other.queue_free()
	h.position = Vector3(3, 0, 1)
	main.auto = true
	await ticks(5)
	blows.clear()
	var hurt_before := h.health
	await ticks(50)
	check(blows.is_empty() and h.health < hurt_before, "a rock hits him from a distance")
	main._holding = false
	await ticks(60)   # no rock left in the air
	main.nilbog.position = Vector3(6, 0, 3)
	h.position = Vector3(3.4, 0, 3)
	hurt_before = h.health
	await ticks(3)
	main.powers.throw_rock(Vector3(6, 0, 3), Vector3.LEFT)
	await ticks(60)
	check(h.health == hurt_before, "a rock does not go through a wall")
	main._holding = false
	main.auto = false
	# Levels
	quiet(0)
	check(main.powers.earned() == 0, "level one")
	main.powers.gain(Powers.need(0) + Powers.need(1))
	check(main.powers.earned() == 2 and main.powers.open() == 2, "two levels, two points")
	main.level_up()
	main.grow("pan")
	main.grow("rock")
	main.grow("hex")
	check(main.powers.spent() == 2 and main.powers.points("hex") == 0, "no third point")
	var had: int = main._purse()
	main.reset("paths")
	main.reset("stats")
	check(main.powers.open() == 2 and main._purse() == had, "forgetting is free and gives the points back")
	# What the powers do, each with and without
	for with in [false, true]:
		quiet(0)
		main.run.paths = {"pan": 9, "rock": 9, "hex": 9} if with else {}
		var near: Hero = main.enter("fighter", "rookie")
		var behind: Hero = main.enter("fighter", "rookie")
		for q: Hero in [near, behind]:
			q.health = 400.0
			q.morale = 400.0
			q.set_physics_process(false)
		main.nilbog.position = Vector3(3, 0, 4)
		near.position = Vector3(2, 0, 4)
		behind.position = Vector3(4, 0, 4)
		main._on_swung(main.nilbog.position, Vector3.LEFT, 2)
		check((behind.health < 400.0) == with, "spinning slam %s" % with)
		check((near.ails.has("fire")) == with, "burning pan %s" % with)
		near.position = Vector3(9, 0, 4)
		near = main.enter("fighter", "rookie")   # the first one may still be seeing stars
		near.morale = 400.0
		near.set_physics_process(false)
		near.health = 1.0
		near.position = Vector3(2, 0, 4)
		main._on_swung(main.nilbog.position, Vector3.LEFT, 2)
		check(near.slain and (main.nilbog.rage > 0.0) == with, "rage %s: %s %.1f %s %.1f" % [with, near.slain, main.nilbog.rage, near.state, near.health])
		check(main.powers.cloud() == with, "stink cloud %s" % with)
		await ticks(5)
		check((behind.cursed > 0.0) == with and (behind._fear > 0.0) == with, "curse and dread %s" % with)
		var near_her: Hero = main.enter("fighter", "rookie")
		near_her.position = main.house.nest().slide(Vector3.UP) + Vector3(0.9, 0, 0)
		near_her.set_physics_process(false)
		near_her.morale = 400.0
		var well_: float = near_her.health
		for i_ in 12:
			main.powers._stare(0.3)
		check((near_her.health < well_) == with and main.at_home(), "Henrietta looks, and stays where she is %s" % with)
	# The list of keys says at which point of Magic a spell comes: it must be true
	var told_ := 0
	for block_: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://data/controls.json")):
		for line_: Array in block_.lines:
			if "(Magic " in line_[1]:
				told_ += 1
				check(("(%s)" % line_[0]) in str(main.paths.hex.powers.get(line_[1].get_slice("(Magic ", 1).left(1), "")), "%s comes when the key list says" % line_[0])
	check(told_ == 2, "two spells have a key")
	main.settings.frames = true
	main._apply_settings()
	await ticks(40)
	check(main.ui.frames.visible and "frames a second" in main.ui.frames.text, "the frame rate shows when asked for")
	main.settings.frames = false
	main._apply_settings()
	check(not main.ui.frames.visible, "and goes away again")
	# The reading goes on when the page is gone, unless he wants it otherwise
	var said_: Array = []
	for on_ in [true, false]:
		main.settings.read_on = on_
		main.phase = "card"
		main._tell("n1_card")
		await ticks(3)
		main.phase = "prep"
		await ticks(3)
		said_.append(main.sound.telling())
	check(said_ == [true, false], "read on, or stop with the page: %s" % [said_])
	main.settings.read_on = true
	main.sound.hush()
	# The music: one after another, the same again, or shuffled
	var s_: Sound = main.sound
	s_.choose("one", 2)
	s_._next_song()
	check(s_.at() == 2, "the same again")
	s_.song("home")
	s_.song("night")
	check(s_.at() == 2, "also when the raid begins")
	s_.choose("mix", 2)
	for i in 8:
		var last_ := s_.at()
		s_._next_song()
		check(s_.at() != last_, "shuffled: never the same twice")
	s_.choose("all", 0)
	s_.song("home")
	s_._next_song()
	check(s_.title() == "The hearth", "at home it is the hearth again")
	s_.skip()
	check(s_.at() == 1, "and the next one on request")
	s_.song("night")
	# A perk every two points, in every skill, and the ranks come with them
	for list_: Array in [main.pans, main.rocks]:
		for i in range(1, list_.size()):
			check((1.0 + list_[i].damage) / (1.0 + list_[i - 1].damage) >= 1.1, "%s: a better one is felt" % list_[i].name)
	for id_: String in main.paths:
		check(main.paths[id_].powers.keys() == ["1", "3", "5", "7", "9"], "%s: something new every two points" % id_)
	check([main.pans, main.rocks, main.spells].all(func(l_: Array) -> bool: return l_.map(func(p: Dictionary) -> int: return int(p.points)) == range(10)), "a better pan, rock and spell with every point")
	for with in [false, true]:
		quiet(0)
		main.run.paths = {"pan": 1, "rock": 1} if with else {}
		var front_: Hero = main.enter("fighter", "rookie")
		var back_: Hero = main.enter("fighter", "rookie")
		for q: Hero in [front_, back_]:
			q.health = 400.0
			q.set_physics_process(false)
		main.nilbog.position = Vector3(3, 0, 4)
		front_.position = Vector3(4, 0, 4)
		back_.position = Vector3(5.1, 0, 4)
		main._on_swung(main.nilbog.position, Vector3.RIGHT, 0)
		check(front_.health < 400.0 and (back_.health < 400.0) == with, "the blow goes on into the next one %s" % with)
	var falls_ := []
	for pan_ in [8, 9]:
		quiet(0)
		main.run.paths = {"pan": pan_}
		main._dress()
		main.nilbog.health = 5.0
		main.nilbog.hurt(500.0)
		await ticks(8)
		falls_.append(main.nilbog.up())
	main.nilbog.hurt(5000.0)
	await ticks(8)
	check(falls_ == [false, true] and not main.nilbog.up(), "at 9 he gets up again, once: %s" % [falls_])
	var hits_ := []
	for full_ in [true, false]:
		quiet(0)
		main.run.paths = {"rock": 1}
		var man_: Hero = main.enter("knight", "rookie")
		man_.set_physics_process(false)
		if not full_:
			man_.health -= 1.0
		man_.position = Vector3(4, 0, 4)
		var had_: float = man_.health
		main.powers.throw_rock(Vector3(2, 0, 4), Vector3.RIGHT)
		await ticks(40)
		hits_.append(had_ - man_.health)
	check(hits_[0] > hits_[1] * 1.3 and hits_[1] > 0.0, "the first rock at somebody unhurt hits harder: %s" % [hits_])
	# The stink cloud bursts out of him, bigger with every point, and a skull for each
	var wide_ := []
	for many_ in [1, 9]:
		quiet(0)
		main.run.paths = {"hex": many_}
		main.nilbog.position = Vector3(3, 0, 4)
		main.mouse = Vector2(5, 5)
		main.powers.cloud()
		var gas_: Dictionary = main.powers._clouds[-1]
		check(gas_.node.position.distance_to(Vector3(3, 0.4, 4)) < 0.2, "the cloud stands where he stands")
		check(gas_.node.find_children("*", "Skulls", false, false)[0].many == many_, "%d skulls" % many_)
		wide_.append(float(gas_.size))
		main.powers.clear()
	check(wide_[1] > wide_[0] * 1.3, "and it grows: %s" % [wide_])
	quiet(0)
	main.run.paths = {"rock": 3}
	h = main.enter("fighter", "rookie")
	var second: Hero = main.enter("fighter", "rookie")
	for q: Hero in [h, second]:
		q.set_physics_process(false)
	h.position = Vector3(3, 0, 4)
	second.position = Vector3(3, 0, 1.5)
	main.powers.throw_rock(Vector3(1, 0, 4), Vector3.RIGHT)
	await ticks(60)
	check(h.health < h.health_full and second.health < second.health_full, "a rock bounces on")
	main.run.paths = {"rock": 7}
	main.powers.throw_rock(main.house.loot_at, Vector3.LEFT)
	await ticks(400)
	check(h.health < h.health_full - 10.0 or not h.is_up(), "a boulder rolls down the whole hall")
	h = main.enter("fighter", "rookie")
	h.position = way[12]
	h.scare(1.0)
	var steps_before: int = main.house.path(h.position, main.house.loot_at).size()
	await ticks(50)
	check(main.house.path(h.position, main.house.loot_at).size() > steps_before, "dread sends him back")
	await ticks(150)
	check(h._fear <= 0.0 and h.state == "in" and main.house.path(h.position, main.house.loot_at).size() < 60 and h._way[-1].distance_to(main.house.at(main.house.door_cell)) > 1.5, "and then he dares again")
	# He wears his levels
	main.run.paths = {}
	check(main.outfit().is_empty(), "nothing but his boxers")
	for path in ["pan", "rock", "hex"]:
		main.run.paths = {"pan": 5, "rock": 5, "hex": 5}
		main.run.paths[path] = 8
		main._dress()
		var on: Array = main.nilbog.doll.worn()
		check(main.outfit().all(func(p: String) -> bool: return p in on) and "boxers" in on, "%s clothes are on, boxers too" % path)
		var hats := on.filter(func(p: String) -> bool: return p.get_slice("_", 1) in ["pot", "hood", "skull"])
		check(hats.size() == 1 and hats[0].begins_with(path), "one hat, for %s" % path)
		check(on.filter(func(p: String) -> bool: return p.ends_with("_legs")) == [path + "8_legs"], "a whole suit at 8 points, for %s" % path)
	# The pan is long: it must never go through the floor
	quiet(0)
	var fig: Figure = main.nilbog.doll
	var lowest := 9.0
	for what in ["idle", "run", "right", "die"]:
		fig.moving = what == "run"
		if what not in ["idle", "run"]:
			fig.play(what, 1.5)
		for k in 50:
			await process_frame
			var b: Transform3D = fig._pan.global_transform
			for p in 16:   # the rim, the edge of the axe and the end of the pole
				var a := p * TAU / 16
				lowest = minf(lowest, (b * Vector3(cos(a) * fig._far, fig._pole + sin(a) * fig._far, 0)).y)
			lowest = minf(lowest, (b * Vector3.ZERO).y)
	fig.play("")
	fig.moving = false
	check(lowest > -0.01 and lowest < 0.6, "the pan stays above the floor, lowest %.2f" % lowest)
	# Bad mushrooms: a cloud that stays a few seconds, for everybody in it
	quiet(0)
	main.phase = "raid"
	main.nilbog.position = Vector3(19, 0, 1)
	var sick: Hero = main.enter("fighter", "rookie")
	var late: Hero = main.enter("fighter", "rookie")
	var well: Hero = main.enter("fighter", "rookie")
	for q: Array in [[sick, 3.0], [late, 9.0], [well, 9.0]]:
		q[0].position = Vector3(q[1], 0, 4)
		q[0].stun(60.0)
	var patch: Trap = main._add_trap("shrooms", Vector2i(3, 4))
	sick.health_full = 999.0   # he has to last
	sick.health = 999.0
	main._spring(patch, sick)
	check(not patch.ready_to_go() and main.powers._clouds.size() == 1, "the mushrooms breathe out")
	var felt: float = sick.health
	await ticks(120)
	check(sick.health < felt - 14.0 * main.tuning.trap_harm and sick.health > felt - 20.0 * main.tuning.trap_harm, "two seconds in the cloud hurt, %.1f" % (felt - sick.health))
	check(well.health == well.health_full, "not outside it")
	check(sick.cursed <= 0.0, "it is no spell")
	late.position = Vector3(3, 0, 4)
	await ticks(60)
	check(late.health < late.health_full - 3.0, "whoever comes later gets it too")
	await ticks(150)
	check(main.powers._clouds.is_empty(), "then the air clears")
	await ticks(100)
	felt = sick.health
	await ticks(60)
	check(sick.health == felt, "and it stops hurting")
	# The five that came after them
	var line := func(kind: String, cls := "fighter") -> Array:   # one on the trap, one close by, one far off
		quiet(0)
		main.nilbog.position = Vector3(19, 0, 1)
		var who := []
		for x in [3.0, 4.2, 9.0]:
			var one: Hero = main.enter(cls, "veteran")
			one.position = Vector3(x, 0, 4)
			one.stun(0.1)
			who.append(one)
		who.append(main._add_trap(kind, Vector2i(3, 4)))
		main._spring(who[3], who[0])
		return who
	var l: Array = line.call("floor")
	await ticks(60)
	check(l[0].doll.position.y < -0.5 and l[0].position.distance_to(Vector3(3, 0, 4)) < 0.1 and l[0].is_slow(), "down the hole, and stuck there")
	check(l[1].doll.position.y == 0.0 and l[1].position.distance_to(Vector3(4.2, 0, 4)) > 0.3, "the next one walks on")
	await ticks(170)
	check(l[0].doll.position.y > -0.01 and l[0].position.distance_to(Vector3(3, 0, 4)) > 0.2, "then he climbs out")
	l = line.call("chili")
	l[0].stun(9.0)
	felt = l[0].health
	await ticks(60)
	check(absf((felt - l[0].health) / l[0].soak("fire") - 15.0) < 3.0, "the fire burns, %.1f" % (felt - l[0].health))
	check(main.powers._clouds.size() == 1, "fire alone does not explode")
	felt = l[0].health
	main._spring(main._add_trap("shrooms", Vector2i(3, 2)), l[2])
	await ticks(2)
	check(main.powers._clouds.size() == 1 and main.powers._clouds[0].fire and l[0].health < felt - 20.0, "fire and poison: BOOM")
	check(main.unlocked().size() <= 12 and range(main.unlocked().size()).all(func(i: int) -> bool: return InputMap.has_action("trap%d" % (i + 1))), "a key for every trap")

func _two() -> void:
	var way: PackedVector3Array = main.house.path(main.house.at(main.house.door_cell), main.house.loot_at)
	var h: Hero
	var felt := 0.0
	main.new_game()
	# Closer and further away
	quiet(7)
	var turn_wheel := func(button: int) -> void:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = true
		main._unhandled_input(e)
	var in_hand: String = main.chosen
	turn_wheel.call(MOUSE_BUTTON_WHEEL_UP)
	check(main.settings.zoom < 1.0 and main.chosen == in_hand, "the wheel zooms in and leaves the trap in his hand alone")
	for i in 40:
		turn_wheel.call(MOUSE_BUTTON_WHEEL_UP)
	check(is_equal_approx(main.settings.zoom, main.NEAR), "not into his nose")
	for i in 40:
		turn_wheel.call(MOUSE_BUTTON_WHEEL_DOWN)
	check(is_equal_approx(main.settings.zoom, main.FAR), "nor off the hill")
	main._save()
	main.settings.zoom = 1.0
	main._load()
	check(is_equal_approx(main.settings.zoom, main.FAR), "zoom is remembered")
	main.settings.zoom = 1.0
	# Two traps on one square
	quiet(7)
	main.run.recipes = []
	main.nilbog.position = Vector3(19, 0, 1)
	main.scrap = 500
	var pit: Trap = main._add_trap("floor", Vector2i(3, 4))
	check(not main.combine(pit, "floor"), "not with itself")

	main.choose("")
	main.choose("spikes")
	main.trap_menu(pit)
	check(main.ui.menu_open() and "Combine with fork drawer" in main.ui._menu.get_child(0).get_child(1).text and "NEW" in main.ui._menu.get_child(0).get_child(1).text, "the menu offers it")
	main._close_menu()
	var gained: float = main.run.xp
	check(main.combine(pit, "spikes") and main.scrap == 480 and main.name_of(pit) == "Pit of forks", "a pit of forks")
	check(main.run.recipes == ["spikes+floor"] and main.run.xp > gained, "a recipe learned")
	check(pit.worth() == 45, "and nothing is lost")
	# and three
	var step_: Trap = main._add_trap("floor", Vector2i(2, 5))
	check(main.combine(step_, "marbles") and main.combine(step_, "spikes") and main.name_of(step_) == "Mind the step" and step_.boost > 2.0, "three in one: %s x%.1f" % [main.name_of(step_), step_.boost])
	check(step_.kinds().size() == 3 and step_.parts().size() == 3 and step_.worth() == 65 and main.why_not(step_, "glue").begins_with("Three"), "three is enough")
	check("spikes+marbles+floor" in main.run.recipes, "learned as well")
	main.run.recipes = ["spikes+floor"]
	h = main.enter("fighter", "veteran")
	h.position = Vector3(3, 0, 4)
	h.stun(0.1)
	main._spring(pit, h)
	check(h.health_full - h.health > 30.0 and h._stun > 2.0, "he falls in the forks, %.1f" % (h.health_full - h.health))
	check(pit.wait >= 8.0, "the slower one sets the pace")
	var stew: Trap = main._add_trap("chili", Vector2i(6, 3))
	main.combine(stew, "shrooms")
	h = main.enter("fighter", "veteran")
	h.position = Vector3(6, 0, 3)
	h.stun(9.0)
	main._spring(stew, h)
	felt = h.health
	await ticks(2)
	check(h.health < felt - 20.0, "the Forbidden Stew goes off by itself")
	var plain_two: Trap = main._add_trap("feathers", Vector2i(2, 3))
	check(main.combine(plain_two, "spikes") and main.name_of(plain_two) == "Pillow on a string and fork drawer" and plain_two.boost == 1.0, "any two go together")
	# moving one on top of another
	var one: Trap = main._add_trap("glue", Vector2i(4, 1))
	var other: Trap = main._add_trap("feathers", Vector2i(3, 1))
	var scrap_then: int = main.scrap
	main.pick_up(other)
	check(not main._put_down(Vector2i(4, 1)) and main.ui.menu_open() and one.twin == null, "a trap put on top of another asks first")
	check(main.merge(one) and main.name_of(one) == "Tar and feathers" and main.scrap == scrap_then and not main.traps.has(Vector2i(3, 1)), "and then they are one")
	main._close_menu()
	check(main.why_not(one, "glue") != "" and main.why_not(one, "saw") != "" and main.why_not(main.traps[Vector2i(3, 4)], "floor") != "", "it says why not")
	main._keep()
	main._save()
	main.run = main.new_run()
	main._load()
	main._clear()
	check(main.traps[Vector2i(4, 1)].twin != null and main.name_of(main.traps[Vector2i(4, 1)]) == "Tar and feathers" and main.run.recipes.size() == 3 and main.traps[Vector2i(2, 5)].kinds().size() == 3 and main.name_of(main.traps[Vector2i(2, 5)]) == "Mind the step", "saved together, threes too: %s" % [main.run.recipes])
	for id: String in main.recipes:
		var all_ := Array(id.split("+"))
		all_.reverse()
		var at_: Trap = main._add_trap(all_[0], Vector2i(0, 4) if main.on_wall(all_[0]) else Vector2i(8, 4))
		main.run.night = 8
		check(main.recipe_id(all_) == id and all_.slice(1).all(func(k: String) -> bool: return main.can_join(at_, k)), "recipe %s can be made" % id)
		main.traps.erase(at_.cell)
		at_.queue_free()
	# On the walls, and over them
	quiet(8)
	main.run.recipes = []
	main.nilbog.position = Vector3(19, 0, 1)
	main.scrap = 900
	var wall := Vector2i(5, 3)
	check(not main.place("saw", Vector2i(3, 3)), "a slingshot does not stand on the floor")
	check(not main.place("spikes", wall), "nor forks on a wall")
	check(not main.fits("saw", Vector2i(4, 0), Vector2i(0, 1)), "nothing hangs where a room's gate goes")
	check(not main.fits("saw", wall, Vector2i(0, 1)), "nor between two walls")
	check(main.place("saw", wall, Vector2i(1, 0)) and main.traps[wall].face == Vector2i(1, 0) and main.house.cell(main.traps[wall].position) == Vector2i(6, 3), "on the side he points at")
	var gun: Trap = main.traps[wall]
	h = main.enter("fighter", "veteran")
	h.position = Vector3(3, 0, 3)
	h.stun(60.0)
	await ticks(40)
	check(h.health == h.health_full and gun.wait <= 0.0, "it does not shoot through the wall")
	h.position = Vector3(8, 0, 3)
	await ticks(60)
	check(h.health < h.health_full and gun.wait > 0.0, "it shoots who it sees")
	felt = h.health
	h.position = Vector3(8, 0, 3)
	await ticks(320)
	check(h.health < felt, "again and again")
	main.sell(wall)
	main.place("saw", wall, Vector2i(1, 0))
	gun = main.traps[wall]
	main.bones = 20
	check(main.why_not(gun, "glue") != "" and not main.combine(gun, "glue"), "a wall trap does not go with porridge")
	check(main.combine(gun, "boneshooter") and main.name_of(gun) == "The hip replacement", "two on one hook")
	main.pick_up(gun)
	check(not main._put_down(Vector2i(3, 5)) and main._put_down(Vector2i(9, 5), Vector2i(-1, 0)) and main.traps.has(Vector2i(9, 5)) and not main.traps.has(wall), "moved to another wall")
	main._keep()
	main._save()
	main.run = main.new_run()
	main._load()
	main._clear()
	check(main.traps[Vector2i(9, 5)].face == Vector2i(-1, 0) and main.traps[Vector2i(9, 5)].twin != null, "and saved with its side")
	quiet(8)
	gun = main._add_trap("saw", wall, Vector2i(1, 0))
	var thief_: float = main.tuning.trap_thief
	main.tuning.trap_thief = 0.0   # now and then he takes it along: not this one
	h = main.enter("rogue", "veteran")
	h.position = gun.position
	h.stun(60.0)
	h.health = 9999.0
	h.health_full = 9999.0
	for i in 1200:
		h.health = 9999.0
		h.morale = 9999.0
		h.position = gun.position
		if gun.state == "disarmed":
			break
		await ticks(1)
	check(gun.state == "disarmed", "a rogue can unhook it")
	main.tuning.trap_thief = thief_
	var shown := []
	for g: Array in main.bar():
		shown += g[1]
	check(shown.size() == main.offers().size() and main.offers().all(func(k: String) -> bool: return k in shown), "the bar shows all there is, %d" % shown.size())
	main.choose("")
	main.pick_group(0)
	var first_one: String = main.chosen
	main.pick_group(0)
	check(first_one in main.bar()[0][1] and main.chosen in main.bar()[0][1] and main.chosen != first_one, "the same key again: the next of its kind")
	main.choose("")
	main.pick_group(0)
	check(main.chosen in main.bar()[0][1] and main.chosen != first_one, "and it remembers the last one")
	main.pick_group(2)
	check(main.chosen in main.bar()[2][1], "another key, another kind")
	main.choose("")
	main.choose("")
	# Bones, and a hoard that grows
	quiet(0)
	main.bones = 99
	check(not main.can_raise(), "no minion without magic")
	main.run.paths = {"hex": 5}
	check(main.can_raise(), "magic 5 wakes the dead")
	main.bones = 0
	check(not main.can_raise(), "no minion without bones")
	for i in 3:
		h = main.enter("fighter", "rookie")
		h.slain = true
		main._on_beaten(h)
		main.heroes.erase(h)   # or the minion goes for him
		h.queue_free()
	check(main.bones == 9, "three bones of everyone struck down, %d" % main.bones)
	main.nilbog.position = Vector3(3, 0, 4)
	main.nilbog.facing = Vector3.RIGHT
	check(main.raise_bones() and main.bones == 4 and main.minions == 1 and not main.can_raise(), "five for a minion")
	main.nilbog.position = Vector3(19, 0, 1)
	h = main.enter("fighter", "rookie")
	h.position = Vector3(2, 0, 6)
	plant(h)
	h.morale = 9999.0
	await ticks(240)
	check(h.health < h.health_full, "it walks over and hits him: %s" % [main.things.get_children().filter(func(m: Node) -> bool: return m is Minion).map(func(m: Minion) -> Array: return [m.position, m.up(), h.position, h.state])])
	h.health = 9999.0
	await ticks(1500)
	check(main.minions == 0, "and falls apart in the end")
	main.heroes.erase(h)
	h.queue_free()
	main.nilbog.health = main.nilbog.full
	await ticks(300)   # should he have had to lie down
	main.bones = 99
	main.nilbog.position = Vector3(3, 0, 3)
	for i in 6:
		main.raise_bones()
	check(main.minions == int(main.tuning.minions_most), "four at most")
	var thin_: float = main._stronger(main.undead.fighter).health
	var had_: Dictionary = main.run.paths
	main.run.paths = {"hex": 9}
	check(main._stronger(main.undead.fighter).health > thin_ * 1.7 and main.minions_most() == int(main.tuning.minions_most) + 2, "more magic: stronger bones, and two more of them")
	main.run.paths = had_
	main._finish(true)
	check(int(main.run.bones) == main.bones, "bones are kept")
	quiet(0)
	check(main.minions == 0 and main.house.hoard_size == 0, "minions are gone by morning; a small hoard")
	main.eggs = 14
	main.house.show_eggs(14)
	check(main.house._eggs.get_child_count() == 14, "every egg lies in the pile")
	main.run.night = 8
	main._show_riches()
	check(main.house.hoard_size == 3 and main.house._cave.dug.has(Vector2i(23, 6)), "a big hoard digs deeper, %d" % main.riches())
	check(not main.house.can_hang(Vector2i(21, 7), Vector2i(-1, 0)), "nothing hangs where it grows")
	var gone_far: Trap = main._add_trap("spikes", Vector2i(3, 3))
	main.scrap = 60
	check(gone_far.worth() == 20, "worth what it cost")
	# Nobody walks the same way twice, and the rooms are open
	quiet(8)
	main.nilbog.position = Vector3(19, 0, 1)
	var hall: House = main.house
	var ways := {}
	for i in 12:
		h = main.enter("fighter", "rookie")
		ways[str(h._stops)] = true
		main.heroes.erase(h)
		h.queue_free()
	check(ways.size() >= 10, "twelve heroes, %d different ways" % ways.size())
	quiet(8)
	hall.show_rooms({"kitchen": 1, "nursery": 1, "farm": 1, "workshop": 1}, main.rooms)
	main.nilbog.position = Vector3(19, 0, 1)
	check(hall._rooms.get_children().any(func(n: Node) -> bool: return n is Label3D and n.text == "Kitchen lvl 1"), "a room says what it is, and its level")
	check(hall.looks_at.size() == 4 and hall.tile(Vector2i(2, -1)) == "." and hall.tile(Vector2i(2, -3)) == "F", "four rooms with floor and furniture")
	check(hall.path(hall.at(hall.door_cell), hall.looks_at.nursery).size() > 10, "one can walk in")
	main.scrap = 200
	check(main.place("spikes", Vector2i(2, -2)) and not main.place("spikes", Vector2i(2, -3)), "traps go on the floor of a room, not in the furniture")
	check(main.place("saw", Vector2i(5, -1), Vector2i(-1, 0)), "and on its walls")
	main._clear()
	hall.show_rooms({"kitchen": 1, "nursery": 1, "farm": 1, "workshop": 1}, main.rooms)
	main.eggs = 3
	for id: String in ["nursery", "kitchen"]:
		h = main.enter("fighter", "rookie")
		h._stops = [[hall.looks_at[id], id]]
		h.position = hall.looks_at[id] + Vector3(1, 0, 0)
		h.health = h.health_full * 0.5
		h._onward()
		await ticks(90)
		check(h.snooping == id, "he has a look around the %s" % id)
		await ticks(200)
		if id == "nursery":
			check(main.eggs == 2 and h.pocket.many == 1, "an egg goes into his pocket")
			h.hurt(99999, 99999)
			check(main.eggs == 3 and h.pocket.is_empty(), "and out again: %d %s %s %s %s" % [main.eggs, h.pocket, h.state, main.phase, paused])
		else:
			check(h.health > h.health_full * 0.7, "soup does him good")
			check(h._stops.is_empty() and h.state == "in", "then on to the hoard")
	h.queue_free()
	main.heroes.erase(h)
	h = main.enter("fighter", "rookie")
	h._stops = [[hall.looks_at.kitchen, "kitchen"]]
	h.position = hall.looks_at.kitchen
	h._onward()
	await ticks(10)
	h.scare(1.0)
	await ticks(5)
	check(h.snooping == "" and h.pocket.is_empty(), "frightened out of it")
	main.nilbog.position = Vector3(4, 0, 1)
	main.nilbog.active = true
	main.nilbog.steer = Vector2.UP if main.nilbog.turn == 0.0 else Vector2(0, -1)
	await ticks(90)
	check(main.nilbog.position.z < -0.5, "Nilbog can go in as well, %s" % main.nilbog.position)
	main.nilbog.steer = null
	main.run.rooms = {}
	quiet(8)
	check(hall.looks_at.is_empty() and hall.tile(Vector2i(4, 0)) == "#" and hall.grid.is_point_solid(Vector2i(4, 0)), "no room, no way in")

func _three() -> void:
	var way: PackedVector3Array = main.house.path(main.house.at(main.house.door_cell), main.house.loot_at)
	var spot: Vector2i = main.house.cell(main.house.path(main.house.at(main.house.door_cell), main.house.loot_at)[6])
	var h: Hero
	var second: Hero
	main.new_game()
	# What he is made of
	quiet(0)
	check(main.stat_left() == 0 and not main.raise_stat("beef"), "no points at level 1")
	for i in 20:
		main.run.xp += Powers.need(i)
	check(main.stat_left() == 40, "two points with every level")
	var plain: float = main.nilbog.full
	var steps := []
	for i in 30:
		var full_was: float = main.nilbog.full
		main.raise_stat("hide")
		steps.append(main.nilbog.full - full_was)
	check(steps[0] > 3.0 and steps[29] > 0.0 and steps[29] < steps[0] / 3.0, "every point of hide helps, a little less each time")
	check(main.nilbog.full > plain + 45.0, "and it is a lot together, %d to %d" % [plain, main.nilbog.full])
	main.share_stats()
	check(main.stat_left() == 0 and main.more("pan_damage") > 0.2, "the rest is shared out")
	check(not main.raise_stat("luck") and not main.raise_stat("beef"), "no more than there are")
	var kept: Dictionary = main.run.stats.duplicate()
	main._save()
	main.run = main.new_run()
	main._load()
	check(main.run.stats.keys().all(func(k: String) -> bool: return int(main.run.stats[k]) == int(kept[k])) and main.run.stats.size() == kept.size(), "stats are saved")
	# Golden eggs
	quiet(0)
	check(not main.hire("ant"), "nothing without eggs")
	main.beaten_count = int(main.tuning.egg_every) - 1
	h = main.enter("fighter", "rookie")
	h.hurt(999, 999)
	check(main.eggs == 1, "Henrietta lays one for every %d heroes" % main.tuning.egg_every)
	main.phase = "won"   # by day
	main.run.eggs = 30
	main.run.eggs = 38
	check(range(5).all(func(_i: int) -> bool: return main.hire("cousin")) and not main.hire("cousin"), "five cousins and no more")
	check(int(main.run.eggs) == 18, "paid for")
	check(main.hire("breakfast") and not main.hire("breakfast"), "one breakfast")
	main.run.scrap = 130
	check(main.swap_scrap() and int(main.run.scrap) == 10 and not main.swap_scrap(), "scrap for an egg")
	plain = main.nilbog.full
	main.start_night()
	main.start_prep()
	main.start_raid()
	main._parties = [[["fighter", "rookie"]]]
	main._party_wait = 9999.0
	main._file.clear()
	check(main.cousins.size() == 5 and main.cousins[0].doll.worn().has("boxers"), "five cousins stand in the hall, decently")
	main.nilbog.position = Vector3(19, 0, 1)
	var posts_: Array = main.cousins.map(func(c: Cousin) -> Vector3: return c.post)
	await ticks(1100)
	var roved_: Array = main.cousins.filter(func(c: Cousin) -> bool: return c.post != posts_[main.cousins.find(c)] and c.position.distance_to(posts_[main.cousins.find(c)]) > 1.0)
	check(roved_.size() >= 3, "they wander about: %d of 5" % roved_.size())
	check(main.cousins.all(func(c: Cousin) -> bool: return main.house.solid(main.house.cell(c.position)) == false), "and nobody walks into a wall")
	var edge: Cousin = main.cousins[0]   # pushed against a corner, and sent straight on
	var was_at: Vector3 = edge.position
	var walls := 0
	for x in range(1, 24):
		for z in range(1, 12):
			for d: Vector2i in House.SIDES:
				var here := Vector2i(x, z)
				if main.house.solid(here) or not main.house.solid(here + d):
					continue
				edge.position = main.house.at(here) + Vector3(d.x, 0, d.y) * 0.49
				edge._step(Vector3(d.x, 0, d.y) * 0.05 + Vector3(d.y, 0, d.x) * 0.01)
				walls += 1 if main.house.solid(main.house.cell(edge.position)) else 0
	edge.position = was_at
	check(walls == 0, "not one step into a wall: %d" % walls)
	var guard: Cousin = main.cousins[0]
	guard.hall = PackedVector3Array()
	guard.post = guard.position
	h = main.enter("fighter", "rookie")
	h.position = guard.post + Vector3(0.4, 0, 0)
	plant(h)
	var own_full: float = guard.full
	guard.full = 400.0      # he must live long enough: the question is who hits, not who wins
	guard.health = 400.0
	await ticks(150)
	check(h.health < h.health_full and guard.health < guard.full, "a cousin hits, and gets hit: %.0f of %.0f, %.0f of %.0f" % [h.health, h.health_full, guard.health, guard.full])
	guard.full = own_full
	guard.health = minf(guard.health, 1.0)
	h.health = 9999.0
	h.morale = 9999.0
	await ticks(900)
	check(not guard.up() and guard._far and not guard.visible, "far from the spores he is carried home")
	guard._out = 0.01
	await ticks(3)
	check(guard.up() and guard.visible and guard.health > 20.0 and guard.position.distance_to(guard.home) < 1.5, "and comes back from there")
	main._finish(true)
	main.run.worn = {}   # what he found he has put on already
	main._dress()
	check(main.run.tonight.is_empty() and main.nilbog.full < plain, "breakfast is for one night: %s, %.0f and %.0f" % [main.run.tonight, main.nilbog.full, plain])
	check(int(main.run.hired.cousin) == 5, "and nobody is lost for good")
	# On the title his pan stands still, and the camera does not
	main.title()
	await ticks(40)
	var doll_: Figure = main.nilbog.doll
	var jump_ := 0.0
	var moved_: Vector3 = main.camera.position
	var before_: Basis = doll_._pan.transform.basis.orthonormalized()
	for i in 360:
		await process_frame
		var now_: Basis = doll_._pan.transform.basis.orthonormalized()
		jump_ = maxf(jump_, before_.get_rotation_quaternion().angle_to(now_.get_rotation_quaternion()))
		before_ = now_
	check(jump_ < 0.05, "the pan keeps still while he breathes: %.3f" % jump_)
	check(main.camera.position.distance_to(moved_) > 0.3, "the camera moves over the title")
	for at_ in main._shots().size():   # and never through a wall
		for part_ in 11:
			main._film_at = (at_ + part_ / 10.5) * main.SHOT
			var eye_: Vector3 = main._film(0.0)
			var look_: Vector3 = main.nilbog.doll.global_basis.z
			var off_: Vector3 = (eye_ - main.nilbog.position).slide(Vector3.UP)
			check(off_.length() > 7.0 or look_.dot(off_.normalized()) > 0.6, "he shows his good side: %d at %d, %.2f" % [at_, part_, look_.dot(off_.normalized())])
			check(main.nilbog.position.is_equal_approx(main.house.loot_at + Vector3(0.25, 0, -1.5)), "and nobody shoves him about")
			check(eye_.y > 3.0 or not main.house.solid(main.house.cell(eye_)), "shot %d stays in the open at %d" % [at_, part_])
	quiet(0)
	# A good rogue takes a trap along, a beginner never does, and his bag can be had back
	quiet(0)
	main.tuning.trap_thief = 1.0
	var had_: int = main._add_trap("spikes", Vector2i(3, 4)).worth()
	var small_: Hero = main.enter("rogue", "rookie")
	main._unhook(main.traps[Vector2i(3, 4)], small_)
	check(main.traps.has(Vector2i(3, 4)) and main.traps[Vector2i(3, 4)].state == "disarmed", "a beginner only unhooks it")
	var big_: Hero = main.enter("rogue", "veteran")
	main._unhook(main.traps[Vector2i(3, 4)], big_)
	check(not main.traps.has(Vector2i(3, 4)) and int(big_.get_meta("bag")) == had_ and had_ > 0, "a veteran puts it in his bag: %d" % had_)
	var named_: Hero = main.enter("rogue", "rookie")
	named_.title = "Petra Softfoot"
	main._add_trap("spikes", Vector2i(3, 4))
	main._unhook(main.traps[Vector2i(3, 4)], named_)
	check(not main.traps.has(Vector2i(3, 4)), "and so does one with a name")
	main.tuning.trap_thief = 0.15
	# What has a name on it falls only from whoever it belongs to
	quiet(0)
	main.tuning.gear_chance = 1.0
	var fell_ := {}
	for n_ in 60:
		for who_: String in ["Fighter", "Brannick Halfbrave"]:
			var man_: Hero = main.enter("fighter", "rookie")
			man_.title = who_
			for old_: Node in main._found.duplicate():
				main._found.erase(old_)
				old_.queue_free()
			main._drop_gear(man_)
			for it_: Node in main._found:
				fell_[who_ + " " + String(it_.get_meta("gear"))] = true
			main.heroes.erase(man_)
			man_.queue_free()
	check(fell_.has("Brannick Halfbrave helmet") and not fell_.has("Fighter helmet") and fell_.has("Fighter shield"), "Brannick's helmet falls only from Brannick: %s" % [fell_.keys()])
	main.tuning.gear_chance = 0.1
	check(not "helmet" in main.forge._kinds("head") and not main.forge._kinds("head").is_empty(), "and the forge cannot make another")
	# The farm's own spores: at its door, for good, and twice as fast as what he lays
	main.house.show_rooms({"farm": 3}, main.rooms)
	check(main.house.spores.size() == 1 and main.house.strength(main.house.spores[0]) == 2.0 and main.house.strength(Vector3(9, 0, 9)) == 1.0, "spores only outside the farm, and twice as good")
	# A wall trap goes beside the one that hangs there, and a click near it does not open the other
	quiet(0)
	main.chosen = "saw"
	var hang: Array = main.house.wall_near(Vector3(5, 0, 2), 9.0)
	main._add_trap("saw", hang[0], hang[1])
	var beside: Array = main.house.wall_near(main.house.hook(hang[0], hang[1]), 1.8, Vector3.ZERO, main._used())
	check(not beside.is_empty() and beside[0] != hang[0] and main.fits("saw", beside[0], beside[1]), "the next place on the wall, not the taken one")
	main.mouse = main.camera.unproject_position(main.house.hook(beside[0], beside[1]) + Vector3.UP * 0.75)
	check(main.trap_here() == null, "there is nothing in the way there")
	main.mouse = main.camera.unproject_position(main.traps[hang[0]].position + Vector3.UP * 0.75)
	check(main.trap_here() == main.traps[hang[0]], "pointing right at the other one still opens it, to combine")
	main.run.night = 8
	main.phase = "prep"
	main.scrap = 9999
	main.nilbog.position = main.house.standing(main.house.hook(beside[0], beside[1]))
	await ticks(150)
	main.mouse = main.camera.unproject_position(main.house.hook(beside[0], beside[1]) + Vector3.UP * 0.75)
	var hung_: int = main.traps.size()
	for click_ in 2:
		main._last = Vector2i(-9, -9)
		main._holding = true
		for n_ in 60:
			main._hands()
		main._holding = false
		check(main.traps.size() == hung_ + click_ + 1, "one click, one thing on the wall: %d" % (main.traps.size() - hung_))
	main._last = Vector2i(-9, -9)
	main.chosen = ""
	# The king does not knock
	main.run.map = main.ready_made()[1]
	main.run.night = 8
	main.run.traps = []
	main._clear()
	main.phase = "prep"
	var door_: Vector2i = main.house.door_cell
	var near_: Vector2i = door_ - main.house.way_out * 3
	main._add_trap("spikes", near_)
	var far_ := Vector2i.ZERO
	for step_: Vector3 in main.house.routes[0]:
		if step_.distance_to(main.house.at(door_)) > 9.0 and main.is_free(main.house.cell(step_)):
			far_ = main.house.cell(step_)
	main._add_trap("spikes", far_)
	main.nilbog.position = main.house.at(far_)
	main.start_raid()
	var earth_: int = main.house.grid.get_point_data_in_region(main.house.grid.region).filter(func(p: Dictionary) -> bool: return p.solid).size()
	check(is_instance_valid(main._keg) and main.heroes.is_empty(), "a keg at the door, and nobody yet")
	await ticks(int(60 * float(main.tuning.blast_fuse)) + 20)
	check(main.traps[near_].state == "broken" and main.traps[far_].state == "set", "what lay by the door is ruined, what lay deeper is not")
	check(main.house.blown and main.house.grid.get_point_data_in_region(main.house.grid.region).filter(func(p: Dictionary) -> bool: return p.solid).size() == earth_, "the door is gone, and every wall stands")
	await ticks(200)
	check(not main.heroes.is_empty(), "then they come")
	main.run.paths = {"hex": 9}
	main.powers._stare(1.0)
	check(main.house.henrietta.is_ancestor_of(main.powers._light), "Henrietta looks")
	var was_: House = main.house
	main._clear()
	check(main.house != was_ and not main.house.blown, "the next time there is a door again")
	await ticks(3)
	main.phase = "raid"
	main.powers._stare(1.0)
	check(main.house.henrietta.is_ancestor_of(main.powers._light), "and again in the new house")
	main.run.paths = {}
	main.run.map = {}
	main.run.night = 0
	quiet(0)
	# What heroes drop
	main.run.bag = []
	main.run.worn = {}
	main.lay_gear("pointy", main.nilbog.position + Vector3(3, 0, 0))
	main._pick_gear()
	check(main.run.bag.is_empty(), "too far away to pick up")
	main.nilbog.position = main._found[0].position
	main._pick_gear()
	check(main.run.bag.size() == 1 and main.worn_in("head").get("id") == "pointy" and main._found.is_empty(), "picked up and put on")
	check("gear_pointy" in main.nilbog.doll.worn(), "and there it is, on his head")
	check(main.more("prep") == 10.0, "and it does something")
	main.own("hood")
	check(main.worn_in("head").id == "pointy" and main.spare().size() == 1, "a second hat goes in the bag")
	main.run.paths = {"hex": 9}
	main._dress()
	check("hex3_skull" not in main.nilbog.doll.worn() and "hex5_ribs" in main.nilbog.doll.worn(), "a stolen hat instead of the skull, the rest stays")
	var missing := []
	for id in main.gear:
		main.run.bag = []
		main.run.worn = {}
		main.own(id)
		if ("king_crown" if id == "crown" else "gear_" + id) not in main.nilbog.doll.worn() or "boxers" not in main.nilbog.doll.worn():
			missing.append(id)
	check(missing.is_empty(), "every piece can be seen on him %s" % [missing])
	main.run.bag = []
	main.run.worn = {}
	main.run.paths = {}
	main._dress()
	# Every hero has his own look, and loses it
	var every_: Array = []     # who, and which of his outfits
	for cls: String in main.heroes_data:
		for n_ in Figure.MORE.get(cls, []).size() + 1:
			every_.append([cls, n_])
	check(every_.size() > 50, "%d looks to check" % every_.size())
	for pair_: Array in every_:
		var cls: String = pair_[0]
		main.heroes_data[cls].outfit = pair_[1]
		var who: Hero = main.enter(cls, "rookie")
		main.heroes_data[cls].erase("outfit")
		if who.data.has("beast"):
			check(who.doll is Beast and not who.doll.take_off("pants", main.things), "%s has none to lose" % cls)
			continue
		var on := who.doll._meshes.filter(func(m: MeshInstance3D) -> bool: return m.visible).size() as int
		var should_: int = Figure.WEARS[cls].on.size()
		if int(pair_[1]) > 0:
			var o_: Dictionary = Figure.MORE[cls][int(pair_[1]) - 1]
			should_ += o_.on.size() - o_.off.size()
		check(on == should_, "%s wears all of outfit %d" % [cls, pair_[1]])
		for stage in ["crown", "robe", "pants"] if cls == "king" else ["pants"]:
			check(who.doll.take_off(stage, main.things), "%s loses %s" % [cls, stage])
		var left: Array = who.doll._meshes.filter(func(m: MeshInstance3D) -> bool: return m.visible).map(func(m: MeshInstance3D) -> String: return who.doll._piece(m))
		check(("boxers" if cls == "king" else "undies") in left and not left.any(func(n: String) -> bool: return "armor" in n), "%s in underwear" % cls)
	# The rooms he digs: the earth opens, the way the heroes walk does not change
	var route: PackedVector3Array = main.house.path(main.house.at(main.house.door_cell), main.house.loot_at)
	var cave: Cave = main.house._cave
	main.house.show_rooms({}, main.rooms)
	check(cave.height(2.5, -2.5) > 0.7, "rock where nothing is dug")
	var plots_: Dictionary = main.house.plots
	for id: String in main.rooms:
		main.house.plots = plots_ if id in plots_ else {id: plots_.farm}      # a won room stands in another's place
		main.house.show_rooms({id: 1}, main.rooms)
		var middle: Vector3 = main.house._rooms.get_child(0).position
		check(cave.height(middle.x, middle.z) < 0.1 and cave.dug.size() == 17, "%s is dug into the earth" % id)
		check(not main.house._rooms.find_child("two", true, false).visible, "%s starts small" % id)
		main.house.show_rooms({id: 2}, main.rooms)
		check(main.house._rooms.find_child("two", true, false).visible and not main.house._rooms.find_child("three", true, false).visible, "%s grows" % id)
		main.house.show_rooms({id: 3}, main.rooms)
		check(main.house._rooms.find_child("three", true, false).visible, "%s becomes a home" % id)
	main.house.plots = plots_
	main.house.show_rooms({"kitchen": 1, "farm": 1, "workshop": 1, "nursery": 1}, main.rooms)
	check(cave.dug.size() == 68, "room for all four")
	check(main.house.path(main.house.at(main.house.door_cell), main.house.loot_at) == route, "the heroes still come the same way")
	main.house.plots = plots_
	main.house.show_rooms(main.run.rooms, main.rooms)
	# The king's bar hangs across the screen only while he is up
	quiet(0)
	await process_frame
	await process_frame
	check(not main.ui._boss.visible, "no bar without a king")
	var royal: Hero = main.enter("king", "rookie")
	for k in 3:
		await process_frame
	check(main.ui._boss.visible and main.ui._boss.value > 0.99, "the king's bar")
	royal.health = royal.health_full / 2
	for k in 3:
		await process_frame
	check(absf(main.ui._boss.value - 0.5) < 0.02, "and it goes down with him, %.2f" % main.ui._boss.value)
	# The traps
	quiet(0)
	main.trap_menu(main._add_trap("glue", spot))
	check(main.ui.menu_open() and not paused, "the trap menu does not stop the game")
	main._close_menu()
	check(not main.ui.menu_open() and Engine.time_scale == 1.0, "and it closes")
	main.choose("glue")
	check(main._ghost.get_child_count() == 1, "the trap itself is in hand")
	var laid: int = main.traps.size()
	main.nilbog.position = Vector3(15, 0, 7)
	for i_ in 120:   # the camera comes along
		await process_frame
	for x in 3:
		main.mouse = main.camera.unproject_position(Vector3(14 + x, 0, 6))
		main._holding = true
		await ticks(2)
	check(main.traps.size() == laid + 3, "hold and drag lays a row, %d" % (main.traps.size() - laid))
	main._holding = false
	main.choose("glue")
	main.title()
	check(Engine.time_scale == 1.0 and main.heroes.is_empty() and main.chosen == "", "the title is tidy")

## Swings, healing, menders, spears, darts, and hanging things on walls with the mouse.
func _six() -> void:
	# Every blow is drawn back, lands, and ends
	var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/attacks.json"))
	check(main.heroes_data.values().all(func(d: Dictionary) -> bool: return all.heroes.has(d.get("beast", d.get("figure", "")))) and all.heroes.values().all(func(l: Array) -> bool: return not l.is_empty() and l.all(func(b: Array) -> bool: return all.moves.has(b[0]))), "every hero has a sequence of known moves")
	check(all.moves.values().all(func(m: Dictionary) -> bool: return m.has("back") and m.has("land") and m.has("end")), "every move has its three poses")
	quiet(0)
	await ticks(5)
	var me: Nilbog = main.nilbog
	me.position = Vector3(3, 0, 4)
	me.facing = Vector3(1, 0, 0)
	await ticks(20)
	var fig: Figure = me.doll
	var l: Limbs = fig._limbs
	var fist := fig._body.to_global(l.fist("R"))
	check(fist.distance_to(fig._pan.to_global(Vector3.UP * float(fig._pose.get("grip", Figure.GRIP)))) < 0.06, "standing, the pan is in his hand: %.2f" % fist.distance_to(fig._pan.to_global(Vector3.UP * float(fig._pose.get("grip", Figure.GRIP)))))
	check(l.open("R") < 0.8, "and his fingers are round it: %.2f" % l.open("R"))
	var ways := []
	me.swing()
	for i in 24:
		await process_frame
		ways.append(fig._pose.q * Vector3.UP)
		fist = fig._body.to_global(l.fist("R"))
		if fist.distance_to(fig._pan.to_global(Vector3.UP * float(fig._pose.get("grip", Figure.GRIP)))) > 0.06:
			check(false, "the pan slips out of his hand: %.2f at %d" % [fist.distance_to(fig._pan.to_global(Vector3.UP * float(fig._pose.get("grip", Figure.GRIP)))), i])
			break
	check(ways.any(func(v: Vector3) -> bool: return v.x < -0.5) and ways.any(func(v: Vector3) -> bool: return v.z > 0.9) and ways.any(func(v: Vector3) -> bool: return v.x > 0.5), "it goes back, round, and through")
	await ticks(60)
	for i in 400:   # a long evening: nothing on him grows
		if i % 90 == 0:
			me.swing()
		await process_frame
	var sizes: Array = range(l.sk.get_bone_count()).map(func(b: int) -> float: return (l.sk.get_bone_pose_scale(b) - Vector3.ONE).length())
	var long: float = l.at(l.arms.R[0]).distance_to(l.at(l.arms.R[1])) + l.at(l.arms.R[1]).distance_to(l.at(l.arms.R[2]))
	check(sizes.max() < 0.02 and long < 0.4, "his arms stay as long as they are: %.3f, %.2f m" % [sizes.max(), long])
	# A hero's sequence: three different blows, and they hurt
	var h: Hero = main.enter("fighter", "rookie")
	plant(h)
	h.position = me.position + Vector3(0.9, 0, 0)
	me.full = 9999.0
	me.health = 9999.0
	main.auto = false
	var seen := []
	for i in 300:
		await physics_frame
		if h._aim > 0.0 and (seen.is_empty() or seen[-1] != h._blow[0]):
			seen.append(h._blow[0])
	check(seen.slice(0, 4) == ["slash", "backhand", "chop", "slash"], "slash, backhand, chop, and again: %s" % [seen])
	check(me.health < 9999.0 - 5.0 * float(h.data.hit) * 0.5, "five seconds of that hurt")
	# Step away while he draws back, and it goes past
	h._aim = -1.0
	h._hit_wait = 0.0
	await ticks(3)
	var had := me.health
	me.position += Vector3(-2.2, 0, 0)
	await ticks(50)
	check(me.health == had, "step back, and he hits nothing")
	main.heroes.erase(h)
	h.queue_free()
	main.auto = true
	# Healing: no farm, no healing
	quiet(0)
	main.run.rooms = {}
	main.house.show_rooms({}, main.rooms)
	main.nilbog.health = 10.0
	await ticks(120)
	check(main.nilbog.health <= 10.0, "no farm, no healing: %.1f" % main.nilbog.health)
	main.run.rooms = {"farm": 1}
	main.house.show_rooms({"farm": 1}, main.rooms)
	me.position = main.house.standing(main.house.loot_at + Vector3(-1, 0, -3))
	check(main.house.spores.size() == 1 and me.position.distance_to(main.house.spores[0]) > 2.0, "one ring of spores, in front of the farm")
	await ticks(120)
	var slow: float = main.nilbog.health - 10.0
	check(slow > 1.0, "with a farm he heals when nobody is near: %.1f" % slow)
	h = main.enter("volunteer", "rookie")
	plant(h)
	h.stun(99.0)
	h.position = me.position + Vector3(3, 0, 0)
	main.auto = false
	await ticks(3)
	had = me.health
	await ticks(60)
	check(me.health == had, "but not with a hero in the room")
	me.position = main.house.spores[0]
	h.position = me.position + Vector3(2.5, 0, 0)
	await ticks(60)
	check(me.health - had > slow, "except beside the spores, and there it goes fast: %.1f" % (me.health - had))
	main.run.rooms = {"farm": 2}
	main.house.show_rooms({"farm": 2}, main.rooms)
	check(main.house.spores.size() == 1, "a bigger farm: still only at its own door")
	main.heroes.erase(h)
	h.queue_free()
	main.auto = true
	# A cousin beside the spores gets up again, and no cousin has a panaxe
	quiet(3)
	main.run.hired = {"cousin": 1}
	main.run.rooms = {"farm": 1}
	main._clear()
	main.phase = "raid"
	main._parties = [[["fighter", "rookie"]]]
	main._party_wait = 999.0
	var guard: Cousin = main.cousins[0]
	check(guard.doll._pan == null, "the panaxe is Nilbog's alone")
	guard.health = 3.0
	await ticks(900)
	check(guard.health > 3.0 and guard.up(), "hurt, he goes to the spores: %.1f" % guard.health)
	guard.position = main.house.spores[0]
	guard.health = -1.0
	await ticks(5)
	check(not guard.up() and not guard._far, "felled there, he only lies down")
	guard._out = 0.01
	await ticks(5)
	check(guard.up(), "and gets up")
	# What is read aloud
	for i in main.nights.size():
		for k in ["card", "won", "lost"]:
			if String(main.nights[i][k]) != "" and not ResourceLoader.exists("res://voices/n%d_%s.ogg" % [i + 1, k]):
				check(false, "nobody reads n%d_%s" % [i + 1, k])
	for i in main.words.idle.size():
		if not ResourceLoader.exists("res://voices/idle%d.ogg" % (i + 1)):
			check(false, "nobody says idle%d" % (i + 1))
	main.title()
	check(main.ui.version.text.ends_with(str(ProjectSettings.get_setting("application/config/version"))), "the title says which version")
	main._idle = float(main.tuning.idle_seconds)
	await ticks(4)
	check(main.ui.version.visible and main.ui.speech.text != "" and main.sound._teller.stream != null, "wait too long and they talk about you: " + main.ui.speech.text)
	# A name over every head, in the colour of his rank
	quiet(4)
	var tints_ := {}
	for who_: Array in [["fighter", "rookie", ""], ["fighter", "adventurer", ""], ["fighter", "veteran", ""], ["fighter", "rookie", "Brannick"], ["wolf", "rookie", ""]]:
		var named_: Hero = main.enter(who_[0], who_[1], who_[2])
		check(named_._name != null and named_._name.visible and named_._name.text != "", "%s has his name over him" % [who_])
		tints_[named_._name.modulate.to_html()] = true
	check(tints_.size() == 4 and tints_.has(Color(Hero.NAMES.top).to_html()), "red, orange, violet and gold: %s" % [tints_.keys()])
	# What the rooms promise at every second level is true
	quiet(4)
	var dear_: int = main.price("spikes")[1]
	main.run.rooms = {"workshop": 6}
	check(main.price("spikes")[1] < dear_, "bulk buying: a new trap costs %d, not %d" % [main.price("spikes")[1], dear_])
	for room_: String in main.rooms:
		for at_level: String in main.rooms[room_].perks:
			for gift_: String in main.rooms[room_].perks[at_level][2]:
				main.run.rooms = {room_: int(at_level) - 1}
				var less_: float = main.more(gift_)
				main.run.rooms = {room_: int(at_level)}
				check(main.more(gift_) > less_, "%s level %s: %s" % [room_, at_level, gift_])
	# The workshop and his magic make every trap better, and one sees it
	quiet(4)
	main.place("spikes", main.house.cell(main.house.routes[0][6]))
	var seen_: Trap = main.traps.values()[0]
	check(seen_._marks.get_child_count() == 1 and seen_._marks.get_child(0).get_child_count() == 0 and main.trap_says() == "", "a plain trap is plain")
	var plain_harm: float = main.trap_harm()
	var bits_ := 0
	for shop_: int in [1, 2, 3, 5, 7]:
		main.run.rooms = {"workshop": shop_}
		main.look_after(seen_)
		var n_: int = seen_._marks.find_children("*", "MeshInstance3D", true, false).size()
		check(n_ > 0 and (n_ != bits_ or shop_ > 5) and main.trap_harm() > plain_harm and "Workshop lvl %d" % shop_ in main.trap_says(), "workshop %d: %d pieces of metal, %.2f" % [shop_, n_, main.trap_harm()])
		bits_ = n_
		plain_harm = main.trap_harm()
	main.run.paths = {"hex": 2}
	main.look_after(seen_)
	check(seen_._runes.size() == 1 and seen_._runes[0].material_override.get_shader_parameter("signs").resource_path.ends_with("runes5.png") and "overlook" in main.trap_says(), "two points of magic: signs that glow")
	main.run.paths = {"hex": 8}
	main.look_after(seen_)
	check(seen_._runes[0].material_override.get_shader_parameter("signs").resource_path.ends_with("runes8.png") and "itself" in main.trap_says(), "eight: more of them")
	seen_.spoil("disarmed")
	main.nilbog.position = Vector3(19, 0, 1)
	await ticks(400)
	check(seen_.state == "set", "and it sets itself again")
	# Undo on his page, and nothing he learned gets lost
	main.run = main.new_run()
	main.run.xp = 100000.0
	main.phase = "won"
	main.open_sheet(func() -> void: pass, "skills")
	var page_: Sheet = main.ui.get_children().filter(func(c: Node) -> bool: return c is Sheet and not c.is_queued_for_deletion())[-1]
	page_._try(main.learn.bind("pan"))
	page_._try(main.choose_way.bind("pan", 1, "heavy"))
	page_._try(main.raise_stat.bind("beef"))
	page_._try(main.choose_way.bind("pan", 9, "heavy"))
	check(page_._before.size() == 3, "only what changed something can be undone: %d" % page_._before.size())
	page_.undo()
	check(int(main.run.stats.get("beef", 0)) == 0 and main.way_at("pan", 1) == "heavy", "undo: the last click")
	page_.undo()
	check(main.way_at("pan", 1) == "" and main.powers.points("pan") == 1, "undo: the way he chose")
	page_.undo()
	page_.undo()
	check(main.powers.points("pan") == 0, "undo: the point, and then nothing more")
	page_.left.emit()
	for what_: String in ["pans", "rocks", "spells"]:
		for rank_: Dictionary in main.get(what_).slice(1):
			check(rank_.does.length() > 35, "%s says what it does" % rank_.name)
	main.run.paths = {"pan": 9, "hex": 9}
	check(main.rank_gives("pan", "fire") == 2.0 and main.rank_gives("pan", "stun") > 0.0 and main.rank_gives("pan", "reach") > 0.0, "the last pan can do all the others could")
	quiet(3)
	main.run.paths = {"hex": 9}
	var many_: Hero = main.enter("fighter", "veteran")
	many_.health = 9000.0
	for i in 400:
		main.imbue(many_, 1.0, "pan")
	var kinds_: Array = main.elements()
	check(kinds_.size() == 7, "seven kinds of magic")
	check(is_equal_approx(main.touch("poison"), 1.5) and is_equal_approx(main.touch("good"), 1.5), "one point each, and half as much again with Deep magic")
	main.run.paths.hex = 11
	check(is_equal_approx(main.touch("poison"), 3.0) and is_equal_approx(main.touch("evil"), 1.5), "the second round: two points, one kind after the other")
	main.run.paths.hex = 9
	for kind_: String in kinds_:
		check(many_._full_of.has(kind_) or many_.soak(kind_) < 0.1, "still at work: " + kind_)
	# Helpers can be hired in the middle of a raid, and start at once
	quiet(4)
	main.eggs = 40
	check("Nursery" in main.lacks("hatchery"), "a hatchery needs a nursery")
	main.run.rooms = {"nursery": 1}
	for who_id: String in ["cousin", "kobold", "grub", "troll", "hatchery", "ant", "breakfast"]:
		var eggs_then: int = main.eggs
		var crowd_: int = main.things.get_child_count()
		check(main.hire(who_id) and main.eggs == eggs_then - main.price_of(who_id), "hired in the raid: %s" % who_id)
		check(main.things.get_child_count() > crowd_ or who_id == "breakfast", "and there he is: %s" % who_id)
	check(not main.can_hire("mending") and "Workshop" in main.lacks("mending") and not main.can_job("mender", 1), "lessons need a workshop")
	main.run.rooms = {"workshop": 1, "farm": 1}
	check(main.hire("mending") and main.hire("nursing"), "and then they can be had")
	main.give_job("mender", 1)
	check(main.menders.size() == 1 and main.cousins.is_empty() and main.cousins_at("fighter") == 0 and not main.can_job("healer", 1), "the only cousin is a mender now")
	main.hire("cousin")
	main.give_job("healer", 1)
	check(main.menders.size() == 1 and main.cousins.size() == 1 and main.cousins[0].job == "healer", "the next one a healer")
	var nurse: Cousin = main.cousins[0]
	nurse.position = main.nilbog.position + Vector3(1, 0, 0)
	main.nilbog.health = main.nilbog.full * 0.3
	var weak_: float = main.nilbog.health
	nurse.heroes = [] as Array[Hero]
	await ticks(60)
	check(main.nilbog.health > weak_ + 2.0, "who makes Nilbog better: %.1f to %.1f" % [weak_, main.nilbog.health])
	main.give_job("healer", -1)
	check(main.cousins_at("fighter") == 1 and main.cousins[0].job == "fighter", "and he may fight again")
	main.cousins[0].hurt(9999.0)
	await ticks(3)
	check(not main.cousins[0].up(), "a cousin falls")
	main.give_job("healer", 1)
	check(main.cousins[0].job == "healer" and not main.cousins[0].up(), "another hat does not put him back on his feet")
	main.give_job("healer", -1)
	# The pan goes before, the traps bite harder after; the curse does the same for magic
	var spring: Trap = main._add_trap("spikes", Vector2i(5, 6)) if not main.traps.has(Vector2i(5, 6)) else main.traps[Vector2i(5, 6)]
	var bites := []
	for how_: Array in [[0, 0.0, 0.0], [9, 0.0, 0.0], [9, 1.0, 0.0], [0, 0.0, 1.0]]:
		main.run.paths.pan = how_[0]
		var bitten: Hero = main.enter("fighter", "rookie")
		bitten.bruised = how_[1]
		bitten.cursed = how_[2]
		main._strike(spring, bitten, "spikes")
		bites.append(bitten.health_full - bitten.health)
		main.heroes.erase(bitten)
		bitten.free()
	main.run.paths.pan = 0
	check(is_equal_approx(bites[0], bites[1]) and is_equal_approx(bites[2], bites[0] * 1.63) and is_equal_approx(bites[3], bites[0] * float(main.tuning.curse_harm)), "bruised and cursed: %s" % [bites])
	# Nobody gains or loses hit points by changing his job
	main.hire("cousin")
	for c_: Cousin in main.cousins:
		c_._out = 0.0
		c_.health = c_.full
	main._change_hats()
	check(main.cousins.size() == 2 and main.cousins.all(func(c_: Cousin) -> bool: return is_equal_approx(c_.health, c_.full)), "another job, and still unhurt")
	# In the front door, looking out: the bones still come up inside
	main.run.paths.hex = 9
	main.bones = 99
	main.minions = 0
	main.nilbog.position = main.house.at(main.house.door_cell)
	for turn_: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		main.nilbog.facing = turn_
		main.minions = 0
		check(main.raise_bones() and not main.house.solid(main.house.cell(main.helpers[-1].position)), "raised indoors, looking %s" % turn_)
	check(main.house.path(Vector3(-5, 0, 3), main.house.loot_at).size() > 2, "and from outside there is a way in as well")
	main.run.paths.hex = 0
	# A lesson paid back is a lesson not had
	main.run.jobs = {"mender": 1, "healer": 1}
	main.run.hired.mending = 1
	main.run.hired.nursing = 1
	main.run.newly = [["hired", "mending"]]
	main._never_mind()
	check(main.run.jobs == {"healer": 1}, "no mender without the lesson")
	main.run.jobs = {}
	check(not main.can_hire("rumour"), "a rumour is no use once they are in the house")
	await ticks(60)
	# The screen shakes as much as he likes
	for much_: float in main.SHAKES:
		main.settings.shake = much_
		main._shake = 1.0
		await ticks(2)
		check((main.camera.h_offset != 0.0) == (much_ > 0.0), "screen shake %s" % main.SHAKES[much_])
	main.settings.shake = 1.0
	# Stats open powers
	quiet(4)
	for stat_: String in main.stats:
		for at_: String in main.stats[stat_].powers:
			for gift_: String in main.stats[stat_].powers[at_][2]:
				main.run.stats = {stat_: int(at_) - 1}
				var less_: float = main.more(gift_)
				main.run.stats = {stat_: int(at_)}
				check(main.more(gift_) > less_ + 0.09, "%s %s opens %s" % [stat_, at_, main.stats[stat_].powers[at_][0]])
	main.run.stats = {}
	# Dwarves, elves and halflings in every trade
	quiet(6)
	for folk: String in main.races:
		var as_: Dictionary = main.of_race("fighter", folk)
		check(as_.height != main.heroes_data.fighter.height and as_.name == main.races[folk].name + " fighter", "a %s fighter is another shape" % folk)
		check(not main.heroes_data.fighter.has("race"), "and the fighter himself stays as he was")
	var heavy_: Hero = main.enter("fighter", "rookie", "", {"race": "dwarf"})
	var plain_: Hero = main.enter("fighter", "rookie", "Somebody")
	check(heavy_.health_full > plain_.health_full, "a dwarf can take more")
	var gone_ := []
	main.nilbog.position = Vector3(19, 0, 1)
	for h_: Hero in [heavy_, plain_]:
		h_.position = main.house.at(main.house.cell(main.house.routes[0][main.house.routes[0].size() / 2]))
		h_.go(main.house.loot_at)
		var was_ := h_.position
		h_.shove(3.0)
		await ticks(13)
		gone_.append(was_.distance_to(h_.position))
	check(gone_[0] < gone_[1] * 0.7, "and is hard to shove: %s" % [gone_])
	for h_: Hero in main.heroes.duplicate():
		h_.free()
	main.heroes.clear()
	var dodge_ := 0
	var porridge_ := 0
	for i in 40:
		for kind_: String in ["spikes", "glue"]:
			main.start_night()
			main.start_prep()
			main.start_raid()
			main._parties = [[["fighter", "rookie"]]]
			main._party_wait = 9999.0
			main._file.clear()
			var sharp_: Hero = main.enter("wizard", "rookie", "", {"race": "elf"})
			var ahead_: Array = sharp_.ahead()
			var t_: Trap = main._add_trap(kind_, ahead_[-1])
			t_.magic = 9
			main._look_out()
			if kind_ == "glue":
				porridge_ += int(sharp_.wary.get(ahead_[-1], false))
			else:
				dodge_ += int(sharp_.wary.get(ahead_[-1], false))
	check(porridge_ > 31, "an elf goes round porridge wherever there is a way round: %d of 40" % porridge_)
	check(dodge_ > 20 and dodge_ < 40, "and sees most other traps, magic or not: %d of 40" % dodge_)
	var folk_ := func(cls_: String, race_: String) -> Hero:
		var f_: Hero = main.enter(cls_, "rookie", "", {"race": race_} if race_ != "" else {"outfit": 0})
		f_.position = main.house.standing(main.house.loot_at + Vector3(0, 0, -3))
		return f_
	var beard_: Hero = folk_.call("fighter", "dwarf")
	beard_.ail(5.0, 2.0, "fire")
	beard_.slow(0.5, 4.0)
	await ticks(60)
	check(beard_.morale < beard_.morale_full - 3.0, "fire gets into a dwarf's beard")
	check(beard_._slow_left < 1.5, "and porridge does not hold him long")
	var small_: Hero = folk_.call("rogue", "halfling")
	check(small_.look_for > float(main.tuning.snoop_seconds) * 1.9, "a halfling sits longer over somebody else's soup")
	check(main.of_race("rogue", "halfling").ducks and not main.of_race("rogue", "").has("ducks"), "what flies goes over a halfling")
	# They meet in the tavern, and the three regulars come themselves
	for n_: String in Tavern.data.nights:
		for l_: Array in Tavern.data.nights[n_]:
			check(l_[0] in ["d", "e", "h", "g"] and l_[1].length() < 110, "tavern %s: %s" % [n_, l_[1]])
	main.run.night = 2
	main._came = []
	check(main._regular("fighter").get("race") == "dwarf" and main._regular("fighter").is_empty(), "Durgan comes once a night")
	main.run.night = 0
	main._came = []
	check(main._regular("fighter").is_empty(), "and not on the first")
	main.run.night = 3
	main.next_night()
	check(main.tavern != null and main.phase == "card" and main.get_viewport().disable_3d, "before the fifth night they meet")
	for i in Tavern.data.nights["5"].size():
		main.tavern._next()
	await ticks(2)
	check(main.tavern == null and main.ui.card_open() and not main.get_viewport().disable_3d, "and then the night begins")
	# A name of his own
	quiet(4)
	var hat_ := Items.make(1, "helmet", 1)
	main.run.bag = [hat_]
	main.christen(hat_, "  Old Faithful  ")
	main._save()
	check(Items.title(hat_) == "\"Old Faithful\"", "he may name what he wears")
	main._load()
	check(main.run.bag[0].get("called", "") == "Old Faithful", "and it keeps the name")
	hat_.r = 1
	check(hat_ not in main.poor(), "what has a name is not melted with the junk")
	main.christen(hat_, "")
	check(Items.title(hat_) == Items.all.helmet.name, "until he takes it away")
	# Creatures come in several coats, and every one of them can be built
	for beast_: String in Beast.COATS:
		for c_ in Beast.COATS[beast_].size():
			var b_ := Beast.new()
			main.things.add_child(b_)
			b_.build({"beast": beast_, "height": 1.0, "coat": c_})
			check(b_._body.get_child_count() > 0 and (Beast.COATS[beast_][c_][1] == "" or b_._body.get_child_count() > 2), "%s, coat %d" % [beast_, c_])
			b_.queue_free()
	# Rooms to win: learned from heroes, built in the two spare places
	quiet(3)
	main.start_night()
	main.run.map = main.maps[3].duplicate(true)
	main._clear()
	main.run.beat = {}
	main.run.digs = 0
	main.run.rooms = {"kitchen": 1, "nursery": 3}
	check(main.spares() == ["spare1", "spare2"] and main.sites() == Plan.FIRST, "four rooms, and two spare places with a path to them")
	check(not main.is_won("library") and main.to_win("library") == int(main.rooms.library.won.many) and not main.rebuild("spare1", "library"), "no library before he has beaten wizards")
	main.run.beat = {"wizard": 3, "sorcerer": 1, "bomber": 9, "cleric": 9}
	check(main.is_won("library") and main.is_won("alchemy") and not main.is_won("armory"), "four of them, of any kind")
	main.phase = "skill"
	check(not main.rebuild("spare1", "library"), "not after a night lost")
	main.phase = "dig"
	check("keg" not in main.unlocked(), "no kegs without an alchemy room")
	check(not main.rebuild("nursery", "library") and not main.rebuild("farm", "library"), "the first four rooms always stay")
	check(main.rebuild("spare1", "library") and main.run.rooms == {"kitchen": 1, "nursery": 3, "library": 1}, "the library goes into a spare place, and nothing is lost")
	check(main.digs_left() == 1, "it costs a digging")
	check("library" in main.house.looks_at and "nursery" in main.house.looks_at and main.spares() == ["spare2"], "and there it stands")
	check(not main.house.path(main.house.at(main.house.door_cell), main.house.looks_at.library).is_empty(), "one can walk in")
	check(not main.rebuild("spare2", "library"), "only once")
	main.run.rooms.library = 3
	check(main.rebuild("spare2", "alchemy") and main.run.rooms.alchemy == 1 and "keg" in main.unlocked() and main.spares().is_empty(), "the other one as well")
	check(not main.rebuild("library", "infirmary"), "nor without a digging left")
	main.run.digs = 0
	main._dig()
	var tiles_: Dictionary = main.ui.board.tiles
	check(tiles_.has("library") and tiles_.has("alchemy") and tiles_.values().all(func(b: Button) -> bool: return b.position.y + b.size.y <= main.ui.board.go.position.y and b.size.y >= 90.0), "six rooms on the page, and no tile under the big button")
	check(main.rebuild("library", "infirmary") and not main.run.rooms.has("library") and int(main.run.put_by.library) == 3 and main.is_won("library"), "a third one is swapped in, and the library waits")
	main._save()
	main.run = main.new_run()
	main._load()
	check("infirmary" in main.sites() and int(main.run.put_by.library) == 3, "and it is saved")
	main.phase = "dig"
	check(main.rebuild("infirmary", "library") and int(main.run.rooms.library) == 3 and not main.run.put_by.has("library") and int(main.run.put_by.infirmary) == 1, "back again, at the level it had")
	var kept_: Dictionary = main.run.duplicate(true)
	main._dig_house(main.maps[0])      # as it is right after "Go on": the title's house stands
	main.run.map = main.maps[1].duplicate(true)
	main.run.beat = {"cleric": 9}
	main.run.digs = 0
	main.phase = "dig"
	check(main.rebuild("spare1", "infirmary") and main._built != main.run.map, "his own house still has to be dug for the night")
	# A game saved before there were spare places: what had been pushed out comes back
	var older: Dictionary = main.maps[1].duplicate(true)
	var at_: Array = older.rooms.nursery
	older.rooms = {"kitchen": older.rooms.kitchen, "armory": older.rooms.farm, "workshop": older.rooms.workshop, "library": older.rooms.nursery}
	main.run.map = older
	main.run.rooms = {"kitchen": 2, "armory": 4, "library": 3}
	main.run.put_by = {}
	main._save()
	main.run = main.new_run()
	main._load()
	check(Plan.FIRST.all(func(r_: String) -> bool: return r_ in main.sites()) and int(main.run.rooms.farm) == 4 and int(main.run.rooms.nursery) == 3 and not main.run.rooms.has("workshop"), "an old game has its farm and its nursery back: %s" % main.run.rooms)
	check(int(main.run.rooms.armory) == 4 and int(main.run.rooms.library) == 3 and main.spares().is_empty() and int(main.run.map.rooms.nursery[0]) == int(at_[0]), "and what he won stands in the two new places")
	check(Plan.from_map(main.run.map).dug.size() == Plan.from_map(older).dug.size(), "not one square of his path is changed")
	var lasts_ := func() -> String: return str(Plan.from_map(main.run.map).rooms) + str(main.run.rooms.size()) + str(main.run.put_by)
	main._save()      # numbers come back from a file as 3.0
	main._load()
	var once: String = lasts_.call()
	main._save()
	main._load()
	check(lasts_.call() == once, "and that happens only once: %s, %s" % [once, lasts_.call()])
	older.rooms = {"alchemy": older.rooms.kitchen, "armory": older.rooms.armory, "infirmary": older.rooms.workshop, "library": older.rooms.library}
	main.run.map = older
	main.run.rooms = {"alchemy": 1, "armory": 2, "infirmary": 3, "library": 4}
	main._spare_places()
	check(main.sites().size() == 6 and main.run.put_by.size() == 2 and main.run.rooms.size() == 6, "all four pushed out: all four back, two stand, two wait: %s, %s" % [main.run.rooms, main.run.put_by])
	main.run.rooms = {"infirmary": 2}
	check(main.healing() > 0.0, "a healing room heals, with no mushrooms at all")
	main.run.rooms = {}
	check(main.healing() == 0.0, "and without either he does not heal")
	main.run = kept_
	main._built = {}
	main.start_night()
	main._clear()
	main.phase = "raid"
	main._party_wait = 999.0
	var near_: Array = []
	for i in 3:
		var foe_: Hero = main.enter("fighter", "rookie")
		foe_.position = main.house.standing(main.house.loot_at + Vector3(0.3 * i, 0, -2.5))
		foe_.set_physics_process(false)
		near_.append(foe_)
	main.powers._bang(near_[1].position)
	check(near_.all(func(f_: Hero) -> bool: return f_.health < f_.health_full), "a bomb gets everybody around it")
	# One that hits the wall beside him still goes off in the hall, and no bomb goes off twice
	var wall_: Array = []
	for z_ in range(2, 40):
		for x_ in range(1, 20):
			if wall_.is_empty() and main.house.can_place(Vector2i(x_, z_)) and main.house.can_place(Vector2i(x_, z_ + 1)) and main.house.grid.is_in_boundsv(Vector2i(x_ + 1, z_)) and main.house.grid.is_point_solid(Vector2i(x_ + 1, z_)):
				wall_ = [main.house.at(Vector2i(x_, z_))]
	main.powers._rock(wall_[0], Vector3.RIGHT, null, false, true)
	await process_frame
	for foe_: Hero in near_:
		foe_.health = foe_.health_full
		foe_.position = wall_[0] + Vector3(0, 0, 0.9)
	for r_: Node in main.things.get_children():
		while r_ is Rock and not r_.is_queued_for_deletion():
			r_._physics_process(1.0 / 60.0)
	check(near_[0].health < near_[0].health_full, "a bomb against the wall hurts who stands beside it")
	main.run.paths.rock = 9
	main.powers._rock(wall_[0], Vector3.RIGHT, null, false, true)
	await process_frame
	for r_: Node in main.things.get_children():
		if r_ is Rock and r_.looks.get("shape", "") == "bomb":
			check(r_.through == 0, "a bomb stops at the first one it hits")
			r_.free()
	main.run.paths.rock = 0
	for foe_: Hero in near_:
		foe_.position = main.house.standing(main.house.loot_at + Vector3(0.3, 0, -2.5))
	# Every eighth rock is one
	var bombs_ := 0
	main.powers._throws = 0
	for i in 16:
		main.powers.throw_rock(main.nilbog.position, Vector3.FORWARD)
	await process_frame
	for r_: Node in main.things.get_children():
		bombs_ += int(r_ is Rock and r_.looks.get("shape", "") == "bomb")
	check(bombs_ == 2, "two bombs in sixteen rocks: %d" % bombs_)
	for id: String in main.rooms:      # curious heroes, in every room there is
		var nosy: Hero = main.enter("fighter", "rookie")
		nosy.health = nosy.health_full * 0.5
		nosy.morale = nosy.morale_full * 0.5
		main._on_snooped(nosy, id)
		check(nosy.is_up() and (id in ["farm", "workshop", "nursery"] or nosy.health != nosy.health_full * 0.5 or nosy.morale != nosy.morale_full * 0.5), "something happens to whoever looks around in the %s" % id)
	check(Screen._unsaid("\"Ha,\" says Nilbog. \"So.\"", "Nilbog") == "\"Ha. So.\"" and Screen._unsaid("\"Glowing?\" says Nilbog.", "Nilbog") == "\"Glowing?\"" and Screen._unsaid("\"No,\" says Nilbog.", "Henrietta") == "\"No,\" says Nilbog.", "his name is not said twice")
	for id: String in main.trips:
		check(ResourceLoader.exists("res://textures/things/%s.png" % id), "a picture of %s" % id)
	quiet(5)
	var close_: Array[Hero] = [main.enter("fighter", "rookie"), main.enter("fighter", "rookie")]
	for h_: Hero in close_:
		h_.position = Vector3(6, 0, 4)
	main.phase = "raid"
	for i in 12:
		main._untangle(1.0)
	check(absf(close_[0]._name.position.y - close_[1]._name.position.y) > 0.25, "two names do not stand on top of each other")
	# Nilbog's side has its races too
	quiet(4)
	main.run.hired = {"cousin": 4, "mending": 1}
	main.run.rooms = {"workshop": 2}
	main.run.jobs = {"mender": 1}
	main._clear()
	check(main.cousins.size() == 3 and main.cousins[1].kin == "hobgoblin" and main.cousins[0].kin == "goblin" and main.menders.size() == 1 and main.menders[0].of == main.kin.gremlin, "a goblin, a hobgoblin, a gremlin to mend")
	var big_: Cousin = main.cousins[1]
	check(big_.health == big_.full and big_.full > main.cousins[0].full * 1.5, "the hobgoblin stands longer")
	var poor_h: Hero = main.enter("fighter", "rookie")
	poor_h.position = Vector3(6, 0, 4)
	poor_h.go(main.house.loot_at)
	var at_h: Vector3 = poor_h.position
	main.cousins[0].struck.emit(poor_h)
	check(poor_h.position == at_h, "a goblin only hits him")
	poor_h.stun(5.0)
	big_.struck.emit(poor_h)
	await ticks(20)
	check(poor_h.position.distance_to(at_h) > 0.3, "a hobgoblin moves him")
	main.run.hired = {}
	main.run.jobs = {}
	# What the review of 0.20.0 found, each with its own fault
	quiet(8)
	main.start_night()
	main.start_prep()
	main.start_raid()
	check(main._keg_wait > 0.0, "the keg burns on the king's night")
	main._raid(0.02)
	main._raid(0.02)
	check(main.heroes.is_empty() and main._file.is_empty(), "and nobody comes in before it has gone off")
	quiet(3)
	main.start_night()
	main.start_prep()
	main.start_raid()
	var lid_: Dictionary = main.own("helmet")
	main.wear(lid_)
	var taker_: Hero = main.enter("fighter", "rookie")
	taker_.position = main.nilbog.position
	main._strip()
	check(lid_ not in main.run.bag and not taker_.booty.is_empty(), "somebody takes his hat")
	main._clear()
	check(main.run.bag.any(func(it: Dictionary) -> bool: return int(it.n) == int(lid_.n)), "the night is broken off: the hat is his again")
	# He gets away with it, and that very night the prize is another one for the same place
	main.run.night = 2
	main.run.bag = []
	main.run.worn = {}
	main.start_night()
	main.start_prep()
	main.start_raid()
	var slot_: String = main.gear[main.nights[2].gear].slot
	var same_: Array = main.gear.keys().filter(func(id: String) -> bool: return main.gear[id].slot == slot_ and id != main.nights[2].gear)
	var mine_: Dictionary = main.own(same_[0])
	main.wear(mine_)
	taker_ = main.enter("fighter", "rookie")
	taker_.position = main.nilbog.position
	main._strip()
	check(main.worn_in(slot_).is_empty(), "nothing left in that place")
	main._finish(true)
	check(main.run.step == "dig" and mine_ in main.run.bag and not main.worn_in(slot_).is_empty(), "the night ends all the same, and he has both")
	main._clear()
	main.run.hired = {}
	main.phase = "prep"
	main.scrap = 900
	main.run.scrap = 900
	main.eggs = 0
	main.run.eggs = 0
	for i in 6:
		main.swap_scrap()
	check(main.hire("cousin") and main.cousins.size() == 1, "a cousin out of scrap")
	main._clear()
	check(int(main.run.hired.get("cousin", 0)) == 0 and int(main.run.eggs) == 0 and main.scrap == 900, "broken off: no cousin, and the scrap is back")
	main.nilbog.against = [[Vector3.RIGHT, 0.2, null]]
	main._clear()
	check(main.nilbog.against.is_empty(), "nobody leans on him in an empty house")
	var spot_: Vector2i = main.house.cell(main._hall()[10])
	var old_trap: Trap = main._add_trap("spikes", spot_)
	main.run.paths = {"hex": 8}
	main._dress()
	check(old_trap.magic == main.trap_magic() and old_trap.magic == 8, "traps that stand already learn with him")
	main.run.paths = {}
	main._dress()
	check(old_trap.magic == 0, "and forget with him")
	main.run.rooms = {"workshop": 6}
	check(main.sale(old_trap) <= int(main.price("spikes")[1]), "nobody gets rich by selling a trap again")
	main.run.traps = [["spikes", 3, 3, ["brutal", "hidden"], "set", "", 0, 0, 45, false]]
	main.run.scrap = 10
	main.run.rooms = {}
	main._retire()
	check(int(main.run.scrap) == 55 and main.run.traps[0][3].is_empty(), "old improvements are paid back")
	main._retire()
	check(int(main.run.scrap) == 55, "once")
	main._save()
	var file_: Dictionary = main.read_json(main.save_path)
	file_.run.erase("metal")
	file_.run.merge({"iron": 12, "steel": 6, "moonsilver": 3})
	var to_ := FileAccess.open(main.save_path, FileAccess.WRITE)
	to_.store_string(JSON.stringify(file_))
	to_.close()
	main._load()
	check(int(main.run.metal) == 12 + 18 + 24, "the three old metals become one")
	# Henrietta's book: what they leave behind, each thing once
	quiet(3)
	for cls_: String in main.heroes_data:
		check(main.heroes_data[cls_].has("beast") or cls_ in main.found_things.things, "the book knows what a %s loses" % cls_)
	main.run.book = []
	for i in 5:
		var lost_: Hero = main.enter("fighter", "rookie")
		lost_.hurt(9999.0, 0.0)
	check(main.run.book.size() == main.found_things.things.fighter.size(), "three things from fighters, and none of them twice")
	main._save()
	main.run.book = []
	main._load()
	check(main.run.book.size() == 3, "the book is saved")
	main._book(main.title)
	check(main.ui.card_open() and "3 found, 0 returned" in main.ui._body.text, "and can be read")
	main.ui.close()
	# A power needs the stat that belongs to it; the first of each path is free
	main.tuning.power_stat = 1
	main.run.paths = {"pan": 9, "rock": 9, "hex": 9}
	main.run.stats = {}
	for path_: String in main.paths:
		check(main.powers.has(path_, 1) and not main.powers.has(path_, 3), "%s: the first power is free, the next needs its stat" % path_)
		main.run.stats[main.powers.STAT[path_]] = 1
		check(main.powers.has(path_, 3) and not main.powers.has(path_, 5), "one point opens the next")
	main.tuning.power_stat = 0
	main.run.stats = {}
	main.run.paths = {}
	# Points to spend: a sign that flashes beside the C, until they are spent
	quiet(4)
	main.run.taught = true
	await ticks(3)
	check(not main.ui.hotkeys._sign.visible, "nothing to spend, no sign")
	main.run.xp = 400.0
	await ticks(3)
	check(main.ui.hotkeys._sign.visible and main.ui.hotkeys._due > 0, "points to spend: the sign is there, %d" % main.ui.hotkeys._due)
	main.ui.hotkeys.wanted.emit()
	await process_frame
	check(main.ui.get_children().any(func(c: Node) -> bool: return c is Sheet), "a click on it opens the skills")
	for c: Node in main.ui.get_children():
		if c is Sheet:
			c.queue_free()
	paused = false
	# The mender
	quiet(3)
	main.run.hired = {"cousin": 1, "mending": 1}
	main.run.jobs = {"mender": 1}
	main._clear()
	main.phase = "raid"
	main._parties = [[["fighter", "rookie"]]]
	main._party_wait = 999.0
	check(main.menders.size() == 1, "a mender comes to work")
	main.nilbog.full = 9999.0   # somebody may come early: that is not what this is about
	main.nilbog.health = 9999.0
	var t: Trap = main._add_trap("spikes", main.house.cell(main.menders[0].post + Vector3(2, 0, 0)) if main.is_free(main.house.cell(main.menders[0].post + Vector3(2, 0, 0))) else main.house.cell(main.house.routes[0][6]))
	t.spoil("broken")
	var purse: int = main.scrap
	await ticks(60)
	check(t.state == "broken", "it takes him a while")
	await ticks(900)
	check(t.state == "set" and main.scrap == purse, "then it works again, and costs nothing: %s, %d of %d, trap at %s, he at %s" % [t.state, main.scrap, purse, t.position, main.menders[0].position])
	# The saw blade: everybody in a row
	quiet(7)
	var gun: Trap = main._add_trap("saw", Vector2i(0, 4), Vector2i(1, 0))
	var row := []
	for i in 3:
		h = main.enter("fighter", "rookie")
		plant(h)
		h.stun(99.0)
		h.position = Vector3(2.0 + i * 1.3, 0, 4)
		row.append(h)
	main.nilbog.position = Vector3(19, 0, 1)
	main.auto = false
	await ticks(60)
	check(row.all(func(x: Hero) -> bool: return x.health < x.health_full) and gun.wait > 0.0, "one blade, three heroes")
	main.sell(Vector2i(0, 4))
	main.auto = true
	# The red beard is a thing to wear now
	quiet(0)
	main.run.worn = {}
	main._dress()
	check(not main.nilbog.doll.worn().has("gear_redbeard"), "he has no beard of his own")
	main.wear(main.own("redbeard", 4))
	check(main.nilbog.doll.worn().has("gear_redbeard"), "but he can put one on")
	# Walls, with a real mouse, wherever on the wall one points
	main.run = main.new_run()
	main.run.night = 7
	main.start_night()
	await ticks(3)
	main.start_prep()
	main.scrap = 9999
	var way: PackedVector3Array = main.house.routes[0]
	main.nilbog.position = main.house.at(main.house.cell(way[way.size() / 3]))
	await ticks(40)
	main.choose("saw")
	var tried := 0
	var hung := 0
	for c: Vector2i in walls_near(3.5):
		for high in [0.5, 1.9]:
			if main.traps.has(c) or not main.house.can_hang(c, Vector2i(1, 0)):
				continue
			var p: Vector3 = main.house.at(c) + Vector3(0.5, high, 0)
			var m: Vector2 = main.camera.unproject_position(p)
			if not root.get_visible_rect().has_point(m):
				continue
			tried += 1
			click(m)
			await ticks(2)
			unclick(m)
			await ticks(2)
			hung += int(main.traps.has(c))
			if main.ui.menu_open():
				main._close_menu()
			main.sell(c)
	check(tried >= 4 and hung >= tried - 1, "pointed at high or low, it hangs there: %d of %d" % [hung, tried])
	# Murphy on the page: straight to the first night, not onto a road where nobody walks
	var run_was: Dictionary = main.run
	var murphy_was: Murphy = main.murphy
	main.murphy = Murphy.new()
	main.new_game({}, {}, true)
	check(main.phase != "road" and main.road == null, "she starts with night 1")
	main.murphy.free()
	main.murphy = murphy_was
	main.run = run_was

func click(at: Vector2) -> void:
	var k := root.size.x / root.get_visible_rect().size.x
	var move := InputEventMouseMotion.new()
	move.position = at * k
	root.push_input(move)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = at * k
	root.push_input(e)

func unclick(at: Vector2) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = at * root.size.x / root.get_visible_rect().size.x
	root.push_input(e)

## Somebody who stays where he is, but is wide awake.
func plant(h: Hero) -> void:
	h.data = h.data.duplicate()
	h.data.speed = 0.0

func hand(button: int, squares: Array) -> void:
	var m: Mapper = main.mapper
	for i in squares.size():
		var e: InputEvent
		if i == 0:
			e = InputEventMouseButton.new()
			e.button_index = button
			e.pressed = true
		else:
			e = InputEventMouseMotion.new()
		e.position = m._at(squares[i]) + Vector2(5, 5)
		m._hand(e)
	var up := InputEventMouseButton.new()
	up.button_index = button
	up.pressed = false
	m._hand(up)

## The house he draws himself, the pan that gets better, and what he starts with.
func _four() -> void:
	main._draw_map()
	var m: Mapper = main.mapper
	check(main.phase == "map" and m.plan.dug.is_empty() and m.trouble() != "", "he starts with plain earth")
	m.accept()
	check(main.phase == "map", "and cannot move into that")
	hand(MOUSE_BUTTON_LEFT, [Vector2i(4, 2), Vector2i(10, 2)])
	check(m.plan.dug.size() == 27, "the spade is three wide, %d" % m.plan.dug.size())
	m.undo()
	m.wide = false
	hand(MOUSE_BUTTON_LEFT, [Vector2i(1, 1), Vector2i(10, 1)])
	check(m.plan.dug.size() == 10, "a quick hand digs every square between")
	hand(MOUSE_BUTTON_RIGHT, [Vector2i(9, 1), Vector2i(10, 1)])
	check(m.plan.dug.size() == 8, "the other button fills in")
	m.undo()
	check(m.plan.dug.size() == 10, "undo")
	hand(MOUSE_BUTTON_LEFT, [Vector2i(0, 5), Vector2i(0, 12)])
	check(m.plan.dug.size() == 10, "the edge stays")
	var was: Vector2i = m.plan.hoard
	hand(MOUSE_BUTTON_LEFT, [was, Vector2i(21, 9)])
	check(m.plan.hoard == Vector2i(21, 9), "the hoard goes where he drags it")
	hand(MOUSE_BUTTON_LEFT, [Vector2i(2, -2), Vector2i(7, -2)])
	check(m.plan.rooms.kitchen[0] == 1, "no room on top of another")
	hand(MOUSE_BUTTON_LEFT, [Vector2i(2, -2), Vector2i(4, 7)])
	check(m.plan.rooms.kitchen[0] == 3 and m.plan.rooms.kitchen[1] == 9, "a room goes along with the hand")
	hand(MOUSE_BUTTON_LEFT, [Vector2i(4, 5), Vector2i(4, 5)])
	check(not m.plan.dug.has(Vector2i(2, 7)) and not m.plan.can_dig(Vector2i(2, 7)), "its walls stay earth")
	var short := Plan.blank([])
	short.hoard = Vector2i(5, 1)
	for x in range(1, 5):
		short.dug[Vector2i(x, 1)] = true
	check(short.problem(main.rooms, 124).begins_with("Too short"), "no doorstep hoard")
	var snake := Plan.blank([])
	snake.hoard = Vector2i(21, 11)
	for z in range(1, 11, 2):
		for x in range(1, 23):
			snake.dug[Vector2i(x, z)] = true
		snake.dug[Vector2i(22 if z % 4 == 1 else 1, z + 1)] = true
	check(snake.problem(main.rooms, 400).begins_with("Too long") and snake.problem(main.rooms, 30).begins_with("Too much"), "no endless maze")
	var cut := Plan.from_map(main.maps[0])
	for x in range(6, 20):
		cut.dug.erase(Vector2i(x, 1))
	check(cut.problem(main.rooms, 124) != "", "a room nobody can reach will not do")
	for i in main.maps.size():
		var ready := Plan.from_map(main.maps[i])
		check(ready.problem(main.rooms, Plan.SQUARES) == "", "%s will do" % main.maps[i].name)
		check(JSON.stringify(Plan.from_map(JSON.parse_string(JSON.stringify(ready.to_map()))).to_map()) == JSON.stringify(ready.to_map()), "and can be saved")
	# The front door goes into any side of the house, three or five wide
	for spot: Array in [[Vector2i(3, 9), 5, Vector2i(-1, 0)], [Vector2i(30, 4), 3, Vector2i(1, 0)], [Vector2i(15, -4), 5, Vector2i(0, -1)], [Vector2i(4, 16), 5, Vector2i(0, 1)]]:
		var moved := Plan.from_map(main.maps[2])
		moved.put_door(spot[0], spot[1])
		for c in moved.doors():
			moved.dug[c - spot[2]] = true
		var h := House.new()
		h.build(moved.to_map())
		check(h.way_out == spot[2] and moved.doors().size() == spot[1] and Plan.from_map(moved.to_map()).door == moved.door and h._cave._solid(h.door_cell.x + spot[2].x, h.door_cell.y + spot[2].y) == 0.0 and h._cave._solid(h.door_cell.x + 4 * spot[2].y + spot[2].x, h.door_cell.y + 4 * spot[2].x + spot[2].y) == 1.0, "the front door can be in the side towards %s, and the way out with it" % spot[2])
		h.free()
	check(Plan.routes(Plan.from_map(main.maps[2]).grid(), Plan.from_map(main.maps[2]).door, Plan.from_map(main.maps[2]).middle()).size() == 2, "two ways around the ring")
	# Twenty houses by chance, every one of them lived in
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var shapes := {}
	for i in 20:
		var p := Plan.random(Plan.FIRST, main.rooms, rng)
		check(p != null and p.problem(main.rooms, Plan.SQUARES) == "", "house %d will do" % i)
		shapes[str(p.to_map().rows)] = true
		if i >= 5:
			continue
		main.run = main.new_run()
		main.run.map = p.to_map()
		main.run.rooms = {"kitchen": 1, "farm": 1, "workshop": 1, "nursery": 2}
		for id: String in main.gear.keys().slice(0, 12):
			main.own(id)
		main._clear()
		var h: House = main.house
		var spots: Array = [main.nilbog.position, h._eggs.position] + h.looks_at.values()
		check(spots.all(func(at: Vector3) -> bool: return h.tile(h.cell(at)) in [".", "L"]), "house %d: nobody stands in the earth" % i)
		check(h.looks_at.size() == 4 and h.looks_at.values().all(func(at: Vector3) -> bool: return not h.path(h.at(h.door_cell), at).is_empty()), "house %d: all rooms can be walked into" % i)
		check(h.hoard_size == 3 and h._hall.all(func(c: Vector2i) -> bool: return h.tile(c) in ["#", "F"] and h.room_at(c) == ""), "house %d: the hoard grows into earth only" % i)
		var open := 0
		for x in range(0, 26):
			for z in range(-5, 13):
				var c := Vector2i(x, z)
				open += int(h._earth.has(c) and h._earth[c].disabled != (not h.grid.is_point_solid(c)))
		check(open == 0, "house %d: he runs into earth and nothing else" % i)
	check(shapes.size() == 20, "and no two alike")
	# Both ways in are used
	main.run = main.new_run()
	main.run.map = main.maps[2]
	main._clear()
	var low := 0
	for i in 40:
		var h: Hero = main.enter("fighter", "rookie")
		low += int(h._stops.any(func(s: Array) -> bool: return s[0].z > 6.0))
		main.heroes.erase(h)
		h.queue_free()
	check(low > 8 and low < 32, "%d of 40 take the other way" % low)
	# Moving in, and digging further between two nights
	main._draw_map()
	for how_hard_: String in ["Easy", "Normal", "Hard", "Brutal"]:
		var clock_ := Time.get_ticks_msec()
		for i in 5:
			main.mapper.by_chance(how_hard_)
			check(Plan.word(main.mapper.plan.rated()) == how_hard_ and main.mapper.trouble() == "", "a house dug to order: %s" % how_hard_)
		print("  %s: %d ms a house" % [how_hard_, (Time.get_ticks_msec() - clock_) / 5])
	await ticks(3)
	var page_: Node = main.mapper._go      # a window without a screen is as high as it likes: so how high is the page itself
	while not page_.get_parent() is CenterContainer:
		page_ = page_.get_parent()
	var high_: float = (page_ as Control).get_combined_minimum_size().y
	check(high_ > 300.0 and high_ <= 720.0, "the whole page fits on the screen, with the button to move in: %.0f of 720" % high_)
	check([1, 2, 3, 4, 5].map(Plan.word) == ["Easy", "Easy", "Normal", "Hard", "Brutal"], "a word for the skulls")
	main.mapper.by_chance()
	check(main.mapper.plan.rooms.keys() == Plan.FIRST + Plan.SPARES and Plan.SPARES.all(main.mapper.plan.reaches), "a house by chance has the first four rooms and two spare places, with a path to each")
	main.mapper.use(Plan.from_map(main.maps[1]))
	main.mapper.accept()
	check(main.phase == "road", "first of all, the road")
	main._road_done()
	await process_frame
	check(main.phase == "card" and main.run.map.rooms.workshop[1] == 9 and main.house.plots.workshop[1] == 9, "he moves in")
	check(main.scrap == int(main.tuning.start_scrap) and main.mushrooms == 3 and main.eggs == 1, "with something in his pockets")
	check(main.run.hired == {"cousin": 1} and is_equal_approx(main.house_pays(), 1.0), "the long way is easy, and has a cousin in it")
	for made: Dictionary in main.ready_made():
		var big := Plan.from_map(made)
		var goes: Array = Plan.routes(big.grid(), big.door, big.middle())
		check(big.problem(main.rooms, Plan.SQUARES) == "" and big.dug.size() >= 170 and goes[0].size() >= 35 and big.behind() >= 15 and Plan.SPARES.all(func(r_: String) -> bool: return big.rooms.has(r_) and big.reaches(r_)), "%s is roomy: %d squares, %d steps, %d for the hoard %s" % [made.name, big.dug.size(), goes[0].size(), big.behind(), big.problem(main.rooms, Plan.SQUARES)])
	check(main.ready_made().size() == 3, "three houses to choose from")
	var tells := Mapper.new()
	tells.plan = Plan.from_map(main.ready_made()[1])
	tells.names = main.rooms
	var heard := {}
	for z in range(-6, 17):
		for x in 32:
			heard[tells.about(Vector2i(x, z))] = true
	check(heard.size() == 10 and not heard.has(""), "everything on the map says what it is for, %d things" % heard.size())
	tells.free()
	# Each house has its own gift, and a hard one pays more
	main.new_game(main.maps[0])
	check(int(main.run.rooms.get("kitchen", 0)) == 1 and main.run.hired.is_empty(), "the old house has a kitchen")
	main.new_game({})
	var dear: Array = [main.price("spikes")[1], int(main.house_pays() * 1000)]
	main.new_game(main.maps[2])
	var cheap: int = main.price("spikes")[1]
	check(cheap < dear[0] and main.house_pays() > 1.1 and main.house_pays() <= 1.3, "the ring is cheap and pays well: %d for %d, %.3f" % [cheap, dear[0], main.house_pays()])
	main.ui.close()
	main.start_prep()
	main.scrap = 500
	var purse: int = main.scrap
	for n in 5:
		var spot := Vector2i(6, 1)
		main.choose("spikes")
		main.place("spikes", spot)
		if not main.traps.has(spot):
			check(false, "a trap in the ring")
			break
		main.scrap += main.sale(main.traps[spot])
		main.traps[spot].free()
		main.traps.erase(spot)
	check(main.scrap <= purse, "nobody gets rich by buying and selling, %d" % (main.scrap - purse))
	var hard := Plan.from_map(main.maps[2])
	hard.put_door(hard.door, 5)
	check(hard.skulls(Plan.routes(hard.grid(), hard.door, hard.middle())) > hard.skulls([Plan.routes(hard.grid(), hard.door, hard.middle())[0]]), "more ways in, more skulls")
	check(hard.copy().gift == "cheap" and Plan.blank(["kitchen"]).gift == "purse", "the gift stays with the house")
	main.new_game(main.maps[1])
	main.ui.close()
	main.start_prep()
	main.scrap = 500
	main.mushrooms = 5
	main.run.rooms = {"farm": 1}
	check(main.place("spikes", Vector2i(10, 1)) and main.place("spikes", Vector2i(12, 2)) and main.place("spores", Vector2i(14, 2)), "traps in the new house")
	main._keep()
	main.run.scrap = 50
	main.run.mushrooms = 0
	main.run.rooms = {"kitchen": 1}
	main._save()
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(main.save_path))
	check(Plan.from_map(saved.run.map).dug.size() == Plan.from_map(main.maps[1]).dug.size(), "the map is in the save")
	main.run = saved.run
	main._dig()
	main.redraw_house()
	await process_frame
	var table: Mapper = main.mapper
	table.wide = 0
	check(table.late and table.most == Plan.SQUARES + int(main.tuning.squares_each_night), "six more squares after a night")
	hand(MOUSE_BUTTON_LEFT, [Vector2i(4, -2), Vector2i(5, 12)])
	check(int(table.plan.rooms.kitchen[0]) == 3, "a dug room stays where it is")
	hand(MOUSE_BUTTON_LEFT, [table.plan.hoard, Vector2i(5, 12)])
	check(table.plan.hoard == Vector2i(1, 8), "and so does the hoard")
	hand(MOUSE_BUTTON_RIGHT, [Vector2i(12, 2), Vector2i(14, 2)])
	table.accept()
	await process_frame
	check(main.phase == "dig" and main.mapper == null and main.run.traps.size() == 1 and main.run.patches.is_empty(), "back to the shovel")
	check(int(main.run.scrap) == 50 + 20 and int(main.run.mushrooms) == 1, "what was filled in is paid back, %d" % int(main.run.scrap))
	main.start_night()
	check(main.traps.has(Vector2i(10, 1)) and main.house.tile(Vector2i(12, 2)) == "#", "and the earth is back")
	main.title()
	check(main.house.cell(main.house.loot_at) != Vector2i(2, 9) and main.run.traps.size() == 1 and not main.traps.has(Vector2i(10, 1)), "the old house behind the title, and his own traps are safe")
	# The pan
	quiet(0)
	check(main.pan_rank() == 0 and main.pans[0].name.begins_with("Rusty") and main.pans[-1].name.begins_with("Mythical"), "rust first, myth last")
	for i in range(1, main.pans.size()):
		check(main.pans[i].points > main.pans[i - 1].points and main.pans[i].damage > main.pans[i - 1].damage, "%s is better" % main.pans[i].name)
	var hurt := []
	for uses in [0, 99]:
		quiet(0)
		main.run.pan = uses
		main.run.paths = {"pan": 9 if uses > 0 else 0}
		var h: Hero = main.enter("knight", "rookie")
		h.position = main.nilbog.position + Vector3(0.8, 0, 0)
		var full: float = h.health
		main._on_swung(main.nilbog.position, Vector3.RIGHT)
		hurt.append(full - h.health)
		check(main.run.pan == uses + 1, "a blow that lands counts")
	check(hurt[1] / hurt[0] >= 4.0, "the mythical one hits four times as hard, %.2f" % (hurt[1] / hurt[0]))
	main._on_swung(Vector3(3, 0, 5), Vector3.LEFT)
	check(main.run.pan == 100, "thin air does not")
	quiet(0)
	main.run.paths = {}
	main.run.ways = {}
	main.run.xp = 99999.0
	main._dress()
	check(main.pan_rank() == 0 and main.ways_open() == 0, "rust to begin with")
	main.learn("pan")
	check(main.pan_rank() == 1 and main.nilbog.doll._pan.get_meta("model") == main.pans[1].model and main.ways_open() == 1, "a point, and there is a better pan in his hands, and a way to choose")
	var soft: float = main.more("pan_damage")
	main.choose_way("pan", 1, "heavy")
	check(is_equal_approx(main.more("pan_damage"), soft + 0.1) and main.ways_open() == 0, "heavy: harder blows")
	main.choose_way("pan", 3, "heavy")
	check(main.way_at("pan", 3) == "", "not before he is there")
	main.learn("pan")
	main.learn("pan")
	main.choose_way("pan", 3, "light")
	check(main.pan_rank() == 3 and is_equal_approx(main.nilbog.quick, 1.08), "quick: faster")
	main.phase = "skill"
	check(main.take_back("paths", "pan") and main.pan_rank() == 2 and main.way_at("pan", 3) == "" and is_equal_approx(main.nilbog.quick, 1.0), "the point back, and the way with it")
	main.learn("rock")
	check(main.rock_rank() == 1, "rocks get better with their points")
	check(main.nilbog.doll._wisps == 0, "no magic, no light round him")
	for n in 3:
		main.learn("hex")
	check(main.nilbog.doll._wisps == 3 and main.nilbog.doll._aura.multimesh.instance_count == 27, "three points of magic, three wisps")
	main.run.paths = {"pan": 1}
	check(main.pan_rank() == 1, "points taken back: so is the rank")
	# Magic in his hands
	main.run.paths = {"hex": 1}
	check(main.element() == "" and main.elements().is_empty(), "stink is not for the hands")
	main.run.paths = {"hex": 5, "pan": 4}
	check(main.elements() == ["poison", "evil", "fire", "ice"] and main.element() == "ice", "the newest is in them: %s" % [main.elements()])
	main.pick_element("fire")
	check(main.element() == "fire" and main.nilbog.doll._pan.get_meta("magic") == "fire", "he picks fire, and the pan burns")
	main.start_night()
	main.start_prep()
	main.start_raid()
	main._parties = [[["fighter", "rookie"]]]
	main._party_wait = 9999.0
	var hot: Hero = main.enter("fighter", "rookie")
	var kinds_ := {}
	hot.health = 900.0
	hot.ached.connect(func(_n: float, kind: String, _m: float) -> void: kinds_[kind] = true)
	main.nilbog.position = Vector3(3, 0, 2)
	hot.position = Vector3(3.8, 0, 2)
	hot.set_physics_process(false)
	await ticks(2)
	hot.position = Vector3(3.8, 0, 2)
	main._on_swung(main.nilbog.position, Vector3.RIGHT)
	check(kinds_.has("blunt") and kinds_.has("fire"), "a blow hurts twice: %s" % [kinds_.keys()])
	kinds_.clear()
	main.powers.throw_rock(main.nilbog.position, Vector3.RIGHT)
	await ticks(20)
	check(kinds_.has("fire"), "and so does a rock: %s" % [kinds_.keys()])
	# The fog stays on his side of the wall
	main.powers.cloud_wait = 0.0
	check(main.powers.cloud(), "the cloud")
	var fog_: Dictionary = main.powers._clouds[-1]
	check(Array(fog_.node.emission_points).all(func(p_: Vector3) -> bool: return main.house.sees(main.nilbog.position, main.nilbog.position + p_.slide(Vector3.UP))), "no fog behind a wall")
	check(fog_.left > 8.0 and fog_.size < 2.1, "close by, and it lingers")
	# A new level stops everything
	main.level_stops = true
	main.nilbog.health = main.nilbog.full
	main.powers.gain(2000.0 * main.powers.earned())
	for i in 90:
		await process_frame
	var bawk_: Array = main.ui.get_children().filter(func(c: Node) -> bool: return c is Bawk and not c.is_queued_for_deletion())
	check(paused and bawk_.size() == 1, "the first level: the game stands still, and Henrietta fills the screen")
	if bawk_.size() == 1:
		bawk_[0].go_on.emit()
	await process_frame
	var pages_: Array = main.ui.get_children().filter(func(c: Node) -> bool: return c is Sheet and not c.is_queued_for_deletion())
	check(pages_.size() == 1 and pages_[0].page == "stats" and pages_[0].shout != "" and pages_[0]._owes(), "then the page to spend it")
	if pages_.size() == 1:
		var sheet_: Sheet = pages_[0]
		var key_ := InputEventAction.new()
		key_.action = "pause"
		key_.pressed = true
		sheet_._unhandled_input(key_)
		await process_frame
		check(paused and is_instance_valid(sheet_), "he may not leave before all is spent")
		main.share_stats()
		sheet_.refresh("stat x")
		check(sheet_.page == "skills" or main.powers.open() == 0, "stats spent: on to the skills")
		for i in 40:
			for path_: String in main.paths:
				if main.powers.open() > 0:
					main.learn(path_)
		sheet_.refresh()
		check(not sheet_._owes() or main.powers.open() > 0, "all spent: now he may go")
		sheet_.left.emit()
	await process_frame
	check(not paused, "and on it goes")
	main.powers.gain(4000.0 * main.powers.earned())
	for i in 90:
		await process_frame
	check(not paused, "the next level does not stop him: the golden star says it")
	paused = false
	main.level_stops = false

## What he wears: rarity, sets, the bag; then the undead, their armour, and traps made of bones.
func _five() -> void:
	quiet(0)
	main._clear()
	var poorest := Items.gives({"n": 1, "id": "pauldrons", "r": 0, "plus": {}})
	for r in range(1, 6):
		var it := Items.make(1, "pauldrons", r)
		check(Items.gives(it).health > poorest.health, "%s is better than the one before" % Items.ranks[r].name)
		poorest = Items.gives(it)
		check(it.plus.size() == [0, 0, 1, 2, 3, 3][r], "and does %d more things" % it.plus.size())
	check(Items.gives(Items.make(1, "pauldrons", 5)).get("thorns") == 3.0, "a legendary one has a power")
	var seen := {}
	var late := [0, 0]
	for i in 4000:
		seen[Items.roll(0, 0.0, 0.1)] = true
		late[0] += int(Items.roll(0, 0.0, 0.1) >= 3)
		late[1] += int(Items.roll(8, 0.0, 0.1) >= 3)
	check(seen.size() == 6 and late[1] > late[0] * 2, "all six turn up, and good ones more often later: %s" % [late])
	for id: String in main.gear:
		check(ResourceLoader.exists("res://textures/gear/%s.png" % id) and Items.SLOTS.has(main.gear[id].slot), "%s has a picture and a place" % id)
	for s: String in Items.sets:
		var places := {}
		for id: String in main.gear:
			if main.gear[id].get("set", "") == s:
				places[main.gear[id].slot] = true
		check(places.size() >= 3, "three pieces of the %s set can be worn together" % s)
	# Sets
	main.run.bag = []
	main.run.worn = {}
	var helmet: Dictionary = main.own("helmet")
	var alone: float = main.more("health")
	main.own("boots")
	check(is_equal_approx(main.more("health"), alone + 15.0) and main.more("pan_push") == 0.0, "two knightly things: more health")
	main.own("gauntlets")
	check(is_equal_approx(main.more("pan_push"), 0.8), "three: he hits them further")
	main.take_off("hands")
	check(main.more("pan_push") == 0.0 and main.spare().size() == 1, "off it comes, and the bonus with it")
	main.own("slippers")
	main.own("gloves")
	main.own("mask")
	check(Items.count(main.worn).get("rogue") == 2, "sets can be mixed")
	# Cheaper traps pay back only what was paid
	main.wear(main.run.bag.filter(func(it: Dictionary) -> bool: return it.id == "slippers")[0])
	check(is_equal_approx(main.more("cheaper"), 0.25), "three roguish things")
	main.phase = "prep"
	main.scrap = 200
	main.place("spikes", Vector2i(3, 3))
	check(main.scrap == 200 - 18, "traps are a tenth cheaper, %d" % main.scrap)
	main.sell(Vector2i(3, 3))
	check(main.scrap == 200, "and nobody gets rich by selling them, %d" % main.scrap)
	# The bag
	main.phase = "skill"
	main.run.metal = 0
	var junk: Dictionary = main.own("bucket", 0)
	var fine: Dictionary = main.own("pointy", 4)
	check(junk in main.spare() and main.poor().has(junk) and not main.poor().has(fine), "only the poor things are melted together")
	main.melt_poor()
	check(junk not in main.run.bag and fine in main.run.bag and helmet in main.run.bag and main.run.metal > 0 and main.run.scrap >= -1, "junk becomes iron, and what he wears is never melted")
	main.wear_best()
	check(main.worn_in("head") == fine, "the rarest hat goes on")
	var bag_open := [true]
	main.open_bag(func() -> void: bag_open[0] = false)
	var bag: Bag = main.ui.get_children().filter(func(n: Node) -> bool: return n is Bag)[0]
	bag._show(helmet, false)
	check("Put it on" in bag._about.get_parsed_text() and "Dwarf" not in bag._about.get_parsed_text(), "the bag says what would change")
	var rare: Dictionary = main.own("cape", 3)
	main.take_off("back")
	bag.refresh()
	bag._melt(rare)
	check(rare in main.run.bag, "a rare thing is not gone with one click")
	bag._show(fine, true)
	var said_ := "\n".join(bag._him._numbers.get_children().map(func(l: Label) -> String: return l.text))
	check("→" in said_, "and the numbers beside him show it: %s" % said_.replace("\n", " "))
	bag._melt(rare)
	check(rare not in main.run.bag, "with two it is")
	bag.left.emit()
	check(not bag_open[0], "and out again")
	main._save()
	var before: Array = main.run.bag.map(func(it: Dictionary) -> String: return it.id)
	var on: int = main.worn.size()
	main.run = main.new_run()
	main._load()
	main._dress()
	check(main.run.bag.map(func(it: Dictionary) -> String: return it.id) == before and main.worn.size() == on, "all of it is saved")
	# An older save
	var old: Dictionary = main.new_run()
	old.erase("bag")
	old.erase("worn")
	old.merge({"wardrobe": ["helmet", "boots"], "gear": {"head": "helmet"}})
	main.run = old
	main._save()
	main._load()
	check(main.run.bag.size() == 2 and main.worn_in("head").id == "helmet" and not main.run.has("wardrobe"), "an older game keeps its clothes")
	# Powers
	quiet(3)
	main.own("apron", 5)
	main.own("mitre")
	main.own("beads")
	main.nilbog.health = 5.0
	main.nilbog.hurt(50.0)
	await ticks(8)
	check(main.nilbog.up() and main.nilbog.health > 10.0, "three clerical things: straight back up")
	main.nilbog.hurt(500.0)
	await ticks(8)
	check(not main.nilbog.up(), "but only once a night")
	# The undead
	quiet(3)
	main.nilbog.rise()
	await ticks(8)
	main.bones = 999
	main.run.paths = {"hex": 5}
	main.run.graves = {"knight": 1, "rogue": 1}
	check(main.next_undead() in ["knight", "rogue"], "whoever lies there")
	main.raise_bones()
	main.raise_bones()
	check(main.run.graves.values().all(func(n: int) -> bool: return n == 0), "no bones of his are left over")
	for m in main.things.get_children():
		if m is Minion:
			m.health = 0.0
			m._rise = 1.0
			break
	await ticks(4)
	check(main.run.graves.values().reduce(func(a: int, b: int) -> int: return a + b, 0) == 1, "a fallen minion can be raised again")
	check(main.run.raised.get("knight") == 1 and main.run.raised.get("rogue") == 1 and main.things.get_children().filter(func(n: Node) -> bool: return n is Minion).size() == 1, "a knight and a rogue, back on their feet")
	for kind: String in main.undead:
		check(main.heroes_data.has(kind) and main.undead[kind].health > 0, "a bone %s" % kind)
		main.run.raised[kind] = 5
	main.run.raised.cleric = 4
	main.run.graves = {"fighter": 9, "cleric": 1}
	check(main.next_undead() == "cleric" and not main.run.bone_armour, "the one he still needs comes first")
	main.raise_bones()
	check(main.run.bone_armour and main.run.bag.filter(func(it: Dictionary) -> bool: return main.gear[it.id].from == "bone").size() == 5, "five of each: the bone armour")
	main.wear_best()
	check(Items.count(main.worn).get("bone") == 5 and main.minion_price() == int(main.tuning.minion_bones) - 2 and main.minions_most() == 6, "all five on: cheaper minions, and more of them")
	check(not main.spare().any(func(it: Dictionary) -> bool: return Items.melts_for(it) > 0 and main.gear[it.id].from == "bone"), "nobody melts that")
	var who: Hero = main.enter("knight", "rookie")
	var lay: int = int(main.run.graves.get("knight", 0))
	who.hurt(9999.0, 0.0, true)
	await ticks(3)
	check(int(main.run.graves.get("knight", 0)) == lay + 1, "a knight struck down leaves a knight's bones")
	# Traps made of bones
	quiet(6)
	main.scrap = 100
	main.bones = 2
	check(not main.place("boneshooter", Vector2i(0, 4), Vector2i(1, 0)), "no bones, no bone trap")
	main.bones = 10
	check(main.place("boneshooter", Vector2i(0, 4), Vector2i(1, 0)) and main.bones == 2, "the shooter hangs on a wall")
	who = main.enter("knight", "rookie")
	who.position = Vector3(3, 0, 4)
	who.stun(3.0)
	var full: float = who.health
	await ticks(50)
	check(who.health < full, "it shoots")
	main.sell(Vector2i(0, 4))
	check(main.bones == 10, "bones come back too, %d" % main.bones)
	check(main.bar().size() <= 5 and main.traps_data.size() == 17, "seventeen traps in five groups")
	main.nilbog.position = Vector3(19, 0, 1)
	await process_frame
	await process_frame
	check(main.ui._tools.get_combined_minimum_size().x * main.ui._tools.scale.x <= 1270.0 and main.ui._tools.scale.x > 0.85 and main.ui._tools.get_global_rect().position.x >= 0.0, "the whole bar fits on the screen: %s" % main.ui._tools.get_combined_minimum_size())
	# The camera goes round, and so does "up"
	main.turn_by(1.0, true)
	for i in 90:
		await process_frame
	check(is_equal_approx(snappedf(main._yaw, 0.01), snappedf(PI / 2, 0.01)) and is_equal_approx(main.nilbog.turn, main._yaw), "a step to the right: %.2f" % main._yaw)
	check(absf(main.camera.unproject_position(main.nilbog.position).x - main.get_viewport().get_visible_rect().size.x / 2.0) < 30.0, "he stays in the middle")
	main.turn_by(-1.0, true)

func walls_near(reach: float) -> Array:
	var list := []
	var m: Vector2i = main.house.cell(main.nilbog.position)
	for y in range(m.y - 4, m.y + 5):
		for x in range(m.x - 4, m.x + 5):
			if main.house.tile(Vector2i(x, y)) == "#" and main.house.at(Vector2i(x, y)).distance_to(main.nilbog.position) < reach:
				list.append(Vector2i(x, y))
	return list

## Kinds of damage, and everybody who came with them.
func _seven() -> void:
	var all: Dictionary = main.heroes_data
	var odd := []
	for id: String in all:
		var d: Dictionary = all[id]
		for k: String in d.get("resist", {}).keys() + [d.get("kind", "plain")] + d.get("bolts", []):
			if not main.damage.has(k):
				odd.append([id, k])
		for c: String in d.get("calls", {}).get("what", []):
			if not all.has(c):
				odd.append([id, c])
	for t: String in main.traps_data:
		if not main.damage.has(main.traps_data[t].get("kind", "plain")):
			odd.append(t)
	check(odd.is_empty(), "only kinds and creatures that exist %s" % [odd])
	check(main.damage.keys().all(func(k: String) -> bool: return k == "plain" or ResourceLoader.exists("res://textures/damage/%s.png" % k)), "every kind but the plain one has its picture")
	var come := {}
	for n: Dictionary in main.nights:
		for p: Array in n.parties:
			for h: Array in p:
				come[h[0]] = true
				for c: String in all[h[0]].get("calls", {}).get("what", []):
					come[c] = true
	check(all.keys().all(func(k: String) -> bool: return come.has(k) or k == "king" or all[k].has("epic")), "everybody comes some night: not %s" % [all.keys().filter(func(k: String) -> bool: return not come.has(k))])

	quiet(5)
	await ticks(5)
	var me: Nilbog = main.nilbog
	me.position = main.house.at(Vector2i(20, 2))
	var there := Vector3(4, 0, 4)
	var put := func(cls: String, at := there) -> Hero:
		var h: Hero = main.enter(cls, "rookie")
		h.position = at
		plant(h)
		return h
	# Who minds what
	var bites := func(cls: String, kind: String) -> float:
		var h: Hero = put.call(cls)
		var was: float = h.health
		h.hurt(5.0, 0.0, false, kind)
		var n: float = was - h.health
		main.heroes.erase(h)
		h.queue_free()
		return n
	check(is_equal_approx(bites.call("fighter", "plain"), 5.0) and bites.call("sorcerer", "fire") < 3.0 and bites.call("ice", "fire") > 9.0, "fire: little to a sorcerer, a lot to ice")
	check(bites.call("ghost", "poison") == 0.0 and bites.call("ghost", "plain") < 2.0 and bites.call("ghost", "good") > 9.0, "a ghost minds only what is good")
	var two: Hero = put.call("fighter")
	two.ail(4.0, 1.0, "fire")
	two.ail(2.0, 2.0, "poison")
	var was: float = two.health
	await ticks(150)
	check(absf(was - two.health - 4.0 * two.soak("fire") - 4.0 * two.soak("poison")) < 0.5 and two.ails.is_empty(), "burning and poisoned at once: %.1f" % (was - two.health))
	# Numbers: a picture for fire, none for plain
	var pictures := func() -> int: return main.things.find_children("*", "Sprite3D", true, false).size()
	await ticks(80)
	var before: int = pictures.call()
	two.hurt(2.0, 0.0)
	check(pictures.call() == before, "plain damage has no picture")
	two.hurt(2.0, 0.0, false, "fire")
	check(pictures.call() == before + 1, "fire has one")
	# What reaches Nilbog
	me.health = me.full
	main._hit_him(3.0, "ice")
	check(me.chilled > 0.0 and is_equal_approx(me.health, me.full - 3.0), "ice slows him")
	me.health = 3.0
	main._hit_him(1.95, "poison")
	await ticks(200)
	check(me.up() and me.health >= 1.0 - 0.01, "poison alone does not fell him")
	# A bomb: in the ring it hurts, outside it does not, and it unhooks a trap
	main._clear()
	main.phase = "raid"
	main._party_wait = 999.0
	me.health = me.full
	me.position = there
	main.place("spikes", Vector2i(4, 5))
	var near: Hero = put.call("volunteer", Vector3(5, 0, 4))
	var off: Hero = put.call("volunteer", Vector3(8, 0, 4))
	near.stun(3.0)   # the bomb is what is tested, not their forks
	off.stun(3.0)
	main._bomb(Vector3(7, 0, 2), me.position, 6.0)
	await ticks(20)
	check(me.health == me.full, "it takes its time")
	await ticks(90)
	check(me.health < me.full and near.health < near.health_full and off.health == off.health_full, "a bomb hurts whoever stands there")
	check(main.traps.values().all(func(t: Trap) -> bool: return t.state == "disarmed"), "and unhooks a trap")
	me.position = there
	me.health = me.full
	main._bomb(Vector3(7, 0, 2), me.position, 6.0)
	me.position = there + Vector3(0, 0, -2)
	await ticks(110)
	check(me.health == me.full, "step out of the ring and nothing happens")
	# Set a bomber alight
	me.position = main.house.at(Vector2i(20, 2))
	var pal: Hero = put.call("fighter", Vector3(5, 0, 4))
	var boom: Hero = put.call("bomber")
	boom.hurt(9999.0, 0.0, false, "fire")
	check(not boom.is_up() and pal.health < pal.health_full, "a burning bomber takes his friends with him")
	# He calls, they come, and without him they go
	main._clear()
	main.phase = "raid"
	main._party_wait = 999.0
	var boss: Hero = put.call("summoner")
	for i in 5:
		main._on_called(boss)
	var mine := func() -> Array: return main.heroes.filter(func(h: Hero) -> bool: return h.caller == boss and h.is_up())
	check(mine.call().size() == 2, "two ghosts, not more")
	var tally: int = main.beaten_count
	boss.hurt(999.0, 0.0, true)
	check(mine.call().is_empty() and main.beaten_count == tally + 1, "without him they are gone, and nobody counts them")
	# A wolf wants the goblin, not the gold
	main._clear()
	main.phase = "raid"
	main._party_wait = 999.0
	me.health = me.full
	me.active = false
	me.position = Vector3(6, 0, 4)
	var wolf: Hero = main.enter("wolf", "rookie")
	wolf.position = Vector3(2, 0, 4)
	await ticks(200)
	check(me.health < me.full and wolf.loot == 0 and main.loot == int(main.tuning.loot), "a wolf finds him and bites")
	wolf._stays = 0.0
	await ticks(5)
	check(wolf.state == "out", "and goes home in the end")
	# An arrow: stand still and it hits
	main._clear()
	main.phase = "raid"
	main._party_wait = 999.0
	me.health = me.full
	var hall: PackedVector3Array = main.house.path(main.house.at(main.house.door_cell), main.house.loot_at)
	var k := range(4, hall.size() - 4).filter(func(i: int) -> bool: return main.house.sees(hall[i], hall[i + 3]))[0] as int
	me.position = hall[k + 3]
	var elf: Hero = main.enter("elf", "rookie")
	elf.position = hall[k]
	elf._stops.clear()
	elf.go(me.position)
	me._out = 0.0   # the wolf may have floored him
	elf._cast_wait = 0.0
	await ticks(110)
	check(me.health < me.full, "an arrow hits a goblin who stands still")
	# The spider
	main._clear()
	main.phase = "raid"
	main._party_wait = 999.0
	me.position = main.house.at(Vector2i(20, 2))
	var spider: Minion = main._add_spider(Vector3(5, 0, 4))
	var prey: Hero = put.call("fighter")
	await ticks(150)
	check(prey.is_slow() and prey.health < prey.health_full, "a spider bites and ties his feet")
	spider.hurt(999.0)
	await ticks(3)
	check(not is_instance_valid(spider) and main.helpers.is_empty(), "squashed is squashed")
	main.run.hired = {"hatchery": 1}
	main._clear()
	main.phase = "raid"
	main._party_wait = 999.0
	check(main.spiders().is_empty(), "a hatchery: nothing has hatched yet")
	main._brood(2.1)
	check(main.spiders().size() == 1, "the first spider comes soon")
	var little: Minion = main.spiders()[0]
	var small_hp: float = little.kind.health
	for i in 10:
		main._brood(25.1)
	check(main.spiders().size() == int(main.tuning.hatch_most), "one every 25 seconds, and never more than four")
	little._age = 61.0
	little._grow()
	check(float(little.kind.health) > small_hp * 2.0 and little.health == float(little.kind.health), "the longer it lives, the bigger it gets")
	# Frost
	main.phase = "raid"
	main._party_wait = 999.0
	var cold: Hero = put.call("knight")
	main._strike(main._add_trap("icicles", Vector2i(12, 2)), cold, "icicles")
	check(cold.is_slow() and cold.health < cold.health_full and cold.last == "ice", "the puddle chills")

func _eight() -> void:
	var run: Dictionary = main.run
	# The forge
	quiet(3)
	await ticks(3)
	main.phase = "skill"
	run = main.run
	run.bag = []
	run.worn = {}
	run.scrap = 1000
	var f: Forge = main.forge
	run.rooms.erase("workshop")
	run.metal = 50
	check(f.make("head", "iron").is_empty() and not f.smelt(), "no fire without a workshop")
	run.metal = 0
	run.rooms.workshop = 1
	check(f.smelt(12) and run.scrap == 700 and run.metal == 12 and not f.smelt(99), "scrap becomes metal, as far as it goes")
	check(f.make("head", "steel").is_empty() and run.metal == 12, "steel wants a bigger workshop")
	var it: Dictionary = f.make("head", "iron")
	check(not it.is_empty() and Items.slot(it) == "head" and int(it.r) >= 1 and it.id != "crown" and run.metal == 12 - f.make_price("iron") and run.scrap == 700, "metal becomes a hat")
	run.rooms.workshop = 3
	run.metal = 20 * f.make_price("steel")
	check(range(20).all(func(_i: int) -> bool: return int(f.make("feet", "steel").r) >= 3) and run.metal == 0 and f.make("feet", "steel").is_empty(), "steel makes nothing poor, and nothing for nothing")
	run.bag = []
	var worn: Dictionary = main.own("helmet", 1)
	main.wear(worn)
	main.own("helmet", 1)
	main.own("slippers", 1)
	main.take_off("feet")
	check(f.blend(1).is_empty() and run.bag.size() == 3, "what he wears is not one of the three")
	main.own("apron", 1).t = 2
	main.take_off("body")
	var out: Dictionary = f.blend(1)
	check(int(out.get("r", 0)) == 2 and run.bag.size() == 2 and worn in run.bag and out.id in ["helmet", "slippers", "apron"], "three common make one uncommon")
	check(int(out.get("t", 0)) == 2, "and the work in them is kept")
	for i in 3:
		main.own("helmet", Items.ranks.size() - 1)
	check(f.blend(Items.ranks.size() - 1).is_empty(), "nothing beats legendary")
	run.metal = 99
	var was: float = Items.gives(worn).health
	check(f.temper(worn) and Items.gives(worn).health > was * 1.1 and f.temper(worn) and f.temper(worn) and not f.temper(worn), "improved three times, and no more")
	check(is_equal_approx(main._wears.health, Items.total(main.worn).health), "and he feels it at once")
	var back := [0]
	f.open(func() -> void: back[0] += 1)
	await ticks(3)
	var anvil: Anvil = main.ui.get_children().filter(func(c: Node) -> bool: return c is Anvil)[0]
	check(anvil._all.size.x <= 1280.0 and anvil._all.size.y <= 720.0, "the forge fits on one page: %s" % anvil._all.size)
	run.metal = 20
	run.scrap = 400
	run.bag = []
	anvil.refresh()
	var press := func(text: String, nth := 0) -> void:
		anvil.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.text == text and not b.disabled)[nth].pressed.emit()
	anvil.ui._open_at = 0
	press.call("1")
	check(run.metal == 21 and "glowing" in anvil.news, "one press, one bar")
	press.call(str(f.make_price("iron")), -1)
	check(run.bag.size() == 1 and anvil.hot == run.bag[0], "one press, one new thing, and there it is to see")
	press.call("Done")
	check(back[0] == 1, "and back again")
	await ticks(2)

	# What the ranks do: the same blow with a rusty pan and a mythical one, the same throw with a pebble and a moon rock
	var harm := {}
	for at in [0, 99999]:
		quiet(0)
		main.run.pan = at
		main.run.paths = {"rock": 9} if at > 0 else {}
		main.run.rocks = at
		var near: Hero = main.enter("knight", "rookie")
		var aside: Hero = main.enter("knight", "rookie")
		for who: Hero in [near, aside]:
			who.stun(9.0)
		near.position = Vector3(5, 0, 2)
		aside.position = Vector3(6.2, 0, 2.6)
		main.nilbog.position = Vector3(3, 0, 2)
		main.powers._boulder_wait = 99.0
		main.powers.throw_rock(main.nilbog.position, Vector3.RIGHT)
		await ticks(30)
		harm[at] = [near.health_full - near.health, aside.health_full - aside.health]
	check(harm[0][0] > 0.0 and harm[0][1] == 0.0, "a pebble hits one: %s" % [harm[0]])
	check(harm[99999][0] > 2.0 * harm[0][0] and harm[99999][1] > 0.0, "a moon rock hurts the neighbours too: %s" % [harm[99999]])
	# Healing spores he lays himself
	quiet(3)
	main.run.rooms = {}
	check("spores" not in main.offers(), "no spores without a farm")
	main.run.rooms = {"farm": 1}
	main.mushrooms = 5
	var bed := Vector2i(6, 2)
	check(main.place("spores", bed) and main.mushrooms == 3 and not main.is_free(bed), "two mushrooms")
	main.nilbog.position = main.house.at(bed)
	main.nilbog.health = 5.0
	var foe: Hero = main.enter("knight", "rookie")
	foe.stun(9.0)
	foe.position = main.nilbog.position + Vector3(3, 0, 0)
	await ticks(60)
	check(main.nilbog.health > 6.0 and main.patches[bed].left < 60.0, "they mend him with a knight standing by: %.1f" % main.nilbog.health)
	var held: float = main.patches[bed].left
	var mate := Cousin.new()
	mate.house = main.house
	mate.heroes = main.heroes
	mate.tuning = main.tuning
	mate.post = main.house.at(bed)
	mate.setup(0, main.kin)
	main.things.add_child(mate)
	main.cousins.append(mate)
	mate.position = mate.post
	mate.health = 5.0
	main.nilbog.health = main.nilbog.full
	await ticks(60)
	check(mate.health > 6.0 and main.patches[bed].left < held, "and a cousin too: %.1f" % mate.health)
	main._keep()
	check(main.run.patches.size() == 1 and main.run.patches[0][2] < 60.0, "and are still there tomorrow, as used as they are")
	main.patches[bed].left = 0.01
	await ticks(5)
	check(main.patches.is_empty() and main.house.at(bed) not in main.house.spores, "until they are used up")
	# The troll: one blow for everybody near, his wounds close, and he goes back to his place
	quiet(3)
	main.run.hired = {"troll": 1}
	main._clear()
	main.phase = "raid"
	main._parties = [[["fighter", "rookie"]]]
	main._party_wait = 999.0
	check(main.helpers.size() == 1 and main.helpers[0].whose == "troll", "a troll for hire")
	var troll: Minion = main.helpers[0]
	var at_home: Vector3 = troll.position
	var two: Array = [main.enter("knight", "rookie"), main.enter("knight", "rookie")]
	for k in 2:
		two[k].stun(9.0)
		two[k].position = at_home + Vector3(-1.0 - 0.7 * k, 0, 0)
	main.nilbog.position = Vector3(3, 0, 2)
	await ticks(90)
	check(two.all(func(h: Hero) -> bool: return not is_instance_valid(h) or h.health < h.health_full), "one blow, two knights")
	troll.health = 50.0
	await ticks(60)
	check(troll.health > 50.5, "his wounds close: %.1f" % troll.health)
	# The small map knows everybody
	var on_map: Array = main.ui.get_children().filter(func(n: Node) -> bool: return n is Chart)
	var what: Array = on_map[0].dots().map(func(d: Array) -> String: return d[1])
	check(what.count("hero") == main.heroes.filter(func(h: Hero) -> bool: return h.is_up()).size() and what.count("friend") == 1 and what.count("nilbog") == 1, "the small map: %s" % [what])
	for h: Hero in main.heroes.duplicate():
		main.heroes.erase(h)
		h.queue_free()
	await ticks(200)
	check(troll.position.distance_to(at_home) < 1.0, "back to his place")
	# A lost night costs something, once, and a won one brings the stolen thing back
	quiet(3)
	main.run.merge({"scrap": 200, "eggs": 5, "bag": [], "worn": {}, "stolen": [], "robbed": false, "feasts": 0}, true)
	var loved: Dictionary = main.own("pointy", 4)
	main.take_off("head")
	main._finish(false)
	check(int(main.run.scrap) == 140 and int(main.run.eggs) == 3 and loved not in main.run.bag and main.run.stolen == [loved], "they take scrap, eggs and the best thing in the bag")
	main._finish(false)
	check(int(main.run.scrap) == 140 and int(main.run.eggs) == 3, "but not twice")
	main.start_night()
	main.loot = 3
	main._finish(true)
	check(loved in main.run.bag and main.run.stolen.is_empty() and not main.run.robbed, "a night won: it is his again")
	# Whoever robs him celebrates
	var fresh: Hero = main.enter("fighter", "rookie", "", {"race": ""})
	main.run.feasts = 2
	var ill: Hero = main.enter("fighter", "rookie", "", {"race": ""})
	check(ill.health_full < fresh.health_full * 0.9 and ill.health_full > fresh.health_full * 0.75, "a headache from two feasts: %.1f, not %.1f" % [ill.health_full, fresh.health_full])
	main.run.feasts = 99
	check(is_equal_approx(main.hangover(), float(main.tuning.hangover_most)), "nobody drinks more than that")
	main.run.feasts = 0
	for one_: Hero in [fresh, ill]:
		main.heroes.erase(one_)
		one_.free()
	# Two rooms a night, and a third for eggs
	main.run.rooms = {}
	main.run.eggs = 2
	main._dig()
	main.dig("workshop")
	check(main.phase == "dig" and main.digs_left() == 1, "one more to dig")
	main.dig("workshop")
	check(main.phase == "skill" and int(main.run.rooms.workshop) == 2, "the same room twice, if he likes")
	check(main.hire_diggers() and main.run.eggs == 0 and main.phase == "dig", "eggs pay for a third")
	main.dig("farm")
	check(main.phase == "skill" and not main.hire_diggers(), "and that is that")
	# Every trap says what its harm does
	var box_: InfoBox = main.ui.info
	box_.tell(main._about("spikes"))
	await process_frame
	check(box_.visible and box_.lock and box_.get_rect().end.x > box_.get_viewport_rect().size.x - 20 and box_.get_rect().end.y < box_.get_viewport_rect().size.y - 90, "the box with the help text sits at the lower right, above the traps: %s" % box_.get_rect())
	check(box_.position.x >= main.ui._life.offset_right, "and not across his hit points")
	check(box_.mouse_filter == Control.MOUSE_FILTER_IGNORE, "locked, a click goes through it")
	for k: String in main.traps_data:
		box_.tell(main._about(k))
		check(box_.size.y < 300.0, "what it says of %s fits, %d" % [k, box_.size.y])
	box_.set_lock(false)
	box_.put(Vector2(0.5, 0.5))
	check(box_.get_rect().end.distance_to(box_.get_viewport_rect().size * 0.5) < 2.0, "it can be put anywhere")
	box_.put(Vector2(-1, -1))
	box_.set_lock(true)
	for k: String in main.traps_data:
		check(main.traps_data[k].name in main._about(k) and (not main.traps_data[k].has("kind") or main.damage[main.traps_data[k].kind].does in main._about(k)), "%s explains itself" % k)
	main.ui.close()
	quiet(3)
	main.phase = "skill"
	run = main.run

	# Kobolds
	run.hired = {"kobold": 6}
	run.trip = {}
	check(main.party_back() == "", "nobody sent, nobody back")
	var lost := 0
	var got := 0
	for i in 60:
		run.hired.kobold = 6
		run.scrap = 0
		main.send("")
		main.send("mine", 9)
		main.party_back()
		lost += 6 - main.kobolds()
		got += int(run.scrap)
	check(got / 60.0 > 50 and lost > 2 and lost < 40, "the mine: %.0f scrap a night, %d of 360 lost" % [got / 60.0, lost])
	run.hired.kobold = 6
	var eggs_was: int = run.eggs
	var mush: int = run.mushrooms
	for i in 20:
		run.hired.kobold = 6
		main.send("")
		main.send("palace", 6)
		main.party_back()
	check(run.eggs > eggs_was and run.mushrooms > mush, "the palace kitchen: eggs and mushrooms")
	run.bag = []
	run.worn = {}
	for i in 20:
		run.hired.kobold = 6
		main.send("")
		main.send("camp", 6)
		main.party_back()
	check(run.bag.size() >= 20, "three or more bring one good thing for sure: %d" % run.bag.size())
	run.hired.kobold = 6
	var metal_was: int = run.metal
	main.trips.mine.risk = 0.0
	main.send("")
	main.send("mine", 9)
	main.party_back()
	check(int(run.metal) == metal_was + 2 * int(main.trips.mine.haul.metal), "the mine: metal, if enough of them carry it")
	run.hired.kobold = 2
	main.send("")
	main.send("mine", 9)
	main.party_back()
	check(int(run.metal) == metal_was + 2 * int(main.trips.mine.haul.metal), "two cannot carry it")
	# One at a time, each where he wants
	run.hired.kobold = 5
	main.send("")
	main.send("mine")
	main.send("mine")
	main.send("camp")
	check(main.going() == {"mine": 2, "camp": 1} and main.away() == 3, "two here, one there, two at home: %s" % [main.going()])
	main.send("mine", -1)
	main.send("camp", -1)
	check(main.going() == {"mine": 1}, "called back one by one: %s" % [main.going()])
	main.send("camp", 9)
	check(main.away() == 5, "no more than there are")
	run.trip = {"to": "mine", "many": 4}
	check(main.going() == {"mine": 4}, "an old save still knows where they went")
	run.hired.kobold = 6
	metal_was = run.metal
	run.trip = {"mine": 6}
	main.party_back()
	check(int(run.metal) == metal_was + 2 * int(main.trips.mine.haul.metal), "six carry two big things")
	run.hired.kobold = 2
	run.trip = {}
	# What an old save had and the game no longer
	quiet(3)
	main.run.hired = {"mender": 1, "spider": 2, "boots": 1, "cousin": 1}
	main.run.traps = [["spear", 0, 4, [], "set", "darts", 1, 0, 30, false], ["spikes", 3, 3, [], "set", "", 0, 0, 0, false]]
	main.run.scrap = 10
	main.run.eggs = 0
	main.run.sprouts = [[3, 4]]
	main._retire()
	check(main.run.traps.size() == 1 and int(main.run.scrap) == 10 + 45 + 35 and int(main.run.eggs) == 4 + 3, "paid back: %s scrap" % main.run.scrap)
	check(main.run.hired == {"cousin": 2, "mending": 1, "hatchery": 1} and main.cousins_at("mender") == 1, "and everybody keeps his work: %s" % [main.run.hired])
	run = main.run
	run.bag = []
	run.worn = {}
	for i in 20:
		run.hired.kobold = 6
		main.send("")
		main.send("camp", 6)
		main.party_back()
	check(run.bag.size() > 5 and run.bag.all(func(b: Dictionary) -> bool: return b.id != "crown"), "the camp: things to wear")
	run.hired.kobold = 0
	main.party_back()
	check(run.trip.is_empty(), "nobody left: the party is over")
	main.open_trips(func() -> void: pass)
	check(main.trips.keys().all(func(k: String) -> bool: return main.trips[k].has("risk")), "every trip has its price")

	# The grub, and the nest
	quiet(3)
	main.run.hired = {"grub": 1, "kobold": 2}
	main.run.trip = {}
	main._clear()
	main.phase = "raid"
	main._parties = [[["fighter", "rookie"]]]
	main._party_wait = 9999.0
	main.nilbog.position = main.house.at(Vector2i(20, 2))
	check(main._home_kobolds.size() == 2, "kobolds who were not sent stay about")
	var who: Hero = main.enter("fighter", "rookie")
	who.position = main._nest + Vector3(-3, 0, 0)
	plant(who)
	await ticks(3)
	who.hurt(9999.0, 0.0, true)
	await ticks(75)
	var had: int = main.bones
	check(main.fallen.size() == 1 or who.has_meta("fetched"), "he lies there until he is fetched")
	await ticks(60 * 22)
	check(main.bones == had + int(main.tuning.nest_bones), "the nest makes bones of him: %d" % (main.bones - had))
	await ticks(30)
	check(not is_instance_valid(who), "and nothing else is left")
	main.run.hired = {}
	main._clear()
	main.phase = "raid"
	main._parties = [[["fighter", "rookie"]]]
	main._party_wait = 9999.0
	who = main.enter("fighter", "rookie")
	plant(who)
	who.hurt(9999.0, 0.0, true)
	await ticks(75)
	check(main.fallen.is_empty(), "no grub, no fuss")

	# False gold
	for kind: String in ["falsehoard", "mimic"]:
		quiet(7)
		main.run.hired = {"cousin": 1} if kind == "mimic" else {}
		main._clear()
		main.phase = "raid"
		main._parties = [[["fighter", "rookie"]]]
		main._party_wait = 9999.0
		main.nilbog.position = main.house.at(Vector2i(20, 2))
		var c: Vector2i = main.house.cell(main.house.path(main.house.at(main.house.door_cell), main.house.loot_at)[6])
		var t: Trap = main._add_trap(kind, c)
		main._fill_mimics()
		if kind == "mimic":
			check(main.cousins.size() == 1 and main.cousins[0].inside == t and not main.cousins[0].visible, "a cousin gets into the box")
		who = main.enter("fighter", "rookie")
		var full: float = who.health
		var nerve: float = who.morale
		for i in 1200:
			await physics_frame
			if not t.ready_to_go():
				break
		check(not t.ready_to_go() and who.position.distance_to(t.position) < 1.2, "%s: he goes to it, and it goes off" % kind)
		check(t in who.fooled and who.morale < nerve, "once bitten")
		if kind == "mimic":
			check(who.health < full and main.cousins[0].inside == null and main.cousins[0].visible, "it bites, and the cousin jumps out")
		for x: Cousin in main.cousins.duplicate():   # or he stays to fight him
			main.helpers.erase(x)
			x.queue_free()
		who.stun(0.0)
		var gone := false   # he may come by again later, so it counts when he has once been away
		for i in 1000:
			await physics_frame
			gone = not who.is_up() or who.trick == null and who.position.distance_to(t.position) > 1.4
			if gone:
				break
		check(gone, "%s: then he goes on, %s" % [kind, [who.trick, who.state, who.position.distance_to(t.position), who._snoop, who._stun, who._fear, who._stops]])
	# It breaks, and the next one is not fooled by it
	quiet(7)
	main._clear()
	main.phase = "raid"
	main._parties = [[["fighter", "rookie"]]]
	main._party_wait = 9999.0
	main.nilbog.position = main.house.at(Vector2i(20, 2))
	var spot_: Vector2i = main.house.cell(main.house.path(main.house.at(main.house.door_cell), main.house.loot_at)[6])
	var gold: Trap = main._add_trap("falsehoard", spot_)
	check(main.false_gold().size() == 1 and gold.hp == float(main.traps_data.falsehoard.hp), "false gold has hit points")
	who = main.enter("fighter", "rookie")
	who.position = gold.position
	who.health = 9999.0
	who.morale = 9999.0
	who.smash(gold, 5)
	await ticks(60)
	check(gold.hp < gold.full_hp() and gold.state == "set" and who.breaking == gold, "he hits it, and stays at it")
	who.smash(gold, 99)
	await ticks(840)
	check(gold.state == "broken" and main.false_gold().is_empty() and who.breaking == null, "until it breaks, and then he goes on")
	var other_: Hero = main.enter("fighter", "rookie")
	other_.position = gold.position + Vector3(0.6, 0, 0)
	main._lure(gold) if gold.ready_to_go() else null
	check(other_.trick == null, "broken, it fools nobody")
	gold.mend()
	check(gold.hp == gold.full_hp(), "mended, it is as good as new")
	var count := func(n: int) -> int:
		for x: Trap in main.traps.values():
			x.hide()
		var at_ := 0
		for x in range(1, 20):
			if at_ < n and not main.traps.has(Vector2i(x, 3)) and main.house.can_place(Vector2i(x, 3)):
				main._add_trap("falsehoard", Vector2i(x, 3))
				at_ += 1
		var went := 0
		for k in 150:
			var h: Hero = main.enter("volunteer", "rookie")
			went += int(h.trick != null)
			main.heroes.erase(h)
			h.queue_free()
		return went
	var few: int = count.call(1)
	var lots: int = count.call(4)
	check(few > 3 and lots > few * 2, "more false gold draws more of them: %d, then %d of 150" % [few, lots])
	# What he leaves lying, the ants bring home
	quiet(1)
	main._clear()
	main.phase = "raid"
	main._parties = [[["fighter", "rookie"]]]
	main._party_wait = 9999.0
	main.nilbog.position = main.house.at(Vector2i(20, 2))
	var bagged: int = main.run.bag.size()
	main.lay_gear("helmet", main.house.at(main.house.door_cell) + Vector3(3, 0, 0), 2)
	await ticks(600)
	check(main.run.bag.size() == bagged and main._found.size() == 1, "ten seconds it is left to Nilbog")
	await ticks(1800)
	check(main.run.bag.size() == bagged + 1 and main._found.is_empty(), "then an ant brings it home")
	# The cave lives
	var cave: Cave = main.house._cave
	check(cave.rats.size() == 7 and cave.fires.size() > 3 and cave._gems.size() > 1, "rats, %d torches and %d gems" % [cave.fires.size(), cave._gems.size()])
	check(cave.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n.name.begins_with("relic")).size() > 5, "old bones in the walls")
	var rat: Rat = cave.rats[0]
	rat._scared = 0.0
	rat._way = PackedVector3Array()
	rat.scare(rat.position + Vector3(0.5, 0, 0))
	check(rat._scared > 0.0 and not rat._way.is_empty(), "a rat runs from him")
	# His own face
	main.run.face = {"ears": 3, "nose": 3, "skin": 2, "eyes": 1, "pupils": 2, "scars": 1}
	main._dress()
	var body: MeshInstance3D = main.nilbog.doll._body.find_child("Body", true, false)
	var wide: float = body.mesh.get_aabb().size.z
	check(body.mesh != body.get_meta("plain") and wide > body.get_meta("plain").get_aabb().size.z + 0.5, "a nose to be proud of")
	check(body.get_surface_override_material(0).albedo_color.is_equal_approx(Color(main.face_of("skin")[1])), "and his own colour")
	check(not main.nilbog.doll._body.find_child("scars", true, false).visible, "no scars, he says")
	check(not main.nilbog.doll._meshes.any(func(m: Node) -> bool: return "tooth_" in m.name or "tusk" in m.name), "no teeth")
	main.run.face = {}
	main._dress()
	check(body.mesh == body.get_meta("plain"), "and back to how he was")
	main.open_mirror(func() -> void: pass)
	var pool: Puddle = main.ui.get_children().filter(func(n: Node) -> bool: return n is Puddle)[0]
	await ticks(3)
	var places := func() -> Array: return pool._lists.values().map(func(l: OptionButton) -> Rect2: return l.get_global_rect())
	var before_: Array = places.call()
	for id: String in pool._lists:
		for n in main.faces[id].of.size():
			main.run.face[id] = n
		pool._show()
	await ticks(3)
	check(places.call() == before_, "whatever he chooses, nothing on the page moves")
	var page: Vector2 = pool.get_child(1).get_child(0).size
	check(page.y <= 720.0 and page.x <= 1280.0, "and all of it fits the window: %s" % page)
	check(main.faces.skin.of.size() >= 50 and main.face_of("skin") != main.faces.skin.of[0], "fifty skins")
	for n in main.looks.size():
		var as_: Dictionary = main.look(n)
		check(as_.size() == main.looks[n].face.size(), "%s is all there" % main.looks[n].name)
	main.run.face = main.look(0)
	main._dress()
	check(main.face_of("skin")[0] == "Frog" and body.get_surface_override_material(0).next_pass != null, "the first of them is green as a frog, with spots")
	main.run.face = {"hair": 2}
	main.run.worn = {}
	main.run.bag = []
	main._dress()
	var bare: bool = main.nilbog.doll._wig.visible
	main.own("bucket")
	check(bare and not main.nilbog.doll._wig.visible, "his hair goes under his hat")
	main.run.bag = []
	main.run.face = {}
	main._dress()
	pool.queue_free()
	main.ui.close()
	# Ghosts leave something, bombs go off, and C shows who he is
	quiet(6)
	main.phase = "raid"
	main._parties = [[["fighter", "rookie"]]]
	main._party_wait = 9999.0
	main.nilbog.position = main.house.at(Vector2i(20, 2))
	var left := 0
	seed(5)   # its own dice: 35 in 100, and never an unlucky row
	for i in 40:
		var g: Hero = main.enter("ghost", "rookie")
		plant(g)
		g.hurt(9999.0, 0.0, true, "evil")
	await ticks(2)
	left = main._found.size()
	check(left > 5 and left < 30, "ghosts let go of things: %d of 40" % left)
	var many: int = main.things.get_child_count()
	main._bomb_off(Vector3(4, 0, 4), 10.0)
	check(main.things.get_child_count() > many, "a bomb can be seen to go off")
	main.run.xp = 400.0
	main.run.paths = {}
	main.run.stats = {}
	var closed := [0]
	main.open_sheet(func() -> void: closed[0] += 1)
	var sheet: Sheet = main.ui.get_children().filter(func(c: Node) -> bool: return c is Sheet)[0]
	check(main.learn("rock") and main.powers.points("rock") == 1 and main.raise_stat("hide"), "points are spent on the sheet")
	sheet.refresh()
	sheet.other.emit()
	await process_frame
	var things: Bag = main.ui.get_children().filter(func(c: Node) -> bool: return c is Bag and not c.is_queued_for_deletion())[0]
	check(not is_instance_valid(sheet), "his things are one click from his levels")
	things.other.emit("skills")
	await process_frame
	sheet = main.ui.get_children().filter(func(c: Node) -> bool: return c is Sheet)[0]
	check(sheet.page == "skills" and sheet.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "Reset skills"), "the tree of skills has a page of its own")
	for k: String in ["stats", "skills", "helpers"]:
		sheet.page = k
		sheet.refresh()
		await process_frame
		await process_frame
		check(sheet._row.size.y <= 720.0 and sheet._row.size.x <= 1280.0, "page %s about him fits: %s" % [k, sheet._row.size])
	main.phase = "raid"
	check(not main.reset("paths"), "no second thoughts while heroes are in the house")
	main.phase = "skill"
	main.run.ways = {}
	main.learn("pan")
	var spare_: int = main.powers.open()
	check(main.reset("paths") and main.powers.open() > spare_ and main.powers.points("rock") == 0 and main.pan_rank() == 0, "all skill points back in hand")
	check(main.reset("stats") and main.stat_left() == main.powers.earned() * 2 and not main.reset("stats"), "and all stat points")
	sheet.left.emit()
	await process_frame
	check(closed[0] == 1 and not is_instance_valid(sheet), "and it closes")
	# The page for play tests
	var mine: String = main.save_path
	Tester.open(main)
	await process_frame
	var t_: Tester = main.ui.get_children().filter(func(c: Node) -> bool: return c is Tester)[0]
	check(not Tester.known and not t_.say_word("please") and t_.say_word(" Heartbreakers "), "the page wants to hear the word")
	await process_frame
	await process_frame
	check(t_._box.size.y <= 720.0, "the test page fits: %s" % t_._box.size)
	t_.jump(6)
	await process_frame
	check(main.run.night == 6 and main.phase == "card" and main.save_path != mine and main.powers.earned() == 12 and not paused, "straight to night 7, in a save of its own")
	main.start_prep()
	main.scrap = 0
	main.nilbog.health = 1.0
	Tester.safe = true
	await ticks(2)
	check(main.scrap >= Tester.PURSE and main.nilbog.health == main.nilbog.full, "full pockets, whole skin")
	Tester.open(main)
	await process_frame
	t_ = main.ui.get_children().filter(func(c: Node) -> bool: return c is Tester and not c.is_queued_for_deletion())[0]
	t_._who = "fighter"
	t_.send(2)
	check(main.phase == "raid" and main.heroes.size() == 2, "two on order")
	Tester.open(main)
	await process_frame
	t_ = main.ui.get_children().filter(func(c: Node) -> bool: return c is Tester and not c.is_queued_for_deletion())[0]
	t_.finish(true)
	check(main.phase == "won", "and the night is won")
	Tester.on = false
	Tester.safe = false
	Tester.known = false
	main.save_path = mine
	main.ui.close()
	quiet(0)
	# A raid has five songs, and they take turns
	main.sound.first(0)
	main.sound._song = ""
	main.sound.song("night")
	var heard_ := {}
	for k in 5:
		heard_[main.sound._music.stream.resource_path] = true
		main.sound._next_song()
	check(heard_.size() == 5, "five songs, one after the other")
	# Ten kinds of damage, no ring: everybody has his own strength and weakness
	for id: String in main.heroes_data:
		var r_: Dictionary = main.heroes_data[id].get("resist", {})
		check(id == "king" or r_.values().any(func(n: float) -> bool: return n > 1.0) and r_.values().any(func(n: float) -> bool: return n < 1.0), "%s has a strong and a weak side" % id)
		check(r_.keys().all(func(k: String) -> bool: return main.damage.has(k)), "%s: kinds that exist" % id)
	for k: String in main.damage:
		if k == "plain":
			continue
		check(main.traps_data.values().any(func(d: Dictionary) -> bool: return d.get("kind", "") == k), "some trap deals %s" % k)
		check(main.heroes_data.values().any(func(h_: Dictionary) -> bool: return float(h_.get("resist", {}).get(k, 1.0)) > 1.0), "somebody hates %s" % k)
	quiet(5, true)
	var iced: Hero = main.enter("knight", "rookie")
	check(iced.soak("acid") == 1.5 and iced.soak("slash") == 0.5, "a knight: blades slide off, acid does not")
	check(iced._badge.get_child_count() == 3 and iced._badge.visible, "and the badge says so")
	check("Good against" in main._about("icicles"), "the trap says whom it is for: %s" % main._about("icicles"))
	# Every kind builds up: the fifth hit of a kind gets the better of him more often than the first
	var often_ := [0, 0]
	for n_ in 400:
		iced._full_of = {}
		often_[0] += int(iced.fills("fire", main.damage.fire, main.tuning))
		iced._full_of = {"fire": [iced._clock, 4]}
		often_[1] += int(iced.fills("fire", main.damage.fire, main.tuning))
	check(often_[1] > often_[0] * 2.5 and often_[0] > 20, "it builds up: %s in 400" % [often_])
	iced._full_of = {"fire": [iced._clock - 99.0, 4]}
	var late_ := 0
	for n_ in 400:
		iced._full_of = {"fire": [iced._clock - 99.0, 4]}
		late_ += int(iced.fills("fire", main.damage.fire, main.tuning))
	check(late_ < often_[1] * 0.5, "and is forgotten after a while: %d" % late_)
	for k: String in main.damage:
		if k == "plain":
			continue
		quiet(5)
		var he_: Hero = main.enter("fighter", "rookie")
		var by_: Hero = main.enter("fighter", "rookie")
		for q_: Hero in [he_, by_]:
			q_.health = 4000.0
			q_.morale = 4000.0
		he_.position = main.house.at(main.house.cell(main.house.path(main.house.at(main.house.door_cell), main.house.loot_at)[8]))
		by_.position = he_.position + Vector3(0.5, 0, 0)
		await ticks(2)
		var nerve_: float = he_.morale
		var side_: float = by_.health
		main._tip_over(he_, k, 20.0)
		var does_: bool = {"blunt": he_._stun > 1.0, "pierce": he_.ails.has("pierce"), "slash": he_.health < 3990.0, "fire": he_.ails.has("fire"), "ice": he_.frozen() and he_._block.visible,
			"lightning": by_.health < side_, "acid": he_.soak("fire") > 1.3, "poison": he_.is_slow() and he_.ails.has("poison"), "evil": he_._fear > 0.0, "good": he_.morale < nerve_}[k]
		check(does_, "%s does what it says" % k)
		if k == "ice":
			var stood_: Vector3 = he_.position
			await ticks(60)
			check(he_.position.distance_to(stood_) < 0.3, "frozen: he does not get anywhere")
			await ticks(120)
			check(not he_.frozen() and not he_._block.visible, "and he thaws")
	# Traps on two and four squares
	quiet(8)
	var road_: PackedVector3Array = main.house.path(main.house.at(main.house.door_cell), main.house.loot_at)
	for k: String in ["eels", "pickle", "bell"]:
		main.scrap = 9000
		var at_ := Vector2i(-9, -9)
		for p_: Vector3 in road_.slice(8, road_.size() - 8):
			if main.fits(k, main.house.cell(p_)):
				at_ = main.house.cell(p_)
				break
		var many_: int = main.traps.size()
		var purse_: int = main.scrap
		check(main.place(k, at_) and main.traps.size() == many_ + 1, "%s finds room in the hall" % k)
		var big_: Trap = main.traps[at_]
		var all_: Array = big_.covers()
		check(all_.size() == (4 if k in ["pickle", "bell"] else 2) and all_.all(func(c: Vector2i) -> bool: return main.trap_at(c) == big_ and not main.is_free(c)), "%s holds %d squares" % [k, all_.size()])
		check(all_.all(func(c: Vector2i) -> bool: return not main.fits("spikes", c) and not main.place("spikes", c)), "nothing else goes there")
		check(not main.can_join(big_, "spikes") and main.why_not(big_, "spikes") != "", "and it stands alone")
		var last_sq: Vector2i = all_[-1]
		var vic_: Hero = main.enter("fighter", "rookie")
		vic_.health = 900.0
		vic_.health_full = 900.0
		vic_.morale = 900.0
		vic_.position = main.house.at(last_sq)
		vic_.stun(3.0)
		await ticks(20)
		check(vic_.health < 900.0 and not big_.ready_to_go(), "%s goes off on its far square too" % k)
		if k == "pickle":
			await ticks(90)
			check(vic_.ails.has("acid"), "the vinegar goes on eating")
		main.heroes.erase(vic_)
		vic_.queue_free()
		main._keep()
		var kept_: Array = main.run.traps.filter(func(a: Array) -> bool: return a[0] == k)
		check(kept_.size() == 1 and kept_[0][9] == big_.turned, "%s is written down once" % k)
		# picked up, and put down one square further, over its own old place
		main.pick_up(big_)
		var next_ := at_ + Vector2i(1, 0) if main.fits(k, at_ + Vector2i(1, 0)) else at_
		check(main.place(k, next_) and big_.cell == next_ and main.covered.values().count(big_) == all_.size(), "%s moves, and leaves nothing behind" % k)
		main.sell(big_.covers()[-1])
		check(main.traps.size() == many_ and not main.covered.values().has(big_) and main.scrap == purse_, "sold by any of its squares, for what it cost")
		await ticks(2)
	main._long_way = false
	var wide_at := Vector2i(-9, -9)
	for x_ in range(2, 30):
		for z_ in range(2, 30):
			if range(2).all(func(i_: int) -> bool: return range(2).all(func(j_: int) -> bool: return main.is_free(Vector2i(x_ + i_, z_ + j_)))):
				wide_at = Vector2i(x_, z_)
	var ways_ := []
	for w_ in [false, true]:
		main._long_way = w_
		main.place("eels", wide_at)
		ways_.append(main.traps[wide_at].turned)
		main.sell(wide_at)
	check(ways_ == [false, true], "R turns it: %s" % [ways_])
	main._long_way = false
	# Henrietta
	var hen: Hen = main.house.henrietta
	check(hen.nest.visible and not hen.carried, "she sits on her nest")
	for m: MeshInstance3D in hen.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var paint := (m.mesh.surface_get_material(i) as StandardMaterial3D).albedo_color
			check(maxf(paint.r, maxf(paint.g, paint.b)) < 2.0, "her feathers are painted once, %s" % paint)
	var heads := {}
	for i in 90:
		await ticks(12)
		heads[snappedf(hen._wants.y, 0.1)] = true
	check(heads.size() > 5, "and looks about: %d ways" % heads.size())
	iced = main.enter("knight", "rookie")
	iced.position = main.house.loot_at
	iced.stun(5.0)
	iced.grab(0, hen)
	await ticks(3)
	check(hen.carried and not hen.nest.visible and main.house._nest.visible, "the nest stays when she goes")
	# The four of whom there are songs
	var epic: Array = main.heroes_data.keys().filter(func(id: String) -> bool: return main.heroes_data[id].has("epic"))
	check(epic.size() == 4, "four epic heroes")
	quiet(5)
	main.run.met = []
	var guests := {}
	for i in 4:
		main._parties = [[["fighter", "rookie"]], [["fighter", "rookie"]]]
		main._invite()
		while main.run.met.size() < i + 1:
			main._invite()
		guests[main.run.met[-1]] = true
		check(main._parties.size() == 3 and main._parties.find([[main.run.met[-1], "rookie"]]) > 0, "one comes, and not first")
	check(guests.size() == 4, "all four before one comes again")
	for night in [0, 8]:
		main.run.night = night
		main._parties = [[["fighter", "rookie"]]]
		for i in 30:
			main._invite()
		check(main._parties.size() == 1, "none on night %d" % (night + 1))
	quiet(5)
	main.phase = "raid"
	main._party_wait = 999.0
	main.nilbog.position = main.house.at(Vector2i(20, 2))
	var holy: Hero = main.enter("holyknight", "rookie")
	var hurt_one: Hero = main.enter("fighter", "rookie")
	var far_one: Hero = main.enter("fighter", "rookie")
	for h: Hero in [holy, hurt_one, far_one]:
		h.stun(30.0)
		h.health *= 0.5
	holy.position = Vector3(5, 0, 4)
	hurt_one.position = Vector3(6, 0, 4)
	far_one.position = Vector3(12, 0, 4)
	await ticks(90)
	check(hurt_one.health > hurt_one.health_full * 0.53 and is_equal_approx(far_one.health, far_one.health_full * 0.5) and is_equal_approx(holy.health, holy.health_full * 0.5), "the Holy Knight mends those near him, not himself")
	main._clear()
	main.phase = "raid"
	main._party_wait = 999.0
	var rune: Hero = main.enter("eldritch", "rookie")
	rune._stops.clear()
	rune.go(main.house.loot_at)
	var first: Trap = main._add_trap("spikes", main.house.cell(rune._way[5]))
	var second: Trap = main._add_trap("spikes", main.house.cell(rune._way[9]))
	for i in 900:
		await physics_frame
		if not second.ready_to_go():
			break
	check(first.ready_to_go() and not second.ready_to_go(), "the Eldritch Knight blinks past one trap, and walks into the next")
	main._clear()
	main.phase = "raid"
	main._party_wait = 999.0
	main.eggs = 9
	var thief: Hero = main.enter("spellthief", "rookie")
	thief._stops.clear()
	thief.stun(1.0)
	main.nilbog.position = thief.position + Vector3(0.6, 0, 0)
	check(thief.unseen() and not thief.doll.visible and main.nearest(5.0) == null, "nobody sees her")
	thief.hurt(1.0, 0.0)
	check(not thief.unseen() and thief.doll.visible and main.nearest(5.0) == thief, "until something hits her")
	thief._seen_for = 0.02
	await ticks(4)
	check(thief.unseen() and not thief.doll.visible and not thief._bars[0].visible, "then she is gone again")
	main._on_loot(thief)
	check(main.eggs == 5 and thief.state == "out" and thief.loot == 0, "she takes four golden eggs: %d left" % main.eggs)
	var bags: int = main._found.size()
	thief.hurt(9999.0, 0.0)
	check(main.eggs == 9 and not thief.is_up() and thief.doll.visible, "and gives them back")
	check(main._found.size() == bags + 1 and main._found[-1].get_meta("gear") == "nobody" and int(main._found[-1].get_meta("r")) == Items.ranks.size() - 1, "a legend leaves a legend")
	main._clear()
	main.phase = "raid"
	main._party_wait = 999.0
	var woods: Hero = main.enter("warden", "rookie")
	await ticks(50)
	check(main.heroes.filter(func(h: Hero) -> bool: return h.caller == woods).size() == 1, "the Beast Warden has brought his bear")
	for id: String in main.gear:
		if main.gear[id].has("epic"):
			check(ResourceLoader.exists("res://textures/gear/%s.png" % id) and main.nilbog.doll._meshes.any(func(m: MeshInstance3D) -> bool: return m.name == "gear_" + id), "%s can be worn and has a picture" % id)
			check(not main.gear[id].from in ["fighter"] and not id in main.forge._kinds(), "%s cannot be forged" % id)
	check(Items.power(Items.make(1, "sunshield", 5)).has("revive"), "and has a power of its own")
	quiet(5)
	iced = main.enter("knight", "rookie")
	hen = main.house.henrietta
	for act: String in ["idle", "run", "die", "right"]:
		check(main.nilbog.doll._anim.has_animation(act), "he knows how to %s" % act)
	# The gate, names, and a hen on her own feet
	check(main.house.has_node("gateway") and main.house.get_node("gateway").position.distance_to(main.house.at(main.house.door_cell)) < 0.6, "a gate stands where the door is")
	main.phase = "raid"
	main._party_wait = 999.0
	var sung: Hero = main.enter("fighter", "rookie", "Sir Nobody the Loud")
	check(sung._name.text == "Sir Nobody the Loud" and main.enter("warden", "rookie")._name.text == "Beast Warden", "names over those one has heard of")
	quiet(5)
	hen = main.house.henrietta
	main.nilbog.position = main.house.at(main.house.door_cell)
	main.house._rest = 0.0
	await ticks(40)
	main.house._walks = 2   # a short one
	var walked := 0.0
	var last_spot := hen.position
	var been := false
	for i in 2400:
		await physics_frame
		if hen.walking:
			walked += hen.position.distance_to(last_spot)
			var under: Vector2i = main.house.cell(hen.position)
			check(not main.house.grid.is_point_solid(under) and hen.position.distance_to(main.house.loot_at) < 2.4, "") if i % 60 == 0 else null
		last_spot = hen.position
		been = been or hen.out
		if been and not hen.out:
			break
	check(walked > 0.1 and been and not hen.out and hen.nest.visible, "she takes a walk of %.1f and goes home" % walked)
	quiet(5)   # nobody in the house: with a guest in sight she stays at home, and is right
	main.phase = "prep"
	main.clock = 99.0
	main.house._rest = 0.0
	await ticks(60)
	check(hen.out and not hen.nest.visible and main.house._nest.visible and main.at_home(), "the nest stays where it is")
	main.phase = "raid"
	main._party_wait = 999.0
	iced = main.enter("knight", "rookie")
	iced.position = main.house.loot_at + Vector3(0.5, 0, 0)
	iced.stun(9.0)
	await ticks(200)
	check(not hen.out, "somebody comes: back on the nest")
	quiet(5)
	iced = main.enter("knight", "rookie")
	# Found by a cleric, she can be seen and hit for a while, and then she is gone again
	quiet(5)
	main.phase = "raid"
	var found: Hero = main.enter("spellthief", "rookie")
	var mender: Hero = main.enter("cleric", "rookie")
	mender.stun(30.0)
	found.stun(30.0)
	mender.position = found.position + Vector3(0.5, 0, 0)
	found.hurt(0.0, 99999.0)
	check(found.risen and found.is_up(), "a cleric gets her up again")
	check(not found.unseen() and found.doll.visible and found._name.visible, "mended, she can be seen and hit")
	found._seen_for = 0.01
	await ticks(3)
	check(found.unseen() and not found.doll.visible and not found._name.visible, "and then she is gone again")
	quiet(5)
	# Nobody stands inside anybody else, and still nobody gets stuck
	quiet(5)
	main.phase = "raid"
	var heap := []
	for i in 6:
		var one: Hero = main.enter("fighter", "rookie")
		one.position = main.house.at(main.house.cell(main.house.path(main.house.at(main.house.door_cell), main.house.loot_at)[8])) + Vector3(0.01 * i, 0, 0)
		one.go(main.house.loot_at)
		one._stops.clear()
		one._burst = 999.0
		heap.append(one)
	await ticks(150)
	var closest := 0.0
	for look_ in 12:      # round a corner two of them may brush past each other for a moment
		var now_ := INF
		for i in 6:
			for j in i:
				now_ = minf(now_, heap[i].position.distance_to(heap[j].position))
		closest = maxf(closest, now_)
		await ticks(5)
	for i in 6:
		check(not main.house.grid.is_point_solid(main.house.cell(heap[i].position)), "nobody is pushed into a wall")
	check(closest > 0.3, "six in a heap come apart: %.2f" % closest)
	heap[0].stun(60.0)   # one stands in the hall like a post
	var start: float = heap[1].position.distance_to(heap[0].position)
	var there := {}
	for i in 2400:
		await physics_frame
		for h2 in heap.slice(1):
			if not is_instance_valid(h2) or h2.state == "out" or h2.position.distance_to(main.house.loot_at) < 2.5:
				there[h2] = true
		if there.size() == 5:
			break
	check(there.size() == 5, "and all get to the hoard, past the one who stands: %d" % there.size())
	# He gets slowly through them, fast with a roll, and well with grease
	quiet(5)
	main.phase = "raid"
	var post_: Hero = main.enter("fighter", "rookie")
	post_.stun(99.0)
	var hall_: PackedVector3Array = main.house.path(main.house.at(main.house.door_cell), main.house.loot_at)
	post_.position = main.house.at(main.house.cell(hall_[8]))
	main.nilbog.position = post_.position
	await ticks(60)
	check(main.nilbog.position.distance_to(post_.position) > 0.45, "he does not stay inside anybody: %.2f" % main.nilbog.position.distance_to(post_.position))
	# He walks straight at him, from every side: never through the middle
	var least_ := INF
	for side_: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		if main.house.solid(main.house.cell(post_.position + side_)):
			continue
		main.nilbog.position = post_.position + side_
		await ticks(2)
		main.nilbog.steer = Vector2(-side_.x, -side_.z)
		for n_ in 90:
			post_.position = main.house.at(main.house.cell(hall_[8]))
			await physics_frame
			least_ = minf(least_, main.nilbog.position.distance_to(post_.position))
		main.nilbog.steer = Vector2.ZERO
	check(least_ > 0.4 and least_ < 0.7, "a hero is no open door: %.2f" % least_)
	main.own("greased")
	main.nilbog.position = post_.position
	await ticks(2)
	check(main.nilbog.against.is_empty(), "greased he slips through")
	main.run.bag = []
	main.run.worn = {}
	main._dress()
	main.nilbog.dash()
	await ticks(3)
	check(main.nilbog.against.is_empty() and main.nilbog.doll._rolls > 0.0, "and so does a roll")
	await ticks(40)
	check(main.nilbog.doll._body.basis.is_equal_approx(Basis.IDENTITY), "and he lands on his feet")
	# Who looks where he walks goes round, if there is room
	quiet(5)
	main.phase = "raid"
	var seen: Hero = main.enter("fighter", "veteran")
	seen._stops.clear()
	seen.go(main.house.loot_at)
	var trap_at: Vector2i = main.house.cell(seen._way[5])
	seen.wary = {}
	seen.beware(trap_at, 1.0)
	check(seen.wary[trap_at] and Array(seen._way).all(func(p: Vector3) -> bool: return main.house.cell(p) != trap_at), "he goes round it")
	seen.beware(trap_at, 0.0)
	check(seen.wary[trap_at], "and does not think twice")
	seen.wary = {}
	seen.go(main.house.loot_at)
	var row: Vector2i = main.house.cell(seen._way[7])
	for i in range(-9, 10):
		for at2: Vector2i in [row + Vector2i(i, 0), row + Vector2i(0, i)]:
			if main.house.grid.is_in_boundsv(at2) and not main.house.grid.is_point_solid(at2):
				seen.wary[at2] = true
	seen.wary.erase(row)
	seen.beware(row, 1.0)
	check(not seen.wary[row], "a hall full of them: then through")
	main.tuning.wary = 0.62
	seen.wary = {}
	main.scrap = 999
	var next_: Vector2i = seen.ahead()[1]
	main.place("glue", next_)
	var seen_by := [0, 0]
	seen.level.skill = 9.0
	var as_was := [seen._way.duplicate(), seen._step]
	for magic_: int in [0, Trap.HIDDEN]:
		main.traps[next_].magic = magic_
		for i in 300:
			seen.wary = {}
			seen._way = as_was[0].duplicate()
			seen._step = as_was[1]
			main._look_out()
			seen_by[mini(magic_, 1)] += int(seen.wary.get(next_, false))
	check(seen_by[0] > seen_by[1] * 1.4 and seen_by[1] > 0, "with magic half of them overlook it: %s of 300" % [seen_by])
	main.tuning.wary = 0.0
	# Nobody comes, nobody goes, for five minutes: they have had enough
	quiet(5)
	main.phase = "raid"
	main._parties = []
	main._featured = true
	var bored: Hero = main.enter("fighter", "rookie")
	bored.stun(9999.0)
	main._same_since = float(main.tuning.enough) - 0.2
	main._same = [1, main.loot, 0, 0]
	await ticks(30)
	check(not is_instance_valid(bored) or not bored.is_up() or bored.morale <= 0.0, "he gives up")
	main._same_since = float(main.tuning.enough) + 29.8
	await ticks(60)
	check(main.phase != "raid", "and if he cannot find the door either, the night is over all the same: %s" % main.phase)
	# An epic hero rolls past one trap, once
	quiet(5)
	main.phase = "raid"
	main.scrap = 999
	var roller: Hero = main.enter("holyknight", "rookie")
	roller._stops.clear()
	roller.go(main.house.loot_at)
	var first_: Vector2i = main.house.cell(roller._way[3])
	main.place("glue", first_)
	roller.position = main.house.at(first_)
	main._mind_traps(0.01)
	check(roller.tumbling > 0.0 and main.traps[first_].ready_to_go(), "he rolls over the first")
	roller.tumbling = 0.0
	main._mind_traps(0.01)
	check(not main.traps[first_].ready_to_go(), "and steps in the next")
	# Falling costs him, and more every time
	quiet(5)
	main.phase = "raid"
	main.scrap = 200
	main.nilbog.falls = 0
	main._hit_him(9999.0, "plain")
	var first_out: float = main.nilbog._out
	check(main.scrap == 180 and main.scraps.get_children().filter(func(s: Node) -> bool: return s.has_meta("fallen")).size() == 3, "a tenth of his scrap falls out")
	main.nilbog._out = 0.01
	await ticks(2)
	check(main.nilbog.up() and absf(main.nilbog.health / main.nilbog.full - 0.5) < 0.05, "he gets up with half")
	main._hit_him(9999.0, "plain")
	check(main.nilbog._out > first_out + 2.5, "the second time takes longer")
	var crook: Hero = main.enter("fighter", "rookie")
	crook.stun(30.0)
	crook.position = main.nilbog.position + Vector3(0.9, 0, 0)
	main.nilbog._out = 0.01
	await ticks(2)
	main.own("pointy")
	main._hit_him(9999.0, "plain")
	check(not crook.booty.is_empty() and main.run.bag.is_empty(), "the third time his hat is gone")
	crook.hurt(0.0, 99999.0)
	check(main.run.bag.size() == 1 and crook.booty.is_empty(), "beat him, and it is back")
	main.nilbog.helped = false
	main.nilbog._out = 0.0
	main.nilbog.health = 5.0
	main.nilbog.falls = 0
	main.nilbog.hurt(99.0)
	check(main.nilbog._out > 9.0, "without Henrietta it takes twice as long")
	# Points can be taken back until the next night starts
	quiet(5)
	main.phase = "prep"
	main.run.xp = 99999.0
	main.bank()
	main.learn("pan")
	main.raise_stat("beef")
	check(main.take_back("paths", "pan") and main.take_back("stats", "beef") and main.powers.points("pan") == 0 and not main.take_back("stats", "beef"), "a point comes back, and no more than he spent")
	main.learn("pan")
	main.bank()
	check(not main.take_back("paths", "pan"), "but not the next day")
	quiet(5)
	# His picture beside his health
	var pic: Portrait = main.ui.portrait
	var sat: Figure = pic.him
	main._dress()
	check(sat != null and pic.him == sat, "the same looks need no new picture")
	main.run.face = {"skin": 3}
	main._dress()
	check(pic.him != sat and pic._of == str(main.outfit(), main.face()), "another skin, another picture")
	main.ui.life(10.0, 40.0, true)
	check(pic.visible and pic._paint.get_shader_parameter("hurt") > 0.5 and pic._paint.get_shader_parameter("out_cold") == 0.0, "it shows that he is hurt")
	main.ui.life(0.0, 40.0, true)
	check(pic._paint.get_shader_parameter("out_cold") == 1.0, "and that he is out cold")
	check(main.ui._life.offset_left >= pic.offset_right, "the bar begins where the picture ends")
	# His arms go round his belly, not through it
	var goblin := Figure.new()
	root.add_child(goblin)
	goblin.build({"figure": "goblin", "height": 1.02, "tool": "pan"})
	goblin.outfit([])
	var arm: Limbs = goblin._limbs
	var deepest := 0.0
	var points := 0
	for blow: String in ["", "pan_side", "pan_back", "pan_over"]:
		for runs: bool in [false, true]:
			goblin.moving = runs
			goblin.drop()
			for frame in 70:
				if frame == 30 and blow != "":
					goblin.attack(blow, 0.3, 0.8)
				goblin._anim.advance(0.025)
				goblin._process(0.025)
				for side: String in ["R", "L"]:
					var elbow: Vector3 = arm.at(arm.arms[side][1])
					var hand: Vector3 = arm.at(arm.arms[side][2])
					for p: Vector3 in [elbow, elbow.lerp(hand, 0.5), hand]:
						points += 1
						deepest = maxf(deepest, -arm.outside(p))
	check(points == 3360 and arm.girth > 0.9 and deepest < 0.045, "his arms stay out of his body: %.3f deep" % deepest)
	check(arm.outside(arm.chest() - Vector3(0, 0.1, 0)) < -0.05, "and his middle does count as inside")
	goblin.queue_free()
	# A grip for two hands
	quiet(5)
	main._hit_him(9999.0, "plain")
	check(not main.nilbog.up(), "he can be floored")
	quiet(5)
	check(main.nilbog.up() and not main.nilbog.doll._dead, "and is on his feet again the next night")
	var doll_: Figure = main.nilbog.doll
	await ticks(30)
	var l_: Limbs = doll_._limbs
	var pole: Basis = doll_._pan.transform.basis.orthonormalized()
	check(l_.at(l_.arms.L[2]).x > 0.08, "standing, his other hand is on his hip")
	for side: String in ["R"]:
		var off: Vector3 = l_.at(l_.arms[side][2]) - doll_._pan.transform.origin
		check((off - pole.y * off.dot(pole.y)).length() < 0.16, "his hand %s is on the pole: %.2f beside it" % [side, (off - pole.y * off.dot(pole.y)).length()])
	main.run.face = {"head": 3, "build": 3}
	main._dress()
	await ticks(3)
	check(l_.sk.get_bone_pose_scale(l_.head).x > 1.2 and doll_._model.scale.x > doll_._plain.x * 1.3, "an enormous head on a round goblin")
	main.run.face = {}
	main._dress()
	# The next trap is dearer when the house is full of them
	quiet(5)
	var plain_price: int = main.price("spikes")[1]
	for i in 24:
		main._add_trap("glue", Vector2i(2 + i % 8, 20 + i / 8))
	check(plain_price == int(main.traps_data.spikes.cost) and main.price("spikes")[1] == roundi(plain_price * 1.3), "ten traps too many: %d instead of %d" % [main.price("spikes")[1], plain_price])
	quiet(5)
	# The controls page tells of every key there is, and by its right name
	var told := {}
	for g: Dictionary in main.controls:
		for l: Array in g.lines:
			for a: String in l[2]:
				told[a] = true
				var key: InputEvent = InputMap.action_get_events(a)[0]
				if key is InputEventKey and not InputMap.action_get_events(a).any(func(e: InputEvent) -> bool: return e is InputEventMouseButton):
					check(OS.get_keycode_string(key.physical_keycode) in l[0].replace("Esc", "Escape") or a.begins_with("zoom"), "the page has the right key for %s" % a)
	var silent := InputMap.get_actions().filter(func(a: StringName) -> bool: return not a.begins_with("ui_") and not a.begins_with("spatial") and not told.has(String(a)))
	check(silent == [&"accept", &"tester"], "no key is left out: %s" % [silent])
	# What is on the screen: no key for two things, no card bigger than the window
	main.run.paths = {"hex": 9}
	main.bones = 30
	var said := {}
	var twice := []
	main.choose("")
	for act_: Array in main._actions():
		var k: String = act_[1]
		if said.has(k):
			twice.append(k)
		said[k] = true
	check(said.size() > 3 and twice.is_empty(), "every key on the left wall once: %s, twice %s" % [said.keys(), twice])
	main.run.rooms.workshop = 1
	main.run.hired = {"kobold": 6}
	main.run.eggs = 30
	# Every page of the story, as long as it gets, fits and says who speaks
	var who_: Dictionary = main.ui._who.pages
	for n in main.nights.size():
		for k: String in ["card", "won", "lost"]:
			var id := "n%d_%s" % [n + 1, k]
			var text: String = main.nights[n][k]
			var said_: int = Array(text.split("\n\n")).filter(func(t: String) -> bool: return "\"" in t).size()
			main.ui.page("The Hoard Is Safe", id, text, [["Dig a room", main.ui.close]], "Nilbog puts on the longest name there is (legendary)\n\nPants collected: 100     Best chain: x9.9     Golden eggs: 30")
			await process_frame
			await process_frame
			check(main.ui._panel.size.y <= 720.0 and said_ == who_.get(id, []).size(), "%s: %d speak, %d named, %d high" % [id, said_, who_.get(id, []).size(), main.ui._panel.size.y])
	for card: Callable in [main.open_trips, main._controls, main.level_up]:
		card.call(func() -> void: pass)
		await process_frame
		await process_frame
		if main.ui.board == null:
			check(main.ui._panel.size.y <= 720.0 and main.ui._panel.size.x <= 1280.0, "%s fits the window: %s" % [card.get_method(), main.ui._panel.size])
			continue
		for b_: Node in main.ui.board._page.get_children():
			check(Rect2(0, 0, 1280, 720).encloses((b_ as Control).get_rect()), "%s: everything in the window: %s" % [card.get_method(), (b_ as Control).get_rect()])
	# Between two nights nothing moves: poor or rich, with something to dig or without
	var places_ := func() -> Dictionary:
		var all_ := {"go": main.ui.board.go.get_rect()}
		for k: String in main.ui.board.tiles:
			all_[k] = main.ui.board.tiles[k].get_rect()
		return all_
	main.run.digs = 0
	main._dig()
	var poor_: Dictionary = places_.call()
	check(main.ui.board.go.disabled and not main.ui.board.tiles.kitchen.disabled, "first he digs")
	main.run.digs = 2
	main.run.step = "skill"
	main.run.xp = 900.0
	main.run.eggs = 30
	main.run.rooms = {"workshop": 5, "kitchen": 3}
	main.level_up()
	check(places_.call() == poor_ and poor_.size() == 12, "every tile stays where it was")
	check(not main.ui.board.go.disabled and main.ui.board.tiles.kitchen.disabled and not main.ui.board.tiles.forge.disabled, "then the way is open")
	var page_: Board = main.ui.board
	page_.tiles.trips.pressed.emit()
	check(main.ui.board != page_ and main.ui.board.tiles.has("back_mine"), "one page at a time")
	main.ui.board.go.pressed.emit()
	check(main.ui.board.tiles.has("trips") and main.phase == "skill", "and back again")
	main.ui.close()

extends SceneTree
## Murphy plays some of the nights: -s tests/campaign.gd -- <seed> <from> <to> [pan|rock|hex|any] [house]
## Words with a = change something first: skill=average, or a number of tuning.json such as tougher_faster=0.2
## A leg that starts later gets what a player has by then. Passed = she gets through without getting stuck.

const MOST := 600          # seconds in one place: no raid takes that long, somebody is stuck

func _report(main: Node) -> void:
	print("FAIL STUCK in %s, night %d: loot %d, still to come %d and %d, featured %s, paused %s, card %s, Nilbog up %s at %s" % [main.phase, int(main.run.night) + 1, main.loot, main._file.size(), main._parties.size(), main._featured, paused, main.ui.card_open(), main.nilbog.up(), main.nilbog.position])
	for h: Hero in main.heroes:
		var of := {}
		for p: Dictionary in h.get_property_list():
			if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and p.type in [TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING, TYPE_VECTOR3, TYPE_VECTOR2I, TYPE_PACKED_VECTOR3_ARRAY]:
				of[p.name] = h.get(p.name)
		print("   ", h.title, " up ", h.is_up(), " at ", h.position, " in rock ", main.house.grid.is_point_solid(main.house.cell(h.position)), " ", of)

func _initialize() -> void:
	_run()

func _run() -> void:
	var a := PackedStringArray()
	var changed := {}
	for word in OS.get_cmdline_user_args():
		if "=" in word:
			changed[word.get_slice("=", 0)] = word.get_slice("=", 1)
		else:
			a.append(word)
	var from := int(a[1])
	var to := int(a[2])
	seed(int(a[0]) * 10 + from)
	Engine.physics_ticks_per_second = 30   # half the steps, the same rules, twice as quick
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.watch()
	for what: String in changed:
		if what == "skill":
			main.murphy.skill = Murphy.SKILLS[changed[what]]
		else:
			assert(main.tuning.has(what), "no such number: " + what)
			main.tuning[what] = float(changed[what])
	if a.size() > 3 and a[3] != "any":
		main.murphy.path = a[3]
	main.save_path = "user://test-campaign-%s-%d-%d.json" % [a[0], from, OS.get_process_id()]
	var map := {}   # 5th word: 0 to 2 for a ready-made house, more for one dug by chance
	if a.size() > 4 and int(a[4]) < main.maps.size():
		map = main.maps[int(a[4])]
	elif a.size() > 4:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(a[4])
		map = Plan.random(Plan.FIRST, main.rooms, rng).to_map()
	main.new_game(map)
	if from > 1:
		main.run.night = from - 1
		main.run.scrap = 90 + 300 * (from - 1)   # as much as his traps would be worth by now
		main.run.mushrooms = 4
		var points := int(from * 1.3)
		for i in points:
			main.run.xp += Powers.need(i)
		main.run.paths[main.murphy.path] = mini(points, 9)
		main.share_stats()
		main.run.eggs = 4 * (from - 1)
		while main.murphy._shop():
			pass
		var dug: Array = Plan.FIRST
		dug.shuffle()
		for i in from - 1:
			main.run.rooms[dug[i % 4]] = 1 + i / 4
		for i in from - 1:
			main.own(main.nights[i].gear, int(main.tuning.prize_rarity[i]))
		main.start_night()
	var ticks := 0
	var told := 0
	var total := 0
	var in_ := 0
	var was_ := ""
	while ticks < 30 * 60 * 60:
		await physics_frame
		ticks += 1
		in_ = in_ + 1 if main.phase == was_ else 0
		was_ = main.phase
		if ticks % 1800 == 0:   # a sign of life: the last one says where it was when it stopped
			print("  . %d min: %s %ds, %d heroes, loot %d, %d nodes" % [ticks / 1800, main.phase, in_ / 30, main.heroes.size(), main.loot, get_node_count()])
		if in_ in [30 * MOST, 30 * (MOST + 5)]:   # twice, to see who moves
			_report(main)
		if in_ > 30 * (MOST + 5):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(main.save_path))
			quit(1)
			return
		if main.murphy.story.size() > told:
			var s: Array = main.murphy.story[told]
			told += 1
			total += s[2]
			print("  n%d %s %3d s  hoard %d  pants %d  chain x%.1f  traps %d  scrap %d  pan %d  eggs %d  hands %d  bag %s  undead %s%s" % [s[0], "won " if s[1] else "LOST", s[2], s[3], s[4], s[5], main.traps.size(), main.scrap, main.run.pan, main.eggs, main.run.hired.values().reduce(func(n: int, v: Variant) -> int: return n + int(v), 0), "".join(main.run.bag.map(func(it: Dictionary) -> String: return "jcurel"[int(it.r)])), main.run.raised.values(), " ARMOUR" if main.run.bone_armour else ""])
			var who: Array = Hero.ledger.keys()
			var all: float = Hero.ledger.values().reduce(func(n: float, v: Array) -> float: return n + float(v[0]), 0.0)
			who.sort_custom(func(one: String, two: String) -> bool: return Hero.ledger[one][0] > Hero.ledger[two][0])
			print("  by%d %s" % [s[0], ", ".join(who.slice(0, 14).map(func(w: String) -> String: return "%s %d%%" % [w.replace(" ", "_"), roundi(100.0 * float(Hero.ledger[w][0]) / maxf(0.01, all))]))])
			Hero.ledger.clear()
			if s[0] == to and (s[1] or told > 1 and main.murphy.story[told - 2][0] == to):
				break
	print("campaign %s %s, level %d, nights %d to %d: %d played, %.1f minutes" % [a[0], main.murphy.path, main.powers.earned() + 1, from, to, told, total / 60.0])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.save_path))
	quit(0 if ticks < 30 * 60 * 60 else 1)

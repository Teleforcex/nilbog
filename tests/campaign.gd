extends SceneTree
## Murphy plays some of the nights: -s tests/campaign.gd -- <seed> <from> <to> [pan|rock|hex|any] [house]
## A leg that starts later gets what a player has by then. Passed = she gets through without getting stuck.

func _initialize() -> void:
	_run()

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var from := int(a[1])
	var to := int(a[2])
	seed(int(a[0]) * 10 + from)
	Engine.physics_ticks_per_second = 30   # half the steps, the same rules, twice as quick
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.watch()
	if a.size() > 3 and a[3] != "any":
		main.murphy.path = a[3]
	main.save_path = "user://test-campaign-%s-%d-%d.json" % [a[0], from, OS.get_process_id()]
	var map := {}   # 5th word: 0 to 2 for a ready-made house, more for one dug by chance
	if a.size() > 4 and int(a[4]) < main.maps.size():
		map = main.maps[int(a[4])]
	elif a.size() > 4:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(a[4])
		map = Plan.random(main.rooms.keys(), main.rooms, rng).to_map()
	main.new_game(map)
	if from > 1:
		main.run.night = from - 1
		main.run.scrap = 90 + 300 * (from - 1)   # as much as his traps would be worth by now
		main.run.mushrooms = 4
		var points := int(from * 1.3)
		for i in points:
			main.run.xp += Powers.need(i)
		main.run.paths[main.murphy.path] = mini(points, 8)
		main.share_stats()
		main.run.eggs = 4 * (from - 1)
		while main.murphy._shop():
			pass
		var dug: Array = main.rooms.keys()
		dug.shuffle()
		for i in from - 1:
			main.run.rooms[dug[i % 4]] = 1 + i / 4
		for i in from - 1:
			main.own(main.nights[i].gear, int(main.tuning.prize_rarity[i]))
		main.start_night()
	var ticks := 0
	var told := 0
	var total := 0
	while ticks < 30 * 60 * 60:
		await physics_frame
		ticks += 1
		if main.murphy.story.size() > told:
			var s: Array = main.murphy.story[told]
			told += 1
			total += s[2]
			print("  n%d %s %3d s  hoard %d  pants %d  chain x%.1f  traps %d  scrap %d  pan %d  bag %s  undead %s%s" % [s[0], "won " if s[1] else "LOST", s[2], s[3], s[4], s[5], main.traps.size(), main.scrap, main.run.pan, "".join(main.run.bag.map(func(it: Dictionary) -> String: return "jcurel"[int(it.r)])), main.run.raised.values(), " ARMOUR" if main.run.bone_armour else ""])
			if s[0] == to and (s[1] or told > 1 and main.murphy.story[told - 2][0] == to):
				break
	print("campaign %s %s, level %d, nights %d to %d: %d played, %.1f minutes" % [a[0], main.murphy.path, main.powers.earned() + 1, from, to, told, total / 60.0])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.save_path))
	quit(0 if ticks < 30 * 60 * 60 else 1)

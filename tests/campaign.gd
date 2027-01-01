extends SceneTree
## Murphy plays some of the nights: -s tests/campaign.gd -- <seed> <from> <to> [pan|rock|hex]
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
	if a.size() > 3:
		main.murphy.path = a[3]
	main.save_path = "user://test-campaign-%s-%d-%d.json" % [a[0], from, OS.get_process_id()]
	main.new_game()
	if from > 1:
		main.run.night = from - 1
		main.run.scrap = 90 * from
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
			main.run.gear[main.gear[main.nights[i].gear].slot] = main.nights[i].gear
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
			print("  n%d %s %3d s  hoard %d  pants %d  chain x%.1f  traps %d  scrap %d" % [s[0], "won " if s[1] else "LOST", s[2], s[3], s[4], s[5], main.traps.size(), main.scrap])
			if s[0] == to and (s[1] or told > 1 and main.murphy.story[told - 2][0] == to):
				break
	print("campaign %s %s, level %d, nights %d to %d: %d played, %.1f minutes" % [a[0], main.murphy.path, main.powers.earned() + 1, from, to, told, total / 60.0])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.save_path))
	quit(0 if ticks < 30 * 60 * 60 else 1)

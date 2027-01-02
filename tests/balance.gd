extends SceneTree
## One whole game by one of the three bots, for tools/balance.py: -s tests/balance.gd -- <good|average|clumsy> <seed> [tuning as json]
## Prints a line of json for each night played. Three losses in a row on one night: she gives up.

func _initialize() -> void:
	_run()

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	seed(int(a[1]) * 7 + Murphy.SKILLS.keys().find(a[0]))
	Engine.physics_ticks_per_second = 30
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	if a.size() > 2:   # to try a number before it goes into the game
		main.tuning.merge(JSON.parse_string(a[2]), true)
	main.watch()
	main.murphy.skill = Murphy.SKILLS[a[0]]
	main.save_path = "user://balance-%d.json" % OS.get_process_id()
	main.new_game(main.maps[int(a[1]) % main.maps.size()])
	Hero.ledger = {}
	var told := 0
	var lost := 0
	var standing := {}
	var seen := ""
	for tick in 30 * 60 * 120:
		await physics_frame
		if main.phase != seen:
			seen = main.phase
			if seen == "raid":
				standing = {}
				for t: Trap in main.traps.values():
					for k: String in t.kinds():
						standing[k] = int(standing.get(k, 0)) + 1
		if main.murphy.story.size() <= told:
			continue
		var s: Array = main.murphy.story[told]
		told += 1
		lost = 0 if s[1] else lost + 1
		var run: Dictionary = main.run
		print("NIGHT " + JSON.stringify({"who": a[0], "seed": int(a[1]), "night": s[0], "won": s[1], "seconds": s[2], "hoard": s[3], "beaten": s[4], "level": main.powers.earned() + 1, "path": main.murphy.path,
			"purse": main.wealth().reduce(func(d: Dictionary, w: Array) -> Dictionary: d[w[0]] = w[1]; return d, {}), "rooms": run.rooms, "hired": run.hired, "pan": main.pan_rank(), "rocks": main.rock_rank(), "standing": standing, "ledger": Hero.ledger}))
		Hero.ledger = {}
		if s[0] == main.nights.size() and s[1] or lost >= 3:
			break
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.save_path))
	quit()

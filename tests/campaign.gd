extends SceneTree
## Murphy plays all nine nights. godot --headless --path . --fixed-fps 60 -s tests/campaign.gd -- <seed>

func _initialize() -> void:
	_run()

func _run() -> void:
	var n := int(OS.get_cmdline_user_args()[0])
	seed(n)
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.watch()
	main.save_path = "user://test-campaign-%d.json" % n
	var ticks := 0
	while main.murphy.finished == 0 and ticks < 60 * 60 * 100:
		await physics_frame
		ticks += 1
	var total := 0
	var line := ""
	for s in main.murphy.story:
		total += s[2]
		line += "  n%d %s %ds hoard %d pants %d x%.1f\n" % [s[0], "won" if s[1] else "LOST", s[2], s[3], s[4], s[5]]
	print("campaign %d: %d games finished, %d nights played, %d minutes of play\n%s" % [n, main.murphy.finished, main.murphy.story.size(), total / 60, line])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.save_path))
	quit(0 if main.murphy.finished == 1 else 1)

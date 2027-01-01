extends SceneTree
## Pictures of Murphy playing: godot --path . --fixed-fps 15 -s tests/shots.gd -- <folder> <name> <seconds into the raid>

func _initialize() -> void:
	_run()

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	seed(3)
	RenderingServer.render_loop_enabled = false   # draw only what is saved
	var main: Node = load("res://main.tscn").instantiate()
	main.save_path = "user://shots-%s.json" % a[1]
	root.add_child(main)
	await process_frame
	if float(a[2]) >= 0.0:
		main.watch()
		while main.phase != "raid":
			await process_frame
		for i in int(float(a[2]) * 15):
			await process_frame
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0].path_join(a[1] + ".png"))
	quit()

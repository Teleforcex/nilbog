extends SceneTree
## Pictures: godot --path . --fixed-fps 15 -s tests/shots.gd -- <folder> <night 1-7>   (0 = title)

func _initialize() -> void:
	_run()

func snap(name: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].path_join(name + ".png"))
	RenderingServer.render_loop_enabled = false  # draw only what is saved

func wait(s: float) -> void:
	for i in int(s * 15):  # run with --fixed-fps 15
		await process_frame

func _run() -> void:
	var n := int(OS.get_cmdline_user_args()[1])
	seed(n)
	var main: Node = load("res://main.tscn").instantiate()
	main.save_path = "user://shots-%d.json" % n
	main.tuning.customer_walk_speed = 6.0
	RenderingServer.render_loop_enabled = false
	root.add_child(main)
	for l in main.world.lamps.slice(1):  # software rendering: one shadow is enough
		l.shadow_enabled = false
	await wait(0.5)
	if n == 0:
		await snap("0-title")
		quit()
		return
	main.state.night = n - 1
	if n == 7:
		main.nights[6].queue = ["mam"]
	main.begin_night()
	await wait(0.3)
	await snap("%d-note" % n)
	main.open_desk()
	var full: int = mini(main.nights[n - 1].at_once, main.nights[n - 1].queue.size())
	while main.line.filter(func(c: Customer) -> bool: return c.waiting).size() < full:
		await physics_frame
	await wait(1.2)
	await snap("%d-desk" % n)
	main.player.rotation.y = PI
	main.player.position = Vector3(0, 0.05, 0.4)
	await wait(0.6)
	await snap("%d-stock" % n)
	if n == 7:
		main._end("collected")
		await snap("7-ending")
	elif n == 2:
		for who in main.line.duplicate():
			main._on_given(who, main.stock.get_child(0))
		main._print_paper()
		await wait(0.3)
		await snap("2-paper")
	quit()

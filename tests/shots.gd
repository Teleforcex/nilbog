extends SceneTree
## Pictures of Murphy playing: godot --path . --fixed-fps 15 -s tests/shots.gd -- <folder> <name> <night> <seconds into the raid>
## Name "title", "card", "dig", "trap" or "king" for those scenes.

var main: Node

func _initialize() -> void:
	_run()

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	seed(3)
	RenderingServer.render_loop_enabled = false   # draw only what is saved
	main = load("res://main.tscn").instantiate()
	main.save_path = "user://shots-%s.json" % a[1]
	root.add_child(main)
	await process_frame
	var night := int(a[2])
	main.run.night = night - 1
	main.run.scrap = 110 * night
	main.run.mushrooms = 4
	main.run.skills = ["taunt", "toss"]
	for i in night - 1:
		main.run.rooms[main.rooms.keys()[i % 4]] = 1 + i / 4
		main.run.gear[main.gear[main.nights[i].gear].slot] = main.nights[i].gear
	if a[1] != "title":
		main.start_night()
	if a[1] == "dig":
		main._dig()
	elif a[1] not in ["title", "card"]:
		main.murphy = Murphy.new()
		main.murphy.game = main
		main.nilbog.steer = Vector2.ZERO
		main.add_child(main.murphy)
		while main.phase != "raid":
			await process_frame
		if a[1] == "king":
			main._parties.clear()
		for i in int(float(a[3]) * 15):
			await process_frame
		if a[1] == "trap":
			main._trap_card(main.traps.values()[2])
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0].path_join(a[1] + ".png"))
	quit()

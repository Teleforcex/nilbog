extends SceneTree
## Pictures of the trial room: -s tests/room.gd -- <folder> <scene> [--room]   scenes: wide, fight, slam, traps, menu, props, level, hex
var main: Node

func _initialize() -> void:
	_run()

func ticks(n: int) -> void:
	for i in n:
		await physics_frame

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	seed(4)
	RenderingServer.render_loop_enabled = false
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.new_game()
	main.start_prep()
	main.nilbog.steer = Vector2.ZERO
	main.nilbog.position = Vector3(5, 0, 8.4)
	for t in [["glue", Vector2i(6, 7)], ["spikes", Vector2i(6, 9)], ["feathers", Vector2i(4, 9)]]:
		main.place(t[0], t[1])
	if a[1] == "wide":
		main.camera.fov = 52
	elif a[1] == "traps":
		main.scrap = 90
		main.choose("spikes")
	elif a[1] == "props":   # all six, and the hoard
		main.run.night = 8
		main.nilbog.position = Vector3(11, 0, 9)
		var i := 0
		for k in main.traps_data:
			main._add_trap(k, Vector2i(9 + (i % 3) * 2, 8 + (i / 3) * 2))
			i += 1
		await ticks(30)
	elif a[1] == "level":
		main.run.xp = 900.0
		main.run.paths = {"hex": 3, "pan": 1}
		main.level_up()
	elif a[1] == "wardrobe":
		for id in ["pointy", "helmet", "beard", "shield", "trousers", "pauldrons", "slippers"]:
			main.own(id)
		main.open_bag(main.title)
	elif a[1] == "loot":
		for id in ["pointy", "beard", "pauldrons"]:
			main.own(id)
		main.start_raid()
		main._party_wait = 999.0
		main._file.clear()
		var k := 0
		for cls in ["rogue", "wizard", "cleric", "knight", "volunteer"]:
			var who: Hero = main.enter(cls, "rookie")
			who.position = Vector3(6.2 + 0.95 * k, 0, 6.4 + (k % 2) * 1.1)
			who.set_physics_process(false)
			k += 1
		main.lay_gear("mitre", Vector3(6, 0, 9))
		await ticks(20)
	elif a[1] == "hex":
		main.run.paths = {"hex": 8, "pan": 3}
		main._dress()
		main.start_raid()
		main._party_wait = 999.0
		main._file.clear()
		for i in 3:
			main.enter("fighter", "rookie").position = Vector3(7.0 + 0.8 * i, 0, 7.6 + i * 0.5)
		main.powers.cloud(Vector3(7.6, 0, 8))
		main.powers.possess()
		await ticks(45)
	elif a[1] == "menu":
		main.scrap = 90
		await ticks(20)
		main.trap_menu(main.traps.values()[1])
	else:
		main.start_raid()
		main._parties = [[["fighter", "rookie"]]]
		main._party_wait = 999.0
		main._file.clear()
		for i in 3:
			var h: Hero = main.enter("fighter", "rookie")
			h.position = Vector3(5.9 + 0.3 * i, 0, 7.6 + i * 0.9)
		main.nilbog.facing = Vector3.RIGHT
		main.nilbog.full = 200.0
		main.nilbog.health = 200.0
		main._holding = false
		for i in (52 if a[1] == "slam" else 22):
			main.nilbog.swing()
			main.nilbog.facing = Vector3.RIGHT
			await physics_frame
	await ticks(1 if a[1] in ["fight", "slam"] else 30)
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0].path_join("r-%s.png" % a[1]))
	quit()

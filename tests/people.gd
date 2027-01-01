extends SceneTree
## The heroes side by side: -s tests/people.gd -- <picture.png> [idle|run|strike|under]   or   ... gear

func _initialize() -> void:
	_run()

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var w := Node3D.new()
	root.add_child(w)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("14100d")
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("8090b0")
	e.environment.ambient_light_energy = 0.7
	w.add_child(e)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 0.5, 0)
	sun.light_color = Color("ffc898")
	sun.light_energy = 1.3
	w.add_child(sun)
	var heroes: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/heroes.json"))
	var how: String = a[1] if a.size() > 1 else "idle"
	var sets := [[], ["helmet", "shield", "boots"], ["hood", "slippers", "trousers"], ["pointy", "beard", "apron"], ["mitre", "pauldrons", "cape"], ["straw"], ["bucket"]]
	await process_frame
	var i := 0
	for id in heroes if how != "gear" else sets:
		var fig := Figure.new()
		w.add_child(fig)
		if how == "gear":
			fig.build({"figure": "goblin", "height": 1.02, "tool": "pan"})
			fig.outfit(id.map(func(g: String) -> String: return "gear_" + g))
			fig.scale = Vector3.ONE * 1.6
		else:
			fig.build(heroes[id])
			if how == "under":
				for s in ["crown", "robe", "pants"] if id == "king" else ["pants"]:
					fig.take_off(s, w)
		fig._anim.play(how if how in ["run", "strike"] else "idle")
		fig._anim.seek(0.3, true)
		fig._anim.speed_scale = 0.0
		fig.position.x = i * 1.35 - 4.05
		fig.rotation.y = 0.35 - i * 0.1
		i += 1
	var c := Camera3D.new()
	w.add_child(c)
	c.fov = 30
	c.position = Vector3(0, 2.0, 10.2)
	c.rotation.x = -0.1
	for k in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	quit()

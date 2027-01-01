extends SceneTree
## Nilbog and what his levels dress him in: -s tests/looks.gd -- <picture.png> [idle|run|heavy]

func _initialize() -> void:
	_run()

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var w := Node3D.new()
	root.add_child(w)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("0c0907")
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("8090b0")
	e.environment.ambient_light_energy = 0.6
	w.add_child(e)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	ground.mesh.size = Vector2(12, 8)
	var mud := StandardMaterial3D.new()
	mud.albedo_texture = load("res://textures/brown_mud_dry-Diffuse.jpg")
	mud.uv1_scale = Vector3(4, 3, 1)
	mud.albedo_color = Color(0.5, 0.45, 0.4)
	ground.material_override = mud
	w.add_child(ground)
	var looks := {
		"Level 1": [],
		"Pan": ["pan"],
		"Rock": ["rock"],
		"Hex": ["hex"],
		"Beat the king": ["king"]}
	var i := 0
	for title in looks:
		var fig := Figure.new()
		w.add_child(fig)
		fig.build({"figure": "goblin", "height": 1.02, "tool": "pan"})
		fig.outfit(fig._meshes.map(func(m: MeshInstance3D) -> String: return m.name).filter(func(n: String) -> bool: return looks[title].any(func(k: String) -> bool: return n.begins_with(k))))
		fig.set_process(false)
		fig._anim.play(a[1] if a.size() > 1 else "idle")
		fig._anim.seek(0.25, true)
		fig._anim.speed_scale = 0.0
		fig.position.x = i * 0.96 - 1.92
		fig.rotation.y = 0.75 - i * 0.14
		var l := OmniLight3D.new()
		l.position = fig.position + Vector3(0.5, 1.6, 1.3)
		l.light_color = Color("ffb880")
		l.omni_range = 3.0
		l.light_energy = 1.5
		w.add_child(l)
		var t := Label3D.new()
		t.text = title
		t.font_size = 64
		t.pixel_size = 0.0016
		t.position = fig.position + Vector3(0, 1.62, 0)
		w.add_child(t)
		i += 1
	var c := Camera3D.new()
	w.add_child(c)
	c.fov = 21
	c.position = Vector3(0, 1.3, 7.4)
	c.rotation.x = -0.09
	for k in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0])
	quit()

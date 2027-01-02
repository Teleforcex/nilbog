extends SceneTree
## Draws the small pictures of everything he can wear: -s tests/icons.gd -- <folder>   Needs a screen (xvfb-run).

func _initialize() -> void:
	_run()

func _run() -> void:
	var to: String = OS.get_cmdline_user_args()[0]
	await process_frame
	var view := SubViewport.new()
	view.size = Vector2i(128, 128)
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	for l in [[Vector3(-0.7, 0.6, 0), "ffe8c8", 2.2], [Vector3(-0.2, -2.2, 0), "90a8e0", 1.1]]:
		var light := DirectionalLight3D.new()
		light.rotation = l[0]
		light.light_color = Color(l[1])
		light.light_energy = l[2]
		view.add_child(light)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("b0a8a0")
	env.environment.ambient_light_energy = 0.8
	view.add_child(env)
	var eye := Camera3D.new()
	eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	view.add_child(eye)
	var him := Figure.new()
	view.add_child(him)
	him.build({"figure": "goblin", "height": 1.02})
	him.set_process(false)
	him._anim.stop()
	him._bones.reset_bone_poses()
	var gear: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/gear.json"))
	for id: String in gear:
		var piece := "king_crown" if id == "crown" else "gear_" + id
		var found := false
		him.outfit([piece])
		if gear[id].has("hat"):
			var box := AABB()
			for m: MeshInstance3D in him._hats[piece].find_children("*", "MeshInstance3D", true, false):
				var its: AABB = m.global_transform * m.get_aabb()
				box = its if box.size == Vector3.ZERO else box.merge(its)
			for m: MeshInstance3D in him._meshes:
				m.hide()
			_frame(eye, box, false)
			await _shoot(view, "%s/%s.png" % [to, id])
			continue
		if gear[id].has("as"):
			piece = "gear_" + String(gear[id].as)
		for m: MeshInstance3D in him.find_children("*", "MeshInstance3D", true, false):
			m.visible = false      # the pan in his hand, and whatever else he carries
		for m: MeshInstance3D in him._meshes:
			m.visible = m.name == piece or piece == "gear_greased" and m.name == "boxers"
			if m.visible:
				found = true
				_frame(eye, m.global_transform * m.get_aabb(), gear[id].slot == "back")
				if gear[id].slot in ["hands", "ring"]:   # his hands hang lower than the model says
					var bone := "hand_L" if gear[id].slot == "hands" else "index_1_L"
					var at: Vector3 = (him._bones.global_transform * him._bones.get_bone_global_pose(him._bones.find_bone(bone))).origin
					var wide := 0.34 if gear[id].slot == "hands" else 0.11
					_frame(eye, AABB(at - Vector3(wide, wide * (1.3 if gear[id].slot == "hands" else 1.0), wide) / 2, Vector3.ONE * wide), false)
		if not found:
			printerr("no model for " + id)
		await _shoot(view, "%s/%s.png" % [to, id])
	him.queue_free()
	await process_frame
	var pan := Shapes.prop("pan1")
	view.add_child(pan)
	pan.rotation = Vector3(0, 0.5, -0.6)
	_frame(eye, AABB(Vector3(-0.55, -0.05, -0.3), Vector3(1.1, 1.3, 0.6)), false)
	await _shoot(view, to + "/pan.png")
	pan.queue_free()
	var rock := Shapes.part({"shape": "sphere", "size": [0.5, 0.42, 0.46], "at": [0, 0, 0], "color": "8a7f74"})
	view.add_child(rock)
	_frame(eye, AABB(Vector3(-0.3, -0.25, -0.3), Vector3(0.6, 0.5, 0.6)), false)
	await _shoot(view, to + "/rock.png")
	quit()

func _frame(eye: Camera3D, box: AABB, behind: bool) -> void:
	var way := Vector3(0.45, 0.35, -1.0 if behind else 1.0).normalized()
	eye.size = maxf(box.size.y * 1.1 + box.size.z * 0.3, box.size.x * 1.15)
	eye.look_at_from_position(box.get_center() + way * 6.0, box.get_center())

func _shoot(view: SubViewport, path: String) -> void:
	for i in 6:
		await process_frame
	view.get_texture().get_image().save_png(path)

extends SceneTree
## Four looks for Nilbog to choose from: -s tests/looks.gd -- <picture.png>
var fig: Figure
func _initialize() -> void: _run()
func mat(c: String, metal := 0.0, rough := 0.85, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = Color(c); m.metallic = metal; m.roughness = rough; m.rim_enabled = true; m.rim = 0.4
	if glow > 0: m.emission_enabled = true; m.emission = Color(c); m.emission_energy_multiplier = glow
	return m
func hang(bone: String, mesh: Mesh, m: Material, at: Vector3, rot := Vector3.ZERO, size := Vector3.ONE) -> void:
	var sk: Skeleton3D = fig.find_children("*", "Skeleton3D", true, false)[0]
	var b: BoneAttachment3D = sk.get_node_or_null("x_" + bone)
	if b == null:
		b = BoneAttachment3D.new(); b.name = "x_" + bone; sk.add_child(b); b.bone_name = bone
		b.force_update_transform()
	var n := MeshInstance3D.new(); n.mesh = mesh; n.material_override = m; b.add_child(n)
	n.global_transform = fig.global_transform * Transform3D(Basis.from_euler(rot) * Basis.from_scale(size), at)
func cyl(top: float, bottom: float, h: float, open := false) -> CylinderMesh:
	var c := CylinderMesh.new(); c.top_radius = top; c.bottom_radius = bottom; c.height = h; c.cap_top = not open; c.cap_bottom = not open; return c
func ball(r: float, half := false) -> SphereMesh:
	var s := SphereMesh.new(); s.radius = r; s.height = r if half else r * 2; s.is_hemisphere = half; return s
func ring(i: float, o: float) -> TorusMesh:
	var t := TorusMesh.new(); t.inner_radius = i; t.outer_radius = o; return t
func tint(c: Color) -> void:
	for m: MeshInstance3D in fig._meshes:
		if m.name in ["Body"]:
			var k: StandardMaterial3D = m.mesh.surface_get_material(0).duplicate(); k.albedo_color = c; m.material_override = k
func _run() -> void:
	RenderingServer.render_loop_enabled = false
	await process_frame
	var w := Node3D.new(); root.add_child(w)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = 1; e.environment.background_color = Color("0c0907"); e.environment.ambient_light_source = 2; e.environment.ambient_light_color = Color("8090b0"); e.environment.ambient_light_energy = 0.5; w.add_child(e)
	var floor_ := MeshInstance3D.new(); floor_.mesh = PlaneMesh.new(); floor_.mesh.size = Vector2(12, 8); var fm := StandardMaterial3D.new(); fm.albedo_texture = load("res://textures/brown_mud_dry-Diffuse.jpg"); fm.uv1_scale = Vector3(4, 3, 1); fm.albedo_color = Color(0.5, 0.45, 0.4); floor_.material_override = fm; w.add_child(floor_)
	for i in 4:
		fig = Figure.new(); w.add_child(fig)
		fig.build({"figure": "goblin", "height": 1.2, "tool": "pan"})
		fig._anim.play("idle"); fig._anim.seek(0.0, true); fig._anim.speed_scale = 0.0
		var sk: Skeleton3D = fig.find_children("*", "Skeleton3D", true, false)[0]
		sk.force_update_all_bone_transforms()
		if i == 0:
			for b in ["head", "neck", "spine4", "spine2", "upperarm_L", "upperarm_R", "hip_L"]: print(b, (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b))).origin)
		look(i, fig)
		fig.position = Vector3(i * 1.02 - 1.53, 0, 0); fig.rotation.y = 0.35
		var l := OmniLight3D.new(); l.position = fig.position + Vector3(0.7, 1.7, 1.2); l.light_color = Color("ffb070"); l.omni_range = 3.5; l.light_energy = 1.6; w.add_child(l)
		var t := Label3D.new(); t.text = ["A  Scavenger", "B  Hoard King", "C  Kitchen Brute", "D  Hex Goblin"][i]; t.font_size = 64; t.pixel_size = 0.0017; t.position = fig.position + Vector3(0, 1.58, 0); w.add_child(t)
	var c := Camera3D.new(); w.add_child(c); c.fov = 21; c.position = Vector3(0, 1.3, 6.6); c.rotation.x = -0.1
	RenderingServer.render_loop_enabled = true
	for k in 3: await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]); quit()
func look(i: int, f: Figure) -> void:
	var sk: Skeleton3D = f.find_children("*", "Skeleton3D", true, false)[0]
	var p := func(b: String) -> Vector3: return f.global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b))).origin
	var head: Vector3 = p.call("head"); var chest: Vector3 = p.call("spine4"); var hip: Vector3 = p.call("spine2")
	var sl: Vector3 = p.call("upperarm_L"); var sr: Vector3 = p.call("upperarm_R")
	match i:
		0:
			var cloth := mat("4a3220")
			hang("head", ball(0.135), cloth, head + Vector3(0, 0.1, -0.035), Vector3(-0.3, 0, 0), Vector3(1, 1.1, 0.95))
			hang("head", cyl(0.0, 0.07, 0.2), cloth, head + Vector3(0, 0.17, -0.16), Vector3(-1.9, 0, 0))
			hang("spine4", ring(0.1, 0.17), cloth, chest + Vector3(0, 0.03, 0.0), Vector3(0.25, 0, 0), Vector3(1.1, 1.3, 1.0))
			hang("spine2", ball(0.08), mat("5c4026"), hip + Vector3(0.16, -0.02, 0.05), Vector3.ZERO, Vector3(1, 1.2, 0.8))
			hang("spine2", ball(0.06), mat("6a4a2c"), hip + Vector3(-0.16, -0.03, 0.06))
			hang("spine4", ball(0.19), mat("54402a"), chest + Vector3(0, -0.02, -0.25), Vector3.ZERO, Vector3(1.1, 1.25, 0.8))
			for k in 3: hang("spine4", cyl(0.012, 0.012, 0.34), mat(["8a8f98", "c8a040", "7a5a38"][k], 0.4), chest + Vector3(-0.1 + k * 0.1, 0.24, -0.27), Vector3(0.1, 0, 0.3 - k * 0.3))
		1:
			tint(Color(0.95, 0.9, 0.6))
			var gold := mat("e0a428", 0.35, 0.35)
			hang("head", cyl(0.125, 0.105, 0.07, true), gold, head + Vector3(0.0, 0.155, -0.03), Vector3(-0.15, 0, 0.14))
			for k in 6: hang("head", cyl(0.0, 0.026, 0.08), gold, head + Vector3(cos(k * TAU / 6) * 0.118, 0.215 + cos(k * TAU / 6) * 0.017, sin(k * TAU / 6) * 0.118 - 0.04), Vector3(0, 0, 0.14))
			var velvet := mat("5a1018"); velvet.cull_mode = BaseMaterial3D.CULL_DISABLED
			hang("spine4", cyl(0.14, 0.34, 0.85, true), velvet, chest + Vector3(0, -0.37, -0.2), Vector3(0.1, 0, 0), Vector3(1, 1, 0.45))
			hang("spine4", ring(0.1, 0.19), mat("c8bca4"), chest + Vector3(0, 0.05, 0), Vector3(0.25, 0, 0), Vector3(1.1, 1.4, 1))
			hang("spine4", ring(0.13, 0.155), gold, chest + Vector3(0, -0.05, 0.07), Vector3(1.1, 0, 0))
			hang("spine4", cyl(0.05, 0.05, 0.015), gold, chest + Vector3(0, -0.15, 0.17), Vector3(PI / 2, 0, 0))
			for k in 3: hang("spine2", cyl(0.008, 0.008, 0.12), mat("a89058", 0.4, 0.4), hip + Vector3(0.13 + k * 0.025, -0.07, 0.1), Vector3(0, 0, 0.15 * (k - 1)))
		2:
			f.scale = Vector3(1.22, 1.03, 1.22)
			tint(Color(0.7, 0.72, 0.6))
			var iron := mat("5a5c60", 0.45, 0.45)
			hang("head", ball(0.14, true), iron, head + Vector3(0, 0.13, -0.01), Vector3(-0.1, 0, 0), Vector3(1, 1.15, 1))
			hang("head", ring(0.13, 0.155), iron, head + Vector3(0, 0.135, -0.01), Vector3(-0.1, 0, 0))
			for s in [-1, 1]: hang("head", cyl(0.012, 0.012, 0.1), iron, head + Vector3(s * 0.18, 0.15, -0.01), Vector3(0, 0, PI / 2))
			for s in [sl, sr]:
				var tag := "upperarm_L" if s == sl else "upperarm_R"
				hang(tag, ball(0.12, true), iron, s + Vector3(signf(s.x) * 0.02, -0.01, 0), Vector3(0, 0, -signf(s.x) * 0.5))
				for k in 3: hang(tag, cyl(0.0, 0.02, 0.1), mat("c8c0b0"), s + Vector3(signf(s.x) * (0.01 + k * 0.045), 0.15 - k * 0.03, 0), Vector3(0, 0, -signf(s.x) * (0.1 + k * 0.4)))
			var apron := mat("7a6a54")
			hang("spine2", BoxMesh.new(), apron, hip + Vector3(0, -0.1, 0.16), Vector3(-0.05, 0, 0), Vector3(0.22, 0.32, 0.015))
			for k in 4: hang("spine2", ball(0.03), mat("5a0808"), hip + Vector3(-0.07 + k * 0.045, -0.03 - 0.05 * (k % 3), 0.17), Vector3.ZERO, Vector3(1, 1.3, 0.3))
			hang("spine4", BoxMesh.new(), mat("3a2618"), chest + Vector3(0, -0.06, 0.1), Vector3(0.1, 0, 0.8), Vector3(0.05, 0.36, 0.02))
		3:
			tint(Color(0.72, 0.85, 0.82))
			var bone := mat("c8bc9c")
			hang("head", ball(0.11), bone, head + Vector3(0, 0.055, 0.065), Vector3.ZERO, Vector3(0.95, 0.9, 0.75))
			hang("head", cyl(0.02, 0.06, 0.13), bone, head + Vector3(0, -0.005, 0.150), Vector3(1.9, 0, 0))
			for s in [-1, 1]:
				hang("head", ball(0.024), mat("70ff50", 0, 0.5, 3.0), head + Vector3(s * 0.042, 0.060, 0.135))
				hang("head", cyl(0.01, 0.022, 0.2), bone, head + Vector3(s * 0.1, 0.205, 0.010), Vector3(0, 0, -s * 0.5))
				hang("head", cyl(0.0, 0.014, 0.13), bone, head + Vector3(s * 0.165, 0.33, 0.010), Vector3(0, 0, s * 0.3))
				hang("head", cyl(0.0, 0.01, 0.1), bone, head + Vector3(s * 0.17, 0.255, 0.040), Vector3(0.9, 0, -s * 0.9))
			var rag := mat("201a24"); rag.cull_mode = BaseMaterial3D.CULL_DISABLED
			hang("spine4", cyl(0.13, 0.33, 0.8, true), rag, chest + Vector3(0, -0.34, -0.2), Vector3(0.1, 0, 0), Vector3(1, 1, 0.45))
			hang("spine4", ring(0.09, 0.19), rag, chest + Vector3(0, 0.05, 0), Vector3(0.25, 0, 0), Vector3(1.1, 1.6, 1))
			for k in 3: hang("spine2", ball(0.028), mat("60e040", 0, 0.3, 1.6), hip + Vector3(-0.12 + k * 0.12, -0.02, 0.15), Vector3.ZERO, Vector3(1, 1.5, 1))

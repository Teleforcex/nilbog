extends SceneTree
## Pictures for the guide page (tools/guide.py): -s tests/guide_pictures.gd -- guide/pictures   Needs a screen (xvfb-run).
## What has no model yet is left out; the page does without.

var _view := SubViewport.new()
var _eye := Camera3D.new()
var _to := ""
var _n := 0
var _env := Environment.new()

func _initialize() -> void:
	_run()

func _run() -> void:
	_to = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_to)
	await process_frame
	_stage()
	var traps: Dictionary = _read("traps")
	for id: String in traps:
		await _prop("trap-" + id, id, traps[id].has("wall"))
	_env.ambient_light_energy = 2.4   # much black iron, and seen from further off
	for id: String in _read("rooms"):
		await _prop("room-" + id, id, false, true)
	_env.ambient_light_energy = 0.8
	for it in [["scrap", "scrap"], ["bones", "bones"], ["mushrooms", "shrooms"], ["henrietta", "henrietta"]]:
		await _prop("thing-" + it[0], it[1])
	var bed := Spore.ring()
	_view.add_child(bed)
	_frame(_box(bed), 0.2)
	await _shoot("thing-spores")
	bed.free()
	var market: Dictionary = _read("market")
	for id: String in market:
		if id == "kobold" or id == "grub":
			var k := Beast.new()
			_view.add_child(k)
			k.build({"beast": id, "height": 0.85 if id == "kobold" else 0.3})
			k.hard_hat()
			k.rotation.y = 0.5
			k.set_process(false)
			_frame(_box(k))
			await _shoot("helper-" + id, true)
			k.free()
			continue
		await _prop("helper-" + id, id)
	for it in [["cousin", 0.86, "club", []], ["mender", 0.78, "hammer", ["gear_apron"]]]:   # as in cousin.gd and mender.gd
		if market.has(it[0]):
			var g := _goblin(it[1], it[2])
			g.outfit(it[3])
			g.hard_hat()
			await _person("helper-" + it[0], g, it[1])
	var kin: Dictionary = _read("kin")
	for id: String in kin:
		var g := _goblin(kin[id].height, "hammer" if id == "gremlin" else kin[id].get("tool", "club"))
		g.outfit(["gear_apron"] if id == "gremlin" else kin[id].get("wears", []))
		var faces: Dictionary = _read("face")
		g.face(faces.keys().reduce(func(all: Dictionary, k: String) -> Dictionary: all[k] = faces[k].of[0][1]; return all, {}).merged(kin[id].face, true))
		g.hard_hat(float(kin[id].get("hat", 1.0)))
		await _person("kin-" + id, g, kin[id].height)
	var egg := Shapes.part({"shape": "sphere", "size": [0.3, 0.4, 0.3], "at": [0, 0.2, 0], "color": "e8b030", "glow": 0.15})
	_view.add_child(egg)
	_frame(AABB(Vector3(-0.2, 0, -0.2), Vector3(0.4, 0.4, 0.4)))
	await _shoot("thing-eggs")
	egg.free()

	var heroes: Dictionary = _read("heroes")
	for id: String in heroes:
		if heroes[id].has("beast"):
			var b := Beast.new()
			_view.add_child(b)
			b.build(heroes[id])
			b.rotation.y = 0.5
			b.set_process(false)
			_frame(_box(b))
			await _shoot("hero-" + id, true)
			b.free()
			continue
		if not heroes[id].has("figure") or not Figure.WEARS.has(heroes[id].figure):
			continue
		var f := Figure.new()
		_view.add_child(f)
		f.build(heroes[id])
		await _person("hero-" + id, f, heroes[id].height)
	var levels: Dictionary = _read("levels")
	for id: String in levels.keys() + ["top"]:   # the same man four times, with the name over his head as in hero.gd
		var f := Figure.new()
		_view.add_child(f)
		var rank: Dictionary = levels.get(id, levels.veteran)
		f.build(heroes.fighter.merged(rank))
		f.rotation.y = 0.3
		var l := Label3D.new()
		l.text = "Brannick" if id == "top" else heroes.fighter.name
		l.font_size = 44 if id == "top" else 38   # a little larger than in the house, to be read here
		l.pixel_size = 0.0085
		l.outline_size = 12
		l.modulate = Color(Hero.NAMES[id])
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position.y = heroes.fighter.height + 0.3
		_view.add_child(l)
		_frame(AABB(Vector3(-0.8, 0, -0.2), Vector3(1.6, heroes.fighter.height + 0.6, 0.4)))
		await _shoot("rank-" + id, true)
		l.free()
		f.free()
	var undead: Dictionary = _read("undead")
	for id: String in undead:
		var m := Minion.new()
		m.kind = undead[id]
		m.whose = id
		_view.add_child(m)
		m.set_physics_process(false)
		m.scale = Vector3.ONE * float(undead[id].size)
		m.rotation.y = 0.35
		_frame(_box(m))
		await _shoot("undead-" + id, true)
		m.free()

	var him := _goblin(1.02, "pan")
	him.outfit([])
	await _person("nilbog", him, 1.02)
	_env.ambient_light_energy = 1.6
	var pans: Array = _read("pans")
	for i in pans.size():
		var g := _goblin(1.02, "pan")   # only he knows how to polish it
		g.pan_look(pans[i])
		var pan: Node3D = g._pan
		pan.reparent(_view, false)
		g.hide()
		g.set_process(false)
		pan.transform = Transform3D(Basis.from_euler(Vector3(0, 0.5, -0.6)), Vector3.ZERO)
		_frame(AABB(Vector3(-0.3, -0.05, -0.3), Vector3(1.15, 1.25, 0.6)))
		await _shoot("pan-%d" % i, true)
		pan.free()
		g.free()
	print("%d pictures" % _n)
	quit()

func _read(what: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % what))

func _stage() -> void:
	_view.size = Vector2i(256, 256)
	_view.transparent_bg = true
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	for l in [[Vector3(-0.7, 0.6, 0), "ffe0b8", 2.0], [Vector3(-0.2, -2.2, 0), "90a8e0", 1.0]]:
		var light := DirectionalLight3D.new()
		light.rotation = l[0]
		light.light_color = Color(l[1])
		light.light_energy = l[2]
		_view.add_child(light)
	var env := WorldEnvironment.new()
	env.environment = _env
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color("b0a8a0")
	_env.ambient_light_energy = 0.8
	_view.add_child(env)
	_eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	_view.add_child(_eye)

func _goblin(high: float, tool: String) -> Figure:
	var g := Figure.new()
	_view.add_child(g)
	g.build({"figure": "goblin", "height": high, "tool": tool})
	return g

func _prop(name: String, kind: String, wall := false, fit := false) -> void:
	if not ResourceLoader.exists("res://models/props/%s.glb" % kind):
		print("no model yet: " + name)
		return
	var p := Shapes.prop(kind)
	_view.add_child(p)
	var box := _box(p)
	if not wall and kind != "bell" and box.size.y > maxf(1.9, box.size.x * 1.6):   # it hangs: less rope, more trap
		box.size.y *= 0.62
	_frame(box, 0.25 if wall else 0.6)
	await _shoot(name, fit)
	p.free()

func _person(name: String, f: Figure, high: float) -> void:
	f.rotation.y = 0.3
	var wide := high * 1.06
	var box := AABB(Vector3(-wide / 2, -0.02, -0.2), Vector3(wide, high * 1.1, 0.4))
	if f._pan:   # the pan goes over his shoulder
		box = AABB(Vector3(-high * 0.95, -0.02, -0.2), Vector3(high * 1.5, high * 1.5, 0.4))
	_frame(box, 0.12)
	await _shoot(name, true)
	f.free()

func _box(n: Node3D) -> AABB:
	var all := AABB()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if m.visible:
			var b := m.global_transform * m.get_aabb()
			all = b if all.size == Vector3.ZERO else all.merge(b)
	return all

func _frame(box: AABB, above := 0.35) -> void:
	var way := Vector3(0.45, above, 1.0).normalized()
	_eye.look_at_from_position(box.get_center() + way * 9.0, box.get_center())
	var most := 0.0   # the corner that is furthest out decides
	for i in 8:
		var c := _eye.global_transform.affine_inverse() * box.get_endpoint(i)
		most = maxf(most, maxf(absf(c.x), absf(c.y)))
	_eye.size = most * 2.06

## fit: antlers, tools and halos stick out of the box, so look first from further off, then fill the picture with what was there.
func _shoot(name: String, fit := false) -> void:
	if fit:
		_eye.size *= 1.6
		for i in 5:
			await process_frame
		var used := _view.get_texture().get_image().get_used_rect()
		var one := _eye.size / _view.size.x   # a pixel, in metres
		var off := (Vector2(used.get_center()) - Vector2(_view.size) / 2.0) * one
		_eye.position += _eye.basis.x * off.x - _eye.basis.y * off.y
		_eye.size = maxi(used.size.x, used.size.y) * one * 1.06
	for i in 5:
		await process_frame
	_view.get_texture().get_image().save_png("%s/%s.png" % [_to, name])
	_n += 1

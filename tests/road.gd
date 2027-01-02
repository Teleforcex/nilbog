extends SceneTree
## The first mission from the first boot to the king's map, played by a machine that only walks, rolls and lays traps.
##   godot --headless --path . --fixed-fps 30 -s tests/road.gd

var bad := 0
var looked := 0

func check(ok: bool, what: String) -> void:
	looked += 1
	if not ok:
		bad += 1
		print("FAIL: " + what)

func _init() -> void:
	_go.call_deferred()

func _go() -> void:
	var main: Node = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	main.save_path = "user://road_test.json"
	root.add_child(main)
	await process_frame
	var code := FileAccess.get_file_as_string("res://scripts/road.gd")
	var lines: Dictionary = main.read_json("res://data/road.json")
	for id: String in lines:
		check('"%s"' % id in code, "the line %s is said somewhere" % id)
		check(ResourceLoader.exists("res://voices/road_%s.ogg" % id), "the line %s has a voice" % id)
		check(String(lines[id][1]).length() < 90, "the line %s fits" % id)
	var world: WorldEnvironment = main.house.find_children("*", "WorldEnvironment", true, false)[0]
	var air: Environment = world.environment
	var flat: int = main.ui.get_child_count()

	# Left in the middle: everything is as it was, and it waits for him
	main.settings.road = false
	main.new_game(main.maps[0], {}, true)
	check(main.phase == "road" and main.road != null and not main.house.visible, "a new game begins on the road")
	check(main.run.step == "road", "and that is written down")
	check(main.nilbog.doll.is_bare, "with empty hands")
	for i in 20: await physics_frame
	main._pause()
	check(paused and main.ui.card_open(), "one can stop there")
	main._resume()
	main.title()
	await process_frame
	check(main.road == null and main.house.visible and world.environment == air and not main.nilbog.doll.is_bare, "back to the title: the house is there again, and the pan")
	check(main.ui.get_child_count() == flat, "nothing is left on the screen: %d, %d" % [main.ui.get_child_count(), flat])
	main.go_on()
	check(main.phase == "road", "go on: on the road")

	# The whole of it
	var r: Road = main.road
	r.hurry = true
	var did := {}
	var n := 0
	while is_instance_valid(r) and main.phase == "road" and n < 9000:
		n += 1
		did[r.part] = true
		var at := r.at()
		var want := Vector3(r.wall + 1.0, 0, 0)
		for l: Array in Road.LOST:
			if r.has_node(NodePath(String(l[1]))):
				want = (r.get_node(NodePath(String(l[1]))) as Node3D).position
				break
		if r.part == 2:
			want = Road.BASKET
		if r.part == 3 and r.crowd_open and r.has_node("pan") and main.nilbog.doll.is_bare:
			want = Road.PAN + Vector3(0, 0, 0.3)
		for h in 2:
			if r.has_node("helmet%d" % h):
				want = (r.get_node("helmet%d" % h) as Node3D).position
		var way := want - at
		main.nilbog.steer = Vector2(way.x, way.z).normalized() if way.length() > 0.25 else Vector2.ZERO
		if r.part == 3 and not r.crowd_open and at.x > Road.CROWD - 1.5:
			if not did.has("stopped"):
				did.stopped = true
				for i in 30: await physics_frame
				check(r.at().x < Road.CROWD and not r.crowd_open, "nobody walks through the crowd")
			main.nilbog.dash()
		if r.part == 5 and not r.tools().is_empty():
			main.nilbog.steer = Vector2.ZERO
			if not did.has("wrong"):
				did.wrong = true
				r.choose("feathers")
				check(r.chosen == "", "the porridge comes first")
			r.choose(["glue", "feathers"][r.traps.size()])
			r.lay(Road.SPOTS[r.traps.size()] + Vector3(5, 0, 0))
			check(r.chosen != "", "not just anywhere")
			r.lay(Road.SPOTS[r.traps.size()])
		check(absf(at.z) < 6.0 and at.x < Road.HOLE.x + 4.0, "he stays on the road") if n % 50 == 0 else null
		await physics_frame
	check(main.phase == "card" and int(main.run.night) == 0, "it ends with night 1, after %d steps" % n)
	check(range(2, 8).all(func(p: int) -> bool: return did.has(p)), "all parts of it were seen: %s" % [did.keys()])
	check(main.settings.road and main.run.step == "", "seen, and written down")
	check(main.house.visible and world.environment == air and main.ui.get_child_count() == flat, "and nothing is left of it")
	check(main.nilbog.health == main.nilbog.full, "and he is well")
	main.nilbog.steer = null

	# The second time he may skip it
	main.new_game(main.maps[0], {}, true)
	check(main.phase != "road" and main.ui.card_open(), "the second time he is asked")
	main._road_done()
	check(main.phase == "card", "straight to the first night")
	main.new_game(main.maps[0])
	check(main.phase == "card", "bots and tests start at night 1")
	print("road: %d checks, %d failed" % [looked, bad])
	quit(1 if bad else 0)

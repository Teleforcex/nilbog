extends SceneTree
## Plays night 1. godot --headless --path . --fixed-fps 60 -s tests/run.gd -- <chain|none|pan|murphy>   Exit 0 = passed.

var failed := 0
var checked := 0

func check(ok: bool, what: String) -> void:
	checked += 1
	if not ok:
		failed += 1
		printerr("FAIL: " + what)

func _initialize() -> void:
	_run()

func _run() -> void:
	var how: String = OS.get_cmdline_user_args()[0]
	seed(7)
	var main: Node = load("res://main.tscn").instantiate()
	main.save_path = "user://test-%s.json" % how
	root.add_child(main)
	await process_frame
	check(main._way.size() > 25, "the hall is long enough, %d squares" % main._way.size())
	for n in main.nights:
		for p in n.parties + [[[n.featured.class, n.featured.level]]]:
			for h in p:
				check(main.heroes_data.has(h[0]) and main.levels.has(h[1]), "%s is a real hero" % [h])
	if how == "murphy":
		await murphy(main)
		return
	main.start_night()
	main.start_prep()
	var wall := Vector2i(5, 1)
	var way: PackedVector3Array = main._way
	check(not main.place("spikes", wall), "no trap in a wall")
	check(not main.place("spikes", main.house.loot_cells[0]), "no trap on the hoard")
	var spots: Array = [main.house.cell(way[8]), main.house.cell(way[9]), main.house.cell(way[10]), main.house.cell(way[18]), main.house.cell(way[19]), main.house.cell(way[20]), main.house.cell(way[27]), main.house.cell(way[28])]
	var kinds := ["glue", "feathers", "spikes", "spikes", "glue", "feathers", "spikes", "spikes"]
	var n := 0
	if how == "chain":
		for i in 3:
			check(main.place(kinds[i], spots[i]), "placed " + kinds[i])
			n += 1
		check(main.scrap == 20 and not main.place("glue", spots[0]), "paid 50, and one trap to a square")
		var before: int = main.scrap
		check(main.place("glue", Vector2i(2, 5)), "a spare trap")
		main.sell(Vector2i(2, 5))
		check(main.scrap == before - 6, "selling gives part back")
		main.choose("glue")
		check(Engine.time_scale == 1.0, "no slow time while preparing")
		main.choose("")
	main.start_raid()
	if how == "chain":
		main.choose("glue")
		check(Engine.time_scale < 1.0, "time slows while placing in a raid")
		main.choose("")
		check(Engine.time_scale == 1.0, "and goes back")
	if how == "pan":
		main.nilbog.position = way[4] + Vector3(0.6, 0, 0)
	var ticks := 0
	var knocked := [0]
	main.nilbog.knocked_out.connect(func() -> void: knocked[0] += 1)
	while main.phase == "raid" and ticks < 60 * 400:
		await physics_frame
		ticks += 1
		if how == "chain" and n < kinds.size() and main.scrap >= int(main.traps_data[kinds[n]].cost):
			main.place(kinds[n], spots[n])
			n += 1
		if how == "pan":
			for h in main.heroes:
				if h.state != "beaten" and h.position.distance_to(main.nilbog.position) < 1.6:
					main.nilbog.facing = (h.position - main.nilbog.position).normalized()
					main.nilbog.swing()
					break
	print("%s: %s after %d s, hoard %d, scrap %d, beaten %d, chain %.1f, knocked out %d" % [how, main.phase, ticks / 60, main.loot, main.scrap, main.beaten_count, main.best_chain, knocked[0]])
	if how == "none":
		check(main.phase == "lost", "with no traps the hoard is lost")
	elif how == "chain":
		check(main.phase == "won" and main.beaten_count >= 3, "chained traps win the night")
		check(main.best_chain > 1.5, "three traps chained")
		check(n > 3, "ants brought home scrap for more traps")
		check(ticks > 60 * 45, "the raid takes a while")
	else:
		check(main.beaten_count > 0, "the pan beats somebody")
	main.title()
	await process_frame
	check(main.heroes.is_empty() and main.traps.is_empty(), "the title screen is tidy")
	print("%s: %d checks, %d failed" % [how, checked, failed])
	quit(1 if failed or checked < 10 else 0)

func murphy(main: Node) -> void:
	main.watch()
	var used := {}
	for i in 60 * 420:
		await physics_frame
		for t in main.traps.values():
			used[t.kind] = true
		if main.murphy.nights == 2:
			break
	print("murphy: won %d of %d after nights, beaten %d, chain %.1f" % [main.murphy.wins, main.murphy.nights, main.beaten_count, main.best_chain])
	check(main.murphy.nights == 2, "Murphy finishes a night and starts the next by herself")
	check(used.size() == 3, "she uses every trap")
	check(main.beaten_count > 0, "she beats somebody")
	print("murphy: %d checks, %d failed" % [checked, failed])
	quit(1 if failed or checked < 8 else 0)

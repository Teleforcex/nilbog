extends SceneTree
## What is each trap worth? The same scrap for every kind, the same heroes, and nobody else in the house:
## godot --headless --path . --fixed-fps 60 -s tests/yard.gd -- [scrap] [night] [kinds...]
## Prints harm (1 = one hero emptied of health or nerve) for every 100 scrap, and how long the heroes were held up.

const LOT := [["fighter", "adventurer"], ["rogue", "adventurer"], ["cleric", "adventurer"], ["wizard", "adventurer"], ["fighter", "adventurer"], ["knight", "adventurer"]]

func _initialize() -> void:
	_run()

func _run() -> void:
	Engine.physics_ticks_per_second = 30
	var a := OS.get_cmdline_user_args()
	var main: Node = load("res://main.tscn").instantiate()
	main.save_path = "user://yard-%d.json" % OS.get_process_id()
	root.add_child(main)
	await process_frame
	var money := float(a[0]) if a.size() > 0 else 240.0
	var night := int(a[1]) if a.size() > 1 else 4
	main.tuning.snoop = 0.0
	main.tuning.wary = 0.0
	var kinds: Array = a.slice(2) if a.size() > 2 else ["-"] + main.traps_data.keys()
	for kind: String in kinds:
		var harm := 0.0
		var time := 0.0
		var laid := 0
		for round_ in 2:
			seed(70 + round_)
			main.run = main.new_run()
			main.run.night = night - 1
			main._clear()
			main.phase = "raid"
			main._featured = true
			main._parties = [[["fighter", "rookie"]]]
			main._party_wait = 9999.0
			main._file.clear()
			main.nilbog.position = Vector3(-60, 0, -60)
			main.nilbog.active = false
			main.nilbog.health = 99999.0
			main.bones = 999
			Hero.ledger.clear()
			var way: PackedVector3Array = main.house.path(main.house.at(main.house.door_cell), main.house.loot_at)
			laid = 0
			if kind != "-":
				var cost := float(main.traps_data[kind].cost)
				if cost <= 0.0:
					cost = 5.0 * float(main.traps_data[kind].get("bones", 8))
				var many := maxi(1, roundi(money / cost))
				for i in many * 3:
					if laid >= many:
						break
					var at := way[clampi(5 + i * (way.size() - 12) / (many * 2), 3, way.size() - 5)]
					var spot: Array = main.house.wall_near(at, 2.4) if main.on_wall(kind) else [main.house.cell(at), Vector2i.ZERO]
					if spot and main.fits(kind, spot[0], spot[1]):
						main._add_trap(kind, spot[0], spot[1])
						laid += 1
			var there := []
			var ticks := 0
			for i in 30 * 150:
				if i % 40 == 0 and there.size() < LOT.size():
					var who: Array = LOT[there.size()]
					there.append(main.enter(who[0], who[1], "", {}))
				await physics_frame
				ticks += 1
				if there.size() == LOT.size() and there.all(func(h: Variant) -> bool: return not is_instance_valid(h) or not h.is_up() or h.loot > 0):
					break
			time += ticks / 30.0
			for who: String in Hero.ledger:
				harm += float(Hero.ledger[who][0])
			main.phase = "prep"
		var spent := money
		print("%-12s %2d of them   harm %5.2f   for 100 scrap %5.2f   %4.0f s" % [kind, laid, harm / 2.0, harm / 2.0 / spent * 100.0, time / 2.0])
	quit()

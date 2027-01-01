extends SceneTree
## One whole run of the game. Exit 0 = all passed.
##   godot --headless --path . --fixed-fps 60 -s tests/run.gd -- <collected|stayed|substituted>

var failed := 0
var checked := 0

func check(ok: bool, what: String) -> void:
	checked += 1
	if not ok:
		failed += 1
		printerr("FAIL: " + what)

func problems(main: Node, customers: Dictionary) -> Array[String]:
	var bad: Array[String] = []
	var traits := {}
	for id in main.items:
		for t in main.items[id].traits:
			traits[t] = true
	for id in customers:
		var c: Dictionary = customers[id]
		if not c.answers.has("*"):
			bad.append(id + ": no answer for anything else")
		for key: String in c.answers:
			if c.answers[key].size() != 3 or str(c.answers[key][1]) == "":
				bad.append("%s: %s is not coins, words, headline" % [id, key])
			if key not in ["*", "!"] and not (traits.has(key.substr(1)) if key.begins_with("#") else main.items.has(key)):
				bad.append("%s: nothing matches %s" % [id, key])
		for key: String in c.get("asks_if", {}):
			var p := key.split(":")
			if not customers.has(p[0]) or not customers[p[0]].answers.has(p[1]):
				bad.append("%s: asks_if %s can never happen" % [id, key])
	return bad

func _initialize() -> void:
	_run()

func _run() -> void:
	var want: String = OS.get_cmdline_user_args()[0]
	seed(want.hash())
	var main: Node = load("res://main.tscn").instantiate()
	main.save_path = "user://test-%s.json" % want
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.save_path))
	main.tuning.customer_walk_speed = 14.0
	main.tuning.result_seconds = 0.5
	main.tuning.seconds_between_customers = 0.1
	root.add_child(main)
	await process_frame
	var bad := problems(main, main.customers)
	check(bad.is_empty(), str(bad))
	var broken: Dictionary = main.customers.duplicate(true)
	broken.king.answers["no_such_thing"] = [1, "x", "x"]
	broken.ogden.asks_if["dunstan:no_such"] = "x"
	check(problems(main, broken).size() == 2, "two planted mistakes are found")
	check(main.judge(main.customers.dunstan, "sword", ["long"]) == "sword", "a named item beats a trait")
	check(main.judge(main.customers.dunstan, "x", ["long"]) == "#long", "a trait counts")
	check(main.judge(main.customers.dunstan, "x", []) == "*", "anything else falls through")
	main.new_game()
	var served := 0
	var tried := 0
	for night in 7:
		check(main.phase == "note" and int(main.state.night) == night, "night %d starts" % (night + 1))
		main.open_desk()
		for i in 60 * 9:  # let the stock land
			await physics_frame
			if main._falling.is_empty() and i > 90 and main.line.size() > 0:
				break
		for item in main.stock.get_children():
			var p: Vector3 = item.global_position
			check(p.y > -0.1 and p.y < 3.5 and absf(p.x) < 5.0 and p.z < 5.4, "night %d: %s is at %s" % [night + 1, item.id, p])
		if night == 2:
			check(main.player.lantern.visible, "the lantern is lit in the dark")
		if night == 3:
			await cursed(main)
		for i in 60 * 120:
			await physics_frame
			if main.phase != "night":
				break
			for who in main.line.duplicate():
				if not who.waiting:
					continue
				served += 1
				if who.id == "mam" and want == "stayed":
					who.patience = 0.0
				elif who.id == "mam" and want == "collected":
					give(main, who, main.stock.get_node("tag"))
				elif served == 2:
					tried = served
					who.patience = 0.0
				elif served == 3:  # a real throw, not a shortcut
					var item: Item = main.stock.get_child(0)
					item.global_position = Vector3(who.position.x, 1.5, -0.1)
					item.linear_velocity = Vector3(0, 1.0, -7)
					for k in 60:
						await physics_frame
						if not who or not who.waiting:
							break
					check(not who.waiting, "a thrown item is taken")
				else:
					var free: Array = main.stock.get_children().filter(func(x: Item) -> bool: return x.id != "tag")
					check(not free.is_empty(), "there is always something to give")
					give(main, who, free.pick_random())
				break
		if night < 6:
			check(main.phase == "paper", "night %d ends with the paper, phase %s" % [night + 1, main.phase])
			check(main.paper.size() == main.nights[night].queue.size(), "every customer is in the paper of night %d" % (night + 1))
			if night == 1:
				main.state.coins = 50
				main._buy(main.upgrades[0])
				check(main.state.coins == 40 and "boots" in main.state.upgrades, "an upgrade can be bought")
				main._buy(main.upgrades[0])
				check(main.state.coins == 40, "but only once")
				var before: String = JSON.stringify(main.state)
				main._load()
				check(JSON.parse_string(JSON.stringify(main.state)) == JSON.parse_string(before), "saving and loading keeps the run")
			main.begin_night()
	check(tried == 2, "one customer was kept waiting")
	check(main.state.flags.size() == 36, "36 customers were served, counted %d" % main.state.flags.size())
	check(main.phase == "ending" and main.ending == want, "ending %s, got %s" % [want, main.ending])
	check(main.memory.endings.has(want), "the ending is remembered")
	main.title()
	await process_frame
	check(main.stock.get_child_count() == 0 and main.phase == "title", "back to an empty title screen")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.save_path))
	print("%s: %d checks, %d failed" % [want, checked, failed])
	quit(1 if failed or checked < 150 else 0)

func give(main: Node, who: Customer, item: Item) -> void:
	main.player.drop()
	main.player.looking_at = item
	main.player.use()
	check(main.player.holding == item, "picked up " + item.id)
	main.player.looking_at = who
	main.player.use()
	check(main.player.holding == null and not who.waiting, "handed over")

func cursed(main: Node) -> void:
	main.player.drop()
	for id in ["feather", "midnight"]:
		var item: Item = main.stock.get_node(id)
		main.player.looking_at = item
		main.player.use()
		for i in 60:
			await physics_frame
		if id == "feather":
			check(main.player.position.y > 0.25, "the feather lifts Nilbog, %.2f" % main.player.position.y)
		else:
			check(main._curse == "dark", "the bottle darkens the room")
		main.player.drop()

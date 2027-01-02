extends SceneTree
## Pictures of Murphy playing: godot --path . --fixed-fps 15 -s tests/shots.gd -- <folder> <name> <night> <seconds into the raid>
## Name "title", "card", "dig", "trap", "king" or "rooms" for those scenes.

var main: Node

func _initialize() -> void:
	_run()

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	seed(3)
	RenderingServer.render_loop_enabled = false   # draw only what is saved
	main = load("res://main.tscn").instantiate()
	main.save_path = "user://shots-%s.json" % a[1]
	root.add_child(main)
	await process_frame
	var night := int(a[2])
	main.run.night = night - 1
	main.run.scrap = 110 * night
	main.run.mushrooms = 4
	main.run.paths = {"hex": 9}
	for i in night - 1:
		main.run.rooms[main.rooms.keys()[i % 4]] = 1 + i / 4
		main.own(main.nights[i].gear, int(main.tuning.prize_rarity[i]))
	if a.size() > 5:   # which house
		var rng := RandomNumberGenerator.new()
		rng.seed = int(a[5])
		main.run.map = main.maps[int(a[5])] if int(a[5]) < 3 else Plan.random(main.rooms.keys(), main.rooms, rng).to_map()
	if a[1] in ["map", "map2"]:
		main._draw_map()
		if a[1] == "map2":
			main.mapper.use(Plan.from_map(main.maps[4]))
	elif a[1] != "title":
		main.start_night()
	if a[1] == "dig":
		main._dig()
	elif a[1] == "perks":   # every next level is something new
		main.run.rooms = {"kitchen": 1, "farm": 3, "workshop": 1, "nursery": 5}
		main.run.eggs = 9
		main.run.digs = 0
		main._dig()
	elif a[1] in ["stats", "helpers", "level", "trips"]:
		main.run.xp = 2600.0
		main.run.eggs = 9
		main.run.stats = {"beef": 5, "hide": 4}
		main._dress()
		if a[1] == "stats":
			main.open_stats(main.title)
		elif a[1] == "helpers":
			main.open_sheet(main.title, "helpers")
		elif a[1] == "trips":
			main.run.hired = {"kobold": 4}
			main.open_trips(main.title)
		else:
			main.run.step = "skill"
			main.run.digs = 2
			main.run.rooms = {"workshop": 3, "kitchen": 2, "farm": 1}
			main.run.hired = {"kobold": 4}
			main.level_up()
	elif a[1] not in ["title", "card", "map", "map2", "perks"]:
		main.murphy = Murphy.new()
		main.murphy.game = main
		main.nilbog.steer = Vector2.ZERO
		main.add_child(main.murphy)
		while main.phase != "raid":
			await process_frame
		if a[1] == "king":
			main._parties.clear()
		for i in int(float(a[3]) * 15):
			await process_frame
		if a[1] == "rooms":   # from behind the wall, and the helpers at work
			main.murphy.set_physics_process(false)
			main.murphy.set_process(false)
			main.nilbog.steer = Vector2.ZERO
			main.nilbog.position = Vector3(float(a[4]), 0, 1)
			for c in [Vector2i(int(a[4]) + 1, 2), Vector2i(int(a[4]) + 2, 1)]:
				main._add_sprout(c)
			for i in 6:
				main._drop_scrap(Vector3(float(a[4]) + i % 4 - 1, 0, 2), 3)
			for i in 40:
				await process_frame
		if a[1] == "gas":   # one patch waiting, one going off under a hero
			main.murphy.set_physics_process(false)
			main.murphy.set_process(false)
			main.nilbog.steer = Vector2.ZERO
			main.nilbog.position = Vector3(2, 0, 2.6)
			for c in [Vector2i(3, 4), Vector2i(4, 2)]:
				if main.traps.has(c):
					main.traps[c].queue_free()
					main.traps.erase(c)
			main._add_trap("shrooms", Vector2i(4, 2))
			var who: Hero = main.enter("knight", "rookie")
			who.position = Vector3(3, 0, 4)
			who.stun(9.0)
			main._spring(main._add_trap("shrooms", Vector2i(3, 4)), who)
			for i in 22:
				await process_frame
		if a[1] == "cousins":
			main.run.hired = {"cousin": 2}
			main.murphy.queue_free()
			main.murphy = null
			main.nilbog.steer = Vector2.ZERO
			main._clear()
			main.phase = "raid"
			main.nilbog.active = true
			main._parties = [[["fighter", "rookie"]]]
			main._party_wait = 999.0
			var spot: Vector3 = main.cousins[0].post
			main.nilbog.position = spot + Vector3(-1.5, 0, 1.2)
			main.nilbog.health = main.nilbog.full * 0.7
			for k in 3:
				var who: Hero = main.enter(["fighter", "rogue", "wizard"][k], "adventurer")
				who.position = spot + Vector3(0.9 + k * 0.5, 0, -0.6 - k * 1.1)
				who.stun(3.0)
			for i in 10:
				await process_frame
		if a[1].begins_with("pan"):
			main.run.paths.pan = {"1": 1, "2": 3, "3": 5, "4": 7, "5": 9}.get(a[1].right(1), 0)
		if a[1] == "beard" or a[1].begins_with("pan"):
			main.settings.zoom = main.NEAR
			main._clear()
			main.phase = "raid"
			main._parties = [[["fighter", "rookie"]]]
			main._party_wait = 999.0
			main.murphy.queue_free()
			main.murphy = null
			main.nilbog.steer = Vector2.ZERO
			main.nilbog.facing = Vector3(1, 0, 1).normalized()
			main.nilbog.position = Vector3(7, 0, 2)
			for i in 30:
				main.camera.fov = 9 if a[1] == "beard" else 15
				await process_frame
		if a[1] == "bag":
			main.murphy.queue_free()
			main.murphy = null
			main.run.bag = []
			main.run.worn = {}
			main._dress()
			for it in [["helmet", 4], ["pauldrons", 3], ["boots", 2], ["hum", 5], ["mask", 2], ["beads", 1], ["cape", 3], ["gauntlets", 4]]:
				main.own(it[0], it[1])
			for i in 15:
				main.own(main.gear.keys()[(i * 7) % 26], [0, 1, 2, 1, 3, 0, 2, 4, 1, 5, 0, 1, 2, 3, 1][i])
			main.run.raised = {"volunteer": 5, "fighter": 5, "rogue": 4, "wizard": 2, "cleric": 1, "knight": 3}
			main.phase = "skill"
			main.open_bag(main.title)
			for i in 12:
				await process_frame
			var bag: Bag = main.ui.get_children().filter(func(n: Node) -> bool: return n is Bag)[0]
			bag._show(main.spare()[9], false)
		if a[1] in ["swings", "spores", "walltraps"]:
			main.murphy.queue_free()
			main.murphy = null
			main.nilbog.steer = Vector2.ZERO
			main.auto = false
			main.run.rooms = {"farm": 1}
			main.run.hired = {"cousin": 1, "mender": 1}
			main._clear()
			main.phase = "raid"
			main._parties = [[["fighter", "rookie"]]]
			main._party_wait = 999.0
			main.settings.zoom = main.NEAR
			main.nilbog.active = true
			if a[1] == "spores":
				var s: Vector3 = main.house.spores[0]
				main.nilbog.position = s + Vector3(0.3, 0, 0.6)
				main.nilbog.health = 20.0
				main.cousins[0].position = s + Vector3(-1.0, 0, 0.5)
				main.cousins[0].post = main.cousins[0].position
				main.cousins[0].health = 15.0
				main.menders[0].position = s + Vector3(1.4, 0, 0.4)
				main.menders[0].post = main.menders[0].position
			else:
				main.nilbog.position = Vector3(3, 0, 4)
				main.nilbog.facing = Vector3(1, 0, 0)
				main.nilbog.full = 999.0
				main.nilbog.health = 999.0
				if a[1] == "walltraps":
					main._add_trap("spear", Vector2i(5, 3), Vector2i(-1, 0))
					main._add_trap("darts", Vector2i(0, 5), Vector2i(1, 0))
					main._add_trap("spear", Vector2i(0, 3), Vector2i(1, 0))
				for k in 2:
					var who: Hero = main.enter(["fighter", "knight"][k], "adventurer")
					who.data = who.data.duplicate()
					who.data.speed = 0.0
					who.position = Vector3(3.9, 0, 3.6 + k) if a[1] == "swings" else Vector3(2.2 + k * 1.4, 0, 2.6)
			for i in 12:
				await process_frame
			if a[1] == "swings":
				main.nilbog.swing()
				for i in 3:
					await process_frame
		if a[1] in ["undead", "bonearmour"]:
			main.murphy.queue_free()
			main.murphy = null
			main.nilbog.steer = Vector2.ZERO
			main._clear()
			main.phase = "raid"
			main._parties = [[["fighter", "rookie"]]]
			main._party_wait = 999.0
			main.bones = 99
			main.settings.zoom = main.NEAR
			main.nilbog.position = Vector3(7, 0, 3)
			main.nilbog.facing = Vector3(0.6, 0, 1).normalized()
			if a[1] == "bonearmour":
				for id: String in main.gear:
					if main.gear[id].from == "bone":
						main.wear(main.own(id, 4))
			var k := 0
			for kind: String in main.undead:
				var m := Minion.new()
				m.house = main.house
				m.heroes = main.heroes
				m.tuning = main.tuning
				m.kind = main.undead[kind]
				m.position = Vector3(5.6 + k % 3 * 1.0, 0, 4.4 + k / 3 * 1.1)
				m.rotation.y = 0.5
				main.things.add_child(m)
				k += 1
			main._add_trap("bonespikes", Vector2i(8, 4))
			main._add_trap("boneshooter", Vector2i(9, 4), Vector2i(-1, 0))
			for i in 30:
				if a[1] == "bonearmour":
					main.camera.fov = 13
				await process_frame
		if a[1] in ["near", "far"]:
			main.settings.zoom = main.NEAR if a[1] == "near" else main.FAR
			for i in 25:
				await process_frame
		if a[1] == "fallen":   # he lies there, the light comes, and they help themselves
			main.murphy.queue_free()
			main.murphy = null
			main.nilbog.steer = Vector2.ZERO
			main.run.traps = []
			main._clear()
			main.phase = "raid"
			main._parties = [[["fighter", "rookie"]]]
			main._party_wait = 999.0
			main.scrap = 120
			main.nilbog.position = main.house.at(main.house.cell(main.house.path(main.house.at(main.house.door_cell), main.house.loot_at)[-4]))
			for c in ["fighter", "rogue", "wizard", "cleric", "fighter"]:
				var h: Hero = main.enter(c, "adventurer")
				h.position = main.nilbog.position + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4))
				h.stun(9.0)
			for i in 22:
				await process_frame
			main._hit_him(9999.0, "plain")
			for i in 24:
				await process_frame
		if a[1] == "combine":
			main.murphy.queue_free()
			main.murphy = null
			main.nilbog.steer = Vector2.ZERO
			main.run.traps = []
			main._clear()
			main.phase = "prep"
			main.scrap = 400
			main.nilbog.position = Vector3(3, 0, 2)
			var k := 0
			for pair in [["floor", "spikes"], ["glue", "shrooms"], ["chest", "goose"], ["glue", "feathers"]]:
				var t: Trap = main._add_trap(pair[0], Vector2i(1 + k, 3))
				main._join(t, pair[1])
				k += 1
			main._add_trap("chili", Vector2i(8, 3))
			main.choose("shrooms")
			for i in 15:
				await process_frame
			main.trap_menu(main.traps[Vector2i(8, 3)])
		if a[1] in ["throwers", "casters", "beasts", "elements", "epics"]:   # a new lot, and their kinds of damage
			main.murphy.queue_free()
			main.murphy = null
			main.nilbog.steer = Vector2.ZERO
			main.run.traps = []
			main.run.hired = {"spider": 2, "troll": 1} if a[1] == "beasts" else {}
			main._clear()
			main.phase = "raid"
			main._parties = [[["fighter", "rookie"]]]
			main._party_wait = 999.0
			main.choose("")
			main.scrap = 300
			main.nilbog.position = Vector3(5.5, 0, 4.2)
			main.nilbog.facing = Vector3(1, 0, 1).normalized()
			main.settings.zoom = lerpf(main.NEAR, 1.0, 0.25)
			var ids: Array = {"throwers": ["elf", "ranger", "axer", "knifer", "bomber", "dwarf"], "casters": ["sorcerer", "summoner", "necromancer", "druid", "beastcaller"],
				"beasts": ["wolf", "bear", "ghost"], "epics": ["holyknight", "eldritch", "spellthief", "warden"], "elements": ["golem", "fire", "ice"]}[a[1]]
			if a[1] == "beasts":
				for k in main.helpers.size():
					main.helpers[k].position = Vector3(8.2, 0, 2.2) if k == 2 else Vector3(4.6, 0, 5.1) + Vector3(1.9, 0, -1.9) * k
			if a[1] == "elements":
				main._add_trap("snowman", Vector2i(5, 7))
				main._add_trap("icicles", Vector2i(7, 7))
			var all := []
			for k in ids.size():
				var who: Hero = main.enter(ids[k], "adventurer")
				if ids[k] == "spellthief":   # or there is nothing to see
					who._seen_for = 99.0
					who._show_or_hide()
				who.position = Vector3(6.3, 0, 5.0) + Vector3(0.7, 0, -0.7) * (k - (ids.size() - 1) / 2.0) * (1.15 if ids.size() > 4 else 1.9)   # across the screen
				who.doll.rotation.y = PI / 4
				who.stun(9.0)
				who._call_wait = 99.0
				all.append(who)
			for i in 24:
				if i == 17:
					for who: Hero in all:
						var play: Array = Hero.plays.get(who.data.get("beast", who.data.get("figure")), []) if not Hero.plays.is_empty() else JSON.parse_string(FileAccess.get_file_as_string("res://data/attacks.json")).heroes[who.data.get("beast", who.data.get("figure"))]
						who.doll.attack(play[0][0], play[0][1], play[0][1] + 0.4)
				if i == 21:
					var kinds := ["fire", "ice", "poison", "evil", "plain"]
					for k in all.size():
						main.show_hit(7.0 + 3 * k, kinds[k % 5], 1.0, all[k].position)
				await process_frame
		if a[1] in ["turned", "turned4"]:
			main.turn_by(PI if a[1] == "turned4" else PI / 2)
			for i in 30:
				await process_frame
		if a[1] in ["forge", "sheet", "controls", "puddle", "blast", "den", "skills", "helpers", "tester", "keg", "breach", "big", "how"]:
			main.murphy.queue_free()
			main.murphy = null
			main.nilbog.steer = Vector2.ZERO
			main.run.traps = []
			main.run.scrap = 420
			main.run.bones = 24
			main.run.hired = {"kobold": 4, "grub": 2}
			main.run.rooms.workshop = 2
			main.run.xp = 700.0
			main.run.paths = {"pan": 3, "rock": 1, "hex": 0}
			for id in ["helmet", "slippers", "apron", "helmet", "slippers"]:
				main.own(id, 1)
			main._clear()
			main.phase = "raid"
			main._parties = [[["fighter", "rookie"]]]
			main._party_wait = 999.0
			main.choose("")
			match a[1]:
				"forge": main.forge.open(func() -> void: pass)
				"keg", "breach":
					main.ui.close()
					main.run.night = 8
					main.settings.zoom = 0.6
					main.nilbog.position = main.house.at(main.house.door_cell) + Vector3(4.4, 0, 1.0)
					for z in 3:
						main._add_trap("spikes", main.house.door_cell + Vector2i(3, z - 1))
					main._light_keg()
					if a[1] == "breach":
						main._keg_wait = 0.05
					for i in 12:
						await process_frame
				"how": main._how(func() -> void: pass)
				"big":
					main._parties.clear()
					main._file.clear()
					main.scrap = 9000
					main.run.night = 8
					main.settings.zoom = 0.9
					var road: PackedVector3Array = main.house.path(main.house.at(main.house.door_cell), main.house.loot_at)
					var mid := road.size() / 2
					main.nilbog.position = road[mid]
					for n in 4:
						for p in road.slice(mid - 7 + n * 3, mid + 12):
							if main.fits(["saw", "pickle", "eels", "bell"][n], main.house.cell(p)):
								main.place(["saw", "pickle", "eels", "bell"][n], main.house.cell(p))
								break
					for n in 4:
						var h: Hero = main.enter("fighter", "rookie")
						h.health = 999.0
						h.morale = 999.0
						h.position = road[mid + 2] + Vector3(0.7 * (n % 2), 0, 0.7 * (n / 2))
						main._tip_over(h, ["ice", "lightning", "fire", "ice"][n], 5.0)
				"sheet":
					main.run.taught = true
					main.open_sheet(func() -> void: pass)
				"helpers":
					main.phase = "skill"
					main.run.taught = true
					main.run.eggs = 9
					main.open_sheet(func() -> void: pass, "helpers")
				"tester":
					Tester.known = true
					Tester.open(main)
				"skills":
					main.run.taught = true
					main.run.xp = 2400.0
					main.open_sheet(func() -> void: pass, "skills")
				"controls": main._controls(func() -> void: pass)
				"puddle":
					main.run.face = main.look(0)
					main.open_mirror(func() -> void: pass)
				_:
					main.ui.close()
					main.settings.zoom = lerpf(main.NEAR, 1.0, 0.15)
					var at: Vector3 = main._nest if a[1] == "den" else Vector3(6.3, 0, 5.0)
					main.nilbog.position = at + Vector3(-1.6, 0, 1.4)
					if a[1] == "den":
						var c := 0
						for k in main._home_kobolds:
							k.position = at + Vector3(-1.9 + 0.75 * c, 0, -1.0 + 0.3 * (c % 2))
							k.laden = 9.0 * float(c % 2)
							k._wait = 9.0
							k.rotation.y = PI / 4
							c += 1
						var f: Trap = main._add_trap("falsehoard", main.house.cell(at + Vector3(-2.4, 0, 0.4)))
						var b: Trap = main._add_trap("mimic", main.house.cell(at + Vector3(0.1, 0, 2.2)))
						f.position = at + Vector3(-1.1, 0, 1.0)
						b.position = at + Vector3(0.4, 0, 1.6)
						f.rotation.y = PI / 4
						b.rotation.y = PI / 4
			for i in 8:
				await process_frame
			if a[1] == "blast":
				main._bomb_off(Vector3(6.3, 0, 5.0), 1.0)
				for i in 2:
					await process_frame
		if a[1] in ["walls", "walls2"]:
			main.murphy.queue_free()
			main.murphy = null
			main.nilbog.steer = Vector2.ZERO
			main.run.traps = []
			main._clear()
			main.phase = "raid"
			main._parties = [[["fighter", "rookie"]]]
			main._party_wait = 999.0
			main.nilbog.position = Vector3(8, 0, 5)
			main.scrap = 300
			main._add_trap("thrower", Vector2i(5, 3), Vector2i(1, 0))
			main._add_trap("pipe", Vector2i(5, 4), Vector2i(1, 0))
			main._add_trap("wasps", Vector2i(7, 0), Vector2i(0, 1))
			main._add_trap("glove", Vector2i(9, 4), Vector2i(-1, 0))
			main._add_trap("spoon", Vector2i(7, 6))
			for k in 3:
				var who: Hero = main.enter(["fighter", "rogue", "wizard"][k], "adventurer")
				who.position = Vector3(6.6 + k * 0.7, 0, 3.2 + k * 0.4)
				who.stun(9.0)
				who.health = 200.0
			for i in (3 if a[1] == "walls" else 9):
				await process_frame
		if a[1] == "snoop":
			main.nilbog.steer = Vector2.ZERO
			main.murphy.queue_free()
			main.murphy = null
			for k in 3:
				var id: String = ["kitchen", "farm", "kitchen"][k]
				var who: Hero = main.enter(["fighter", "rogue", "cleric"][k], "adventurer")
				who._stops = [[main.house.looks_at[id], id]]
				who.position = main.house.looks_at[id] + Vector3(0.6 * k, 0, 0.3 * k)
				who._onward()
				who.look_for = 20.0
			main.nilbog.position = Vector3(5.5, 0, 1.6)
			for i in 30:
				await process_frame
		if a[1] in ["hoard1", "hoard3", "bones"]:
			main.murphy.queue_free()
			main.murphy = null
			main.nilbog.steer = Vector2.ZERO
			main.run.traps = []
			main._clear()
			main.phase = "raid"
			main._parties = [[["fighter", "rookie"]]]
			main._party_wait = 999.0
			main.eggs = 9 if a[1] == "hoard1" else 34
			main.house.show_eggs(main.eggs)
			main.house.grow_hoard(1 if a[1] == "hoard1" else 3)
			main.nilbog.position = Vector3(18.6, 0, 5)
			if a[1] == "bones":
				main.bones = 24
				for k in 3:
					main.nilbog.position = Vector3(6 + k * 0.9, 0, 6.5 - k)
					main.nilbog.facing = Vector3.RIGHT
					main.raise_bones()
				for k in 2:
					var who: Hero = main.enter(["fighter", "cleric"][k], "adventurer")
					who.position = Vector3(7.6, 0, 3.6 + k * 1.2)
					who.stun(9.0)
				main.nilbog.position = Vector3(6.4, 0, 6.5)
			for i in 30:
				await process_frame
		if a[1] == "traps":   # the five newest: waiting, and going off
			main.murphy.set_physics_process(false)
			main.murphy.set_process(false)
			main.nilbog.steer = Vector2.ZERO
			main.nilbog.position = Vector3(7.6, 0, 6.6)
			main.nilbog.set_physics_process(false)
			for h: Hero in main.heroes:
				h.queue_free()
			main.heroes.clear()
			for c: Vector2i in main.traps.keys():
				main.traps[c].queue_free()
			main.traps.clear()
			var k := 0
			for id in ["floor", "chili", "boot", "chest", "log"]:
				main._add_trap(id, Vector2i(6 + k % 3, 1 + k / 3 * 2))
				var who: Hero = main.enter(["fighter", "rogue", "knight", "wizard", "volunteer"][k], "rookie")
				who.position = Vector3(6 + (k % 3), 0, 4 + k / 3 * 2 + 0.0)
				main._spring(main._add_trap(id, Vector2i(6 + k % 3, 4 + k / 3 * 2)), who)
				who.stun(9.0)
				k += 1
			for i in 12:
				await process_frame
		if a[1] == "trap":
			main._trap_card(main.traps.values()[2])
	if a[1] in ["scream", "firepan", "fog", "stare", "hats", "names"]:   # new in 0.19.1
		main.murphy.queue_free()
		main.murphy = null
		main.nilbog.steer = Vector2.ZERO
		main.run.traps = []
		main.run.rooms = {"workshop": 2, "kitchen": 2, "farm": 2, "nursery": 2}
		main.run.hired = {"cousin": 2, "kobold": 4} if a[1] == "hats" else {}
		main.run.xp = 9000.0
		main.run.paths = {"scream": {"pan": 4, "rock": 2, "hex": 3}, "firepan": {"pan": 8, "rock": 2, "hex": 4}, "fog": {"pan": 3, "rock": 2, "hex": 6},
			"stare": {"pan": 3, "rock": 2, "hex": 9}, "hats": {"pan": 3, "rock": 2, "hex": 0}, "names": {"pan": 3, "rock": 2, "hex": 0}}[a[1]]
		if a[1] == "scream":
			main.run.xp = 4100.0
			main.run.taught = true
		main.run.ways = {"pan": {"1": "heavy"}, "rock": {"1": "light"}, "hex": {"1": "heavy"}}   # the bot has chosen others
		main._clear()
		main.phase = "raid"
		main._parties = [[["fighter", "rookie"]]]
		main._party_wait = 999.0
		main.nilbog.active = true
		main.choose("")
		var at := Vector3(6.3, 0, 5.0)
		if a[1] == "scream":
			main._scream()
		elif a[1] == "names":   # one of each rank, across the screen
			main.settings.zoom = lerpf(main.NEAR, 1.0, 0.6)
			main.settings.chart = false
			main.nilbog.position = at + Vector3(-0.5, 0, -0.5)
			for k in 4:
				var who := _stand(["fighter", "cleric", "knight", "rogue"][k], at + Vector3(1.05, 0, -1.05) * (k - 1.5), ["rookie", "adventurer", "veteran", "veteran"][k], "Petra Softfoot" if k == 3 else "")
				who.doll.rotation.y = PI / 4
		elif a[1] == "firepan":
			main.settings.zoom = main.NEAR
			main.nilbog.position = at
			main.nilbog.facing = Vector3(1, 0, 0.9).normalized()
			main.settings.chart = false
			_stand("fighter", at + Vector3(0.95, 0, -0.95)).ail(1.0, 9.0, "fire")
		elif a[1] == "fog":
			main.settings.zoom = lerpf(main.NEAR, 1.0, 0.35)
			main.nilbog.position = at
			for k in 3:
				_stand(["fighter", "rogue", "wizard"][k], at + [Vector3(1.3, 0, -1.3), Vector3(-1.2, 0, 1.2), Vector3(-1.1, 0, -0.9)][k])
			main.powers.cloud()
		elif a[1] == "stare":
			main.settings.zoom = lerpf(main.NEAR, 1.0, 0.3)
			var nest: Vector3 = main.house.nest().slide(Vector3.UP)
			main.settings.chart = false
			main.nilbog.position = nest + Vector3(-1.6, 0, -0.6)
			for k in 3:
				_stand(["fighter", "rogue", "cleric"][k], main.house.standing(nest + [Vector3(1.0, 0, -1.5), Vector3(0.1, 0, -1.7), Vector3(-0.8, 0, -1.6)][k]))
		else:
			main.settings.zoom = lerpf(main.NEAR, 1.0, 0.15)
			at = main._nest
			main.nilbog.position = at + Vector3(-2.2, 0, 1.4)
			for k in 2:
				main.cousins[k].position = at + Vector3(-2.6 + 1.3 * k, 0, 0.2 - 0.6 * k)
				main.cousins[k].post = main.cousins[k].position
				main.cousins[k].hall = PackedVector3Array()
				main.cousins[k].doll.rotation.y = PI / 4
			for k in main._home_kobolds.size():
				main._home_kobolds[k].position = at + Vector3(-1.2 + 0.7 * k, 0, 0.9 - 0.3 * (k % 2))
				main._home_kobolds[k]._wait = 9.0
				main._home_kobolds[k].rotation.y = PI / 4
		if a[1] not in ["scream", "hats"]:   # he only stands there, or his blows hide everything
			main.nilbog.set_physics_process(false)
			main.auto = false
		for i in {"scream": 10, "fog": 32, "stare": 8}.get(a[1], 22):
			if a[1] == "firepan":
				main.camera.fov = 20
			await process_frame
	if a[1] == "king":   # wait until he is well inside, and stand before him
		for i in 1500:
			await process_frame
			var him: Array = main.heroes.filter(func(h: Hero) -> bool: return h.data.has("king"))
			if not him.is_empty() and him[0].position.x > 2.5:
				main.nilbog.position = him[0].position + Vector3(1.6, 0, 0.5)
				for k in 24:
					await process_frame
				break
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(a[0].path_join(a[1] + ".png"))
	quit()

## Somebody who stands there, hard to kill, until the picture is taken.
func _stand(who: String, at: Vector3, level := "adventurer", called := "") -> Hero:
	var h: Hero = main.enter(who, level, called)
	h.position = at
	h.health = 400.0
	h.morale = 400.0
	h.stun(9.0)
	return h

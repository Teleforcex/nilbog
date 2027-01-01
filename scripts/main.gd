extends Node3D
## Nine nights: a story card, time to set traps, the raid, then a room to dig and a skill to learn.

const FORMAT := 2      # goes up when an older save no longer fits
const NAMES := {"nilbog": "Nilbog", "henrietta": "Henrietta"}

var tuning: Dictionary = read_json("res://data/tuning.json")
var traps_data: Dictionary = read_json("res://data/traps.json")
var upgrades: Dictionary = read_json("res://data/upgrades.json")
var heroes_data: Dictionary = read_json("res://data/heroes.json")
var levels: Dictionary = read_json("res://data/levels.json")
var nights: Array = read_json("res://data/nights.json")
var rooms: Dictionary = read_json("res://data/rooms.json")
var skills: Dictionary = read_json("res://data/skills.json")
var gear: Dictionary = read_json("res://data/gear.json")
var words: Dictionary = read_json("res://data/words.json")

var save_path := "user://save.json"
var settings := {"sound": 1.0, "music": 0.7}
var run := new_run()   # the game as it stood when this night began; this is what is saved
var phase := "title"   # title, card, prep, raid, won, lost, dig, skill, end
var scrap := 0
var mushrooms := 0
var loot := 0
var clock := 0.0
var chosen := ""
var pads := false
var traps := {}        # square -> Trap
var sprouts := {}      # square -> Sprout
var heroes: Array[Hero] = []
var beaten_count := 0
var best_chain := 1.0
var house := House.new()
var sound := Sound.new()
var ui := Screen.new()
var nilbog := Nilbog.new()
var murphy: Murphy
var camera := Camera3D.new()
var things := Node3D.new()
var scraps := Node3D.new()
var _ghost := MeshInstance3D.new()
var _parties: Array = []
var _file: Array = []
var _party_wait := 0.0
var _file_wait := 0.0
var _featured := false
var _talk: Array = []
var _talk_left := 0.0
var _proud_wait := 0.0
var _boxers_wait := 20.0
var _taunt_wait := 0.0
var _toss_wait := 0.0
var _work_wait := 0.0
var _flight: Tween
var _shake := 0.0
var _taken := false    # Henrietta is out of the door

static func read_json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))

static func new_run() -> Dictionary:
	return {"night": 0, "scrap": -1, "mushrooms": 0, "traps": [], "sprouts": [], "rooms": {}, "skills": [], "gear": {}, "pants": 0, "chain": 1.0, "poorer": 0, "step": "", "format": FORMAT}

## What skills, rooms and clothes add up to, for one thing.
func more(what: String) -> float:
	var sum := 0.0
	for id in run.skills:
		sum += float(skills[id].gives.get(what, 0))
	for slot in run.gear:
		sum += float(gear[run.gear[slot]].gives.get(what, 0))
	for id in run.rooms:
		sum += float(rooms[id].gives.get(what, 0)) * int(run.rooms[id])
	return sum

func _ready() -> void:
	_keys()
	add_child(house)
	house.build(read_json("res://data/map.json"))
	for n in [sound, ui, things, scraps, camera, _ghost]:
		add_child(n)
	nilbog.setup(tuning)
	add_child(nilbog)
	nilbog.swung.connect(_on_swung)
	nilbog.knocked_out.connect(func() -> void:
		sound.play("bad")
		say("henrietta", words.out.pick_random()))
	_ghost.mesh = BoxMesh.new()
	_ghost.mesh.size = Vector3(0.96, 0.06, 0.96)
	_ghost.material_override = Shapes.material("60ff80", 1.0)
	_ghost.hide()
	camera.fov = 42
	camera.rotation.x = -0.98
	ui.pause_asked.connect(_pause)
	ui.tool_clicked.connect(func(i: int) -> void:
		if phase in ["prep", "raid"] and i < offers().size() and not murphy:
			choose(offers()[i]))
	_load()
	_apply_settings()
	title()
	if Murphy.wanted():
		watch()

func watch() -> void:
	murphy = Murphy.new()
	murphy.game = self
	run = new_run()
	save_path = "user://murphy.json"   # never over a person's own game
	nilbog.steer = Vector2.ZERO
	add_child(murphy)
	AudioServer.set_bus_mute(0, true)   # several windows may play at once
	ui.corner("Murphy is playing")

# --- screens ---

func title() -> void:
	_clear()
	phase = "title"
	sound.song("night")
	var buttons := [["Defend the house", new_game], ["Settings", _settings.bind(title)]]
	if int(run.night) > 0 or run.step != "":
		buttons[0] = ["Start over", _sure]
		buttons.push_front(["Go on: night %d" % (int(run.night) + 1) if run.step == "" else "Go on", go_on])
	if not OS.has_feature("web"):
		buttons.append(["Leave", get_tree().quit])
	ui.card("NILBOG'S LOST & FOUND", "No Returns\n\nHeroes keep breaking in to steal the hoard.\nSet traps in the hall. Chain them. Keep the pan handy.\n\nWASD: move      Space: dash      Left click: frying pan\n1 to 7: choose a trap, left click: place it, right click: put away or sell\nClick a trap before the raid: improve or mend it\nEnter: let them in early      Esc: pause", buttons)

## Back to where the saved game stopped: a night, or the choices after one.
func go_on() -> void:
	match run.step:
		"dig": _dig()
		"skill": _learn()
		"end": _ending()
		_: start_night()

func _sure() -> void:
	ui.card("Start over?", "You are on night %d. That game will be gone." % (int(run.night) + 1), [["Keep it", title], ["Start over", new_game]])

func new_game() -> void:
	run = new_run()
	start_night()

func start_night() -> void:
	_clear()
	phase = "card"
	var n: Dictionary = nights[run.night]
	sound.song("night")
	sound.play("paper")
	ui.card("Night %d: %s" % [int(run.night) + 1, n.title], n.card, [["Set the traps", start_prep]], true)

func start_prep() -> void:
	if phase != "card":
		return
	ui.close()
	phase = "prep"
	clock = float(tuning.prep_seconds) + more("prep")
	nilbog.active = true
	house.show_way(true)
	_talk = nights[run.night].say.duplicate()
	_talk_left = 0.0

func start_raid() -> void:
	if phase != "prep":
		return
	phase = "raid"
	house.show_way(false)
	_parties = nights[run.night].parties.duplicate(true)
	_party_wait = 0.0
	_featured = false
	_pace()
	sound.play("bell")

func _finish(won: bool) -> void:
	phase = "won" if won else "lost"
	nilbog.active = false
	nilbog.steer = Vector2.ZERO if murphy else null
	choose("")
	_talk.clear()
	ui.speech.text = ""
	sound.play("good" if won else "bad")
	run.pants = int(run.pants) + beaten_count
	run.chain = maxf(run.chain, best_chain)
	var n: Dictionary = nights[run.night]
	var last := int(run.night) == nights.size() - 1
	var tally := "\n\nHoard saved: %d of %d     Pants tonight: %d     Best chain: x%.1f" % [loot, tuning.loot, beaten_count, best_chain]
	if won:
		sound.song("home")
		var g: Dictionary = gear[n.gear]
		run.gear[g.slot] = n.gear
		_dress()
		if last:
			run.step = "end"
			_save()
			_ending()
			return
		_keep()
		run.scrap = scrap + int(float(tuning.night_scrap) + float(tuning.night_scrap_more) * int(run.night) + more("night_scrap")) + _scrap_left()
		run.mushrooms = mushrooms + int(more("mushrooms"))
		run.step = "dig"
		_save()
		ui.card("THE HOARD IS SAFE", n.won + "\n\nNilbog puts on: %s." % g.name + tally, [["Dig a room", _dig]], true)
	else:
		var buttons := [["Try that night again", start_night]]
		if not last:
			buttons.append(["Carry on, poorer", _poorer])
		ui.card("HENRIETTA IS GONE" if _taken else "CLEANED OUT", n.lost + tally, buttons, true)

func _scrap_left() -> int:
	var carried := 0
	for a in things.get_children():
		if a is Ant:
			carried += a._amount
	return carried + scraps.get_children().reduce(func(sum: int, s: Node) -> int: return sum + (0 if s.is_queued_for_deletion() else int(s.get_meta("amount"))), 0)

## What stands in the hall goes along to the next night.
func _keep() -> void:
	run.traps = traps.values().map(func(t: Trap) -> Array: return [t.kind, t.cell.x, t.cell.y, t.ups.duplicate(), t.state])
	run.sprouts = sprouts.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y])

func _poorer() -> void:
	_keep()
	run.scrap = int(scrap * float(tuning.poorer_scrap)) + int(tuning.night_scrap)
	run.mushrooms = mushrooms
	run.poorer = int(run.poorer) + 1
	run.step = "skill"
	_save()
	_learn()

func _dig() -> void:
	phase = "dig"
	var all_dug: bool = run.rooms.size() == rooms.size()
	var buttons := []
	for id in rooms:
		var level := int(run.rooms.get(id, 0))
		if all_dug or level == 0:
			buttons.append(["%s%s\n%s" % [rooms[id].name, " %d" % (level + 1) if level else "", rooms[id].text], dig.bind(id)])
	ui.card("NILBOG PICKS UP THE SHOVEL", "Every room is dug. Make one bigger." if all_dug else "There's good earth behind the north wall. What goes in it?", buttons)

func dig(id: String) -> void:
	run.rooms[id] = int(run.rooms.get(id, 0)) + 1
	run.step = "skill"
	_save()
	house.show_rooms(run.rooms, rooms)
	sound.play("thud")
	_learn()

func _learn() -> void:
	phase = "skill"
	var left := skills.keys().filter(func(id: String) -> bool: return id not in run.skills)
	left.shuffle()
	var buttons := []
	for id in left.slice(0, 3):
		buttons.append(["%s\n%s" % [skills[id].name, skills[id].text], learn.bind(id)])
	ui.card("NILBOG HAS BEEN THINKING", "He doesn't do it often, but he does it hard. Pick one.", buttons)

func learn(id: String) -> void:
	run.skills.append(id)
	run.night = int(run.night) + 1
	run.step = ""
	_save()
	start_night()

func _ending() -> void:
	phase = "end"
	var tally := "\n\nPants collected: %d     Best chain: x%.1f     Nights lost: %d" % [run.pants, run.chain, run.poorer]
	ui.card("HOME", words.ending + tally, [["The end", func() -> void:
		run = new_run()
		_save()
		title()]], true)

func _pause() -> void:
	if phase not in ["prep", "raid"]:
		return
	if get_tree().paused:
		_resume()
		return
	if murphy:
		return
	get_tree().paused = true
	ui.card("Hold on", "", [["Go on", _resume], ["Settings", _settings.bind(_reopen_pause)], ["Give up this night", func() -> void:
		get_tree().paused = false
		title()]])

func _reopen_pause() -> void:
	get_tree().paused = false
	_pause()

func _resume() -> void:
	get_tree().paused = false
	ui.close()

func _settings(back: Callable) -> void:
	var extra := []
	for s in [["Sounds", "sound"], ["Music", "music"]]:
		extra.append(ui.slider(s[0], settings[s[1]], func(v: float) -> void:
			settings[s[1]] = v
			_apply_settings()))
	ui.card("Settings", "", [["Done", func() -> void:
		_save()
		back.call()], ["Full screen on or off", func() -> void:
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)]], false, extra)

func _apply_settings() -> void:
	sound.volume("Sound", settings.sound)
	sound.volume("Music", settings.music)

func _save() -> void:
	# Written beside the old one first: a crash halfway leaves the old one whole.
	var f := FileAccess.open(save_path + ".new", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"settings": settings, "run": run}))
		f.close()
		var moved := DirAccess.rename_absolute(save_path + ".new", save_path)
		if moved != OK:
			push_warning("could not save: %s" % error_string(moved))
	else:
		push_warning("could not save: %s" % error_string(FileAccess.get_open_error()))

func _load() -> void:
	if FileAccess.file_exists(save_path):
		var data: Variant = read_json(save_path)
		if data is Dictionary and data.get("settings") is Dictionary:
			settings.merge(data.settings, true)
		if data is Dictionary and data.get("run") is Dictionary and data.run.has_all(new_run().keys()) and int(data.run.night) < nights.size() and int(data.run.format) == FORMAT:
			run = data.run

func _clear() -> void:
	choose("")
	nilbog.active = false
	if _flight:
		_flight.kill()
	house.bring_back()
	house.flying = false
	house.show_way(false)
	_dress()
	nilbog.health = nilbog.full
	nilbog.position = house.loot_at + Vector3(-1.2, 0, -2.5)
	for box in [things, scraps]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	traps.clear()
	sprouts.clear()
	heroes.clear()
	_file.clear()
	_parties.clear()
	_talk.clear()
	ui.speech.text = ""
	_taken = false
	_taunt_wait = 0.0
	_toss_wait = 0.0
	scrap = int(tuning.start_scrap) if int(run.scrap) < 0 else int(run.scrap)
	mushrooms = int(run.mushrooms)
	loot = tuning.loot
	beaten_count = 0
	best_chain = 1.0
	house.show_loot(loot, tuning.loot)
	house.show_rooms(run.rooms, rooms)
	for t in run.traps:
		var trap := _add_trap(t[0], Vector2i(int(t[1]), int(t[2])))
		for u in t[3]:
			trap.add_up(u)
		if t[4] != "set":
			trap.spoil(t[4])
	for c in run.sprouts:
		_add_sprout(Vector2i(int(c[0]), int(c[1])))
	for i in int(tuning.ants) + int(more("ants")):
		var a := Ant.new()
		a.house = house
		a.scraps = scraps
		a.speed = float(tuning.ant_speed) + more("ant_speed")
		a.position = house.loot_at + Vector3(-1, 0, (i % 3) - 1)
		a.delivered.connect(func(n: int) -> void:
			scrap += n
			sound.play("coin", 1.3))
		things.add_child(a)

func _dress() -> void:
	nilbog.full = float(tuning.nilbog_health) + more("health")
	nilbog.mends = float(tuning.nilbog_mends_per_second) + more("mend")
	nilbog.walk = float(tuning.walk_speed) + more("walk")
	nilbog.dash_more = 1.0 + more("dash")
	nilbog.doll.bare()
	for slot in run.gear:
		nilbog.doll.wear(slot, run.gear[slot], gear[run.gear[slot]].color)

# --- traps ---

func unlocked() -> Array:
	return traps_data.keys().filter(func(k: String) -> bool: return int(traps_data[k].night) <= int(run.night) + 1)

## What the bar along the bottom offers: the traps, and Sprouts once there are mushrooms.
func offers() -> Array:
	var list := unlocked()
	if mushrooms >= int(tuning.sprout_cost) or not sprouts.is_empty() or run.rooms.has("farm"):
		list.append("sprout")
	return list

func choose(kind: String) -> void:
	chosen = "" if kind == chosen else kind
	_ghost.hide()
	_pace()

## Time slows while a trap is in hand during a raid.
func _pace() -> void:
	Engine.time_scale = tuning.slow_time if chosen != "" and phase == "raid" else 1.0

func aim() -> Vector2i:
	if pads:
		return house.cell(nilbog.position + nilbog.facing * 1.1)
	var m := get_viewport().get_mouse_position()
	var from := camera.project_ray_origin(m)
	var way := camera.project_ray_normal(m)
	if absf(way.y) < 0.001:
		return Vector2i(-1, -1)
	return house.cell(from - way * from.y / way.y)

func can_pay(kind: String) -> bool:
	return mushrooms >= int(tuning.sprout_cost) if kind == "sprout" else scrap >= int(traps_data[kind].cost)

func is_free(c: Vector2i) -> bool:
	return house.can_place(c) and not traps.has(c) and not sprouts.has(c)

func place(kind: String, c: Vector2i) -> bool:
	if phase not in ["prep", "raid"] or kind not in offers() or not is_free(c) or not can_pay(kind):
		sound.play("bad", 1.5)
		return false
	if kind == "sprout":
		mushrooms -= int(tuning.sprout_cost)
		_add_sprout(c)
		sound.play("hop")
	else:
		scrap -= int(traps_data[kind].cost)
		_add_trap(kind, c)
		sound.play("drop")
	return true

func _add_trap(kind: String, c: Vector2i) -> Trap:
	var t := Trap.new()
	t.setup(kind, traps_data[kind], c)
	t.position = house.at(c)
	t.haste = 1.0 + more("reset")
	things.add_child(t)
	traps[c] = t
	return t

func _add_sprout(c: Vector2i) -> void:
	var s := Sprout.new()
	s.cell = c
	s.position = house.at(c)
	things.add_child(s)
	sprouts[c] = s

func sell(c: Vector2i) -> void:
	if traps.has(c):
		scrap += int(traps[c].worth() * float(tuning.refund) * (0.5 if traps[c].state == "broken" else 1.0))
		traps[c].queue_free()
		traps.erase(c)
		sound.play("pick")
	elif sprouts.has(c):
		mushrooms += int(tuning.sprout_cost) - 1
		sprouts[c].queue_free()
		sprouts.erase(c)
		sound.play("pick")

func mend_cost(t: Trap) -> int:
	return int(t.worth() * float(tuning.repair))

func mend(t: Trap) -> bool:
	if t.state == "broken" and scrap < mend_cost(t):
		return false
	if t.state == "broken":
		scrap -= mend_cost(t)
	t.mend()
	sound.play("drop")
	return true

func improve(t: Trap, id: String) -> bool:
	var cost := int(tuning.upgrade_cost) * (t.ups.size() + 1)
	if scrap < cost or id in t.ups or t.ups.size() >= int(tuning.upgrades_most):
		return false
	scrap -= cost
	t.add_up(id)
	sound.play("coin")
	return true

func _trap_card(t: Trap) -> void:
	get_tree().paused = true
	var buttons := [["Leave it", _resume]]
	if t.state != "set":
		var cost := mend_cost(t) if t.state == "broken" else 0
		buttons.append(["Mend it (%d)" % cost, func() -> void:
			mend(t)
			_trap_card(t), scrap < cost])
	elif t.ups.size() < int(tuning.upgrades_most):
		var cost := int(tuning.upgrade_cost) * (t.ups.size() + 1)
		for id in upgrades:
			if id not in t.ups:
				buttons.append(["%s (%d)\n%s" % [upgrades[id].name, cost, upgrades[id].text], func() -> void:
					improve(t, id)
					_trap_card(t), scrap < cost])
	buttons.append(["Take it away", func() -> void:
		sell(t.cell)
		_resume()])
	var has := ", ".join(t.ups.map(func(u: String) -> String: return upgrades[u].name))
	ui.card(t.data.name, "%s\n\n%s\nScrap: %d" % [t.data.tip, "Improved: " + has if has else "Two improvements at most.", scrap], buttons)

func _spring(t: Trap, first: Hero) -> void:
	t.sprung()
	sound.play({"spikes": "thud", "glue": "splosh", "feathers": "throw", "marbles": "hop", "goose": "honk", "cauldron": "clang"}[t.kind])
	var area: float = t.data.get("area", 0.0)
	for who in heroes.duplicate():
		if who == first or area > 0.0 and who.is_up() and who.position.distance_to(t.position) < area:
			_strike(t, who)

func _strike(t: Trap, who: Hero) -> void:
	var d := t.data
	var stuck := who.is_slow()
	var many := who.chain(t.kind, 2 if "chaining" in t.ups else 1, tuning, float(tuning.chain_most) + more("chain"))
	best_chain = maxf(best_chain, many)
	if d.has("slow"):
		who.slow(d.slow, float(d.slow_seconds) + more("slow_seconds"))
	if d.has("stun"):
		who.stun(d.stun)
	var nerve: float = d.morale
	if t.kind == "feathers":
		who.doll.feather()
		if stuck:
			nerve = d.stuck_morale
	if many > 1.0:
		_drop_scrap(who.position, int(tuning.chain_scrap))
		if _proud_wait <= 0.0:
			_proud_wait = 11.0
			say("nilbog", d.proud.pick_random())
	many *= 1.5 if "brutal" in t.ups else 1.0
	var hit := roundi(float(d.damage) * many + nerve * many)
	_pop("%d" % hit, who.position, "ffffff")
	if many >= 1.6:
		_pop("CHAIN x%.1f" % many, who.position + Vector3.UP * 0.5, "ffc040")
	if t.kind in ["cauldron", "goose"]:
		_shake = 0.25
	who.hurt(float(d.damage) * many, nerve * many)
	if d.has("shove"):
		who.shove(d.shove)

## A word or a number that floats up and fades.
func _pop(text: String, where: Vector3, color: String) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 72
	l.outline_size = 18
	l.pixel_size = 0.005
	l.modulate = Color(color)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = where + Vector3(randf_range(-0.3, 0.3), 1.7, 0)
	things.add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y + 0.9, 0.8)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN)
	t.tween_callback(l.queue_free)

func _mind_traps(delta: float) -> void:
	for h in heroes.duplicate():
		if not h.is_up():
			continue
		var c := house.cell(h.position)
		if not traps.has(c) or not traps[c].ready_to_go() or h.position.distance_to(house.at(c)) >= 0.35:
			continue
		var t: Trap = traps[c]
		if h.data.has("disarm") and randf() < h.data.disarm * h.level.skill * (0.3 if "hidden" in t.ups else 1.0):
			t.spoil("disarmed")
			h.stun(0.8)
			sound.play("pick", 0.7)
			call_out(h.title, words.disarmed.pick_random(), h.data.voice)
		else:
			_spring(t, h)
	for t: Trap in traps.values():
		if t.state == "disarmed" and nilbog.up() and t.position.distance_to(nilbog.position) < tuning.rearm_reach and t.touch(delta):
			sound.play("drop")
	for s: Sprout in sprouts.values():
		s.work(delta, traps, heroes, tuning)

# --- the raid ---

func enter(cls: String, level: String, called := "") -> Hero:
	var h := Hero.new()
	var lv: Dictionary = levels[level].duplicate()
	lv.power *= 1.0 + float(tuning.tougher_each_night) * int(run.night)
	h.setup(heroes_data[cls], lv, house, called)
	h.nilbog = nilbog
	h.reached_loot.connect(_on_loot)
	h.beaten.connect(_on_beaten)
	h.cast.connect(_on_cast)
	h.undressed.connect(func(what: String, line: String) -> void:
		h.doll.take_off(what, things)
		sound.play("clang", 0.7)
		call_out(h.title, line, h.data.voice))
	h.hit_nilbog.connect(func(n: float) -> void:
		nilbog.hurt(n)
		sound.play("thud"))
	h.gone.connect(_on_gone)
	h.set_meta("revive", 0.0)
	h.set_meta("zap", 4.0)
	things.add_child(h)
	heroes.append(h)
	return h

func _on_gone(who: Hero) -> void:
	heroes.erase(who)
	if who.henrietta and who.is_up():
		_taken = true
		house.bring_back()   # out of his arms before he is gone
		if phase == "raid":
			_finish(false)
	elif who.data.has("king") and who.is_up() and phase == "raid":
		_finish(false)   # an unbeaten king is no victory

func at_home() -> bool:
	return house.henrietta.get_parent() == house and not house.flying

func _on_loot(who: Hero) -> void:
	# She is in the air, or in another's arms: he stands there and waits for her.
	if who.data.get("wants", "") == "henrietta" and (house.flying or who.data.has("king") and not at_home()):
		return
	sound.play("bad")
	if who.data.get("wants", "") == "henrietta" and at_home():
		who.grab(0, house.henrietta)
		say("henrietta", words.grabbed.pick_random())
		return
	var n := mini(loot, int(who.data.carry))
	loot -= n
	house.show_loot(loot, tuning.loot)
	who.grab(n)
	if n > 0:
		say("henrietta", words.stolen.pick_random())

func _let_go(who: Hero) -> void:
	loot += who.loot
	who.loot = 0
	house.show_loot(loot, tuning.loot)
	if who.henrietta:
		who.henrietta = false
		house.bring_back()
		say("henrietta", words.saved.pick_random())

func _on_beaten(who: Hero) -> void:
	var had_her := who.henrietta
	_let_go(who)
	sound.play("good")
	who.doll.take_off("pants", things)
	if not who.counted:
		who.counted = true
		beaten_count += 1
		_drop_scrap(who.position, int(who.data.scrap) + int(more("hero_scrap")))
	if not who.risen and not who.data.has("king"):
		for c in heroes:
			if c != who and c.is_up() and c.data.has("revive") and c.get_meta("revive") <= 0.0 and c.position.distance_to(who.position) < tuning.revive_reach:
				c.set_meta("revive", float(c.data.revive))
				who.rise()
				call_out(c.title, words.revived.pick_random(), c.data.voice)
				return
	if not had_her:
		call_out(who.title, who.data.beaten.pick_random(), who.data.voice)

func _on_cast(who: Hero) -> void:
	sound.play("zap")
	var b := Bolt.new()
	b.position = who.position
	b.way = (nilbog.position - who.position).normalized()
	b.speed = tuning.bolt_speed
	b.damage = who.data.hit * sqrt(who.level.power)
	b.nilbog = nilbog
	b.house = house
	b.hit.connect(func(n: float) -> void:
		nilbog.hurt(n)
		sound.play("thud"))
	things.add_child(b)

func _drop_scrap(where: Vector3, amount: int) -> void:
	var s := Shapes.part({"shape": "box", "size": [0.26, 0.2, 0.24], "at": [0, 0, 0], "color": "c8b080", "glow": 0.3, "tilt": randf_range(-30, 30)})
	var c := house.cell(where)
	if not house.grid.is_in_boundsv(c) or house.grid.is_point_solid(c):
		c = house.door_cell
	s.position = house.at(c) + Vector3(randf_range(-0.3, 0.3), 0.12, randf_range(-0.3, 0.3))
	s.set_meta("amount", amount)
	scraps.add_child(s)

func _on_swung(from: Vector3, way: Vector3) -> void:
	sound.play("throw")
	for h in heroes.duplicate():
		var to: Vector3 = h.position - from
		if h.is_up() and to.length() < float(tuning.pan_reach) and (to.length() < 0.5 or to.normalized().dot(way) > 0.2) and house.sees(from, h.position):
			sound.play("clang", 1.2)
			h.hurt(float(tuning.pan_damage) * (1.0 + more("pan_damage")), float(tuning.pan_morale) * (1.0 + more("pan_morale")))
			h.panned(float(tuning.pan_push) + more("pan_push"))

func taunt() -> bool:
	if phase != "raid" or "taunt" not in run.skills or _taunt_wait > 0.0 or not nilbog.up():
		return false
	_taunt_wait = tuning.taunt_every
	nilbog.doll.joy = 1.0
	say("nilbog", words.taunt.pick_random())
	for h in heroes.duplicate():
		if h.is_up() and h.position.distance_to(nilbog.position) < tuning.taunt_reach:
			h.stun(tuning.taunt_seconds)
			h.hurt(0, tuning.taunt_morale)
	return true

func toss() -> bool:
	if phase != "raid" or "toss" not in run.skills or _toss_wait > 0.0 or not nilbog.up() or not at_home():
		return false
	var best: Hero = null
	for h in heroes:
		if h.is_up() and h.position.distance_to(nilbog.position) < tuning.toss_reach and (best == null or h.position.distance_to(nilbog.position) < best.position.distance_to(nilbog.position)):
			best = h
	if best == null:
		return false
	_toss_wait = tuning.toss_every
	house.flying = true
	var bird := house.henrietta
	bird.position = nilbog.position + Vector3.UP
	say("henrietta", words.toss.pick_random())
	var target := best.position
	var him: WeakRef = weakref(best)   # he may be gone before she lands
	_flight = bird.create_tween()
	var t := _flight
	t.tween_property(bird, "position", target + Vector3.UP * 0.9, 0.35)
	t.tween_callback(func() -> void:
		house.flying = false   # she flutters home from here
		sound.play("honk", 1.5)
		var hit: Hero = him.get_ref()
		if hit and hit.is_up():
			hit.hurt(tuning.toss_damage, tuning.toss_morale)
			hit.shove(1.5)
			_pop("BK-KAW!", hit.position, "ffe060"))
	return true

func say(who: String, text: String) -> void:
	call_out(NAMES[who], text, {"nilbog": 1.3, "henrietta": 1.9}[who])

func call_out(who: String, text: String, pitch: float) -> void:
	ui.speech.text = "%s:  “%s”" % [who, text]
	_talk_left = clampf(text.length() * 0.07, 2.2, 5.0)
	sound.speak(text, pitch)

func _raid(delta: float) -> void:
	_party_wait -= delta
	_file_wait -= delta
	for h in heroes.duplicate():
		if h.data.has("revive"):
			h.set_meta("revive", h.get_meta("revive") - delta)
		if h.data.has("zap") and h.is_up() and h.level.has("cape"):   # a rookie can't yet
			h.set_meta("zap", h.get_meta("zap") - delta)
			if h.get_meta("zap") <= 0.0:
				for t: Trap in traps.values():
					if t.state == "set" and t.position.distance_to(h.position) < 3.0 and house.sees(h.position, t.position):
						t.spoil("broken")
						h.set_meta("zap", float(h.data.zap))
						h.stun(0.6)
						sound.play("zap", 0.7)
						break
		if h.henrietta and h.data.has("king"):
			h.hurt(4.0 * delta, 0)   # she pecks
	if not _file.is_empty():
		if _file_wait <= 0.0:
			_file_wait = tuning.file_gap_seconds
			var f: Array = _file.pop_front()
			var h := enter(f[0], f[1])
			if randf() < 0.5:
				call_out(h.title, h.data.lines.pick_random(), h.data.voice)
	elif not _parties.is_empty():
		if _party_wait <= 0.0 or heroes.is_empty():
			_file = _parties.pop_front()
			_party_wait = nights[run.night].every
	elif heroes.is_empty():
		if _featured:
			_finish(loot > 0)
			return
		_featured = true
		var f: Dictionary = nights[run.night].featured
		enter(f.class, f.level, f.name)
		call_out(f.name, f.line, heroes_data[f.class].voice)
	if phase == "raid" and loot <= 0 and heroes.all(func(h: Hero) -> bool: return h.loot == 0):
		_finish(false)   # all of it is out of the door

func _physics_process(delta: float) -> void:
	_proud_wait -= delta
	_taunt_wait -= delta
	_toss_wait -= delta
	if phase not in ["prep", "raid"]:
		return
	_mind_traps(delta)
	if run.rooms.has("workshop"):
		_work_wait -= delta
		if _work_wait <= 0.0:
			_work_wait = float(tuning.workshop_every) / more("workshop")
			scrap += 1
	_boxers_wait -= delta
	if _boxers_wait <= 0.0 and _talk_left <= 0.0 and (run.gear.has("legs") or run.gear.has("body")):
		_boxers_wait = randf_range(45, 80)
		say("nilbog", words.boxers.pick_random())
	if phase == "prep":
		clock -= delta
		if clock <= 0.0:
			start_raid()
	else:
		_raid(delta)

func _process(delta: float) -> void:
	var goal := Vector3(clampf(nilbog.position.x, 4.5, 16.5), 11.2, 11.0)
	camera.position = goal if phase in ["title", "card"] else camera.position.lerp(goal, minf(1.0, delta * 4.0))
	_shake = maxf(0.0, _shake - delta)
	camera.h_offset = randf_range(-1, 1) * _shake * 0.5
	camera.v_offset = randf_range(-1, 1) * _shake * 0.5
	_talk_left -= delta
	if _talk_left <= 0.0:
		if _talk.is_empty():
			ui.speech.text = ""
		else:
			var t: Array = _talk.pop_front()
			say(t[0], t[1])
	var on := phase in ["prep", "raid"]
	ui.till.visible = on
	ui.prompt.visible = on
	var list := []
	if on:
		for k: String in offers():
			list.append([str(list.size() + 1), "Sprout" if k == "sprout" else traps_data[k].name, "%d mushrooms" % tuning.sprout_cost if k == "sprout" else "%d scrap" % traps_data[k].cost, can_pay(k), k == chosen])
	ui.tools(list)
	if not on:
		return
	var left := "They come in %d" % ceili(clock) if phase == "prep" else "Raid: %d to come" % (_file.size() + _parties.reduce(func(n: int, p: Array) -> int: return n + p.size(), 0) + int(not _featured) + heroes.size())
	ui.till.text = "Night %d      Scrap %d%s      Hoard %d of %d      Nilbog %d      %s" % [int(run.night) + 1, scrap, "      Mushrooms %d" % mushrooms if "sprout" in offers() else "", loot, tuning.loot, ceili(maxf(0.0, nilbog.health)), left]
	ui.prompt.text = _hint()
	if chosen != "":
		var c := aim()
		_ghost.visible = house.grid.is_in_boundsv(c)
		_ghost.position = house.at(c) + Vector3.UP * 0.05
		_ghost.material_override.albedo_color = Color("60ff80") if is_free(c) and can_pay(chosen) else Color("ff5040")
		_ghost.material_override.emission = _ghost.material_override.albedo_color

func _hint() -> String:
	if chosen == "sprout":
		return "Sets disarmed traps again and hurries the rest. Hides from heroes."
	if chosen != "":
		return traps_data[chosen].tip
	if phase == "prep":
		return "Enter: let them in      Click a trap: improve or mend it"
	var can: Array[String] = []
	if "taunt" in run.skills:
		can.append("F: taunt" if _taunt_wait <= 0.0 else "taunt %d" % ceili(_taunt_wait))
	if "toss" in run.skills:
		can.append("C: chicken" if _toss_wait <= 0.0 else "chicken %d" % ceili(_toss_wait))
	return "      ".join(can)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion and absf(event.axis_value) > 0.4:
		pads = true
	elif event is InputEventMouse or event is InputEventKey:
		pads = false
	if phase not in ["prep", "raid"] or murphy:
		return
	var kinds := offers()
	for i in kinds.size():
		if event.is_action_pressed("trap%d" % (i + 1)):
			choose(kinds[i])
	if event.is_action_pressed("next_trap"):
		var i := kinds.find(chosen) + 1
		choose(kinds[i] if i < kinds.size() else chosen)
	elif event.is_action_pressed("act"):
		if chosen != "":
			place(chosen, aim())
		elif phase == "prep" and traps.has(aim()):
			_trap_card(traps[aim()])
		else:
			if not pads:
				var way := house.at(aim()) - nilbog.position
				if way.length() > 0.4:
					nilbog.facing = Vector3(way.x, 0, way.z).normalized()
			nilbog.swing()
	elif event.is_action_pressed("cancel"):
		if chosen != "":
			choose("")
		else:
			sell(aim())
	elif event.is_action_pressed("dash"):
		nilbog.dash()
	elif event.is_action_pressed("taunt"):
		taunt()
	elif event.is_action_pressed("toss"):
		toss()
	elif event.is_action_pressed("begin"):
		start_raid()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and phase in ["prep", "raid"] and not get_tree().paused:
		_pause()

func _keys() -> void:
	var keys := {"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "dash": [KEY_SPACE],
		"begin": [KEY_ENTER], "pause": [KEY_ESCAPE], "accept": [KEY_E], "trap1": [KEY_1], "trap2": [KEY_2], "trap3": [KEY_3], "trap4": [KEY_4], "trap5": [KEY_5], "trap6": [KEY_6], "trap7": [KEY_7], "taunt": [KEY_F], "toss": [KEY_C], "next_trap": [KEY_TAB], "act": [], "cancel": [KEY_Q]}
	var buttons := {"dash": JOY_BUTTON_A, "act": JOY_BUTTON_X, "cancel": JOY_BUTTON_B, "next_trap": JOY_BUTTON_RIGHT_SHOULDER, "begin": JOY_BUTTON_Y, "taunt": JOY_BUTTON_DPAD_LEFT, "toss": JOY_BUTTON_DPAD_RIGHT, "pause": JOY_BUTTON_START}
	var sticks := {"left": [JOY_AXIS_LEFT_X, -1], "right": [JOY_AXIS_LEFT_X, 1], "forward": [JOY_AXIS_LEFT_Y, -1], "back": [JOY_AXIS_LEFT_Y, 1]}
	for a in keys:
		if not InputMap.has_action(a):
			InputMap.add_action(a, 0.25)
		for k in keys[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
	for a in buttons:
		var e := InputEventJoypadButton.new()
		e.button_index = buttons[a]
		InputMap.action_add_event(a, e)
	for a in sticks:
		var e := InputEventJoypadMotion.new()
		e.axis = sticks[a][0]
		e.axis_value = sticks[a][1]
		InputMap.action_add_event(a, e)
	for m in [["act", MOUSE_BUTTON_LEFT], ["cancel", MOUSE_BUTTON_RIGHT]]:
		var e := InputEventMouseButton.new()
		e.button_index = m[1]
		InputMap.action_add_event(m[0], e)

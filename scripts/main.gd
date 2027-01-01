extends Node3D
## Nights: a story card, time to set traps, then the raid.

const NAMES := {"nilbog": "Nilbog", "henrietta": "Henrietta"}

var tuning: Dictionary = read_json("res://data/tuning.json")
var traps_data: Dictionary = read_json("res://data/traps.json")
var heroes_data: Dictionary = read_json("res://data/heroes.json")
var levels: Dictionary = read_json("res://data/levels.json")
var nights: Array = read_json("res://data/nights.json")

var save_path := "user://save.json"
var settings := {"mouse": 1.0, "sound": 1.0, "music": 0.7}
var night := 0
var phase := "title"   # title, card, prep, raid, won, lost
var scrap := 0
var loot := 0
var clock := 0.0
var chosen := ""
var pads := false
var traps := {}        # cell -> Trap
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
var _way := PackedVector3Array()

static func read_json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))

func _ready() -> void:
	_keys()
	add_child(house)
	house.build(read_json("res://data/map.json"))
	_way = house.path(house.at(house.door_cell), house.loot_at)
	for n in [sound, ui, things, scraps, camera, _ghost]:
		add_child(n)
	nilbog.setup(tuning)
	add_child(nilbog)
	nilbog.swung.connect(_on_swung)
	nilbog.knocked_out.connect(func() -> void:
		sound.play("bad")
		say("henrietta", "He'll be up in a moment. He bounces."))
	_ghost.mesh = BoxMesh.new()
	_ghost.mesh.size = Vector3(0.96, 0.06, 0.96)
	_ghost.material_override = Shapes.material("60ff80", 1.0)
	_ghost.hide()
	camera.fov = 42
	camera.rotation.x = -0.98
	ui.pause_asked.connect(_pause)
	_load()
	_apply_settings()
	title()
	if Murphy.wanted():
		watch()

func watch() -> void:
	murphy = Murphy.new()
	murphy.game = self
	nilbog.steer = Vector2.ZERO
	add_child(murphy)
	AudioServer.set_bus_mute(0, true)   # several windows may play at once
	ui.corner("Murphy is playing")

# --- screens ---

func title() -> void:
	_clear()
	phase = "title"
	sound.song("night")
	ui.card("NILBOG'S LOST & FOUND", "No Returns\n\nHeroes keep breaking in to steal the hoard.\nSet traps in the hall. Chain them. Keep the pan handy.\n\nWASD: move      Space: dash      Left click: frying pan\n1 2 3: choose a trap, left click: place it, right click: put away or sell\nEnter: let them in early      Esc: pause", [["Defend the house", start_night], ["Settings", _settings.bind(title)], ["Leave", get_tree().quit]])

func start_night() -> void:
	_clear()
	phase = "card"
	var n: Dictionary = nights[night]
	sound.play("paper")
	ui.card("Night %d: %s" % [night + 1, n.title], n.card, [["Set the traps", start_prep]], true)

func start_prep() -> void:
	ui.close()
	phase = "prep"
	clock = tuning.prep_seconds
	nilbog.active = true
	_talk = nights[night].say.duplicate()
	_talk_left = 0.0

func start_raid() -> void:
	if phase != "prep":
		return
	phase = "raid"
	_parties = nights[night].parties.duplicate(true)
	_party_wait = 0.0
	_featured = false
	sound.play("bell")

func _finish(won: bool) -> void:
	phase = "won" if won else "lost"
	nilbog.active = false
	choose("")
	_talk.clear()
	ui.speech.text = ""
	sound.song("home" if won else "night")
	sound.play("good" if won else "bad")
	var n: Dictionary = nights[night]
	var tally := "\n\nHoard saved: %d of %d     Pants collected: %d     Best chain: x%.1f" % [loot, tuning.loot, beaten_count, best_chain]
	ui.card("THE HOARD IS SAFE" if won else "CLEANED OUT", (n.won if won else n.lost) + tally, [["Play the night again", start_night], ["Title", title]], true)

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
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"settings": settings}))
	else:
		push_warning("could not save: %s" % error_string(FileAccess.get_open_error()))

func _load() -> void:
	if FileAccess.file_exists(save_path):
		var data: Variant = read_json(save_path)
		if data is Dictionary and data.get("settings") is Dictionary:
			settings.merge(data.settings, true)

func _clear() -> void:
	choose("")
	nilbog.active = false
	nilbog.health = tuning.nilbog_health
	nilbog.position = house.loot_at + Vector3(-1.2, 0, -2.5)
	for box in [things, scraps]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	traps.clear()
	heroes.clear()
	_file.clear()
	_parties.clear()
	_talk.clear()
	ui.speech.text = ""
	scrap = tuning.start_scrap
	loot = tuning.loot
	beaten_count = 0
	best_chain = 1.0
	house.show_loot(loot, tuning.loot)
	for i in int(tuning.ants):
		var a := Ant.new()
		a.house = house
		a.scraps = scraps
		a.speed = tuning.ant_speed
		a.position = house.loot_at + Vector3(-1, 0, i - 1)
		a.delivered.connect(func(n: int) -> void:
			scrap += n
			sound.play("coin", 1.3))
		things.add_child(a)

# --- traps ---

func choose(kind: String) -> void:
	chosen = "" if kind == chosen else kind
	_ghost.hide()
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

func place(kind: String, c: Vector2i) -> bool:
	var d: Dictionary = traps_data[kind]
	if phase not in ["prep", "raid"] or not house.can_place(c) or traps.has(c) or scrap < int(d.cost):
		sound.play("bad", 1.5)
		return false
	scrap -= int(d.cost)
	var t := Trap.new()
	t.setup(kind, d, c)
	t.position = house.at(c)
	t.sprung.connect(_on_sprung)
	things.add_child(t)
	traps[c] = t
	sound.play("drop")
	return true

func sell(c: Vector2i) -> void:
	if traps.has(c):
		scrap += int(traps[c].data.cost * tuning.refund)
		traps[c].queue_free()
		traps.erase(c)
		sound.play("pick")

func _on_sprung(t: Trap, who: Hero) -> void:
	var d := t.data
	var stuck := who.is_slow()
	var many := who.chain(t.kind, tuning)
	best_chain = maxf(best_chain, many)
	sound.play({"spikes": "thud", "glue": "hop", "feathers": "throw"}[t.kind])
	if d.has("slow"):
		who.slow(d.slow, d.slow_seconds)
	var nerve: float = d.morale
	if t.kind == "feathers":
		who.doll.feather()
		if stuck:
			nerve = d.stuck_morale
	if many > 1.0:
		_drop_scrap(who.position, int(tuning.chain_scrap))
		if _proud_wait <= 0.0:
			_proud_wait = 9.0
			say("nilbog", d.proud)
	who.hurt(float(d.damage) * many, nerve * many)

# --- the raid ---

func _enter(cls: String, level: String, called := "") -> Hero:
	var h := Hero.new()
	h.setup(heroes_data[cls], levels[level], _way, called)
	h.nilbog = nilbog
	h.reached_loot.connect(_on_loot)
	h.beaten.connect(_on_beaten)
	h.hit_nilbog.connect(func(n: float) -> void:
		nilbog.hurt(n)
		sound.play("thud"))
	h.gone.connect(func(who: Hero) -> void: heroes.erase(who))
	things.add_child(h)
	heroes.append(h)
	return h

func _on_loot(who: Hero) -> void:
	var n := mini(loot, int(who.data.carry))
	loot -= n
	house.show_loot(loot, tuning.loot)
	who.grab(n)
	sound.play("bad")
	say("henrietta", ["That was ours, dear.", "He's got the good teapot.", "Stop him on the way OUT, then."].pick_random())

func _on_beaten(who: Hero) -> void:
	beaten_count += 1
	loot += who.loot
	who.loot = 0
	house.show_loot(loot, tuning.loot)
	who.doll.drop_pants(things)
	_drop_scrap(who.position, int(who.data.scrap))
	sound.play("good")
	call_out(who.title, who.data.beaten.pick_random(), who.data.voice)

func _drop_scrap(where: Vector3, amount: int) -> void:
	var s := Shapes.part({"shape": "box", "size": [0.26, 0.2, 0.24], "at": [0, 0, 0], "color": "c8b080", "glow": 0.3, "tilt": randf_range(-30, 30)})
	s.position = house.at(house.cell(where)) + Vector3(randf_range(-0.3, 0.3), 0.12, randf_range(-0.3, 0.3))
	s.set_meta("amount", amount)
	scraps.add_child(s)

func _on_swung(from: Vector3, way: Vector3) -> void:
	sound.play("throw")
	for h in heroes.duplicate():
		var to: Vector3 = h.position - from
		if h.state != "beaten" and to.length() < float(tuning.pan_reach) and (to.length() < 0.5 or to.normalized().dot(way) > 0.2):
			sound.play("bell", 0.6)
			h.push_back(tuning.pan_push)
			h.hurt(tuning.pan_damage, tuning.pan_morale)

func say(who: String, text: String) -> void:
	call_out(NAMES[who], text, {"nilbog": 1.3, "henrietta": 1.9}[who])

func call_out(who: String, text: String, pitch: float) -> void:
	ui.speech.text = "%s:  “%s”" % [who, text]
	_talk_left = clampf(text.length() * 0.07, 2.2, 5.0)
	sound.speak(text, pitch)

func _raid(delta: float) -> void:
	_party_wait -= delta
	_file_wait -= delta
	if not _file.is_empty():
		if _file_wait <= 0.0:
			_file_wait = tuning.file_gap_seconds
			var f: Array = _file.pop_front()
			var h := _enter(f[0], f[1])
			if randf() < 0.6:
				call_out(h.title, h.data.lines.pick_random(), h.data.voice)
	elif not _parties.is_empty():
		if _party_wait <= 0.0 or heroes.is_empty():
			_file = _parties.pop_front()
			_party_wait = nights[night].every
	elif heroes.is_empty():
		if _featured:
			_finish(loot > 0)
			return
		_featured = true
		var f: Dictionary = nights[night].featured
		_enter(f.class, f.level, f.name)
		call_out(f.name, f.line, 0.7)
	if loot <= 0 and heroes.all(func(h: Hero) -> bool: return h.loot == 0):
		_finish(false)   # all of it is out of the door

func _physics_process(delta: float) -> void:
	_proud_wait -= delta
	if phase == "prep":
		clock -= delta
		if clock <= 0.0:
			start_raid()
	elif phase == "raid":
		for h in heroes.duplicate():
			var c := house.cell(h.position)
			if h.state != "beaten" and traps.has(c) and traps[c].ready_to_go() and h.position.distance_to(house.at(c)) < 0.35:
				traps[c].spring(h)
		_raid(delta)

func _process(delta: float) -> void:
	var goal := Vector3(clampf(nilbog.position.x, 4.5, 16.5), 11.2, 11.2)
	camera.position = goal if phase in ["title", "card"] else camera.position.lerp(goal, minf(1.0, delta * 4.0))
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
		for k in traps_data:
			list.append([str(list.size() + 1), traps_data[k].name, int(traps_data[k].cost), scrap >= int(traps_data[k].cost), k == chosen])
	ui.tools(list)
	if not on:
		return
	var left := "They come in %d" % ceili(clock) if phase == "prep" else "Raid: %d to come" % (_file.size() + _parties.reduce(func(n: int, p: Array) -> int: return n + p.size(), 0) + int(not _featured) + heroes.size())
	ui.till.text = "Scrap %d      Hoard %d of %d      Nilbog %d      %s" % [scrap, loot, tuning.loot, ceili(maxf(0.0, nilbog.health)), left]
	ui.prompt.text = traps_data[chosen].tip if chosen != "" else ("Enter: let them in" if phase == "prep" else "")
	if chosen != "":
		var c := aim()
		_ghost.visible = house.grid.is_in_boundsv(c)
		_ghost.position = house.at(c) + Vector3.UP * 0.05
		var ok: bool = house.can_place(c) and not traps.has(c) and scrap >= int(traps_data[chosen].cost)
		_ghost.material_override.albedo_color = Color("60ff80") if ok else Color("ff5040")
		_ghost.material_override.emission = _ghost.material_override.albedo_color

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton or event is InputEventJoypadMotion and absf(event.axis_value) > 0.4:
		pads = true
	elif event is InputEventMouse or event is InputEventKey:
		pads = false
	if phase not in ["prep", "raid"]:
		return
	var kinds := traps_data.keys()
	for i in kinds.size():
		if event.is_action_pressed("trap%d" % (i + 1)):
			choose(kinds[i])
	if event.is_action_pressed("next_trap"):
		var i := kinds.find(chosen) + 1
		choose(kinds[i] if i < kinds.size() else chosen)
	elif event.is_action_pressed("act"):
		if chosen != "":
			place(chosen, aim())
		else:
			if not pads:
				var c := aim()
				var way := house.at(c) - nilbog.position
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
	elif event.is_action_pressed("begin"):
		start_raid()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and phase in ["prep", "raid"] and not get_tree().paused:
		_pause()

func _keys() -> void:
	var keys := {"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "dash": [KEY_SPACE],
		"begin": [KEY_ENTER], "pause": [KEY_ESCAPE], "accept": [KEY_E], "trap1": [KEY_1], "trap2": [KEY_2], "trap3": [KEY_3], "next_trap": [KEY_TAB], "act": [], "cancel": [KEY_Q]}
	var buttons := {"dash": JOY_BUTTON_A, "act": JOY_BUTTON_X, "cancel": JOY_BUTTON_B, "next_trap": JOY_BUTTON_RIGHT_SHOULDER, "begin": JOY_BUTTON_Y, "pause": JOY_BUTTON_START}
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

extends Node3D
## The night shift: who comes, what they make of it, and what the paper says.

const DOOR := Vector3(0, 0, -8.7)
const EXIT := Vector3(4.0, 0, -8.7)
const SLOTS := [0.0, 2.3, -2.3]
const DESK_Z := -1.55

var tuning: Dictionary = read_json("res://data/tuning.json")
var items: Dictionary = read_json("res://data/items.json")
var customers: Dictionary = read_json("res://data/customers.json")
var nights: Array = read_json("res://data/nights.json")
var endings: Dictionary = read_json("res://data/endings.json")
var upgrades: Array = read_json("res://data/upgrades.json")

var save_path := "user://save.json"
var state := new_state()                     # this run, as it stood at the last morning paper
var memory := {"found": {}, "endings": {}}   # kept from run to run
var settings := {"mouse": 1.0, "sound": 1.0, "music": 0.7}

var phase := "title"   # title, note, night, paper, ending
var ending := ""
var paper: Array[String] = []
var line: Array[Customer] = []
var world := World.new()
var sound := Sound.new()
var ui := Screen.new()
var player := Player.new()
var stock := Node3D.new()
var _queue: Array = []
var _falling: Array = []
var _fall_wait := 0.0
var _wait := 0.0
var _speech_left := 0.0
var _curse := ""
var _last_item := ""

static func read_json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))

static func new_state() -> Dictionary:
	return {"night": 0, "coins": 0, "flags": {}, "gone": {}, "upgrades": []}

## A named item beats a trait, a trait beats "*". Traits are tried in the order they are written.
static func judge(who: Dictionary, item_id: String, traits: Array) -> String:
	if who.answers.has(item_id):
		return item_id
	for key: String in who.answers:
		if key.begins_with("#") and traits.has(key.substr(1)):
			return key
	return "*"

func _ready() -> void:
	_keys()
	add_child(world)
	add_child(sound)
	add_child(ui)
	add_child(stock)
	player.setup(tuning)
	add_child(player)
	player.noise.connect(sound.play)
	ui.pause_asked.connect(_pause)
	_load()
	_apply_settings()
	title()

# --- screens ---

func title() -> void:
	phase = "title"
	_clear()
	sound.song("night")
	player.position = Vector3(0, 0.05, 0.9)
	var buttons := [["Start the shift", new_game]]
	if state.night > 0 and state.night < nights.size():
		buttons.push_front(["Go on: night %d" % (int(state.night) + 1), begin_night])
	buttons += [["Settings", _settings.bind(title)], ["Leave", get_tree().quit]]
	var known := ""
	if not memory.found.is_empty():
		known = "\n\nAnswers found: %d of %d     Endings: %d of 3" % [memory.found.size(), answer_count(), memory.endings.size()]
	ui.card("NILBOG'S LOST & FOUND", "No Returns\n\nEverything that is ever lost falls down here.\nYou are Nilbog. You work the desk.\n\nFind what they ask for. Or find something else.\nWhatever you hand over, they keep.\n\nWASD and mouse: move and look      Space: jump\nE: pick up, put down, hand over      Left click: throw      Esc: pause" + known, buttons)

func answer_count() -> int:
	var n := 0
	for c in customers.values():
		n += c.answers.size()
	return n

func new_game() -> void:
	state = new_state()
	_clear()
	begin_night()

func begin_night() -> void:
	var n: Dictionary = nights[state.night]
	phase = "note"
	player.active = false
	paper.clear()
	_restock()
	player.position = Vector3(0, 0.05, 0.9)
	player.rotation = Vector3.ZERO
	player.camera.rotation = Vector3.ZERO
	sound.play("paper")
	ui.card("Night %d: %s" % [int(state.night) + 1, n.title], "A note comes down the pipe.\n\n" + n.note, [["Open the desk", open_desk]], true)

func open_desk() -> void:
	var n: Dictionary = nights[state.night]
	ui.close()
	phase = "night"
	player.active = true
	player.walk = float(tuning.walk_speed) * (float(tuning.boots_factor) if "boots" in state.upgrades else 1.0)
	player.reach = float(tuning.reach) * (float(tuning.arm_factor) if "arm" in state.upgrades else 1.0)
	player.lantern.visible = n.rule == "dark"
	world.set_dark(n.rule == "dark")
	sound.song("night")
	_queue = n.queue.duplicate()
	_wait = 2.0

func _print_paper() -> void:
	phase = "paper"
	player.active = false
	player.drop()
	player.lantern.visible = false
	world.set_dark(false)
	ui.speech.text = ""
	state.night += 1
	_save()
	sound.play("paper")
	_show_paper()

func _show_paper() -> void:
	var buttons := [["Next night", begin_night]]
	for u in upgrades:
		if u.id not in state.upgrades:
			buttons.append(["%s (%d)\n%s" % [u.name, u.cost, u.text], _buy.bind(u), state.coins < u.cost])
	ui.card("THE MORNING MOAT", "%s\n\nTips in the tin: %d" % ["\n\n".join(paper), state.coins], buttons, true)

func _buy(u: Dictionary) -> void:
	if state.coins < u.cost or u.id in state.upgrades:
		return
	state.coins -= u.cost
	state.upgrades.append(u.id)
	sound.play("coin")
	_save()
	_show_paper()

func _end(which: String) -> void:
	phase = "ending"
	ending = which
	player.active = false
	player.drop()
	ui.speech.text = ""
	memory.endings[which] = true
	state.night = nights.size()
	_save()
	sound.song("home")
	var text: String = endings[which].text
	if which == "substituted":
		text = text % (_last_item.left(1).to_lower() + _last_item.substr(1))
	ui.card(endings[which].title, text, [["The last morning paper", _last_paper]])

func _last_paper() -> void:
	ui.card("THE MORNING MOAT", "%s\n\nTips in the tin: %d\nAnswers found: %d of %d     Endings: %d of 3" % ["\n\n".join(paper), state.coins, memory.found.size(), answer_count(), memory.endings.size()], [["Hang up the apron", title]], true)

func _pause() -> void:
	if phase != "night":
		return
	if get_tree().paused:
		_resume()
		return
	get_tree().paused = true
	ui.card("The desk is closed for a moment", "", [["Back to work", _resume], ["Settings", _settings.bind(_reopen_pause)], ["Give up this night", _give_up]])

func _reopen_pause() -> void:
	get_tree().paused = false
	_pause()

func _resume() -> void:
	get_tree().paused = false
	ui.close()

func _give_up() -> void:
	get_tree().paused = false
	_load()
	title()

func _settings(back: Callable) -> void:
	var extra := []
	for s in [["Mouse speed", "mouse"], ["Sounds", "sound"], ["Music", "music"]]:
		extra.append(ui.slider(s[0], settings[s[1]], func(v: float) -> void:
			settings[s[1]] = v
			_apply_settings()))
	ui.card("Settings", "", [["Done", func() -> void:
		_save()
		back.call()], ["Full screen on or off", _full_screen]], false, extra)

func _full_screen() -> void:
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)

func _apply_settings() -> void:
	player.mouse_factor = maxf(0.1, settings.mouse)
	sound.volume("Sound", settings.sound)
	sound.volume("Music", settings.music)

# --- saving ---

func _save() -> void:
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"state": state, "memory": memory, "settings": settings}))
	else:
		push_warning("could not save: %s" % error_string(FileAccess.get_open_error()))

func _load() -> void:
	state = new_state()
	if not FileAccess.file_exists(save_path):
		return
	var data: Variant = read_json(save_path)
	if data is Dictionary and data.has_all(["state", "memory", "settings"]) and data.state.has_all(state.keys()):
		state = data.state
		memory = data.memory
		settings.merge(data.settings, true)

# --- stock ---

func _clear() -> void:
	player.drop()
	player.lantern.visible = false
	world.set_dark(false)
	world.set_dim(false)
	world.close_box()
	_falling.clear()
	_queue.clear()
	line.clear()
	ui.tickets([])
	for c in get_children():
		if c is Customer:
			c.queue_free()
	for s in stock.get_children():
		stock.remove_child(s)
		s.queue_free()

func _restock() -> void:
	var tonight := int(state.night) + 1
	_falling.clear()
	for id in items:
		if items[id].night > tonight or stock.has_node(NodePath(id)):
			continue
		if state.gone.has(id):  # not returned: lost again
			if tonight - int(state.gone[id]) < int(tuning.lost_again_after_nights):
				continue
			state.gone.erase(id)
			_falling.append(id)
		elif items[id].has("at"):
			var at: Array = items[id].at
			add_item(id, Vector3(at[0], at[1], at[2]))
		else:
			_falling.append(id)
	_falling.shuffle()

func add_item(id: String, at: Vector3) -> Item:
	var item := Item.new()
	item.setup(id, items[id], tuning)
	item.position = at
	item.hop_scale = float(tuning.lullaby_factor) if "lullaby" in state.upgrades else 1.0
	item.noise.connect(sound.play)
	stock.add_child(item)
	return item

# --- customers ---

func _call_next() -> void:
	var id: String = _queue.pop_front()
	var d: Dictionary = customers[id]
	var taken := line.map(func(c: Customer) -> int: return c.slot)
	var who := Customer.new()
	who.slot = [0, 1, 2].filter(func(s: int) -> bool: return s not in taken)[0]
	who.setup(id, d, asks_for(d), tuning.customer_walk_speed, float(d.patience) * (float(tuning.tea_factor) if "tea" in state.upgrades else 1.0))
	who.position = DOOR
	line.append(who)
	add_child(who)
	who.arrived.connect(_on_arrived)
	who.given.connect(_on_given)
	who.walk_to(Vector3(SLOTS[who.slot], 0, DESK_Z))
	sound.play("bell")
	if id == "mam":
		sound.song("home")

## Earlier answers change what people say: asks_if has "customer:answer" keys.
func asks_for(d: Dictionary) -> String:
	for key: String in d.get("asks_if", {}):
		var parts := key.split(":")
		if state.flags.get(parts[0], "") == parts[1]:
			return d.asks_if[key]
	return d.asks

func _say(who: Customer, text: String, seconds: float) -> void:
	ui.speech.text = "%s:  %s" % [who.data.name, text if text.begins_with("(") else "“%s”" % text]
	_speech_left = seconds
	who.talk(text)
	if not text.begins_with("("):
		sound.speak(text, who.data.voice)

func _on_arrived(who: Customer) -> void:
	who.waiting = true
	_say(who, who.asks, 9.0)
	if who.id == "mam":
		world.open_box()
		add_item("tag", Vector3(0, 1.75, 4.55))

func _on_given(who: Customer, item: Item) -> void:
	if player.holding == item:
		player.drop()
	_last_item = item.title
	state.gone[item.id] = int(state.night) + 1
	who.carry(item.looks())
	stock.remove_child(item)
	item.queue_free()
	_served(who, judge(who.data, item.id, item.traits))

func _served(who: Customer, key: String) -> void:
	var fallback := [0, "I have waited long enough. I shall tell EVERYONE.", "%s LEAVES EMPTY-HANDED. Calls the service 'goblin'." % str(who.data.name).to_upper()]
	var answer: Array = who.data.answers.get(key, fallback)
	state.flags[who.id] = key
	if key != "!" or who.id == "mam":
		memory.found["%s:%s" % [who.id, key]] = true
	state.coins += int(answer[0])
	if answer[2] != "":
		paper.append(answer[2])
	line.erase(who)
	who.waiting = false
	who.react(int(answer[0]))
	_say(who, answer[1], tuning.result_seconds)
	sound.play("good" if answer[0] >= 4 else ("coin" if answer[0] > 0 else "bad"))
	_wait = float(tuning.seconds_between_customers)
	if _queue.is_empty() and line.is_empty():
		_wait = float(tuning.result_seconds)
	who.walk_to(EXIT, true)
	if who.id == "mam":
		ending = {"tag": "collected", "!": "stayed"}.get(key, "substituted")

func _physics_process(delta: float) -> void:
	if not _falling.is_empty() and phase in ["night", "note"]:
		_fall_wait -= delta
		if _fall_wait <= 0.0:
			_fall_wait = tuning.chute_seconds
			add_item(_falling.pop_back(), World.CHUTE).fall_again()
	if player.curse != _curse:
		_curse = player.curse
		world.set_dim(_curse == "dark")
		if _curse != "":
			sound.play("curse")
	if phase != "night":
		return
	for who in line.duplicate():
		if who.waiting and who.patience <= 0.0:
			_served(who, "!")
	_wait -= delta
	if _wait > 0.0:
		return
	if _queue.is_empty():
		if line.is_empty():
			if nights[state.night].rule == "box":
				_end(ending)
			else:
				_print_paper()
	elif line.size() < int(nights[state.night].at_once) and (_queue[0] != "mam" or line.is_empty()):
		_wait = float(tuning.seconds_between_customers) + 1.5
		_call_next()

func _process(delta: float) -> void:
	_speech_left -= delta
	var on := phase == "night"
	var see: Node = player.looking_at if is_instance_valid(player.looking_at) else null
	ui.dot.visible = on
	ui.till.visible = on
	ui.till.text = "Tips: %d" % state.coins
	ui.tickets(line.filter(func(c: Customer) -> bool: return c.waiting) if on else [])
	ui.prompt.text = ""
	if not on:
		return
	if _speech_left <= 0.0:
		ui.speech.text = "%s:  %s" % [see.data.name, see.asks] if see is Customer and see.waiting else ""
	if player.holding:
		var can_give: bool = see is Customer and see.waiting
		ui.prompt.text = "%s\n%s" % [player.holding.title, "E: hand it over (no returns)" if can_give else "E: put down     Click: throw"]
	elif see is Item:
		ui.prompt.text = "%s\nE: pick up" % see.title

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and phase == "night" and not ui.card_open() and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and phase == "night" and not get_tree().paused:
		_pause()

func _keys() -> void:
	var keys := {"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "jump": [KEY_SPACE], "use": [KEY_E], "pause": [KEY_ESCAPE]}
	var pads := {"jump": JOY_BUTTON_A, "use": JOY_BUTTON_X, "pause": JOY_BUTTON_START}
	var sticks := {"left": [JOY_AXIS_LEFT_X, -1], "right": [JOY_AXIS_LEFT_X, 1], "forward": [JOY_AXIS_LEFT_Y, -1], "back": [JOY_AXIS_LEFT_Y, 1],
		"look_left": [JOY_AXIS_RIGHT_X, -1], "look_right": [JOY_AXIS_RIGHT_X, 1], "look_up": [JOY_AXIS_RIGHT_Y, -1], "look_down": [JOY_AXIS_RIGHT_Y, 1],
		"throw": [JOY_AXIS_TRIGGER_RIGHT, 1]}
	for a in keys.keys() + sticks.keys():
		if not InputMap.has_action(a):
			InputMap.add_action(a, 0.25)
	for a in keys:
		for k in keys[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
	for a in pads:
		var e := InputEventJoypadButton.new()
		e.button_index = pads[a]
		InputMap.action_add_event(a, e)
	for a in sticks:
		var e := InputEventJoypadMotion.new()
		e.axis = sticks[a][0]
		e.axis_value = sticks[a][1]
		InputMap.action_add_event(a, e)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("throw", click)

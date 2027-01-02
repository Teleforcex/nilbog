class_name Tester
extends Control
## For play tests: any night, full pockets, and whoever one wants to meet. Keeps its own save, so the real game stays as it was.

const WORD := "heartbreakers"
const PURSE := 9999
const BIG := 6               # level of a room

static var known := false      # the word was said since the game was started
static var full := true        # pockets that never run empty
static var safe := false       # nothing hurts him
static var on := false         # this is a test game

var game: Node
var ui: Screen
var _was := false
var _box := VBoxContainer.new()
var _who := "fighter"
var _level := "adventurer"
var _said := ""

static func open(main: Node) -> void:
	if main.murphy or main.ui.get_children().any(func(c: Node) -> bool: return c is Tester and not c.is_queued_for_deletion()):
		return
	var t := Tester.new()
	t.game = main
	t.ui = main.ui
	t.process_mode = PROCESS_MODE_ALWAYS
	main.ui.add_child(t)

## Every tick of a test game.
static func tick(main: Node) -> void:
	if not on:
		return
	if full:
		for k in ["scrap", "bones", "mushrooms", "eggs"]:
			main.set(k, maxi(int(main.get(k)), PURSE))
	if safe:
		main.nilbog.health = main.nilbog.full
		main.nilbog._out = 0.0

func _ready() -> void:
	_was = get_tree().paused
	get_tree().paused = true
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.03, 0.03, 0.94)
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var middle := CenterContainer.new()
	add_child(middle)
	middle.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_box.add_theme_constant_override("separation", 10)
	middle.add_child(_box)
	refresh()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		leave()

func leave() -> void:
	get_tree().paused = _was
	queue_free()

func _line(to: Control, text: String, size_ := 19, color := "d8c8a8") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", Color(color))
	to.add_child(l)
	return l

func _row(head: String) -> HFlowContainer:
	_line(_box, head, 21, "e6b45c")
	var r := HFlowContainer.new()
	r.custom_minimum_size.x = 1100
	r.add_theme_constant_override("h_separation", 6)
	r.add_theme_constant_override("v_separation", 6)
	_box.add_child(r)
	return r

func _do(to: Control, text: String, go: Callable, off := false) -> void:
	var b: Button = ui.button([text, go, off])
	b.add_theme_font_size_override("font_size", 17)
	to.add_child(b)

func _pick(to: Control, list: Array, now: String, go: Callable) -> void:
	var o := OptionButton.new()
	o.add_theme_font_size_override("font_size", 18)
	for id: String in list:
		o.add_item(String(game.heroes_data[id].get("name", id)).capitalize() if game.heroes_data.has(id) else id.capitalize())
	o.select(list.find(now))
	o.item_selected.connect(func(i: int) -> void: go.call(list[i]))
	to.add_child(o)

func refresh() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_line(_box, "Play test", 34, "e6b45c")
	if not known:
		_line(_box, "Say the word:")
		var word := LineEdit.new()
		word.custom_minimum_size = Vector2(320, 44)
		word.add_theme_font_size_override("font_size", 22)
		word.text_submitted.connect(func(t: String) -> void: say_word(t))
		_box.add_child(word)
		word.grab_focus.call_deferred()
		_do(_box, "Back", leave)
		return
	_line(_box, "This is a test game with a save of its own. Your real game is safe; \"End the test\" brings it back." if on else "Pick a night to begin a test game. Your real game stays as it is.", 17)
	var nights := _row("Go to a night, fitted out for it")
	for n in game.nights.size():
		_do(nights, "%d  %s" % [n + 1, game.nights[n].title], jump.bind(n))
	var has := _row("Help")
	_do(has, "Full pockets: %s" % ("ON" if full else "off"), func() -> void:
		full = not full
		refresh())
	_do(has, "Nothing hurts him: %s" % ("ON" if safe else "off"), func() -> void:
		safe = not safe
		refresh())
	_do(has, "Five levels more", func() -> void:
		levels(5)
		_note("Level %d. Spend the points with C." % (game.powers.earned() + 1)), not on)
	_do(has, "All rooms, as big as they get", func() -> void:
		for id: String in game.rooms:
			game.run.rooms[id] = BIG
		game.house.show_rooms(game.run.rooms, game.rooms)
		game._dress()
		_note("Dug."), not on)
	_do(has, "Ten random things", func() -> void:
		for i in 10:
			game.own(game.forge._kinds().pick_random(), randi_range(1, Items.ranks.size() - 1))
		_note("They are in his bag."), not on)
	var fair := _row("Without help")
	_do(fair, "All help off", func() -> void:
		full = false
		safe = false
		_note("Help is off. What he has he keeps, and from now on it runs out."), not full and not safe)
	_do(fair, "This night again, as in the real game", func() -> void:
		full = false
		safe = false
		jump(int(game.run.night)), not on)
	_do(fair, "End the test, back to my real game", stop, not on)
	var raid: bool = on and game.phase in ["prep", "raid"]
	var who := _row("Meet somebody" + ("" if raid else " (once a night has begun)"))
	_pick(who, game.heroes_data.keys(), _who, func(id: String) -> void: _who = id)
	_pick(who, game.levels.keys(), _level, func(id: String) -> void: _level = id)
	_do(who, "Send one in", send.bind(1), not raid)
	_do(who, "Send four", send.bind(4), not raid)
	var end := _row("This night")
	_do(end, "Win it now", finish.bind(true), not raid)
	_do(end, "Lose it now", finish.bind(false), not raid)
	_line(_box, _said, 19, "90e070")
	_do(_box, "Back to the game (F10 opens this page again)", leave)

func _note(text: String) -> void:
	_said = text
	refresh()

func say_word(t: String) -> bool:
	known = t.strip_edges().to_lower() == WORD
	if known:
		refresh()
	else:
		game.sound.play("bad")
	return known

func levels(n: int) -> void:
	var to: int = game.powers.earned() + n
	while game.powers.earned() < to:
		game.run.xp = float(game.run.xp) + 50.0

## The test is over: the real game is back, just as it was left.
func stop() -> void:
	on = false
	full = true
	safe = false
	_sweep()
	game.save_path = _real
	game.run = game.new_run()
	game._load()
	game.title()

static var _real := ""        # where the real game is kept

func _sweep() -> void:
	for c in ui.get_children():
		if c is Sheet or c is Bag or c is Anvil or c is Mapper or c is Puddle:
			c.queue_free()
	game.mapper = null
	ui.close()
	get_tree().paused = false
	queue_free()

## Everything that lies over the game goes away, and that night begins, with about what he would have by then.
func jump(n: int) -> void:
	if not on:
		on = true
		game._save()
		_real = game.save_path
		game.save_path = "user://test.json"
	var run: Dictionary = game.new_run()
	run.face = game.run.face
	run.map = game.run.map if not game.run.map.is_empty() else game.ready_made()[1]
	run.taught = true
	game.run = run
	run.night = n
	levels(mini(n * 2, 14))
	var ids: Array = game.rooms.keys()
	for i in n:
		var id: String = ids[i % ids.size()]
		run.rooms[id] = mini(int(run.rooms.get(id, 0)) + 1, BIG)
	run.scrap = PURSE if full else int(game.tuning.start_scrap) + 60 * n
	for k: String in ["eggs", "bones", "mushrooms", "metal"]:
		run[k] = PURSE if full else 3 * n
	for i in n:
		game.own(game.forge._kinds().pick_random(), clampi(1 + n / 3, 1, Items.ranks.size() - 1))
	game.wear_best()
	_sweep()
	game.start_night()

func send(n: int) -> void:
	if game.phase == "prep":
		game.start_raid()
	for i in n:
		game.enter(_who, _level)
	leave()
	get_tree().paused = false
	ui.close()

func finish(won: bool) -> void:
	if game.phase == "prep":
		game.start_raid()
	ui.close()
	get_tree().paused = false
	queue_free()
	for h: Hero in game.heroes.duplicate():
		game.heroes.erase(h)
		h.queue_free()
	game._finish(won)

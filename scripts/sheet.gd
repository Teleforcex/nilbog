class_name Sheet
extends Control
## C: who he is. His level and stats, on a second page the three paths with their powers, and the way to his things.

signal left
signal other   # to the page with his things

const TONE := {"pan": "ff8a5c", "rock": "d8c49a", "hex": "b98cff"}

var game: Node
var page := "stats"      # or skills, or helpers
var ui: Screen
var _him := Him.new()
var _tiles := Bag.new()
var _row := HBoxContainer.new()

func open(main: Node) -> void:
	game = main
	ui = main.ui
	ui.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color("140d0a")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var middle := CenterContainer.new()
	add_child(middle)
	middle.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_row.add_theme_constant_override("separation", 20)
	middle.add_child(_row)
	refresh()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("sheet") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		left.emit()

func _label(text: String, size_: int, color: String, wide := 0.0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", Color(color))
	if wide > 0.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = wide
	return l

func _bar(part: float, color: String, wide: float) -> Control:
	var b := ProgressBar.new()
	b.max_value = 1.0
	b.step = 0.0
	b.value = part
	b.show_percentage = false
	b.custom_minimum_size = Vector2(wide, 10)
	b.add_theme_stylebox_override("background", ui._style("2a1c14", "6a4c2c", 0, 1))
	b.add_theme_stylebox_override("fill", ui._style(color, color, 0, 0))
	return b

func _box(edge: String) -> Array:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", ui._style("1e1510", edge, 8, 2))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	frame.add_child(v)
	return [frame, v]

func refresh(hold := "") -> void:
	for c in _row.get_children():
		_row.remove_child(c)
		c.queue_free()
	_him = Him.new()
	_row.add_child(_him)
	_tiles.game = game
	_tiles.ui = ui
	_him.fill(game, func(it: Dictionary, wide: int, _on: bool) -> Button:
		var b: Button = _tiles._tile({}, wide, false) if it.is_empty() else _tiles._picture(it, wide)
		b.pressed.connect(func() -> void: other.emit())
		return b)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 6)
	_row.add_child(side)
	side.add_theme_constant_override("separation", 10)
	side.add_child(ui.tabs(game.pages(page, func(to: String) -> void:
		if to == "things":
			other.emit()
			return
		page = to
		game.sound.play("paper")
		refresh())))
	var n: int = game.powers.open()
	var s: int = game.stat_left()
	var first: Button = _skills(side, n, hold) if page == "skills" else _helpers(side, hold) if page == "helpers" else _stats(side, n, s, hold)
	var last := HBoxContainer.new()
	last.add_theme_constant_override("separation", 8)
	side.add_child(last)
	var done: Button = ui.button(["Done (C)", func() -> void: left.emit()])
	last.add_child(done)
	if s > 0 and page == "stats":
		last.add_child(ui.button(["Share the stats out for me", func() -> void:
			game.share_stats()
			game.sound.play("good")
			refresh()]))
	if page != "helpers":
		var what := "paths" if page == "skills" else "stats"
		var anew: Button = ui.button(["Reset skills" if page == "skills" else "Reset stats", func() -> void:
			if game.reset(what):
				game.sound.play("splosh")
			refresh(), not game.can_reset(what)])
		anew.tooltip_text = "All points back in hand, to spend again. Free, but not while heroes are in the house."
		last.add_child(anew)
	if game.can_melt():
		last.add_child(ui.button(["Look in the puddle", func() -> void: _away(game.open_mirror)]))
	if page != "helpers" and not game.run.get("taught", false) and (n > 0 or s > 0):
		add_child(_lesson())
	else:
		(first if first else done).grab_focus.call_deferred()

func _stats(side: Control, n: int, s: int, hold: String) -> Button:
	var first: Button = null
	side.add_child(_label("Level %d" % (game.powers.earned() + 1), 28, "e6b45c"))
	side.add_child(_bar(game.powers.part_way(), "ffc040", 700))
	side.add_child(_label("%d%% of the way to level %d. Trap chains teach him the most." % [roundi(game.powers.part_way() * 100), game.powers.earned() + 2], 17, "b8a684"))
	if n > 0:
		side.add_child(_label("%d skill point%s to spend: see Skills" % [n, "" if n == 1 else "s"], 20, "90e070"))
	side.add_child(_label("Stat points to spend: %d" % s if s > 0 else "Two stat points with every level", 20, "90e070" if s > 0 else "b8a684"))
	for id: String in game.stats:
		var made := _box("6a4c2c")
		side.add_child(made[0])
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 12)
		made[1].add_child(line)
		var count := _label(str(int(game.run.stats.get(id, 0))), 30, "ffd060")
		count.custom_minimum_size.x = 44
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_child(count)
		var words := VBoxContainer.new()
		words.add_theme_constant_override("separation", 0)
		line.add_child(words)
		words.add_child(_label(game.stats[id].name, 20, "f2e6cc"))
		words.add_child(_label(game.stats[id].text, 16, "b8a684", 520))
		var b: Button = ui.button(["+", func() -> void:
			if game.raise_stat(id):
				game.sound.play("pick")
			refresh("stat " + id), s < 1])
		b.custom_minimum_size.x = 46
		line.add_child(_with_minus(b, "stats", id))
		if not b.disabled and (first == null or hold == "stat " + id):
			first = b
	return first

const STEPS := [1, 3, 5, 8, 11]

## Three trees that grow downwards: a knot for every step, lit up to where he is.
func _skills(side: Control, n: int, hold: String) -> Button:
	var first: Button = null
	side.add_child(_label("Skill points to spend: %d" % n if n > 0 else "No skill points. One comes with every level.", 20, "90e070" if n > 0 else "b8a684"))
	var paths := HBoxContainer.new()
	paths.add_theme_constant_override("separation", 10)
	side.add_child(paths)
	for id: String in game.paths:
		var d: Dictionary = game.paths[id]
		var has: int = game.powers.points(id)
		var made := _box(TONE[id])
		paths.add_child(made[0])
		var box: VBoxContainer = made[1]
		box.add_child(_label("%s  %d" % [d.name, has], 26, TONE[id]))
		box.add_child(_label("Each point: " + String(d.text).to_lower(), 15, "d8c8a8", 236))
		var b: Button = ui.button(["+ %s" % d.name, func() -> void:
			game.learn(id)
			refresh("+ %s" % d.name), n <= 0])
		box.add_child(_with_minus(b, "paths", id))
		if not b.disabled and (first == null or b.text == hold):
			first = b
		for i in STEPS.size():
			var gives := []
			if id == "pan":
				gives.append(["Pan: " + game.pans[i + 1].name, game.pans[i + 1].does])
			elif id == "rock":
				gives.append(["Rocks: " + game.rocks[i + 1].name, game.rocks[i + 1].does])
			if d.powers.has(str(STEPS[i])):
				gives.append(d.powers[str(STEPS[i])])
			if not gives.is_empty():
				box.add_child(_knot(STEPS[i], has, gives, TONE[id], i == 0))
	return first

func _knot(at: int, has: int, gives: Array, tone: String, top: bool) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var got := has >= at
	var stem := Control.new()
	stem.custom_minimum_size = Vector2(28, 30)
	stem.draw.connect(func() -> void:
		var on := Color(tone)
		var off := Color("4a3a2c")
		if not top:
			stem.draw_line(Vector2(14, -3), Vector2(14, 4), on if got else off, 3.0)
		stem.draw_line(Vector2(14, 28), Vector2(14, stem.size.y + 1), on if has > at else off, 3.0)
		stem.draw_circle(Vector2(14, 16), 13.0, on.darkened(0.45) if got else Color("1e1510"))
		stem.draw_arc(Vector2(14, 16), 13.0, 0, TAU, 32, on if got else off, 2.0, true)
		stem.draw_string(get_theme_default_font(), Vector2(0, 22), str(at), HORIZONTAL_ALIGNMENT_CENTER, 28, 16, Color.WHITE if got else Color("8c7c66")))
	row.add_child(stem)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	for g: Array in gives:
		words.add_child(_label(g[0], 16, tone if got else "9c8c76", 200))
		words.add_child(_label(g[1], 13, "c8b898" if got else "75685a", 200))
	return row

## Who works for him, and what her golden eggs buy. Hired by day: at night everybody is busy.
func _helpers(side: Control, hold: String) -> Button:
	var first: Button = null
	side.add_child(ui.wealth([["eggs", int(game.run.eggs)], ["scrap", game._purse()]]))
	var day: bool = game.phase not in ["prep", "raid"]
	side.add_child(_label("Golden eggs hire helpers, and buy a boost for one night." if day else "Hire by day, between two nights. Now everybody is at his post.", 19, "b8a684" if day else "ffb060"))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	side.add_child(grid)
	for id: String in game.market:
		var m: Dictionary = game.market[id]
		var has: int = int((game.run.hired if m.has("stays") else game.run.tonight).get(id, 0))
		var full: bool = has >= int(m.most)
		var made := _box("6a4c2c" if has == 0 else "8a9a4c")
		grid.add_child(made[0])
		var box: VBoxContainer = made[1]
		box.add_child(_label(m.name, 18, "f2e6cc"))
		var text := _label(m.text, 13, "b8a684", 176)
		text.custom_minimum_size.y = 62
		text.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(text)
		var line := HBoxContainer.new()
		box.add_child(line)
		var count := _label("%d of %d" % [has, int(m.most)] if m.has("stays") else "tonight" if has else "one night", 16, "a8d878" if has else "8c7c66")
		count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(count)
		var b: Button = ui.button(["all" if full else str(game.price_of(id)), func() -> void:
			game.hire(id)
			refresh("hire " + id), not day or not game.can_hire(id)])
		b.add_theme_font_size_override("font_size", 17)
		b.icon = load("res://textures/things/eggs.png")
		b.add_theme_constant_override("icon_max_width", 22)
		line.add_child(b)
		if not b.disabled and (first == null or hold == "hire " + id):
			first = b
	var swap: Button = ui.button(["Swap %d scrap for one egg" % int(game.tuning.egg_scrap), func() -> void:
		game.swap_scrap()
		refresh(), not day or game._purse() < int(game.tuning.egg_scrap)])
	swap.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	side.add_child(swap)
	return first

## A plus, and a minus beside it while there is something to take back.
func _with_minus(plus: Button, what: String, id: String) -> Control:
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 4)
	var minus: Button = ui.button(["-", func() -> void:
		if game.take_back(what, id):
			game.sound.play("drop")
		refresh(), not game.can_take_back(what, id)])
	minus.custom_minimum_size.x = 40
	minus.tooltip_text = "Take one back. Until the next night starts."
	both.add_child(minus)
	plus.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	both.add_child(plus)
	return both

## The first time he has something to spend: what all this is.
func _lesson() -> Control:
	var all := ColorRect.new()
	all.color = Color(0.05, 0.03, 0.02, 0.8)
	all.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var middle := CenterContainer.new()
	all.add_child(middle)
	middle.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var made := _box("e6b45c")
	middle.add_child(made[0])
	made[1].add_theme_constant_override("separation", 12)
	made[1].add_child(_label("Henrietta explains", 28, "e6b45c"))
	for t: Array in [["Every level gives ONE skill point.", "Pan, rocks or magic, on the page called Skills. The tree shows what comes next."],
			["And TWO points for your stats.", "They make stronger what you have already."],
			["Press + to spend a point, and - to take it back.", "Changed your mind later? Reset gives them all back, as long as nobody is in the house."]]:
		made[1].add_child(_label(t[0], 20, "f2e6cc", 620))
		made[1].add_child(_label(t[1], 16, "b8a684", 620))
	var ok: Button = ui.button(["I see", func() -> void:
		game.run.taught = true
		game._save_bag()
		all.queue_free()
		refresh()])
	made[1].add_child(ok)
	ok.grab_focus.call_deferred()
	return all

## To another screen, and from there back here.
func _away(to: Callable) -> void:
	var back := func() -> void:
		game.ui.close()
		show()
		refresh()
	hide()
	to.call(back)

func _exit_tree() -> void:
	if is_instance_valid(_tiles) and is_queued_for_deletion():
		_tiles.free()

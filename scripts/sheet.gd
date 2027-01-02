class_name Sheet
extends Control
## C: who he is. Level, the three paths with their powers, his stats, and the way to his things.

signal left
signal other   # to the page with his things

const TONE := {"pan": "ff8a5c", "rock": "d8c49a", "hex": "b98cff"}

var game: Node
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
	if event.is_action_pressed("things"):
		get_viewport().set_input_as_handled()
		other.emit()
	elif event.is_action_pressed("sheet") or event.is_action_pressed("pause"):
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
	var top := _label("Levels and Stats", 32, "e6b45c")
	ui.old_letters(top)
	side.add_child(ui.tabs(top, "Levels and stats", "His things", func() -> void: other.emit()))
	var n: int = game.powers.open()
	side.add_child(_label("Level points to spend: %d" % n if n > 0 else "No level points. Trap chains teach him the most.", 20, "90e070" if n > 0 else "b8a684"))
	var paths := HBoxContainer.new()
	paths.add_theme_constant_override("separation", 12)
	side.add_child(paths)
	var first: Button = null
	for id: String in game.paths:
		var d: Dictionary = game.paths[id]
		var has: int = game.powers.points(id)
		var made := _box(TONE[id])
		paths.add_child(made[0])
		var box: VBoxContainer = made[1]
		box.add_child(_label("%s  %d" % [d.name, has], 26, TONE[id]))
		box.add_child(_bar(minf(1.0, has / 8.0), TONE[id], 240))
		box.add_child(_label(d.text, 16, "d8c8a8", 240))
		for at: String in d.powers:
			var got := has >= int(at)
			box.add_child(_label("%s %s" % ["Has:" if got else "At %s:" % at, d.powers[at][0]], 17, TONE[id] if got else "8c7c66"))
			box.add_child(_label(d.powers[at][1], 14, "c8b898" if got else "75685a", 240))
		var room_ := Control.new()
		room_.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(room_)
		var b: Button = ui.button(["+ %s" % d.name, func() -> void:
			game.learn(id)
			refresh("+ %s" % d.name), n <= 0])
		box.add_child(_with_minus(b, "paths", id))
		if b.text == hold and not b.disabled or first == null and not b.disabled:
			first = b
	var s: int = game.stat_left()
	side.add_child(_label("Stat points to spend: %d" % s if s > 0 else "Two stat points with every level", 20, "90e070" if s > 0 else "b8a684"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	side.add_child(grid)
	for id: String in game.stats:
		var made := _box("6a4c2c")
		grid.add_child(made[0])
		var line := HBoxContainer.new()
		made[1].add_child(line)
		var words := VBoxContainer.new()
		line.add_child(words)
		words.add_child(_label("%s  %d" % [game.stats[id].name, int(game.run.stats.get(id, 0))], 20, "f2e6cc"))
		words.add_child(_label(game.stats[id].text, 14, "b8a684", 268))
		var b: Button = ui.button(["+", func() -> void:
			if game.raise_stat(id):
				game.sound.play("pick")
			refresh("stat " + id), s < 1])
		b.custom_minimum_size.x = 46
		line.add_child(_with_minus(b, "stats", id))
		if hold == "stat " + id and not b.disabled:
			first = b
	var last := HBoxContainer.new()
	last.add_theme_constant_override("separation", 8)
	side.add_child(last)
	var done: Button = ui.button(["Done (C)", func() -> void: left.emit()])
	last.add_child(done)
	if s > 0:
		last.add_child(ui.button(["Share the stats out for me", func() -> void:
			game.share_stats()
			game.sound.play("good")
			refresh()]))
	if game.can_melt():
		last.add_child(ui.button(["Look in the puddle", func() -> void: _away(game.open_mirror)]))
	if not game.run.get("taught", false) and (n > 0 or s > 0):
		add_child(_lesson())
	else:
		(first if first else done).grab_focus.call_deferred()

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
	for t: Array in [["Every level gives ONE point for a path.", "Pan, rocks or magic. Now and then a path has a new power for you."],
			["And TWO points for your stats.", "They make stronger what you have already."],
			["Press + to spend a point, and - to take it back.", "That works until the next night starts. Then it is done, dear."]]:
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

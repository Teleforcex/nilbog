class_name Sheet
extends Control
## C: who he is. His level and stats, on a second page the three paths with their powers, and the way to his things.

signal left
signal other   # to the page with his things

const TONE := {"pan": "ff8a5c", "rock": "d8c49a", "hex": "b98cff"}

var game: Node
var page := "stats"      # or skills, or helpers
var shout := ""          # what Henrietta screamed to bring him here
var ui: Screen
var _him := Him.new()
var _tiles := Bag.new()
var _row := HBoxContainer.new()

func open(main: Node) -> void:
	game = main
	ui = main.ui
	ui.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := Backdrop.new()
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var middle := CenterContainer.new()
	add_child(middle)
	middle.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_row.add_theme_constant_override("separation", 20)
	middle.add_child(_row)
	refresh()

var must := false          # the first level: nobody leaves before every point is spent

var _before: Array = []   # how he stood before every click on this page

## Do it, and remember how it was.
func _try(what: Callable) -> void:
	var was: Dictionary = game.built()
	what.call()
	if game.built() != was:
		_before.append(was)

func undo() -> void:
	if _before.is_empty():
		return
	game.build_back(_before.pop_back())
	game.sound.play("drop")
	refresh()

## The right mouse button, anywhere on the page.
func _input(event: InputEvent) -> void:
	if visible and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and not _before.is_empty():
		get_viewport().set_input_as_handled()
		undo()

func _owes() -> bool:
	return must and (game.powers.open() > 0 or game.stat_left() > 0)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("sheet") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if not _owes():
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
		b.pressed.connect(func() -> void:
			if not _owes():
				other.emit())
		return b)
	var side := VBoxContainer.new()
	side.add_theme_constant_override("separation", 6)
	_row.add_child(side)
	side.add_theme_constant_override("separation", 10)
	side.add_child(ui.tabs(game.pages(page, func(to: String) -> void:
		if _owes() and to not in ["stats", "skills"]:
			return
		if to == "things":
			other.emit()
			return
		page = to
		game.sound.play("paper")
		refresh())))
	if shout != "":
		side.add_child(_label("Henrietta:  “%s”" % shout, 21, "ffd060", 780))
	var n: int = game.powers.open()
	var s: int = game.stat_left()
	if _owes() and hold != "" and (page == "stats" and s == 0 or page == "skills" and n == 0):   # these are spent: on to the others
		page = "skills" if page == "stats" else "stats"
		refresh()
		return
	var first: Button = _skills(side, n, hold) if page == "skills" else _helpers(side, hold) if page == "helpers" else _stats(side, n, s, hold)
	var last := HBoxContainer.new()
	last.add_theme_constant_override("separation", 8)
	side.add_child(last)
	var owes: Array = []
	for o: Array in [[s, "stat point"], [n, "skill point"]]:
		if o[0] > 0:
			owes.append("%d %s%s" % [o[0], o[1], "" if o[0] == 1 else "s"])
	var done: Button = ui.button(["Spend %s first" % " and ".join(owes) if _owes() else "Done (C)", func() -> void: left.emit(), _owes()])
	last.add_child(done)
	if page != "helpers":
		var back: Button = ui.button(["Undo", undo, _before.is_empty()])
		back.tooltip_text = "Take the last click back. The right mouse button does the same."
		last.add_child(back)
	if s > 0 and page == "stats":
		last.add_child(ui.button(["Share the stats out for me", func() -> void:
			_try(game.share_stats)
			game.sound.play("good")
			refresh()]))
	if page != "helpers":
		var what := "paths" if page == "skills" else "stats"
		var anew: Button = ui.button(["Reset skills" if page == "skills" else "Reset stats", func() -> void:
			_try(func() -> void:
				if game.reset(what):
					game.sound.play("splosh"))
			refresh(), not game.can_reset(what)])
		anew.tooltip_text = "All points back in hand, to spend again. Free, but not while heroes are in the house."
		last.add_child(anew)
	if game.can_melt() and not _owes():
		last.add_child(ui.button(["Look in the puddle", func() -> void: _away(game.open_mirror)]))
	if not must and page != "helpers" and not game.run.get("taught", false) and (n > 0 or s > 0):
		add_child(_lesson())
	else:
		(first if first else done).grab_focus.call_deferred()

func _stats(side: Control, n: int, s: int, hold: String) -> Button:
	var first: Button = null
	side.add_child(_label("Level %d" % (game.powers.earned() + 1), 28, "e6b45c"))
	side.add_child(_bar(game.powers.part_way(), "ffc040", 700))
	side.add_child(_label("%d%% of the way to level %d. Trap chains teach him the most." % [roundi(game.powers.part_way() * 100), game.powers.earned() + 2], 17, "b8a684"))
	side.add_child(_label(("Stat points to spend: %d" % s if s > 0 else "Two stat points with every level") + ("      Skill points: %d, see Skills" % n if n > 0 else ""), 20, "90e070" if s > 0 or n > 0 else "b8a684"))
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
		for at: String in game.stats[id].powers:      # what it opens, and whether it is open
			var p: Array = game.stats[id].powers[at]
			var open_: bool = int(game.run.stats.get(id, 0)) >= int(at)
			words.add_child(_label("%s %s: %s" % ["HAS" if open_ else "At %s:" % at, p[0], p[1]], 14, "a8d878" if open_ else "8c7c66", 540))
		var b: Button = ui.button(["+", func() -> void:
			_try(func() -> void:
				if game.raise_stat(id):
					game.sound.play("pick"))
			refresh("stat " + id), s < 1])
		b.custom_minimum_size.x = 46
		line.add_child(_with_minus(b, "stats", id))
		if not b.disabled and (first == null or hold == "stat " + id):
			first = b
	return first

const RANKS := {"pan": "pan", "rock": "rocks", "hex": "spells"}

## Three trees that grow downwards: every point a knot, and at some of them he chooses a way. They scroll to where he is.
func _skills(side: Control, n: int, hold: String) -> Button:
	var first: Button = null
	side.add_child(_label("Skill points to spend: %d" % n if n > 0 else "No skill points. One comes with every level.", 20, "90e070" if n > 0 else "b8a684"))
	side.add_child(_label("Nothing gets lost: a new pan, rock or spell can do all the earlier ones could.", 16, "b8a684"))
	var heads := HBoxContainer.new()
	heads.add_theme_constant_override("separation", 10)
	side.add_child(heads)
	var scroll := ScrollContainer.new()
	scroll.name = "trees"
	scroll.custom_minimum_size = Vector2(800, 348)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(scroll)
	var paths := HBoxContainer.new()
	paths.add_theme_constant_override("separation", 10)
	scroll.add_child(paths)
	var furthest := 0
	for id: String in game.paths:
		var d: Dictionary = game.paths[id]
		var has: int = game.powers.points(id)
		furthest = maxi(furthest, has)
		var top := _box(TONE[id])
		top[0].custom_minimum_size.x = 256
		heads.add_child(top[0])
		top[1].add_child(_label("%s  %d" % [d.name, has], 24, TONE[id]))
		top[1].add_child(_label("Each point: " + String(d.text).to_lower(), 13, "d8c8a8", 236))
		var now := "+%d%% harm" % roundi(float(game.ranks_of(RANKS[id])[game.rank_of(RANKS[id])].get("damage", 0.0)) * 100)
		if id == "hex":   # every kind stacks: one look says what a hit brings
			var sum: float = game.elements().reduce(func(a: float, k: String) -> float: return a + game.touch(k), 0.0)
			now = "%s harm with every hit" % ("+" + String.num(sum, 1)) if sum > 0.0 else "no magic in his hands yet"
		top[1].add_child(_label("Now: " + now, 14, "f2e6cc", 236))
		var b: Button = ui.button(["+ %s" % d.name, func() -> void:
			_try(game.learn.bind(id))
			refresh("+ %s" % d.name), n <= 0])
		top[1].add_child(_with_minus(b, "paths", id))
		if not b.disabled and (first == null or b.text == hold):
			first = b
		var made := _box(Color(TONE[id]).darkened(0.5).to_html(false))
		made[0].custom_minimum_size.x = 256
		paths.add_child(made[0])
		var ranks: Array = game.ranks_of(RANKS[id])
		for at in range(1, ranks.size()):
			made[1].add_child(_knot(id, at, has, ranks[at], d.powers.get(str(at), [])))
	var down := maxi(0, furthest - 2)
	(func() -> void:
		if is_instance_valid(scroll):
			scroll.scroll_vertical = int(paths.size.y * down / 9.0)).call_deferred()
	return first

func _knot(id: String, at: int, has: int, rank: Dictionary, power: Array) -> Control:
	var tone: String = TONE[id]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var got := has >= at
	var stem := Control.new()
	stem.custom_minimum_size = Vector2(28, 30)
	stem.draw.connect(func() -> void:
		var on := Color(tone)
		var off := Color("4a3a2c")
		if at > 1:
			stem.draw_line(Vector2(14, -3), Vector2(14, 4), on if got else off, 3.0)
		stem.draw_line(Vector2(14, 28), Vector2(14, stem.size.y + 1), on if has > at else off, 3.0)
		stem.draw_circle(Vector2(14, 16), 13.0, on.darkened(0.45) if got else Color("1e1510"))
		stem.draw_arc(Vector2(14, 16), 13.0, 0, TAU, 32, on if got else off, 2.0, true)
		stem.draw_string(get_theme_default_font(), Vector2(0, 22), str(at), HORIZONTAL_ALIGNMENT_CENTER, 28, 16, Color.WHITE if got else Color("8c7c66")))
	row.add_child(stem)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 1)
	row.add_child(words)
	var head := HBoxContainer.new()
	words.add_child(head)
	head.add_child(_label(rank.name, 16, Color(rank.color).lightened(0.25).to_html(false) if got else "9c8c76", 168 if rank.has("kind") else 204))
	if rank.has("kind"):   # magic for his hands: one of them at a time
		var mine: bool = game.element() == rank.kind
		var use := _small("res://textures/damage/%s.png" % rank.kind, "The strongest in pan and rocks now" if mine else "Make this the strongest. All the others go on working, at a quarter", mine, got, func() -> void:
			_try(game.pick_element.bind(rank.kind))
			refresh())
		head.add_child(use)
	if rank.has("damage"):
		words.add_child(_label("Harm +%d%% in all" % roundi(float(rank.damage) * 100), 13, "e6b45c" if got else "75685a", 204))
	words.add_child(_label(String(rank.does[0]).to_upper() + String(rank.does).substr(1) + ".", 13, "c8b898" if got else "75685a", 204))
	if not power.is_empty():
		words.add_child(_label(power[0], 15, tone if got else "8c7c66", 204))
		words.add_child(_label(String(power[1][0]).to_upper() + String(power[1]).substr(1) + ".", 13, "c8b898" if got else "75685a", 204))
		if at > 1:      # and the stat it needs
			var short: bool = game.powers.lacks(id, at) > 0
			words.add_child(_label("%s %s %d" % ["Needs" if short else "Has", game.stats[game.powers.STAT[id]].name, game.powers.needs(at)], 13, "ff8a60" if short and got else "75685a" if short else "a8d878", 204))
	if at in game.STEPS:
		var chosen: String = game.way_at(id, at)
		words.add_child(_label("And choose one of two:" if chosen == "" else "He chose:", 13, "90e070" if got and chosen == "" else "8c7c66", 204))
		for way: String in game.ways[id]:
			var w: Array = game.ways[id][way]
			var pick := HBoxContainer.new()
			pick.add_theme_constant_override("separation", 5)
			pick.add_child(_small("res://textures/%s/%s.png" % ["things" if w[2] == "roll" else "damage", w[2]], "%s: %s" % [w[0], w[1]], chosen == way, got and (chosen == "" or game.phase != "raid"), func() -> void:
				_try(game.choose_way.bind(id, at, way))
				refresh()))
			pick.add_child(_label("%s: %s" % [w[0], w[1]], 13, "a8d878" if chosen == way else "d8c8a8" if got and chosen == "" else "75685a", 165))
			words.add_child(pick)
	return row

func _small(picture: String, tip: String, on: bool, can: bool, go: Callable) -> Button:
	var b: Button = ui.button(["", go, not can])
	b.icon = load(picture)
	b.tooltip_text = tip
	b.add_theme_constant_override("icon_max_width", 20)
	b.custom_minimum_size = Vector2(34, 28)
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	for state: String in ["normal", "disabled"]:
		b.add_theme_stylebox_override(state, ui._style("4a5a24" if on else "2a1c14", "b8e070" if on else "8a6a3c" if can else "3a2c20", 4, 2))
	if not can and not on:
		b.modulate = Color(1, 1, 1, 0.45)
	return b

## Who works for him, and what her golden eggs buy. At any time: whoever is hired at night starts at once.
func _helpers(side: Control, hold: String) -> Button:
	var first: Button = null
	side.add_child(ui.wealth([["eggs", game.egg_purse()], ["scrap", game.scrap if game.at_work() else game._purse()]]))
	side.add_child(_label("Golden eggs hire helpers, and buy a boost for one night. Hired at night, they start at once.", 19, "b8a684"))
	side.add_child(_jobs())
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var roll := ScrollContainer.new()   # there are more of them every time
	roll.custom_minimum_size = Vector2(800, 400)
	roll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	roll.follow_focus = true
	roll.add_child(grid)
	side.add_child(roll)
	for id: String in game.market:
		var m: Dictionary = game.market[id]
		var has: int = int((game.run.hired if m.has("stays") else game.run.tonight).get(id, 0))
		var full: bool = has >= int(m.most)
		var made := _box("6a4c2c" if has == 0 else "8a9a4c")
		grid.add_child(made[0])
		var box: VBoxContainer = made[1]
		box.add_child(_label(m.name, 18, "f2e6cc"))
		var lacks: String = game.lacks(id)
		var text := _label(m.text + (". " + lacks if lacks else ""), 13, "b8a684", 176)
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
			refresh("hire " + id), not game.can_hire(id)])
		b.add_theme_font_size_override("font_size", 17)
		b.icon = load("res://textures/things/eggs.png")
		b.add_theme_constant_override("icon_max_width", 22)
		line.add_child(b)
		if not b.disabled and (first == null or hold == "hire " + id):
			first = b
	var swap: Button = ui.button(["Swap %d scrap for one egg" % int(game.tuning.egg_scrap), func() -> void:
		game.swap_scrap()
		refresh(), (game.scrap if game.at_work() else game._purse()) < int(game.tuning.egg_scrap)])
	swap.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	side.add_child(swap)
	return first

## What the cousins do: all fight, until somebody has had lessons.
func _jobs() -> Control:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	line.add_child(_label("Cousins: %d" % int(game.more("cousins")), 18, "e6b45c"))
	for job: String in game.JOBS:
		var n: int = game.cousins_at(job)
		if job == "fighter":
			line.add_child(_label("Fighters %d%s" % [n, " (%d hobgoblin%s)" % [n / 2, "" if n < 4 else "s"] if n > 1 else ""], 18, "f2e6cc" if n else "8c7c66"))
			continue
		var taught: bool = int(game.run.hired.get(game.JOBS[job], 0)) > 0
		line.add_child(_label("%ss %d" % [job.capitalize(), n] if taught else "%ss: buy %s" % [job.capitalize(), String(game.market[game.JOBS[job]].name).to_lower()], 18, "f2e6cc" if n else "8c7c66"))
		if not taught:
			continue
		for by: int in [-1, 1]:
			var b: Button = ui.button(["-" if by < 0 else "+", func() -> void:
				game.give_job(job, by)
				refresh("job %s %d" % [job, by]), not game.can_job(job, by)])
			b.custom_minimum_size.x = 38
			line.add_child(b)
	return line

## A plus, and a minus beside it while there is something to take back.
func _with_minus(plus: Button, what: String, id: String) -> Control:
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 4)
	var minus: Button = ui.button(["-", func() -> void:
		_try(func() -> void:
			if game.take_back(what, id):
				game.sound.play("drop"))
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

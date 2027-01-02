class_name Anvil
extends Control
## The forge on one page: what goes in, an arrow, and what comes out of it. The work itself is done by Forge.

signal left

const WIDE := 392.0
const GOOD := "a8d878"
const SOFT := "c8b898"

var game: Node
var ui: Screen
var forge: Forge
var news := ""
var hot: Dictionary = {}      # the last thing made: it glows
var _tiles := Bag.new()
var _all := VBoxContainer.new()
var _slot := "head"

func open(main: Node) -> void:
	game = main
	forge = main.forge
	ui = main.ui
	_tiles.game = main
	_tiles.ui = ui
	news = game.words.forge.pick_random()
	ui.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color("140d0a")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var middle := CenterContainer.new()
	add_child(middle)
	middle.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_all.add_theme_constant_override("separation", 10)
	middle.add_child(_all)
	refresh()

func _exit_tree() -> void:
	_tiles.free()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		left.emit()

func _line(text: String, size_: int, color: String, wide := 0.0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", Color(color))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if wide > 0.0:
		l.custom_minimum_size.x = wide
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

func _part(side: Control, head: String, tip: String) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", ui._style("1e1510", "6a4a26", 8, 2))
	side.add_child(frame)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = WIDE - 20
	v.add_theme_constant_override("separation", 6)
	frame.add_child(v)
	v.add_child(_line(head, 21, "e6b45c"))
	if tip != "":
		v.add_child(_line(tip, 15, SOFT, WIDE - 20))
	return v

func _row(to: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 7)
	to.add_child(h)
	return h

func _thing(what: String, size_ := 26) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(what if what.begins_with("res:") else "res://textures/things/%s.png" % what)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(size_, size_)
	return t

func _show(to: Control, it: Dictionary, size_: int) -> void:
	var b := _tiles._picture(it, size_)
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	to.add_child(b)

func _gap(to: Control) -> void:
	var g := Control.new()
	g.size_flags_horizontal = SIZE_EXPAND_FILL
	to.add_child(g)

## Small button; with a price it shows the metal and turns dark when there is not enough.
func _do(to: Control, text: String, can: bool, go: Callable, metal := "") -> Button:
	var b := ui.button([text, func() -> void:
		go.call()
		refresh(), not can])
	b.add_theme_font_size_override("font_size", 17)
	if metal != "":
		b.icon = load("res://textures/things/%s.png" % metal)
		if not can:   # say what is missing, and not only that something is
			b.text = "%d of %s" % [int(game.run[metal]), text]
			b.add_theme_color_override("font_disabled_color", Color("c86a50"))
		b.add_theme_constant_override("icon_max_width", 22)
	b.size_flags_vertical = SIZE_SHRINK_CENTER
	to.add_child(b)
	return b

func refresh() -> void:
	for c in _all.get_children():
		_all.remove_child(c)
		c.queue_free()
	var top := _row(_all)
	var title := _line("The Forge", 36, "e6b45c")
	ui.old_letters(title)
	top.add_child(title)
	_gap(top)
	top.add_child(ui.wealth([["scrap", game._purse()]] + Forge.METALS.map(func(m: String) -> Array: return [m, int(game.run[m])])))
	var page := _row(_all)
	page.add_theme_constant_override("separation", 12)
	var columns := []
	for i in 3:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 10)
		page.add_child(v)
		columns.append(v)
	_melt(columns[0])
	_blend(columns[0])
	_weapons(columns[1])
	_make(columns[1])
	_wear(columns[2])
	var last := _row(_all)
	if not hot.is_empty():
		_show(last, hot, 44)
	var said := _line(news, 19, "ffd890", 620.0)
	last.add_child(said)
	_gap(last)
	var poor: Array = game.poor()
	_do(last, "Melt junk and common: %s" % game.melt_text(poor) if not poor.is_empty() else "No junk to melt", not poor.is_empty(), func() -> void:
		game.melt_poor()
		game._save()
		_tell("Down to the last buckle."))
	var done: Button = ui.button(["Done", func() -> void: left.emit()])
	last.add_child(done)
	done.grab_focus()

func _tell(text: String, it := {}) -> void:
	news = text
	hot = it

func _melt(side: Control) -> void:
	var v := _part(side, "1  Melt metal", "Click 1, or All.")
	for m: String in Forge.METALS:
		var h := _row(v)
		var f := forge.from(m)
		h.add_child(_line(str(f[1]), 19, "fff2d8"))
		h.add_child(_thing(f[0]))
		h.add_child(_line("→", 22, "e6b45c"))
		h.add_child(_thing(m))
		h.add_child(_line(m.capitalize(), 18, "fff2d8"))
		_gap(h)
		if not forge.melts(m):
			h.add_child(_line("workshop lvl %d" % (Forge.METALS.find(m) + 1), 16, "a08868"))
			h.custom_minimum_size.y = 36
			continue
		var many: int = forge.most(m)
		_do(h, "1", many > 0, func() -> void: _poured(m, 1))
		_do(h, "All: %d" % many, many > 1, func() -> void: _poured(m, many))

func _poured(m: String, n: int) -> void:
	if forge.smelt(m, n):
		_tell("%d %s, still glowing." % [n, m])

func _blend(side: Control) -> void:
	var v := _part(side, "2  Three into one", "Three spare things of one colour make one of the next colour. Worn things are safe.")
	for r in Items.ranks.size() - 1:
		var h := _row(v)
		var of: Array = forge.three(r)
		for i in 3:
			if i < of.size():
				_show(h, of[i], 30)
			else:
				var empty := Panel.new()
				empty.custom_minimum_size = Vector2(30, 30)
				empty.add_theme_stylebox_override("panel", ui._style("00000000", Color(Items.ranks[r].color).darkened(0.35).to_html(false), 0, 1))
				empty.size_flags_vertical = SIZE_SHRINK_CENTER
				h.add_child(empty)
		h.add_child(_line("→", 22, "e6b45c"))
		h.add_child(_line(Items.ranks[r + 1].name, 18, Color(Items.ranks[r + 1].color).lightened(0.15).to_html(false)))
		_gap(h)
		_do(h, "Forge", of.size() >= 3, func() -> void:
			var it := forge.blend(r)
			if not it.is_empty():
				_tell("Out comes: %s." % Forge.named(it), it))

func _weapons(side: Control) -> void:
	var v := _part(side, "3  Pan and rocks", "Pay metal and it gets better at once. Skill points do the same for free.")
	for what: String in Forge.WEAPONS:
		var now: Dictionary = forge.ranks_of(what)[game.rank_of(what)]
		var next := forge.next_of(what)
		var h := _row(v)
		h.add_child(_thing("res://textures/gear/%s.png" % ("pan" if what == "pan" else "rock"), 46))
		var t := VBoxContainer.new()
		t.add_theme_constant_override("separation", 0)
		t.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(t)
		t.add_child(_line(now.name, 16, SOFT))
		if next.is_empty():
			t.add_child(_line("cannot get any better", 17, GOOD))
			continue
		t.add_child(_line("→ " + next.name, 18, "fff2d8"))
		t.add_child(_line("+ " + String(next.does), 15, GOOD, 210.0))
		if what == "pan" and game.pan_ready():
			_do(h, "Ready!", true, _hammer.bind(false))
		elif what == "pan":
			_do(h, str(int(next.price)), forge.has(next.metal, int(next.price)), _hammer.bind(true), next.metal)
		else:
			_do(h, str(int(next.price)), forge.has(next.metal, int(next.price)), func() -> void:
				if forge.beat(what):
					_tell("%s! Now %s." % [next.name, next.does]), next.metal)

## The pan wants a choice: see open_pan.
func _hammer(paid: bool) -> void:
	hide()
	game.open_pan(func() -> void:
		ui.close()
		_tell("%s." % game.pans[game.pan_rank()].name)
		show()
		refresh(), paid)

func _make(side: Control) -> void:
	var v := _part(side, "4  Make something new", "First choose what. Then pay: dearer metal, better luck.")
	var slots: Array = Items.SLOTS.keys().filter(func(s: String) -> bool: return not forge._kinds(s).is_empty())
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	for s: String in slots:
		var b := _do(grid, Items.SLOTS[s], true, func() -> void: _slot = s)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		if s == _slot:
			b.add_theme_stylebox_override("normal", ui._style("5a3a1c", "f2c75c", 8, 2))
	for m: String in Forge.METALS:
		var h := _row(v)
		h.add_child(_line("%s →" % Items.SLOTS[_slot], 17, "fff2d8"))
		var r: Dictionary = Items.ranks[forge.least(m)]
		h.add_child(_line("%s or better" % String(r.name).to_lower(), 17, Color(r.color).lightened(0.15).to_html(false)))
		_gap(h)
		_do(h, str(forge.make_price(m)), forge.has(m, forge.make_price(m)), func() -> void:
			var it := forge.make(_slot, m)
			if not it.is_empty():
				_tell("New: %s." % Forge.named(it), it), m)

func _wear(side: Control) -> void:
	var v := _part(side, "5  Make it stronger", "Only what he wears. Each time it gives %d%% more, up to %d times." % [roundi(Items.TEMPER * 100), Forge.MOST])
	if game.worn.is_empty():
		v.add_child(_line("He wears nothing but his boxers. Nobody hammers those.", 17, SOFT, WIDE - 20))
	for it: Dictionary in game.worn:
		var h := _row(v)
		_show(h, it, 40)
		var t := VBoxContainer.new()
		t.add_theme_constant_override("separation", 0)
		t.size_flags_horizontal = SIZE_EXPAND_FILL
		h.add_child(t)
		var name_ := _line(Items.all[it.id].name, 16, Color(Items.color(it)).lightened(0.15).to_html(false))
		name_.clip_text = true
		name_.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		t.add_child(name_)
		var n := int(it.get("t", 0))
		t.add_child(_line("●".repeat(n) + "○".repeat(Forge.MOST - n), 15, "ffb040"))
		if forge.can_temper(it):
			var p := forge.temper_price(it)
			_do(h, str(p[1]), forge.has(p[0], p[1]), func() -> void:
				if forge.temper(it):
					_tell("%s. It rings like a bell now." % Forge.named(it), it), p[0])
		else:
			h.add_child(_line("best", 16, GOOD))

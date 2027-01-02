class_name Bag
extends Control
## The paper doll: Nilbog in the middle, a place for everything around him, and the rest in the bag.

signal left
signal other(page: String)   # to a page about him

var game: Node
var ui: Screen
var _him := Him.new()
var _grid := GridContainer.new()
var _about := RichTextLabel.new()
var _sets := Label.new()
var _melt_all: Button
var _sure := -1             # asked once already whether to melt this one
var _under := VBoxContainer.new()
var _at := {}               # what he points at, or did last: that one gets the name
var _namer := HBoxContainer.new()
var _name := LineEdit.new()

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
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 30)
	middle.add_child(row)
	row.add_child(_him)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 780
	side.add_theme_constant_override("separation", 10)
	row.add_child(side)
	side.add_child(ui.tabs(game.pages("things", func(to: String) -> void: other.emit(to))))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(780, 212)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	side.add_child(scroll)
	_grid.columns = 10
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_grid)
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", ui._style("1e1510", "6a4c2c", 10, 2))
	side.add_child(frame)
	_about.bbcode_enabled = true
	_about.custom_minimum_size = Vector2(750, 190)
	_about.add_theme_font_size_override("normal_font_size", 17)
	_about.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(_about)
	_name.max_length = game.NAME_LONG
	_name.custom_minimum_size.x = 420
	_name.add_theme_font_size_override("font_size", 20)
	_name.text_submitted.connect(func(_t: String) -> void: _christen())
	_namer.add_child(_name)
	_namer.add_child(ui.button(["That's its name", _christen]))
	_namer.add_child(ui.button(["Never mind", _nameless]))
	_namer.hide()
	side.add_child(_namer)
	side.add_child(_under)
	var last := HFlowContainer.new()
	last.add_theme_constant_override("h_separation", 8)
	side.add_child(last)
	last.add_child(ui.button(["Done", func() -> void: left.emit()]))
	last.add_child(ui.button(["Wear the best", func() -> void:
		game.wear_best()
		refresh()]))
	_melt_all = ui.button(["Melt", func() -> void:
		game.melt_poor()
		refresh()])
	last.add_child(_melt_all)
	last.add_child(ui.button(["Name it (N)", _name_it]))
	refresh()
	(last.get_child(0) as Button).grab_focus()

## Everything he has worn for a while deserves a name.
func _name_it() -> void:
	if _at.is_empty():
		_about.text = "[color=#e6b45c]Point at something first, then press N.[/color]"
		return
	_show(_at, _at in game.worn)
	_name.text = _at.get("called", "")
	_name.placeholder_text = "What does he call his %s?" % String(Items.all[_at.id].name).to_lower()
	_namer.show()
	_name.grab_focus()

func _christen() -> void:
	game.christen(_at, _name.text)
	_nameless()
	refresh()
	_show(_at, _at in game.worn)

func _nameless() -> void:
	_namer.hide()
	_name.release_focus()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_N and not _namer.visible:
		get_viewport().set_input_as_handled()
		_name_it()
		return
	if event.is_action_pressed("pause") and _namer.visible:
		get_viewport().set_input_as_handled()
		_nameless()
		return
	if event.is_action_pressed("sheet") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		left.emit()

func _label(text: String, size_: int, color: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", Color(color))
	return l

func refresh() -> void:
	_sure = -1
	for box in [_under, _grid]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	_him.fill(game, _tile)
	_under.add_child(_wrapped(_set_lines(), 16, "a8d878"))
	_under.add_child(_wrapped(game.undead_line(), 16, "e8dcc0"))
	var spare: Array = game.spare()
	spare.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.r > b.r or a.r == b.r and a.n > b.n)
	for it: Dictionary in spare:
		_grid.add_child(_tile(it, 66, false))
	for i in maxi(0, 30 - spare.size()):
		_grid.add_child(_tile({}, 66, false))
	var poor: Array = game.poor()
	_melt_all.text = "Melt junk and common (%s)" % game.melt_text(poor)
	_melt_all.disabled = poor.is_empty() or not game.can_melt()
	_hint()

func _hint() -> void:
	_about.text = "[color=#b8a684]Point at something to see what it does.\nClick: put it on, or take it off.\nRight click: melt it for metal%s.\n\n%s[/color]" % ["" if game.can_melt() else " (only between nights)", "  ".join(Items.ranks.map(func(r: Dictionary) -> String: return "[color=#%s]%s[/color]" % [r.color, r.name]))]

func _wrapped(text: String, size_: int, color: String) -> Label:
	var l := _label(text, size_, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 770
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.visible = text != ""
	return l

func _set_lines() -> String:
	var n: Dictionary = Items.count(game.worn)
	var out := []
	for s: String in n:
		var now: Array = Items.sets[s].at.keys().filter(func(k: String) -> bool: return n[s] >= int(k))
		if not now.is_empty():
			out.append("%s set, %d pieces: %s" % [Items.sets[s].name, n[s], ", ".join(now.map(func(k: String) -> String: return ", ".join(Items.lines(Items.sets[s].at[k]))))])
	return "\n".join(out)

func _face(b: Button, it: Dictionary) -> void:
	b.icon = load("res://textures/gear/%s.png" % it.id)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.button_mask = MOUSE_BUTTON_MASK_LEFT

## Only to look at.
func _picture(it: Dictionary, size_: int) -> Button:
	var b := _frame(it, size_)
	_face(b, it)
	b.focus_mode = Control.FOCUS_NONE
	return b

func _frame(it: Dictionary, size_: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(size_, size_)
	var color := Items.color(it) if not it.is_empty() else Color("3a2c20")
	for k in [["normal", 0.16], ["hover", 0.34], ["pressed", 0.24], ["disabled", 0.1], ["focus", 0.0]]:
		var s: StyleBoxFlat = ui._style("000000", "000000", 3, 3 if k[0] != "focus" else 2)
		s.bg_color = Color(color.darkened(0.55), k[1] * 2.4) if k[0] != "focus" else Color(0, 0, 0, 0)
		s.border_color = color if k[0] != "focus" else Color.WHITE
		b.add_theme_stylebox_override(k[0], s)
	return b

func _tile(it: Dictionary, size_: int, on_him: bool) -> Button:
	var b := _frame(it, size_)
	if it.is_empty():
		b.disabled = true
		b.focus_mode = Control.FOCUS_NONE
		return b
	_face(b, it)
	b.pressed.connect(func() -> void:
		if on_him:
			game.take_off(Items.slot(it))
		else:
			game.wear(it)
		refresh())
	b.mouse_entered.connect(_show.bind(it, on_him))
	b.mouse_exited.connect(func() -> void: _him.numbers(game.worn))
	b.focus_entered.connect(_show.bind(it, on_him))
	b.gui_input.connect(func(e: InputEvent) -> void:
		if not on_him and e.is_pressed() and e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT:
			_melt(it))
	return b

func _melt(it: Dictionary) -> void:
	if not game.can_melt() or Items.melts_for(it) == 0:
		return
	if (int(it.r) >= 3 or it.has("called")) and _sure != int(it.n):   # a good one, or one with a name: once more, to be sure
		_sure = int(it.n)
		_about.text = "[color=#ff7a5c]Melt the %s %s (%s)? Right click once more.[/color]" % [Items.rank(it).to_lower(), Items.title(it), game.melt_text([it])]
		return
	game.melt(it)
	refresh()

## The item, and what changes if he puts it on (or takes it off).
func _show(it: Dictionary, on_him: bool) -> void:
	if _namer.visible and it != _at:
		return
	_at = it
	var base: Dictionary = Items.all[it.id]
	var out := "[font_size=23][color=#%s]%s%s[/color][/font_size]\n" % [Items.color(it).to_html(false), Items.title(it).replace("[", "(").replace("]", ")"), " +%d" % int(it.t) if int(it.get("t", 0)) else ""]
	out += "[color=#%s]%s[/color]   %s%s" % [Items.color(it).to_html(false), Items.rank(it), base.name + ", " if it.has("called") else "", Items.SLOTS[base.slot]]
	if base.has("set"):
		var s: Dictionary = Items.sets[base.set]
		out += "   [color=#a8d878]%s set (%d worn)[/color]" % [s.name, int(Items.count(game.worn).get(base.set, 0))]
	out += "\n" + ",  ".join(Items.lines(Items.gives(it))) + "\n"
	if base.has("set"):
		for k: String in Items.sets[base.set].at:
			out += "[color=#8c9c70]%s pieces: %s[/color]\n" % [k, ", ".join(Items.lines(Items.sets[base.set].at[k]))]
	var slot: String = base.slot
	var then: Array = game.worn.filter(func(w: Dictionary) -> bool: return Items.slot(w) != slot)
	if not on_him:
		then.append(it)
	var now := Items.total(game.worn)
	var after := Items.total(then)
	_him.numbers(then)
	var change := []
	for k: String in Items._text:
		var d: float = float(after.get(k, 0.0)) - float(now.get(k, 0.0))
		if absf(d) > 0.004:
			change.append("[color=#%s]%s[/color]" % ["90e070" if d > 0.0 else "ff7a5c", Items.line(k, d) if k != "revive" else ("gains: " if d > 0.0 else "loses: ") + Items._text[k]])
	out += ("Take it off:  " if on_him else "Put it on:  ") + (",  ".join(change) if change else "nothing changes")
	if not on_him and Items.melts_for(it) > 0:
		out += "\n[color=#b8a684]Melts for: %s[/color]" % game.melt_text([it])
	_about.text = out

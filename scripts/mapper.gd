class_name Mapper
extends Control
## The map table: Nilbog draws his house. Left button digs, right button fills in, rooms and the hoard are dragged.

signal done(map: Dictionary)
signal left

const S := 25.0                     # one square, on paper
const INK := Color("3a2414")
const WIDE := 410.0                 # the column beside it
const GIFTS := {"kitchen": "comes with a kitchen", "cousin": "comes with a cousin", "cheap": "traps and upgrades 10% cheaper", "purse": "60 scrap under the floor", "": ""}
const COLORS := {"kitchen": "c8602c", "farm": "4f8a58", "workshop": "a87a24", "nursery": "b0604c"}

var plan: Plan
var names := {}
var presets: Array = []
var most := Plan.SQUARES
var locked: Array = []              # rooms that are dug already
var late := false                   # between two nights: the hoard stays where it is
var ui: Screen
var _board := Control.new()
var _count := Label.new()
var _says := Label.new()
var _about := Label.new()
var _go: Button
var _skulls := Control.new()
var _choices: Array = []            # button, gift
var pays := 0.0                     # how much more a skull is worth
var _gate: Button
var _undo: Array = []
var _routes: Array = []
var _trouble := ""
var wide := 1                       # the spade: this many squares to every side of the middle
var _held := ""                     # "dig", "fill", "hoard", "door" or a room
var _grip := Vector2i.ZERO
var _last := Vector2i.ZERO
var _over := Vector2i(-99, -99)
var _rng := RandomNumberGenerator.new()

func open(screen: Screen, p: Plan, room_names: Dictionary, maps: Array, squares: int, dug_rooms: Array, between: bool) -> void:
	ui = screen
	plan = p
	names = room_names
	presets = maps
	most = squares
	locked = dug_rooms
	late = between
	_rng.randomize()
	ui.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var table := ColorRect.new()
	table.color = Color("140d0a")
	add_child(table)
	table.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var middle := CenterContainer.new()
	add_child(middle)
	middle.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 0)
	middle.add_child(all)
	var title := _line("Dig Some More" if late else "Draw Your House", 36, Color("e6b45c"), true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	all.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	all.add_child(row)
	_board.custom_minimum_size = Vector2(Plan.AREA.size) * S
	_board.draw.connect(_paint)
	_board.gui_input.connect(_hand)
	_board.mouse_exited.connect(func() -> void:
		_over = Vector2i(-99, -99)
		_board.queue_redraw())
	var left_ := VBoxContainer.new()
	left_.alignment = BoxContainer.ALIGNMENT_CENTER
	left_.add_theme_constant_override("separation", 8)
	row.add_child(left_)
	left_.add_child(_board)
	_about.add_theme_font_size_override("font_size", 19)
	_about.add_theme_color_override("font_color", Color("f2e6cc"))
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.custom_minimum_size = Vector2(Plan.AREA.size.x * S, 54)   # two lines, always
	_about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left_.add_child(_about)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = WIDE
	side.add_theme_constant_override("separation", 7)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(side)
	var n := 1
	if not late:
		var pick := _part(side, "%d  Pick a house" % n)
		n += 1
		for m: Dictionary in presets:
			pick.add_child(_choice(m.name, m.gift, func() -> void: use(Plan.from_map(m))))
		pick.add_child(_choice("Dig it for me", "purse", by_chance))
	var dig := _part(side, "%d  Change it" % n)
	n += 1
	dig.add_child(_line("Left button digs, right button fills in. Drag the rooms%s.\nThe path must reach every room." % ("" if late else ", hoard and front door"), 17, Color("d8c8a8")))
	var some := GridContainer.new()
	some.columns = 2
	some.add_theme_constant_override("h_separation", 6)
	some.add_theme_constant_override("v_separation", 6)
	dig.add_child(some)
	var tool_ := func(text: String, go: Callable) -> Button:
		var b: Button = ui.button([text, go])
		b.custom_minimum_size = Vector2((WIDE - 30) / 2.0, 36)
		some.add_child(b)
		return b
	var spade: Button = tool_.call("", func() -> void: pass)
	var name_it := func() -> void: spade.text = "Spade: %d wide" % (2 * wide + 1)
	name_it.call()
	spade.pressed.connect(func() -> void:
		wide = (wide + 1) % 3
		name_it.call()
		_board.queue_redraw())
	if not late:
		_gate = tool_.call("", func() -> void:
			_remember()
			plan.put_door(plan.door, 8 - plan.gape)
			changed())
	tool_.call("Undo", undo)
	if not late:
		tool_.call("Fill it all in", func() -> void:
			var p2 := plan.copy()
			p2.dug.clear()
			use(p2))
	var sum := _part(side, "%d  What comes of it" % n)
	_skulls.custom_minimum_size = Vector2(WIDE - 24, 30)
	_skulls.draw.connect(_draw_skulls)
	sum.add_child(_skulls)
	for l: Label in [_says, _count]:
		l.add_theme_font_size_override("font_size", 18)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sum.add_child(l)
	_says.custom_minimum_size = Vector2(WIDE - 24, 50)   # two lines, whatever it says
	_says.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var last := HBoxContainer.new()
	last.add_theme_constant_override("separation", 8)
	side.add_child(last)
	last.add_child(ui.button(["Back", func() -> void: left.emit()]))
	_go = ui.button(["Done" if late else "Move in", accept])
	_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	last.add_child(_go)
	changed()
	(_choices[0][0] if not late else spade).grab_focus()

## A frame with a heading: one step of three.
func _part(side: Control, head: String) -> VBoxContainer:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", ui._style("1e1510", "6a4a26", 8, 2))
	side.add_child(frame)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	frame.add_child(v)
	v.add_child(_line(head, 21, Color("e6b45c")))
	return v

## A house to start from, and what comes with it.
func _choice(text: String, gift: String, go: Callable) -> Button:
	var b: Button = ui.button(["", go])
	b.custom_minimum_size = Vector2(WIDE - 24, 36)
	var both := HBoxContainer.new()
	both.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(both)
	both.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 10)
	for t: Array in [[text, 19, "fff2d8"], [GIFTS[gift], 17, "a8d878"]]:
		var l := Label.new()
		l.text = t[0]
		l.add_theme_font_size_override("font_size", t[1])
		l.add_theme_color_override("font_color", Color(t[2]))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		both.add_child(l)
	both.get_child(1).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_choices.append([b, gift])
	return b

func _draw_skulls() -> void:
	var many := plan.skulls(_routes) if _trouble == "" else 0
	for i in 5:
		var at := Vector2(16 + i * 30, 14)
		var bone := Color("f0e4c4") if i < many else Color("4a3a2c")
		_skulls.draw_circle(at, 10.5, bone)
		_skulls.draw_rect(Rect2(at + Vector2(-6, 6), Vector2(12, 8)), bone)
		for s in [-1, 1]:
			_skulls.draw_circle(at + Vector2(s * 4.2, 1), 3.0, Color("1e1510"))
		for x in [-2, 2]:
			_skulls.draw_line(at + Vector2(x, 9), at + Vector2(x, 14), Color("1e1510"), 1.2)
	var words := "" if many == 0 else "Heroes carry %s%% more scrap" % str(snappedf((many - 1) * pays * 100.0, 0.5)).trim_suffix(".0") if many > 1 else "An easy house: the usual scrap"
	_skulls.draw_string(ui.letters(), Vector2(160, 21), words, HORIZONTAL_ALIGNMENT_RIGHT, WIDE - 186, 17, Color("a8d878") if many > 1 else Color("d8c8a8"))

func _line(text: String, size_: int, color: Color, old := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = WIDE - 24
	if old:
		ui.old_letters(l)
	return l

func by_chance() -> void:
	var p := Plan.random(names.keys(), names, _rng)
	if p:
		use(p)

func use(p: Plan) -> void:
	_remember()
	plan = p
	changed()

func _remember() -> void:
	_undo.append(plan.copy())
	if _undo.size() > 60:
		_undo.pop_front()

func undo() -> void:
	if not _undo.is_empty():
		plan = _undo.pop_back()
		changed()

func accept() -> void:
	if _trouble == "":
		done.emit(plan.to_map())

func trouble() -> String:
	return _trouble

func changed() -> void:
	_trouble = plan.problem(names, most)
	if _gate:
		_gate.text = "Front door: %d wide" % plan.gape
	_routes = Plan.routes(plan.grid(), plan.door, plan.middle())
	_count.text = "Squares left to dig: %d of %d" % [most - plan.dug.size(), most]
	if _trouble != "":
		_says.text = _trouble
	else:
		_says.text = "%d steps to the hoard, %s, a %s door." % [_routes[0].size(), ["one way in", "two ways in", "three ways in"][_routes.size() - 1], "wide" if plan.gape > 3 else "narrow"]
		if _routes.size() > 1:
			_says.text += " They will not all come the same way."
	for c: Array in _choices:
		c[0].self_modulate = Color(1.9, 1.6, 1.1) if c[1] == plan.gift else Color.WHITE
	_skulls.queue_redraw()
	_says.add_theme_color_override("font_color", Color("ff7a5c") if _trouble != "" else Color("a8d878"))
	_go.disabled = _trouble != ""
	_board.queue_redraw()

func _square(p: Vector2) -> Vector2i:
	return Vector2i((p / S).floor()) + Plan.AREA.position

## What lies on a square that a hand can take hold of.
func _thing(c: Vector2i) -> String:
	if Rect2i(plan.hoard, Plan.HOARD).has_point(c):
		return "hoard" if not late else ""
	if c in plan.doors():
		return "door" if not late else ""
	for id: String in plan.rooms:
		if plan.room_rect(id).has_point(c):
			return id if id not in locked else ""
	return ""

func _hand(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if not event.pressed:
			_held = ""
			return
		var c := _square(event.position)
		_last = c
		_over = c
		_remember()
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_held = "fill"
		else:
			_held = _thing(c)
			if _held == "hoard":
				_grip = c - plan.hoard
			elif _held == "door":
				_grip = Vector2i.ZERO
			elif _held != "":
				_grip = c - Vector2i(plan.rooms[_held][0], plan.rooms[_held][1])
			else:
				_held = "dig"
		_do(c)
	elif event is InputEventMouseMotion:
		var c := _square(event.position)
		if c == _over:
			return
		_over = c
		if _held == "":
			_board.queue_redraw()
			return
		# A quick hand skips squares: fill in the line between.
		var n := maxi(absi(c.x - _last.x), absi(c.y - _last.y)) if _held in ["dig", "fill"] else 1
		for i in n:
			_do(Vector2i(Vector2(_last).lerp(Vector2(c), (i + 1.0) / n).round()))
		_last = c

## The squares the spade covers, the middle one first.
func _blade(c: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = [c]
	if wide > 0:
		for x in range(-wide, wide + 1):
			for z in range(-wide, wide + 1):
				if x != 0 or z != 0:
					out.append(c + Vector2i(x, z))
	return out

func _do(c: Vector2i) -> void:
	match _held:
		"dig":
			var dug := false
			for n in _blade(c):
				if plan.can_dig(n) and not plan.dug.has(n) and plan.dug.size() < most:
					plan.dug[n] = true
					dug = true
			if not dug:
				return
		"fill":
			if _blade(c).filter(func(n: Vector2i) -> bool: return plan.dug.erase(n)).is_empty():
				return
		"hoard":
			if c - _grip == plan.hoard or not plan.put_hoard(c - _grip):
				return
		"door":
			if not plan.put_door(c):
				return
		_:
			var to := c - _grip
			if to == Vector2i(plan.rooms[_held][0], plan.rooms[_held][1]) or not plan.put_room(_held, to.x, to.y):
				return
	changed()

# --- on paper ---

func _at(c: Vector2i) -> Vector2:
	return Vector2(c - Plan.AREA.position) * S

## What the hand points at, and what it is good for.
func about(c: Vector2i) -> String:
	match _thing(c) if Plan.AREA.has_point(c) else "":
		"hoard": return "The hoard. This is what they come for. Far from the door is good, and with earth behind it: it grows."
		"door": return "The front door: the only way in. A wide one lets more of them in side by side. Drag it to any side of the house."
		"": pass
		var id: return "%s. %s" % [names[id].name, names[id].get("text", "")]
	for id: String in locked:
		if plan.room_rect(id).has_point(c):
			return "%s. Dug already, so it stays. %s" % [names[id].name, names[id].get("text", "")]
	if Plan.AREA.has_point(c) and plan.dug.has(c):
		return "Path. Heroes walk here, and here you lay your traps. Two ways in are harder to guard than one."
	if Plan.AREA.has_point(c):
		return "Earth. Dig it with the left button. A long path with corners gives you more time and more room for traps."
	return "Point at anything to see what it is for. You dig one room out after every night; here you only choose where it will be."

func _paint() -> void:
	_about.text = about(_over)
	var b := _board
	var doors := plan.doors()
	var one := Vector2(S, S)
	b.draw_rect(Rect2(Vector2.ZERO, _board.size), Color("8a6a44"))
	for z in range(Plan.AREA.position.y, Plan.AREA.end.y):
		for x in Plan.AREA.size.x:
			var c := Vector2i(x, z)
			var p := _at(c)
			if plan.dug.has(c) or c in doors:
				b.draw_rect(Rect2(p, one), Color("ecd9ac"))
				continue
			var h := absi(hash(c))   # strokes of a pen, for earth
			for i in 2:
				var q := p + Vector2(4 + (h >> (i * 5)) % 20, 5 + (h >> (i * 7 + 3)) % 18)
				b.draw_line(q, q + Vector2(5, -3), Color(INK, 0.28), 1.5)
	for x in Plan.AREA.size.x + 1:
		b.draw_line(Vector2(x * S, 0), Vector2(x * S, _board.size.y), Color(INK, 0.1))
	for z in Plan.AREA.size.y + 1:
		b.draw_line(Vector2(0, z * S), Vector2(_board.size.x, z * S), Color(INK, 0.1))
	for c: Vector2i in plan.dug:   # walls in ink
		for side: Vector2i in House.SIDES:
			var n := c + side
			if not plan.dug.has(n) and n not in doors and not Rect2i(plan.hoard, Plan.HOARD).has_point(n):
				var m := _at(c) + one / 2 + Vector2(side) * S / 2
				var along := Vector2(side.y, side.x) * S / 2
				b.draw_line(m - along, m + along, INK, 3.0)
	for i in range(_routes.size() - 1, -1, -1):
		for c: Vector2i in _routes[i]:
			b.draw_circle(_at(c) + one / 2, 4.0 if i == 0 else 3.0, Color("a01c14") if i == 0 else Color(0.63, 0.11, 0.08, 0.45))
	var font := ui.letters()
	for id: String in plan.rooms:
		var r := plan.room_rect(id)
		var box := Rect2(_at(r.position), Vector2(r.size) * S)
		var color := Color(COLORS.get(id, "806050"))
		b.draw_rect(box, Color(color, 0.85 if id in locked else 0.45))
		b.draw_rect(box, Color(color.darkened(0.4)), false, 3.0)
		var way := _at(Vector2i(plan.gate(id), plan.rooms[id][1]))
		b.draw_rect(Rect2(way + Vector2(4, 0), one - Vector2(8, 0)), Color("ecd9ac"))
		b.draw_rect(Rect2(way + Vector2(4, 0), one - Vector2(8, 0)), INK, false, 2.0)
		var words := String(names[id].name).split(" ")
		for i in words.size():
			b.draw_string(font, box.position + Vector2(0, S * 1.9 + i * 22), words[i], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 21, Color("fff4d8"))
	var gold := Rect2(_at(plan.hoard), one * 2)
	b.draw_rect(gold, Color("e0a82c"))
	b.draw_rect(gold, INK, false, 3.0)
	b.draw_string(font, gold.position + Vector2(-20, S + 7), "Hoard", HORIZONTAL_ALIGNMENT_CENTER, gold.size.x + 40, 17, INK)
	var gate := Rect2(_at(doors[0]), Vector2(doors[-1] - doors[0] + Vector2i.ONE) * S)
	b.draw_rect(gate, Color("a01c14"))
	b.draw_string(font, Vector2(clampf(gate.get_center().x - 48, 4, _board.size.x - 100), gate.position.y - 7 if gate.position.y > 24 else gate.end.y + 20), "Front door", HORIZONTAL_ALIGNMENT_CENTER, 96, 19, Color("fff4d8"))
	var inward := Vector2(1 if plan.door.x == 0 else -1 if plan.door.x == Plan.AREA.end.x - 1 else 0, 0)
	if inward == Vector2.ZERO:
		inward = Vector2(0, 1 if plan.door.y == Plan.AREA.position.y else -1)
	var across := Vector2(inward.y, -inward.x)
	var root_ := gate.get_center() + inward * S * 0.6
	var arrow := PackedVector2Array([root_ + across * 8, root_ + across * 8 + inward * 26, root_ + across * 20 + inward * 26, root_ + inward * 50,
		root_ - across * 20 + inward * 26, root_ - across * 8 + inward * 26, root_ - across * 8])
	b.draw_colored_polygon(arrow, Color("c82418"))
	arrow.append(arrow[0])
	b.draw_polyline(arrow, Color("fff4d8"), 2.5)
	if Plan.AREA.has_point(_over):
		var ok := plan.can_dig(_over) or _thing(_over) != ""
		var big := wide if _held not in ["hoard", "door"] and not plan.rooms.has(_held) and _thing(_over) == "" else 0
		b.draw_rect(Rect2(_at(_over - Vector2i(big, big)), one * (2 * big + 1)), Color("fff4d8") if ok else Color("b02c1c"), false, 2.0)

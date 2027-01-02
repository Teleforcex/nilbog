class_name Mapper
extends Control
## The map table: Nilbog draws his house. Left button digs, right button fills in, rooms and the hoard are dragged.

signal done(map: Dictionary)
signal left

const S := 25.0                     # one square, on paper
const INK := Color("3a2414")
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
var _go: Button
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
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	middle.add_child(row)
	_board.custom_minimum_size = Vector2(Plan.AREA.size) * S
	_board.draw.connect(_paint)
	_board.gui_input.connect(_hand)
	_board.mouse_exited.connect(func() -> void:
		_over = Vector2i(-99, -99)
		_board.queue_redraw())
	_board.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_board)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 400
	side.add_theme_constant_override("separation", 9)
	row.add_child(side)
	side.add_child(_line("Dig Some More" if late else "Draw Your House", 38, Color("e6b45c"), true))
	side.add_child(_line("Left button: dig a path\nRight button: fill it in\nDrag the rooms%s to move them\n\nRooms stay earth until you dig them out. The path must reach every door." % ("" if late else ", the hoard and the front door"), 19, Color("d8c8a8")))
	_count.add_theme_font_size_override("font_size", 21)
	side.add_child(_count)
	_says.add_theme_font_size_override("font_size", 21)
	_says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_says.custom_minimum_size = Vector2(400, 56)
	side.add_child(_says)
	var some := HFlowContainer.new()
	some.add_theme_constant_override("h_separation", 8)
	some.add_theme_constant_override("v_separation", 8)
	side.add_child(some)
	if not late:
		for m: Dictionary in presets:
			some.add_child(ui.button([m.name, func() -> void: use(Plan.from_map(m))]))
		some.add_child(ui.button(["Dig it for me", by_chance]))
		some.add_child(ui.button(["Clear", func() -> void:
			var p2 := plan.copy()
			p2.dug.clear()
			use(p2)]))
	var spade: Button = ui.button(["", func() -> void: pass])
	var name_it := func() -> void: spade.text = "Spade: %d wide" % (2 * wide + 1)
	name_it.call()
	spade.pressed.connect(func() -> void:
		wide = (wide + 1) % 3
		name_it.call()
		_board.queue_redraw())
	some.add_child(spade)
	if not late:
		_gate = ui.button(["", func() -> void:
			_remember()
			plan.put_door(plan.door, 8 - plan.gape)
			changed()])
		some.add_child(_gate)
	some.add_child(ui.button(["Undo", undo]))
	var last := HBoxContainer.new()
	last.add_theme_constant_override("separation", 8)
	side.add_child(last)
	last.add_child(ui.button(["Back", func() -> void: left.emit()]))
	_go = ui.button(["Done" if late else "Move in", accept])
	last.add_child(_go)
	changed()
	(some.get_child(0) as Button).grab_focus()

func _line(text: String, size_: int, color: Color, old := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 400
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
		var ways: String = "one way in" if _routes.size() == 1 else "%d ways in: they will not all come the same way" % _routes.size()
		_says.text = "%d steps to the hoard, %s." % [_routes[0].size(), ways]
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

func _paint() -> void:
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
	if Plan.AREA.has_point(_over):
		var ok := plan.can_dig(_over) or _thing(_over) != ""
		var big := wide if _held not in ["hoard", "door"] and not plan.rooms.has(_held) and _thing(_over) == "" else 0
		b.draw_rect(Rect2(_at(_over - Vector2i(big, big)), one * (2 * big + 1)), Color("fff4d8") if ok else Color("b02c1c"), false, 2.0)

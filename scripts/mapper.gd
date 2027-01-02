class_name Mapper
extends Control
## The map table: Nilbog draws his house. Left button digs, right button fills in, rooms and the hoard are dragged.

signal done(map: Dictionary)
signal left

const S := 25.0                     # one square, on paper
const INK := Color("3a2414")
const WIDE := 410.0                 # the column beside it
const GIFTS := {"kitchen": "comes with a kitchen", "cousin": "comes with a cousin", "cheap": "traps 10% cheaper", "purse": "60 scrap under the floor", "": ""}
const COLORS := {"kitchen": "c8602c", "farm": "4f8a58", "workshop": "a87a24", "nursery": "b0604c", "library": "6a4a9c", "infirmary": "8aa8a0", "armory": "7a7e88", "alchemy": "5c9a34"}

const EARTH := preload("res://textures/rock_face_03-Diffuse.jpg")
const PAPER := preload("res://textures/parchment.png")

var icons := {}                     # a picture for every room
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
	var table := Backdrop.new()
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
	side.add_theme_constant_override("separation", 5)
	side.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(side)
	var n := 1
	if not late:
		var pick := _part(side, "%d  Pick a house" % n)
		n += 1
		for m: Dictionary in presets:
			pick.add_child(_choice("%s: %s" % [m.name, Plan.word(Plan.from_map(m).rated()).to_lower()], m.gift, func() -> void: use(Plan.from_map(m))))
		pick.add_child(_line("Or I dig one for you, with 60 scrap under the floor:", 17, Color("d8c8a8")))
		var four := HBoxContainer.new()
		four.add_theme_constant_override("separation", 6)
		pick.add_child(four)
		for how_hard: String in ["Easy", "Normal", "Hard", "Brutal"]:
			var b: Button = ui.button([how_hard, by_chance.bind(how_hard)])
			b.custom_minimum_size = Vector2((WIDE - 42) / 4.0, 33)
			b.add_theme_font_size_override("font_size", 17)
			four.add_child(b)
	var dig := _part(side, "%d  Change it" % n)
	n += 1
	dig.add_child(_line("Left button digs, right button fills in. Drag the\nrooms%s. The path must reach them all." % ("" if late else ", hoard and door"), 17, Color("d8c8a8")))
	var some := GridContainer.new()
	some.columns = 2
	some.add_theme_constant_override("h_separation", 6)
	some.add_theme_constant_override("v_separation", 6)
	dig.add_child(some)
	var tool_ := func(text: String, go: Callable) -> Button:
		var b: Button = ui.button([text, go])
		b.custom_minimum_size = Vector2((WIDE - 30) / 2.0, 33)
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
	b.custom_minimum_size = Vector2(WIDE - 24, 33)
	var both := HBoxContainer.new()
	both.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(both)
	both.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 10)
	both.offset_top = 0
	both.offset_bottom = -3
	for t: Array in [[text, 19, "fff2d8"], [GIFTS[gift], 17, "a8d878"]]:
		var l := Label.new()
		l.text = t[0]
		l.add_theme_font_size_override("font_size", t[1])
		l.add_theme_color_override("font_color", Color(t[2]))
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.size_flags_vertical = Control.SIZE_EXPAND_FILL
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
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
	if many == 0:
		return
	_skulls.draw_string(ui.letters(), Vector2(160, 21), Plan.word(many), HORIZONTAL_ALIGNMENT_LEFT, -1, 21, [Color("a8d878"), Color("a8d878"), Color("f2e6cc"), Color("ffb060"), Color("ff6a4c")][many - 1])
	var more_ := "the usual scrap" if many == 1 else "%s%% more scrap" % str(snappedf((many - 1) * pays * 100.0, 0.5)).trim_suffix(".0")
	_skulls.draw_string(ui.letters(), Vector2(226, 21), more_, HORIZONTAL_ALIGNMENT_RIGHT, WIDE - 252, 17, Color("d8c8a8"))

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

func by_chance(how_hard := "Normal") -> void:
	var p := Plan.random(Plan.FIRST, names, _rng, how_hard)   # the other four are won, not dug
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
		var id when id in Plan.SPARES: return "A spare place. Here comes a room he learns to build from the heroes he beats. Until then it is earth, and it needs a path to it."
		var id: return "%s. %s" % [names[id].name, names[id].get("text", "")]
	for id: String in locked:
		if plan.room_rect(id).has_point(c):
			return "%s. Dug already, so it stays. %s" % [names[id].name, names[id].get("text", "")]
	if Plan.AREA.has_point(c) and plan.dug.has(c):
		return "Path. Heroes walk here, and here you lay your traps. Two ways in are harder to guard than one."
	if Plan.AREA.has_point(c):
		return "Earth. Dig it with the left button. A long path with corners gives you more time and more room for traps."
	return "Point at anything to see what it is for. You dig the rooms out after the nights you win; here you only choose where they will be."

var _pictures := {}      # kept, or they are gone before they are drawn

func _picture(what: String) -> Texture2D:
	if not _pictures.has(what):
		_pictures[what] = load("res://textures/%s.png" % what)
	return _pictures[what]

## A square of old paper. The paper runs on from one to the next.
func _paper(c: Vector2i, tint: Color) -> void:
	var size := Vector2(PAPER.get_size())
	var from := _at(c) * 0.62 + size * 0.12
	_board.draw_texture_rect_region(PAPER, Rect2(_at(c), Vector2(S, S)), Rect2(from, Vector2(S, S) * 0.62), tint)

## A line by hand: neither quite straight nor everywhere as thick. The same line is always drawn the same way.
func _ink(from: Vector2, to: Vector2, thick: float) -> void:
	var h := absi(hash([from, to]))
	var side := (to - from).orthogonal().normalized()
	var steps := maxi(2, int(from.distance_to(to) / 14.0))
	var last := from
	for i in range(1, steps + 1):
		var at := from.lerp(to, float(i) / steps) + (side * (((h >> i) % 5) - 2) * 0.55 if i < steps else Vector2.ZERO)
		_board.draw_line(last, at, INK, thick * (0.8 + 0.1 * ((h >> (i + 2)) % 5)), true)
		last = at

func _paint() -> void:
	_about.text = about(_over)
	var b := _board
	var doors := plan.doors()
	var one := Vector2(S, S)
	var all := Rect2(Vector2.ZERO, _board.size)
	b.draw_texture_rect(EARTH, all, true, Color("8a684a"))
	var open := func(c: Vector2i) -> bool: return plan.dug.has(c) or c in doors or Rect2i(plan.hoard, Plan.HOARD).has_point(c)
	for z in range(Plan.AREA.position.y, Plan.AREA.end.y):
		for x in Plan.AREA.size.x:
			var c := Vector2i(x, z)
			if open.call(c):
				_paper(c, Color.WHITE)
			elif House.SIDES.any(func(s: Vector2i) -> bool: return open.call(c + s)):      # a pen has gone round every hall
				var h := absi(hash(c))
				for i in 9:
					var q := _at(c) + Vector2((h >> i) % 7 + (i % 3) * 9, (h >> (i + 4)) % 7 + (i / 3) * 9)
					var lean := Vector2.from_angle(((h >> (i / 3 * 2)) % 6) * PI / 6.0) * 5.0
					b.draw_line(q - lean + Vector2(3, 3), q + lean + Vector2(3, 3), Color("150c06", 0.62), 1.6, true)
	for x in Plan.AREA.size.x + 1:
		b.draw_line(Vector2(x * S, 0), Vector2(x * S, _board.size.y), Color(INK, 0.09))
	for z in Plan.AREA.size.y + 1:
		b.draw_line(Vector2(0, z * S), Vector2(_board.size.x, z * S), Color(INK, 0.09))
	for c: Vector2i in plan.dug:   # walls in ink, by a hand that shakes a little
		for side: Vector2i in House.SIDES:
			if not open.call(c + side):
				var m := _at(c) + one / 2 + Vector2(side) * S / 2
				var along := Vector2(side.y, side.x).abs() * S / 2
				_ink(m - along, m + along, 3.4)
	for i in range(_routes.size() - 1, -1, -1):      # the way they will come, in red dashes
		var red := Color("b01c12") if i == 0 else Color(0.69, 0.11, 0.07, 0.4)
		for k in range(1, _routes[i].size()):
			var from := _at(_routes[i][k - 1]) + one / 2
			var to := _at(_routes[i][k]) + one / 2
			b.draw_line(from.lerp(to, 0.22), from.lerp(to, 0.78), red, 3.4 if i == 0 else 2.4, true)
	var font := ui.letters()
	for id: String in plan.rooms:
		var r := plan.room_rect(id)
		var box := Rect2(_at(r.position), Vector2(r.size) * S)
		if id in Plan.SPARES:      # nothing there yet: only where it will be
			b.draw_rect(box, Color(0.08, 0.05, 0.03, 0.45))
			for k in 4:
				var from_: Vector2 = [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)][k]
				var to_: Vector2 = [Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y), box.position][k]
				b.draw_dashed_line(from_, to_, Color("c8a878"), 2.0, 7.0, true)
			for i in 2:
				b.draw_string(font, Vector2(box.position.x, box.get_center().y - 3 + 22 * i), ["Spare", "place"][i], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 20, Color("d8c8a8"))
			continue
		var color := Color(COLORS.get(id, "806050"))
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				_paper(Vector2i(x, z), color.lightened(0.15).lerp(Color.WHITE, 0.2 if id in locked else 0.45))
		var corners := [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
		for k in 4:
			_ink(corners[k], corners[(k + 1) % 4], 3.4)
		var way := _at(Vector2i(plan.gate(id), plan.rooms[id][1]))
		_paper(Vector2i(plan.gate(id), plan.rooms[id][1]), Color.WHITE)
		for s: float in [0.0, 1.0]:      # two posts
			b.draw_rect(Rect2(way + Vector2(s * (S - 6), 0), Vector2(6, S)), Color("4a2c16"))
		var picture := _picture(icons.get(id, "things/shovel"))
		var words := String(names[id].name).split(" ")
		var low := box.end.y - S      # above the gate
		var big := minf(box.size.x - 8.0, low - box.position.y - 21.0 * words.size() - 4.0)
		b.draw_texture_rect(picture, Rect2(box.get_center().x - big / 2, box.position.y + 5, big, big), false)
		for i in words.size():
			b.draw_string(font, Vector2(box.position.x, low - 5 - 21 * (words.size() - 1 - i)), words[i], HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 20, INK)
	var gold := Rect2(_at(plan.hoard), one * 2)
	b.draw_texture_rect(_picture("things/hoard"), gold.grow(5), false)
	b.draw_string_outline(font, gold.position + Vector2(-20, S * 2 + 16), "Hoard", HORIZONTAL_ALIGNMENT_CENTER, gold.size.x + 40, 19, 5, Color("150c06"))
	b.draw_string(font, gold.position + Vector2(-20, S * 2 + 16), "Hoard", HORIZONTAL_ALIGNMENT_CENTER, gold.size.x + 40, 19, Color("ffd878"))
	var gate := Rect2(_at(doors[0]), Vector2(doors[-1] - doors[0] + Vector2i.ONE) * S)
	b.draw_rect(gate, Color("6a3a1c"))
	var long := gate.size.y > gate.size.x
	for k in range(1, int((gate.size.y if long else gate.size.x) / 9.0)):      # planks
		b.draw_line(gate.position + (Vector2(0, k * 9) if long else Vector2(k * 9, 0)), gate.position + (Vector2(gate.size.x, k * 9) if long else Vector2(k * 9, gate.size.y)), Color("2c160a"), 1.5)
	b.draw_rect(gate, Color("b01c12"), false, 3.0)
	var sign_ := Vector2(clampf(gate.get_center().x - 48, 4, _board.size.x - 100), gate.position.y - 7 if gate.position.y > 24 else gate.end.y + 20)
	b.draw_string_outline(font, sign_, "Front door", HORIZONTAL_ALIGNMENT_CENTER, 96, 19, 5, Color("150c06"))
	b.draw_string(font, sign_, "Front door", HORIZONTAL_ALIGNMENT_CENTER, 96, 19, Color("fff4d8"))
	for k in 4:      # the edge of it
		b.draw_rect(all.grow(-k * 3.0), Color(0.05, 0.03, 0.01, 0.34 - 0.08 * k), false, 3.0)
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

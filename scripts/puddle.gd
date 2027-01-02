class_name Puddle
extends Control
## Nilbog looks in a puddle: who looks back? Everything has its place and stays there, whatever is chosen.

signal left

const ROW := 38.0
var game: Node
var ui: Screen
var _faces: Array[Figure] = []
var _lists := {}        # what: its list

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
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 4)
	middle.add_child(all)
	var title := _label("Nilbog Looks in a Puddle", 36, "e6b45c", 0)
	ui.old_letters(title)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	all.add_child(title)
	var both := HBoxContainer.new()
	both.add_theme_constant_override("separation", 28)
	all.add_child(both)
	both.add_child(_him())
	both.add_child(_rows())
	_tell()
	(_lists.skin as OptionButton).grab_focus.call_deferred()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		left.emit()

func _label(text: String, size_: int, color: String, wide: float) -> Label:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size.x = wide
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", Color(color))
	return l

## The left half: what looks back, and eight goblins to start from.
func _him() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	var two := HBoxContainer.new()
	v.add_child(two)
	for near: bool in [true, false]:
		var m: Control = game._mirror(Vector2i(390, 330) if near else Vector2i(190, 330), near)
		two.add_child(m)
		_faces.append(m.get_child(0).get_child(0) as Figure)
	v.add_child(_label("Start from one of these", 18, "b8a684", 0))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	v.add_child(grid)
	for n in game.looks.size():
		var b: Button = ui.button([game.looks[n].name, func() -> void:
			game.run.face = game.look(n)
			_show()])
		b.custom_minimum_size = Vector2(286, 40)
		b.tooltip_text = String(game.looks[n].text).capitalize()
		grid.add_child(b)
	var last := HBoxContainer.new()
	last.add_theme_constant_override("separation", 8)
	v.add_child(last)
	var any: Button = ui.button(["Any old goblin", func() -> void:
		for id: String in game.faces:
			game.run.face[id] = randi() % game.faces[id].of.size()
		_show()])
	any.custom_minimum_size = Vector2(286, 48)
	last.add_child(any)
	var done: Button = ui.button(["That's him", func() -> void: left.emit()])
	done.custom_minimum_size = Vector2(286, 48)
	last.add_child(done)
	return v

## The right half: a row for everything that can be changed, all equally wide.
func _rows() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	for id: String in game.faces:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		v.add_child(row)
		row.add_child(_label(game.faces[id].name, 19, "d8c8a8", 116))
		row.add_child(_step(id, -1))
		var list := OptionButton.new()
		list.custom_minimum_size = Vector2(250, ROW)
		list.clip_text = true
		list.fit_to_longest_item = false
		list.add_theme_font_size_override("font_size", 19)
		for s: String in ["normal", "hover", "pressed"]:
			list.add_theme_stylebox_override(s, ui._style("2a1c14", "8a6430" if s == "normal" else "e6b45c", 6, 2))
		list.add_theme_stylebox_override("focus", ui._style("00000000", "f2c75c", 6, 3))
		var open_: PopupMenu = list.get_popup()
		open_.add_theme_font_size_override("font_size", 19)
		open_.add_theme_stylebox_override("panel", ui._style("1e1510", "8a6430", 6, 2))
		open_.add_theme_stylebox_override("hover", ui._style("5a3a1c", "e6b45c", 2, 1))
		open_.max_size.y = 420
		for o: Array in game.faces[id].of:
			if id in ["skin", "paint", "eyes", "dye", "ring"]:
				list.add_icon_item(_swatch(o[1], id), o[0])
			else:
				list.add_item(o[0])
		list.item_selected.connect(func(n: int) -> void:
			game.run.face[id] = n
			_show())
		_lists[id] = list
		row.add_child(list)
		row.add_child(_step(id, 1))
	return v

func _step(id: String, by: int) -> Button:
	var b: Button = ui.button(["<" if by < 0 else ">", func() -> void:
		game.run.face[id] = posmod(int(game.run.face.get(id, 0)) + by, game.faces[id].of.size())
		_show()])
	b.custom_minimum_size = Vector2(40, ROW)
	return b

static func _swatch(color: String, id: String) -> Texture2D:
	var i := Image.create(22, 22, false, Image.FORMAT_RGBA8)
	i.fill(Color("20140c"))
	if color != "":
		i.fill_rect(Rect2i(2, 2, 18, 18), Color("5a7a34") if id == "skin" and color == "ffffff" else Color(color))
	return ImageTexture.create_from_image(i)

func _show() -> void:
	game.sound.play("pick")
	game._dress()
	for f in _faces:
		f.face(game.face())
	_tell()

func _tell() -> void:
	for id: String in _lists:
		(_lists[id] as OptionButton).select(int(game.run.face.get(id, 0)) % game.faces[id].of.size())

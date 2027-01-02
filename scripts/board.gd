class_name Board
extends Control
## A page of tiles. Every tile has its own place and keeps its size, whatever it has to say;
## what cannot be used stays where it is and says why. The way on is always the big button at the bottom right.

const TILE := Vector2(292, 104)
const GAP := 12
const LEFT := 38
const LOW := 610.0         # the big button begins below this

var ui: Screen
var go: Button
var tiles := {}            # id: its button
var _page := Control.new()
var _high := TILE.y
var _keys := {}            # what to press: its tile

## rows: [[head, [{id, icon, name, says, go, off, mark, key}]]], four to a row at most
func open(screen: Screen, title: String, line: String, purse: Array, rows: Array, on: Dictionary, aside := []) -> void:
	ui = screen
	ui.close()
	ui.board = self
	ui.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := Backdrop.new()
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_page.size = Vector2(1280, 720)   # the same page on every shape of screen, in the middle
	add_child(_page)
	_page.set_anchors_and_offsets_preset(PRESET_CENTER, PRESET_MODE_KEEP_SIZE)
	_text(_page, title, 40, "e6b45c", Rect2(LEFT, 14, 760, 52))
	_text(_page, line, 18, "c8b898", Rect2(LEFT, 62, 1204, 26))
	var has := ui.wealth(purse)
	_page.add_child(has)
	has.set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	has.grow_horizontal = GROW_DIRECTION_BEGIN
	has.position += Vector2(-LEFT, 24)
	var y := 100.0
	var lines := 0
	for r: Array in rows:
		lines += ceili(r[1].size() / 4.0)
	var full := lines > 3      # a house with more than four rooms: everything a little closer together
	var head := 27.0 if full else 32.0
	var after := 2.0 if full else 8.0
	_high = minf(TILE.y, (LOW - y - rows.size() * head - (rows.size() - 1) * after + GAP) / maxi(1, lines) - GAP)
	for r: Array in rows:
		_text(_page, r[0], 21, "e6b45c", Rect2(LEFT, y, 1204, 28))
		y += head
		for i in r[1].size():
			_tile(r[1][i], Vector2(LEFT + (i % 4) * (TILE.x + GAP), y + (i / 4) * (_high + GAP)))
		y += ceilf(r[1].size() / 4.0) * (_high + GAP) + after
	for i in aside.size():
		var b := ui.button(aside[i])
		b.custom_minimum_size = Vector2(190, 48)
		_page.add_child(b)
		b.position = Vector2(LEFT + i * 204, 642)
	go = Button.new()
	go.disabled = on.get("off", false)
	go.position = Vector2(1280 - LEFT - 390, 616)
	go.size = Vector2(390, 78)
	for look: Array in [["normal", "3c5a22"], ["hover", "4f7a2c"], ["focus", "4f7a2c"], ["pressed", "2c4418"], ["disabled", "2a2420"]]:
		go.add_theme_stylebox_override(look[0], ui._style(look[1], "5a4a38" if look[0] == "disabled" else "e6b45c", 10, 3))
	_page.add_child(go)
	var arrow := Polygon2D.new()
	arrow.polygon = PackedVector2Array([Vector2(24, 18), Vector2(64, 39), Vector2(24, 60)])
	arrow.color = Color("6a5a48") if go.disabled else Color("ffe08a")
	go.add_child(arrow)
	_text(go, on.name, 25, "a89878" if go.disabled else "fff2d8", Rect2(84, 9, 296, 34))
	_text(go, on.get("says", ""), 16, "a89878" if go.disabled else "d8e8b8", Rect2(84, 43, 296, 26))
	go.pressed.connect(func() -> void:
		ui.close()
		on.go.call())
	var first: Array = tiles.values().filter(func(b: Button) -> bool: return not b.disabled)
	(first[0] if go.disabled and not first.is_empty() else go).grab_focus()

func _text(to: Control, text: String, size_: int, color: String, where: Rect2) -> Label:
	var l := Label.new()
	l.text = text
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", Color(color))
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	to.add_child(l)
	l.position = where.position
	l.size = where.size
	return l

func _tile(t: Dictionary, where: Vector2) -> void:
	var off: bool = t.get("off", false)
	var mark: bool = t.get("mark", false) and not off
	var b := Button.new()
	b.disabled = off
	b.position = where
	b.size = Vector2(TILE.x, _high)
	b.clip_contents = true
	b.add_theme_stylebox_override("normal", ui._style("33231a", "e6b45c" if mark else "6a4a26", 8, 3 if mark else 2))
	b.add_theme_stylebox_override("hover", ui._style("4a3324", "e6b45c", 8, 3))
	b.add_theme_stylebox_override("focus", ui._style("4a332480", "fff2d8", 8, 3))
	b.add_theme_stylebox_override("pressed", ui._style("241811", "e6b45c", 8, 3))
	b.add_theme_stylebox_override("disabled", ui._style("1c1512", "3a2c20", 8, 2))
	_page.add_child(b)
	var pic := TextureRect.new()
	pic.texture = load("res://textures/%s.png" % t.icon)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = MOUSE_FILTER_IGNORE
	pic.modulate.a = 0.35 if off else 1.0
	b.add_child(pic)
	pic.position = Vector2(10, 12)
	pic.size = Vector2(52, 52)
	_text(b, t.name, 19, "a89878" if off else "fff2d8", Rect2(72, 8, TILE.x - 80, 28))
	var says := _text(b, t.says, 15, "a8d878" if mark else "a89878" if off else "d8c8a8", Rect2(72, 36, TILE.x - 82, _high - 38))
	says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	says.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	says.add_theme_constant_override("line_spacing", -2)
	b.pressed.connect(func() -> void:
		ui.close()
		t.go.call())
	tiles[t.id] = b
	if t.has("key"):
		_keys[t.key] = b

func _unhandled_input(event: InputEvent) -> void:
	for k: String in _keys:
		if event.is_action_pressed(k) and not _keys[k].disabled:
			get_viewport().set_input_as_handled()
			_keys[k].pressed.emit()
			return

class_name Screen
extends CanvasLayer
## Everything drawn flat: speech, tools, prompts, cards, the pause menu.

signal pause_asked
signal tool_clicked(index: int)

var speech := Label.new()
var prompt := Label.new()
var till := Label.new()
var _tools := HBoxContainer.new()
var _shade := ColorRect.new()
var _title := Label.new()
var _body := Label.new()
var _buttons := HFlowContainer.new()
var _extra := VBoxContainer.new()
var _panel := PanelContainer.new()
var _serif := SystemFont.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_serif.font_names = PackedStringArray(["Georgia", "DejaVu Serif", "serif"])
	_hud(speech, 27)
	speech.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	speech.offset_left = 150
	speech.offset_right = -150
	speech.offset_top = 56
	_hud(prompt, 23)
	prompt.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	prompt.offset_bottom = -88
	_hud(till, 23)
	till.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	till.offset_top = 8
	till.offset_bottom = -680
	var strip := StyleBoxFlat.new()
	strip.bg_color = Color(0.04, 0.03, 0.04, 0.6)
	till.add_theme_stylebox_override("normal", strip)
	till.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	till.offset_bottom = 42
	_tools.alignment = BoxContainer.ALIGNMENT_CENTER
	_tools.add_theme_constant_override("separation", 14)
	_tools.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tools)
	_tools.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_tools.offset_top = -74
	_tools.offset_bottom = -14
	add_child(_menu)
	_menu.hide()
	_shade.color = Color(0.03, 0.02, 0.03, 0.8)
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centre := CenterContainer.new()
	_shade.add_child(centre)
	centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centre.add_child(_panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 14)
	_panel.add_child(rows)
	for l: Label in [_title, _body]:
		l.add_theme_font_override("font", _serif)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 820
		rows.add_child(l)
	_title.add_theme_font_size_override("font_size", 42)
	rows.add_child(_extra)
	_buttons.alignment = FlowContainer.ALIGNMENT_CENTER
	_buttons.add_theme_constant_override("h_separation", 12)
	_buttons.add_theme_constant_override("v_separation", 10)
	rows.add_child(_buttons)
	_shade.hide()

func corner(text: String) -> void:
	var l := Label.new()
	_hud(l, 20)
	l.text = text
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.offset_right = -18
	l.offset_top = 14

func _hud(l: Label, size: int) -> void:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _style(bg: String, edge: String, pad: int, wide: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(bg)
	s.border_color = Color(edge)
	s.set_border_width_all(wide)
	s.set_corner_radius_all(4)
	s.content_margin_left = pad * 1.6
	s.content_margin_right = pad * 1.6
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	return s

## A small menu beside something in the world. The game goes on.
var _menu := PanelContainer.new()

func menu(at: Vector2, title: String, buttons: Array) -> void:
	for c in _menu.get_children():
		_menu.remove_child(c)
		c.queue_free()
	var rows := VBoxContainer.new()
	_menu.add_child(rows)
	var head := Label.new()
	head.text = title
	head.add_theme_font_override("font", _serif)
	head.add_theme_font_size_override("font_size", 19)
	head.add_theme_color_override("font_color", Color("e0b868"))
	rows.add_child(head)
	for b in buttons:
		var button := Button.new()
		button.text = b[0]
		button.disabled = b.size() > 2 and b[2]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 16)
		for k in [["normal", "2a1f18"], ["hover", "5a3a20"], ["pressed", "3a2414"], ["disabled", "1c1815"]]:
			button.add_theme_stylebox_override(k[0], _style(k[1], "4a3624", 4, 1))
		button.pressed.connect(b[1])
		rows.add_child(button)
	_menu.add_theme_stylebox_override("panel", _style("14100ef0", "6a4c2c", 8, 2))
	_menu.show()
	_menu.reset_size()
	var room := get_viewport().get_visible_rect().size - _menu.size
	_menu.position = (at + Vector2(24, -40)).clamp(Vector2(8, 50), room - Vector2(8, 90))

func menu_open() -> bool:
	return _menu.visible

func close_menu() -> void:
	_menu.hide()

## Buttons are [text, action] or [text, action, disabled].
func card(title: String, body: String, buttons: Array, paper := false, extra: Array = []) -> void:
	var ink := Color("241a10") if paper else Color("f2e6cc")
	_panel.add_theme_stylebox_override("panel", _style("e9dcb8" if paper else "1c1614", "8a7448" if paper else "b07a48", 24, 3))
	_title.text = title
	_body.text = body
	_body.add_theme_font_size_override("font_size", 18 if body.length() > 650 else 22)
	for l: Label in [_title, _body]:
		l.add_theme_color_override("font_color", ink)
	for box in [_buttons, _extra]:
		for old in box.get_children():
			box.remove_child(old)
			old.queue_free()
	for e in extra:
		_extra.add_child(e)
	for b in buttons:
		var button := Button.new()
		button.text = b[0]
		button.disabled = b.size() > 2 and b[2]
		button.add_theme_font_size_override("font_size", 20)
		button.add_theme_color_override("font_color", Color("fff2d8"))
		button.add_theme_color_override("font_focus_color", Color("fff2d8"))
		button.add_theme_color_override("font_hover_color", Color("fff2d8"))
		button.add_theme_color_override("font_disabled_color", Color("a89878"))
		button.add_theme_stylebox_override("normal", _style("5d4026", "3a2814", 9, 2))
		button.add_theme_stylebox_override("hover", _style("7a5632", "3a2814", 9, 2))
		button.add_theme_stylebox_override("pressed", _style("4a321c", "3a2814", 9, 2))
		button.add_theme_stylebox_override("disabled", _style("4a4238", "3a342c", 9, 2))
		button.add_theme_stylebox_override("focus", _style("00000000", "f2c75c", 9, 3))
		button.pressed.connect(func() -> void:
			if Time.get_ticks_msec() >= _open_at:
				b[1].call())
		_buttons.add_child(button)
	# Somebody still swinging the pan must not click the story away.
	_open_at = Time.get_ticks_msec() + (900 if paper else 200)
	_shade.show()
	_buttons.get_child(0).grab_focus()

func close() -> void:
	_shade.hide()

func card_open() -> bool:
	return _shade.visible

func slider(text: String, value: float, changed: Callable) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var l := Label.new()
	l.text = text
	l.custom_minimum_size.x = 180
	l.add_theme_font_size_override("font_size", 20)
	var s := HSlider.new()
	s.custom_minimum_size = Vector2(320, 30)
	s.min_value = 0.0
	s.max_value = 2.0
	s.step = 0.05
	s.value = value
	s.value_changed.connect(changed)
	row.add_child(l)
	row.add_child(s)
	return row

## Tool buttons along the bottom: [key, name, cost, can pay, chosen].
var _tools_now := []
var _open_at := 0       # a card takes no answer before this moment

func tools(list: Array) -> void:
	if list == _tools_now:
		return
	_tools_now = list
	while _tools.get_child_count() > list.size():
		var old := _tools.get_child(-1)
		_tools.remove_child(old)
		old.queue_free()
	while _tools.get_child_count() < list.size():
		var l := Label.new()
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 15)
		l.add_theme_color_override("font_color", Color("e8d2a0"))
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		var i := _tools.get_child_count()
		l.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				tool_clicked.emit(i))
		_tools.add_child(l)
	_tools.visible = not list.is_empty()
	for i in list.size():
		var t: Array = list[i]
		var l: Label = _tools.get_child(i)
		l.text = "%s  %s\n%s" % [t[0], t[1], t[2]]
		l.modulate.a = 1.0 if t[3] else 0.5
		l.add_theme_stylebox_override("normal", _style("4a3018" if t[4] else "191310", "e0a040" if t[4] else "6a4c2c", 7, 3 if t[4] else 2))

func _input(event: InputEvent) -> void:
	if card_open() and event.is_action_pressed("accept"):
		var f := get_viewport().gui_get_focus_owner()
		if f is Button and not f.disabled:
			get_viewport().set_input_as_handled()
			f.pressed.emit()
	elif event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		pause_asked.emit()

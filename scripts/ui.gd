class_name Screen
extends CanvasLayer
## Everything drawn flat: speech, tickets, prompts, cards, the paper, the pause menu.

signal pause_asked

var speech := Label.new()
var prompt := Label.new()
var till := Label.new()
var dot := Label.new()
var _tickets := HBoxContainer.new()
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
	_hud(dot, 22)
	dot.text = "·"
	_hud(speech, 27)
	speech.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	speech.offset_left = 150
	speech.offset_right = -150
	speech.offset_top = 92
	_hud(prompt, 23)
	prompt.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	prompt.offset_bottom = -40
	_hud(till, 23)
	till.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	till.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	till.offset_right = -24
	till.offset_bottom = -18
	_tickets.alignment = BoxContainer.ALIGNMENT_CENTER
	_tickets.add_theme_constant_override("separation", 14)
	_tickets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tickets)
	_tickets.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_tickets.offset_top = 12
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
		button.pressed.connect(b[1])
		_buttons.add_child(button)
	_shade.show()
	_buttons.get_child(0).grab_focus()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func close() -> void:
	_shade.hide()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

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

func tickets(list: Array) -> void:
	while _tickets.get_child_count() > list.size():
		var old := _tickets.get_child(-1)
		_tickets.remove_child(old)
		old.queue_free()
	while _tickets.get_child_count() < list.size():
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", _style("e9dcb8", "8a7448", 6, 2))
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var v := VBoxContainer.new()
		p.add_child(v)
		var l := Label.new()
		l.add_theme_color_override("font_color", Color("241a10"))
		l.add_theme_font_size_override("font_size", 16)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		var b := ProgressBar.new()
		b.show_percentage = false
		b.custom_minimum_size = Vector2(230, 8)
		b.add_theme_stylebox_override("background", _style("b8a880", "b8a880", 0, 0))
		v.add_child(b)
		_tickets.add_child(p)
	for i in list.size():
		var who: Customer = list[i]
		var v := _tickets.get_child(i).get_child(0)
		v.get_child(0).text = "%s\n%s" % [who.data.name, who.data.short]
		var part := clampf(who.patience / who.patience_full, 0.0, 1.0)
		v.get_child(1).value = part * 100.0
		v.get_child(1).add_theme_stylebox_override("fill", _style("4a8a3c" if part > 0.5 else ("c88a20" if part > 0.22 else "c03828"), "00000000", 0, 0))

func _input(event: InputEvent) -> void:
	if card_open() and event.is_action_pressed("use"):
		var f := get_viewport().gui_get_focus_owner()
		if f is Button and not f.disabled:
			get_viewport().set_input_as_handled()
			f.pressed.emit()
	elif event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		pause_asked.emit()

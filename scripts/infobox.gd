class_name InfoBox
extends PanelContainer
## All that explains something while he plays, in one place: dark glass at the lower right, above the traps.
## It is locked there. With the lock open it can be pulled anywhere, and it stays where it was put.

signal moved(at: Vector2)     # the new place, as a part of the screen
signal locked(on: bool)

const WIDE := 400.0
const EDGE := Vector2(10, 100)   # from the right, and from below: just over the traps
var lock := true
var _place := Vector2(-1, -1)    # where he put it; below 0: where it belongs
var _head := Label.new()
var _body := Label.new()
var _bolt := Button.new()
var _home := Button.new()
var _held := false
var _grip := Vector2.ZERO
var _now := ""

func _ready() -> void:
	var glass := StyleBoxFlat.new()
	glass.bg_color = Color(0.045, 0.03, 0.025, 0.66)
	glass.border_color = Color(0.78, 0.6, 0.3, 0.55)
	glass.set_border_width_all(1)
	glass.set_corner_radius_all(6)
	glass.content_margin_left = 12
	glass.content_margin_right = 8
	glass.content_margin_top = 6
	glass.content_margin_bottom = 8
	add_theme_stylebox_override("panel", glass)
	custom_minimum_size.x = WIDE
	var all := VBoxContainer.new()
	all.mouse_filter = MOUSE_FILTER_IGNORE
	all.add_theme_constant_override("separation", 2)
	add_child(all)
	var top := HBoxContainer.new()
	top.mouse_filter = MOUSE_FILTER_IGNORE
	all.add_child(top)
	_head.size_flags_horizontal = SIZE_EXPAND_FILL
	_head.add_theme_font_size_override("font_size", 21)
	_head.add_theme_color_override("font_color", Color("f0c868"))
	_head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top.add_child(_head)
	for b: Button in [_home, _bolt]:
		b.flat = true
		b.focus_mode = FOCUS_NONE
		b.custom_minimum_size = Vector2(26, 26)
		b.size_flags_vertical = SIZE_SHRINK_BEGIN
		top.add_child(b)
	_home.tooltip_text = "Put it back"
	_home.pressed.connect(func() -> void:
		put(Vector2(-1, -1))
		moved.emit(_place))
	_home.draw.connect(func() -> void:   # a small arrow into the corner
		var c := Color("c8b48c")
		_home.draw_line(Vector2(7, 7), Vector2(18, 18), c, 2.0)
		_home.draw_polyline(PackedVector2Array([Vector2(18, 10), Vector2(18, 18), Vector2(10, 18)]), c, 2.0))
	_bolt.pressed.connect(func() -> void:
		set_lock(not lock)
		locked.emit(lock))
	_bolt.draw.connect(func() -> void:   # a padlock, shut or open
		var c := Color("c8b48c") if lock else Color("ffd860")
		_bolt.draw_rect(Rect2(7, 12, 13, 10), c)
		_bolt.draw_arc(Vector2(13.5 if lock else 18.5, 11), 4.5, PI, TAU, 10, c, 2.0))
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.add_theme_font_size_override("font_size", 17)
	_body.add_theme_color_override("font_color", Color("e6dcc6"))
	all.add_child(_body)
	get_viewport().size_changed.connect(_settle)
	minimum_size_changed.connect(_settle)
	set_lock(true)
	hide()

func set_lock(on: bool) -> void:
	lock = on
	_held = false
	mouse_filter = MOUSE_FILTER_IGNORE if on else MOUSE_FILTER_STOP   # locked, a click goes through it to the floor
	_bolt.tooltip_text = "Locked. Click to move this box" if on else "Pull the box where you want it, then click here"
	_home.visible = not on
	_bolt.queue_redraw()

func put(at: Vector2) -> void:
	_place = at
	_settle()

## The first line is the head.
func tell(text: String) -> void:
	if text == _now:
		return
	_now = text
	visible = text != ""
	_head.text = text.get_slice("\n", 0)
	_body.text = text.substr(_head.text.length() + 1)
	_body.visible = _body.text != ""
	reset_size()
	_settle()

func text() -> String:
	return _now

func _settle() -> void:
	if not is_inside_tree():
		return
	var room := get_viewport_rect().size
	size = get_combined_minimum_size()
	if _place.x < 0.0:
		position = room - size - EDGE
	else:   # held by its lower right corner, so that it grows upwards
		position = (_place * room - size).clamp(Vector2(0, 42), room - size)

func _gui_input(event: InputEvent) -> void:
	if lock:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_held = event.pressed
		_grip = event.position
		if not _held:
			moved.emit(_place)
		accept_event()
	elif event is InputEventMouseMotion and _held:
		_place = (position + event.position - _grip + size) / get_viewport_rect().size
		_settle()
		accept_event()

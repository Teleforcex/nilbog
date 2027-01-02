class_name Hotkeys
extends Control
## What he can do and which key does it, small, along the left wall. Dark while it rests, with the seconds left.

const SIDE := 40.0
const GAP := 5.0
var _list: Array = []
var _pics := {}
var _due := 0               # points he has not spent yet
var _beat := 0.0
var _sign := Button.new()

signal wanted

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sign.flat = true
	_sign.focus_mode = Control.FOCUS_NONE
	_sign.position = Vector2(SIDE + 24, -14)
	_sign.size = Vector2(196, 66)
	_sign.set_meta("info", "Level up\nPoints to spend. Press C, or click")
	_sign.pressed.connect(func() -> void: wanted.emit())
	_sign.hide()
	add_child(_sign)

## Beside the C: big, golden, and it flashes until they are spent.
func due(points: int) -> void:
	if points != _due:
		_due = points
		_sign.visible = points > 0
		queue_redraw()

func _process(delta: float) -> void:
	if _due > 0 and is_visible_in_tree():
		_beat += delta
		queue_redraw()

func _draw_sign(font: Font) -> void:
	var lit := 0.5 + 0.5 * sin(_beat * 6.0)
	var gold := Color("c88a18").lerp(Color("fff0a0"), lit)
	var mid := Vector2(SIDE + 54, SIDE * 0.5)
	for i in 3:
		draw_circle(mid, 34.0 - i * 5.0 + lit * 5.0, Color(1.0, 0.7, 0.15, 0.1 + 0.08 * lit))
	var star := PackedVector2Array()
	for i in 10:
		star.append(mid + Vector2(0, -(26.0 + 3.0 * lit) if i % 2 == 0 else -12.0).rotated(i * PI / 5.0))
	draw_colored_polygon(star, gold)
	star.append(star[0])
	draw_polyline(star, Color("5a3408"), 2.0, true)
	draw_string_outline(font, mid + Vector2(-20, 7), str(_due), HORIZONTAL_ALIGNMENT_CENTER, 40, 19, 5, Color("3a1c04"))
	draw_string(font, mid + Vector2(-20, 7), str(_due), HORIZONTAL_ALIGNMENT_CENTER, 40, 19, Color.WHITE)
	var at := mid + Vector2(34, 1)
	draw_string_outline(font, at, "LEVEL UP!", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, 9, Color("2a1404"))
	draw_string(font, at, "LEVEL UP!", HORIZONTAL_ALIGNMENT_LEFT, -1, 25, gold)
	draw_string_outline(font, at + Vector2(1, 19), "Press C", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, Color.BLACK)
	draw_string(font, at + Vector2(1, 19), "Press C", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("f2e6cc"))

## [[picture, key, what it does, seconds left, seconds in all, can he], ...]
func show_list(list: Array) -> void:
	if str(list) == str(_list):
		return
	if list.size() != _list.size():
		for c in get_children():
			if c != _sign:
				c.queue_free()
		for i in list.size():   # a quiet square that says what it is when pointed at
			var tip := Control.new()
			tip.position = Vector2(0, i * (SIDE + GAP))
			tip.size = Vector2(SIDE, SIDE)
			tip.mouse_filter = Control.MOUSE_FILTER_PASS
			add_child(tip)
	_list = list.duplicate(true)
	var n := 0
	for c in get_children():
		if c != _sign and not c.is_queued_for_deletion():
			c.set_meta("info", "%s   (%s)" % [_list[n][2], _list[n][1]])
			n += 1
	queue_redraw()

func _draw() -> void:
	var font := get_theme_default_font()
	if _due > 0:
		_draw_sign(font)
	for i in _list.size():
		var it: Array = _list[i]
		if not _pics.has(it[0]):
			_pics[it[0]] = load("res://textures/things/%s.png" % it[0])
		var box := Rect2(0, i * (SIDE + GAP), SIDE, SIDE)
		var ready_: bool = it[3] <= 0.0 and it[5]
		draw_rect(box, Color(0.05, 0.035, 0.03, 0.72))
		draw_texture_rect(_pics[it[0]], box.grow(-4), false, Color.WHITE if ready_ else Color(0.45, 0.45, 0.5, 0.8))
		if it[3] > 0.0 and it[4] > 0.0:
			var left := clampf(it[3] / it[4], 0.0, 1.0) * SIDE
			draw_rect(Rect2(box.position + Vector2(0, SIDE - left), Vector2(SIDE, left)), Color(0, 0, 0, 0.5))
			draw_string_outline(font, box.position + Vector2(0, 27), str(ceili(it[3])), HORIZONTAL_ALIGNMENT_CENTER, SIDE, 19, 6, Color.BLACK)
			draw_string(font, box.position + Vector2(0, 27), str(ceili(it[3])), HORIZONTAL_ALIGNMENT_CENTER, SIDE, 19)
		draw_rect(box, Color("c89a4c") if ready_ else Color("4a3826"), false, 1.5)
		var at := box.position + Vector2(SIDE + 5, 26)
		draw_string_outline(font, at, it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, 6, Color.BLACK)
		draw_string(font, at, it[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("f2e6cc") if ready_ else Color("8a7c68"))

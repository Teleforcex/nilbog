class_name Hotkeys
extends Control
## What he can do and which key does it, small, along the left wall. Dark while it rests, with the seconds left.

const SIDE := 40.0
const GAP := 5.0
var _list: Array = []
var _pics := {}

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## [[picture, key, what it does, seconds left, seconds in all, can he], ...]
func show_list(list: Array) -> void:
	if str(list) == str(_list):
		return
	if list.size() != _list.size():
		for c in get_children():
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
		if not c.is_queued_for_deletion():
			c.tooltip_text = _list[n][2]
			n += 1
	queue_redraw()

func _draw() -> void:
	var font := get_theme_default_font()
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

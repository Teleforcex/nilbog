class_name Portrait
extends Control
## Nilbog's picture beside his health: his own face and what he wears, painted. Drawn anew only when one of them changes.

const SIZE := Vector2(96, 116)
const EDGE := 7.0
var him: Figure
var _eye: Camera3D
var _view := SubViewport.new()
var _paint := ShaderMaterial.new()
var _was := 1.0        # his health, last time
var _of := ""          # what he looked like, last time

func _ready() -> void:
	custom_minimum_size = SIZE
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.size = Vector2i((SIZE - Vector2.ONE * EDGE * 2.0) * 2.0)
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	for l in [[Vector3(-0.5, 0.9, 0), "ffd09a", 2.0], [Vector3(-0.2, -2.3, 0), "ff8a3c", 1.3], [Vector3(-0.1, -0.5, 0), "6a80c0", 0.25]]:
		var light := DirectionalLight3D.new()
		light.rotation = l[0]
		light.light_color = Color(l[1])
		light.light_energy = l[2]
		_view.add_child(light)
	var c := Camera3D.new()
	c.position = Vector3(0.0, 0.84, 2.6)
	c.rotation.x = -0.03
	c.fov = 19.5
	_view.add_child(c)
	_eye = c
	_paint.shader = preload("res://shaders/painted.gdshader")
	var t := TextureRect.new()
	t.texture = _view.get_texture()
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.position = Vector2.ONE * EDGE
	t.size = SIZE - Vector2.ONE * EDGE * 2.0
	t.material = _paint
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.show_behind_parent = true
	add_child(t)

## Sits for a new picture. The same looks twice: the old one still does.
func sit(wears: Array, face: Dictionary) -> void:
	var of := str(wears, face)
	if of == _of:
		return
	_of = of
	if him:
		him.queue_free()
	him = Figure.new()
	_view.add_child(him)
	him.build({"figure": "goblin", "height": 1.02, "tool": "pan"})
	him.outfit(wears)
	him.face(face)
	him._pan.hide()
	him.rotation.y = 0.12
	for i in 12:   # past the blink between two poses, and then he holds still
		him._anim.advance(0.05)
		him._process(0.05)
	_eye.position = him._limbs.at(him._limbs.head) * Vector3(1, 1, 0) + Vector3(0.03, 0.165, 2.6)
	him.process_mode = Node.PROCESS_MODE_DISABLED
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE

## How he is: 1 well, 0 on the floor.
func mood(part: float) -> void:
	if is_equal_approx(part, _was):
		return
	if part < _was - 0.01 and is_inside_tree():
		_paint.set_shader_parameter("struck", 1.0)
		create_tween().tween_property(_paint, "shader_parameter/struck", 0.0, 0.35)
	_was = part
	_paint.set_shader_parameter("hurt", clampf(1.0 - part / 0.6, 0.0, 1.0))
	_paint.set_shader_parameter("out_cold", 1.0 if part <= 0.0 else 0.0)

## The frame: old gold round dark iron, a knob at each corner, a little heart below.
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, SIZE)
	for i in 9:
		var k := absf(i - 4.0) / 4.0
		var gold := Color("c89a4a").lerp(Color("3a2510"), k * k)
		draw_rect(r.grow(-i * 1.0 - 0.5), gold, false, 1.0)
	draw_rect(r.grow(-EDGE), Color(0, 0, 0, 0.75), false, 2.0)
	for c: Vector2 in [Vector2(5, 5), Vector2(SIZE.x - 5, 5), Vector2(5, SIZE.y - 5), SIZE - Vector2(5, 5)]:
		draw_circle(c, 8.0, Color("2a1a0c"), true, -1.0, true)
		draw_circle(c, 6.5, Color("a87a34"), true, -1.0, true)
		draw_circle(c - Vector2(1.5, 1.5), 3.0, Color("f0cf86"), true, -1.0, true)
	var h := Vector2(SIZE.x / 2.0, SIZE.y - 5.0)
	draw_circle(h, 10.0, Color("2a1a0c"), true, -1.0, true)
	draw_circle(h, 8.5, Color("a87a34"), true, -1.0, true)
	for x: float in [-2.4, 2.4]:
		draw_circle(h + Vector2(x, -1.6), 2.9, Color("c01810"), true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([h + Vector2(-5.0, -0.4), h + Vector2(5.0, -0.4), h + Vector2(0, 5.4)]), Color("c01810"))

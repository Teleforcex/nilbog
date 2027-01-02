class_name Bawk
extends Control
## The first level: Henrietta fills the screen and says so.

signal go_on

var words := ""
var points := [1, 2]        # for skills, for stats
var _hen := Hen.new()
var _ready_at := 0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color("140d0a")
	add_child(shade)
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var window := SubViewport.new()
	window.size = Vector2i(700, 720)
	window.own_world_3d = true
	window.transparent_bg = true
	window.msaa_3d = Viewport.MSAA_2X
	add_child(window)
	var see := Camera3D.new()
	see.fov = 32
	window.add_child(see)
	see.position = Vector3(0.0, 0.85, 2.0)
	see.look_at_from_position(see.position, Vector3(0, 0.55, 0))
	for l: Array in [[Vector3(-0.5, 0.5, 0), "ffe0b0", 1.3], [Vector3(-0.3, -2.3, 0), "ff9040", 1.0]]:
		var light := DirectionalLight3D.new()
		light.rotation = l[0]
		light.light_color = Color(l[1])
		light.light_energy = l[2]
		window.add_child(light)
	window.add_child(_hen)
	_hen.rotation.y = 0.35
	_hen.fuss(2.6)
	_hen.talk(5.0)
	var picture := TextureRect.new()
	picture.texture = window.get_texture()
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(picture)
	picture.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	picture.anchor_right = 0.5
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	add_child(box)
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box.anchor_left = 0.49
	box.anchor_right = 0.97
	var ui: Screen = get_parent()
	for t: Array in [["You levelled up!", 68, "ffd060"], ["“%s”" % words, 31, "f2e6cc"],
			["%d skill point: a better pan, better rocks, or magic." % points[0] if points[0] == 1 else "%d skill points: a better pan, better rocks, or magic." % points[0], 23, "90e070"],
			["%d stat points: stronger, tougher, quicker." % points[1], 23, "90e070"],
			["You get both again with every level. From now on a golden star beside the C tells you.", 19, "b8a684"]]:
		var l := Label.new()
		l.text = t[0]
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", t[1])
		l.add_theme_color_override("font_color", Color(t[2]))
		if t[1] == 68:
			ui.old_letters(l)
		box.add_child(l)
	var b: Button = ui.button(["Spend them", func() -> void:
		if Time.get_ticks_msec() > _ready_at:   # somebody still swinging the pan must not click it away
			go_on.emit()])
	b.size_flags_horizontal = SIZE_SHRINK_BEGIN
	box.add_child(b)
	_ready_at = Time.get_ticks_msec() + 600
	b.grab_focus.call_deferred()

class_name Tavern
extends Control
## The Bent Copper, where they meet before they come. A small room of its own, so that nothing in it can trouble the house.

signal over

const SEATS := {"d": Vector3(-1.45, 0, -0.35), "e": Vector3(-0.5, 0, -1.05), "h": Vector3(0.52, 0.34, -1.0), "g": Vector3(1.5, 0, -0.3)}
const EYE := Vector3(0, 2.15, 4.1)

static var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/tavern.json"))

var game: Node
var night := 0                 # as people count: the first is 1
var line := -1
var _left := 0.0
var _room := Node3D.new()
var _cam := Camera3D.new()
var _fire := OmniLight3D.new()
var _spot := SpotLight3D.new()
var _dolls := {}
var _names := {}
var _casts := {}
var _words := Label.new()
var _aim := Vector3(0, 1.15, -0.6)
var _time := 0.0
var _open_at := 0

static func open_on(n: int) -> bool:
	return data.nights.has(str(n))

## Who takes the fourth chair: whoever tonight is about.
static func guest(n: int, featured: Dictionary) -> Dictionary:
	return data.guests.get(str(n), featured)

func open(main: Node, n: int) -> void:
	game = main
	night = n
	_open_at = Time.get_ticks_msec() + 350
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var box := SubViewportContainer.new()
	box.stretch = true
	box.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(box)
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_2X
	box.add_child(view)
	view.add_child(_room)
	get_viewport().disable_3d = true      # the house need not be drawn meanwhile
	tree_exiting.connect(func() -> void: get_viewport().disable_3d = false)
	_build()
	_people()
	_screen()
	_next()

func _put(shape: String, size_: Array, at: Array, color: String, glow := 0.0) -> MeshInstance3D:
	var p := Shapes.part({"shape": shape, "size": size_, "at": at, "color": color, "glow": glow})
	_room.add_child(p)
	return p

func _prop(what: String, at: Vector3, size_ := 1.0, turn := 0.0) -> void:
	var p := Shapes.prop(what)
	p.position = at
	p.scale = Vector3.ONE * size_
	p.rotation.y = turn
	_room.add_child(p)

func _build() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i in 22:       # boards: the floor, and the wall behind them
		var tone := Color("4a3220").darkened(dice.randf_range(0.0, 0.35)).to_html(false)
		_put("box", [0.38, 0.06, 9.0], [-4.2 + i * 0.4, -0.03, 0], tone)
		tone = Color("3c2a1c").darkened(dice.randf_range(0.0, 0.35)).to_html(false)
		_put("box", [0.385, 3.6, 0.08], [-4.2 + i * 0.4, 1.8, -3.0 + dice.randf() * 0.03], tone)
	for x: float in [-3.3, -1.1, 1.1, 3.3]:
		_put("box", [0.2, 3.6, 0.2], [x, 1.8, -2.88], "2a1c12")
	_put("box", [9.0, 0.24, 0.24], [0, 2.95, -2.86], "2a1c12")
	for x: float in [-2.2, 0.0, 2.2]:     # beams overhead
		_put("box", [0.2, 0.22, 7.0], [x, 3.25, 0], "241810")
	# the fireplace
	for i in 14:
		var side := -1.0 if i % 2 else 1.0
		_put("box", [0.34, 0.27, 0.5], [-2.6 + side * 0.66, 0.13 + (i / 2) * 0.27, -2.75], Color("6a625a").darkened(dice.randf_range(0.0, 0.4)).to_html(false))
	_put("box", [1.9, 0.26, 0.62], [-2.6, 2.0, -2.72], "4c4640")
	_put("box", [1.1, 1.8, 0.05], [-2.6, 0.95, -2.93], "0c0806")
	for i in 3:
		_put("cylinder", [0.14, 0.8, 0.14], [-2.72 + i * 0.12, 0.12 + 0.08 * (i % 2), -2.7], "2c1a10").rotation = Vector3(0, 0.4 * i, PI / 2)
	for i in 7:
		_put("cone", [0.2, dice.randf_range(0.3, 0.75), 0.16], [-2.86 + i * 0.09, 0.4, -2.68], ["ff8a20", "ffb840", "ff5a10"][i % 3], 0.9)
	# the bar on the other side: barrels and bottles
	for i in 3:
		var barrel := Vector3(2.35 + i * 0.68, 0.42, -2.45)
		_put("cylinder", [0.6, 0.84, 0.6], [barrel.x, barrel.y, barrel.z], "6a4426")
		for y: float in [0.18, 0.66]:
			_put("cylinder", [0.63, 0.06, 0.63], [barrel.x, y, barrel.z], "55585e")
	_put("box", [2.3, 0.07, 0.32], [2.9, 1.75, -2.8], "4a3018")
	for i in 9:
		_put("cylinder", [0.1, 0.26 + 0.05 * (i % 3), 0.1], [1.95 + i * 0.24, 1.93, -2.8], ["5a8a4a", "8a4a2a", "4a6a8a", "a08030"][i % 4], 0.12)
	_prop("cauldron", Vector3(-1.35, 0, -2.45), 0.8)
	# their table
	_put("cylinder", [2.1, 0.09, 2.1], [0, 0.84, 0], "5c3c20")
	_put("cylinder", [2.14, 0.05, 2.14], [0, 0.79, 0], "38240f")
	_put("cylinder", [0.3, 0.8, 0.3], [0, 0.4, 0], "38240f")
	_put("box", [0.56, 0.34, 0.5], [SEATS.h.x, 0.17, SEATS.h.z], "7a5630")     # what the smallest stands on
	for at: Vector3 in [Vector3(-0.72, 0.99, 0.1), Vector3(-0.3, 0.99, -0.55), Vector3(0.36, 0.99, -0.5), Vector3(0.74, 0.99, 0.12)]:
		_put("cylinder", [0.15, 0.2, 0.15], [at.x, at.y, at.z], "7a5a34")
		_put("cylinder", [0.165, 0.03, 0.165], [at.x, at.y - 0.05, at.z], "55585e")
		_put("sphere", [0.17, 0.08, 0.17], [at.x, at.y + 0.1, at.z], "f4ecd8")
		_put("box", [0.03, 0.12, 0.07], [at.x + 0.09, at.y, at.z], "55585e")
	_put("cylinder", [0.07, 0.16, 0.07], [0.02, 0.97, 0.3], "e8dcc0")
	_put("sphere", [0.05, 0.1, 0.05], [0.02, 1.1, 0.3], "ffc860", 3.0)
	if night > 2:    # the map has been bought
		var map := MeshInstance3D.new()
		var flat := PlaneMesh.new()
		flat.size = Vector2(0.72, 0.5)
		map.mesh = flat
		var paper := StandardMaterial3D.new()
		paper.albedo_texture = load("res://textures/parchment.png")
		map.material_override = paper
		map.position = Vector3(0.02, 0.892, -0.12)
		map.rotation.y = 0.2
		_room.add_child(map)
		_put("box", [0.07, 0.006, 0.07], [0.12, 0.897, -0.14], "a02818")
	# light: the fire, a candle, and a little of the night
	_light(_fire, Vector3(-2.5, 0.9, -2.0), "ff8c38", 3.4, 6.5)
	_light(OmniLight3D.new(), Vector3(0.02, 1.45, 0.45), "ffc070", 1.5, 3.6)
	_light(OmniLight3D.new(), Vector3(3.0, 2.4, -1.6), "ffb060", 1.1, 4.0)
	_spot.light_color = Color("ffe2b8")
	_spot.light_energy = 3.0
	_spot.spot_range = 7.0
	_spot.spot_angle = 17.0
	_spot.position = Vector3(0, 3.1, 2.4)
	_room.add_child(_spot)
	var air := WorldEnvironment.new()
	air.environment = Environment.new()
	air.environment.background_mode = Environment.BG_COLOR
	air.environment.background_color = Color("0c0806")
	air.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.environment.ambient_light_color = Color("8a6a54")
	air.environment.ambient_light_energy = 0.42
	air.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_room.add_child(air)
	_cam.fov = 42.0
	_cam.position = EYE
	_room.add_child(_cam)
	_cam.look_at_from_position(EYE, _aim)
	_cam.current = true

func _light(l: OmniLight3D, at: Vector3, color: String, strong: float, far: float) -> void:
	l.position = at
	l.light_color = Color(color)
	l.light_energy = strong
	l.omni_range = far
	_room.add_child(l)

func _people() -> void:
	for who: String in SEATS:
		var d: Dictionary = data.regulars[who] if who != "g" else guest(night, game.nights[night - 1].featured)
		var kind: Dictionary = game.of_race(d["class"], d.get("race", "")).duplicate()
		kind.outfit = d.get("outfit", 0)      # whoever has a name wears his own things
		_names[who] = d.name
		_casts[who] = d.get("voiced", kind.get("voiced", "man"))
		_dolls[who] = _somebody(kind, SEATS[who], atan2(-SEATS[who].x, 1.6 - SEATS[who].z))
	for p: Array in [[Vector3(-3.5, 0, -1.6), 0.9], [Vector3(2.5, 0, -1.75), 3.3], [Vector3(3.25, 0, -1.5), -1.3]]:   # people who live here
		_somebody({"figure": "villager" if p[1] > 0.0 else "woman", "height": 1.68, "tool": "none"}, p[0], p[1])

func _somebody(kind: Dictionary, at: Vector3, turn: float) -> Figure:
	var f := Figure.new()
	_room.add_child(f)
	f.build(kind)
	f.position = at
	f.rotation.y = turn
	return f

func _screen() -> void:
	for low: bool in [false, true]:
		var bar := ColorRect.new()
		bar.color = Color.BLACK
		bar.mouse_filter = MOUSE_FILTER_IGNORE
		add_child(bar)
		bar.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE if low else PRESET_TOP_WIDE)
		bar.offset_top = -116 if low else 0
		bar.offset_bottom = 0 if low else 64
	var title := Label.new()
	title.text = "%s, before night %d" % [data.name, night]
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("e6b45c"))
	game.ui.old_letters(title)
	title.position = Vector2(34, 12)
	add_child(title)
	_words.add_theme_font_size_override("font_size", 25)
	_words.add_theme_color_override("font_color", Color("f2e6cc"))
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_words)
	_words.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_words.offset_top = -112
	_words.offset_bottom = -6
	_words.offset_left = 190
	_words.offset_right = -190
	var skip: Button = game.ui.button(["Skip", done])
	add_child(skip)
	skip.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT)
	skip.position -= Vector2(122, 62)
	skip.focus_mode = FOCUS_NONE

func _next() -> void:
	line += 1
	var lines: Array = data.nights[str(night)]
	if line >= lines.size():
		done()
		return
	var who: String = lines[line][0]
	var text: String = lines[line][1]
	_words.text = "%s:  “%s”" % [_names[who], text]
	_left = maxf(clampf(text.length() * 0.07, 2.4, 6.0), game.sound.speak(text, 1.0, _casts[who]) + 0.5)
	var at: Vector3 = SEATS[who] + Vector3.UP * (_dolls[who] as Figure).tall * 0.8
	_aim = at.lerp(Vector3(0, 1.15, -0.6), 0.55)
	_spot.look_at(_room.to_global(at))
	(_dolls[who] as Figure).nod()

func done() -> void:
	if not is_queued_for_deletion():
		game.sound.hush()
		queue_free()
		over.emit()

func _process(delta: float) -> void:
	_time += delta
	_fire.light_energy = 3.2 + sin(_time * 11.0) * 0.25 + sin(_time * 17.3) * 0.3
	var to := EYE + Vector3(_aim.x * 0.5, 0, -0.9)
	_cam.position = _cam.position.lerp(to, 1.0 - exp(-delta * 0.9))
	var looks := _cam.position - _cam.basis.z * 4.5
	_cam.look_at(looks.lerp(_aim, 1.0 - exp(-delta * 1.6)))
	_left -= delta
	if _left <= 0.0:
		_next()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		done()
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_on()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_on()

## Somebody still clicking for other reasons must not click it away.
func _on() -> void:
	if Time.get_ticks_msec() > _open_at:
		_next()

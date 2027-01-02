class_name Screen
extends CanvasLayer
## Everything drawn flat: speech, tools, prompts, cards, the pause menu.

signal pause_asked
signal tool_clicked(id: String)

var over := ""          # the trap on the bar that the mouse is on

var speech := Label.new()
var info := InfoBox.new()     # all that explains something, in one place
var till := PanelContainer.new()      # the row on top: the night, what he owns, who is coming
var _tools := HBoxContainer.new()
var _shade := ColorRect.new()
var _title := Label.new()
var _body := Label.new()
var _buttons := HFlowContainer.new()
var _extra := VBoxContainer.new()
var _panel := PanelContainer.new()
const TITLES := preload("res://fonts/Hamlet-Cicero12.otf")
const FIGURES := preload("res://fonts/text.tres")
var _serif := FontVariation.new()   # old letters for titles; the other font has what these lack
var _boss := ProgressBar.new()
var _boss_name := Label.new()
var _centre := CenterContainer.new()
var _life := ProgressBar.new()
var portrait := Portrait.new()
var frames := Label.new()     # how many pictures a second, if he wants to know
var hotkeys := Hotkeys.new()
var _life_text := Label.new()
var _xp := ProgressBar.new()      # how far it is to the next level, right under his hit points
var _xp_text := Label.new()
var _pan := Label.new()
var version := Label.new()     # in the corner of the title

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_serif.base_font = TITLES
	_serif.fallbacks = [FIGURES]
	_hud(speech, 27)
	# A dark strip behind the words, so that a sign further back does not shine through
	var behind := Control.new()
	behind.show_behind_parent = true
	behind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	speech.add_child(behind)
	speech.draw.connect(behind.queue_redraw)
	behind.draw.connect(func() -> void:
		if speech.text != "":
			var wide := minf(speech.size.x, speech.get_theme_font("font").get_string_size(speech.text, HORIZONTAL_ALIGNMENT_LEFT, -1, speech.get_theme_font_size("font_size")).x + 40.0)
			var high: float = speech.get_line_height() * speech.get_line_count() + 6.0
			behind.draw_style_box(_style("0c0806e0", "0c080600", 0, 0), Rect2((speech.size.x - wide) / 2.0, 0.0, wide, high)))
	speech.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	speech.offset_left = 150
	speech.offset_right = -150
	speech.offset_top = 56
	_hud(version, 20)
	version.text = "Version " + str(ProjectSettings.get_setting("application/config/version"))
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	version.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	version.offset_right = -18
	version.offset_bottom = -12
	version.hide()
	add_child(info)
	var strip := StyleBoxFlat.new()
	strip.bg_color = Color(0.04, 0.03, 0.04, 0.6)
	till.add_theme_stylebox_override("panel", strip)
	till.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(till)
	till.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	till.offset_bottom = 42
	_tools.alignment = BoxContainer.ALIGNMENT_CENTER
	_tools.add_theme_constant_override("separation", 6)
	_tools.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_tools)
	_tools.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_tools.offset_top = -92
	_tools.offset_bottom = -8
	add_child(_menu)
	_menu.hide()
	_hud(_boss_name, 30)
	_boss_name.add_theme_font_override("font", _serif)
	_boss_name.add_theme_color_override("font_color", Color("f0c868"))
	_boss_name.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_boss_name.offset_top = 44
	add_child(_boss)
	_boss.show_percentage = false
	_boss.max_value = 1.0
	_boss.step = 0.0
	_boss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_boss.offset_left = -260
	_boss.offset_right = 260
	_boss.offset_top = 84
	_boss.offset_bottom = 101
	_boss.add_theme_stylebox_override("background", _style("180808", "8a6430", 1, 2))
	_boss.add_theme_stylebox_override("fill", _style("a01414", "d04a28", 1, 1))
	boss("", 0.0)
	add_child(_life)
	_life.show_percentage = false
	_life.step = 0.0
	_life.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_life.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_life.offset_left = 138
	_life.offset_right = 376
	_life.offset_top = -156
	_life.offset_bottom = -128
	_life.add_theme_stylebox_override("background", _style("180808", "8a6430", 1, 2))
	_life.add_theme_stylebox_override("fill", _style("b01818", "e05038", 1, 1))
	_life.add_child(_life_text)
	add_child(_xp)
	_xp.show_percentage = false
	_xp.step = 0.0
	_xp.max_value = 1.0
	_xp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_xp.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_xp.offset_left = 138
	_xp.offset_right = 376
	_xp.offset_top = -126
	_xp.offset_bottom = -104
	_xp.add_theme_stylebox_override("background", _style("141008", "8a6430", 1, 2))
	_xp.add_theme_stylebox_override("fill", _style("a87818", "ffd060", 1, 1))
	_xp.hide()
	_xp.add_child(_xp_text)
	_xp_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_xp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_xp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_xp_text.add_theme_font_size_override("font_size", 15)
	_xp_text.add_theme_constant_override("outline_size", 5)
	_xp_text.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(hotkeys)
	hotkeys.position = Vector2(6, 150)
	frames.add_theme_font_size_override("font_size", 16)
	frames.add_theme_color_override("font_color", Color("90e070"))
	frames.add_theme_constant_override("outline_size", 5)
	frames.add_theme_color_override("font_outline_color", Color.BLACK)
	frames.position = Vector2(12, 8)
	frames.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frames.hide()
	add_child(frames)
	var beat := Timer.new()
	beat.wait_time = 0.5
	beat.autostart = true
	beat.timeout.connect(func() -> void:
		if frames.visible:
			frames.text = "%d frames a second" % Engine.get_frames_per_second())
	add_child(beat)
	add_child(portrait)
	portrait.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	portrait.offset_left = 20
	portrait.offset_right = 20 + Portrait.SIZE.x
	portrait.offset_bottom = -124
	portrait.offset_top = -124 - Portrait.SIZE.y
	_life_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_life_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_life_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_life_text.add_theme_font_size_override("font_size", 18)
	_life_text.add_theme_constant_override("outline_size", 6)
	_life_text.add_theme_color_override("font_outline_color", Color.BLACK)
	_hud(_pan, 17)
	_pan.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_pan.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_pan.offset_left = 140
	_pan.offset_right = 540
	_pan.offset_top = -232
	_pan.offset_bottom = -162
	_shade.color = Color(0.03, 0.02, 0.03, 0.8)
	add_child(_shade)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.add_child(_centre)
	_centre.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_centre.add_child(_panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 14)
	_panel.add_child(rows)
	for l: Label in [_title, _body]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 820
		rows.add_child(l)
	_title.add_theme_font_override("font", _serif)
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

## The long bar of somebody important. No name, no bar.
func boss(who: String, part: float) -> void:
	_boss.visible = who != ""
	_boss_name.visible = who != ""
	speech.offset_top = 108 if who != "" else 56
	_boss_name.text = who
	_boss.value = part

func life(now: float, full: float, on: bool) -> void:
	_life.visible = on
	portrait.visible = on
	hotkeys.visible = on
	portrait.mood(now / maxf(1.0, full))
	_life.max_value = full
	_life.value = now
	_life_text.text = "Nilbog  %d / %d" % [ceili(now), roundi(full)] if now > 0.0 else "Nilbog is having a lie-down"

func level(n: int, part: float, points: int, on: bool) -> void:
	_xp.visible = on
	_xp.value = part
	_xp_text.text = "Level %d    %d%%" % [n, int(part * 100)] + ("    %d to spend" % points if points > 0 else "")

## The pan and the rocks, and how many blows they still want for the next rank: [[all ranks, which one, blows], ...].
func weapon(of: Array, on: bool) -> void:
	_pan.visible = on
	_pan.text = "\n".join(of.filter(func(w: Array) -> bool: return w[1] > 0 or w[2] != "Magic").map(func(w: Array) -> String: return "%s %d   %s" % [w[2], w[1], w[0][w[1]].name]))
	_pan.add_theme_color_override("font_color", Color(of[0][0][of[0][1]].color).lightened(0.35))

## What the thing under the mouse is for, if it says so.
func pointed() -> String:
	var c := get_viewport().gui_get_hovered_control()
	while c and c != self:
		if c.has_meta("info"):
			return c.get_meta("info")
		c = c.get_parent() as Control
	return ""

const THINGS := {"hoard": "The hoard: do not let them have it", "scrap": "Scrap: buys traps", "metal": "Metal: gear. Melted from scrap",
	"bones": "Bones: raise minions, and make bone traps", "mushrooms": "Mushrooms: healing spores", "eggs": "Golden eggs: hire helpers"}

## A row of small pictures with numbers: [[what, how many], ...]. Pointed at, each says what it is for.
func wealth(list: Array) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	for w: Array in list:
		var one := HBoxContainer.new()
		one.add_theme_constant_override("separation", 5)
		one.tooltip_text = THINGS[w[0]]
		var pic := TextureRect.new()
		pic.texture = load("res://textures/things/%s.png" % w[0])
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.custom_minimum_size = Vector2(28, 28)
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		one.add_child(pic)
		one.add_child(_number(str(w[1])))
		row.add_child(one)
	return row

func _number(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 23)
	l.add_theme_color_override("font_color", Color("fff2d8"))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 7)
	return l

var _purse_now := []

func purse(first: String, list: Array, last: String) -> void:
	if [first, list, last] == _purse_now:
		return
	_purse_now = [first, list, last]
	for c in till.get_children():
		till.remove_child(c)
		c.queue_free()
	var row := wealth(list)
	for c: Control in row.get_children():   # in play the box below tells it
		c.set_meta("info", c.tooltip_text)
		c.tooltip_text = ""
	till.add_child(row)
	row.add_child(_number(first))
	row.move_child(row.get_child(-1), 0)
	row.add_child(_number(last))

func _picture(name: String, edge: int, pad: int, tint := Color.WHITE) -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = load("res://textures/%s.png" % name)
	s.set_texture_margin_all(edge)
	s.content_margin_left = pad * 1.6
	s.content_margin_right = pad * 1.6
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	s.modulate_color = tint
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
func card(title: String, body: String, buttons: Array, paper := false, extra: Array = [], aside := false) -> void:
	close()
	var ink := Color("241a10") if paper else Color("f2e6cc")
	_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new() if aside else _picture("parchment", 60, 44) if paper else _picture("panel", 26, 32))
	# The title stands beside the picture, not in front of it.
	_centre.anchor_right = 0.5 if aside else 1.0
	_shade.color = Color(0.02, 0.01, 0.01, 0.0 if aside else 0.72)
	_title.add_theme_font_size_override("font_size", 84 if aside else 46)
	_title.add_theme_constant_override("line_spacing", -14 if aside else 0)
	for l: Label in [_title, _body]:
		l.custom_minimum_size.x = 560 if aside else 1080 if buttons.size() > 10 else 820
		l.add_theme_constant_override("outline_size", 10 if aside else 0)
		l.add_theme_color_override("font_outline_color", Color.BLACK)
	_title.text = title
	_body.text = body
	_body.visible = body != ""
	_body.add_theme_font_size_override("font_size", 20 if body.length() > 650 else 24)
	for l: Label in [_title, _body]:
		l.add_theme_color_override("font_color", ink)
	_title.add_theme_color_override("font_color", Color("5a1408") if paper else Color("e6b45c"))
	for box in [_buttons, _extra]:
		for old in box.get_children():
			box.remove_child(old)
			old.queue_free()
	for e in extra:
		_extra.add_child(e)
	for b in buttons:
		var it := button(b)
		if buttons.size() > 10:   # a long list: smaller, and more in a row
			it.add_theme_font_size_override("font_size", 16)
		if aside:   # the main menu: one below the other
			it.custom_minimum_size.x = 340
		_buttons.add_child(it)
	# Somebody still swinging the pan must not click the story away.
	_open_at = Time.get_ticks_msec() + (900 if paper else 200)
	_shade.show()
	_buttons.get_child(0).grab_focus()

const SPEAKERS := "res://data/speakers.json"
var _who: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SPEAKERS))

## A page of the story, like a play: whoever speaks stands beside what he says, in his own colour.
## count: what the night brought, in a row of its own under a line.
func page(title: String, id: String, text: String, buttons: Array, count := "") -> void:
	var tall := 20 if text.length() > 520 else 23
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 9 if text.length() > 520 else 15)
	var left: Array = _who.pages.get(id, []).duplicate()
	for part in text.split("\n\n"):
		var who: Array = left.pop_front() if part.contains("\"") and not left.is_empty() else []
		var is_: Array = _who.names[who[0]] if who else ["", "241a10"]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		all.add_child(row)
		if who:
			row.add_child(_ink(who[1] if who.size() > 1 else is_[0], tall, is_[1], 150))
			part = _unsaid(part, is_[0])
		row.add_child(_ink(part, tall, is_[1] if who else "241a10", 634 if who else 800))
	if count != "":
		var line := ColorRect.new()
		line.color = Color("5a1408", 0.55)
		line.custom_minimum_size.y = 2
		all.add_child(line)
		for part in count.split("\n", false):
			var row := HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", 34)
			all.add_child(row)
			for one in part.split("     ", false):
				row.add_child(_ink(one, 19, "5a1408", 0))
	card(title, "", buttons, true, [all])

## His name stands in front already: it need not be said again.
static func _unsaid(text: String, whose: String) -> String:
	for end: String in [",", "?", "!"]:
		for verb: String in ["says", "shouts", "asks"]:
			var tag := "%s\" %s %s." % [end, verb, whose]
			var now := "." if end == "," else end
			text = text.replace(tag + " \"", now + " ")
			if text.ends_with(tag):
				text = text.trim_suffix(tag) + now + "\""
	return text

## Henrietta's book of found things: [[thing, her remark, whose it was, night]], the newest first.
func book(list: Array, of: Dictionary, back: Callable) -> void:
	var all := VBoxContainer.new()
	all.add_theme_constant_override("separation", 10)
	if list.is_empty():
		all.add_child(_ink(of.empty, 22, "241a10", 800))
	for e: Array in list:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		row.add_child(_ink("Night %d" % e[3], 17, "7a5a34", 78))
		var what := VBoxContainer.new()
		what.add_theme_constant_override("separation", 0)
		what.add_child(_ink(e[0], 21, "5a1408", 690))
		what.add_child(_ink("Lost by: %s. Claimed: no." % e[2], 15, "7a5a34", 690))
		what.add_child(_ink(e[1], 18, "241a10", 690))
		row.add_child(what)
		all.add_child(row)
	var box := ScrollContainer.new()
	box.custom_minimum_size = Vector2(840, 400)
	box.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(all)
	card("Found Things", "%d found, 0 returned. Kept by Henrietta." % list.size(), [["Close the book", back]], true, [box])

func _ink(text: String, size_: int, color: String, wide: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", Color(color))
	l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if wide > 0:
		l.custom_minimum_size.x = wide
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l

## [what it says, what it does, true when it cannot be pressed].
func button(b: Array) -> Button:
	var it := Button.new()
	it.text = b[0]
	it.disabled = b.size() > 2 and b[2]
	it.add_theme_font_size_override("font_size", 20)
	it.add_theme_color_override("font_color", Color("fff2d8"))
	it.add_theme_color_override("font_focus_color", Color("fff2d8"))
	it.add_theme_color_override("font_hover_color", Color("fff2d8"))
	it.add_theme_color_override("font_disabled_color", Color("a89878"))
	it.add_theme_stylebox_override("normal", _picture("button", 8, 10))
	it.add_theme_stylebox_override("hover", _picture("button", 8, 10, Color(1.5, 1.4, 1.3)))
	it.add_theme_stylebox_override("pressed", _picture("button", 8, 10, Color(0.7, 0.7, 0.7)))
	it.add_theme_stylebox_override("disabled", _picture("button", 8, 10, Color(0.5, 0.52, 0.55)))
	it.add_theme_stylebox_override("focus", _style("00000000", "f2c75c", 9, 3))
	it.pressed.connect(func() -> void:
		if Time.get_ticks_msec() >= _open_at:
			b[1].call())
	return it

## The head of the three pages about him: [[name, how to get there], ...]; the one without a way is this one.
func tabs(list: Array) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	for t: Array in list:
		var b := button([t[0], t[1]])
		b.add_theme_font_size_override("font_size", 22)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not t[1].is_valid():
			b.disabled = true
			b.add_theme_color_override("font_disabled_color", Color("ffe0a0"))
			b.add_theme_stylebox_override("disabled", _style("5a3a1c", "f2c75c", 10, 2))
		row.add_child(b)
	return row

func old_letters(l: Label) -> void:
	l.add_theme_font_override("font", _serif)

func letters() -> Font:
	return FIGURES

var board: Board               # a page of tiles, while one is open

func close() -> void:
	_shade.hide()
	if is_instance_valid(board):
		board.hide()
		board.queue_free()
	board = null

## What every key does, in two columns: [{name, lines: [[key, what, _, on a pad]]}].
func keys(groups: Array) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	var sides := [VBoxContainer.new(), VBoxContainer.new()]
	for side: VBoxContainer in sides:
		side.add_theme_constant_override("separation", 12)
		row.add_child(side)
	for i in groups.size():
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 2)
		sides[i % 2].add_child(box)
		var head := Label.new()
		head.text = groups[i].name
		head.add_theme_font_size_override("font_size", 24)
		head.add_theme_color_override("font_color", Color("e6b45c"))
		old_letters(head)
		box.add_child(head)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 12)
		grid.add_theme_constant_override("v_separation", 0)
		box.add_child(grid)
		for line: Array in groups[i].lines:
			for k in 2:
				var l := Label.new()
				l.text = line[k]
				l.custom_minimum_size.x = [128, 330][k]
				l.add_theme_font_size_override("font_size", 17)
				l.add_theme_color_override("font_color", Color(["fff2d8", "d8c8a8"][k]))
				grid.add_child(l)
	return row

## The first lesson: three boxes side by side, every key drawn as a key, a few words beside it.
func lesson(groups: Array) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	for g: Dictionary in groups:
		var frame := PanelContainer.new()
		frame.add_theme_stylebox_override("panel", _style("1e1510c0", "6a4a26", 12, 2))
		row.add_child(frame)
		var box := VBoxContainer.new()
		box.custom_minimum_size.x = 300
		box.add_theme_constant_override("separation", 10)
		frame.add_child(box)
		var head := Label.new()
		head.text = g.name
		head.add_theme_font_size_override("font_size", 25)
		head.add_theme_color_override("font_color", Color("e6b45c"))
		old_letters(head)
		box.add_child(head)
		for line: Array in g.lines:
			var h := HBoxContainer.new()
			h.custom_minimum_size.y = 32
			h.add_theme_constant_override("separation", 4)
			box.add_child(h)
			for k: String in line[0]:
				h.add_child(_key(k))
			if not line[0].is_empty():
				var gap := Control.new()
				gap.custom_minimum_size.x = 6
				h.add_child(gap)
			var l := Label.new()
			l.text = line[1]
			l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			l.add_theme_font_size_override("font_size", 17)
			l.add_theme_color_override("font_color", Color("e8dcc0"))
			h.add_child(l)
	return row

func _key(text: String) -> Control:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 17)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if text == "-":
		return l
	l.custom_minimum_size = Vector2(28, 28)
	var cap := _style("e8dcc0", "8a7450", 5, 2)
	cap.border_width_bottom = 5
	cap.set_corner_radius_all(5)
	l.add_theme_stylebox_override("normal", cap)
	l.add_theme_color_override("font_color", Color("2a1c10"))
	return l

func card_open() -> bool:
	return _shade.visible or is_instance_valid(board)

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

var _tools_now := []
var _open_at := 0       # a card takes no answer before this moment
const GROUP := {"hold": ["Hold", "6fb0d8"], "hurt": ["Hurt", "e0604c"], "shoot": ["Shoot", "e0b050"], "shove": ["Shove & scare", "b48ce0"], "brew": ["Brew", "7cc860"]}

## Everything he can lay, as pictures in groups: [[group, [{id, cost, pay, can, on, kind, wall}]]].
func tools(list: Array) -> void:
	if list == _tools_now:
		return
	var same := list.size() == _tools_now.size() and range(list.size()).all(func(i: int) -> bool: return list[i][1].size() == _tools_now[i][1].size())
	_tools_now = list
	_tools.visible = not list.is_empty()
	if not same:
		for c in _tools.get_children():
			_tools.remove_child(c)
			c.queue_free()
		for g: Array in list:
			_tools.add_child(_group(g, _tools.get_child_count() + 1))
		_tools.grow_horizontal = Control.GROW_DIRECTION_BOTH   # thirty traps are wider than the screen: all a little smaller then
		_fit_tools.call_deferred()
	for g in list.size():
		var box: Control = _tools.get_child(g)
		var of: Array = list[g][1]
		var color := Color(GROUP[list[g][0]][1])
		var held := of.any(func(t: Dictionary) -> bool: return t.on)
		box.add_theme_stylebox_override("panel", _style("2a1c12e8" if held else "140e0ad8", color.to_html(false) if held else color.darkened(0.55).to_html(false), 4, 2))
		for i in of.size():
			_show_tile(box.get_child(0).get_child(1).get_child(i), of[i], color)

func _fit_tools() -> void:
	_tools.scale = Vector2.ONE * minf(1.0, 1264.0 / maxf(1.0, _tools.get_combined_minimum_size().x))
	_tools.pivot_offset = Vector2(_tools.size.x * 0.5, _tools.size.y)

func _group(g: Array, n: int) -> PanelContainer:
	var box := PanelContainer.new()
	box.visible = not g[1].is_empty()
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	box.add_child(v)
	var l := Label.new()
	l.text = "%d  %s" % [n, GROUP[g[0]][0]] if g[1].size() > 1 else str(n)
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", Color(GROUP[g[0]][1]).lightened(0.25))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	v.add_child(row)
	for t: Dictionary in g[1]:
		var tile := Panel.new()
		tile.custom_minimum_size = Vector2(40, 56)
		tile.mouse_filter = Control.MOUSE_FILTER_STOP
		var id: String = t.id
		tile.gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				tool_clicked.emit(id))
		tile.mouse_entered.connect(func() -> void: over = id)
		tile.mouse_exited.connect(func() -> void: over = "" if over == id else over)
		_pic(tile, "res://textures/traps/%s.png" % id, Vector2(2, 1), 36)
		_pic(tile, "res://textures/damage/%s.png" % t.kind if t.kind not in ["", "plain"] else "", Vector2(22, -3), 20)
		var cost := Label.new()
		cost.add_theme_font_size_override("font_size", 13)
		cost.add_theme_constant_override("outline_size", 4)
		cost.add_theme_color_override("font_outline_color", Color.BLACK)
		cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cost.position = Vector2(0, 37)
		cost.size = Vector2(43, 18)
		cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(cost)
		if t.pay != "scrap":
			_pic(tile, "res://textures/things/%s.png" % t.pay, Vector2(2, 38), 15)
		if t.wall:   # it hangs: a strip of wall above it
			var w := ColorRect.new()
			w.color = Color("b08a60")
			w.position = Vector2(3, 2)
			w.size = Vector2(20, 4)
			w.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tile.add_child(w)
		row.add_child(tile)
	return box

func _pic(onto: Control, path: String, at: Vector2, edge: float) -> void:
	var pic := TextureRect.new()
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.position = at
	pic.size = Vector2(edge, edge)
	pic.texture = load(path) if path != "" else null
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	onto.add_child(pic)

func _show_tile(tile: Panel, t: Dictionary, color: Color) -> void:
	tile.add_theme_stylebox_override("panel", _style("5a3a1c" if t.on else "241912", "ffe08a" if t.on else color.darkened(0.45).to_html(false), 2, 3 if t.on else 1))
	tile.get_child(0).modulate = Color.WHITE if t.can else Color(0.42, 0.4, 0.4)
	var cost: Label = tile.get_child(2)
	cost.text = str(t.cost) if t.pay == "scrap" else "   %d" % t.cost
	cost.add_theme_color_override("font_color", Color("f2dca8") if t.can else Color("d06a50"))

func _input(event: InputEvent) -> void:
	if _shade.visible and event.is_action_pressed("accept"):
		var f := get_viewport().gui_get_focus_owner()
		if f is Button and not f.disabled:
			get_viewport().set_input_as_handled()
			f.pressed.emit()
	elif event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		pause_asked.emit()

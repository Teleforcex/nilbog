class_name Him
extends VBoxContainer
## The left half of his two pages (levels, things): Nilbog with what he wears around him, and his numbers with what the gear adds.

const SIDES := [["head", "face", "neck", "hands"], ["back", "body", "ring", "feet", "boxers"]]

var game: Node
var _numbers := GridContainer.new()

func fill(main: Node, tile: Callable) -> void:
	game = main
	custom_minimum_size.x = 400
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_theme_constant_override("separation", 8)
	for c in get_children():
		remove_child(c)
		if c != _numbers:
			c.queue_free()
	var title := line("Nilbog, level %d" % (game.powers.earned() + 1), 32, "e6b45c")
	game.ui.old_letters(title)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(title)
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.0
	bar.value = game.powers.part_way()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(400, 9)
	bar.add_theme_stylebox_override("background", game.ui._style("2a1c14", "6a4c2c", 0, 1))
	bar.add_theme_stylebox_override("fill", game.ui._style("ffc040", "ffc040", 0, 0))
	add_child(bar)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)
	for n in 2:
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 2)
		for slot: String in SIDES[n]:
			column.add_child(line(Items.SLOTS[slot], 14, "b8a684"))
			column.add_child(tile.call(game.worn_in(slot), 56, true))
		if n == 1:
			row.add_child(game._mirror(Vector2i(246, 350)))
		row.add_child(column)
	var fixed := HBoxContainer.new()
	fixed.alignment = BoxContainer.ALIGNMENT_CENTER
	fixed.add_theme_constant_override("separation", 14)
	add_child(fixed)
	for w: String in ["pan", "rock"]:
		var all: Array = game.pans if w == "pan" else game.rocks
		var at: int = game.rank_of("pan" if w == "pan" else "rocks")
		var t := TextureRect.new()
		t.texture = load("res://textures/gear/%s.png" % w)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.custom_minimum_size = Vector2(40, 40)
		fixed.add_child(t)
		fixed.add_child(line("%s\nRank %d of %d" % [all[at].name, at, all.size() - 1], 14, Color(all[at].color).lightened(0.3).to_html(false)))
	_numbers.columns = 4
	_numbers.add_theme_constant_override("h_separation", 10)
	_numbers.add_theme_constant_override("v_separation", 1)
	add_child(_numbers)
	numbers(game.worn)

static func line(text: String, size_: int, color: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size_)
	l.add_theme_color_override("font_color", Color(color))
	return l

## His numbers. In brackets what his gear does to them; an arrow when other gear would change them.
func numbers(then: Array) -> void:
	for c in _numbers.get_children():
		_numbers.remove_child(c)
		c.queue_free()
	var bare: Array = game.numbers([])
	var now: Array = game.numbers(game.worn)
	var next: Array = game.numbers(then)
	for i in now.size():
		var name_ := line(now[i][0], 16, "d8c8a8")
		name_.custom_minimum_size.x = 76
		_numbers.add_child(name_)
		var gear := snappedf(float(now[i][1]) - float(bare[i][1]), 0.1)
		var change := snappedf(float(next[i][1]) - float(now[i][1]), 0.1)
		var words := say(now[i], now[i][1])
		var color := "f2e6cc"
		if change != 0.0:
			words += " → " + say(now[i], next[i][1])
			color = "90e070" if change > 0.0 else "ff7a5c"
		elif gear != 0.0:
			words += "  (%s%s)" % ["+" if gear > 0.0 else "-", say(now[i], absf(gear))]
			color = "a8d878" if gear > 0.0 else "ffa080"
		var l := line(words, 16, color)
		l.custom_minimum_size.x = 106
		_numbers.add_child(l)

func say(of: Array, n: float) -> String:
	return ("%d%%" % roundi(n)) if of[2] == "%" else String.num(n, 1).trim_suffix(".0")

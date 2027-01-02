extends Node3D
## Nine nights: a story card, time to set traps, the raid, then a room to dig and a skill to learn.

const FORMAT := 3      # goes up when an older save no longer fits
const TURN := PI / 4   # the camera looks across the corner, until somebody turns it
const NAMES := {"nilbog": "Nilbog", "henrietta": "Henrietta", "king": "King Osbert"}

var tuning: Dictionary = read_json("res://data/tuning.json")
var traps_data: Dictionary = read_json("res://data/traps.json")
var damage: Dictionary = read_json("res://data/damage.json")   # kinds of it: colour, name
var heroes_data: Dictionary = read_json("res://data/heroes.json")
var levels: Dictionary = read_json("res://data/levels.json")
var nights: Array = read_json("res://data/nights.json")
var rooms: Dictionary = read_json("res://data/rooms.json")
var paths: Dictionary = read_json("res://data/paths.json")
var gear: Dictionary = Items.all
var stats: Dictionary = read_json("res://data/stats.json")
var market: Dictionary = read_json("res://data/market.json")
var recipes: Dictionary = read_json("res://data/recipes.json")
var eggs := 0
var cousins: Array[Cousin] = []
var menders: Array[Mender] = []
var helpers: Array = []       # whoever heroes swing at besides Nilbog
var _busy := {}
var forge := Forge.new(self)
var races: Dictionary = read_json("res://data/races.json")
var kin: Dictionary = read_json("res://data/kin.json")
var trips: Dictionary = read_json("res://data/trips.json")
var faces: Dictionary = read_json("res://data/face.json")
var fallen: Array = []        # heroes who lie about, for the grubs
var _rotting: Array = []      # [seconds left, bones] in the nest
var _nest := Vector3.ZERO
var _home_kobolds: Array[Kobold] = []
var _brought := false         # they come home with full sacks
var bones := 0
var minions := 0      # on their feet now
var words: Dictionary = read_json("res://data/words.json")
var found_things: Dictionary = read_json("res://data/book.json")

var save_path := "user://save.json"
const NEAR := 0.55   # how close and how far the camera goes; 1 is as it was made
const FAR := 1.7
var settings := {"all": 1.0, "sound": 1.0, "music": 0.7, "voice": 1.0, "shake": 1.0, "info": [], "road": false, "zoom": 1.0, "chart": true, "music_mode": "all", "music_at": 0, "frames": false, "read_on": true}
var _turned := TURN     # where the camera is going
var _yaw := TURN        # and where it is
var _eye := Vector3.ZERO   # what it looks at
var _zoom := 1.0     # follows settings.zoom softly
var run := new_run()   # the game as it stood when this night began; this is what is saved
var mouse := Vector2(640, 360)   # where the pointer was last seen
const WALL_TOP := 2.0      # so high one can point at a wall
var phase := "title"   # title, card, prep, raid, won, lost, dig, skill, end
var scrap := 0
var mushrooms := 0
var loot := 0
var clock := 0.0
var chosen := ""
var traps := {}        # square -> Trap
var patches := {}      # square -> Spore, healing mushrooms he laid
var heroes: Array[Hero] = []
var beaten_count := 0
var best_chain := 1.0
var room := false      # the trial room: one room, one raid
var auto := true       # tests turn it off
var _holding := false  # the button is down
var _last := Vector2i(-9, -9)
var _moving: Trap      # picked up, not put down yet
var _menu_trap: Trap
var _lamp := OmniLight3D.new()
var _splats: Array[Node3D] = []
var house := House.new()
var maps: Array = read_json("res://data/maps.json")
var _built := {}                 # the map it was built from
var sound := Sound.new()
var ui := Screen.new()
var nilbog := Nilbog.new()
var powers := Powers.new()
var _after: Callable    # where the level screen leads
var _round := 0         # the trial room gets harder each time
var murphy: Murphy
var camera := Camera3D.new()
var things := Node3D.new()
var scraps := Node3D.new()
var _ghost := MeshInstance3D.new()
var _parties: Array = []
var _file: Array = []
var _party_wait := 0.0
var _file_wait := 0.0
var _featured := false
var _talk: Array = []
var _talk_left := 0.0
var _proud_wait := 0.0
var _boxers_wait := 20.0
var _work_wait := 0.0
var _shake := 0.0
var _found: Array[Node3D] = []   # clothes on the floor
var _rose := 0     # a cleric's blessing works once a night
var _taken := false    # Henrietta is out of the door

static func read_json(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string(path))

static func new_run() -> Dictionary:
	return {"night": 0, "scrap": -1, "mushrooms": 0, "traps": [], "rooms": {}, "xp": 0.0, "paths": {}, "stats": {}, "eggs": 0, "bones": 0, "hired": {}, "jobs": {}, "recipes": [], "tonight": {}, "bag": [], "worn": {}, "made": 0, "graves": {}, "raised": {}, "bone_armour": false, "pants": 0, "chain": 1.0, "poorer": 0, "step": "", "map": {}, "pan": 0, "ways": {}, "element": "", "rocks": 0, "metal": 0, "patches": [], "stolen": [], "robbed": false, "feasts": 0, "digs": 0, "met": [], "trip": {}, "banked": {"paths": {}, "stats": {}}, "taught": false, "book": [], "beat": {}, "newly": [], "put_by": {}, "held": [], "face": {}, "format": FORMAT}

## What a trap costs in the house he lives in.
func rent() -> float:
	return 1.0 - float(tuning.gift_cheap) * int(run.map.get("gift", "") == "cheap") - minf(0.3, more("cheaper") * 0.4)

var _pays := 1.0         # a house that is hard to keep: they carry more
var _pays_for := {}
var _owed := 0.0         # the part of a scrap that is still to come

func house_pays() -> float:
	var map: Dictionary = maps[0] if run.map.is_empty() else run.map
	if not is_same(map, _pays_for):
		_pays_for = map
		var p := Plan.from_map(map)
		_pays = 1.0 + float(tuning.skull_pay) * (p.skulls(Plan.routes(p.grid(), p.door, p.middle())) - 1)
	return _pays

## What paths, rooms and clothes add up to, for one thing.
func more(what: String) -> float:
	var sum := 0.0
	for id in run.paths:
		sum += float(paths[id].gives.get(what, 0)) * int(run.paths[id])
	sum += float(_wears.get(what, 0.0))
	for id in run.rooms:
		sum += float(rooms[id].gives.get(what, 0)) * int(run.rooms[id])
		for at: String in rooms[id].perks:
			if int(run.rooms[id]) >= int(at):
				sum += float(rooms[id].perks[at][2].get(what, 0))
	for id in run.stats:   # every point gives a little less than the one before
		var n := float(run.stats[id])
		sum += float(stats[id].gives.get(what, 0)) * n / (n + float(tuning.stat_half))
		for at: String in stats[id].powers:
			if n >= int(at):
				sum += float(stats[id].powers[at][2].get(what, 0))
	for p: String in run.ways:
		for way: String in run.ways[p].values():
			sum += float(ways[p][way][3].get(what, 0))
	for bought: Dictionary in [run.hired, run.tonight]:
		for id in bought:
			sum += float(market[id].gives.get(what, 0)) * int(bought[id])
	return sum

func _ready() -> void:
	_keys()
	add_child(house)
	room = _asked("room")
	var map: Dictionary = read_json("res://data/room.json") if room else maps[0]
	if room:
		nights = [map.night]
		save_path = "user://room.json"
	house.build(map)
	_built = map
	for n in [sound, ui, things, scraps, camera, _ghost]:
		add_child(n)
	var chart := Chart.new()
	chart.game = self
	ui.add_child(chart)
	ui.move_child(chart, 0)   # under every card
	var veil := TextureRect.new()   # the menu stays readable, whatever passes behind it
	var fade := GradientTexture2D.new()
	fade.gradient = Gradient.new()
	fade.gradient.set_color(0, Color(0.02, 0.01, 0.01, 0.82))
	fade.gradient.set_color(1, Color(0.02, 0.01, 0.01, 0.0))
	veil.texture = fade
	veil.stretch_mode = TextureRect.STRETCH_SCALE
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dark.visibility_changed.connect(func() -> void: veil.visible = _dark.visible)
	ui.add_child(veil)
	ui.move_child(veil, 0)
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.anchor_right = 0.58
	ui.add_child(_dark)
	ui.move_child(_dark, 0)
	_dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nilbog.setup(tuning)
	add_child(nilbog)
	nilbog.swung.connect(_on_swung)
	nilbog.threw.connect(func(from: Vector3, way: Vector3) -> void:
		if road:
			road.threw(way)
			return
		sound.play("throw", 1.3)
		powers.throw_rock(from, way))
	_glint.albedo_color = Color(0.5, 0.32, 0.1)
	powers.game = self
	add_child(powers)
	nilbog.knocked_out.connect(func() -> void:
		if _rose < int(more("revive") > 0.0) + int(powers.has("pan", 9)):   # the holy things, and plain stubbornness
			_rose += 1
			nilbog.rise()
			sound.play("good", 0.8)
			pop("Not done yet!", nilbog.position, "f0e0a0")
			return
		sound.play("bad")
		_fell())
	_make_beam()
	_ghost.mesh = TorusMesh.new()
	_ghost.mesh.inner_radius = 0.44
	_ghost.mesh.outer_radius = 0.5
	_ghost.material_override = Shapes.material("60ff80", 1.0)
	_ghost.hide()
	camera.fov = 30
	camera.rotation = Vector3(-0.92, TURN, 0)
	nilbog.turn = TURN
	_lamp.light_color = Color("ffc890")
	_lamp.omni_range = 4.5
	_lamp.light_energy = 1.3
	_lamp.position.y = 2.0
	nilbog.add_child(_lamp)
	ui.pause_asked.connect(_pause)
	ui.info.moved.connect(func(at: Vector2) -> void:
		settings.info = [] if at.x < 0.0 else [at.x, at.y]
		_save())
	ui.hotkeys.wanted.connect(func() -> void:
		get_tree().paused = true
		open_sheet(_resume, "skills" if powers.open() > 0 else "stats"))
	ui.tool_clicked.connect(func(id: String) -> void:
		if road:
			road.choose(id)
		if phase in ["prep", "raid"] and id in offers() and not murphy:
			choose(id))
	_load()
	_apply_settings()
	title()
	if Murphy.wanted():
		watch()

static func _asked(word: String) -> bool:
	if OS.has_feature("web"):
		return word in str(JavaScriptBridge.eval("location.search"))
	return "--" + word in OS.get_cmdline_user_args()

func watch() -> void:
	murphy = Murphy.new()
	murphy.game = self
	run = new_run()
	save_path = "user://murphy.json"   # never over a person's own game
	nilbog.steer = Vector2.ZERO
	add_child(murphy)
	AudioServer.set_bus_mute(0, true)   # several windows may play at once
	ui.corner("Murphy, the playtest bot, is playing")

# --- screens ---

var _told := ""          # the screen that is being read aloud
var _idle := 0.0         # so long nobody has touched anything on the title
var _chats: Array = []

func _tell(page: String) -> void:
	_told = phase
	if not room:
		sound.tell(page)

## The two of them, while nobody is in the house. Each chat once, before one comes again.
var _small := 14.0
var _said: Array = []

func _small_talk(delta: float) -> void:
	if phase not in ["prep", "raid"] or phase == "raid" and not heroes.is_empty() or ui.speech.text != "" or sound.telling() or not at_home() or not nilbog.up():
		return
	_small -= delta
	if _small > 0.0:
		return
	_small = float(tuning.chat_every)
	if _said.is_empty():
		_said = range(words.chats.size())
		_said.shuffle()
	_talk = words.chats[_said.pop_back()].duplicate(true)

## Whoever waits too long at the door gets talked about.
func _chatter(delta: float) -> void:
	ui.version.visible = phase == "title"
	_dark.visible = phase == "title"
	if phase != "title":
		_idle = 0.0
		return
	_idle += delta
	if _idle < float(tuning.idle_seconds):
		return
	_idle = float(tuning.idle_seconds) - float(tuning.idle_again)
	if _chats.is_empty():
		_chats = range(words.idle.size())
		_chats.shuffle()
	var n: int = _chats.pop_back()
	_talk = words.idle[n].duplicate(true)
	_talk_left = 0.0
	_tell("idle%d" % (n + 1))

func title() -> void:
	_leave_road()
	_clear(true)
	phase = "title"
	sound.song("night")
	var buttons := [["Defend the house", _how.bind(draw_house)], ["How to play", _how.bind(title)], ["All keys", _controls.bind(title)], ["Settings", _settings.bind(title)]]
	if int(run.night) > 0 or run.step != "":
		buttons[0] = ["Start over", _sure]
		buttons.push_front(["Go on: night %d" % (int(run.night) + 1) if run.step == "" else "Go on", go_on])
	if not OS.has_feature("web"):
		buttons.append(["Leave", get_tree().quit])
	ui.card("Nilbog's\nLost & Found", "No Returns", buttons, false, [], true)
	nilbog.position = house.loot_at + Vector3(0.25, 0, -1.5)
	nilbog.facing = Vector3(0.35, 0, -1).normalized()
	nilbog.doll.rotation.y = atan2(0.35, -1)
	house.looks = PI
	_film_at = 0.0
	_posed = -1
	_reel = []
	for l: Label3D in house.find_children("*", "Label3D", true, false):   # the names of the rooms and the door
		l.hide()
	house.show_rooms({"kitchen": 2, "farm": 2, "workshop": 2, "nursery": 1}, rooms)
	var way: PackedVector3Array = house.routes[0]
	for n in 3:   # something lies ready in the hall
		_add_trap(["spikes", "goose", "icicles"][n], house.cell(way[way.size() / 3 + 4 + n * 2]))

# --- the title is a small film ---

const SHOT := 11.0          # seconds each
const DIP := 0.7            # into the dark, and out of it again
var _film_at := 0.0
var _reel := []
var _posed := -1
var _dark := ColorRect.new()

## As far from what it looks at as there is room for: never in a wall.
func _back_to(subject: Vector3, from: Vector3) -> Vector3:
	var flat := Vector3(from.x, 0, from.z)
	var start := Vector3(subject.x, 0, subject.z)
	var last := start
	for i in range(1, 41):
		var p := start.lerp(flat, i / 40.0)
		for off: Vector3 in [Vector3(0.35, 0, 0.35), Vector3(-0.35, 0, 0.35), Vector3(0.35, 0, -0.35), Vector3(-0.35, 0, -0.35)]:
			if house.solid(house.cell(p + off)):
				return last + Vector3.UP * from.y
		last = p
	return last + Vector3.UP * from.y

## Towards something, from the side where there is most room.
func _closer(what: Vector3, high: float, eye: float) -> Array:
	var best := what
	for i in 32:
		var p := _back_to(what, what + Vector3(0, 0, 5.5).rotated(Vector3.UP, TAU * i / 32.0) + Vector3.UP * eye)
		if Vector2(p.x - what.x, p.z - what.z).length() > Vector2(best.x - what.x, best.z - what.z).length() + 0.01:
			best = p
	var near := what.lerp(best, 0.6)
	return [best, Vector3(near.x, eye * 0.7, near.z), what + Vector3.UP * high, what + Vector3.UP * high]

## Slow camera moves: [from, to, looks at first, looks at last]. What matters is on the right, the menu is on the left.
func _shots() -> Array:
	var gold := house.loot_at
	var into := -Vector3(house.way_out.x, 0, house.way_out.y)
	var door := house.at(house.door_cell)
	var him := nilbog.position
	var all := [
		[him + Vector3(0.75, 1.3, -3.4), him + Vector3(0.1, 0.95, -2.3), him + Vector3.UP * 0.75, him + Vector3.UP * 0.7],
		[gold + Vector3(-2.4, 1.5, -2.4), gold + Vector3(-1.2, 1.1, -2.3), house.nest() + Vector3.UP * 0.3, house.nest() + Vector3.UP * 0.4]]
	for s: Array in all:
		s[0] = _back_to(s[2], s[0])
		s[1] = _back_to(s[3], s[1])
	all.insert(1, _closer(door + into * 0.5, 0.8, 1.5))
	var way: PackedVector3Array = house.routes[0]
	all.insert(2, [way, 1.0, way.size() * 0.5])              # from the door through the hall
	all.append([way, way.size() * 0.45, way.size() - 5.0])   # and on to the hoard
	var middle := house.at(house.area.get_center())
	all.append([middle + Vector3(-7, 9.5, 8), middle + Vector3(6, 6.5, 6), middle + Vector3(-5, 0, 0), middle + Vector3(7, 0, 0)])
	return all

## A place on the way, corners rounded off.
func _along(way: PackedVector3Array, n: float) -> Vector3:
	var sum := Vector3.ZERO
	for i in 7:
		var k := clampf(n + (i - 3) * 0.45, 0.0, way.size() - 1.001)
		sum += way[int(k)].lerp(way[int(k) + 1], k - int(k))
	return sum / 7.0

func _film(delta: float) -> Vector3:
	_film_at += delta
	if _reel.is_empty():
		_reel = _shots()
	var s: Array = _reel[int(_film_at / SHOT) % _reel.size()]
	var t := fmod(_film_at, SHOT) / SHOT
	var at: Vector3
	if s[0] is PackedVector3Array:   # he who walks through the house sees what the heroes see
		var n := lerpf(s[1], s[2], t)
		at = _along(s[0], n) + Vector3.UP * 3.3
		camera.transform = Transform3D(Basis.IDENTITY, at).looking_at(_along(s[0], n + 4.4) + Vector3.UP * 0.3)
		camera.rotation.y -= 0.13
	else:
		at = (s[0] as Vector3).lerp(s[1], smoothstep(-0.2, 1.2, t))
		camera.transform = Transform3D(Basis.IDENTITY, at).looking_at((s[2] as Vector3).lerp(s[3], smoothstep(-0.2, 1.2, t)))
	camera.rotation.y += 0.27
	# He shows it his good side: once, in the dark before each shot. Then he stands still, and nobody shoves him.
	nilbog.position = house.loot_at + Vector3(0.25, 0, -1.5)
	if int(_film_at / SHOT) != _posed:
		_posed = int(_film_at / SHOT)
		var end: Vector3 = _along(s[0], s[2]) if s[0] is PackedVector3Array else ((s[0] as Vector3) + s[1]) * 0.5
		nilbog.facing = Vector3(end.x - nilbog.position.x, 0, end.z - nilbog.position.z).normalized().rotated(Vector3.UP, 0.08)
		nilbog.doll.rotation.y = atan2(nilbog.facing.x, nilbog.facing.z)
	_dark.color = Color(0, 0, 0, clampf(1.0 - minf(t, 1.0 - t) * SHOT / DIP, 0.0, 1.0) if _film_at > DIP else 0.0)
	return at

func _how(back: Callable) -> void:
	ui.card("How to play", "Heroes want the hoard. Make them trip, again and again.", [["Good", back]], false, [ui.lesson(read_json("res://data/how.json"))])

var controls: Array = read_json("res://data/controls.json")

func _controls(back: Callable) -> void:
	ui.card("Controls", "", [["Good", back]], false, [ui.keys(controls)])

## Back to where the saved game stopped: a night, or the choices after one.
func go_on() -> void:
	match run.step:
		"dig": _dig()
		"skill": level_up()
		"end": _ending()
		"road": start_road()
		_: start_night()

func _sure() -> void:
	ui.card("Start over?", "You are on night %d. That game will be gone." % (int(run.night) + 1), [["Keep it", title], ["Start over", draw_house]])

func new_game(map := {}, him := {}, tale := false) -> void:
	run = new_run()
	run.face = him
	run.map = map
	run.mushrooms = int(tuning.start_mushrooms)
	run.eggs = int(tuning.start_eggs)
	match map.get("gift", ""):
		"kitchen": run.rooms.kitchen = 1
		"cousin": run.hired.cousin = 1
		"purse": run.scrap = int(tuning.start_scrap) + int(tuning.gift_purse)
	if tale and not murphy:   # she plays nights; nobody is there to walk the road
		run.step = "road"
		_save()
		_ask_road()
	else:
		start_night()

# --- the first mission ---

var road: Road = null

## Whoever has seen it may go straight to his house.
func _ask_road() -> void:
	if settings.road:
		ui.card("Finders Keepers", "How Nilbog found Henrietta. You have seen it: once more, or straight to the first night?", [["To the first night", _road_done], ["Once more", start_road]])
	else:
		start_road()

func start_road() -> void:
	_clear()
	ui.close()
	phase = "road"
	house.hide()
	sound.song("home")
	_turned = 0.0
	_yaw = 0.0
	road = Road.new()
	road.game = self
	road.over.connect(_road_done)
	add_child(road)

func _road_done() -> void:
	_leave_road()
	settings.road = true
	run.step = ""
	_save()
	start_night()

func _leave_road() -> void:
	if road == null:
		return
	road.leave()
	road = null
	house.show()
	_turned = TURN
	_yaw = TURN

# --- the map table ---

var mapper: Mapper = null

## Before the first night he draws the house he will live in.
func draw_house() -> void:
	if room:
		new_game()
		return
	var before: Dictionary = run.face
	run.face = look(0)
	open_mirror(_draw_map.bind(before))

func _draw_map(before := {}) -> void:
	_table(Plan.blank(Plan.FIRST + Plan.SPARES), false)
	mapper.left.connect(func() -> void:   # he thought better of it: the old game keeps its Nilbog
		run.face = before
		title())
	mapper.done.connect(func(map: Dictionary) -> void:
		var him: Dictionary = run.face
		new_game(map, him, true))

## Between two nights he may dig a little further.
func redraw_house() -> void:
	_table(Plan.from_map(maps[0] if run.map.is_empty() else run.map), true)
	mapper.left.connect(_dig)
	mapper.done.connect(func(map: Dictionary) -> void:
		move_house(map)
		_dig())

func squares() -> int:
	return Plan.SQUARES + int(tuning.squares_each_night) * (int(run.night) + 1)

## Houses to choose from: all of them roomy enough for a night's work. The small ones are for practice and the title.
func ready_made() -> Array:
	return maps.filter(func(m: Dictionary) -> bool: return not m.get("hidden", false))

func _table(plan: Plan, between: bool) -> void:
	ui.close()
	phase = "map"
	var table := Mapper.new()
	table.icons = ROOM_ICON
	mapper = table
	for s: Signal in [table.left, table.done]:   # first of all: off the table
		s.connect(func(_map := {}) -> void:
			mapper = null
			table.queue_free(), CONNECT_ONE_SHOT)
	mapper.pays = float(tuning.skull_pay)
	mapper.open(ui, plan, rooms, ready_made(), squares() if between else Plan.SQUARES, run.rooms.keys() if between else [], between)

## The same things in a house of another shape. What has lost its place is paid back.
func move_house(map: Dictionary) -> void:
	var had: Array = run.traps
	var laid: Array = run.patches
	run.map = map
	run.traps = []
	run.patches = []
	_clear()
	for t in had:
		var c := Vector2i(int(t[1]), int(t[2]))
		var face := Vector2i(int(t[6]), int(t[7])) if t.size() > 7 else Vector2i.ZERO
		var all: Array = Trap.squares(traps_data[t[0]], c, t.size() > 9 and bool(t[9]))
		if house.can_hang(c, face) if face != Vector2i.ZERO else all.all(house.can_place):
			run.traps.append(t)
			continue
		var n: int = t[3].size()
		run.scrap = _purse() + (int(t[8]) if t.size() > 8 else 10 * n * (n + 1))
		for kind: String in [String(t[0])] + Array(String(t[5]).split("+", false) if t.size() > 5 else PackedStringArray()):
			if traps_data.has(kind):
				run.scrap += int(int(traps_data[kind].cost) * rent() * (1.0 - more("bulk")))
				run.bones = int(run.bones) + int(traps_data[kind].get("bones", 0))
	for c in laid:
		if house.can_place(Vector2i(int(c[0]), int(c[1]))):
			run.patches.append(c)
		else:
			run.mushrooms = int(run.mushrooms) + 1
	_save()

# --- the pan ---

var pans: Array = read_json("res://data/pans.json")

var rocks: Array = read_json("res://data/rocks.json")

const PATH := {"pan": "pan", "rocks": "rock", "spells": "hex"}
const STEPS := [1, 3, 5, 7, 9]      # with these points he also chooses a way: see ways.json
var spells: Array = read_json("res://data/spells.json")
var ways: Dictionary = read_json("res://data/ways.json")

func ranks_of(what: String) -> Array:
	return {"pan": pans, "rocks": rocks, "spells": spells}[what]

## Every point in the path is a rank: a better pan, better rocks, another spell.
func rank_of(what: String) -> int:
	return clampi(powers.points(PATH[what]), 0, ranks_of(what).size() - 1)

func _show_pan(on: Figure) -> void:
	on.pan_look(pans[pan_rank()], element(), Color(damage[element()].color) if element() != "" else Color.WHITE)

## Which way he went at that step, or "" when he has not chosen yet.
func way_at(path: String, step: int) -> String:
	return run.ways.get(path, {}).get(str(step), "")

func choose_way(path: String, step: int, way: String) -> void:
	if powers.points(path) < step or phase == "raid" and way_at(path, step) != "":
		return
	run.ways.get_or_add(path, {})[str(step)] = way
	sound.play("pick")
	_save_bag()
	_dress()

## Steps he has reached without choosing a way.
func ways_open() -> int:
	return paths.keys().reduce(func(sum: int, p: String) -> int: return sum + STEPS.filter(func(n: int) -> bool: return powers.points(p) >= n and way_at(p, n) == "").size(), 0)

## What was taken back takes its ways along.
func _ways_fit() -> void:
	for p: String in run.ways:
		for n: String in run.ways[p].keys():
			if int(n) > powers.points(p):
				run.ways[p].erase(n)

## The kinds of magic he has learned for his hands, and the one that is in them now: the newest, until he picks another.
func elements() -> Array:
	return spells.slice(0, rank_of("spells") + 1).filter(func(s: Dictionary) -> bool: return s.has("kind")).map(func(s: Dictionary) -> String: return s.kind)

func element() -> String:
	var can := elements()
	return "" if can.is_empty() else run.element if run.element in can else can[-1]

func pick_element(kind: String) -> void:
	run.element = kind
	sound.play("good", 1.4)
	_save_bag()
	_dress()

## Points of harm one kind of magic adds to every hit: one, and one more for every round of nine points after that.
func touch(kind: String) -> float:
	for r: Dictionary in spells:
		if r.get("kind", "") == kind and powers.points("hex") >= int(r.points):
			return float(tuning.imbue) * (1 + (powers.points("hex") - int(r.points)) / 9) * (1.0 + rank_gives("spells", "deep"))
	return 0.0

## What magic adds to a blow of the pan or a rock, and what the pan or rock itself leaves behind.
func imbue(h: Hero, harm: float, what: String) -> void:
	var kind := element()
	for each: String in elements():   # all he ever learned, one on top of the other; the one he picked takes hold most
		if h.is_up():
			h.hurt(touch(each), 1.0 if each == kind else 0.0, false, each)
			if each == kind or randf() < float(tuning.imbue_rest):
				_fill(h, each, harm)
	for k: String in ["fire", "ice", "pierce", "poison", "lightning"]:
		for i in int(rank_gives(what, k)):
			_fill(h, k, harm)

func _fill(h: Hero, kind: String, harm: float) -> void:
	if h.is_up() and h.fills(kind, damage[kind], tuning):
		_tip_over(h, kind, maxf(harm, 6.0))

var level_stops := true      # a new level stops the game, and she screams
var _shout := 0.0

func levelled() -> void:
	if level_stops and not murphy and phase == "raid" and not run.get("screamed", false):   # only the first time: from then on the golden star says it
		_shout = 0.7          # the blow that did it is still to be seen

## The game stands still, Henrietta screams, and the page to spend it lies open.
func _scream() -> void:
	if not nilbog.up() or ui.card_open() or get_tree().paused:
		_shout = 0.3
		return
	run.screamed = true
	choose("")
	get_tree().paused = true
	sound.play("honk", 1.7)
	sound.tell("levelup")
	house.henrietta.talk(2.0)
	run.taught = true
	_save_bag()
	var all := Bawk.new()
	all.process_mode = Node.PROCESS_MODE_ALWAYS
	all.words = words.levelup
	all.points = [maxi(0, powers.open()), maxi(0, stat_left())]
	all.go_on.connect(func() -> void:
		all.queue_free()
		open_sheet(_resume, "stats", words.level.pick_random(), true))
	ui.add_child(all)

## Something better in his hands, and everybody hears of it.
func _better(path: String) -> void:
	var what: String = PATH.find_key(path)
	var now: Dictionary = ranks_of(what)[rank_of(what)]
	sound.play("clang" if path != "hex" else "good", 0.7)
	sound.play("slam", 0.8)
	_shake = 0.4
	pop("%s!" % now.name, nilbog.position + Vector3.UP * 0.6, now.color)
	for i in 3:
		spray(nilbog.position + Vector3.UP * (0.6 + 0.5 * i), Vector3.UP, Color(now.color).lightened(0.2), 20, true)
	if now.has("line"):
		say("nilbog", now.line)

func pan_rank() -> int:
	return rank_of("pan")

func rock_rank() -> int:
	return rank_of("rocks")

## What this rank and all before it do besides hurting.
func rank_gives(what: String, k: String) -> float:
	var ranks := ranks_of(what)
	return ranks.slice(0, rank_of(what) + 1).reduce(func(sum: float, r: Dictionary) -> float: return sum + float(r.get("gives", {}).get(k, 0.0)), 0.0)

## How many heroes each has hit: a goblin likes to know.
func use_weapon(what: String, times: int) -> void:
	run[what] = int(run[what]) + times

func start_night() -> void:
	_clear()
	phase = "card"
	var n: Dictionary = nights[run.night]
	sound.first(int(run.night))
	sound.song("night")
	sound.play("paper")
	ui.page("Night %d: %s" % [int(run.night) + 1, n.title], "n%d_card" % (int(run.night) + 1), n.card, [["Set the traps", start_prep]])
	_tell("n%d_card" % (int(run.night) + 1))

func start_prep() -> void:
	if phase != "card":
		return
	ui.close()
	phase = "prep"
	clock = (float(tuning.prep_seconds) + more("prep")) * (1.5 if int(run.night) == 0 else 1.0)   # time to look around, the first night
	nilbog.active = true
	house.looks = 0.0
	house.show_way(true)
	_talk = nights[run.night].say.duplicate()
	_talk_left = 0.0
	if not murphy:
		choose(offers()[0])   # a trap is in hand from the start: just click

var _came := []             # which of the three from the tavern are here already

func start_raid() -> void:
	_fill_mimics()
	if phase != "prep":
		return
	phase = "raid"
	bank()
	house.show_way(false)
	_parties = nights[run.night].parties.duplicate(true)
	_party_wait = 0.0
	_featured = false
	_came = []
	_invite()
	if nights[run.night].has("blast"):   # before anybody comes in, the door does
		_light_keg()
	_pace()
	sound.play("bell")

# --- the king's knock ---

var _keg: Node3D
var _keg_wait := 0.0

func _light_keg() -> void:
	_keg = Node3D.new()
	for p: Dictionary in [{"shape": "cylinder", "size": [0.62, 0.8, 0.62], "at": [0, 0.4, 0], "color": "6a3c1e"}, {"shape": "cylinder", "size": [0.66, 0.08, 0.66], "at": [0, 0.2, 0], "color": "1e1a1c"},
			{"shape": "cylinder", "size": [0.66, 0.08, 0.66], "at": [0, 0.62, 0], "color": "1e1a1c"}, {"shape": "sphere", "size": [0.14, 0.14, 0.14], "at": [0, 0.9, 0], "color": "ffb040", "glow": 6.0}]:
		_keg.add_child(Shapes.part(p))
	var glow := OmniLight3D.new()
	glow.light_color = Color("ff9a40")
	glow.light_energy = 2.0
	glow.omni_range = 4.0
	glow.position.y = 1.2
	_keg.add_child(glow)
	things.add_child(_keg)
	_keg.position = house.at(house.door_cell - house.way_out)
	_keg_wait = float(tuning.blast_fuse)
	_party_wait = _keg_wait + 2.0
	_talk = words.keg.duplicate()
	_talk_left = 0.0

func _burn(delta: float) -> void:
	if not is_instance_valid(_keg) or _keg.is_queued_for_deletion():
		return
	_keg_wait -= delta
	_keg.scale = Vector3.ONE * (1.0 + 0.06 * sin(_keg_wait * _keg_wait * 3.0))
	if randf() < delta * 30.0:
		spray(_keg.position + Vector3.UP * 0.9, Vector3.UP, Color("ffc060"), 1, true)
	if _keg_wait <= 0.0:
		_breach()

## The door, and every trap within a few steps. The walls stand.
func _breach() -> void:
	var at := _keg.position
	_keg.queue_free()
	_built = {}   # the next time it is dug anew
	house.blow_door()
	for t: Trap in traps.values():
		if t.position.distance_to(at) < float(tuning.blast_reach):
			t.spoil("broken")
			spray(t.position + Vector3.UP * 0.2, Vector3.UP, Color("9a7c4c"), 8)
	if nilbog.position.distance_to(at) < 3.0:
		nilbog.hurt(float(tuning.blast_hurt))
	_blast(at, 4.0)
	_shake = 1.1
	sound.play("slam", 0.45)
	sound.play("clang", 0.5)
	_talk = words.blast.duplicate()
	_talk_left = 0.0

## Now and then somebody comes of whom there are songs. Nobody knows when; all four before one of them comes again. Not on the king's night.
func _invite(who := "") -> void:
	if who == "":
		if int(run.night) < int(tuning.epic_from) or int(run.night) >= nights.size() - 1 or _parties.is_empty() or randf() > float(tuning.epic_chance):
			return
		var can: Array = heroes_data.keys().filter(func(id: String) -> bool: return heroes_data[id].has("epic"))
		if can.all(func(id: String) -> bool: return id in run.met):
			run.met = []
		who = can.filter(func(id: String) -> bool: return id not in run.met).pick_random()
	run.met.append(who)
	_parties.insert(randi_range(ceili(_parties.size() / 2.0), _parties.size()), [[who, "rookie"]])

## What those four can do that others cannot.
func _epics(delta: float) -> void:
	for h in heroes:
		if not h.data.has("epic") or not h.is_up():
			continue
		var e: Dictionary = h.data.epic
		if not h.has_meta("epic"):
			h.set_meta("epic", true)
			say(words.epic[h.get_meta("cls")][0], words.epic[h.get_meta("cls")][1])
			sound.play("bell", 0.6)
		if e.has("mends"):
			for friend in heroes:
				if friend != h and friend.is_up() and friend.health < friend.health_full and friend.position.distance_to(h.position) < float(e.mend_reach):
					friend.health = minf(friend.health_full, friend.health + friend.health_full * float(e.mends) * delta)
					if randf() < delta * 2.0:
						spray(friend.position + Vector3.UP, Vector3.UP, Color("ffe090"), 3, true)
		if h.unseen() and h.doll.moving and randf() < delta * 5.0:   # only her feet
			spray(h.position + Vector3.UP * 0.05, Vector3.UP, Color("60d8c8"), 2, true)

## A night that was broken off never happened: what somebody held is his again, and who was hired in it is gone, with the price paid back.
func _never_mind() -> void:
	run.bag.append_array(run.held)
	run.held = []
	for h: Array in run.newly:
		run[h[0]][h[1]] = int(run[h[0]].get(h[1], 0)) - 1
		if int(run[h[0]][h[1]]) <= 0:
			run[h[0]].erase(h[1])
	run.newly = []
	for job: String in JOBS:      # a lesson not paid for is a lesson not had
		if JOBS[job] != "" and int(run.hired.get(JOBS[job], 0)) <= 0:
			run.jobs.erase(job)

func _finish(won: bool) -> void:
	for h in heroes:      # a thief who is still in the hall keeps what he has, until the next night won
		if not h.booty.is_empty():
			run.stolen.append(h.booty)
			h.booty = {}
	run.held = []
	if not run.newly.is_empty():
		run.eggs = mini(int(run.eggs), eggs)
		run.newly = []
	phase = "won" if won else "lost"
	for m in things.get_children():   # by morning they lie down again
		if m is Minion and not m.is_queued_for_deletion():
			run.graves[m.whose] = int(run.graves.get(m.whose, 0)) + 1
	_pick_gear(true)
	nilbog.active = false
	nilbog.steer = Vector2.ZERO if murphy else null
	choose("")
	_talk.clear()
	ui.speech.text = ""
	sound.play("good" if won else "bad")
	run.pants = int(run.pants) + beaten_count
	run.chain = maxf(run.chain, best_chain)
	var n: Dictionary = nights[run.night]
	var last := int(run.night) == nights.size() - 1
	if room:
		run.eggs = eggs + (1 + int(loot == int(tuning.loot)) if won else 0)
		var left := "\n\nHoard: %d of %d     Beaten: %d     Best chain: x%.1f" % [loot, tuning.loot, beaten_count, best_chain]
		ui.card("Still Standing" if won else "Cleaned Out", (n.won if won else n.lost) + left, [["Level up (%d), things (%d)" % [powers.open(), run.bag.size()], level_up.bind(_room_again if won else start_night)], ["Again, harder" if won else "Again", _room_again if won else start_night], ["Title", title]], true)
		return
	var tally := "\n\nHoard saved: %d of %d     Pants tonight: %d     Best chain: x%.1f" % [loot, tuning.loot, beaten_count, best_chain]
	if won:
		sound.song("home")
		var g: Dictionary = gear[n.gear]
		var prize := own(n.gear, int(tuning.prize_rarity[int(run.night)]))
		var old := worn_in(g.slot)
		if old.is_empty() or old.r <= prize.r or last:
			wear(prize)
		if last:
			run.crowned = true
			_dress()
			run.step = "end"
			_save()
			_ending()
			return
		_keep()
		var wage := int(float(tuning.night_scrap) + float(tuning.night_scrap_more) * int(run.night) + more("night_scrap"))
		var kept := int(wage * float(loot) / float(tuning.loot))   # what they got away with is missing in the morning
		run.scrap = scrap + kept + _scrap_left()
		if kept < wage:
			tally += "\nWhat they carried off costs you %d scrap." % (wage - kept)
		if not run.stolen.is_empty():
			tally += "\nAnd back from their pockets: %s." % ", ".join(run.stolen.map(func(it: Dictionary) -> String: return Forge.named(it)))
			run.bag.append_array(run.stolen)
			run.stolen = []
		run.robbed = false
		run.feasts = 0
		run.digs = 0
		run.mushrooms = mushrooms + int(more("mushrooms"))
		var laid := 1 + int(loot == int(tuning.loot))
		run.eggs = eggs + laid
		run.bones = bones
		run.tonight = {}
		tally += party_back()
		_dress()
		tally += "     Golden eggs: %d" % int(run.eggs)
		run.step = "dig"
		_save()
		ui.page("The Hoard Is Safe", "n%d_won" % (int(run.night) + 1), n.won, [["Dig a room", _dig], ["Henrietta's book", _book.bind(_dig)]], "%s: %s (%s)" % ["Nilbog puts on" if prize in worn else "In the bag", g.name, Items.rank(prize).to_lower()] + tally)
		_tell("n%d_won" % (int(run.night) + 1))
	else:
		run.feasts = int(run.feasts) + 1
		tally += _robbed()
		tally += "\n\nThey feasted on it half the night. With those headaches they will be %d%% weaker next time." % roundi(hangover() * 100.0)
		var buttons := [["Try that night again", start_night]]
		if powers.open() > 0:
			buttons.append(["Level up (%d)" % powers.open(), level_up.bind(start_night)])
		if not last:
			buttons.append(["Carry on, poorer", _poorer])
		ui.page("Henrietta Is Gone" if _taken else "Cleaned Out", "n%d_lost" % (int(run.night) + 1), n.lost, buttons, tally)
		_tell("n%d_lost" % (int(run.night) + 1))

## Whoever robs him celebrates, and comes back with a headache: nobody has to lose the same night for ever.
func hangover() -> float:
	return minf(float(tuning.hangover) * int(run.feasts), float(tuning.hangover_most))

## A lost night costs something, once: scrap, half the eggs, and the best thing in the bag until he wins again.
func _robbed() -> String:
	if run.robbed:
		_save()
		return "\n\nThere was nothing left to take this time."
	run.robbed = true
	var gone := int(_purse() * float(tuning.robbed_scrap))
	var fewer := int(run.eggs) / 2
	run.scrap = _purse() - gone
	run.eggs = int(run.eggs) - fewer
	var took := ["%d scrap" % gone] + ([] if fewer == 0 else ["%d golden egg%s" % [fewer, "" if fewer == 1 else "s"]])
	var can := spare().filter(func(it: Dictionary) -> bool: return gear[it.id].from != "bone")
	can.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.r) > int(b.r))
	if not can.is_empty():
		run.bag.erase(can[0])
		run.stolen.append(can[0])
		took.append(Forge.named(can[0]))
	_save()
	return "\n\nThey took %s.%s" % [", ".join(took), " Win a night, and you get that last one back." if not can.is_empty() else ""]

func _scrap_left() -> int:
	var carried := 0
	for a in things.get_children():
		if a is Ant:
			carried += a._amount
	return carried + scraps.get_children().reduce(func(sum: int, s: Node) -> int: return sum + (0 if s.is_queued_for_deletion() else int(s.get_meta("amount"))), 0)

## What stands in the hall goes along to the next night.
func _keep() -> void:
	run.traps = traps.values().map(func(t: Trap) -> Array: return [t.kind, t.cell.x, t.cell.y, [], t.state, "+".join(t.kinds().slice(1)), t.face.x, t.face.y, 0, t.turned])
	run.patches = patches.keys().map(func(c: Vector2i) -> Array: return [c.x, c.y, patches[c].left])

func _poorer() -> void:
	_keep()
	run.scrap = int(scrap * float(tuning.poorer_scrap)) + int(tuning.night_scrap)
	run.mushrooms = mushrooms
	run.eggs = mini(eggs, int(run.eggs))
	run.bones = bones
	run.robbed = false      # the heads they have from the feast they keep until he wins: else going on is the harder way
	run.poorer = int(run.poorer) + 1
	party_back()
	run.step = "skill"
	_save()
	level_up()

# --- what he has got together ---

## Nights won, things in the wardrobe, helpers and eggs all count.
func riches() -> int:
	var n: int = int(run.night) + run.bag.reduce(func(kinds: Dictionary, it: Dictionary) -> Dictionary: kinds[it.id] = true; return kinds, {}).size() + eggs / 3
	for id in run.hired:
		n += int(run.hired[id])
	return n

func _show_riches() -> void:
	house.show_eggs(eggs)
	var step := 0
	for need in tuning.hoard_steps:
		step += int(riches() >= int(need))
	house.grow_hoard(step)

# --- bones ---

func can_raise() -> bool:
	return phase == "raid" and powers.has("hex", 5) and nilbog.up() and bones >= minion_price() and minions < minions_most()

## Every point of magic after the fifth makes better bones: tougher, harder and a little bigger.
func _stronger(kind: Dictionary) -> Dictionary:
	var n := maxi(0, powers.points("hex") - 5)
	var out := kind.duplicate()
	out.health = float(kind.health) * (1.0 + float(tuning.minion_grows) * n)
	out.power = float(kind.power) * (1.0 + float(tuning.minion_grows) * n)
	out.size = float(kind.size) * (1.0 + 0.04 * mini(n, 6))
	out.glows = n >= 2
	if randf() < float(tuning.bone_magic) + 0.05 * n:    # one magic, whichever comes
		out.kind = ["fire", "ice", "lightning", "poison", "acid"].pick_random()
		out.name = "%s %s" % [damage[out.kind].bone, String(kind.name).to_lower()]
		out.shines = damage[out.kind].color
	return out

## With every point after the fifth it is likelier that the bones of several come up as one.
func golem_luck() -> float:
	return minf(float(tuning.golem_most), float(tuning.golem_luck) * maxi(0, powers.points("hex") - 5))

func raise_bones() -> bool:
	if not can_raise():
		sound.play("bad", 1.5)
		return false
	bones -= minion_price()
	var whose := next_undead()
	minions += 1
	var m := Minion.new()
	m.kind = _stronger(undead[whose])
	if randf() < golem_luck():
		m.kind.merge(tuning.bone_golem, true)
		m.kind.health *= 1.0 + float(tuning.minion_grows) * maxi(0, powers.points("hex") - 5)
		sound.play("slam", 0.6)
		_shake = 0.4
	m.whose = whose
	m.nilbog = nilbog
	m.house = house
	m.heroes = heroes
	m.tuning = tuning
	m.position = house.at(house.cell(nilbog.position + nilbog.facing * 0.9))
	if house.solid(house.cell(m.position)):
		m.position = house.at(house.cell(nilbog.position))
	m.struck.connect(_minion_hit.bind(m))
	m.fell.connect(func(at: Vector3) -> void:
		minions -= 1
		run.graves[whose] = int(run.graves.get(whose, 0)) + 1   # there he lies again
		sound.play("drop", 1.4)
		spray(at + Vector3.UP * 0.4, Vector3.UP, Color("e8dcc0"), 16))
	things.add_child(m)
	helpers.append(m)
	pop(m.kind.name, m.position + Vector3.UP * 0.4, "e8dcc0")
	_count_undead(whose)
	sound.play("gore", 1.3)
	spray(m.position, Vector3.UP, Color("6a4c2c"), 18)
	if _talk_left <= 0.0:
		say("nilbog", words.bones.pick_random())
	return true

# --- golden eggs ---

func lay(n := 1) -> void:
	eggs += n
	house.show_eggs(eggs)
	house.henrietta.fuss(0.7)
	var at := house.henrietta.global_position
	pop("+%d golden egg%s" % [n, "" if n == 1 else "s"], at + Vector3.UP * 0.4, "ffd860")
	spray(at + Vector3.UP * 0.4, Vector3.UP, Color("ffd860"), 14, true)
	sound.play("coin", 0.7)

func price_of(id: String) -> int:
	return int(market[id].eggs)

## The eggs and the scrap he has this very moment, also in the middle of a night.
func at_work() -> bool:
	return phase in ["prep", "raid"]

func egg_purse() -> int:
	return eggs if at_work() else int(run.eggs)

## Which room has to be better first, in words; "" if none.
func lacks(id: String) -> String:
	for r: String in market[id].get("needs", {}):
		var any := r.split("|")          # one of these will do
		if Array(any).all(func(one: String) -> bool: return int(run.rooms.get(one, 0)) < int(market[id].needs[r])):
			return "%s lvl %d first" % [rooms[any[0]].name, int(market[id].needs[r])]
	return ""

func can_hire(id: String) -> bool:
	var has: Dictionary = run.hired if market[id].has("stays") else run.tonight
	if id == "rumour" and phase == "raid":
		return false   # they are here already
	return lacks(id) == "" and egg_purse() >= price_of(id) and int(has.get(id, 0)) < int(market[id].most)

func hire(id: String) -> bool:
	if not can_hire(id):
		return false
	var has: Dictionary = run.hired if market[id].has("stays") else run.tonight
	has[id] = int(has.get(id, 0)) + 1
	if at_work():
		eggs -= price_of(id)
		run.newly.append(["hired" if market[id].has("stays") else "tonight", id])
	else:
		run.eggs = int(run.eggs) - price_of(id)
		eggs = int(run.eggs)
	sound.play("coin")
	_dress()
	if at_work():   # what he has in hand is written down when the night is over
		house.show_eggs(eggs)
		_move_in(id)
	else:
		_show_riches()
		_save()
	return true

func swap_scrap() -> bool:
	if at_work():
		if scrap < int(tuning.egg_scrap):
			return false
		scrap -= int(tuning.egg_scrap)
		lay()
		return true
	if _purse() < int(tuning.egg_scrap):
		return false
	run.scrap = _purse() - int(tuning.egg_scrap)
	run.eggs = int(run.eggs) + 1
	eggs = int(run.eggs)
	_show_riches()
	sound.play("coin")
	_save()
	return true

# --- what he is made of ---

func stat_left() -> int:
	return powers.earned() * int(tuning.stat_points) - int(run.stats.values().reduce(func(a: float, b: float) -> float: return a + b, 0.0))

func raise_stat(id: String) -> bool:
	if stat_left() < 1 or not stats.has(id):
		return false
	run.stats[id] = int(run.stats.get(id, 0)) + 1
	_save_bag()
	_dress()
	return true

func bank() -> void:
	run.banked = {"paths": run.paths.duplicate(), "stats": run.stats.duplicate()}

## How everything about him stands, and back to that: for Undo on his page.
func built() -> Dictionary:
	return {"paths": run.paths, "stats": run.stats, "ways": run.ways, "banked": run.banked, "element": run.element}.duplicate(true)

func build_back(was: Dictionary) -> void:
	for k: String in was:
		run[k] = was[k]
	_save_bag()
	_dress()

## Points spent since the last night can be taken back until the next one starts.
func can_take_back(what: String, id: String) -> bool:
	return phase != "raid" and int(run[what].get(id, 0)) > int(run.banked[what].get(id, 0))

## All his points of one kind in hand again. Not while heroes are in the house.
func can_reset(what: String) -> bool:
	return phase != "raid" and run[what].values().any(func(n: Variant) -> bool: return int(n) > 0)

func reset(what: String) -> bool:
	if not can_reset(what):
		return false
	run[what] = {}
	run.banked[what] = {}
	_ways_fit()
	_save_bag()
	_dress()
	return true

func take_back(what: String, id: String) -> bool:
	if not can_take_back(what, id):
		return false
	run[what][id] = int(run[what][id]) - 1
	_ways_fit()
	_save_bag()
	_dress()
	return true

## For who does not care: two in what he is good at, one in his hide.
func share_stats() -> void:
	var of := {"pan": "beef", "rock": "nimble", "hex": "nasty"}
	while stat_left() > 0:
		var best := "pan"
		for p in paths:
			if powers.points(p) > powers.points(best):
				best = p
		raise_stat("hide" if int(run.stats.get("hide", 0)) * 2 < int(run.stats.get(of[best], 0)) else of[best])

func open_stats(back: Callable) -> void:
	var buttons := []
	for id: String in stats:
		buttons.append(["%s %d\n%s" % [stats[id].name, int(run.stats.get(id, 0)), stats[id].text], func() -> void:
			if raise_stat(id):
				sound.play("pick")
			open_stats(back), stat_left() < 1])
	if stat_left() > 0:
		buttons.append(["Share them out for me", func() -> void:
			share_stats()
			sound.play("good")
			open_stats(back)])
	buttons.append(["Done", back])
	ui.card("What He's Made Of", "%s\n%s" % ["%d points to place" % stat_left() if stat_left() > 0 else "Two points with every level", sheet()], buttons, false, [_mirror()])

func sheet() -> String:
	return "Hit points %d      Pan %.1f      Rock %.1f      Traps +%d%%      Magic +%d%%" % [nilbog.full, float(tuning.pan_damage) * (1.0 + more("pan_damage")), float(tuning.rock_damage) * (1.0 + more("rock_damage")), roundi(more("trap_damage") * 100), roundi(more("hex") * 100)]

## His numbers in some gear: [name, number, "%" or ""]. For the two pages about him.
func numbers(wearing: Array) -> Array:
	var was := _wears
	_wears = Items.total(wearing)
	var out := [
		["Hit points", roundf(float(tuning.nilbog_health) + more("health")), ""],
		["Traps", 100.0 * (1.0 + more("trap_damage")), "%"],
		["Pan", float(tuning.pan_damage) * (1.0 + more("pan_damage") + float(pans[pan_rank()].damage)), ""],
		["Magic", 100.0 * (1.0 + more("hex")), "%"],
		["Rock", float(tuning.rock_damage) * (1.0 + more("rock_damage") + float(rocks[rock_rank()].get("damage", 0.0))), ""],
		["Speed", float(tuning.walk_speed) + more("walk"), ""],
		["Savings", 100.0 * (1.0 - rent()), "%"]]
	_wears = was
	return out

func _dig() -> void:
	phase = "dig"
	_after = next_night
	_evening()

func dig(id: String) -> void:
	run.rooms[id] = int(run.rooms.get(id, 0)) + 1
	run.digs = int(run.digs) + 1
	run.step = "dig" if digs_left() > 0 else "skill"
	_save()
	house.show_rooms(run.rooms, rooms)
	sound.play("thud")
	if digs_left() > 0:
		_dig()
	else:
		level_up()

const ROOM_ICON := {"kitchen": "traps/cauldron", "farm": "things/mushrooms", "workshop": "things/scrap", "nursery": "things/eggs", "library": "things/book", "infirmary": "things/bed", "armory": "things/sword", "alchemy": "things/bomb"}

func _places() -> Dictionary:
	return (maps[0] if run.map.is_empty() else run.map).rooms

## The rooms of the house: the four every house begins with, and what he has built in the spare places.
func sites() -> Array:
	return _places().keys().filter(func(id: String) -> bool: return id not in Plan.SPARES)

## The spare places with nothing in them yet, and a path to them.
func spares() -> Array:
	var p := Plan.from_map(maps[0] if run.map.is_empty() else run.map)
	return p.rooms.keys().filter(func(id: String) -> bool: return id in Plan.SPARES and p.reaches(id))

## How many heroes are still to be beaten before he knows how to build it. 0: he does.
func to_win(id: String) -> int:
	if not rooms[id].has("won"):
		return 0
	return maxi(0, int(rooms[id].won.many) - rooms[id].won.from.reduce(func(n: int, cls: String) -> int: return n + int(run.beat.get(cls, 0)), 0))

## Won, and not built yet.
func is_won(id: String) -> bool:
	return rooms[id].has("won") and id not in sites() and to_win(id) == 0

func _won_says() -> String:
	var ready_ := rooms.keys().filter(is_won)
	if not ready_.is_empty():
		return "Ready: " + ", ".join(ready_.map(func(id: String) -> String: return rooms[id].name))
	return "Heroes leave more than pants: see how"

## Four more rooms, each learned from one kind of hero. They go into the two spare places; the first four rooms always stay.
func _won_rooms(back: Callable) -> void:
	var list := []
	var free_ := spares()
	var cut_off: bool = free_.is_empty() and _places().keys().any(func(id: String) -> bool: return id in Plan.SPARES)
	for id: String in rooms:
		if not rooms[id].has("won"):
			continue
		var more_ := to_win(id)
		var there: bool = id in sites()
		var again := " It waits at lvl %d" % int(run.put_by[id]) if run.put_by.has(id) else ""
		var says: String = "Build it in a spare place: " + rooms[id].short if not free_.is_empty() else "Both spare places are taken: swap it for one of them"
		if there:
			says = "You have it"
		elif more_ > 0:
			says = "Beat %d more %s" % [more_, rooms[id].won.who]
		elif _digs_now() <= 0:
			says = "Only after a night won, while there is digging left"
		elif cut_off:
			says = "No path goes to the spare place: Change the house"
		list.append({"id": id, "icon": ROOM_ICON[id], "name": rooms[id].name, "off": there or more_ > 0 or _digs_now() <= 0 or cut_off,
			"says": says + ("." + again if again != "" and not there else ""), "mark": is_won(id) and _digs_now() > 0 and not free_.is_empty(),
			"go": rebuild.bind(free_[0], id) if not free_.is_empty() else _choose_place.bind(id, back)})
	Board.new().open(ui, "Rooms to Win", "He learns them from the heroes he beats. Every house has two spare places for them. What he swaps out is not lost: it waits, with its level.", wealth(),
		[["Learned from heroes", list]], {"name": "Back", "go": back})

func _choose_place(id: String, back: Callable) -> void:
	var list := []
	for old: String in sites():
		if rooms[old].has("won"):
			list.append({"id": old, "icon": ROOM_ICON[old], "name": "%s lvl %d" % [rooms[old].name, int(run.rooms.get(old, 1))], "says": "It waits until you want it back, and keeps its level",
				"go": rebuild.bind(old, id)})
	Board.new().open(ui, "%s: Where?" % rooms[id].name, rooms[id].text + ".", wealth(), [["Swap it for", list]], {"name": "Not now", "go": _won_rooms.bind(back)})

## A won room goes into a spare place, or takes that of another won one, which then waits with its level. It costs one digging.
func rebuild(old: String, id: String) -> bool:
	if not is_won(id) or _digs_now() <= 0 or not (old in spares() or old in sites() and rooms[old].has("won")):
		return false
	var own_: Dictionary = maps[0] if run.map.is_empty() else run.map
	var stands := _built == own_      # just after "Go on" it is the title's house that stands there
	var map: Dictionary = own_.duplicate(true)
	map.rooms = _swapped(map.rooms, old, id)
	run.map = map
	if run.rooms.has(old):
		run.put_by[old] = int(run.rooms[old])
		run.rooms.erase(old)
	run.rooms[id] = int(run.put_by.get(id, 1))
	run.put_by.erase(id)
	house.plots = map.rooms
	if stands:
		_built = map
	run.digs = int(run.digs) + 1
	run.step = "dig" if digs_left() > 0 else "skill"
	_save()
	house.show_rooms(run.rooms, rooms)
	sound.play("clang", 0.8)
	sound.play("thud")
	if digs_left() > 0:
		_dig()
	else:
		level_up()
	return true

## The same places with another name on one of them. The order on the page stays.
static func _swapped(places: Dictionary, old: String, id: String) -> Dictionary:
	var out := {}
	for one: String in places:
		out[id if one == old else one] = places[one]
	return out

## A house from before there were spare places gets two. What a won room had pushed out is back, at the level it was left to others,
## and the won rooms move into the spare places; a third one waits.
func _spare_places() -> void:
	if run.map.is_empty():
		return
	var p := Plan.from_map(run.map)
	var gone := Plan.FIRST.filter(func(id: String) -> bool: return not p.rooms.has(id))
	if gone.is_empty() and p.rooms.size() >= Plan.FIRST.size() + Plan.SPARES.size():
		return
	var moved := p.rooms.keys().filter(func(id: String) -> bool: return rooms.has(id) and rooms[id].has("won")) if not gone.is_empty() else []
	for i in mini(gone.size(), moved.size()):
		p.rooms = _swapped(p.rooms, moved[i], gone[i])
		run.rooms[gone[i]] = int(run.rooms.get(moved[i], 1))
	var hung: Array = run.traps.filter(func(t: Array) -> bool: return t.size() > 7 and (int(t[6]) != 0 or int(t[7]) != 0)).map(func(t: Array) -> Vector2i: return Vector2i(int(t[1]), int(t[2])))
	p.add_spares(false, Plan.AREA.size.x, hung)
	for id: String in moved:
		var free_ := p.rooms.keys().filter(func(one: String) -> bool: return one in Plan.SPARES and p.reaches(one))
		if free_.is_empty():
			run.put_by[id] = int(run.rooms.get(id, 1))
			run.rooms.erase(id)
		else:
			p.rooms = _swapped(p.rooms, free_[0], id)
	run.map = p.to_map()

## Digging belongs to the evening after a night won, and to nothing else.
func _digs_now() -> int:
	return digs_left() if phase == "dig" and not room else 0

func digs_left() -> int:
	return int(tuning.digs_each_night) - int(run.digs)

## Cousins with shovels: one dig more, as often as he can pay.
func hire_diggers() -> bool:
	if int(run.eggs) < int(tuning.digger_eggs):
		return false
	run.eggs = int(run.eggs) - int(tuning.digger_eggs)
	eggs = int(run.eggs)
	run.digs = int(tuning.digs_each_night) - 1
	run.step = "dig"
	_save()
	sound.play("pick")
	_dig()
	return true

## One point for each level, in any of the three paths.
func level_up(after := next_night) -> void:
	phase = "skill"
	_after = after
	_evening()

## What one more level of a room brings. Every second one is something new.
func _dig_says(id: String, level: int) -> String:
	if rooms[id].perks.has(str(level)):
		var p: Array = rooms[id].perks[str(level)]
		return "%s! %s" % [p[0], p[1]]
	return rooms[id].short

## Between two nights: everything there is to do, each thing in its own place, and one way on.
func _evening() -> void:
	var back := _evening
	var n := powers.open()
	var stat := stat_left()
	var spend := ", ".join(([] if n <= 0 else ["%d skill point%s" % [n, "" if n == 1 else "s"]]) + ([] if stat <= 0 else ["%d stat point%s" % [stat, "" if stat == 1 else "s"]]))
	var left := _digs_now()
	var dig_ := []
	for id: String in sites():
		var level := int(run.rooms.get(id, 0))
		dig_.append({"id": id, "icon": ROOM_ICON[id],
			"name": rooms[id].name + (" lvl %d" % level if level > 0 else ""), "says": ("Dig it" if level == 0 else "Make it lvl %d" % (level + 1)) + ": " + _dig_says(id, level + 1),
			"off": left == 0, "mark": left > 0, "go": dig.bind(id)})
	var him := [
		{"id": "nilbog", "icon": "things/goblin", "name": "Nilbog (C)", "says": spend + " to spend" if spend != "" else "Levels, stats, skills and his things", "mark": spend != "", "key": "sheet", "go": open_sheet.bind(back)},
		{"id": "helpers", "icon": "things/henrietta", "name": "Helpers", "says": "Hire them for golden eggs. You have %d" % int(run.eggs), "go": open_sheet.bind(back, "helpers")},
		{"id": "forge", "icon": "things/metal", "name": "The forge", "says": "Melt, make and mend" if forge.lit() else "Needs a workshop", "off": not forge.lit(), "go": forge.open.bind(back)}]
	var gone := away()
	var house_ := [
		{"id": "trips", "icon": "things/hoard", "name": "Looting party", "says": "Hire kobolds first" if kobolds() == 0 else "%d go out, %d sit at home" % [gone, kobolds() - gone], "off": kobolds() == 0, "mark": kobolds() > gone, "go": open_trips.bind(back)},
		{"id": "diggers", "icon": "things/shovel", "name": "Dig once more", "says": "Practice room: no digging" if room else "First dig the %d you have" % left if left > 0 else "%d golden eggs" % int(tuning.digger_eggs), "off": room or left > 0 or run.step != "skill" or int(run.eggs) < int(tuning.digger_eggs), "go": hire_diggers},
		{"id": "map", "icon": "things/map", "name": "Change the house", "says": "Practice room: it stays" if room else "%d squares left to dig" % (squares() - Plan.from_map(maps[0] if run.map.is_empty() else run.map).dug.size()), "off": room or _after != next_night, "go": redraw_house},
		{"id": "won", "icon": "things/book", "name": "Rooms to win", "says": _won_says(), "mark": left > 0 and rooms.keys().any(is_won), "go": _won_rooms.bind(back)}]
	var coming := int(run.night) + (1 if _after == next_night else 0)
	var on := {"name": "Again" if room else "Night %d" % (coming + 1), "says": nights[mini(coming, nights.size() - 1)].title, "go": _after}
	if left > 0:
		on = {"name": "Dig first", "says": "%d still to dig" % left, "off": true, "go": _after}
	Board.new().open(ui, "Before the Next Night", "Level %d.  A gold edge means: there is something to do here." % (powers.earned() + 1), wealth(),
		[["Dig" + (": %d to go" % left if left > 0 else ": done"), dig_], ["Nilbog", him], ["The house", house_]], on, [] if room else [["Main menu", func() -> void:
			_save()
			title()]])

func _purse() -> int:
	return int(tuning.start_scrap) if int(run.scrap) < 0 else int(run.scrap)

func grow(id: String) -> void:
	if powers.open() <= 0:
		return
	run.paths[id] = powers.points(id) + 1
	_better(id)
	_save()
	_dress()
	level_up(_after)

## The same, without leaving the screen he is in. In the middle of a night nothing is saved.
func learn(id: String) -> bool:
	if powers.open() <= 0 or not paths.has(id):
		return false
	run.paths[id] = powers.points(id) + 1
	_better(id)
	_save_bag()
	_dress()
	return true

## The four pages about him, for the row of names on top: [name, way there].
func pages(now: String, go: Callable) -> Array:
	return [["stats", "Levels and stats"], ["skills", "Skills"], ["things", "His things"], ["helpers", "Helpers"]].map(func(p: Array) -> Array: return [p[1], Callable() if p[0] == now else go.bind(p[0])])

func open_sheet(back: Callable, page := "stats", shout := "", must := false) -> void:
	ui.close()
	var s := Sheet.new()
	s.page = page
	s.shout = shout
	s.must = must
	s.process_mode = Node.PROCESS_MODE_ALWAYS
	s.left.connect(func() -> void:
		s.queue_free()
		sound.play("pick")
		back.call())
	s.other.connect(func() -> void:
		s.queue_free()
		open_bag(back))
	s.open(self)

## The rats know who eats them.
func _shoo() -> void:
	for r: Rat in house._cave.rats:
		r.scare(nilbog.position)
		for h in heroes:
			r.scare(h.position)

func next_night() -> void:
	run.night = int(run.night) + 1
	run.step = ""
	_save()
	if Tavern.open_on(int(run.night) + 1) and murphy == null and not room:
		_meet()
	else:
		start_night()

var tavern: Tavern = null

## Before they come, they meet.
func _meet() -> void:
	_clear()
	ui.close()
	phase = "card"
	sound.song("home")
	tavern = Tavern.new()
	ui.add_child(tavern)
	tavern.over.connect(func() -> void:
		tavern = null
		start_night())
	tavern.open(self, int(run.night) + 1)

## Those three come themselves, in place of somebody of the same trade.
func _regular(cls: String) -> Dictionary:
	if room or int(run.night) + 1 < int(tuning.races_from):
		return {}
	for who: String in Tavern.data.regulars:
		if Tavern.data.regulars[who]["class"] == cls and who not in _came:
			_came.append(who)
			return Tavern.data.regulars[who]
	return {}

func _room_again() -> void:
	_round += 1
	_keep()
	run.tonight = {}
	run.scrap = scrap + 60
	start_night()

func _ending() -> void:
	phase = "end"
	var tally := "\n\nPants collected: %d     Best chain: x%.1f     Nights lost: %d" % [run.pants, run.chain, run.poorer]
	_tell.call_deferred("ending")
	ui.page("Home", "ending", words.ending, [["The end", func() -> void:
		run = new_run()
		_save()
		title()]], tally)

func _pause() -> void:
	if phase == "road":
		if get_tree().paused:
			_resume()
			return
		get_tree().paused = true
		ui.card("Hold on", "", [["Go on", _resume], ["Skip the story\nto the first night", func() -> void:
			get_tree().paused = false
			_road_done()], ["Settings", _settings.bind(_reopen_pause)], ["Main menu", func() -> void:
			get_tree().paused = false
			title()]])
		return
	if phase not in ["prep", "raid"]:
		return
	if get_tree().paused:
		_resume()
		return
	if murphy:
		return
	get_tree().paused = true
	ui.card("Hold on", "", [["Go on", _resume], ["Controls", _controls.bind(_reopen_pause)], ["Henrietta's book", _book.bind(_reopen_pause)], ["Settings", _settings.bind(_reopen_pause)], ["Main menu\nthis night starts over", func() -> void:
		get_tree().paused = false
		title()]])

func _reopen_pause() -> void:
	get_tree().paused = false
	_pause()

func _resume() -> void:
	get_tree().paused = false
	ui.close()

func _settings(back: Callable) -> void:
	var extra := []
	for s in [["Everything", "all"], ["Sounds", "sound"], ["Music", "music"], ["Story", "voice"]]:
		extra.append(ui.slider(s[0], settings[s[1]], func(v: float) -> void:
			settings[s[1]] = v
			_apply_settings()))
	extra.append(_jukebox())
	var rate: Button = ui.button(["Frame rate: shown" if settings.frames else "Frame rate: hidden", func() -> void: pass])
	rate.add_theme_font_size_override("font_size", 18)
	rate.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rate.pressed.connect(func() -> void:
		settings.frames = not settings.frames
		_apply_settings()
		rate.text = "Frame rate: shown" if settings.frames else "Frame rate: hidden")
	var shakes: Button = ui.button([_shake_says(), func() -> void: pass])
	shakes.add_theme_font_size_override("font_size", 18)
	shakes.pressed.connect(func() -> void:
		settings.shake = SHAKES.keys()[(SHAKES.keys().find(float(settings.shake)) + 1) % SHAKES.size()]
		shakes.text = _shake_says()
		_shake = 0.5)
	var on: Button = ui.button([READS[settings.read_on], func() -> void: pass])
	on.pressed.connect(func() -> void:
		settings.read_on = not settings.read_on
		on.text = READS[settings.read_on])
	on.add_theme_font_size_override("font_size", 18)
	var two := HBoxContainer.new()
	two.alignment = BoxContainer.ALIGNMENT_CENTER
	two.add_theme_constant_override("separation", 8)
	for b: Button in [on, rate, shakes]:
		b.custom_minimum_size.x = 210
		two.add_child(b)
	extra.append(two)
	ui.card("Settings", "", [["Done", func() -> void:
		_save()
		back.call()], ["Full screen on or off", func() -> void:
		var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)]], false, extra)

const SHAKES := {0.0: "none", 0.45: "low", 1.0: "medium", 1.8: "high"}

func _shake_says() -> String:
	return "Screen shake: " + String(SHAKES.get(float(settings.shake), "medium"))

const READS := {true: "Story: reads on after Next", false: "Story: stops with the page"}

## Which piece plays, and what comes after it.
func _jukebox() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	var how: Button = ui.button([Sound.MODES[settings.music_mode], func() -> void: pass])
	var which: Button = ui.button(["Now: " + sound.title(), func() -> void: pass])
	how.pressed.connect(func() -> void:
		var all: Array = Sound.MODES.keys()
		settings.music_mode = all[(all.find(settings.music_mode) + 1) % all.size()]
		settings.music_at = sound.at()
		_apply_settings()
		how.text = Sound.MODES[settings.music_mode])
	which.pressed.connect(func() -> void:
		_next_piece()
		which.text = "Now: " + sound.title())
	for b: Button in [which, how]:
		b.add_theme_font_size_override("font_size", 18)
		b.custom_minimum_size.x = 250
		row.add_child(b)
	return row

func _next_piece() -> void:
	sound.skip()
	settings.music_at = sound.at()
	_apply_settings()

func _apply_settings() -> void:
	sound.volume("Master", settings.all)
	sound.volume("Sound", settings.sound)
	sound.volume("Music", settings.music)
	sound.volume("Voice", settings.voice)
	sound.choose(String(settings.music_mode), int(settings.music_at))
	ui.frames.visible = settings.frames
	ui.info.put(Vector2(settings.info[0], settings.info[1]) if settings.info.size() == 2 else Vector2(-1, -1))
	settings.zoom = clampf(float(settings.zoom), NEAR, FAR)

func _save() -> void:
	# Written beside the old one first: a crash halfway leaves the old one whole.
	var f := FileAccess.open(save_path + ".new", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"settings": settings, "run": run}))
		f.close()
		var moved := DirAccess.rename_absolute(save_path + ".new", save_path)
		if moved != OK:
			push_warning("could not save: %s" % error_string(moved))
	else:
		push_warning("could not save: %s" % error_string(FileAccess.get_open_error()))

func _load() -> void:
	if FileAccess.file_exists(save_path):
		var data: Variant = read_json(save_path)
		if data is Dictionary and data.get("settings") is Dictionary:
			settings.merge(data.settings, true)
		if data is Dictionary and data.get("run") is Dictionary and data.run.has("format") and int(data.run.night) < nights.size() and int(data.run.format) == FORMAT:
			run = data.run
			run.merge(new_run())   # what is new since he saved
			for id in run.get("wardrobe", []):   # from before there were rarities
				if gear.has(id):
					own(id)
			if run.has("pan_ways"):   # from before every point was a rank
				for i in run.pan_ways.size():
					run.ways.get_or_add("pan", {})[str(STEPS[i])] = run.pan_ways[i]
			if run.has("iron") or run.has("steel") or run.has("moonsilver"):
				run.metal = int(run.metal) + int(run.get("iron", 0)) + 3 * int(run.get("steel", 0)) + 8 * int(run.get("moonsilver", 0))
			for old: String in ["pan_ways", "beaten", "iron", "steel", "moonsilver"]:
				run.erase(old)
			run.erase("wardrobe")
			run.erase("gear")
			run.bag = run.bag.filter(func(it: Dictionary) -> bool: return gear.has(it.id))
			_retire()
			_spare_places()

## What an old save still has and the game no longer: paid back.
func _retire() -> void:
	var stay := []
	for t: Array in run.traps:
		if t.size() > 3 and not t[3].is_empty():      # what it had been improved with
			var n: int = t[3].size()
			run.scrap = _purse() + (int(t[8]) if t.size() > 8 and int(t[8]) > 0 else 10 * n * (n + 1))
			t[3] = []
			if t.size() > 8:
				t[8] = 0
		var two := String(t[5]) if t.size() > 5 else ""
		if traps_data.has(t[0]) and Array(two.split("+", false)).all(func(k: String) -> bool: return traps_data.has(k)):
			stay.append(t)
			continue
		for k: String in [String(t[0])] + Array(two.split("+", false)):
			run.scrap = _purse() + int(traps_data[k].cost if traps_data.has(k) else tuning.retired.get(k, 0))
	run.traps = stay
	run.mushrooms = int(run.mushrooms) + 3 * run.get("sprouts", []).size()
	run.erase("sprouts")
	var was: Dictionary = run.hired
	if was.has("mender"):
		was.cousin = int(was.get("cousin", 0)) + int(was.mender)
		was.mending = 1
		run.jobs.mender = int(was.mender)
	if was.has("spider"):
		was.hatchery = 1
		run.eggs = int(run.eggs) + 3 * (int(was.spider) - 1)
	run.eggs = int(run.eggs) + 4 * int(was.get("boots", 0))
	for k: String in ["mender", "spider", "boots"]:
		was.erase(k)
	run.recipes = run.recipes.filter(func(id: String) -> bool: return recipes.has(id))

## Another map: the old house comes down and a new one is dug.
func _dig_house(map: Dictionary) -> void:
	if room or map == _built:
		return
	_built = map
	remove_child(house)
	house.queue_free()
	house = House.new()
	add_child(house)
	house.build(map)

## Everything off the floor, and what was saved back on it. Behind the title always lies the old house.
func _clear(at_title := false) -> void:
	_never_mind()
	nilbog.against.clear()
	nilbog.squeezed = 0.0
	_found.clear()
	if tavern:
		tavern.queue_free()
		tavern = null
	choose("")
	nilbog.active = false
	house.bring_back()
	_dig_house(maps[0] if at_title or run.map.is_empty() else run.map)
	house.show_way(false)
	_dress()
	_show_pan(nilbog.doll)
	nilbog.health = nilbog.full
	nilbog._out = 0.0   # floored last night? Up with him
	nilbog.doll.play("")
	nilbog.position = house.standing(house.loot_at + Vector3(-1.2, 0, -2.5))
	for box in [things, scraps]:
		for c in box.get_children():
			box.remove_child(c)
			c.queue_free()
	traps.clear()
	covered.clear()
	patches.clear()
	heroes.clear()
	_splats.clear()
	_close_menu()
	_file.clear()
	_parties.clear()
	_talk.clear()
	ui.speech.text = ""
	_taken = false
	_rose = 0
	nilbog.falls = 0
	powers.clear()
	scrap = int(tuning.start_scrap) if int(run.scrap) < 0 else int(run.scrap)
	mushrooms = int(run.mushrooms)
	eggs = int(run.eggs)
	bones = int(run.bones)
	minions = 0
	_show_riches()
	cousins.clear()
	menders.clear()
	helpers.clear()
	var hall := house.path(house.at(house.door_cell), house.loot_at)
	for i in cousins_at("fighter"):
		_add_cousin(i)
	for i in cousins_at("healer"):
		_add_cousin(i, "healer")
	_hatch()
	for i in int(more("trolls")):
		_add_troll()
	fallen.clear()
	_rotting.clear()
	_nest = house.standing(house.loot_at + Vector3(1.9, 0, 1.5))
	for i in int(more("grubs")):
		_add_grub(i)
	_home_kobolds.clear()
	for i in int(more("kobolds")) - away():
		_add_kobold()
	_brought = false
	_busy.clear()
	for i in cousins_at("mender"):
		_add_mender(i)
	loot = tuning.loot
	beaten_count = 0
	best_chain = 1.0
	house.show_loot(loot, tuning.loot)
	house.show_rooms(run.rooms, rooms)
	var bare: bool = at_title and not run.map.is_empty()   # his traps hang in another house
	for t in [] if bare else run.traps:
		var trap := _add_trap(t[0], Vector2i(int(t[1]), int(t[2])), Vector2i(int(t[6]), int(t[7])) if t.size() > 7 else Vector2i.ZERO, bool(t[9]) if t.size() > 9 else null)
		for k: String in (String(t[5]).split("+", false) if t.size() > 5 else PackedStringArray()):
			_join(trap, k)
		if t[4] != "set":
			trap.spoil(t[4])
	for c in [] if bare else run.patches:
		_add_patch(Vector2i(int(c[0]), int(c[1])), float(c[2]))
	for i in int(tuning.ants) + int(more("ants")):
		_add_ant(i)
# --- who works for him moves in: when a night begins, or the moment he is hired ---

func _hall() -> PackedVector3Array:
	return house.path(house.at(house.door_cell), house.loot_at)

const JOBS := {"fighter": "", "mender": "mending", "healer": "nursing"}      # what the eggs must have paid for

## How many of them do that. Whoever has no other job fights.
func cousins_at(job: String) -> int:
	var all := int(more("cousins"))
	var m_ := mini(all, int(run.jobs.get("mender", 0)))
	var h_ := mini(all - m_, int(run.jobs.get("healer", 0)))
	return m_ if job == "mender" else h_ if job == "healer" else all - m_ - h_

func can_job(job: String, by: int) -> bool:
	return cousins_at(job) > 0 if by < 0 else int(run.hired.get(JOBS[job], 0)) > 0 and cousins_at("fighter") > 0 and (job != "mender" or not at_work() or cousins.any(func(c: Cousin) -> bool: return c.up()))

## One more does it, or one fewer. In the middle of a night the same cousin walks over and changes his hat.
func give_job(job: String, by: int) -> void:
	if not can_job(job, by):
		return
	run.jobs[job] = cousins_at(job) + by
	if at_work():
		_change_hats()
	else:
		_save()

func _change_hats() -> void:
	# Whoever is down stays down, and whoever sits in a box stays there: a new hat heals nobody.
	var were := cousins.map(func(c: Cousin) -> Array: return c.state())
	were.sort_custom(func(a: Array, b: Array) -> bool: return not a[0] and b[0])
	for c in cousins:
		helpers.erase(c)
		c.queue_free()
	cousins.clear()
	for m in menders:
		m.queue_free()
	menders.clear()
	_busy.clear()
	for i in cousins_at("fighter"):
		_add_cousin(i)
	for i in cousins_at("healer"):
		_add_cousin(i, "healer")
	for i in mini(were.size(), cousins.size()):
		cousins[i].resume(were[i])
	for i in cousins_at("mender"):
		_add_mender(i)

func _add_cousin(i: int, job := "fighter") -> void:
	var hall := _hall()
	var c := Cousin.new()
	c.house = house
	c.heroes = heroes
	c.tuning = tuning
	c.post = hall[mini(11 + 9 * i, hall.size() - 4)]
	c.hall = hall
	c.job = job
	c.nilbog = nilbog
	c.family = cousins
	c.home = house.standing(house.loot_at + Vector3(-1.2, 0, 1.2))
	c.quicker = 1.0 + 0.2 * int(run.rooms.get("nursery", 0))
	c.cares = float(tuning.healer_heals) * (1.0 + 0.25 * maxi(int(run.rooms.get("farm", 0)), int(run.rooms.get("infirmary", 0))))
	c.setup(i, kin)
	c.doll.face(_any_face(i).merged(c.of.face, true))
	c.struck.connect(func(h: Hero) -> void:
		sound.play("hit", 1.4)
		h.flinch(0.1)
		Hero.by = "cousin"
		if c.of.has("shove"):
			h.shove(float(c.of.shove))
		h.hurt(float(tuning.cousin_damage) * float(c.of.harm) * (1.0 + more("pan_damage") + more("cousin_power")), float(tuning.cousin_morale), true))
	things.add_child(c)
	c.perished.connect(func(at: Vector3) -> void:
		sound.play("bad", 1.2)
		say("henrietta", words.cousin.pick_random())
		bleed(at, Vector3.UP, 2.0))
	c.returned.connect(func() -> void:
		pop(words.cousin_back.pick_random(), c.position, "a8d878")
		sound.play("hop"))
	c.healed.connect(func(at: Vector3) -> void: spray(at + Vector3.UP * 0.7, Vector3.UP, Color("80ff90"), 5, true))
	cousins.append(c)
	helpers.append(c)

var _hatch_wait := 0.0

func _hatchery_at() -> Vector3:
	return house.standing(house.loot_at + Vector3(2.2, 0, -1.6))

## The hatchery: a nest of eggs in threads. What comes out of it comes during a raid.
func _hatch() -> void:
	_hatch_wait = 2.0
	if more("spiders") <= 0.0:
		return
	var nest_ := Node3D.new()
	nest_.position = _hatchery_at()
	things.add_child(nest_)
	for i in 14:
		var a := i * 2.4
		var far := 0.09 * sqrt(float(i))
		var big := 0.2 - 0.05 * fmod(i * 0.37, 1.0)
		nest_.add_child(Shapes.part({"shape": "sphere", "size": [big, big * 1.15, big], "at": [cos(a) * far, 0.08 + 0.12 * maxf(0.0, 1.0 - far * 3.0), sin(a) * far], "color": ["e8e4d4", "d4d8c0", "c8d0b8"][i % 3], "glow": 0.12}))
	for i in 7:       # threads to the floor
		nest_.add_child(Shapes.part({"shape": "box", "size": [0.9, 0.008, 0.012], "at": [0, 0.05 + 0.01 * i, 0], "color": "d8d8d0", "glow": 0.1, "tilt": 8.0 * (i % 3 - 1)}))
		nest_.get_child(-1).rotation.y = i * PI / 7.0

func spiders() -> Array:
	return helpers.filter(func(h: Node3D) -> bool: return h is Minion and h.whose == "spider")

## Every so often another one, as long as there are fewer than four.
func _brood(delta: float) -> void:
	if more("spiders") <= 0.0 or spiders().size() >= int(tuning.hatch_most):
		return
	_hatch_wait -= delta
	if _hatch_wait > 0.0:
		return
	_hatch_wait = float(tuning.hatch_every)
	var s := _add_spider(_hatchery_at() + Vector3(0, 0, 0.6))
	var hall := _hall()
	s.post = hall[randi_range(mini(8, hall.size() - 1), maxi(0, hall.size() - 5))]
	sound.play("splosh", 1.7)
	spray(s.position + Vector3.UP * 0.2, Vector3.UP, Color("e8e4d4"), 8, true)

func _add_troll() -> void:
	var hall := _hall()
	_add_helper("troll", hall[hall.size() - 5])

func _add_grub(i: int) -> void:
	if i == 0:
		var bowl := Shapes.prop("nest")
		bowl.position = _nest
		things.add_child(bowl)
	var g := Grub.new()
	g.house = house
	g.fallen = fallen
	g.nest = _nest
	g.position = _nest + Vector3(0, 0, 0.3 * i)
	g.delivered.connect(_to_nest)
	things.add_child(g)

func _add_kobold() -> void:
	var k := Kobold.new()
	k.house = house
	k.position = house.standing(house.loot_at + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2)))
	k.laden = 14.0 if _brought else 0.0
	things.add_child(k)
	_home_kobolds.append(k)

func _add_mender(i: int) -> void:
	var hall := _hall()
	var m := Mender.new()
	m.house = house
	m.traps = traps
	m.busy = _busy
	m.tuning = tuning
	m.of = kin.gremlin
	m.post = hall[clampi(hall.size() / 2 + 4 * i, 0, hall.size() - 3)]
	m.hammered.connect(func() -> void: sound.play("thud", 1.7))
	m.mended.connect(func(t: Trap) -> void:
		sound.play("drop")
		pop("Good as new", t.position, "ffd890"))
	things.add_child(m)
	m.doll.face(_any_face(i).merged(kin.gremlin.face, true))
	menders.append(m)

func _add_ant(i: int) -> void:
	var a := Ant.new()
	a.house = house
	a.scraps = scraps
	a.finds = _found
	a.patience = int(float(tuning.ant_gear_after) * Engine.physics_ticks_per_second)
	a.brought.connect(_take_gear)
	a.speed = float(tuning.ant_speed) + more("ant_speed")
	a.position = house.standing(house.loot_at + Vector3(-1, 0, (i % 3) - 1))
	a.delivered.connect(func(n: int) -> void:
		scrap += n
		sound.play("coin", 1.3))
	things.add_child(a)


## Hired in the middle of a night: he walks in from Henrietta's side, and starts.
func _move_in(id: String) -> void:
	var n := int(run.hired.get(id, 0)) - 1
	match id:
		"cousin": _add_cousin(cousins.size())
		"hatchery": _hatch()
		"troll": _add_troll()
		"grub": _add_grub(n)
		"kobold": _add_kobold()
		"ant": _add_ant(n)
		"breakfast": nilbog.health = minf(nilbog.full, nilbog.health + float(market[id].gives.health))
		"rumour":
			if phase == "prep":
				clock += float(market[id].gives.prep)

const CLOTHES := ["pan1_apron", "pan1_arms", "pan3_pot", "pan5_plate", "pan8_legs", "rock1_bag", "rock1_arms", "rock3_pack", "rock5_hood", "rock5_jerkin", "rock8_goggles", "rock8_legs",
	"hex1_potions", "hex1_arms", "hex3_skull", "hex5_cape", "hex5_ribs", "hex8_antlers", "hex8_legs"]
const EXTRAS := ["apron", "bag", "pack", "potions", "cape"]   # go over the armour of another path

## What his levels dress him in: the armour of his strongest path, and the extras of all.
func outfit() -> Array:
	var first := "pan"
	for p in paths:
		if powers.points(p) > powers.points(first):
			first = p
	var king: bool = run.get("crowned", false)
	var on := []
	for piece: String in CLOTHES:
		var path := piece.get_slice("_", 0)
		var what := piece.get_slice("_", 1)
		if not powers.has(path.left(-1), int(path.right(1))):
			continue
		if what in EXTRAS and not (king and what == "cape") or path.left(-1) == first and not king:
			on.append(piece)
	if king:
		on += ["king_crown", "king_cape", "king_plate", "king_legs"]
	for it: Dictionary in worn:   # stolen things go over, or instead
		on = on.filter(func(p: String) -> bool: return not Items.all[it.id].hides.any(func(h: String) -> bool: return p.ends_with(h)))
	for it: Dictionary in worn:
		on.append("king_crown" if it.id == "crown" else "gear_" + it.id)
	return on

## Something to wear. He puts it on if he has nothing there yet.
func own(id: String, r := 1) -> Dictionary:
	run.made = int(run.made) + 1
	var it := Items.make(run.made, id, r)
	run.bag.append(it)
	if not run.worn.has(Items.slot(it)):
		run.worn[Items.slot(it)] = it.n
	_dress()
	return it

var worn: Array = []          # the items themselves
var _wears := {}              # everything they give, sets and all

func worn_in(slot: String) -> Dictionary:
	for it: Dictionary in worn:
		if Items.slot(it) == slot:
			return it
	return {}

func spare() -> Array:
	return run.bag.filter(func(it: Dictionary) -> bool: return it not in worn)

func poor() -> Array:
	return spare().filter(func(it: Dictionary) -> bool: return int(it.r) < 2 and not it.has("called") and Items.melts_for(it) > 0)

func wear(it: Dictionary) -> void:
	run.worn[Items.slot(it)] = it.n
	sound.play("pick")
	_dress()

func take_off(slot: String) -> void:
	run.worn.erase(slot)
	sound.play("drop")
	_dress()

## The rarest thing for every place; of two, the one that fills up a set.
## He gives it a name of his own. An empty one takes it away again.
func christen(it: Dictionary, called: String) -> void:
	called = called.strip_edges().left(NAME_LONG)
	if called == "":
		it.erase("called")
	else:
		it.called = called
	_save_bag()

const NAME_LONG := 28

func wear_best() -> void:
	for slot: String in Items.SLOTS:
		var best := worn_in(slot)
		for it: Dictionary in run.bag:
			if Items.slot(it) == slot and (best.is_empty() or _score(it) > _score(best)):
				best = it
		if not best.is_empty():
			run.worn[slot] = best.n
			_dress()
	sound.play("good")

func _score(it: Dictionary) -> float:
	var others := worn.filter(func(w: Dictionary) -> bool: return Items.slot(w) != Items.slot(it))
	return (4.5 if Items.all[it.id].from == "bone" else float(it.r)) + 0.8 * mini(2, int(Items.count(others).get(Items.all[it.id].get("set", ""), 0)))

func can_melt() -> bool:
	return phase not in ["prep", "raid"]

func melt(it: Dictionary) -> void:
	var bars := Items.melts_for(it)
	if not can_melt() or it in worn or bars == 0:
		return
	run.metal = int(run.metal) + bars
	run.bag.erase(it)
	sound.play("coin")

## "+3 metal": what these would melt into.
func melt_text(things_: Array) -> String:
	var sum: int = things_.reduce(func(n: int, it: Dictionary) -> int: return n + Items.melts_for(it), 0)
	return "nothing" if sum == 0 else "+%d metal" % sum

func melt_poor() -> void:
	for it: Dictionary in poor():
		melt(it)

## In the middle of a night the game is not saved, only the bag goes along.
func _save_bag() -> void:
	if can_melt():
		_save()

# --- the undead, and what they owe him ---

var undead: Dictionary = read_json("res://data/undead.json")

## Whose bones: somebody he has too few of, as long as there is one lying about.
func next_undead() -> String:
	var can: Array = undead.keys().filter(func(k: String) -> bool: return int(run.graves.get(k, 0)) > 0)
	if can.is_empty():
		return "fighter"
	can.sort_custom(func(a: String, b: String) -> bool:
		var x := mini(int(run.raised.get(a, 0)), int(tuning.undead_each))
		var y := mini(int(run.raised.get(b, 0)), int(tuning.undead_each))
		return x < y or x == y and int(run.graves[a]) > int(run.graves[b]))
	return can[0]

func undead_line() -> String:
	if run.bone_armour:
		return "Bone armour: yours."
	return "Bone armour, when you have raised %d of each: %s" % [int(tuning.undead_each), ", ".join(undead.keys().map(func(k: String) -> String: return "%ss %d" % [k, mini(int(run.raised.get(k, 0)), int(tuning.undead_each))]))]

func _count_undead(kind: String) -> void:
	run.graves[kind] = maxi(0, int(run.graves.get(kind, 0)) - 1)
	run.raised[kind] = int(run.raised.get(kind, 0)) + 1
	if run.bone_armour or undead.keys().any(func(k: String) -> bool: return int(run.raised.get(k, 0)) < int(tuning.undead_each)):
		return
	run.bone_armour = true
	for id: String in Items.all:
		if Items.all[id].from == "bone":
			own(id, 4)
	sound.play("good", 0.7)
	pop("BONE ARMOUR!", nilbog.position + Vector3.UP * 0.8, "f4ecd4")
	spray(nilbog.position + Vector3.UP, Vector3.UP, Color("f4ecd4"), 40, true)
	say("nilbog", words.bonearmour.pick_random())

func minion_price() -> int:
	return maxi(1, int(tuning.minion_bones) - int(more("minion_cheap")))

func minions_most() -> int:
	return int(tuning.minions_most) + int(more("minions")) + int(powers.has("hex", 7)) + int(powers.has("hex", 9))

func open_bag(back: Callable) -> void:
	ui.close()
	var bag := Bag.new()
	bag.left.connect(func() -> void:
		bag.queue_free()
		sound.play("pick")
		_save_bag()
		back.call())
	bag.other.connect(func(page: String) -> void:
		bag.queue_free()
		_save_bag()
		open_sheet(back, page))
	bag.open(self)

## Nilbog as he looks now, slowly turning.
func _mirror(size := Vector2i(300, 220), near := false) -> Control:
	var box := SubViewportContainer.new()
	box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var view := SubViewport.new()
	view.size = size
	view.own_world_3d = true
	view.transparent_bg = true
	box.add_child(view)
	var him := Figure.new()
	view.add_child(him)
	him.build({"figure": "goblin", "height": 1.02, "tool": "pan"})
	him.outfit(outfit())
	_show_pan(him)
	him.aura(0 if near else powers.points("hex"))
	him.face(face())
	him.rotation.y = -0.5
	if not near:
		him.show_rock(rocks[rock_rank()])
	if near:   # only from side to side: it is his face that matters
		him.outfit([])
		him._pan.hide()
		var t := him.create_tween().set_loops()
		t.tween_property(him, "rotation:y", 0.7, 2.2).set_trans(Tween.TRANS_SINE)
		t.tween_property(him, "rotation:y", -0.7, 2.2).set_trans(Tween.TRANS_SINE)
	else:
		him.create_tween().set_loops().tween_property(him, "rotation:y", TAU, 9.0).as_relative()
	for l in [[Vector3(-0.6, 0.6, 0), "ffc890", 1.6], [Vector3(-0.3, -2.4, 0), "8098d0", 0.9]]:
		var light := DirectionalLight3D.new()
		light.rotation = l[0]
		light.light_color = Color(l[1])
		light.light_energy = l[2]
		view.add_child(light)
	var c := Camera3D.new()
	c.position = Vector3(0, 0.95, 3.4)
	c.rotation.x = -0.09
	c.fov = 27
	if near:
		c.position = Vector3(0, 0.84, 2.6)
		c.rotation.x = -0.02
		c.fov = 17
	view.add_child(c)
	return box

## A hero drops a piece of what he wears: a light on the floor, and its name.
func _drop_gear(who: Hero) -> void:
	var can := gear.keys().filter(func(id: String) -> bool:   # Brannick's helmet falls from Brannick, and nobody else
		return gear[id].from == who.get_meta("cls") and id != "crown" and (not gear[id].has("who") or String(gear[id].who) in who.title))
	if can.is_empty() or randf() > float(tuning.gear_chance) * (1.0 + more("luck")) * (float(tuning.room_gear) if room else 1.0):
		return
	lay_gear(can.pick_random(), who.position, Items.roll(int(run.night), more("luck"), float(tuning.luck_each_night)))

func lay_gear(id: String, where: Vector3, r := 1) -> void:
	var shine: String = Items.ranks[r].color
	var c := house.cell(where)
	if not house.grid.is_in_boundsv(c) or house.grid.is_point_solid(c):
		c = house.door_cell
	var n := Node3D.new()
	n.position = house.at(c)
	n.set_meta("gear", id)
	n.set_meta("r", r)
	n.set_meta("since", Engine.get_physics_frames())
	n.add_child(Shapes.part({"shape": "cylinder", "size": [0.5, 0.05, 0.5], "at": [0, 0.03, 0], "color": shine, "glow": 1.5}))
	var beam := Shapes.part({"shape": "cylinder", "size": [0.14, 3.0, 0.14], "at": [0, 1.5, 0], "color": shine}).duplicate()
	beam.material_override = Cave.glow().duplicate()
	beam.material_override.albedo_color = Color(Color(shine) * 0.5, 0.6)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(beam)
	var l := Label3D.new()
	l.text = gear[id].name
	l.font_size = 40
	l.pixel_size = 0.006
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = Color(shine)
	l.outline_size = 12
	l.position.y = 0.7
	n.add_child(l)
	things.add_child(n)
	_found.append(n)
	sound.play("pick", 0.7)

func _pick_gear(all := false) -> void:
	for n: Node3D in _found.duplicate():
		if all or n.position.distance_to(nilbog.position) < 1.0:
			_take_gear(n)

## He picks it up, or an ant brings it home.
func _take_gear(n: Node3D) -> void:
	_found.erase(n)
	n.queue_free()
	var it := own(n.get_meta("gear"), n.get_meta("r"))
	sound.play("good", 1.4)
	pop("%s: %s" % [Items.rank(it), gear[it.id].name], n.position + Vector3.UP * 0.5, Items.ranks[int(it.r)].color)

## He heals only once the fungus farm or the healing room is dug: slowly where nobody is near, fast beside healing spores, whoever is there.
func healing() -> float:
	var level := maxi(int(run.rooms.get("farm", 0)), int(run.rooms.get("infirmary", 0)))
	if level == 0:
		return 0.0
	var rate := (float(tuning.nilbog_mends_per_second) + more("mend")) * (1.0 + 0.5 * (level - 1))
	for s: Vector3 in house.spores:
		if nilbog.position.distance_to(s) < float(tuning.spore_reach):
			return rate * float(tuning.spore_mends) * house.strength(s)
	for h in heroes:
		if h.is_up() and h.position.distance_to(nilbog.position) < float(tuning.quiet_reach):
			return 0.0
	return rate

func _dress() -> void:
	worn = run.bag.filter(func(it: Dictionary) -> bool: return int(run.worn.get(Items.slot(it), -1)) == int(it.n))
	_wears = Items.total(worn)
	nilbog.full = float(tuning.nilbog_health) + more("health")
	nilbog.mends = 0.0
	nilbog.walk = float(tuning.walk_speed) + more("walk")
	nilbog.dash_more = 1.0 + more("dash")
	nilbog.throws = 1.0 + more("rock_haste")
	nilbog.quick = 1.0 + more("pan_haste")
	nilbog.health = minf(nilbog.health, nilbog.full)
	nilbog.doll.outfit(outfit())
	for t: Trap in traps.values():
		look_after(t)
	nilbog.doll.face(face())
	_show_pan(nilbog.doll)
	nilbog.doll.aura(powers.points("hex"))
	ui.portrait.sit(outfit(), face())

# --- traps ---

func unlocked() -> Array:
	return traps_data.keys().filter(func(k: String) -> bool: return (room or int(traps_data[k].night) <= int(run.night) + 1) and (not traps_data[k].has("room") or run.rooms.has(traps_data[k].room)))

## What he can take in hand, by what it is for: [[what for, [traps]]], always all of it.
const GROUPS := ["hold", "hurt", "shoot", "shove", "brew"]
var _last_of := {}      # group -> what he took of it last

func group_of(k: String) -> String:
	return "brew" if k == "spores" else String(traps_data[k].group)

func bar() -> Array:
	var all := offers()
	return GROUPS.map(func(g: String) -> Array: return [g, all.filter(func(k: String) -> bool: return group_of(k) == g)])

## One key for each group: the first time what he took last, then the next, and round again.
func pick_group(i: int) -> void:
	var of: Array = bar()[i][1]
	if of.is_empty():
		return
	if chosen in of:
		if of.size() > 1:
			choose(of[(of.find(chosen) + 1) % of.size()])
	else:
		var k: String = _last_of.get(GROUPS[i], of[0])
		choose(k if k in of else of[0])

## All there is to place: the traps, and healing spores.
func offers() -> Array:
	var list := unlocked()
	if run.rooms.has("farm"):
		list.append("spores")
	return list

## What it is paid with, and how much: every thing has one price.
func price(kind: String) -> Array:
	if kind == "spores":
		return ["mushrooms", int(tuning[kind + "_cost"])]
	return ["bones", int(traps_data[kind].bones)] if traps_data[kind].has("bones") else ["scrap", roundi(int(traps_data[kind].cost) * crowded() * rent() * (1.0 - more("bulk")))]

## The more traps stand in the house, the dearer the next one.
func crowded() -> float:
	return 1.0 + float(tuning.crowd) * maxi(0, traps.size() - int(tuning.crowd_after))

func price_text(kind: String) -> String:
	return "%d %s" % [price(kind)[1], price(kind)[0]]

func pay(kind: String) -> void:
	var p := price(kind)
	set(p[0], int(get(p[0])) - p[1])

## What he owns between two nights, for the row of small pictures.
func wealth() -> Array:
	return [["scrap", _purse()]] + ([["metal", int(run.metal)]] if forge.lit() else []) + [["bones", int(run.bones)], ["mushrooms", int(run.mushrooms)], ["eggs", int(run.eggs)]]

func choose(kind: String) -> void:
	if is_instance_valid(_moving):   # changed his mind: it never left
		_moving.visible = true
	_moving = null
	chosen = "" if kind == chosen else kind
	if chosen != "":
		_last_of[group_of(chosen)] = chosen
	_menu_trap = null
	_ghost.hide()
	_ring(0.5)
	ui.close_menu()
	_last = Vector2i(-9, -9)
	for c in _ghost.get_children():
		_ghost.remove_child(c)
		c.queue_free()
	if traps_data.has(chosen):
		var t := Trap.new()
		t.setup(chosen, traps_data[chosen], Vector2i.ZERO)
		t.set_physics_process(false)
		_ghost.add_child(t)
		if t.data.has("size"):
			_ring(1.35)
	_pace()

func _ring(wide: float) -> void:
	_ghost.mesh.inner_radius = wide - 0.06
	_ghost.mesh.outer_radius = wide

## Time slows while a trap is in hand during a raid.
func _pace() -> void:
	Engine.time_scale = tuning.slow_time if (chosen != "" and _holding or ui.menu_open()) and phase == "raid" else 1.0

func aim() -> Vector2i:
	return house.cell(aim_at())

## What the mouse points at, at that height above the floor.
func aim_at(high := 0.0) -> Vector3:
	var m := mouse
	var from := camera.project_ray_origin(m)
	var way := camera.project_ray_normal(m)
	if absf(way.y) < 0.001:
		return Vector3(-9, 0, -9)
	return from - way * (from.y - high) / way.y

func can_pay(kind: String) -> bool:
	return int(get(price(kind)[0])) >= int(price(kind)[1])

## The trap that lies on that square, whichever of its squares it is.
func trap_at(c: Vector2i) -> Trap:
	return traps.get(c, covered.get(c))

func _cover(t: Trap, on: bool) -> void:
	for c: Vector2i in t.covers():
		if on:
			covered[c] = t
		else:
			covered.erase(c)

var covered := {}           # every square of the big ones -> trap; traps holds only their first
var _long_way := false        # R: a long one in hand lies the other way

## How a thing in hand can lie with its first square there: as it is turned, or the other way. Nothing if neither works.
func _lies(kind: String, c: Vector2i) -> Variant:
	var d: Dictionary = traps_data.get(kind, {})
	for way: bool in [_long_way, not _long_way]:
		if Trap.squares(d, c, way).all(func(q: Vector2i) -> bool: return is_free(q)):
			return way
	return null

static func middle(all: Array) -> Vector3:
	var sum := Vector2.ZERO
	for c: Vector2i in all:
		sum += Vector2(c)
	sum /= all.size()
	return Vector3(sum.x, 0, sum.y)

func on_wall(kind: String) -> bool:
	return traps_data.has(kind) and traps_data[kind].has("wall")

## Is there room for that kind here? Wall things want a wall, and a side of it to hang on.
func fits(kind: String, c: Vector2i, face := Vector2i.ZERO) -> bool:
	if not on_wall(kind):
		return _lies(kind, c) != null
	return not traps.has(c) and house.can_hang(c, face if face != Vector2i.ZERO else house.face_of(c))

## Where the thing in hand would go: [square, face].
func spot() -> Array:
	if not on_wall(chosen):
		return [aim(), Vector2i.ZERO]
	var near := wall_at(1.8, mouse, _used())
	return near if near else [Vector2i(-9, -9), Vector2i.ZERO]

## The side of a wall under the mouse, [square, face]: follows the line from the camera until it meets earth or floor.
## Where something stands or hangs already: the next one goes beside it.
func _used() -> Dictionary:
	var out := traps.duplicate()
	if _moving:
		out.erase(_moving.cell)
	return out

func wall_at(reach: float, m := mouse, taken := {}) -> Array:
	var from := camera.project_ray_origin(m)
	var way := camera.project_ray_normal(m)
	if way.y > -0.05:
		return []
	var p := from + way * maxf(0.0, (from.y - WALL_TOP) / -way.y)
	var before := house.cell(p)
	if house.tile(before) == "#":   # on top of the wall: the side that is nearest and can be seen
		return house.wall_near(p, reach, way, taken)
	while p.y > 0.0:
		p += way * 0.04
		var c := house.cell(p)
		if c != before and house.tile(c) == "#":
			var f := before - c
			if f in House.SIDES and house.can_hang(c, f) and not taken.has(c):
				return [c, f]
			return house.wall_near(p, reach, way, taken)
		before = c
	return house.wall_near(p, reach, way, taken)

## The trap under the mouse, on the floor or on a wall.
func trap_here() -> Trap:
	if on_wall(chosen):   # with a wall thing in hand only what he really points at, on a wall: to combine the two
		for t: Trap in traps.values():
			if t.face != Vector2i.ZERO and camera.unproject_position(t.position + Vector3.UP * 0.75).distance_to(mouse) < 24.0:
				return t
		return null
	if trap_at(aim()):
		return trap_at(aim())
	var near := wall_at(0.7)
	return traps.get(near[0]) if near else null

func is_free(c: Vector2i) -> bool:
	var there := trap_at(c)
	return house.can_place(c) and (there == null or there == _moving and there.data.has("size")) and not patches.has(c)

func place(kind: String, c: Vector2i, face := Vector2i.ZERO) -> bool:
	if _moving:
		return _put_down(c, face)

	if phase not in ["prep", "raid"] or kind not in offers() or not fits(kind, c, face) or not can_pay(kind):
		sound.play("bad", 1.5)
		return false
	pay(kind)
	if kind == "spores":
		_add_patch(c, float(tuning.spores_hold))
		sound.play("splosh")
	else:
		_add_trap(kind, c, face)
		sound.play("drop")
	return true

func _add_trap(kind: String, c: Vector2i, face := Vector2i.ZERO, way: Variant = null) -> Trap:
	var t := Trap.new()
	t.setup(kind, traps_data[kind], c)
	t.turned = way if way != null else _lies(kind, c) == true
	_hang(t, c, face)
	look_after(t)
	t.bitten.connect(func() -> void:
		if phase == "raid":
			sound.play("gore")
			_strike_all(t))
	things.add_child(t)
	traps[c] = t
	return t

func _hang(t: Trap, c: Vector2i, face: Vector2i) -> void:
	t.cell = c
	t.position = middle(t.covers())
	if t.data.has("size"):
		t.rotation.y = PI / 2 if t.turned else 0.0
		_cover(t, true)
	if t.data.has("wall"):
		t.face = face if face != Vector2i.ZERO else house.face_of(c)
		t.position = house.hook(c, t.face)
		t.rotation.y = atan2(t.face.x, t.face.y)

func _add_patch(c: Vector2i, left: float) -> void:
	var p := Spore.new()
	p.cell = c
	p.position = house.at(c)
	p.full = float(tuning.spores_hold)
	p.left = left
	things.add_child(p)
	patches[c] = p
	house.spores.append(p.position)   # cousins and Murphy go there too

## Whoever gets better beside healing mushrooms uses them up.
func _use_patches(delta: float) -> void:
	for p: Spore in patches.values():
		var used := 0.0
		if nilbog.up() and nilbog.health < nilbog.full and nilbog.position.distance_to(p.position) < float(tuning.spore_reach):
			used += healing() * delta
		for c: Cousin in cousins:
			if is_instance_valid(c) and c.health < c.full and c.position.distance_to(p.position) < float(tuning.spore_reach):
				used += float(tuning.cousin_mends) * delta
		if used > 0.0 and p.use(used):
			patches.erase(p.cell)
			house.spores.erase(p.position)
			pop("Used up", p.position, "a0d8a0")
			p.queue_free()

## Nothing is lost by taking a trap away, except what mending it would cost.
func sale(t: Trap) -> int:
	return int(t.worth() * rent() * (1.0 - more("bulk"))) - (mend_cost(t) if t.state == "broken" else 0)

## In hand, to be put down on another square for nothing.
func pick_up(t: Trap) -> void:
	choose("")
	choose(t.kind)
	_moving = t
	t.visible = false
	sound.play("pick")

func _put_down(c: Vector2i, face := Vector2i.ZERO) -> bool:
	if trap_at(c) and trap_at(c) != _moving:
		combine_menu(trap_at(c))
		return false
	if (c != _moving.cell or _moving.data.has("size")) and not fits(_moving.kind, c, face) or on_wall(_moving.kind) and not house.can_hang(c, face if face != Vector2i.ZERO else house.face_of(c)):
		sound.play("bad", 1.5)
		return false
	var lies: Variant = _lies(_moving.kind, c)
	traps.erase(_moving.cell)
	_cover(_moving, false)
	_moving.turned = lies == true
	_hang(_moving, c, face)
	traps[c] = _moving
	sound.play("drop")
	choose("")
	return true

func sell(c: Vector2i) -> void:
	var t := trap_at(c)
	if t:
		scrap += sale(t)
		bones += t.bones()
		_cover(t, false)
		t.queue_free()
		traps.erase(t.cell)
		sound.play("pick")
	elif patches.has(c):
		mushrooms += int(patches[c].left >= patches[c].full)
		house.spores.erase(patches[c].position)
		patches[c].queue_free()
		patches.erase(c)
		sound.play("pick")

func mend_cost(t: Trap) -> int:
	return int(t.worth() * float(tuning.repair))

func mend(t: Trap) -> bool:
	if t.state == "broken" and scrap < mend_cost(t):
		return false
	if t.state == "broken":
		scrap -= mend_cost(t)
	t.mend()
	sound.play("drop")
	return true

## How much harder they hit: gear, smith, magic, and eight in a hundred for every level of his workshop.
func trap_harm() -> float:
	return float(tuning.trap_harm) * (1.0 + more("trap_damage") + float(tuning.work_harm) * trap_work())

func trap_work() -> int:
	return int(run.rooms.get("workshop", 0))

func trap_magic() -> int:
	return powers.points("hex")

func look_after(t: Trap) -> void:
	t.haste = 1.0 + more("reset") + float(tuning.work_quick) * trap_work()
	t.dress(trap_work(), trap_magic())

## What his workshop and his magic do for every trap, in words.
func trap_says() -> String:
	var out := []
	if trap_work() > 0:
		out.append("Workshop lvl %d: +%d%% harm, ready %d%% sooner" % [trap_work(), roundi(float(tuning.work_harm) * trap_work() * 100), roundi(float(tuning.work_quick) * trap_work() * 100)])
	var m := trap_magic()
	if m > 0:
		out.append("Magic %d: +%d%% harm%s%s%s" % [m, roundi(float(paths.hex.gives.trap_damage) * m * 100), ", half of them overlook it" if m >= Trap.HIDDEN else "", ", counts as two in a chain" if m >= Trap.DOUBLE else "", ", sets itself again" if m >= Trap.SELF else ""])
	return "\n".join(out)

## The small menu on a trap. The raid goes on, slowly.
func trap_menu(t: Trap) -> void:
	_menu_trap = t
	var again := func(done: bool) -> void:
		if done:
			trap_menu(t)
	var buttons := []
	if can_join(t, chosen):
		var with: String = chosen
		buttons.append(["Combine with %s   %s\n%s" % [String(traps_data[with].name).to_lower(), price_text(with), _makes(t, with)], func() -> void: again.call(combine(t, with)), not can_pay(with)])
	elif traps_data.has(chosen) and why_not(t, chosen):
		buttons.append(["Combine\n" + why_not(t, chosen), func() -> void: pass, true])
	buttons.append(["Pick it up and move it", func() -> void:
		_close_menu()
		pick_up(t)])
	if t.state != "set":
		var cost := mend_cost(t) if t.state == "broken" else 0
		buttons.append(["Mend   %d scrap" % cost, func() -> void: again.call(mend(t)), scrap < cost])
	buttons.append(["Take it away   +%d scrap" % sale(t), func() -> void:
		_close_menu()
		sell(t.cell), phase == "raid" and t.state == "set" and t.wait > 0.0])
	ui.menu(camera.unproject_position(t.position), name_of(t), buttons)
	_pace()

func _close_menu() -> void:
	_menu_trap = null
	ui.close_menu()
	_pace()

const NOISES := {"spikes": "thud", "glue": "splosh", "feathers": "throw", "marbles": "hop", "goose": "honk", "shrooms": "splosh", "floor": "thud", "chili": "throw", "boneshooter": "throw", "icicles": "gore", "falsehoard": "drop", "mimic": "clang", "saw": "swish", "keg": "slam", "eels": "zap", "pickle": "splosh", "bell": "bell"}

func _spring(t: Trap, first: Hero) -> void:
	t.sprung()
	for d: Dictionary in t.parts():
		if d.has("fuse"):   # everybody stops to look; it all goes off later
			sound.play("pick")
			for who in heroes:
				if who.is_up() and who.position.distance_to(t.position) < d.lure:
					who.slow(0.5, d.fuse + 0.3)
					who.stun(d.fuse * (2.0 if who.data.has("sturdy") else 1.0))   # nobody is above gold
					pop("Ooh!", who.position, "ffe080")
			return
	_strike_all(t, first)

## Everything on that square goes off. What holds them comes first, what throws them last.
func _strike_all(t: Trap, first: Hero = null) -> void:
	if first == null:
		for who in heroes:   # whoever had his nose in it
			if who.is_up() and who.position.distance_to(t.position) < 0.6:
				first = who
				break
	var all := t.kinds()
	all.sort_custom(func(a: String, b: String) -> bool: return _rank(a) < _rank(b))
	for kind: String in all:
		var d: Dictionary = traps_data[kind]
		if d.has("range"):
			_reach_out(t, kind, d)
			continue
		sound.play(NOISES[kind])
		if d.has("cloud"):
			var c: Dictionary = d.cloud
			var many := trap_harm() * t.boost
			Hero.by = kind
			powers.fumes(t.position, c.seconds, c.rate * many, c.size, c.linger, c.get("fire", false), d.get("kind", "poison"))
		var area: float = d.get("area", 0.0)
		if kind == "keg":
			_blast(t.position, area)
			_shake = maxf(_shake, 0.7)
		for who in heroes.duplicate():
			if who == first or area > 0.0 and who.is_up() and who.position.distance_to(t.position) < area:
				_strike(t, who, kind)

## The nearest hero that kind can get at from there. A thief with his arms full goes first.
func _in_reach(t: Trap, d: Dictionary) -> Hero:
	var best: Hero = null
	var least := INF
	for h in heroes:
		var far := h.position.distance_to(t.position)
		if not h.is_up() or h.unseen() or h.data.has("ducks") and not h.is_slow() or far > float(d.range) or far < float(d.get("near", 0.0)) or not d.has("lob") and not house.sees(t.position, h.position):
			continue
		if h.carrying():
			far -= 10.0
		if far < least:
			best = h
			least = far
	return best

func _reach_out(t: Trap, kind: String, d: Dictionary) -> void:
	var foe := _in_reach(t, d)
	if foe == null:
		return
	sound.play(NOISES[kind])
	if not d.has("flies"):
		_strike(t, foe, kind)
		return
	var s := Shot.new()
	s.looks = d.flies
	s.speed = d.speed
	s.lob = d.has("lob")
	s.who = foe
	s.from = t.position + Vector3(t.face.x, 0, t.face.y) * 0.25 + Vector3.UP * 0.85
	s.house = house
	s.heroes = heroes
	s.through = float(d.range) + 1.0 if d.has("through") else 0.0
	var been := [0]      # so many it has been through: each takes some of the edge off
	s.landed.connect(func(at: Vector3, who: Hero) -> void:
		if not is_instance_valid(t) or phase != "raid":
			return
		var share := maxf(0.3, pow(float(d.get("through", 1.0)), been[0]))
		been[0] += 1
		var area: float = d.get("area", 0.0)
		if area > 0.0:
			sound.play("splosh")
			spray(at + Vector3.UP * 0.3, Vector3.UP, Color("e8f4ff" if d.flies == "frost" else "7a9a30" if d.has("lob") else "d8c8a0"), 12)
		for h in heroes.duplicate():
			if h == who or area > 0.0 and h.is_up() and h.position.distance_to(at) < area:
				_strike(t, h, kind, share))
	things.add_child(s)

func _rank(kind: String) -> int:
	var d: Dictionary = traps_data[kind]
	return 0 if d.has("slow") or d.has("hold") else 2 if d.has("shove") else 1

# --- recipes ---

func recipe_id(kinds: Array) -> String:
	var all := traps_data.keys()
	kinds = kinds.duplicate()
	kinds.sort_custom(func(a: String, b: String) -> bool: return all.find(a) < all.find(b))
	return "+".join(kinds)

func can_join(t: Trap, kind: String) -> bool:
	return traps_data.has(kind) and kind in unlocked() and why_not(t, kind) == ""

func _join(t: Trap, kind: String) -> void:
	var r: Dictionary = recipes.get(recipe_id(t.kinds() + [kind]), {})
	t.join(kind, traps_data[kind], float(r.get("boost", maxf(1.0, t.boost))))

func name_of(t: Trap) -> String:
	if t.twin == null:
		return t.data.name
	var id := recipe_id(t.kinds())
	if recipes.has(id):
		return recipes[id].name
	var names_ := t.parts().map(func(d: Dictionary) -> String: return String(d.name).to_lower())
	var all := ", ".join(names_.slice(0, -1)) + " and " + String(names_[-1])
	return all.left(1).to_upper() + all.substr(1)

## Wall things go with wall things, and nothing goes with a spoon that needs room to swing.
func _same_place(a: String, b: String) -> bool:
	return on_wall(a) == on_wall(b) and traps_data[a].has("range") == traps_data[b].has("range") and not traps_data[a].has("lob")

func why_not(t: Trap, kind: String) -> String:
	if t.data.has("size") or traps_data[kind].has("size"):
		return "The big ones stand alone"
	if kind in t.kinds():
		return "Two of the same don't mix"
	if t.data.has("trick") or traps_data[kind].has("trick"):
		return "Gold stands alone, or nobody believes it"
	if t.kinds().size() >= 3:
		return "Three on one square is the most"
	if not _same_place(t.kind, kind):
		return "One is for the wall, one for the floor"
	return "Mend it first" if t.state != "set" else ""

func _makes(t: Trap, kind: String) -> String:
	var id := recipe_id(t.kinds() + [kind])
	if not recipes.has(id):
		return "All go off together" if t.twin else "Both go off together"
	return "Makes: " + String(recipes[id].name) if id in run.recipes else "Makes: something NEW..."

## A trap that is being moved, put down on another one.
func combine_menu(t: Trap) -> void:
	var it := _moving
	var no := "Take one that is nothing else yet" if it.twin else why_not(t, it.kind)
	_menu_trap = t
	ui.menu(camera.unproject_position(t.position), "%s and %s" % [name_of(t), name_of(it).to_lower()], [
		["Combine them\n" + (no if no else _makes(t, it.kind)), func() -> void:
			_close_menu()
			merge(t), no != ""],
		["Put it back", func() -> void:
			_close_menu()
			choose("")]])
	_pace()

## What it was worth comes back, and pays for the joining.
func merge(t: Trap) -> bool:
	var it := _moving
	if it == null or it == t or it.twin or not can_join(t, it.kind):
		return false
	scrap += sale(it)
	if not combine(t, it.kind):
		scrap -= sale(it)
		return false
	traps.erase(it.cell)
	_cover(it, false)
	it.queue_free()
	_moving = null
	choose("")
	return true

## The trap in hand goes on top of one that stands there.
func combine(t: Trap, kind: String) -> bool:
	if not can_join(t, kind) or not can_pay(kind):
		sound.play("bad", 1.5)
		return false
	pay(kind)
	_join(t, kind)
	sound.play("clang", 1.3)
	_learn(t)
	return true

func _learn(t: Trap) -> void:
	var id := recipe_id(t.kinds())
	if not recipes.has(id) or id in run.recipes:
		return
	run.recipes.append(id)
	powers.gain(float(tuning.recipe_xp))
	sound.play("good", 1.2)
	pop("New recipe: %s!" % recipes[id].name, t.position + Vector3.UP * 0.4, "ffd860")
	spray(t.position + Vector3.UP * 0.5, Vector3.UP, Color("ffd860"), 20, true)
	say("nilbog", recipes[id].says)

func _strike(t: Trap, who: Hero, kind: String, share := 1.0) -> void:
	var d: Dictionary = traps_data[kind]
	Hero.by = kind
	var stuck := who.is_slow()
	var many := who.chain(kind, 2 if t.magic >= Trap.DOUBLE else 1, tuning, float(tuning.chain_most) + more("chain"))
	best_chain = maxf(best_chain, many)
	if d.has("slow"):
		who.slow(d.slow, (float(d.slow_seconds) + more("slow_seconds")))
	if d.has("hold"):
		who.sink(d.hold)
	if d.has("stun"):
		who.stun(d.stun)
	if d.has("sting"):
		who.ail(float(d.sting.rate) * t.boost * trap_harm(), d.sting.seconds, d.get("kind", "plain"))
	var nerve: float = d.morale
	if kind == "feathers":
		who.doll.feather()
		if stuck:
			nerve = d.stuck_morale
	if many > 1.0 and not d.has("small"):
		if who.paid < int(tuning.chain_pays):   # or sixty traps are a mint
			who.paid += 1
			powers.gain(tuning.chain_xp)
			_drop_scrap(who.position, int(tuning.chain_scrap))
		if _proud_wait <= 0.0:
			_proud_wait = 11.0
			say("nilbog", d.proud.pick_random())
	many *= share * t.boost * (d.get("sturdy", 1.0) if who.data.has("sturdy") else 1.0) * trap_harm() * (float(tuning.curse_harm) if who.cursed > 0.0 else 1.0) * (1.0 + more("bruise") if who.bruised > 0.0 else 1.0)
	if many >= 1.6:
		pop("CHAIN x%.1f" % many, who.position + Vector3.UP * 1.2, "ffc040")
	if kind in ["goose", "mimic", "bell"]:
		_shake = 0.5 if kind == "bell" else 0.25
	if float(d.damage) > 0.0:
		bleed(who.position, Vector3.UP, 1.0)
		who.flinch(0.2)
	who.hurt(float(d.damage) * many, nerve * many, false, d.get("kind", "plain"))
	if d.has("shove"):
		who.shove(d.shove)
	if d.has("kind") and who.is_up() and who.fills(d.kind, damage[d.kind], tuning):
		_tip_over(who, d.kind, maxf(float(d.damage), 6.0) * many)

## Enough of one kind has got to him: each kind has its own way of showing it.
func _tip_over(who: Hero, kind: String, harm: float) -> void:
	pop(damage[kind].pop, who.position + Vector3.UP * 0.35, damage[kind].color)
	spray(who.position + Vector3.UP * 0.8, Vector3.UP, Color(damage[kind].color), 16, true)
	match kind:
		"blunt":
			who.stun(1.2)
		"pierce":
			who.ail(harm * 0.2, 4.0, "pierce")
		"slash":
			who.hurt(harm, 0.0, false, "slash")
		"fire":
			who.ail(harm * 0.25, 4.0, "fire")
		"ice":
			who.freeze(float(tuning.freeze_seconds))
			sound.play("zap", 0.6)
		"lightning":
			who.stun(0.5)
			_jump(who, harm * 0.6)
		"acid":
			who.soften(float(tuning.soft_seconds), float(tuning.soft))
		"poison":
			who.slow(0.5, 3.0)
			who.ail(harm * 0.2, 4.0, "poison")
		"evil":
			who.scare(1.8)
		"good":
			if who.soak("good") > 1.2:
				who.hurt(harm, 0.0, false, "good")
			else:
				who.hurt(0.0, 16.0, false, "good")

## From him to the two nearest.
func _jump(from: Hero, harm: float) -> void:
	var near := heroes.filter(func(h: Hero) -> bool: return h != from and h.is_up() and h.position.distance_to(from.position) < float(tuning.arc_reach) and house.sees(from.position, h.position))
	near.sort_custom(func(a: Hero, b: Hero) -> bool: return a.position.distance_to(from.position) < b.position.distance_to(from.position))
	sound.play("zap", 1.2)
	for h: Hero in near.slice(0, 2):
		_arc(from.position + Vector3.UP * 0.8, h.position + Vector3.UP * 0.8)
		h.hurt(harm, 3.0, false, "lightning")

func _arc(a: Vector3, b: Vector3) -> void:
	var line := MeshInstance3D.new()
	var m := ImmediateMesh.new()
	m.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var up := camera.global_basis.y * 0.035
	for i in 9:
		var p := a.lerp(b, i / 8.0)
		if i % 8 > 0:
			p += Vector3(randf_range(-0.16, 0.16), randf_range(-0.16, 0.16), randf_range(-0.16, 0.16))
		m.surface_add_vertex(p + up)
		m.surface_add_vertex(p - up)
	m.surface_end()
	line.mesh = m
	line.material_override = Shapes.material("fff6a0", 3.0).duplicate()
	line.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	things.add_child(line)
	line.create_tween().tween_callback(line.queue_free).set_delay(0.16)

func spray(where: Vector3, way: Vector3, color: Color, n: int, bright := false) -> void:
	var p := CPUParticles3D.new()
	p.position = where
	p.amount = n
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.5
	p.direction = way + Vector3.UP * 0.6
	p.spread = 35
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.5
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = 0.4
	p.color = color
	if bright:
		p.mesh = QuadMesh.new()
		p.mesh.size = Vector2(0.12, 0.12)
		p.material_override = Cave.glow()
	else:
		p.mesh = SphereMesh.new()
		p.mesh.radius = 0.045
		p.mesh.height = 0.09
		p.mesh.radial_segments = 6
		p.mesh.rings = 3
		p.material_override = Shapes.material(color.to_html(false))
	things.add_child(p)
	p.emitting = true
	var t := p.create_tween()
	t.tween_interval(1.0)
	t.tween_callback(p.queue_free)

static var _bloods := {}
var _spilt := 0.0

static func _blood(n: int) -> StandardMaterial3D:
	if not _bloods.has(n):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://textures/floor/blood%d.png" % n)
		m.albedo_color = Color("5a0606")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.5      # still wet
		_bloods[n] = m
	return _bloods[n]

## Blood on the floor stays for the night; the oldest goes first.
func _splat(where: Vector3, big: float) -> void:
	var s := MeshInstance3D.new()
	s.mesh = PlaneMesh.new()
	s.mesh.size = Vector2.ONE * clampf(big * randf_range(1.0, 1.5), 0.5, 2.6)
	s.material_override = _blood(randi() % 4)
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spilt = fmod(_spilt + 0.0004, 0.012)     # each a hair higher than the last, or they flicker
	s.position = Vector3(where.x + randf_range(-0.2, 0.2) * big, 0.024 + _spilt, where.z + randf_range(-0.2, 0.2) * big)
	s.rotation.y = randf() * TAU
	things.add_child(s)
	_splats.append(s)
	while _splats.size() > 120:
		var old: Variant = _splats.pop_front()
		if is_instance_valid(old):
			old.queue_free()

func bleed(who: Vector3, way: Vector3, big: float) -> void:
	spray(who + Vector3.UP * 0.9, way, Color("7a0a0a"), int(10 * big), false)
	_splat(who + way * 0.3, big)

## A word or a number that floats up and fades.
var _tangle := 0.0

## Two names on top of each other can't be read: the one behind steps up.
func _untangle(delta: float) -> void:
	_tangle -= delta
	if _tangle > 0.0:
		return
	_tangle = 0.12
	var taken: Array[Rect2] = []
	var all: Array = heroes.filter(func(h: Hero) -> bool: return h._name != null and h._name.visible)
	all.sort_custom(func(one: Hero, two: Hero) -> bool: return camera.global_position.distance_squared_to(one.position) < camera.global_position.distance_squared_to(two.position))
	for h: Hero in all:
		var at := camera.unproject_position(h.position + Vector3.UP * float(h._name.get_meta("low")))
		var step := maxf(4.0, at.y - camera.unproject_position(h.position + Vector3.UP * (float(h._name.get_meta("low")) + 0.34)).y)
		var half_ := h._name.text.length() * step * 0.3
		var place := Rect2(at.x - half_, at.y - step * 0.5, half_ * 2.0, step)
		var up := 0
		while up < 4 and taken.any(func(r: Rect2) -> bool: return r.intersects(place)):
			up += 1
			place.position.y -= step
		taken.append(place)
		h._name.position.y = lerpf(h._name.position.y, float(h._name.get_meta("low")) + 0.34 * up, 0.5)

var _pops := []      # the words that are in the air

func pop(text: String, where: Vector3, color: String, icon := "") -> void:
	_pops = _pops.filter(func(p: Variant) -> bool: return is_instance_valid(p) and not p.is_queued_for_deletion())
	var row := 0
	for p: Label3D in _pops:
		if where.distance_squared_to(p.get_meta("at")) < 1.7:
			if p.text == text and not text.substr(0, 1).is_valid_int():
				return      # one "Armour gone!" is enough for a whole crowd
			row = maxi(row, int(p.get_meta("row")) + 1)
	row %= 5
	var l := Label3D.new()
	l.set_meta("at", where)
	l.set_meta("row", row)
	_pops.append(l)
	if icon != "":
		var i := Sprite3D.new()
		i.texture = load("res://textures/damage/%s.png" % icon)
		i.pixel_size = 0.005
		i.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		i.no_depth_test = true
		i.offset = Vector2(-44 - 20 * text.length(), 0)
		l.add_child(i)
		i.create_tween().tween_property(i, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN)
	l.text = text
	l.font_size = 72
	l.outline_size = 18
	l.pixel_size = 0.005
	l.modulate = Color(color)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = where + Vector3(randf_range(-0.3, 0.3), 1.7 + 0.36 * row, 0)
	things.add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y + 0.9, 0.8)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.8).set_ease(Tween.EASE_IN)
	t.tween_callback(l.queue_free)

## Every hit shows a number in the colour of its kind, with a small picture; a plain one has none.
func show_hit(n: float, kind: String, much: float, where: Vector3) -> void:
	var text := "%d" % maxi(1, roundi(n)) if much >= 0.1 else "no use"
	if much >= 1.3:
		text += "!"
	pop(text, where, damage[kind].color if much >= 0.1 else "a8a098", "" if kind == "plain" else kind)

## Somebody's blow, bolt or bomb on Nilbog himself.
func _hit_him(n: float, kind: String) -> void:
	if not nilbog.up() or nilbog._dash > 0.0:
		return
	nilbog.hurt(n)
	pop("-%d" % maxi(1, roundi(n)), nilbog.position, damage[kind].color if kind != "plain" else "ffb0a0", "" if kind == "plain" else kind)
	match kind:
		"ice":
			nilbog.chilled = tuning.chill_seconds
		"poison":
			nilbog.sick = tuning.venom_seconds
			nilbog.sick_rate = n * 0.2

## Who looks where he walks? Rookies hardly, veterans often. Nobody sees a hidden one, or what hangs on a wall.
func _look_out() -> void:
	for h in heroes:
		if not h.is_up() or h.data.has("beast") or h.data.has("boneless") or h._fear > 0.0 or h.tumbling > 0.0:
			continue
		for c: Vector2i in h.ahead():
			if trap_at(c) and not h.wary.has(c) and trap_at(c).ready_to_go() and not trap_at(c).data.has("range") and not trap_at(c).data.has("trick"):
				var keen := clampf((float(h.level.skill) - float(tuning.wary_from)) * float(tuning.wary), 0.0, 0.9) * (0.5 if trap_at(c).magic >= Trap.HIDDEN else 1.0)
				if h.data.has("sees"):     # elves: magic hides nothing from them, and they step in no porridge
					keen = 1.0 if "glue" in trap_at(c).kinds() else maxf(keen, float(h.data.sees))
				h.beware(c, keen)

func _mind_traps(delta: float) -> void:
	for h in heroes.duplicate():
		if not h.is_up():
			continue
		var c := house.cell(h.position)
		if h.tumbling > 0.0 or trap_at(c) == null or not trap_at(c).ready_to_go() or h.position.distance_to(house.at(c)) >= (0.5 if h.pushed > 0.0 else 0.35):
			continue
		var t := trap_at(c)
		if h.data.get("epic", {}).has("blink") and h.blink(float(h.data.epic.blink), int(h.data.epic.blink_far)):
			spray(house.at(c) + Vector3.UP * 0.8, Vector3.UP, Color("a060ff"), 20, true)
			spray(h.position + Vector3.UP * 0.8, Vector3.UP, Color("a060ff"), 20, true)
			sound.play("zap", 1.5)
			continue
		if not t.data.has("range") and not t.data.has("trick") and h.tumble():
			sound.play("swish", 0.7)
			spray(h.position + Vector3.UP * 0.2, Vector3.UP, Color("c8a878"), 14, true)
			continue
		if h.data.has("disarm") and randf() < h.data.disarm * h.level.skill * (0.5 if t.magic >= Trap.HIDDEN else 1.0):
			_unhook(t, h)
		elif not t.data.has("range") and not t.data.has("trick"):
			_spring(t, h)
	for t: Trap in traps.values():
		if t.is_queued_for_deletion():   # a rogue has it in his bag
			continue
		if t.data.has("trick") and t.ready_to_go():
			_lure(t)
		if t.data.has("range") and t.state == "set":   # loading or not: a rogue unhooks it
			for h in heroes:   # a rogue can reach up and unhook it
				if t.data.has("wall") and h.is_up() and h.data.has("disarm") and h.position.distance_to(t.position) < 1.0 and randf() < delta * h.data.disarm * h.level.skill * (0.5 if t.magic >= Trap.HIDDEN else 1.0):
					_unhook(t, h)
					break
			if t.ready_to_go() and t.parts().any(func(d: Dictionary) -> bool: return _in_reach(t, d) != null):
				_spring(t, null)
		if t.state == "disarmed" and nilbog.up() and t.position.distance_to(nilbog.position) < tuning.rearm_reach and t.touch(delta):
			sound.play("drop")

# --- the raid ---

const NO_RACE := ["king", "dwarf", "elf"]     # these two have always been what they are

## Fixed pairs at first; from the fifth night on any of them may do any job.
func _race_for(cls: String, called: String) -> String:
	var d: Dictionary = heroes_data[cls]
	if called != "" or cls in NO_RACE or d.has("epic") or not d.has("figure"):
		return ""
	var n := int(run.night) + 1
	if room or n < int(tuning.races_from) or randf() > float(tuning.races_often):
		return ""
	return races.keys().filter(func(r: String) -> bool: return n >= int(tuning.races_mix) or cls in races[r].pairs).reduce(func(a: String, b: String) -> String: return b if a == "" or randf() < 0.5 else a, "")

## The same trade, done by somebody of another shape.
func of_race(cls: String, race: String) -> Dictionary:
	var d: Dictionary = heroes_data[cls]
	if race == "" and cls in ["dwarf", "elf"]:    # only the habits: the body is theirs already
		d = d.duplicate()
		d.race = cls
		d.merge(races[cls].habit)
		return d
	if race == "":
		return d
	var r: Dictionary = races[race]
	d = d.duplicate(true)
	d.name = "%s %s" % [r.name, String(d.name).to_lower()]
	d.race = race
	for k: String in ["health", "morale", "speed", "height", "voice"]:
		d[k] = float(d[k]) * float(r[k])
	for k: String in r.resist:
		d.resist[k] = float(d.get("resist", {}).get(k, 1.0)) * float(r.resist[k])
	d.lines = d.lines + r.lines + r.lines
	d.shape = {"wide": r.wide, "head": r.head, "off": r.off, "on": r.on, "extra": r.get("extra", "")}
	d.merge(r.habit)
	return d

func enter(cls: String, level: String, called := "", known := {}) -> Hero:
	var h := Hero.new()
	var lv: Dictionary = levels[level].duplicate()
	lv.rank = level
	lv.power *= 1.0 if room else float(tuning.gentle[mini(int(run.night), tuning.gentle.size() - 1)])   # the first nights are for learning
	lv.power *= 1.0 + 0.25 * _round + float(tuning.tougher_each_night) * int(run.night) + float(tuning.tougher_faster) * pow(int(run.night), 2.0)
	lv.power *= 1.0 if room else 1.0 - hangover()
	lv.tough = float(tuning.tough)
	lv.quick = 1.0 + float(tuning.quicker_each_night) * (0 if room else int(run.night))
	h.setup(of_race(cls, known.get("race", "") if known else _race_for(cls, called)).merged(known, true), lv, house, called)
	h.nilbog = nilbog
	h.reached_loot.connect(_on_loot)
	h.beaten.connect(_on_beaten)
	h.cast.connect(_on_cast)
	h.helpers = helpers
	h.called.connect(_on_called)
	h.dodged.connect(func() -> void:
		pop("WALKS ROUND THE TRAP", h.position + Vector3.UP * 0.7, "ffe020")
		if not run.get("told_dodge", false):   # once in a run, in full
			run.told_dodge = true
			say("henrietta", words.dodge_told)
		spray(h.position + Vector3.UP * 1.9, Vector3.UP, Color("ffe020"), 12, true)
		sound.play("pick", 1.8)
		if randf() < 0.25:
			call_out(h.title, words.dodged.pick_random(), h.data.voice, h.data.get("voiced", "")))
	h.shown.connect(func() -> void:
		pop(words.epic_seen.pick_random(), h.position, "60d8c8")
		spray(h.position + Vector3.UP * 0.8, Vector3.UP, Color("60d8c8"), 24, true))
	h.ached.connect(func(n: float, kind: String, much: float) -> void: show_hit(n, kind, much, h.position))
	h.swiped.connect(func(hit: bool) -> void:
		if not hit or not h._foe is Nilbog:
			sound.play("hit" if hit else "swish", 1.3))
	h.undressed.connect(func(what: String, line: String) -> void:
		h.doll.take_off(what, things)
		sound.play("clang", 0.7)
		call_out(h.title, line, h.data.voice, h.data.get("voiced", "")))
	h.battered.connect(_on_battered)
	h.hit_nilbog.connect(func(n: float) -> void:
		if nilbog.up():
			_hit_him(n, h.data.get("kind", "plain"))
			if more("thorns") > 0.0:
				Hero.by = "thorns"
				h.hurt(more("thorns"), 0.0, true)
			bleed(nilbog.position, (nilbog.position - h.position).normalized(), 0.6)
			_shake = maxf(_shake, 0.2)
			sound.play("hit", 0.85))
	h.gone.connect(_on_gone)
	h.snooped.connect(_on_snooped)
	h.look_for = tuning.snoop_seconds
	h.set_meta("revive", 0.0)
	h.set_meta("cls", cls)
	h.set_meta("zap", 4.0)
	things.add_child(h)
	heroes.append(h)
	h.plan(house.looks_at, tuning.curious)
	if h.data.has("hungry"):
		h.look_for *= float(h.data.hungry)
	_rumour(h)
	return h

## He has had a look around, and something has gone into his pocket. Beat him and it comes back.
func _on_snooped(who: Hero, id: String) -> void:
	if id == "@trick":
		_tricked(who)
		return
	call_out(who.title, words.snoop[id].pick_random(), who.data.voice, who.data.get("voiced", ""))
	sound.play("pick", 0.8)
	match id:
		"kitchen":
			who.health = minf(who.health_full, who.health + who.health_full * 0.3)
			who.morale = minf(who.morale_full, who.morale + who.morale_full * 0.3)
			return
		"farm":
			who.pocket = {"what": "mushroom", "many": mini(mushrooms, 1)}
			mushrooms -= who.pocket.many
		"workshop":
			who.pocket = {"what": "scrap", "many": mini(scrap, 10)}
			scrap -= who.pocket.many
		"nursery":
			who.pocket = {"what": "golden egg", "many": mini(eggs, 1)}
			eggs -= who.pocket.many
			house.show_eggs(eggs)
		"library":      # some things are better not read
			who.morale = maxf(1.0, who.morale - who.morale_full * 0.25)
			return
		"infirmary":
			who.health = minf(who.health_full, who.health + who.health_full * 0.5)
			return
		"armory":       # dressed again, in better things than his own
			who.health = minf(who.health_full, who.health + who.health_full * 0.2)
			who.morale = who.morale_full
			return
		"alchemy":      # he touched it
			spray(who.position + Vector3.UP, Vector3.UP, Color("ffa040"), 24, true)
			sound.play("slam", 1.2)
			Hero.by = "bomb"
			who.hurt(minf(who.health - 1.0, who.health_full * 0.25), 0.0, true, "fire")
			return
	if who.pocket.many > 0:
		pop("-%d %s" % [who.pocket.many, who.pocket.what], who.position, "ff8060")
		say("henrietta", words.snooped[0 if id == "nursery" else 1])

func false_gold() -> Array:
	return traps.values().filter(func(t: Trap) -> bool: return t.data.has("trick") and t.state == "set" and t.visible)

## Word gets around: with more false gold in the house, more of them go looking for it straight from the door.
func _rumour(h: Hero) -> void:
	var gold := false_gold()
	if h.data.has("hunts") or h.data.has("king") or randf() >= minf(float(tuning.rumour_most), float(tuning.rumour) * gold.size()):
		return
	var t: Trap = gold.pick_random()
	h.fooled.append(t)
	h.fool(t, float(t.data.seconds))
	call_out(h.title, words.rumour.pick_random(), h.data.voice, h.data.get("voiced", ""))

func _on_battered(who: Hero, t: Trap) -> void:
	sound.play("hit", 0.7)
	spray(t.position + Vector3.UP * 0.4, Vector3.UP, Color("e0b040"), 6)
	if t.batter(float(who.data.hit)):
		sound.play("slam", 1.1)
		spray(t.position + Vector3.UP * 0.4, Vector3.UP, Color("8a5a2c"), 24)
		call_out(who.title, words.broken_hoard.pick_random(), who.data.voice, who.data.get("voiced", ""))

## Whoever sees false gold goes there first. A rogue looks twice, sometimes.
func _lure(t: Trap) -> void:
	var far := float(t.data.lure) * (1.0 + float(tuning.lure_more) * (false_gold().size() - 1))   # the more of it, the better the story
	for h in heroes:
		if h.state != "in" or h._fear > 0.0 or h.data.has("hunts") or h.data.has("king") or h.trick or h.breaking or t in h.fooled or h.position.distance_to(t.position) > far or not house.sees(h.position, t.position):
			continue
		h.fooled.append(t)
		if h.data.has("disarm") and randf() < 0.5:
			continue
		h.fool(t, float(t.data.seconds))
		pop("Ooh!", h.position, "ffe080")

## A rogue and a trap. The good ones, and those with a name, now and then take it along. Beat him and its worth falls out of his bag.
func _unhook(t: Trap, h: Hero) -> void:
	h.stun(0.8)
	sound.play("pick", 0.7)
	var good: bool = h.level.has("gold") or h.title != h.data.name
	if not good or randf() >= float(tuning.trap_thief) or t.twin:
		t.spoil("disarmed")
		call_out(h.title, words.disarmed.pick_random(), h.data.voice, h.data.get("voiced", ""))
		return
	h.set_meta("bag", int(h.get_meta("bag", 0)) + t.worth())
	pop("%s: gone!" % t.data.name, t.position + Vector3.UP * 0.5, "ff8a70")
	traps.erase(t.cell)
	_cover(t, false)
	t.queue_free()
	call_out(h.title, words.pocketed.pick_random(), h.data.voice, h.data.get("voiced", ""))

func _tricked(who: Hero) -> void:
	var t := who.trick
	who.trick = null
	if not is_instance_valid(t) or not t.ready_to_go():
		return
	_spring(t, who)
	if who.is_up():
		who.smash(t, int(tuning.hoard_blows))
	call_out(who.title, (words.bitten if t.kind == "mimic" else words.tricked).pick_random(), who.data.voice, who.data.get("voiced", ""))
	for c in cousins:
		if c.inside == t:
			c.jump_out()
			pop(words.surprise.pick_random(), c.position, "ffe080")
			sound.play("honk", 0.7)

## Before the heroes come, every mimic gets a cousin, as long as there are any.
func _fill_mimics() -> void:
	for t: Trap in traps.values():
		if t.data.has("trick") and "mimic" in t.kinds():
			for c in cousins:
				if c.up():
					c.hide_in(t)
					break

func _give_back(who: Hero) -> void:
	if not who.booty.is_empty():
		var it := who.booty
		who.booty = {}
		run.held.erase(it)
		run.bag.append(it)
		_dress()
		pop("%s: back!" % gear[it.id].name, who.position + Vector3.UP * 0.6, Items.ranks[int(it.r)].color)
		sound.play("good", 1.4)
	if who.pocket.get("many", 0) < 1:
		return
	match who.pocket.what:
		"mushroom": mushrooms += who.pocket.many
		"scrap": scrap += who.pocket.many
		"golden egg":
			eggs += who.pocket.many
			house.show_eggs(eggs)
	pop("+%d %s" % [who.pocket.many, who.pocket.what], who.position, "ffd860")
	who.pocket = {}

## He cannot stay dead while Henrietta is near: that is her doing, and only she knows. But it costs him.
func _fell() -> void:
	say("henrietta", (words.out if at_home() else words.out_alone).pick_random())
	var lost := mini(scrap, maxi(5, int(scrap * float(tuning.fall_scrap))))
	if lost > 0:
		scrap -= lost
		for i in 3:
			_drop_scrap(nilbog.position, lost / 3 + (lost % 3 if i == 0 else 0), true)
		pop("-%d scrap" % lost, nilbog.position + Vector3.UP * 0.6, "ff8060")
	if nilbog.falls >= int(tuning.fall_gear):
		_strip()

## The third time, and every time after: whoever is near helps himself to what he wears. Beat him and it comes back.
func _strip() -> void:
	var by: Hero = null
	var near := float(tuning.fall_reach)
	for h in heroes:
		var far := h.position.distance_to(nilbog.position)
		if h.is_up() and far < near and h.booty.is_empty() and not h.data.has("beast") and not h.data.has("boneless"):
			near = far
			by = h
	if by == null or worn.is_empty():
		return
	var it: Dictionary = worn.pick_random()
	by.booty = it
	run.bag.erase(it)
	run.held.append(it)      # should this night never end, it is his again
	_dress()
	sound.play("curse", 0.9)
	pop("%s: gone!" % gear[it.id].name, nilbog.position + Vector3.UP * 1.2, "ff8060")
	call_out(by.title, words.stripped.pick_random(), by.data.voice, by.data.get("voiced", ""))

var _beam := MultiMeshInstance3D.new()
var _halo := OmniLight3D.new()
var _beam_at := 0.0

func _make_beam() -> void:
	_beam.multimesh = MultiMesh.new()
	_beam.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	var bead := SphereMesh.new()
	bead.radius = 0.055
	bead.height = 0.11
	bead.radial_segments = 8
	bead.rings = 4
	_beam.multimesh.mesh = bead
	_beam.multimesh.instance_count = 34
	_beam.material_override = Cave.glow().duplicate()   # a breath of gold, no lamp
	_beam.material_override.albedo_color = Color(0.9, 0.62, 0.2, 0.28)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.custom_aabb = AABB(Vector3.ONE * -60, Vector3.ONE * 120)
	_beam.hide()
	add_child(_beam)
	_halo.light_color = Color("ffd070")
	_halo.omni_range = 2.0
	_halo.light_energy = 0.45
	_beam.add_child(_halo)

## A thread of light from her nest to him: so one sees why he gets up again.
func _thread(delta: float) -> void:
	nilbog.helped = at_home()
	_beam.visible = not nilbog.up() and at_home()
	if not _beam.visible:
		return
	_beam_at += delta
	var from: Vector3 = house.henrietta.global_position + Vector3.UP * 0.5
	var to := nilbog.position + Vector3.UP * 0.25
	for i in _beam.multimesh.instance_count:   # beads of light, one after another, smaller at both ends
		var k := fposmod(float(i) / _beam.multimesh.instance_count + _beam_at * 0.35, 1.0)
		var side := Vector3(sin(i * 2.4 + _beam_at * 3.0), cos(i * 1.7 + _beam_at * 2.0), cos(i * 2.4)) * 0.09
		_beam.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * (0.35 + 0.65 * sin(k * PI)) * (0.6 + 0.4 * sin(i * 5.1))), from.lerp(to, k) + Vector3.UP * 1.3 * sin(k * PI) + side))
	_halo.position = nilbog.position + Vector3.UP * 0.8
	_halo.light_energy = 1.6 + 0.5 * sin(_beam_at * 5.0)

## Loose scrap that fell out of his pockets is anybody's.
func _scavenge() -> void:
	for s: Node3D in scraps.get_children():
		if not s.has_meta("fallen") or s.is_queued_for_deletion():
			continue
		for h in heroes:
			if h.is_up() and h.position.distance_to(s.position) < 0.7 and (h.pocket.is_empty() or h.pocket.what == "scrap"):
				h.pocket = {"what": "scrap", "many": int(h.pocket.get("many", 0)) + int(s.get_meta("amount"))}
				pop("+%d, his" % int(s.get_meta("amount")), h.position, "ff8060")
				s.queue_free()
				break

## Everybody who takes up room. Ants and grubs do not; who lies about, hides, runs for it or rolls does not either.
func _jostle(delta: float) -> void:
	var all := []
	for h in heroes:
		if h.is_up() and h.tumbling <= 0.0:
			all.append([h, 0.5 if h.data.has("king") else clampf(float(h.data.height) * 0.2, 0.2, 0.4), 0.25 if h._stun > 0.0 else 1.0])
	for c in cousins:
		if is_instance_valid(c) and c.up():
			all.append([c, 0.26, 1.0])
	for m in menders:
		if is_instance_valid(m):
			all.append([m, 0.24, 1.0])
	for k in _home_kobolds:
		if is_instance_valid(k) and k.visible:
			all.append([k, 0.2, 1.0])
	for m in things.get_children():
		if m is Minion and m.up() and not m.is_queued_for_deletion():
			all.append([m, 0.24 * float(m.kind.size), 0.5 if m.kind.has("stays") else 1.0])
	nilbog.squeezed = 0.0
	nilbog.against.clear()
	if nilbog.up() and nilbog._dash <= 0.0 and more("slip") <= 0.0:
		for b: Array in all:
			var far: float = b[0].position.distance_to(nilbog.position)
			if far >= b[1] + 0.26:
				continue
			if b[0] is Hero:   # a wall with a helmet on
				var to: Vector3 = (b[0].position - nilbog.position).slide(Vector3.UP)
				nilbog.against.append([to / far if far > 0.02 else Vector3.RIGHT, b[1] + 0.26 - far, b[0]])
			else:
				nilbog.squeezed = maxf(nilbog.squeezed, 0.5 * clampf((b[1] + 0.26 - far) / 0.25, 0.0, 1.0))
		all.append([nilbog, 0.26, 0.0])
	Crowd.part(all, house, delta)

func _on_gone(who: Hero) -> void:
	heroes.erase(who)
	if not who.booty.is_empty():   # he got away with it
		run.stolen.append(who.booty)
		run.held.erase(who.booty)
		who.booty = {}
	if who.slain and not who.data.has("boneless") and not who.has_meta("called") and more("grubs") > 0.0:
		who.bury.kill()   # he stays until he is fetched
		fallen.append(who)
	if who.henrietta and who.is_up():
		_taken = true
		house.bring_back()   # out of his arms before he is gone
		if phase == "raid":
			_finish(false)
	elif who.data.has("king") and who.is_up() and phase == "raid":
		_finish(false)   # an unbeaten king is no victory

func at_home() -> bool:
	return house.henrietta.get_parent() == house

func _on_loot(who: Hero) -> void:
	# She is in the air, or in another's arms: he stands there and waits for her.
	if who.data.get("wants", "") == "henrietta" and who.data.has("king") and not at_home():
		return
	sound.play("bad")
	if who.data.get("wants", "") == "henrietta" and at_home():
		who.grab(0, house.henrietta)
		say("henrietta", words.grabbed.pick_random())
		return
	if who.data.get("wants", "") == "eggs" and eggs > 0:
		_give_back(who)   # a mushroom falls out: her hands are full
		who.pocket = {"what": "golden egg", "many": mini(eggs, int(who.data.epic.eggs))}
		eggs -= who.pocket.many
		house.show_eggs(eggs)
		pop("-%d golden eggs" % who.pocket.many, who.position, "ff8060")
		who.grab(0)
		return
	var n := mini(loot, int(who.data.carry))
	loot -= n
	house.show_loot(loot, tuning.loot)
	who.grab(n)
	if n > 0:
		say("henrietta", words.stolen.pick_random())

func _let_go(who: Hero) -> void:
	loot += who.loot
	who.loot = 0
	house.show_loot(loot, tuning.loot)
	if who.henrietta:
		who.henrietta = false
		house.bring_back()
		say("henrietta", words.saved.pick_random())

func _on_beaten(who: Hero) -> void:
	var had_her := who.henrietta
	_dismiss(who)
	if who.data.has("explodes") and who.last == "fire":
		_bomb_off(who.position, float(who.data.hit) * sqrt(who.level.power) * 1.5)   # he had more in the bag
	_let_go(who)
	_give_back(who)
	if who.data.has("leaves") and randf() < float(who.data.leaves) * (0.25 if who.has_meta("called") else 1.0):   # what it could not let go of
		lay_gear(forge._kinds().pick_random(), who.position, maxi(2, Items.roll(int(run.night), more("luck"), float(tuning.luck_each_night))))
		pop(words.left_behind.pick_random(), who.position, "c8b0ff")
	if who.slain:
		sound.play("curse" if who.data.has("boneless") else "gore")
		if not who.data.has("boneless"):
			_splat(who.position, 2.2)
		if not who.counted and not who.data.has("boneless"):
			bones += int(tuning.bones_each)
			var whose: String = who.data.get("grave", who.get_meta("cls"))
			whose = whose if undead.has(whose) else "knight"
			if not who.data.has("beast"):
				run.graves[whose] = int(run.graves.get(whose, 0)) + 1
			pop("+%d bones" % int(tuning.bones_each), who.position + Vector3.UP * 0.3, "e8dcc0")
	else:
		sound.play("good")
		who.doll.take_off("pants", things)
	if not who.counted:
		who.counted = true
		beaten_count += 1
		_write_down(who)
		run.beat[who.get_meta("cls")] = int(run.beat.get(who.get_meta("cls"), 0)) + 1
		if beaten_count % int(tuning.egg_every) == 0:
			lay()
		powers.gain(float(tuning.kill_xp) * who.level.power)
		_owed += (int(who.data.scrap) + int(more("hero_scrap"))) * house_pays()
		_owed += int(who.get_meta("bag", 0))   # what he had unhooked and put in his bag
		who.set_meta("bag", 0)
		_drop_scrap(who.position, int(_owed))
		_owed -= int(_owed)
		if who.data.has("epic"):   # a legend leaves a legend
			lay_gear(who.data.epic.gear, who.position, Items.ranks.size() - 1)
			pop(words.epic_drop, who.position + Vector3.UP * 0.4, Items.ranks[-1].color)
			sound.play("good", 0.8)
		else:
			_drop_gear(who)
	if not who.slain and not who.risen and not who.data.has("king") and not who.data.has("beast"):
		for c in heroes:
			if c != who and c.is_up() and c.data.has("revive") and c.get_meta("revive") <= 0.0 and c.position.distance_to(who.position) < tuning.revive_reach:
				c.set_meta("revive", float(c.data.revive))
				who.rise()
				call_out(c.title, words.revived.pick_random(), c.data.voice, c.data.get("voiced", ""))
				return
	if not had_her and not who.slain:
		call_out(who.title, who.data.beaten.pick_random(), who.data.voice, who.data.get("voiced", ""))

## He throws it at where Nilbog stands now. It hurts whoever is there when it goes off, his own friends too.
func _toss(who: Hero) -> void:
	sound.play("throw", 0.7)
	_bomb(who.position, nilbog.position, float(who.data.hit) * sqrt(who.level.power))

func _bomb(from: Vector3, to: Vector3, hit: float) -> void:
	var b := Bomb.new()
	b.position = from
	b.to = Vector3(to.x, 0, to.z)
	b.wide = tuning.bomb_size
	b.fuse = tuning.bomb_fuse
	b.burst.connect(_bomb_off.bind(hit))
	things.add_child(b)

func _bomb_off(at: Vector3, hit: float) -> void:
	sound.play("slam", 0.75)
	_shake = maxf(_shake, 0.45)
	var wide: float = tuning.bomb_size
	_blast(at, wide)
	if nilbog.position.distance_to(at) < wide:
		_hit_him(hit, "fire")
	for n: Variant in helpers.duplicate():
		if is_instance_valid(n) and n.up() and n.position.distance_to(at) < wide:
			n.hurt(hit * 0.6)
	for h in heroes.duplicate():
		if h.is_up() and h.position.distance_to(at) < wide:
			h.flinch(0.3)
			Hero.by = "bomb"
			h.hurt(hit, 2.0, false, "fire")
	for t: Trap in traps.values():
		if t.state == "set" and t.position.distance_to(at) < wide * 0.7:
			t.spoil("disarmed")

const PUFF := preload("res://textures/puff.png")

## A flash, a ball of fire, a ring along the floor, stones, smoke, and a black patch that stays.
func _blast(at: Vector3, wide: float) -> void:
	var box := Node3D.new()
	box.position = Vector3(at.x, 0, at.z)
	things.add_child(box)
	var ball := func(size: float, color: Color, where: Vector3, grow_: float, lasts: float, solid: bool) -> void:
		var m := MeshInstance3D.new()
		var s := QuadMesh.new()
		s.size = Vector2.ONE * size * 2.8
		m.mesh = s
		m.position = where
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture = PUFF
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
		mat.render_priority = 0 if solid else 1   # the fire shines through its smoke
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_MIX if solid else BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_color = color
		m.material_override = mat
		box.add_child(m)
		m.scale = Vector3.ONE * 0.25
		var t := m.create_tween().set_parallel()
		t.tween_property(m, "scale", Vector3.ONE * grow_, lasts).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUINT)
		t.tween_property(mat, "albedo_color:a", 0.0, lasts * 0.75).set_delay(lasts * 0.25)
		if solid:
			t.tween_property(m, "position:y", where.y + 1.1, lasts)
	ball.call(wide * 0.5, Color(1.0, 0.9, 0.6, 0.9), Vector3.UP * 0.4, 1.0, 0.22, false)
	for i in 11:
		var a := i * TAU / 11.0 + randf()
		var out := Vector3(cos(a), 0, sin(a)) * wide * 0.4
		ball.call(wide * 0.3, Color(1.0, randf_range(0.28, 0.6), 0.1, 1.0), out + Vector3.UP * randf_range(0.25, 0.8), 1.0, randf_range(0.35, 0.55), false)
		ball.call(wide * 0.26, Color(0.16, 0.13, 0.12, 0.8), out * 0.8 + Vector3.UP * randf_range(0.5, 1.0), 1.5, randf_range(0.9, 1.5), true)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.86
	torus.outer_radius = 1.0
	ring.mesh = torus
	ring.position.y = 0.1
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.material_override = Cave.glow().duplicate()
	ring.material_override.albedo_color = Color(1.0, 0.6, 0.25, 0.9)
	box.add_child(ring)
	ring.scale = Vector3(0.2, 0.3, 0.2)
	var t := ring.create_tween().set_parallel()
	t.tween_property(ring, "scale", Vector3(wide, 0.3, wide), 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(ring.material_override, "albedo_color:a", 0.0, 0.3)
	var flash := OmniLight3D.new()
	flash.position.y = 1.2
	flash.light_color = Color("ffa040")
	flash.light_energy = 9.0
	flash.omni_range = wide * 4.0
	box.add_child(flash)
	flash.create_tween().tween_property(flash, "light_energy", 0.0, 0.4)
	spray(at + Vector3.UP * 0.3, Vector3.UP, Color(1.0, 0.6, 0.2), 40, true)
	spray(at + Vector3.UP * 0.2, Vector3.UP, Color(0.25, 0.19, 0.15), 26)
	var soot := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = wide * 0.55
	disc.bottom_radius = wide * 0.55
	disc.height = 0.012
	disc.radial_segments = 11
	soot.mesh = disc
	soot.position.y = 0.03
	soot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.03, 0.02, 0.02, 0.6)
	black.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	soot.material_override = black
	box.add_child(soot)
	var end := box.create_tween()
	end.tween_property(black, "albedo_color:a", 0.0, 6.0).set_delay(14.0)
	end.tween_callback(box.queue_free)

## A druid whistles, a summoner mumbles: somebody comes. Without him they do not stay.
func _on_called(who: Hero) -> void:
	var c: Dictionary = who.data.calls
	if phase != "raid" or heroes.filter(func(h: Hero) -> bool: return h.caller == who and h.is_up()).size() >= int(c.most):
		return
	var h := enter(c.what.pick_random(), "rookie")
	h.position = who.position
	h.caller = who
	h.set_meta("called", true)
	h.counted = true      # nothing to be had from those
	h.plan({}, 0.0)
	who.stun(0.7)
	who.doll.attack("cast", 0.35, 0.8)
	sound.play("curse", 1.3)
	spray(h.position + Vector3.UP * 0.5, Vector3.UP, Color(damage[who.data.get("kind", "evil")].color), 24, true)

func _minion_hit(h: Hero, m: Minion) -> void:
	sound.play("hit", 1.6)
	h.flinch(0.1)
	if m.kind.has("web"):
		h.slow(m.kind.web, m.kind.web_seconds)
	Hero.by = m.whose if m.kind.has("prop") else "bones"
	var harm := float(tuning.minion_damage) * float(m.kind.power) * (1.0 + more("hex") + more("minion_power"))
	if m.kind.has("smash"):   # a tree does not hit one man
		_shake = maxf(_shake, 0.25)
		sound.play("slam", 0.8)
		spray(h.position + Vector3.UP * 0.2, Vector3.UP, Color("9a7c4c"), 18)
		for other in heroes.duplicate():
			if other != h and other.is_up() and other.position.distance_to(h.position) < float(m.kind.smash):
				other.stun(float(m.kind.stun))
				other.hurt(harm, float(tuning.minion_morale) * float(m.kind.morale), true)
		h.stun(float(m.kind.stun))
	h.hurt(harm, float(tuning.minion_morale) * float(m.kind.morale), true, m.kind.get("kind", "plain"))

## Lives in the cellar, and only ever goes for heroes. Squashed, its sister comes the next night.
func _add_spider(at: Vector3) -> Minion:
	return _add_helper("spider", at)

func _add_helper(what: String, at: Vector3) -> Minion:
	var m := Minion.new()
	m.kind = tuning[what]
	m.whose = what
	m.nilbog = nilbog
	m.house = house
	m.heroes = heroes
	m.tuning = tuning
	m.position = at
	m.struck.connect(_minion_hit.bind(m))
	m.fell.connect(func(where: Vector3) -> void:
		helpers.erase(m)
		sound.play("splosh", 1.5)
		bleed(where, Vector3.UP, 0.8))
	things.add_child(m)
	helpers.append(m)
	return m

func _to_nest(who: Hero) -> void:
	_rotting.append([float(tuning.nest_seconds), int(tuning.nest_bones)])
	sound.play("splosh", 0.8)
	var t := who.create_tween()
	t.tween_property(who, "position:y", -0.9, float(tuning.nest_seconds))
	t.tween_callback(who.queue_free)

func _rot(delta: float) -> void:
	for r: Array in _rotting.duplicate():
		r[0] -= delta
		if r[0] <= 0.0:
			_rotting.erase(r)
			bones += r[1]
			pop("+%d bones" % r[1], _nest, "e8dcc0")
			sound.play("gore", 1.5)

# --- kobolds ---

func kobolds() -> int:
	return int(run.hired.get("kobold", 0))

## Who goes where: {place: how many}. An old save knew one place for all of them.
func going() -> Dictionary:
	var t: Dictionary = run.trip
	if t.has("to"):
		t = {String(t.to): int(t.many)}
	var left := kobolds()
	var out := {}
	for id: String in t:
		if trips.has(id) and left > 0 and int(t[id]) > 0:
			out[id] = mini(int(t[id]), left)
			left -= int(out[id])
	return out

func away() -> int:
	return going().values().reduce(func(a: int, b: int) -> int: return a + b, 0)

## n more go there, or come back if it is less than nothing. "" calls everybody home.
func send(id: String, n := 1) -> void:
	var t := going()
	if id == "":
		t = {}
	else:
		t[id] = clampi(int(t.get(id, 0)) + n, 0, int(t.get(id, 0)) + kobolds() - away())
		if t[id] == 0:
			t.erase(id)
	run.trip = t
	_save()

func open_trips(back: Callable) -> void:
	var go := func(id: String, n: int) -> void:
		send(id, n)
		sound.play("pick" if n > 0 else "drop")
		open_trips(back)
	var t := going()
	var home := kobolds() - away()
	var three := int(tuning.haul_from)
	var out_ := []
	var in_ := []
	for id: String in trips:
		var d: Dictionary = trips[id]
		var soon: bool = int(d.get("night", 1)) > int(run.night) + 1
		var n := int(t.get(id, 0))
		out_.append({"id": id, "icon": "things/" + id, "name": "%s: %d" % [d.name, n] if n > 0 else d.name, "says": "From night %d" % int(d.night) if soon else "%s. Lost: %d in 100. %s" % [d.text, roundi(float(d.risk) * 100), "TOGETHER: %s" % d.big if n >= three else "With %d: %s" % [three, d.big]],
			"off": soon or home == 0, "mark": n >= three, "go": go.bind(id, 1)})
		in_.append({"id": "back_" + id, "icon": "things/" + id, "name": "One back", "says": "Nobody goes there" if n == 0 else "%d of them go there" % n, "off": n == 0, "go": go.bind(id, -1)})
	Board.new().open(ui, "The Looting Party", "They leave before the heroes come, and are back in the morning. Most of them. %d together carry something big, %d carry it twice." % [three, three * 2], wealth(),
		[["Kobolds: %d. At home: %d. Click a place to send one more" % [kobolds(), home], out_], ["Call one back", in_]], {"name": "Done", "says": "Back to the evening", "go": back},
		[["All stay at home", go.bind("", 0), t.is_empty()]])

## In the morning. What they bring goes straight to what he has; the answer is what to say about it.
func party_back() -> String:
	var out := ""
	var t := going()
	for id: String in t.keys():
		var lost := 0
		var got := _from(trips[id], int(t[id]))
		lost = got[1]
		out += got[0]
		t[id] = int(t[id]) - lost     # the others go again tomorrow, until somebody says otherwise
		run.hired.kobold = kobolds() - lost
		_brought = true
	run.trip = t
	run.trip = going()
	return out

func _from(t: Dictionary, many: int) -> Array:
	var got := {"scrap": 0, "bones": 0, "mushrooms": 0, "eggs": 0}
	var things_ := []
	var lost := 0
	var home := 0
	for i in many:
		if randf() < float(t.risk):
			lost += 1
			continue
		for k: String in ["scrap", "bones", "mushrooms"]:
			if t.has(k):
				got[k] += randi_range(int(t[k][0]), int(t[k][1]))
		got.scrap += 2 * int(run.night) * int(t.has("scrap"))
		got.eggs += int(randf() < float(t.get("eggs", 0.0)))
		home += 1
		if randf() < float(t.get("gear", 0.0)):
			things_.append(own(forge._kinds().pick_random(), Items.roll(int(run.night), more("luck"), float(tuning.luck_each_night))))
	for together in home / int(tuning.haul_from):   # enough of them can carry something big
		for k: String in t.haul:
			if k == "gear":
				things_.append(own(forge._kinds().pick_random(), mini(Items.ranks.size() - 1, maxi(2, Items.roll(int(run.night) + 3, more("luck"), float(tuning.luck_each_night))))))
			else:
				got[k] = int(got.get(k, 0)) + int(t.haul[k])
	run.scrap = _purse() + got.scrap
	run.metal = int(run.metal) + int(got.get("metal", 0))
	for k: String in ["bones", "mushrooms", "eggs"]:
		run[k] = int(run[k]) + got[k]
	var say_ := got.keys().filter(func(k: String) -> bool: return got[k] > 0).map(func(k: String) -> String: return "%d %s" % [got[k], "golden eggs" if k == "eggs" and got[k] > 1 else "golden egg" if k == "eggs" else k])
	say_ += things_.map(func(it: Dictionary) -> String: return Forge.named(it))
	return ["\n\nThe kobolds are back from %s with %s.%s" % [String(t.name).to_lower(), ", ".join(say_) if say_ else "nothing but a good story", " " + (words.kobold_lost[0] if lost == 1 else words.kobold_lost[1] % lost) if lost else ""], lost]

# --- his face ---

func face_of(id: String) -> Array:
	return faces[id].of[int(run.face.get(id, 0)) % faces[id].of.size()]

func face() -> Dictionary:
	var out := {}
	for id: String in faces:
		out[id] = face_of(id)[1]
	return out

## Cousins look like each other, and like nobody else; always the same one the same.
func _any_face(n: int) -> Dictionary:
	var out := {}
	for id: String in faces:
		out[id] = faces[id].of[(n * 3 + id.length() + 1) % faces[id].of.size()][1]
	return out

var looks: Array = read_json("res://data/looks.json")

## A goblin to start from. What is not said stays as it is.
func look(n: int) -> Dictionary:
	var out := {}
	for id: String in looks[n].face:
		for i in faces[id].of.size():
			if faces[id].of[i][0] == looks[n].face[id]:
				out[id] = i
	return out

func open_mirror(back: Callable) -> void:
	ui.close()
	var p := Puddle.new()
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.left.connect(func() -> void:
		p.queue_free()
		sound.play("pick")
		back.call())
	p.open(self)

func _dismiss(who: Hero) -> void:
	for h in heroes.duplicate():
		if h.caller == who and h.is_up():
			h.morale = 0.0
			h.hurt(0.0, 0.0)

func _on_cast(who: Hero) -> void:
	if who.data.get("looks", "") == "bomb":
		_toss(who)
		return
	sound.play("swish" if who.data.has("looks") else "zap")
	var b := Bolt.new()
	b.position = who.position
	b.way = (nilbog.position - who.position).normalized()
	var kind: String = who.data.get("kind", "plain")
	if who.data.has("bolts"):
		kind = who.data.bolts[who.bolts % who.data.bolts.size()]
		who.bolts += 1
	b.speed = who.data.get("missile", tuning.bolt_speed)
	b.color = damage[kind].color
	b.looks = who.data.get("looks", "")
	b.damage = who.data.hit * sqrt(who.level.power)
	b.nilbog = nilbog
	b.house = house
	b.hit.connect(func(n: float) -> void:
		_hit_him(n, kind)
		sound.play("thud"))
	things.add_child(b)

var _glint := Cave.glow().duplicate() as StandardMaterial3D

func _drop_scrap(where: Vector3, amount: int, fell := false) -> void:
	var s := Shapes.prop("scrap")
	s.rotation.y = randf() * TAU
	var shine := MeshInstance3D.new()   # a glint, so that it can be found in the dark
	shine.mesh = QuadMesh.new()
	shine.mesh.size = Vector2(0.9, 0.9)
	shine.material_override = _glint
	shine.position.y = 0.2
	s.add_child(shine)
	var c := house.cell(where)
	if not house.grid.is_in_boundsv(c) or house.grid.is_point_solid(c):
		c = house.door_cell
	s.position = house.at(c) + Vector3(randf_range(-0.3, 0.3), 0.0, randf_range(-0.3, 0.3))
	s.set_meta("amount", amount)
	if fell:
		s.set_meta("fallen", true)
	scraps.add_child(s)

func _on_swung(from: Vector3, way: Vector3, blow := 0) -> void:
	if road:
		road.swung(way, blow)
		return
	sound.play("swish", 0.8 if blow == 2 else 1.1)
	var heavy := blow == 2
	var spin := heavy and powers.has("pan", 3)
	if spin:
		spray(from + Vector3.UP * 0.6, Vector3.UP, Color("ffa040"), 24, true)
	var many: float = tuning.pan_heavy if heavy else 1.0
	var landed := 0
	var far: float = float(tuning.pan_reach) + rank_gives("pan", "reach")
	var wave: float = rank_gives("pan", "wave") if heavy else 0.0
	if wave > 0.0:
		_wave(from, wave)
	for h in heroes.duplicate():
		var to: Vector3 = h.position - from
		if h.is_up() and to.length() < far + (0.7 if spin else 0.25 if heavy else 0.0) and (spin or to.length() < 0.5 or to.normalized().dot(way) > (0.0 if heavy else 0.2)) and house.sees(from, h.position):
			landed += 1
			bleed(h.position, way, 1.8 if heavy else 0.8)
			spray(h.position + Vector3.UP, -way, Color(pans[pan_rank()].color).lightened(0.3), 8 + 2 * pan_rank(), true)
			h.flinch(0.45 if heavy else 0.16)
			h.bruised = float(tuning.bruise_seconds)
			Hero.by = "pan"
			h.hurt(float(tuning.pan_damage) * many * (1.0 + more("pan_damage") + float(pans[pan_rank()].damage)), float(tuning.pan_morale) * many * (1.0 + more("pan_morale")), heavy, "blunt")
			imbue(h, float(tuning.pan_damage) * many * (1.0 + more("pan_damage") + float(pans[pan_rank()].damage)), "pan")
			powers.after_blow(h, heavy)
			if heavy and h.is_up():
				h.panned(float(tuning.pan_push) + more("pan_push") + rank_gives("pan", "push"))
				if rank_gives("pan", "stun") > 0.0:
					h.stun(rank_gives("pan", "stun"))
	if landed > 0:
		use_weapon("pan", landed)
		if nilbog.up():
			nilbog.health = minf(nilbog.full, nilbog.health + (more("leech") + rank_gives("pan", "leech")) * landed)
		var tool: Dictionary = pans[pan_rank()]   # each sounds and lands in its own way
		sound.play("slam" if heavy else "hit", tool.pitch)
		if heavy or pan_rank() >= 5:
			sound.play("clang", float(tool.pitch) * 0.8)
		nilbog.hold((0.09 if heavy else 0.045) * float(tool.stop))
		_shake = maxf(_shake, (0.3 if heavy else 0.1) * float(tool.shake))

## What a mythical pan does to everybody around, walls or not.
func _wave(from: Vector3, wide: float) -> void:
	spray(from + Vector3.UP * 0.4, Vector3.UP, Color("b850ff"), 36, true)
	for h in heroes.duplicate():
		if h.is_up() and h.position.distance_to(from) < wide:
			Hero.by = "pan"
			h.hurt(float(tuning.pan_damage) * (1.0 + more("pan_damage") + float(pans[pan_rank()].damage)), float(tuning.pan_morale), true, "evil")
			if h.slain and powers.has("pan", 7):   # the wave gets him before the pan does: that counts too
				nilbog.rage = 5.0

## The Lost & Found: what a beaten hero leaves behind, and she writes it down. Each thing once, until there is nothing new.
func _write_down(who: Hero) -> void:
	var cls: String = who.get_meta("cls")
	var of: Array = [cls] + ([who.data.race] if who.data.get("race", "") in found_things.things else [])
	var can := []
	for o: String in of:
		for i in found_things.things.get(o, []).size():
			if not run.book.any(func(e: Array) -> bool: return e[0] == o and int(e[1]) == i):
				can.append([o, i])
	if can.is_empty():
		return
	var pick: Array = can.pick_random()
	run.book.push_front([pick[0], pick[1], who.title, int(run.night) + 1])
	if _talk_left <= 0.0 and randf() < float(tuning.book_said):
		say("henrietta", found_things.said.pick_random())

func _book(back: Callable) -> void:
	ui.book(run.book.map(func(e: Array) -> Array: return found_things.things[e[0]][int(e[1])] + [e[2], int(e[3])]), found_things, back)

func say(who: String, text: String) -> void:
	if who == "henrietta":
		house.henrietta.talk(0.6 + text.length() * 0.035)
	call_out(NAMES[who], text, {"nilbog": 1.3, "henrietta": 1.9, "king": 0.9}[who], who)

func call_out(who: String, text: String, pitch: float, cast := "") -> void:
	ui.speech.text = "%s:  “%s”" % [who, text]
	_talk_left = maxf(clampf(text.length() * 0.07, 2.2, 5.0), sound.speak(text, pitch, cast) + 0.25)

var _same := []             # who and what is there
var _same_since := 0.0      # and for how long nothing of it has changed

## No night may go on for ever, whatever goes wrong: five minutes without anybody coming or going, and they give up.
func _enough(delta: float) -> void:
	var now := [heroes.size(), loot, _file.size(), _parties.size()]
	_same_since = _same_since + delta if now == _same else 0.0
	_same = now
	if _same_since < float(tuning.enough):
		return
	for h in heroes.duplicate():
		if _same_since > float(tuning.enough) + 30.0:    # he cannot even find the door
			_on_gone(h)
			h.queue_free()
		elif h.is_up():
			h.hurt(0.0, 99999.0, true)

func _raid(delta: float) -> void:
	_burn(delta)
	_enough(delta)
	_brood(delta)
	if _shout > 0.0:
		_shout -= delta
		if _shout <= 0.0:
			_scream()
	_party_wait -= delta
	_file_wait -= delta
	for h in heroes.duplicate():
		if h.data.has("revive"):
			h.set_meta("revive", h.get_meta("revive") - delta)
		if h.data.has("zap") and h.is_up() and h.level.has("cape"):   # a rookie can't yet
			h.set_meta("zap", h.get_meta("zap") - delta)
			if h.get_meta("zap") <= 0.0:
				for t: Trap in traps.values():
					if t.state == "set" and t.position.distance_to(h.position) < 3.0 and house.sees(h.position, t.position):
						t.spoil("broken")
						h.set_meta("zap", float(h.data.zap))
						h.stun(0.6)
						sound.play("zap", 0.7)
						break
		if h.henrietta and h.data.has("king"):
			Hero.by = "henrietta"
			h.hurt(4.0 * delta, 0)   # she pecks
	if not _file.is_empty():
		if _file_wait <= 0.0:
			_file_wait = tuning.file_gap_seconds
			var f: Array = _file.pop_front()
			var known := _regular(f[0])
			var h := enter(f[0], f[1], known.get("name", ""), known)
			if randf() < 0.5:
				call_out(h.title, h.data.lines.pick_random(), h.data.voice, h.data.get("voiced", ""))
	elif _keg_wait > 0.0 and is_instance_valid(_keg):
		pass      # nobody walks past a burning keg
	elif not _parties.is_empty():
		if _party_wait <= 0.0 or heroes.is_empty():
			_file = _parties.pop_front()
			_party_wait = nights[run.night].every * maxf(0.4, 1.0 - float(tuning.closer_each_night) * int(run.night))      # the word is out: they stand in line
	elif heroes.is_empty():
		if _featured:
			_finish(loot > 0)
			return
		_featured = true
		var f: Dictionary = nights[run.night].featured
		enter(f.class, f.level, f.name, {"outfit": 0})
		call_out(f.name, f.line, heroes_data[f.class].voice, heroes_data[f.class].get("voiced", ""))
	if phase == "raid" and loot <= 0 and heroes.all(func(h: Hero) -> bool: return h.loot == 0):
		_finish(false)   # all of it is out of the door

func _physics_process(delta: float) -> void:
	_proud_wait -= delta
	house.may_stroll = phase in ["prep", "raid"]
	if phase not in ["prep", "raid"]:
		return
	Tester.tick(self)
	for t: Trap in traps.values():
		if t.data.has("lob"):
			var foe := _in_reach(t, t.data)
			if foe:
				t.watch = foe.position
	_hands()
	_shoo()
	var near := 7.0
	house.henrietta.watch = Vector3.INF
	for h in heroes:   # she sees them coming
		if h.is_up() and h.position.distance_to(house.loot_at) < near:
			near = h.position.distance_to(house.loot_at)
			house.henrietta.watch = h.position
	if near < 2.2:
		house.henrietta.fuss(0.3)
	if _menu_trap and (not is_instance_valid(_menu_trap) or _menu_trap.position.distance_to(nilbog.position) > 9.0):
		_close_menu()
	_look_out()
	_mind_traps(delta)
	_epics(delta)
	_jostle(delta)
	_thread(delta)
	_scavenge()
	_use_patches(delta)
	_rot(delta)
	_pick_gear()
	if run.rooms.has("workshop"):
		_work_wait -= delta
		if _work_wait <= 0.0:
			_work_wait = float(tuning.workshop_every) / more("workshop")
			scrap += 1
	_boxers_wait -= delta
	if _boxers_wait <= 0.0 and _talk_left <= 0.0 and (run.worn.has("neck") or run.worn.has("body")):
		_boxers_wait = randf_range(45, 80)
		say("nilbog", words.boxers.pick_random())
	if phase == "prep":
		clock -= delta
		if clock <= 0.0:
			start_raid()
	else:
		nilbog.mends = healing()
		_raid(delta)

## Below 1 is closer.
func zoom_by(times: float) -> void:
	settings.zoom = clampf(float(settings.zoom) * times, NEAR, FAR)

## A step of an eighth, or as far as a hand drags it.
func turn_by(angle: float, step := false) -> void:
	_turned = (snappedf(_turned, PI / 4) + PI / 4 * signf(angle)) if step else _turned + angle

func _swing_round(delta: float) -> void:
	if phase == "title":
		_turned = TURN
	_yaw = lerpf(_yaw, _turned, minf(1.0, delta * 9.0 / Engine.time_scale))
	nilbog.turn = _yaw
	Shapes.yaw = _yaw

func _process(delta: float) -> void:
	_swing_round(delta)
	if phase in ["title", "card"]:
		_eye = nilbog.position
	_zoom = lerpf(_zoom, settings.zoom, minf(1.0, delta * 9.0 / Engine.time_scale))
	var goal := nilbog.position + Vector3(0, 11.2, 8.5).rotated(Vector3.UP, _yaw) * _zoom
	if phase == "title":   # down in the dirt, with him and the hoard in front
		goal = _film(delta)
	elif phase != "road":
		camera.rotation = Vector3(-0.92, _yaw, 0)
	# It swings around him; only his walking is followed softly
	if phase == "road":
		pass   # the road has its own
	elif phase in ["title", "card"]:
		camera.position = goal
	else:
		_eye = _eye.lerp(nilbog.position, minf(1.0, delta * 4.0))
		camera.position = goal - nilbog.position + _eye
	if phase == "raid":
		_untangle(delta)
	_shake = maxf(0.0, _shake - delta)
	camera.h_offset = randf_range(-1, 1) * _shake * 0.5 * float(settings.shake)
	camera.v_offset = randf_range(-1, 1) * _shake * 0.5 * float(settings.shake)
	_talk_left -= delta
	_chatter(delta)
	_small_talk(delta)
	if _told != "" and phase != _told:   # the page is gone: he may hear the rest of it all the same
		_told = ""
		if not settings.read_on or phase == "title":
			sound.hush()
	if _talk_left <= 0.0:
		if _talk.is_empty():
			ui.speech.text = ""
		else:
			var t: Array = _talk.pop_front()
			say(t[0], t[1])
	var on := phase in ["prep", "raid"]
	ui.till.visible = on
	ui.life(nilbog.health if nilbog.up() else 0.0, nilbog.full, on or phase == "road" and road.part >= 3 and nilbog.active)
	if on:
		ui.hotkeys.show_list(_actions())
		ui.hotkeys.due(maxi(0, powers.open()) + maxi(0, stat_left()))
	ui.level(powers.earned() + 1, powers.part_way(), maxi(0, powers.open()) + maxi(0, stat_left()), on)
	ui.weapon([[pans, pan_rank(), "Pan"], [rocks, rock_rank(), "Rock"], [spells, rank_of("spells"), "Magic"]], on)
	var boss: Array = heroes.filter(func(h: Hero) -> bool: return (h.data.has("king") or h.data.has("epic") and not h.unseen()) and h.is_up()) if on else []
	if boss.is_empty():
		ui.boss("", 0.0)
	else:
		ui.boss(boss[0].title, boss[0].health / boss[0].health_full)
	if not on or ui.menu_open():
		ui.info.tell("")
	var list := []
	if on:
		for g: Array in bar():
			list.append([g[0], g[1].map(func(k: String) -> Dictionary: return {"id": k, "cost": price(k)[1], "pay": price(k)[0], "can": can_pay(k), "on": k == chosen,
				"kind": traps_data[k].get("kind", "") if traps_data.has(k) else "", "wall": on_wall(k)})])
	elif phase == "road":
		list = road.tools()
	ui.tools(list)
	if not on:
		return
	var left := "They come in %d" % ceili(clock) if phase == "prep" else "Raid: %d to come" % (_file.size() + _parties.reduce(func(n: int, p: Array) -> int: return n + p.size(), 0) + int(not _featured) + heroes.size())
	ui.purse("Night %d" % (int(run.night) + 1), [["hoard", "%d of %d" % [loot, tuning.loot]], ["scrap", scrap], ["bones", bones], ["mushrooms", mushrooms], ["eggs", eggs]], left)
	ui.info.tell("" if ui.menu_open() else _hint())
	if chosen != "":
		var at := spot()
		var c: Vector2i = at[0]
		var can: Variant = _lies(chosen, c) if not on_wall(chosen) else null
		var lies: bool = can if can != null else _long_way
		_ghost.visible = house.grid.is_in_boundsv(c) and not ui.card_open()
		_ghost.position = (house.hook(c, at[1]) if on_wall(chosen) else middle(Trap.squares(traps_data.get(chosen, {}), c, lies))) + Vector3.UP * 0.05
		_ghost.rotation.y = atan2(at[1].x, at[1].y) if on_wall(chosen) else PI / 2 if lies else 0.0
		if on_wall(chosen):   # the ring lies on the floor in front of it
			_ghost.position += Vector3(at[1].x, 0, at[1].y) * 0.4
			_ghost.get_child(0).position.z = -0.4
		_ghost.material_override.albedo_color = Color("60ff80") if (fits(chosen, c, at[1]) or _moving and c == _moving.cell) and (_moving or can_pay(chosen)) else Color("ff5040")
		_ghost.material_override.emission = _ghost.material_override.albedo_color

## What a held button does: lays traps along the way, or keeps swinging.
func _hands() -> void:
	if phase not in ["prep", "raid"]:
		return
	_auto()
	if not _holding or chosen == "" or murphy:
		return
	var at := spot()
	var c: Vector2i = at[0]
	if c != _last:
		var first := _last == Vector2i(-9, -9)
		if on_wall(chosen) and not first:   # one click, one thing on the wall: the next free place is always beside it
			return
		_last = c
		if fits(chosen, c, at[1]) and can_pay(chosen) or first:
			place(chosen, c, at[1])

func nearest(reach: float) -> Hero:
	var best: Hero = null
	for h in heroes:
		var far := h.position.distance_to(nilbog.position)
		if h.is_up() and not h.unseen() and far < reach and house.sees(nilbog.position, h.position):
			best = h
			reach = far
	return best

## The hero under the mouse, if Nilbog can reach him with a rock.
func _pointed() -> Hero:
	if murphy:
		return null
	var at := aim_at()
	for h in heroes:
		if h.is_up() and not h.unseen() and h.position.distance_to(at) < 0.9 and h.position.distance_to(nilbog.position) < tuning.rock_reach and house.sees(nilbog.position, h.position):
			return h
	return null

## Fighting needs no button: the pan for who is close, rocks for the rest.
## The hero under the mouse goes first, then the nearest.
func _auto() -> void:
	if phase != "raid" or not auto:
		return
	var foe := _pointed()
	if foe == null:
		foe = nearest(tuning.rock_reach)
	if foe == null:
		return
	var way := foe.position - nilbog.position
	way.y = 0
	var far := way.length()
	if far < 0.05:
		return
	way /= far
	if far < tuning.auto_reach and nilbog.wish.dot(way) > -0.35:
		nilbog.facing = way
		nilbog.swing()
	elif nilbog.rock_ready():
		nilbog.facing = way
		nilbog.throw_rock()

## What a trap is and what its kind of harm does, above the bar.
## Whom a kind of damage hurts most, and who laughs at it: only people who are about by now.
func good_against(kind: String) -> String:
	var most := _feel(kind, func(a: float) -> bool: return a > 1.0)
	var least := _feel(kind, func(a: float) -> bool: return a < 1.0)
	return ("Good against %s. " % most if most else "") + ("Poor against %s. " % least if least else "")

func _feel(kind: String, such: Callable) -> String:
	var who := []
	for id: String in heroes_data:
		if such.call(float(heroes_data[id].get("resist", {}).get(kind, 1.0))) and not heroes_data[id].has("epic") and who.size() < 3:
			who.append(String(heroes_data[id].name).to_lower())
	return ", ".join(who)

func _about(k: String) -> String:
	if k == "spores":
		return "Healing spores, %s\nMend Nilbog and his cousins fast, whoever is near.\nThey hold %d hit points." % [price_text(k), int(tuning.spores_hold)]
	var d: Dictionary = traps_data[k]
	var harm: Dictionary = damage[d.get("kind", "plain")]
	var facts := ([] if int(d.damage) == 0 else ["%d harm" % d.damage]) + ["%d nerve" % d.morale, "ready again in %s s" % str(snappedf(float(d.reset), 0.1)).trim_suffix(".0")]
	return "%s, %s\n%s\n%s%s" % [d.name, price_text(k), d.tip, "%s %s. %s\n" % [harm.name, harm.does, good_against(d.get("kind", "plain"))] if harm.has("does") else "", "   ".join(facts + (["dearer, for %d traps stand already" % traps.size()] if crowded() > 1.0 and price(k)[0] == "scrap" else []))]

func _hint() -> String:
	if ui.over != "" and ui.over in offers():
		return _about(ui.over)
	if ui.pointed() != "":
		return ui.pointed()
	if chosen != "":
		return _about(chosen)
	var who := _under_mouse()
	if who:
		return _about_him(who)
	var lies := trap_here()
	if lies:
		return "%s\n%s\nClick: combine or move it%s" % [name_of(lies), {"set": "Ready", "disarmed": "Unhooked: walk over it", "broken": "Broken: click to mend it"}.get(lies.state, ""), "\n" + trap_says() if trap_says() else ""]
	return "Before they come\n1 to 5: take a trap\nClick one that lies there: combine, move or mend it\nEnter: let them in" if phase == "prep" else ""

func _under_mouse() -> Hero:
	var at := aim_at()
	for h in heroes:
		if h.is_up() and not h.unseen() and h.position.distance_to(at) < 0.7:
			return h
	return null

## Who he is, what he shrugs off and what hurts him.
func _about_him(h: Hero) -> String:
	var hard := []
	var soft := []
	for k: String in h.data.get("resist", {}):
		var much := float(h.data.resist[k])
		if much < 1.0:
			hard.append(String(damage[k].name).to_lower())
		elif much > 1.0:
			soft.append(String(damage[k].name).to_lower())
	return "%s\n%s%s%s%d of %d hit points" % [h.title, races[h.data.race].does + ".\n" if h.data.has("race") else "", "Hurt most by: %s\n" % ", ".join(soft) if soft else "", "Shrugs off: %s\n" % ", ".join(hard) if hard else "", ceili(h.health), ceili(h.health_full)]

## What the left wall shows: [picture, key, what it does, seconds left, seconds in all, can he].
func _actions() -> Array:
	var out := [["goblin", "C", "Nilbog: levels, stats and his things", 0.0, 0.0, true],
		["roll", "Space", "Roll, right through people", nilbog._dash_wait, float(tuning.dash_every), nilbog.up()]]
	if powers.has("hex", 5):
		out.append(["bones", "B", "Raise a %s, for %d bones" % [String(undead[next_undead()].name).to_lower(), minion_price()], 0.0, 0.0, bones >= minion_price() and minions < minions_most()])
	if powers.has("hex", 1):
		out.append(["cloud", "F", "Stink cloud, all round him", powers.cloud_wait, float(tuning.cloud_every) * (1.0 - minf(0.7, more("cloud_rest"))), nilbog.up()])
	return out

func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton:
		_idle = 0.0
	if event is InputEventMouse:
		mouse = event.position

func _unhandled_input(event: InputEvent) -> void:
	if phase == "road":
		road.key(event)
		return
	if phase not in ["prep", "raid"]:
		return
	if event.is_action_pressed("zoom_in", true):
		zoom_by(0.88)
	elif event.is_action_pressed("zoom_out", true):
		zoom_by(1.0 / 0.88)
	elif event.is_action_pressed("zoom_step"):   # far, near, as it was
		settings.zoom = FAR if is_equal_approx(settings.zoom, 1.0) else NEAR if settings.zoom > 1.0 else 1.0
	elif event.is_action_pressed("tester"):
		Tester.open(self)
	elif event.is_action_pressed("chart"):
		settings.chart = not settings.chart
	elif event.is_action_pressed("turn_left"):
		turn_by(-1.0, true)
	elif event.is_action_pressed("turn_right"):
		turn_by(1.0, true)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		turn_by(-event.relative.x * 0.008)
	if murphy:
		return
	for i in GROUPS.size():
		if event.is_action_pressed("trap%d" % (i + 1)):
			pick_group(i)
	if event.is_action_pressed("trap_spores") and "spores" in offers():
		choose("spores")
	if event.is_action_pressed("sheet"):
		get_tree().paused = true
		open_sheet(_resume, "skills" if powers.open() > 0 else "stats")
		return
	if event.is_action_pressed("raise"):
		raise_bones()
	if event.is_action_pressed("next_trap"):
		var all := []
		for g: Array in bar():
			all += g[1]
		var i := all.find(chosen) + 1
		choose(all[i] if i < all.size() else chosen)
	elif event.is_action_pressed("act"):
		if ui.menu_open():
			_close_menu()
		elif _moving:
			var at := spot()
			_put_down(at[0], at[1])
		elif trap_here():
			trap_menu(trap_here())
		else:
			_holding = true
			_pace()
	elif event.is_action_released("act"):
		_holding = false
		_last = Vector2i(-9, -9)
		_pace()
	elif event.is_action_pressed("trap_menu"):
		if ui.menu_open():
			_close_menu()
		elif trap_here():
			trap_menu(trap_here())
		elif patches.has(aim()):
			sell(aim())
	elif event.is_action_pressed("cancel"):
		choose("")
	elif event.is_action_pressed("dash"):
		nilbog.dash()
	elif event.is_action_pressed("cloud"):
		powers.cloud()
	elif event.is_action_pressed("turn_trap"):
		_long_way = not _long_way
	elif event.is_action_pressed("next_song"):
		_next_piece()
		pop("Music: " + sound.title(), nilbog.position, "f0e0a0")
	elif event.is_action_pressed("begin"):
		start_raid()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and phase in ["prep", "raid", "road"] and not get_tree().paused:
		_pause()

func _keys() -> void:
	var keys := {"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT], "dash": [KEY_SPACE],
		"begin": [KEY_ENTER], "pause": [KEY_ESCAPE], "accept": [KEY_E], "trap1": [KEY_1], "trap2": [KEY_2], "trap3": [KEY_3], "trap4": [KEY_4], "trap5": [KEY_5], "trap_spores": [KEY_G], "cloud": [KEY_F], "raise": [KEY_B], "sheet": [KEY_C], "next_trap": [KEY_TAB], "turn_left": [KEY_Q], "turn_right": [KEY_E], "chart": [KEY_M], "next_song": [KEY_N], "turn_trap": [KEY_R], "tester": [KEY_F10], "zoom_in": [KEY_PAGEUP], "zoom_out": [KEY_PAGEDOWN], "zoom_step": [KEY_Z], "trap_menu": [KEY_T], "act": [], "cancel": [KEY_BACKSPACE]}
	for a in keys:
		if not InputMap.has_action(a):
			InputMap.add_action(a, 0.25)
		for k in keys[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
	for a in InputMap.get_actions():   # the engine brings some for game pads along
		for e in InputMap.action_get_events(a):
			if e is InputEventJoypadButton or e is InputEventJoypadMotion:
				InputMap.action_erase_event(a, e)
	for m in [["act", MOUSE_BUTTON_LEFT], ["cancel", MOUSE_BUTTON_RIGHT], ["zoom_in", MOUSE_BUTTON_WHEEL_UP], ["zoom_out", MOUSE_BUTTON_WHEEL_DOWN]]:
		var e := InputEventMouseButton.new()
		e.button_index = m[1]
		InputMap.action_add_event(m[0], e)

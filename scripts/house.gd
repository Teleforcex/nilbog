class_name House
extends Node3D
## The hall from map.json: # wall, D door, L hoard. One square is one metre.

const TORCHES := [[2.5, 0.55], [7, 0.55], [11, 0.55], [15, 0.55], [19, 0.55], [3, 7.45], [7, 7.45], [11, 7.45], [15, 7.45]]

var rows: Array
var grid := AStarGrid2D.new()
var loot_cells: Array[Vector2i] = []
var door_cell := Vector2i.ZERO
var loot_at := Vector3.ZERO
var henrietta := Node3D.new()
var _steps := Node3D.new()
var _rooms := Node3D.new()
var _pile: Array[Node3D] = []
var _cave := Cave.new()
var _time := 0.0

func build(map: Dictionary) -> void:
	rows = map.rows
	add_child(_steps)
	add_child(_rooms)
	grid.region = Rect2i(0, 0, rows[0].length(), rows.size())
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var doors: Array[Vector2i] = []
	for y in rows.size():
		for x in rows[y].length():
			var c := Vector2i(x, y)
			match rows[y][x]:
				"#": grid.set_point_solid(c)
				"D": doors.append(c)
				"L": loot_cells.append(c)
	door_cell = doors[0]
	for c in loot_cells:
		loot_at += at(c) / loot_cells.size()
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "#":
				_stop(Vector3(x, 1, y), Vector3(1, 3, 1))
	_stop(Vector3(-1, 1, (doors[0].y + doors[-1].y) / 2.0), Vector3(1, 3, 3))   # Nilbog stays in
	_cave.build(self, doors, map.get("torches", TORCHES))
	add_child(_cave)
	_hoard()
	_light()

var flying := false
var looks := 0.0   # which way she sits

func nest() -> Vector3:
	return loot_at + Vector3.UP * 0.4

## She has been let go: she walks home by herself.
func bring_back() -> void:
	if henrietta.get_parent() != self:
		henrietta.reparent(self)
	henrietta.rotation = Vector3.ZERO
	henrietta.scale = Vector3.ONE

func at(c: Vector2i) -> Vector3:
	return Vector3(c.x, 0, c.y)

func cell(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x), roundi(p.z))

func can_place(c: Vector2i) -> bool:
	return grid.is_in_boundsv(c) and rows[c.y][c.x] == "."

func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for c in grid.get_id_path(cell(from), cell(to)):
		out.append(at(c))
	return out

## Is there a clear line between two places?
func sees(from: Vector3, to: Vector3) -> bool:
	var n := ceili(from.distance_to(to) * 3.0)
	for i in n:
		var c := cell(from.lerp(to, float(i) / n))
		if grid.is_in_boundsv(c) and grid.is_point_solid(c):
			return false
	return true

## Footprints on the floor: this is how they will come.
func show_way(on: bool) -> void:
	if _steps.get_child_count() == 0:
		var way := path(at(door_cell), loot_at)
		for i in range(1, way.size() - 1):
			for s in [-1, 1]:
				var f := Shapes.part({"shape": "sphere", "size": [0.11, 0.01, 0.2], "at": [0, 0, 0], "color": "8a6a3c", "glow": 0.35})
				var to := way[i + 1] - way[i]
				_steps.add_child(f)
				f.position = way[i] + to.normalized().cross(Vector3.UP) * 0.13 * s + to * 0.25 * s + Vector3.UP * 0.02
				f.rotation.y = atan2(to.x, to.z)
	_steps.visible = on

## The rooms Nilbog digs, behind the north wall: four squares wide, three deep, and a way in with a gate.
const ROOMS := {"kitchen": [1, 4], "farm": [6, 9], "workshop": [11, 14], "nursery": [16, 17]}   # first square, gate
const ROOM_LIGHT := {"kitchen": "ff9a4c", "farm": "8ce0a0", "workshop": "ffb060", "nursery": "ffb088"}

func show_rooms(rooms: Dictionary, names: Dictionary) -> void:
	for c in _rooms.get_children():
		_rooms.remove_child(c)
		c.queue_free()
	_embers.clear()
	var open: Array[Vector2i] = []
	for id: String in names:
		if not rooms.has(id) or rows[0].length() < 20:
			continue
		var x: int = ROOMS[id][0]
		var gate: int = ROOMS[id][1]
		for z in range(-4, 0):
			for i in 4:
				open.append(Vector2i(x + i, z))
		open.append(Vector2i(gate, 0))
		var n := Node3D.new()
		n.position = Vector3(x + 1.5, 0, -2.75)
		_rooms.add_child(n)
		var things := Shapes.prop(id)
		things.find_child("two", true, false).visible = int(rooms[id]) > 1
		n.add_child(things)
		var bars := Shapes.prop("gate")
		bars.position = Vector3(gate, 0, 0.05)
		_rooms.add_child(bars)
		var light := OmniLight3D.new()
		light.position = Vector3(-0.3, 1.5, 0.5)
		light.light_color = Color(ROOM_LIGHT[id])
		light.omni_range = 4.2
		light.omni_attenuation = 1.2
		n.add_child(light)
		_embers.append(light)
		var l := Label3D.new()
		l.text = names[id].name + (" %d" % int(rooms[id]) if int(rooms[id]) > 1 else "")
		l.font_size = 56
		l.pixel_size = 0.005
		l.modulate = Color("e8c890")
		l.outline_size = 14
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = Vector3(gate, 1.85, 0)
		_rooms.add_child(l)
	_cave.dig(open)

var _embers: Array[OmniLight3D] = []

func _stop(where: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	col.shape.size = size
	body.position = where
	body.add_child(col)
	add_child(body)

func _hoard() -> void:
	var hoard: Node3D = Shapes.prop("hoard")
	add_child(hoard)
	for i in 6:
		var heap: Node3D = hoard.find_child("heap%d" % i, true, false)
		var a := i * TAU / 6
		heap.position = loot_at + Vector3(cos(a), 0, sin(a)) * 0.66
		_pile.append(heap)
	var shine := OmniLight3D.new()   # what everybody came for
	shine.position = loot_at + Vector3.UP * 2.0
	shine.light_color = Color("ffd070")
	shine.light_energy = 0.4
	shine.omni_range = 3.5
	add_child(shine)
	henrietta.position = nest()
	add_child(henrietta)
	henrietta.add_child(Shapes.prop("henrietta"))

func show_loot(left: int, full: int) -> void:
	for i in _pile.size():
		_pile[i].visible = i < ceili(float(left) * _pile.size() / full)

func _light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("020203")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("5a6490")
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.ssao_enabled = true
	var w := WorldEnvironment.new()
	w.environment = env
	add_child(w)
	var night := DirectionalLight3D.new()
	night.rotation = Vector3(-1.1, 0.5, 0)
	night.light_color = Color("8090c8")
	night.light_energy = 0.12
	add_child(night)

func _process(delta: float) -> void:
	_time += delta
	for i in _embers.size():
		_embers[i].light_energy = 1.2 + 0.12 * sin(_time * (7 + i)) + 0.08 * sin(_time * 17.0 + i)
	henrietta.rotation.y = looks + sin(_time * 0.7) * 0.5
	if henrietta.get_parent() == self and not flying:
		henrietta.position = henrietta.position.lerp(nest(), minf(1.0, delta * 3.0))

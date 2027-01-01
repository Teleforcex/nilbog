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
	add_child(_walls)
	add_child(_eggs)
	add_child(_riches)
	grid.region = Rect2i(0, -3, rows[0].length(), rows.size() + 3) if rows[0].length() >= 20 else Rect2i(0, 0, rows[0].length(), rows.size())
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for z in range(grid.region.position.y, 0):   # earth, until he digs there
		for x in rows[0].length():
			grid.set_point_solid(Vector2i(x, z))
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
				_gates[Vector2i(x, y)] = _stop(Vector3(x, 1, y), Vector3(1, 3, 1))
	_stop(Vector3(-1, 1, (doors[0].y + doors[-1].y) / 2.0), Vector3(1, 3, 3))   # Nilbog stays in
	_eggs.position = loot_at + Vector3(0.95, 0, -1.7)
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
	return tile(c) == "."

func hall_size() -> Vector2i:
	return Vector2i(rows[0].length(), rows.size())

## "." floor, "#" earth, "F" furniture, "D" the door, "L" the hoard. Dug rooms have floor of their own.
func tile(c: Vector2i) -> String:
	if _floor.has(c):
		return "."
	if c.y < 0:
		return "F" if c.y < -2 else "#"
	return rows[c.y][c.x] if grid.is_in_boundsv(c) else "F"

## A wall that something can hang on: earth, with floor in front, and no room behind it.
func can_hang(c: Vector2i, face: Vector2i) -> bool:
	if rows[0].length() >= 20 and c.x == rows[0].length() - 1 and c.y >= 3:
		return false   # the hoard grows that way
	if not grid.is_in_boundsv(c) or tile(c) != "#" or tile(c + face) not in [".", "L", "D"]:
		return false
	return rows[0].length() < 20 or c.y != 0 or not ROOMS.values().any(func(r: Array) -> bool: return r[1] == c.x)

const SIDES: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]

func face_of(c: Vector2i) -> Vector2i:
	for f in SIDES:
		if can_hang(c, f):
			return f
	return Vector2i.ZERO

## Where something on that wall is: at its foot, just inside the hall.
func hook(c: Vector2i, face: Vector2i) -> Vector3:
	return at(c) + Vector3(face.x, 0, face.y) * 0.54

## The bit of wall nearest to a point: [square, face], or nothing.
func wall_near(p: Vector3, reach: float) -> Array:
	var best := []
	var m := cell(p)
	for y in range(m.y - 2, m.y + 3):
		for x in range(m.x - 2, m.x + 3):
			for f in SIDES:
				var c := Vector2i(x, y)
				if can_hang(c, f) and hook(c, f).distance_to(Vector3(p.x, 0, p.z)) < reach:
					best = [c, f]
					reach = hook(c, f).distance_to(Vector3(p.x, 0, p.z))
	return best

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
		l.text = "%s lvl %d" % [names[id].name, int(rooms[id])]
		l.font_size = 56
		l.pixel_size = 0.005
		l.modulate = Color("e8c890")
		l.outline_size = 14
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = Vector3(gate, 1.95, 0.3)
		l.no_depth_test = true   # the sign may not hide it
		_rooms.add_child(l)
	_open = open
	_open_floor(rooms)
	_cave.dig(_open + _hall)

var _floor := {}                    # squares of dug rooms one can walk on
var looks_at := {}                  # room -> where somebody stands who has a look around
var _walls := Node3D.new()          # of the rooms
var _gates := {}                    # square of a gate -> the earth in it, for Nilbog

## Rooms have two rows of floor, with the furniture behind. Heroes, traps and Nilbog can all go in.
func _open_floor(rooms: Dictionary) -> void:
	if rows[0].length() < 20:
		return
	for c: Vector2i in _floor:
		grid.set_point_solid(c, true)
	_floor.clear()
	looks_at.clear()
	for c in _walls.get_children():
		_walls.remove_child(c)
		c.queue_free()
	for id: String in ROOMS:
		var x: int = ROOMS[id][0]
		var gate := Vector2i(ROOMS[id][1], 0)
		_gates[gate].disabled = rooms.has(id)
		if not rooms.has(id):
			continue
		_floor[gate] = id
		for z in [-2, -1]:
			for i in 4:
				_floor[Vector2i(x + i, z)] = id
		looks_at[id] = at(Vector2i(x + 1, -2))
		for wall in [[Vector3(x + 1.5, 1, -3), Vector3(6, 3, 1)], [Vector3(x - 1, 1, -1.5), Vector3(1, 3, 2)], [Vector3(x + 4, 1, -1.5), Vector3(1, 3, 2)]]:
			_stop(wall[0], wall[1], _walls)
	for c: Vector2i in _floor:
		grid.set_point_solid(c, false)

func room_at(c: Vector2i) -> String:
	return _floor.get(c, "")

var _embers: Array[OmniLight3D] = []
var _open: Array[Vector2i] = []
var _hall: Array[Vector2i] = []     # what the hoard has grown into
var _eggs := Node3D.new()
var _riches := Node3D.new()
var hoard_size := -1

## The more he has, the deeper he digs behind the hoard. Step 0 to 3; nobody can walk in there.
const HOLES: Array[Rect2i] = [Rect2i(), Rect2i(21, 5, 2, 3), Rect2i(21, 4, 3, 5), Rect2i(21, 3, 5, 7)]
const HEAPS := [[22.2, 6.2], [21.9, 7.2], [23.3, 6.6], [22.8, 4.7], [23.2, 7.9], [24.6, 6.2], [24.5, 4.6], [24.3, 8.4], [22.6, 8.8], [25.0, 7.4]]

func grow_hoard(step: int) -> void:
	step = clampi(step, 0, 3) if rows[0].length() >= 20 else 0
	if step == hoard_size:
		return
	hoard_size = step
	for c in _riches.get_children():
		_riches.remove_child(c)
		c.queue_free()
	_hall.clear()
	var hole := HOLES[step]
	for z in range(hole.position.y, hole.end.y):
		for x in range(hole.position.x, hole.end.x):
			_hall.append(Vector2i(x, z))
	_cave.dig(_open + _hall)
	var n: int = [0, 2, 5, 10][step]
	for i in n:
		var heap: Node3D = Shapes.prop("hoard")
		for k in 6:
			var part: Node3D = heap.find_child("heap%d" % k, true, false)
			part.visible = k == i % 6
			part.position = Vector3.ZERO
		heap.position = Vector3(HEAPS[i][0], 0, HEAPS[i][1])
		heap.rotation.y = i * 1.9
		heap.scale = Vector3.ONE * (1.25 + 0.12 * (i % 4))
		_riches.add_child(heap)
	if step > 0:
		var chest := Shapes.prop("chest")
		chest.position = Vector3(21.6, 0, 5.4)
		chest.rotation.y = -0.9
		_riches.add_child(chest)
		var l := OmniLight3D.new()
		l.position = Vector3(hole.get_center().x, 1.7, hole.get_center().y)
		l.light_color = Color("ffc860")
		l.light_energy = 0.9
		l.omni_range = 2.5 + step
		_riches.add_child(l)

## A pyramid of golden eggs in front of the nest; every egg is one he can spend.
func show_eggs(n: int) -> void:
	n = mini(n, 55)
	if n == _eggs.get_child_count():
		return
	for c in _eggs.get_children():
		_eggs.remove_child(c)
		c.queue_free()
	var wide := 1
	while wide * (wide + 1) * (2 * wide + 1) / 6 < n:
		wide += 1
	var placed := 0
	for layer in wide:
		var side := wide - layer
		for i in side * side:
			if placed >= n:
				return
			placed += 1
			var at := Vector3(i % side - (side - 1) / 2.0, 0.55 + layer * 0.72, i / side - (side - 1) / 2.0) * 0.17
			_eggs.add_child(Shapes.part({"shape": "sphere", "size": [0.165, 0.21, 0.165], "at": [at.x, at.y, at.z], "color": "ffc42e", "glow": 0.25}))

func _stop(where: Vector3, size: Vector3, into: Node3D = self) -> CollisionShape3D:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	col.shape.size = size
	body.position = where
	body.add_child(col)
	into.add_child(body)
	return col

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

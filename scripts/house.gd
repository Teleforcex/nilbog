class_name House
extends Node3D
## The house Nilbog lives in, built from a map: # earth, . floor, D door, L hoard. One square is one metre.

const LIT := 4.4            # metres between torches, at least

var top := 0                # the row of squares the map starts with
var area := Rect2i()
var plots := {}             # room -> [its first square, the row of its wall, its way in]: dug or not
var routes: Array = []      # ways in that differ, the shortest first; each a list of places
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
	add_child(_eggs)
	add_child(_riches)
	top = int(map.get("top", 0))
	plots = map.get("rooms", {})
	area = Rect2i(0, top, rows[0].length(), rows.size())
	grid.region = area
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var doors: Array[Vector2i] = []
	for y in rows.size():
		for x in rows[y].length():
			var c := Vector2i(x, y + top)
			match rows[y][x]:
				"#": grid.set_point_solid(c)
				"D": doors.append(c)
				"L": loot_cells.append(c)
	door_cell = doors[doors.size() / 2]
	for c in loot_cells:
		loot_at += at(c) / loot_cells.size()
	_wall_in()
	_stop(Vector3(-1, 1, (doors[0].y + doors[-1].y) / 2.0), Vector3(1, 3, doors.size() + 1))   # Nilbog stays in
	if not plots.is_empty():
		_plan_hoard()
	for way: Array in Plan.routes(grid, door_cell, cell(loot_at)):
		routes.append(PackedVector3Array(way.map(at)))
	_eggs.position = standing(loot_at + Vector3(0.95, 0, -1.7))
	_cave.build(self, doors, map.get("torches", _torches()))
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

## This place, or the nearest one with floor under it.
func standing(p: Vector3) -> Vector3:
	var c := cell(p)
	if tile(c) in [".", "L"]:
		return p
	var best := loot_at
	var near := INF
	for z in range(c.y - 6, c.y + 7):
		for x in range(c.x - 6, c.x + 7):
			var n := Vector2i(x, z)
			if tile(n) == "." and at(n).distance_to(p) < near:
				near = at(n).distance_to(p)
				best = at(n)
	return best

## Along the walls, so that nowhere is black: on the far wall where there is one, for the light falls our way.
func _torches() -> Array:
	var out := []
	for side: Vector2i in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
		for z in range(area.position.y, area.end.y):
			for x in area.size.x:
				var c := Vector2i(x, z)
				var wall := c + side
				if tile(c) != "." or tile(wall) != "#" or plots.values().any(func(r: Array) -> bool: return wall == Vector2i(int(r[2]), int(r[1]))):
					continue
				var p := Vector2(x, z) + Vector2(side) * 0.45
				if out.all(func(t: Array) -> bool: return p.distance_to(Vector2(t[0], t[1])) >= LIT):
					out.append([p.x, p.y, -side.x, -side.y])
	return out

## Earth that Nilbog runs into, wherever there is floor beside it.
func _wall_in() -> void:
	for z in range(area.position.y, area.end.y):
		for x in area.size.x:
			var c := Vector2i(x, z)
			var solid := grid.is_point_solid(c)
			if solid and not _earth.has(c):
				for dx in range(-1, 2):
					for dz in range(-1, 2):
						var n := c + Vector2i(dx, dz)
						if not _earth.has(c) and grid.is_in_boundsv(n) and not grid.is_point_solid(n):
							_earth[c] = _stop(Vector3(x, 1, z), Vector3(1, 3, 1))
			if _earth.has(c):
				_earth[c].disabled = not solid

func can_place(c: Vector2i) -> bool:
	return tile(c) == "."

## "." floor, "#" earth, "F" furniture, "D" the door, "L" the hoard. Dug rooms have floor of their own.
func tile(c: Vector2i) -> String:
	if _floor.has(c):
		return "."
	if not grid.is_in_boundsv(c):
		return "F"
	return "F" if _full.has(c) else rows[c.y - top][c.x]

## A wall that something can hang on: earth, with floor in front, and no room behind it.
func can_hang(c: Vector2i, face: Vector2i) -> bool:
	if _hole.has(c):
		return false   # the hoard grows that way
	if not grid.is_in_boundsv(c) or tile(c) != "#" or tile(c + face) not in [".", "L", "D"]:
		return false
	return not plots.values().any(func(r: Array) -> bool: return c == Vector2i(int(r[2]), int(r[1])))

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
func wall_near(p: Vector3, reach: float, look := Vector3.ZERO) -> Array:
	var best := []
	var m := cell(p)
	for y in range(m.y - 2, m.y + 3):
		for x in range(m.x - 2, m.x + 3):
			for f in SIDES:
				var c := Vector2i(x, y)
				var far := hook(c, f).distance_to(Vector3(p.x, 0, p.z))
				if Vector3(f.x, 0, f.y).dot(look) > 0.0:
					far += 0.45   # its back: only when nothing else is near
				if far < reach and can_hang(c, f):
					best = [c, f]
					reach = far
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
		for n in routes.size():   # the usual way is the clearest
			var way: PackedVector3Array = routes[n]
			for i in range(1, way.size() - 1):
				for s in [-1, 1]:
					var f := Shapes.part({"shape": "sphere", "size": [0.11, 0.01, 0.2], "at": [0, 0, 0], "color": "8a6a3c" if n == 0 else "6a5a44", "glow": 0.35 if n == 0 else 0.15})
					var to := way[i + 1] - way[i]
					_steps.add_child(f)
					f.position = way[i] + to.normalized().cross(Vector3.UP) * 0.13 * s + to * 0.25 * s + Vector3.UP * 0.02
					f.rotation.y = atan2(to.x, to.z)
	_steps.visible = on

## The rooms Nilbog digs, where the map has a place for them: four squares wide, three deep, and a way in with a gate.
const ROOM_LIGHT := {"kitchen": "ff9a4c", "farm": "8ce0a0", "workshop": "ffb060", "nursery": "ffb088"}

var spores: Array[Vector3] = []     # where healing mushrooms grow: in the farm, and by the hoard when it is bigger

func _grow_spores(rooms: Dictionary) -> void:
	spores.clear()
	if int(rooms.get("farm", 0)) < 1 or not plots.has("farm"):
		return
	spores.append(at(Vector2i(int(plots["farm"][2]), int(plots["farm"][1]) + 1)))
	if int(rooms.farm) > 1:
		spores.append(standing(loot_at + Vector3(-1, 0, -3)))
	for s in spores:
		var ring := Node3D.new()
		ring.position = s
		_rooms.add_child(ring)
		for i in 9:
			var a := i * 2.4
			var r := 0.42 + 0.12 * (i % 3)
			var big := 0.7 + 0.16 * (i * 5 % 4)
			ring.add_child(Shapes.part({"shape": "cylinder", "size": [0.035, 0.16 * big, 0.035], "at": [cos(a) * r, 0.08 * big, sin(a) * r], "color": "c8dcc0"}))
			ring.add_child(Shapes.part({"shape": "sphere", "size": [0.17 * big, 0.1 * big, 0.17 * big], "at": [cos(a) * r, 0.17 * big, sin(a) * r], "color": "58e890", "glow": 1.6}))
		var light := OmniLight3D.new()
		light.position.y = 0.6
		light.light_color = Color("70ffa0")
		light.light_energy = 1.1
		light.omni_range = 2.2
		ring.add_child(light)
		var dust := CPUParticles3D.new()
		dust.amount = 14
		dust.lifetime = 2.2
		dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		dust.emission_sphere_radius = 0.7
		dust.gravity = Vector3(0, 0.35, 0)
		dust.scale_amount_min = 0.4
		var dot := SphereMesh.new()
		dot.radius = 0.02
		dot.height = 0.04
		dot.radial_segments = 6
		dot.rings = 3
		dot.material = Shapes.material("90ffb0", 2.0)
		dust.mesh = dot
		ring.add_child(dust)

func show_rooms(rooms: Dictionary, names: Dictionary) -> void:
	for c in _rooms.get_children():
		_rooms.remove_child(c)
		c.queue_free()
	_embers.clear()
	var open: Array[Vector2i] = []
	for id: String in names:
		if not rooms.has(id) or not plots.has(id):
			continue
		var x := int(plots[id][0])
		var wall := int(plots[id][1])
		var gate := int(plots[id][2])
		for z in range(wall - 4, wall):
			for i in 4:
				open.append(Vector2i(x + i, z))
		open.append(Vector2i(gate, wall))
		var n := Node3D.new()
		n.position = Vector3(x + 1.5, 0, wall - 2.75)
		_rooms.add_child(n)
		var things := Shapes.prop(id)
		things.find_child("two", true, false).visible = int(rooms[id]) > 1
		n.add_child(things)
		var bars := Shapes.prop("gate")
		bars.position = Vector3(gate, 0, wall + 0.05)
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
		l.position = Vector3(gate, 1.95, wall + 0.3)
		l.no_depth_test = true   # the sign may not hide it
		_rooms.add_child(l)
	_open = open
	_open_floor(rooms)
	_grow_spores(rooms)
	_cave.dig(_open + _hall)

var _floor := {}                    # squares of dug rooms one can walk on
var looks_at := {}                  # room -> where somebody stands who has a look around
var _full := {}                     # squares of dug rooms with furniture on them
var _earth := {}                    # square -> what Nilbog runs into there

## Rooms have two rows of floor, with the furniture behind. Heroes, traps and Nilbog can all go in.
func _open_floor(rooms: Dictionary) -> void:
	for c: Vector2i in _floor:
		grid.set_point_solid(c, true)
	_floor.clear()
	_full.clear()
	looks_at.clear()
	for id: String in plots:
		if not rooms.has(id):
			continue
		var x := int(plots[id][0])
		var wall := int(plots[id][1])
		_floor[Vector2i(int(plots[id][2]), wall)] = id
		for i in 4:
			for z in [1, 2]:
				_floor[Vector2i(x + i, wall - z)] = id
				_full[Vector2i(x + i, wall - z - 2)] = true
		looks_at[id] = at(Vector2i(x + 1, wall - 2))
	for c: Vector2i in _floor:
		grid.set_point_solid(c, false)
	_wall_in()

func room_at(c: Vector2i) -> String:
	return _floor.get(c, "")

var _embers: Array[OmniLight3D] = []
var _open: Array[Vector2i] = []
var _hall: Array[Vector2i] = []     # what the hoard has grown into
var _eggs := Node3D.new()
var _riches := Node3D.new()
var hoard_size := -1

## The more he has, the deeper he digs behind the hoard, into earth that nothing else needs. Nobody can walk in there.
const DEEP := [0, 6, 15, 30]        # squares
const HEAPS := [0, 2, 5, 10]
var _hole := {}                     # square -> how many were dug before it

func _plan_hoard() -> void:
	var taken: Array = plots.values().map(func(r: Array) -> Rect2i: return Rect2i(int(r[0]) - 1, int(r[1]) - 5, 6, 6))
	var edge: Array = loot_cells.duplicate()
	while _hole.size() < DEEP[-1] and not edge.is_empty():
		edge.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return at(a).distance_to(loot_at) < at(b).distance_to(loot_at))
		var from: Vector2i = edge.pop_front()
		for side in SIDES:
			var c := from + side
			if _hole.has(c) or c in loot_cells or c.x < 1 or not area.grow(4).has_point(c) or taken.any(func(r: Rect2i) -> bool: return r.has_point(c)):
				continue
			if grid.is_in_boundsv(c) and not grid.is_point_solid(c) or SIDES.any(func(s: Vector2i) -> bool: return tile(c + s) in [".", "D"]):
				continue
			_hole[c] = _hole.size()
			edge.append(c)

func grow_hoard(step: int) -> void:
	step = clampi(step, 0, 3) if not _hole.is_empty() else 0
	if step == hoard_size:
		return
	hoard_size = step
	for c in _riches.get_children():
		_riches.remove_child(c)
		c.queue_free()
	_hall.clear()
	_hall.assign(_hole.keys().slice(0, DEEP[step]))
	_cave.dig(_open + _hall)
	var n := mini(HEAPS[step], _hall.size() / 2)
	for i in n:
		var heap: Node3D = Shapes.prop("hoard")
		for k in 6:
			var part: Node3D = heap.find_child("heap%d" % k, true, false)
			part.visible = k == i % 6
			part.position = Vector3.ZERO
		heap.position = at(_hall[i * _hall.size() / n]) + Vector3(0.25 * sin(i * 2.4), 0, 0.25 * cos(i * 2.4))
		heap.rotation.y = i * 1.9
		heap.scale = Vector3.ONE * (1.25 + 0.12 * (i % 4))
		_riches.add_child(heap)
	if step > 0:
		var chest := Shapes.prop("chest")
		chest.position = at(_hall[-1])
		chest.rotation.y = -0.9
		_riches.add_child(chest)
		var l := OmniLight3D.new()
		l.position = _hall.reduce(func(sum: Vector3, c: Vector2i) -> Vector3: return sum + at(c) / _hall.size(), Vector3.UP * 1.7)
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

func _stop(where: Vector3, size: Vector3) -> CollisionShape3D:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	col.shape.size = size
	body.position = where
	body.add_child(col)
	add_child(body)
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

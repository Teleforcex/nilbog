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
var way_out := Vector2i(-1, 0)      # from the door into the night
var loot_at := Vector3.ZERO
var henrietta := Hen.new()
var _nest: Node3D           # what is left when she is away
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
	way_out = Vector2i(-1 if door_cell.x == 0 else 1, 0) if doors[0].x == doors[-1].x else Vector2i(0, -1 if door_cell.y == top else 1)
	_stop(at(door_cell + way_out) + Vector3.UP, Vector3(1, 3, doors.size() + 1) if way_out.x != 0 else Vector3(doors.size() + 1, 3, 1))   # Nilbog stays in
	if not plots.is_empty():
		_plan_hoard()
	for way: Array in Plan.routes(grid, door_cell, cell(loot_at)):
		routes.append(PackedVector3Array(way.map(at)))
	_eggs.position = standing(loot_at + Vector3(0.95, 0, -1.7))
	_cave.build(self, doors, map.get("torches", _torches()))
	add_child(_cave)
	_gateway(doors)
	_hoard()
	_light()

var looks := 0.0   # which way she sits

func nest() -> Vector3:
	return loot_at + Vector3.UP * 0.4

## She has been let go: she walks home by herself.
func bring_back() -> void:
	if henrietta.get_parent() != self:
		henrietta.reparent(self)
	henrietta.rotation = Vector3.ZERO
	henrietta.scale = Vector3.ONE
	henrietta.out = false
	_hop = 0.0
	_rest = randf_range(9.0, 20.0)

func at(c: Vector2i) -> Vector3:
	return Vector3(c.x, 0, c.y)

func cell(p: Vector3) -> Vector2i:
	return Vector2i(roundi(p.x), roundi(p.z))

## Earth, or outside the house.
func solid(c: Vector2i) -> bool:
	return not grid.is_in_boundsv(c) or grid.is_point_solid(c)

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
func wall_near(p: Vector3, reach: float, look := Vector3.ZERO, taken := {}) -> Array:
	var best := []
	var m := cell(p)
	for y in range(m.y - 2, m.y + 3):
		for x in range(m.x - 2, m.x + 3):
			for f in SIDES:
				var c := Vector2i(x, y)
				var far := hook(c, f).distance_to(Vector3(p.x, 0, p.z))
				if Vector3(f.x, 0, f.y).dot(look) > 0.0:
					far += 0.45   # its back: only when nothing else is near
				if far < reach and not taken.has(c) and can_hang(c, f):
					best = [c, f]
					reach = far
	return best

func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	var last := grid.region.end - Vector2i.ONE      # nobody starts outside the world
	for c in grid.get_id_path(cell(from).clamp(grid.region.position, last), cell(to).clamp(grid.region.position, last)):
		out.append(at(c))
	return out

## The same, but round some squares (those that are true), if that is not much longer.
func path_round(from: Vector3, to: Vector3, not_there: Dictionary) -> PackedVector3Array:
	var straight := path(from, to)
	var shut := []
	for c: Vector2i in not_there:
		if not_there[c] and grid.is_in_boundsv(c) and not grid.is_point_solid(c) and c != cell(from) and c != cell(to):
			grid.set_point_solid(c, true)
			shut.append(c)
	if shut.is_empty():
		return straight
	var round_ := path(from, to)
	for c: Vector2i in shut:
		grid.set_point_solid(c, false)
	return straight if round_.is_empty() or round_.size() > straight.size() + 4 else round_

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
		var sole := PlaneMesh.new()
		sole.size = Vector2(0.38, 0.38)
		for n in routes.size():   # the usual way is the clearest
			var ink := StandardMaterial3D.new()
			ink.albedo_texture = preload("res://textures/floor/boot.png")
			ink.albedo_color = Color("e0b060", 0.95 if n == 0 else 0.4)
			ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			ink.cull_mode = BaseMaterial3D.CULL_DISABLED      # the left boot is the right one turned over
			ink.emission_enabled = true
			ink.emission = Color("a87830")
			ink.emission_energy_multiplier = 1.3 if n == 0 else 0.5
			var way: PackedVector3Array = routes[n]
			for i in range(1, way.size() - 1):
				for s in [-1, 1]:
					var f := MeshInstance3D.new()
					f.mesh = sole
					f.material_override = ink
					f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					var to := way[i + 1] - way[i]
					_steps.add_child(f)
					f.position = way[i] + to.normalized().cross(Vector3.UP) * 0.13 * s + to * 0.25 * s + Vector3.UP * 0.02
					f.rotation.y = atan2(to.x, to.z) + randf_range(-0.16, 0.16)
					f.scale.x = s
	_steps.visible = on

## The rooms Nilbog digs, where the map has a place for them: four squares wide, three deep, and a way in with a gate.
const ROOM_LIGHT := {"kitchen": "ff9a4c", "farm": "8ce0a0", "workshop": "ffb060", "nursery": "ffb088", "library": "b0a0ff", "infirmary": "e0f0e0", "armory": "ffc890", "alchemy": "90ff70"}

var spores: Array[Vector3] = []     # where healing mushrooms grow: outside the farm, and wherever he lays some

## Those of the farm heal twice as fast as the ones he lays, and never run out.
func strength(s: Vector3) -> float:
	return 2.0 if plots.has("farm") and not spores.is_empty() and s == at(Vector2i(int(plots["farm"][2]), int(plots["farm"][1]) + 1)) else 1.0

func _grow_spores(rooms: Dictionary) -> void:
	spores.clear()
	if int(rooms.get("farm", 0)) < 1 or not plots.has("farm"):
		return
	spores.append(at(Vector2i(int(plots["farm"][2]), int(plots["farm"][1]) + 1)))
	for s in spores:
		var ring := Spore.ring()
		ring.position = s
		_rooms.add_child(ring)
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
		things.find_child("three", true, false).visible = int(rooms[id]) > 2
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
		l.add_to_group("signs")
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
			if _hole.has(c) or c in loot_cells or c.x < 1 or Vector2(c - door_cell).length() < 4.5 or not area.grow(4).has_point(c) or taken.any(func(r: Rect2i) -> bool: return r.has_point(c)):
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
		_strew(heap, 170, i)
		_pile.append(heap)
	var shine := OmniLight3D.new()   # what everybody came for
	shine.position = loot_at + Vector3.UP * 2.0
	shine.light_color = Color("ffd070")
	shine.light_energy = 0.4
	shine.omni_range = 3.5
	add_child(shine)
	henrietta.position = nest()
	add_child(henrietta)
	_nest = henrietta.nest.duplicate()
	_nest.position = nest()
	_nest.hide()
	add_child(_nest)

static var _coin_mesh: CylinderMesh
static var _coin_look: StandardMaterial3D

## Real coins on the heap, each lying as the heap slopes there, and some that rolled off it.
func _strew(heap: Node3D, many: int, nth: int) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if _coin_mesh == null:
		_coin_mesh = CylinderMesh.new()
		_coin_mesh.top_radius = 0.027
		_coin_mesh.bottom_radius = 0.029
		_coin_mesh.height = 0.008
		_coin_mesh.radial_segments = 10
		_coin_mesh.rings = 1
		_coin_look = StandardMaterial3D.new()
		_coin_look.vertex_color_use_as_albedo = true
		_coin_look.metallic = 0.35
		_coin_look.metallic_specular = 0.9
		_coin_look.roughness = 0.3
		_coin_look.emission_enabled = true
		_coin_look.emission = Color("ff9a20")
		_coin_look.emission_energy_multiplier = 0.1
		_coin_look.rim_enabled = true
		_coin_look.rim = 0.5
	var rng := RandomNumberGenerator.new()
	rng.seed = 70 + nth
	var widest: MeshInstance3D = null      # the mound itself
	for m: MeshInstance3D in ([heap] if heap is MeshInstance3D else []) + heap.find_children("*", "MeshInstance3D", true, false):
		if widest == null or m.mesh.get_aabb().get_volume() > widest.mesh.get_aabb().get_volume():
			widest = m
	if widest == null:
		return
	var faces := widest.mesh.get_faces()
	var coins := MultiMesh.new()
	coins.transform_format = MultiMesh.TRANSFORM_3D
	coins.use_colors = true
	coins.mesh = _coin_mesh
	coins.instance_count = many
	for k in many:
		var place := Transform3D()
		if k % 7 == 0:      # on the floor around it
			var a := rng.randf() * TAU
			place = Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), a, 0)), Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.34, 0.52) + Vector3.UP * 0.02)
		else:
			for tries in 12:
				var f := rng.randi_range(0, faces.size() / 3 - 1) * 3
				var u := rng.randf()
				var v := rng.randf() * (1.0 - u)
				var up := (faces[f + 2] - faces[f]).cross(faces[f + 1] - faces[f]).normalized()
				if up.y < 0.25 or maxf(faces[f].y, faces[f + 1].y) > 0.27:
					continue
				var lean := (up + Vector3(rng.randf_range(-0.35, 0.35), 0, rng.randf_range(-0.35, 0.35))).normalized()
				var side := lean.cross(Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)).normalized()
				place = Transform3D(Basis(side, lean, side.cross(lean)), faces[f] * (1.0 - u - v) + faces[f + 1] * u + faces[f + 2] * v + up * 0.008)
				break
		coins.set_instance_transform(k, place.scaled_local(Vector3.ONE * rng.randf_range(0.85, 1.25)))
		coins.set_instance_color(k, Color("ffc848").lerp(Color("e89830"), rng.randf()) if rng.randf() > 0.12 else Color("dfe4ea"))
	var n := MultiMeshInstance3D.new()
	n.multimesh = coins
	n.material_override = _coin_look
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	widest.add_child(n)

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

## Where they come in: a gate of old beams, two lamps, the moon behind it, a sign, and arrows on the floor.
var _arrows: Array[MeshInstance3D] = []
var _gate: Node3D
var blown := false         # the king's powder took the door

## The king does not knock: no more gate, and the hall behind it is wider on both sides.
func blow_door() -> void:
	blown = true
	for b in _gate.get_children():
		if b is MeshInstance3D and not b.material_override is ShaderMaterial or b is Label3D:
			b.queue_free()
	_arrows.clear()
	for i in 11:   # what is left of it
		var bit := Shapes.part({"shape": "box", "size": [randf_range(0.5, 1.3), 0.12, 0.16], "at": [0, 0, 0], "color": "2c1e14" if i % 2 else "4c321c"})
		bit.position = Vector3(randf_range(-2.2, 2.2), 0.07, randf_range(-3.6, -0.3))
		bit.rotation = Vector3(0, randf() * TAU, randf_range(-0.12, 0.12))
		_gate.add_child(bit)

func _gateway(doors: Array[Vector2i]) -> void:
	var gate := Node3D.new()
	var mid := (at(doors[0]) + at(doors[-1])) / 2.0
	gate.name = "gateway"
	_gate = gate
	gate.position = mid + Vector3(way_out.x, 0, way_out.y) * 0.45
	gate.rotation.y = atan2(way_out.x, way_out.y)   # its z points out into the night
	add_child(gate)
	var half := doors.size() / 2.0 + 0.1
	var bits := [{"shape": "box", "size": [half * 2 + 0.7, 0.24, 0.26], "at": [0, 2.3, 0], "color": "5a3c22"}]
	for s in [-1, 1]:
		bits.append({"shape": "box", "size": [0.26, 2.4, 0.26], "at": [s * half, 1.2, 0], "color": "4c321c"})
		bits.append({"shape": "box", "size": [0.16, 0.24, 0.16], "at": [s * (half - 0.28), 1.85, -0.1], "color": "ffd898", "glow": 0.8})
		bits.append({"shape": "box", "size": [0.2, 0.05, 0.2], "at": [s * (half - 0.28), 2.0, -0.1], "color": "2a2420"})
	bits.append({"shape": "sphere", "size": [0.3, 0.32, 0.26], "at": [0, 2.55, 0], "color": "d8ccb0"})   # the last one who forgot to knock
	for s in [-1, 1]:
		bits.append({"shape": "sphere", "size": [0.08, 0.09, 0.05], "at": [s * 0.065, 2.56, -0.12], "color": "ff3020", "glow": 0.8})
	for b: Dictionary in bits:
		gate.add_child(Shapes.part(b))
	var moon := OmniLight3D.new()
	moon.position = Vector3(0, 1.9, -0.6)
	moon.light_color = Color("ffe0ac")
	moon.light_energy = 1.5
	moon.omni_range = 4.0 + half
	gate.add_child(moon)
	# Light falls into the dust, and now and then somebody walks past outside.
	for i in 6:
		var beam := MeshInstance3D.new()
		beam.mesh = QuadMesh.new()
		beam.mesh.size = Vector2(half * 2.0 - 0.1, 5.2) if i == 0 else Vector2(0.34 + 0.16 * (i % 3), 4.8)
		beam.material_override = ShaderMaterial.new()
		beam.material_override.shader = preload("res://shaders/doorlight.gdshader")
		beam.material_override.set_shader_parameter("shaft", i > 0)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i == 0:   # on the floor
			beam.rotation.x = -PI / 2
			beam.position = Vector3(0, 0.07, -2.5)
		else:        # and in the dusty air
			beam.rotation = Vector3(-1.13, 0, 0)
			beam.position = Vector3((i - 3) * half * 0.42, 1.0, -1.75 - 0.12 * (i % 2))
		gate.add_child(beam)
	var dust := CPUParticles3D.new()   # it has not been swept since he moved in
	dust.amount = 70
	dust.lifetime = 9.0
	dust.preprocess = 9.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(half, 0.9, 2.0)
	dust.position = Vector3(0, 1.0, -2.0)
	dust.direction = Vector3(0.3, 0.2, -1)
	dust.spread = 80.0
	dust.initial_velocity_min = 0.02
	dust.initial_velocity_max = 0.11
	dust.gravity = Vector3(0, -0.004, 0)
	dust.scale_amount_min = 0.4
	dust.scale_amount_max = 1.3
	var mote := QuadMesh.new()
	mote.size = Vector2(0.024, 0.024)
	mote.material = Cave.glow().duplicate()
	mote.material.albedo_color = Color(1.0, 0.86, 0.6, 0.75)
	mote.material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dust.mesh = mote
	gate.add_child(dust)
	var l := Label3D.new()
	l.text = "Front door"
	l.font_size = 64
	l.pixel_size = 0.0055
	l.modulate = Color("ffe2b0")
	l.outline_size = 16
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = Vector3(0, 1.45, 0)
	l.no_depth_test = true
	gate.add_child(l)
	_arrows.clear()
	for i in 3:
		for s in [-1, 1]:   # two strokes make an arrowhead that points into the house
			var a := Shapes.part({"shape": "box", "size": [0.62, 0.015, 0.14], "at": [s * 0.2, 0.03, -0.9 - i * 0.55], "color": "4070d8", "glow": 0.35})
			a.rotation.y = s * 0.85
			a.material_override = a.material_override.duplicate() if a.material_override else null
			a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			a.set_meta("row", i)
			gate.add_child(a)
			_arrows.append(a)

## When nobody is about she gets off her nest, has a look at the hoard, and goes back.
var may_stroll := false
var _rest := 9.0            # until she gets up, or moves on
var _spot := Vector3.ZERO   # where she is going
var _walks := 0             # so many spots more before she goes home
var _hop := 0.0             # on the way down from the nest, or up to it
var _hop_from := Vector3.ZERO

func _stroll(delta: float) -> void:
	var calm := may_stroll and not henrietta.watch.is_finite()
	henrietta.walking = false
	if _hop > 0.0:
		_hop = maxf(0.0, _hop - delta * 2.2)
		var k := 1.0 - _hop
		henrietta.position = _hop_from.lerp(_spot, k) + Vector3.UP * 0.5 * sin(k * PI)
		henrietta.fuss(0.1)
		if _hop <= 0.0:
			_rest = 0.6
			if _spot == nest():
				henrietta.out = false
				_rest = randf_range(14.0, 30.0)
		return
	if not henrietta.out:
		henrietta.position = henrietta.position.lerp(nest(), minf(1.0, delta * 3.0))
		henrietta.rotation.y = lerp_angle(henrietta.rotation.y, looks + sin(_time * 0.31) * 0.35, minf(1.0, delta * 5.0))
		_rest -= delta
		if calm and _rest <= 0.0:
			_walks = randi_range(3, 6)
			_leap(_around(randf() * TAU))
			henrietta.out = true
		return
	var way := _spot - henrietta.position
	way.y = 0.0
	if way.length() > 0.05:
		henrietta.walking = true
		henrietta.position = henrietta.position.move_toward(_spot, delta * (0.55 if calm else 2.2))
		henrietta.rotation.y = lerp_angle(henrietta.rotation.y, atan2(way.x, way.z), minf(1.0, delta * 9.0))
		return
	_rest -= delta
	if not calm or _rest <= 0.0 and _walks <= 0:
		_leap(nest())
	elif _rest <= 0.0:
		_walks -= 1
		_rest = randf_range(1.2, 4.5)
		var from := henrietta.position - loot_at
		_spot = _around(atan2(from.z, from.x) + randf_range(0.5, 1.1) * [-1, 1].pick_random())

func _leap(to: Vector3) -> void:
	_hop = 1.0
	_hop_from = henrietta.position
	_spot = to
	var way := to - henrietta.position
	henrietta.rotation.y = atan2(way.x, way.z)

## A spot on the floor round the hoard, in this direction or the next one that is free.
func _around(a: float) -> Vector3:
	for i in 12:
		var to := loot_at + Vector3(cos(a), 0, sin(a)) * randf_range(1.3, 1.7)
		if grid.is_in_boundsv(cell(to)) and not grid.is_point_solid(cell(to)):
			return standing(to)
		a += TAU / 12.0
	return nest()

func _process(delta: float) -> void:
	_time += delta
	for a in _arrows:   # one after the other, inwards
		a.visible = fmod(_time * 1.6 - int(a.get_meta("row")) * 0.5, 2.0) < 1.3
	for i in _embers.size():
		_embers[i].light_energy = 1.2 + 0.12 * sin(_time * (7 + i)) + 0.08 * sin(_time * 17.0 + i)
	henrietta.carried = henrietta.get_parent() != self
	if henrietta.carried:
		henrietta.out = false
		_hop = 0.0
		_rest = 12.0
	_nest.visible = henrietta.carried or henrietta.out
	if henrietta.get_parent() == self:
		_stroll(delta)

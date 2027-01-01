class_name House
extends Node3D
## The hall from map.json: # wall, D door, L hoard. One square is one metre.

const TORCHES := [[2.5, 0.55], [7, 0.55], [11, 0.55], [15, 0.55], [19, 0.55], [3, 7.45], [7, 7.45], [11, 7.45], [15, 7.45]]
const SHADER := preload("res://shaders/surface.gdshader")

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
	_rooms.hide()   # the dug rooms still have to be made out of dirt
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

func nest() -> Vector3:
	return loot_at + Vector3.UP * 0.55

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

## The rooms Nilbog digs, behind the north wall.
func show_rooms(rooms: Dictionary, names: Dictionary) -> void:
	for c in _rooms.get_children():
		_rooms.remove_child(c)
		c.queue_free()
	var i := 0
	for id in names:
		var x := 3.0 + i * 5.0
		i += 1
		if not rooms.has(id):
			continue
		var n := Node3D.new()
		n.position = Vector3(x, 0, -2.3)
		_rooms.add_child(n)
		for b in [[Vector3(4.4, 0.1, 2.6), Vector3(0, -0.05, 0), "8a7058", 1], [Vector3(4.8, 1.1, 0.3), Vector3(0, 0.55, -1.4), "7c6c62", 0], [Vector3(0.3, 1.1, 2.8), Vector3(-2.3, 0.55, 0), "7c6c62", 0], [Vector3(0.3, 1.1, 2.8), Vector3(2.3, 0.55, 0), "7c6c62", 0]]:
			var m := _block(b[0], b[1], b[2], b[3])
			m.reparent(n, false)
		var light := OmniLight3D.new()
		light.position = Vector3(0, 1.8, 0)
		light.light_color = Color({"kitchen": "ffb060", "farm": "80ffb0", "workshop": "ffe080", "nursery": "ffa0c0"}[id])
		light.omni_range = 3.6
		light.light_energy = 1.1
		n.add_child(light)
		var l := Label3D.new()
		l.text = "%s %s" % [names[id].name, "I".repeat(int(rooms[id]))]
		l.font_size = 64
		l.pixel_size = 0.006
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = Vector3(0, 1.5, -1.0)
		n.add_child(l)
		for k in 3 + 2 * int(rooms[id]):
			var p := Vector3(-1.7 + k * 3.4 / (2 + 2 * int(rooms[id])), 0, -0.5 + 0.5 * (k % 2))
			match id:
				"kitchen": _prop(n, "cylinder", [0.5, 0.45, 0.5], p + Vector3(0, 0.25, 0), ["3a3c44", "a04838", "b08040"][k % 3])
				"farm":
					_prop(n, "cylinder", [0.14, 0.35, 0.14], p + Vector3(0, 0.18, 0), "efe4c4")
					_prop(n, "sphere", [0.5, 0.28, 0.5], p + Vector3(0, 0.4, 0), ["58d0a0", "a868d8", "e07858"][k % 3], 0.6)
				"workshop":
					_prop(n, "box", [0.6, 0.45, 0.5], p + Vector3(0, 0.22, 0), "8a6038")
					_prop(n, "cylinder", [0.34, 0.1, 0.34], p + Vector3(0, 0.5, 0), "b0b8c0")
				"nursery": _prop(n, "sphere", [0.36, 0.44, 0.36], p + Vector3(0, 0.2, 0), "f0e0c8", 0.25)

func _prop(parent: Node3D, shape: String, size: Array, where: Vector3, color: String, glow := 0.0) -> void:
	parent.add_child(Shapes.part({"shape": shape, "size": size, "at": [where.x, where.y, where.z], "color": color, "glow": glow}))

func _material(color: String, kind: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("base", Color(color))
	m.set_shader_parameter("kind", kind)
	return m

func _block(size: Vector3, where: Vector3, color: String, kind: int) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = BoxMesh.new()
	m.mesh.size = size
	m.material_override = _material(color, kind)
	m.position = where
	add_child(m)
	return m

func _stop(where: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var col := CollisionShape3D.new()
	col.shape = BoxShape3D.new()
	col.shape.size = size
	body.position = where
	body.add_child(col)
	add_child(body)

func _hoard() -> void:
	var colors := ["d8a830", "b08a50", "8a5ab0", "c05040", "50a090", "e0c870"]
	for i in 6:
		var heap := Node3D.new()
		var a := i * TAU / 6
		heap.position = loot_at + Vector3(cos(a) * 0.62, 0, sin(a) * 0.62)
		add_child(heap)
		for k in 7:
			heap.add_child(Shapes.part({"shape": ["box", "sphere", "cylinder"][k % 3], "size": [randf_range(0.18, 0.4), randf_range(0.15, 0.35), randf_range(0.18, 0.4)],
				"at": [randf_range(-0.25, 0.25), 0.1 + k * 0.07, randf_range(-0.25, 0.25)], "tilt": randf_range(-40, 40), "color": colors[(i + k) % 6], "glow": 0.15}))
		_pile.append(heap)
	henrietta.position = loot_at + Vector3.UP * 0.55
	add_child(henrietta)
	for p in [["sphere", [0.8, 0.22, 0.8], [0, 0, 0], "b08840"], ["sphere", [0.5, 0.46, 0.62], [0, 0.28, 0], "fbf6ea"], ["sphere", [0.27, 0.3, 0.27], [0, 0.62, 0.22], "fbf6ea"],
		["cone", [0.1, 0.12, 0.1], [0, 0.6, 0.38], "f0a020"], ["box", [0.05, 0.14, 0.18], [0, 0.8, 0.2], "d83030"], ["sphere", [0.05, 0.06, 0.05], [0.09, 0.66, 0.32], "141010"],
		["sphere", [0.05, 0.06, 0.05], [-0.09, 0.66, 0.32], "141010"], ["sphere", [0.16, 0.2, 0.16], [0.34, 0.1, 0.2], "ffd040"]]:
		henrietta.add_child(Shapes.part({"shape": p[0], "size": p[1], "at": p[2], "color": p[3], "glow": 0.5 if p[3] == "ffd040" else 0.0}))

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
	henrietta.rotation.y = sin(_time * 0.7) * 0.5
	if henrietta.get_parent() == self and not flying:
		henrietta.position = henrietta.position.lerp(nest(), minf(1.0, delta * 3.0))

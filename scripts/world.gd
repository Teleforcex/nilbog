class_name World
extends Node3D
## The cellar: walls, desk, shelves, lamps, the chute everything falls out of, and Box 1.

const CHUTE := Vector3(0, 3.0, 2.3)
const SHADER := preload("res://shaders/surface.gdshader")
enum { STONE, PLANKS, PLAIN }

var env := Environment.new()
var lamps: Array[OmniLight3D] = []
var _power: Array[float] = []
var _lid: Node3D
var _dark := false
var _dim := 1.0
var _time := 0.0

func _ready() -> void:
	block(Vector3(10, 0.2, 15), Vector3(0, -0.1, -2), "75665a", STONE)
	block(Vector3(10, 0.2, 15), Vector3(0, 3.5, -2), "4a3a2c", PLANKS)
	for x in [-5.0, 5.0]:
		block(Vector3(0.2, 3.6, 15), Vector3(x, 1.7, -2), "86766a", STONE)
	for z in [5.4, -9.5]:
		block(Vector3(10, 3.6, 0.2), Vector3(0, 1.7, z), "86766a", STONE)
	block(Vector3(10, 0.95, 0.6), Vector3(0, 0.475, -0.7), "8a5a34", PLANKS)
	block(Vector3(10, 0.07, 0.75), Vector3(0, 0.98, -0.7), "b07a48", PLANKS)
	for x in [-2.6, 2.3]:
		for y in [0.9, 1.75]:
			block(Vector3(3.6, 0.07, 0.75), Vector3(x, y, 4.85), "87603a", PLANKS)
		for side in [-1.75, 1.75]:
			block(Vector3(0.08, 2.1, 0.7), Vector3(x + side, 1.05, 4.9), "5d4026", PLANKS)
	for y in [0.9, 1.75]:
		block(Vector3(0.75, 0.07, 2.6), Vector3(-4.5, y, 3.0), "87603a", PLANKS)
	crate(Vector3(0.7, 0.6, 0.7), Vector3(-2.9, 0.3, 3.1))
	crate(Vector3(0.9, 0.45, 0.8), Vector3(4.2, 0.22, 2.9))
	crate(Vector3(0.8, 0.8, 0.8), Vector3(-4.3, 0.4, -7.9))
	crate(Vector3(0.6, 0.6, 0.6), Vector3(-4.2, 1.1, -7.9))
	for p in [Vector3(4.4, 0, 0.5), Vector3(-4.4, 0, -4.6), Vector3(-4.4, 0, -5.5)]:
		barrel(p)
	for z in [-3.2, 1.0, 3.9]:  # roof beams
		block(Vector3(10, 0.22, 0.26), Vector3(0, 3.3, z), "4b3320", PLANKS)
	for x in [-4.6, 4.6]:
		block(Vector3(0.5, 3.5, 0.5), Vector3(x, 1.7, -3.2), "95857a", STONE)
	_door()
	_chute()
	_box_one()
	sign_text("LOST & FOUND", Vector3(0, 2.55, 5.28), PI, 0.0055, "ffe2a0", "000000")
	sign_text("NO RETURNS", Vector3(-2.9, 2.0, -9.38), 0.0, 0.006, "e8c45a", "000000")
	lamp(Vector3(-1.6, 2.6, -0.4), "ffdcb0", 0.9, 8.0)
	lamp(Vector3(1.6, 2.6, -2.2), "ffdcb0", 0.9, 8.0)
	lamp(Vector3(-2.8, 2.6, 2.7), "ffd2a0", 1.0, 6.5)
	lamp(Vector3(3.0, 2.6, 2.9), "ffd2a0", 1.0, 6.5)
	lamp(Vector3(0, 2.6, -7.2), "a8c4ff", 1.3, 7.0)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0a090b")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("8a7c94")
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.ssao_enabled = true
	env.fog_enabled = true
	env.fog_light_color = Color("2a2230")
	env.fog_density = 0.02
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)

func surface(color: String, kind: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("base", Color(color))
	m.set_shader_parameter("kind", kind)
	return m

func mesh(shape: PrimitiveMesh, at: Vector3, mat: Material, parent: Node3D = self) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = shape
	m.position = at
	m.material_override = mat
	parent.add_child(m)
	return m

func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

func rod(radius: float, height: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = radius
	c.bottom_radius = radius
	c.height = height
	return c

func solid(shape: Shape3D, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	add_child(body)

func block(size: Vector3, at: Vector3, color: String, kind: int) -> void:
	mesh(box(size), at, surface(color, kind))
	var s := BoxShape3D.new()
	s.size = size
	solid(s, at)

func crate(size: Vector3, at: Vector3) -> void:
	block(size, at, "9a7044", PLANKS)
	for x in [-1, 1]:
		for z in [-1, 1]:
			mesh(box(Vector3(0.07, size.y + 0.02, 0.07)), at + Vector3(x * size.x / 2, 0, z * size.z / 2), surface("5d4026", PLAIN))

func barrel(at: Vector3) -> void:
	var c := rod(0.34, 0.9)
	mesh(c, at + Vector3(0, 0.45, 0), surface("80542e", PLANKS))
	for y in [0.15, 0.75]:
		mesh(rod(0.355, 0.06), at + Vector3(0, y, 0), Shapes.material("3c3f45"))
	var s := CylinderShape3D.new()
	s.radius = 0.35
	s.height = 0.9
	solid(s, at + Vector3(0, 0.45, 0))

func lamp(at: Vector3, color: String, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = Color(color)
	l.light_energy = energy
	l.omni_range = reach
	l.shadow_enabled = true
	add_child(l)
	lamps.append(l)
	_power.append(energy)
	var ball := SphereMesh.new()
	ball.radius = 0.07
	ball.height = 0.17
	var bulb := mesh(ball, Vector3(0, 0.02, 0), Shapes.material(color, 3.0), l)
	bulb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wire := mesh(rod(0.012, 3.4 - at.y), Vector3(0, (3.4 - at.y) / 2 + 0.1, 0), Shapes.material("18181c"), l)
	wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func sign_text(text: String, at: Vector3, turn: float, size: float, color: String, edge: String) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 96
	l.pixel_size = size
	l.modulate = Color(color)
	l.outline_modulate = Color(edge)
	l.rotation.y = turn
	l.position = at
	add_child(l)

func _door() -> void:
	mesh(box(Vector3(1.7, 2.6, 0.1)), Vector3(0, 1.3, -9.37), Shapes.material("101626", 0.6))
	for x in [-0.95, 0.95]:
		mesh(box(Vector3(0.25, 2.8, 0.3)), Vector3(x, 1.4, -9.3), surface("5d4026", PLANKS))
	mesh(box(Vector3(2.2, 0.28, 0.34)), Vector3(0, 2.8, -9.3), surface("5d4026", PLANKS))
	mesh(box(Vector3(2.4, 0.02, 6.6)), Vector3(0, 0.012, -5.4), surface("7a2c34", PLAIN))

func _chute() -> void:
	mesh(rod(0.62, 0.5), CHUTE + Vector3(0, 0.25, 0), Shapes.material("6d5a3a"))
	mesh(rod(0.54, 0.52), CHUTE + Vector3(0, 0.23, 0), Shapes.material("060606"))

func _box_one() -> void:
	block(Vector3(0.6, 0.06, 0.6), Vector3(0, 1.17, 5.0), "87603a", PLANKS)
	block(Vector3(0.5, 0.36, 0.4), Vector3(0, 1.38, 5.0), "c09a50", PLANKS)
	_lid = Node3D.new()
	_lid.position = Vector3(0, 1.57, 5.2)
	add_child(_lid)
	mesh(box(Vector3(0.54, 0.05, 0.44)), Vector3(0, 0.02, -0.2), surface("a8823c", PLANKS), _lid)
	sign_text("1", Vector3(0, 1.38, 4.79), PI, 0.003, "2a1d10", "c09a50")

func open_box() -> void:
	create_tween().tween_property(_lid, "rotation:x", 1.9, 0.5).set_trans(Tween.TRANS_BOUNCE)

func close_box() -> void:
	_lid.rotation.x = 0.0

func set_dark(on: bool) -> void:
	_dark = on
	env.ambient_light_energy = 0.07 if on else 0.5

func set_dim(on: bool) -> void:
	_dim = 0.12 if on else 1.0

func _process(delta: float) -> void:
	_time += delta
	for i in lamps.size():
		var goal := _power[i] * _dim * (1.0 + 0.04 * sin(_time * (7.0 + i) + i))
		if _dark:
			goal = 0.18 if i == 4 else 0.0
		lamps[i].light_energy = lerpf(lamps[i].light_energy, goal, minf(1.0, delta * 5.0))
		lamps[i].get_child(0).visible = lamps[i].light_energy > 0.02

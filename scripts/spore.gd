class_name Spore
extends Node3D
## Healing mushrooms that Nilbog has laid himself. They mend whoever of his people stands beside them, until they are used up.

var cell := Vector2i.ZERO
var left := 60.0          # hit points still in them
var full := 60.0
var _looks: Node3D

func _ready() -> void:
	_looks = ring()
	add_child(_looks)
	use(0.0)

## Smaller as they are used up. True when nothing is left.
func use(hit_points: float) -> bool:
	left -= hit_points
	if _looks:
		_looks.scale = Vector3.ONE * (0.45 + 0.55 * clampf(left / full, 0.0, 1.0))
	return left <= 0.0

static func ring() -> Node3D:
	var out := Node3D.new()
	out.add_child(Shapes.part({"shape": "sphere", "size": [1.16, 0.07, 1.16], "at": [0, 0.0, 0], "color": "2c4a30"}))      # moss
	for i in 9:
		var a := i * 2.4
		var r := 0.42 + 0.12 * (i % 3) if i else 0.0
		var big := 0.7 + 0.16 * (i * 5 % 4) if i else 1.9
		var one := Node3D.new()
		one.position = Vector3(cos(a) * r, 0.02, sin(a) * r)
		one.rotation = Vector3(sin(a) * 0.22, a, cos(a * 1.7) * 0.2)
		one.scale = Vector3.ONE * big
		out.add_child(one)
		for p: Dictionary in [
			{"shape": "cylinder", "size": [0.045, 0.16, 0.045], "at": [0, 0.08, 0], "color": "d8dcc0"},
			{"shape": "cylinder", "size": [0.075, 0.015, 0.075], "at": [0, 0.115, 0], "color": "c0ccac"},        # the collar
			{"shape": "cone", "size": [0.16, 0.045, 0.16], "at": [0, 0.158, 0], "color": "a8ffd0", "glow": 1.3, "tilt": 180.0},     # light from under the cap
			{"shape": "sphere", "size": [0.2, 0.1, 0.2], "at": [0, 0.18, 0], "color": "2f9c68", "glow": 0.25}]:
			one.add_child(Shapes.part(p))
		for k in 4:
			var b := k * 1.9 + i
			one.add_child(Shapes.part({"shape": "sphere", "size": [0.026, 0.016, 0.026], "at": [cos(b) * 0.055, 0.222 - 0.006 * k, sin(b) * 0.055], "color": "d8ffe8", "glow": 1.4}))
	var dust := CPUParticles3D.new()       # what does the healing
	dust.amount = 12
	dust.lifetime = 2.6
	dust.mesh = QuadMesh.new()
	dust.mesh.size = Vector2(0.07, 0.07)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = 0.55
	dust.direction = Vector3.UP
	dust.spread = 30.0
	dust.gravity = Vector3.ZERO
	dust.initial_velocity_min = 0.15
	dust.initial_velocity_max = 0.35
	dust.color = Color(0.5, 1.0, 0.7, 0.7)
	dust.material_override = Cave.glow()
	out.add_child(dust)
	var light := OmniLight3D.new()
	light.position.y = 0.6
	light.light_color = Color("70ffa0")
	light.light_energy = 1.1
	light.omni_range = 2.2
	out.add_child(light)
	return out

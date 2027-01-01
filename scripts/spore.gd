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
	for i in 9:
		var a := i * 2.4
		var r := 0.42 + 0.12 * (i % 3)
		var big := 0.7 + 0.16 * (i * 5 % 4)
		out.add_child(Shapes.part({"shape": "cylinder", "size": [0.035, 0.16 * big, 0.035], "at": [cos(a) * r, 0.08 * big, sin(a) * r], "color": "c8dcc0"}))
		out.add_child(Shapes.part({"shape": "sphere", "size": [0.17 * big, 0.1 * big, 0.17 * big], "at": [cos(a) * r, 0.17 * big, sin(a) * r], "color": "58e890", "glow": 1.6}))
	var light := OmniLight3D.new()
	light.position.y = 0.6
	light.light_color = Color("70ffa0")
	light.light_energy = 1.1
	light.omni_range = 2.2
	out.add_child(light)
	return out

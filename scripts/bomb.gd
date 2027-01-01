class_name Bomb
extends Node3D
## Comes over in an arch to where somebody stood, lies there fizzing, and goes off. The ring shows how far.

signal burst(at: Vector3)

var to := Vector3.ZERO
var wide := 1.6
var fuse := 0.55
var _from := Vector3.ZERO
var _time := 0.0
var _flight := 0.8
var _ball := Node3D.new()
var _ring: MeshInstance3D

func _ready() -> void:
	_from = position
	_flight = clampf(_from.distance_to(to) / 7.0, 0.45, 1.1)
	add_child(_ball)
	for p: Dictionary in [{"shape": "sphere", "size": [0.3, 0.3, 0.3], "at": [0, 0, 0], "color": "1c1a1e"}, {"shape": "cylinder", "size": [0.09, 0.08, 0.09], "at": [0, 0.16, 0], "color": "6a5a48"},
			{"shape": "sphere", "size": [0.1, 0.1, 0.1], "at": [0.04, 0.27, 0], "color": "ffb040", "glow": 6.0}]:
		_ball.add_child(Shapes.part(p))
	_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = wide - 0.07
	t.outer_radius = wide
	_ring.mesh = t
	_ring.scale.y = 0.15
	_ring.material_override = Shapes.material("ff5a30", 1.5)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.top_level = true
	add_child(_ring)
	_ring.global_position = Vector3(to.x, 0.05, to.z)

func _physics_process(delta: float) -> void:
	_time += delta
	var t := minf(1.0, _time / _flight)
	position = _from.lerp(to, t) + Vector3.UP * (0.15 + 0.9 * (1.0 - t) + sin(t * PI) * 1.6)
	_ball.rotation.x += delta * 9.0 * float(t < 1.0)
	_ring.visible = fmod(_time, 0.16) < 0.11
	if _time > _flight + fuse:
		burst.emit(to)
		queue_free()

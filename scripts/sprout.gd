class_name Sprout
extends Node3D
## Sprout Tinker: stands by traps, sets disarmed ones again one at a time, hurries the rest. Hides when heroes come close.

var cell := Vector2i.ZERO
var hiding := 0.0
var ring: MeshInstance3D     # how far it reaches
var _looks := Node3D.new()
var _time := randf() * 9.0

func _ready() -> void:
	add_child(_looks)
	_looks.add_child(Shapes.prop("sprout"))
	ring.hide()
	add_child(ring)

static func circle(reach: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = TorusMesh.new()
	m.mesh.inner_radius = reach - 0.05
	m.mesh.outer_radius = reach
	m.mesh.rings = 48
	m.mesh.ring_segments = 6
	m.material_override = Shapes.material("80e060", 1.2)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.position.y = 0.04
	return m

func work(delta: float, traps: Dictionary, heroes: Array[Hero], tuning: Dictionary) -> void:
	hiding -= delta
	for h in heroes:
		if h.is_up() and h.position.distance_to(position) < tuning.sprout_scare:
			hiding = tuning.sprout_hide
	if hiding > 0.0:
		return
	var busy := false
	for t: Trap in traps.values():
		if t.position.distance_to(position) < tuning.sprout_reach:
			if t.state == "disarmed" and not busy:
				busy = true
				t.touch(delta * 0.3)
			elif t.state == "set" and t.wait > 0.0:
				t.wait -= delta * 0.5

func _process(delta: float) -> void:
	_time += delta
	_looks.scale = _looks.scale.lerp(Vector3.ONE * (1.0 if hiding <= 0.0 else 0.3), minf(1.0, delta * 8.0))
	_looks.rotation.z = sin(_time * 5.0) * 0.08

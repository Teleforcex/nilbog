class_name Sprout
extends Node3D
## Sprout Tinker: stands by traps, sets disarmed ones again one at a time, hurries the rest. Hides when heroes come close.

var cell := Vector2i.ZERO
var hiding := 0.0
var _looks := Node3D.new()
var _time := randf() * 9.0

func _ready() -> void:
	add_child(_looks)
	_looks.add_child(Shapes.prop("sprout"))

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

class_name Trap
extends Node3D
## Sits on one square, never blocks it. Goes off under the first hero, then resets.

signal sprung(trap: Trap, who: Hero)

var kind := ""
var data: Dictionary
var cell := Vector2i.ZERO
var wait := 0.0
var _moves := Node3D.new()

func setup(k: String, d: Dictionary, at: Vector2i) -> void:
	kind = k
	data = d
	cell = at
	add_child(_moves)
	match kind:
		"spikes":
			_part("box", [0.86, 0.06, 0.86], [0, 0.03, 0], "6a4a2c", self)
			for x in 3:
				for z in 3:
					_part("box", [0.05, 0.4, 0.03], [x * 0.26 - 0.26, 0.22, z * 0.26 - 0.26], "c4ccd4")
					_part("box", [0.14, 0.12, 0.03], [x * 0.26 - 0.26, 0.42, z * 0.26 - 0.26], "c4ccd4")
		"glue":
			_part("cylinder", [0.9, 0.05, 0.8], [0, 0.03, 0], "d8c890", self)
			_part("sphere", [0.4, 0.14, 0.34], [0.15, 0.06, 0.1], "e6d8a4")
			_part("sphere", [0.26, 0.12, 0.24], [-0.22, 0.05, -0.14], "e6d8a4")
		"feathers":
			_part("box", [0.5, 0.02, 0.5], [0, 0.02, 0], "a04848", self)
			_part("cylinder", [0.02, 1.4, 0.02], [0, 2.4, 0], "c8b080", self)
			_part("sphere", [0.7, 0.34, 0.5], [0, 1.75, 0], "f0ecf8")

func _part(shape: String, size: Array, at: Array, color: String, parent: Node3D = _moves) -> void:
	parent.add_child(Shapes.part({"shape": shape, "size": size, "at": at, "color": color}))

func ready_to_go() -> bool:
	return wait <= 0.0

func spring(who: Hero) -> void:
	wait = data.reset
	sprung.emit(self, who)

func _physics_process(delta: float) -> void:
	wait -= delta
	var s := 1.0 if ready_to_go() else 0.25
	_moves.scale.y = lerpf(_moves.scale.y, s, minf(1.0, delta * 9.0))
	if kind == "feathers":
		_moves.visible = ready_to_go()

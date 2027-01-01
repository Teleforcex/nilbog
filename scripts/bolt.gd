class_name Bolt
extends Node3D
## A wizard's bolt or an elf's arrow: flies straight to where Nilbog stood. Step aside.

signal hit(damage: float)

var way := Vector3.ZERO
var speed := 6.0
var damage := 7.0
var color := "90c8ff"
var looks := ""            # "" is magic; arrow, quarrel, axe, knife
var _spin: Node3D
var nilbog: Nilbog
var house: House
var _left := 1.6

func _ready() -> void:
	if looks == "":
		add_child(Shapes.part({"shape": "sphere", "size": [0.26, 0.26, 0.26], "at": [0, 0.7, 0], "color": color, "glow": 4.0}))
		for i in 3:   # what it leaves behind
			add_child(Shapes.part({"shape": "sphere", "size": [0.17 - i * 0.04, 0.17 - i * 0.04, 0.17 - i * 0.04], "at": [-way.x * 0.2 * (i + 1), 0.7, -way.z * 0.2 * (i + 1)], "color": color, "glow": 2.5}))
		return
	rotation.y = atan2(way.x, way.z)
	if looks in ["axe", "knife"]:   # head over heels
		_spin = Node3D.new()
		_spin.position.y = 0.8
		add_child(_spin)
		var bits := [{"shape": "box", "size": [0.04, 0.6, 0.04], "at": [0, -0.05, 0], "color": "5a3a22"}, {"shape": "box", "size": [0.03, 0.2, 0.36], "at": [0, 0.2, 0.04], "color": "b0b8c0"}]
		if looks == "knife":
			bits = [{"shape": "box", "size": [0.03, 0.14, 0.03], "at": [0, -0.12, 0], "color": "3a2418"}, {"shape": "box", "size": [0.012, 0.3, 0.05], "at": [0, 0.1, 0], "color": "d0d8e0"}]
		for p: Dictionary in bits:
			_spin.add_child(Shapes.part(p))
		return
	for p: Dictionary in [{"shape": "box", "size": [0.025, 0.025, 0.7], "at": [0, 0.75, 0], "color": "8a6a40"}, {"shape": "box", "size": [0.07, 0.02, 0.1], "at": [0, 0.75, 0.38], "color": "d0d8e0"},
			{"shape": "box", "size": [0.11, 0.015, 0.14], "at": [0, 0.75, -0.3], "color": "e8e4d8"}, {"shape": "box", "size": [0.015, 0.11, 0.14], "at": [0, 0.75, -0.3], "color": "60a050"}]:
		add_child(Shapes.part(p))
	if looks == "quarrel":   # short and thick
		scale = Vector3(1.6, 1.0, 0.7)

func _physics_process(delta: float) -> void:
	position += way * speed * delta
	_left -= delta
	if _spin:
		_spin.rotation.x += delta * 20.0
	var c := house.cell(position)
	if not house.grid.is_in_boundsv(c) or house.grid.is_point_solid(c):
		queue_free()
		return
	if nilbog.up() and position.distance_to(nilbog.position) < 0.5:
		hit.emit(damage)
		_left = 0.0
	if _left <= 0.0:
		queue_free()

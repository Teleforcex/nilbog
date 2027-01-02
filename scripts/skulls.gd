class_name Skulls
extends Node3D
## Black skulls of smoke that wisp through the stink cloud: they rise out of the middle, go round, grow, and are gone.

const FACE := preload("res://textures/skull.png")

var many := 1
var wide := 1.9
var _all := []
var _at := 0.0

func _ready() -> void:
	for i in many:
		var s := Sprite3D.new()
		s.texture = FACE
		s.pixel_size = 0.0052
		s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		s.shaded = false
		s.transparent = true
		s.render_priority = 3
		add_child(s)
		_all.append(s)

func _process(delta: float) -> void:
	_at += delta
	for i in _all.size():
		var k := fposmod(_at * 0.42 + float(i) / _all.size(), 1.0)   # its life: out of the floor and up
		var turn := TAU * (float(i) * 0.382 + 0.55 * k) + _at * 0.5
		var out := wide * (0.25 + 0.55 * sin(k * PI * 0.5))
		_all[i].position = Vector3(cos(turn) * out, 0.15 + 1.5 * k + 0.08 * sin(_at * 5.0 + i), sin(turn) * out)
		_all[i].scale = Vector3.ONE * (0.55 + 0.75 * k)
		_all[i].modulate = Color(1, 1, 1, 0.9 * sin(k * PI))

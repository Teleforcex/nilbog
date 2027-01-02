class_name Rock
extends Node3D
## A thrown rock: hits the first hero in its way, or a wall.

signal hit(who: Hero, way: Vector3)
signal broke(at: Vector3)

var way := Vector3.ZERO
var speed := 15.0
var left := 9.0          # metres still to fly
var heroes: Array[Hero] = []
var house: House
var not_him: Hero        # it has just bounced off him
var pot := false
var through := 0         # goes on through so many heroes
var looks := {}          # size, colour and glow of what he throws now
var _looks: Node3D

func _ready() -> void:
	var big := float(looks.get("size", 1.0))
	if pot:
		_looks = Shapes.part({"shape": "sphere", "size": [0.42, 0.36, 0.42], "at": [0, 0, 0], "color": "3a3634"})
	else:
		_looks = model(looks)
	_looks.position.y = 0.8
	add_child(_looks)
	if looks.has("shine"):   # a tail of whatever magic is in it
		var p := CPUParticles3D.new()
		p.amount = 14
		p.lifetime = 0.35
		p.local_coords = false
		p.mesh = QuadMesh.new()
		p.mesh.size = Vector2.ONE * 0.3
		p.material_override = Cave.glow()
		p.color = Color(looks.shine)
		p.gravity = Vector3.ZERO
		p.scale_amount_min = 0.4
		p.position.y = 0.7
		add_child(p)

func _physics_process(delta: float) -> void:
	if not is_instance_valid(house):      # thrown in the last moment of a night that is over
		queue_free()
		return
	position += way * speed * delta
	left -= speed * delta
	_looks.rotation += Vector3(14, 9, 0) * delta
	_looks.position.y = minf(0.8, 0.25 + left * 0.3)
	for h in heroes:
		var to := h.position - position
		to.y = 0
		if h != not_him and h.is_up() and to.length() < 0.5:
			hit.emit(h, way)
			if through > 0 and not pot:
				through -= 1
				not_him = h
				return
			queue_free()
			return
	var c := house.cell(position)
	if left <= 0.0 or not house.grid.is_in_boundsv(c) or house.grid.is_point_solid(c):
		broke.emit(position)
		queue_free()

## What he throws at this rank, as a thing of its own. His left hand on the paper doll holds the same.
static func model(of: Dictionary) -> Node3D:
	var n := Node3D.new()
	var c: String = of.get("color", "8a7c6c")
	var big := 0.2 * float(of.get("size", 1.0))
	var glow := float(of.get("glow", 0.0))
	var bits: Array = []
	var round_ := func(at: Array, size: Array, color: String, light := 0.0) -> void:
		bits.append({"shape": "sphere", "size": size, "at": at, "color": color, "glow": light})
	match String(of.get("shape", "stone")):
		"pebbles":
			for p: Array in [[-0.3, 0, 0.1, 0.6], [0.3, 0.05, 0.15, 0.55], [0, 0.1, -0.3, 0.65]]:
				round_.call([p[0] * big, p[1] * big, p[2] * big], [p[3] * big, p[3] * big * 0.75, p[3] * big * 0.9], c)
		"egg":
			round_.call([0, 0, 0], [0.8 * big, 1.1 * big, 0.8 * big], c)
			for p: Array in [[0.25, 0.2, 0.25], [-0.28, -0.1, 0.22], [0.05, -0.3, 0.3], [0.1, 0.25, -0.3], [-0.3, 0.2, -0.15]]:
				round_.call([p[0] * big, p[1] * big, p[2] * big], [0.2 * big, 0.2 * big, 0.2 * big], "5a7020")
			round_.call([0.1 * big, 0.48 * big, 0], [0.3 * big, 0.16 * big, 0.3 * big], "3c4a14")
		"flint":
			for p: Array in [[0, 0.3, 0], [0.1, 0.05, 35], [-0.14, 0.08, -40], [0, -0.3, 180]]:
				bits.append({"shape": "cone", "size": [0.5 * big, 0.95 * big, 0.3 * big], "at": [p[0] * big, p[1] * big, 0], "color": c, "tilt": p[2] if absf(p[2]) > 1.0 else 0.0})
		"hedgehog":   # he volunteered
			round_.call([0, 0, 0], [0.9 * big, 0.8 * big, big], c)
			round_.call([0, -0.1 * big, 0.5 * big], [0.42 * big, 0.36 * big, 0.45 * big], "c8a078")
			round_.call([0, -0.08 * big, 0.74 * big], [0.13 * big, 0.12 * big, 0.12 * big], "140c08")
			for s: float in [-1.0, 1.0]:
				round_.call([s * 0.14 * big, 0.06 * big, 0.63 * big], [0.1 * big, 0.1 * big, 0.08 * big], "0c0806")
		"iron":
			round_.call([0, 0, 0], [big, big, big], c)
			bits.append({"shape": "cylinder", "size": [1.05 * big, 0.14 * big, 1.05 * big], "at": [0, 0, 0], "color": "5c5e64"})
			for i in 6:
				round_.call([cos(i * TAU / 6.0) * 0.52 * big, 0, sin(i * TAU / 6.0) * 0.52 * big], [0.13 * big, 0.13 * big, 0.13 * big], "c8a050")
		"snow":
			round_.call([0, 0, 0], [0.95 * big, 0.9 * big, 0.95 * big], c, glow * 0.5)
			round_.call([0.28 * big, 0.2 * big, 0.3 * big], [0.35 * big, 0.3 * big, 0.3 * big], "5a5c64")
			for p: Array in [[-0.3, 0.3, 0.15], [0.1, -0.35, 0.25], [-0.2, 0, -0.4]]:
				round_.call([p[0] * big, p[1] * big, p[2] * big], [0.45 * big, 0.4 * big, 0.4 * big], "f4fbff", glow)
		"bomb":
			round_.call([0, 0, 0], [big, big, big], "26262e")
			bits.append({"shape": "cylinder", "size": [0.3 * big, 0.2 * big, 0.3 * big], "at": [0, 0.52 * big, 0], "color": "54545e"})
			bits.append({"shape": "cylinder", "size": [0.07 * big, 0.36 * big, 0.07 * big], "at": [0.05 * big, 0.74 * big, 0], "color": "c8b888", "tilt": -20.0})
			round_.call([0.12 * big, 0.93 * big, 0], [0.18 * big, 0.18 * big, 0.18 * big], "ffc040", 4.0)
		"coal":
			round_.call([0, 0, 0], [0.8 * big, 0.75 * big, 0.8 * big], c, 2.2)
			for p: Array in [[0.24, 0.2, 0.12], [-0.25, 0.15, 0.16], [0, -0.26, 0.15], [0.16, 0, -0.28], [-0.2, -0.08, -0.22], [0, 0.32, -0.08]]:
				round_.call([p[0] * big, p[1] * big, p[2] * big], [0.5 * big, 0.46 * big, 0.5 * big], "1c1412")
		"thunder":
			round_.call([0, 0, 0], [0.75 * big, 0.7 * big, 0.75 * big], "3c3c58")
			for p: Array in [[0.32, 0.35, -42], [-0.34, 0.3, 48], [0.05, 0.52, 0], [0.38, -0.2, -110], [-0.36, -0.24, 115]]:
				bits.append({"shape": "cone", "size": [0.2 * big, 0.6 * big, 0.2 * big], "at": [p[0] * big, p[1] * big, 0], "color": c, "tilt": p[2], "glow": 1.8})
		"moon":
			round_.call([0, 0, 0], [0.95 * big, 0.95 * big, 0.95 * big], c, glow * 0.6)
			for p: Array in [[0.22, 0.2, 0.32], [-0.26, 0.05, 0.33], [0.06, -0.28, 0.33], [-0.1, 0.36, 0.2], [0.3, -0.1, -0.3], [-0.25, 0.1, -0.35]]:
				round_.call([p[0] * big, p[1] * big, p[2] * big], [0.25 * big, 0.25 * big, 0.14 * big], "6a4c9c")
		_:
			round_.call([0, 0, 0], [big, 0.8 * big, 0.88 * big], c, glow)
			round_.call([0.2 * big, 0.14 * big, 0.1 * big], [0.6 * big, 0.55 * big, 0.6 * big], c, glow)
	for b: Dictionary in bits:
		n.add_child(Shapes.part(b))
	if of.get("shape", "") == "hedgehog":   # the spines stand out all round, backwards
		for i in 26:
			var y := 0.85 - 1.3 * i / 25.0
			var a := i * 2.4
			var way_ := Vector3(cos(a) * sqrt(maxf(0.05, 1.0 - y * y)), y, sin(a) * sqrt(maxf(0.05, 1.0 - y * y)) - 0.35).normalized()
			if way_.z > 0.45:
				continue
			var q := Shapes.part({"shape": "cone", "size": [0.07 * big, 0.4 * big, 0.07 * big], "at": [0, 0, 0], "color": "d8c8a0"})
			q.position = way_ * big * 0.56
			q.quaternion = Quaternion(Vector3.UP, way_)
			n.add_child(q)
	return n

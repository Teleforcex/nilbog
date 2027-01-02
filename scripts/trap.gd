class_name Trap
extends Node3D
## Sits on one square and never blocks it. Goes off under a hero, then resets.
## Disarmed: walk over it to set it again. Broken: mend it between raids.

var kind := ""
var data: Dictionary
var cell := Vector2i.ZERO
var face := Vector2i.ZERO   # a trap on a wall looks this way
var turned := false       # a long one lies the other way
var work := 0             # how good his workshop was when this was last looked after
var magic := 0            # and his magic. Both can be seen on it
var state := "set"        # set, disarmed, broken
var wait := 0.0
var haste := 1.0          # rooms and gear make this bigger
var fuse := -1.0          # a chest bites when this runs out
signal bitten
const HIDES := ["keg", "feathers", "floor", "chili", "boneshooter", "saw"]   # gone until they are set again
var twin: Trap            # the second trap on the same square; it goes off together with this one, and may have a twin of its own
var boost := 1.0          # a good recipe hurts more
var hp := 0.0            # false gold only
var _bar: MeshInstance3D
var _sub := false
var _touch := 0.0
var _swing := 9.0         # seconds since the log came down
var _lid := 0.0
var watch := Vector3.INF
var _moves := Node3D.new()
var _still := Node3D.new()
var _wings: Array[Node3D] = []
var _flag := Node3D.new()
var _marks := Node3D.new()

func setup(k: String, d: Dictionary, at: Vector2i) -> void:
	kind = k
	data = d
	cell = at
	hp = float(d.get("hp", 0.0))
	for n in [_still, _moves, _flag, _marks]:
		add_child(n)
	var model: Node3D = Shapes.prop(kind)
	for part in [["still", _still], ["moves", _moves]]:
		var n := model.find_child(part[0], true, false)
		n.owner = null
		n.reparent(part[1], false)
	for side in ["left", "right"]:   # only the goose has wings
		var w := model.find_child(side, true, false)
		if w:
			w.owner = null
			w.reparent(_moves, false)
			_wings.append(w)
	model.free()
	_part("box", [0.5, 0.06, 0.08], [0, 0.5, 0], "f0c040", _flag, 45.0)
	_part("box", [0.5, 0.06, 0.08], [0, 0.5, 0], "f0c040", _flag, -45.0)
	_flag.hide()

## The squares a trap of that kind takes up when its first one is c: one, two or four.
static func squares(d: Dictionary, c: Vector2i, other_way := false) -> Array:
	var size: Array = d.get("size", [1, 1])
	var out := []
	for x in int(size[1 if other_way else 0]):
		for y in int(size[0 if other_way else 1]):
			out.append(c + Vector2i(x, y))
	return out

func covers() -> Array:
	return squares(data, cell, turned)

func _part(shape: String, size: Array, at: Array, color: String, parent: Node3D = _moves, tilt := 0.0) -> void:
	parent.add_child(Shapes.part({"shape": shape, "size": size, "at": at, "color": color, "tilt": tilt}))

## Two or three in one. The others keep nothing of their own: state and waiting are this one's.
func join(k: String, d: Dictionary, more := 1.0) -> void:
	if twin:
		twin.join(k, d)
	else:
		twin = Trap.new()
		twin._sub = true
		add_child(twin)
		twin.setup(k, d, cell)
	boost = more
	if _sub:
		return
	hp = full_hp()
	var all: Array[Trap] = [self]
	while all[-1].twin:
		all.append(all[-1].twin)
	for i in all.size():
		var t := all[i]
		if t.kind == "feathers":
			continue
		if data.has("wall"):   # side by side
			t._shift(Vector3((i - 0.5) * 0.55, 0, 0), 0.72)
		elif all.size() == 2:
			t._shift(Vector3([-0.16, 0.18][i], 0, [0.16, -0.18][i]), 0.72)
		else:
			t._shift(Vector3(sin(i * TAU / 3.0), 0, cos(i * TAU / 3.0)) * 0.24, 0.6)

var _box: Node3D
func _shift(by: Vector3, size: float) -> void:
	if _box == null:
		_box = Node3D.new()
		add_child(_box)
		_still.reparent(_box, false)
		_moves.reparent(_box, false)
	_box.position = by
	_box.scale = Vector3.ONE * size

func kinds() -> Array:
	return [kind] if twin == null else [kind] + twin.kinds()

func parts() -> Array:
	return [data] if twin == null else [data] + twin.parts()

const HIDDEN := 2        # from so much magic on they overlook it half the time
const DOUBLE := 6        # it counts as two in a chain
const SELF := 8          # unhooked, it sets itself again
const METAL := [["5a5048", 0.0], ["8a6a4a", 0.0], ["9aa4ac", 0.0], ["d8a83c", 0.25]]   # rusty, bronze, steel, brass
var _wheel: Node3D
var _runes: Array = []

## What his workshop and his magic have made of it: iron at the corners, then better metal, studs and a cog; then signs that glow.
func dress(shop: int, spells: int) -> void:
	if _sub or shop == work and spells == magic and _marks.get_child_count() > 0:
		return
	work = shop
	magic = spells
	for n in _marks.get_children():
		_marks.remove_child(n)
		n.queue_free()
	_wheel = null
	_runes.clear()
	var size: Array = data.get("size", [1, 1])
	var wall := data.has("wall")
	var wide := 0.3 if wall else float(size[0]) * 0.5 - 0.07
	var deep := 0.3 if wall else float(size[1]) * 0.5 - 0.07
	var on := Node3D.new()      # on a wall the same things stand upright behind it
	_marks.add_child(on)
	if wall:
		on.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.95, 0.03))
	if work > 0:
		var metal: Array = METAL[mini((work - 1) / 2, METAL.size() - 1)]
		for x in [-1, 1]:
			for z in [-1, 1]:
				_mark(on, "box", [0.24, 0.035, 0.06], [x * (wide - 0.09), 0.03, z * deep], metal)
				_mark(on, "box", [0.06, 0.035, 0.24], [x * wide, 0.03, z * (deep - 0.09)], metal)
				if work % 2 == 0 or work > 4:
					_mark(on, "sphere", [0.08, 0.07, 0.08], [x * wide, 0.05, z * deep], metal)
		if work >= 3:      # a cog, for the springs
			_wheel = Node3D.new()
			_wheel.position = Vector3(wide, 0.085, 0)
			on.add_child(_wheel)
			_mark(_wheel, "cylinder", [0.2, 0.03, 0.2], [0, 0, 0], metal)
			for i in 8:
				var a := i * TAU / 8.0
				_mark(_wheel, "box", [0.05, 0.03, 0.05], [cos(a) * 0.115, 0, sin(a) * 0.115], metal)
				_wheel.get_child(-1).rotation.y = -a
			_mark(_wheel, "cylinder", [0.06, 0.05, 0.06], [0, 0.01, 0], ["3a2a1a", 0.0])
	if magic >= HIDDEN:
		var ring := MeshInstance3D.new()
		ring.mesh = PlaneMesh.new()
		ring.mesh.size = Vector2(wide * 2.5, deep * 2.5)
		ring.material_override = _signs(5 if magic < DOUBLE else 8, "b060ff" if magic < DOUBLE else "60d0ff" if magic < SELF else "ffb040")
		ring.position.y = 0.045
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		on.add_child(ring)
		_runes.append(ring)

static var _inks := {}

## The glowing signs of one rank, shared by all traps that have it.
static func _signs(many: int, color: String) -> ShaderMaterial:
	if not _inks.has(color):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/rune.gdshader")
		m.set_shader_parameter("signs", load("res://textures/floor/runes%d.png" % many))
		m.set_shader_parameter("color", Color(color))
		_inks[color] = m
	return _inks[color]

func _mark(on: Node3D, shape: String, size: Array, at: Array, look: Array) -> void:
	on.add_child(Shapes.part({"shape": shape, "size": size, "at": at, "color": look[0], "glow": look[1]}))

func ready_to_go() -> bool:
	return state == "set" and wait <= 0.0 and (visible or _sub)   # not while it is being carried

func sprung() -> void:
	_swing = 0.0
	for d: Dictionary in parts():
		wait = maxf(wait, d.reset)
		fuse = maxf(fuse, d.get("fuse", -1.0))
	if twin:
		twin.sprung()

## False gold can be hit until it breaks.
func batter(n: float) -> bool:
	hp -= n
	_show_hp()
	if hp <= 0.0 and state == "set":
		spoil("broken")
		return true
	return false

func _show_hp() -> void:
	if _bar == null:
		_bar = Shapes.part({"shape": "box", "size": [0.7, 0.07, 0.02], "at": [0, 1.35, 0], "color": "e0a82c", "glow": 0.5})
		_bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_bar)
	_bar.visible = hp > 0.0 and hp < full_hp()
	_bar.scale.x = maxf(0.01, hp / full_hp())
	_bar.rotation.y = Shapes.yaw

func full_hp() -> float:
	return parts().reduce(func(n: float, d: Dictionary) -> float: return n + float(d.get("hp", 0.0)), 0.0)

func spoil(how: String) -> void:
	state = how
	_touch = 0.0

func mend() -> void:
	hp = full_hp()
	_show_hp()
	state = "set"
	wait = 0.0

func worth() -> int:
	return parts().reduce(func(n: int, d: Dictionary) -> int: return n + int(d.cost), 0)

func bones() -> int:
	return parts().reduce(func(n: int, d: Dictionary) -> int: return n + int(d.get("bones", 0)), 0)

func _physics_process(delta: float) -> void:
	if twin:
		twin.state = state
		twin.wait = wait
	if fuse > 0.0:
		fuse -= delta
		if fuse <= 0.0 and not _sub:
			bitten.emit()
	wait -= delta * haste
	if state == "disarmed" and magic >= SELF and not _sub:
		touch(delta * 0.12)
	if _wheel:
		_wheel.rotation.y += delta * (1.2 if ready_to_go() else 7.0)
	for i in _runes.size():
		_runes[i].visible = state == "set"
	_moves.visible = state != "broken"
	_flag.visible = state != "set" and not _sub
	_flag.rotation.y += delta * 2.0
	if watch.is_finite() and state == "set":   # snowman and spoon turn to whom they throw at
		rotation.y = lerp_angle(rotation.y, atan2(watch.x - position.x, watch.z - position.z), minf(1.0, delta * 7.0))
	match kind:
		"mimic":   # opens by itself, and shuts on a hand
			_swing += delta
			_lid = lerpf(_lid, 1.2 if _swing < 0.5 else 0.06 * maxf(0.0, sin(Time.get_ticks_msec() * 0.0013 + cell.x)) if state == "set" else 0.7, minf(1.0, delta * 16.0))
			_about(Vector3(0, 0.32, -0.2), -_lid, 0.0)
		"falsehoard":   # falls on its face
			_swing += delta
			_lid = lerpf(_lid, 0.0 if ready_to_go() else 1.35, minf(1.0, delta * (4.0 if ready_to_go() else 14.0)))
			_about(Vector3(0, 0.02, 0), _lid, 0.0)
		"goose":   # shifts from foot to foot, then goes for them with everything she has
			_swing += delta
			var now := Time.get_ticks_msec() * 0.001 + cell.x
			var mad := _swing < 1.1
			var calm := 1.0 if ready_to_go() else 0.45   # afterwards she sits
			_lid = lerpf(_lid, 1.0 if mad else 0.0, minf(1.0, delta * (18.0 if mad else 3.0)))
			for i in _wings.size():
				var s := -1.0 if i == 0 else 1.0
				var beat := sin(_swing * 34.0) * 0.9 if mad else 0.12 * sin(now * 1.7) + (0.5 if fmod(now, 7.0) < 0.5 else 0.0) * absf(sin(now * 20.0)) - 0.25 * float(calm < 1.0)
				var hinge := Vector3(s * 0.09, 0.43, 0.0)
				var turn := Basis(Vector3.BACK, s * beat)
				_wings[i].transform = Transform3D(turn, hinge - turn * hinge)
			_moves.rotation = Vector3(0.35 * _lid * sin(_swing * 17.0) + 0.05 * sin(now * 2.3), 0.3 * sin(now * 0.9) * (1.0 - _lid) + _lid * sin(_swing * 9.0) * 0.8, 0.07 * sin(now * 2.9))
			_moves.position = Vector3(0, 0.22 * _lid * absf(sin(_swing * 12.0)), 0.3 * _lid * sin(_swing * 9.0))
			_moves.scale.y = lerpf(_moves.scale.y, calm, minf(1.0, delta * 5.0))
		"eels":
			_swing += delta
			var wild := clampf(1.2 - _swing, 0.0, 1.0)
			var t_ := Time.get_ticks_msec() * 0.001
			_moves.position = Vector3(0.05 * sin(t_ * 1.3) + 0.09 * wild * sin(_swing * 31.0), -0.06 + 0.04 * sin(t_ * 2.1) + 0.14 * wild - (0.0 if ready_to_go() else 0.2), 0.04 * sin(t_ * 1.7))
			_spark(wild)
		"pickle":
			_swing += delta
			var boil := clampf(3.0 - _swing, 0.0, 1.0)
			var t_ := Time.get_ticks_msec() * 0.001
			_moves.rotation.y = 0.12 * sin(t_ * 0.5) + boil * 0.3 * sin(_swing * 6.0)
			_moves.position.y = 0.012 * sin(t_ * 1.9) + 0.05 * boil * absf(sin(_swing * 17.0)) - (0.0 if ready_to_go() else 0.05)
		"bell":   # hangs, falls, rings, and goes up again on its rope
			_swing += delta
			var down := _swing < 1.6
			for m: GeometryInstance3D in _moves.find_children("*", "GeometryInstance3D", true, false):   # up there one looks through it
				m.transparency = lerpf(m.transparency, 0.0 if down else 0.72, minf(1.0, delta * (20.0 if down else 2.0)))
			_moves.position.y = lerpf(_moves.position.y, -2.3 if down else 0.0, minf(1.0, delta * (26.0 if down else 1.1)))
			_moves.rotation = Vector3(0.05, 0, 0.07) * sin(_swing * 40.0) * clampf(0.9 - _swing, 0.0, 1.0) if down else Vector3(0.02 * sin(_swing), 0, 0.02 * cos(_swing * 0.8))
		_:
			_moves.scale.y = lerpf(_moves.scale.y, 1.0 if ready_to_go() else 0.25, minf(1.0, delta * 9.0))
	if kind in HIDES:
		_moves.visible = ready_to_go()
		_moves.scale.y = 1.0

var _flash: OmniLight3D

## The water lights up while the eels are at it.
func _spark(wild: float) -> void:
	if _flash == null:
		if wild <= 0.0:
			return
		_flash = OmniLight3D.new()
		_flash.light_color = Color("fff080")
		_flash.omni_range = 3.5
		_flash.position.y = 0.6
		add_child(_flash)
	_flash.light_energy = wild * (2.5 if sin(_swing * 47.0) > 0.0 else 0.4)

func _about(hinge: Vector3, angle: float, up: float) -> void:
	var turn := Basis(Vector3.RIGHT, angle)
	_moves.transform = Transform3D(turn, hinge - turn * (hinge - Vector3.UP * up))

## Somebody is standing over it, setting it again. True when it is done.
func touch(seconds: float) -> bool:
	if state != "disarmed":
		return false
	_touch += seconds
	if _touch < 0.5:
		return false
	mend()
	return true

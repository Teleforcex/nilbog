class_name Figure
extends Doll
## A sculpted, animated person from models/. Does all a Doll does.

const KINDS := {
	"goblin": {"high": 13.3, "wide": 1.14, "hand": "hand_R", "run": "run", "pace": 1.5},
	"men": {"high": 4.23, "hand": "wep_pos_R", "run": "run", "pace": 1.25},
	"women": {"high": 4.02, "hand": "wep_pos_R", "run": "run", "pace": 1.3},
}
## Who wears what out of the big wardrobe of men.glb and women.glb. "tint" colours pieces whose name has that in it.
const WEARS := {
	"fighter": {"kind": "men", "on": ["heavy_armor", "heavy_boots", "heavy_gloves", "heavy_helmet", "head_default", "shield"], "tint": {"heavy": "b8ad9e"}},
	"rogue": {"kind": "women", "on": ["medium_armor", "medium_boots", "medium_gloves", "medium_helmet", "head_default"], "tint": {"medium": "d4bcf4"}},
	"wizard": {"kind": "men", "on": ["light_armor_4", "light_boots", "light_gloves", "light_helmet", "head_6", "beard"], "tint": {"light": "8ca0ff"}},
	"cleric": {"kind": "women", "on": ["light_armor_3", "light_boots", "light_gloves_3", "head_2", "hair_2", "mitre", "stole"], "tint": {"light_armor": "!d8ccb0", "light_boots": "e8dcc0", "light_gloves": "e8dcc0"}},
	"knight": {"kind": "men", "on": ["heavy_armor", "heavy_boots", "heavy_gloves", "heavy_helmet", "head_default", "plume", "knight", "cape"], "tint": {"heavy": "f0b850", "cape": "b02838"}},
	"volunteer": {"kind": "men", "on": ["light_armor_2", "light_boots_2", "hands_default", "head_3", "hair_4", "straw", "scarf"], "tint": {}},
	"king": {"kind": "men", "on": ["hands_default", "feet_default", "head_5", "hair_2", "kingcrown", "kingrobe", "kingbeard"], "tint": {}},
}
const UNDER := ["body_default", "feet_default", "undies"]   # what is left when the armour comes off
const GRIP := 0.24          # where on the pole of the pan his hand is
var _kind := ""
var _anim: AnimationPlayer
var _own := 0.0        # so long an action goes before walking and standing
var _still := 0.0
var _dead := false
var _spot := Node3D.new()   # clothes and feathers hang here
var _blink: StandardMaterial3D
var _meshes: Array = []
var _bones: Skeleton3D
var _hand := -1
var _pan: Node3D
var _shine: OmniLight3D     # what a better pan throws on the ground
var _carried := 1.0         # 1: the pan over his shoulder, 0: where the blow takes it
var _casts := false
static var _dyed := {}

func _init() -> void:
	process_priority = 10    # after the animation, so that the pan follows the hands at once

func build(d: Dictionary) -> void:
	var dress: Dictionary = WEARS.get(d.figure, {})
	_kind = dress.get("kind", d.figure)
	_casts = d.has("cast")
	tall = d.height
	var k: Dictionary = KINDS[_kind]
	add_child(_body)
	var model: Node3D = load("res://models/%s.glb" % _kind).instantiate()
	var wide: float = k.get("wide", 1.0)
	model.scale = Vector3(wide, 1.0, wide) * tall / k.high
	_body.add_child(model)
	_anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	_anim.playback_default_blend_time = 0.08
	for a in ["idle", "run"]:
		_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_meshes = model.find_children("*", "MeshInstance3D", true, false)
	_blink = StandardMaterial3D.new()
	_blink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_blink.albedo_color = Color(1, 0.75, 0.6, 0.55)
	_blink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for m: MeshInstance3D in _meshes:
		if dress:
			m.visible = _piece(m) in dress.on or _piece(m) == "cape" and d.has("cape") and not d.has("king")
			for what in dress.tint:
				if what in m.name:
					_dye(m, dress.tint[what])
			if _piece(m) == "cape" and d.has("cape") and not dress.tint.has("cape"):
				_dye(m, d.cape)
			if _piece(m) == "undies":
				_dye(m, d.get("pants", "ffffff"))
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i) as StandardMaterial3D
			if mat:   # a bright edge, so that he stands out from the dark
				mat.rim_enabled = true
				mat.rim = 0.5
				mat.rim_tint = 0.4
	_bones = model.find_children("*", "Skeleton3D", true, false)[0]
	_hand = _bones.find_bone(k.hand)
	if d.get("tool", "") == "pan":
		_pan = Shapes.prop("pan")
		_body.add_child(_pan)
	else:
		var hand := BoneAttachment3D.new()
		hand.bone_name = k.hand
		_bones.add_child(hand)
		_arm.scale = Vector3.ONE * k.high / tall
		hand.add_child(_arm)
		_held_thing(d.get("tool", "sword"))
	if dress.is_empty():
		outfit([])
	_anim.play("idle")
	_anim.seek(randf() * 0.5)

func _iron(mesh: Mesh, at: Vector3, color := "50545c", turn := Vector3.ZERO, glow := 0.0) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.metallic = 0.4
	mat.roughness = 0.4
	mat.rim_enabled = true
	if glow > 0.0:
		mat.emission_enabled = true
		mat.emission = Color(color)
		mat.emission_energy_multiplier = glow
	m.material_override = mat
	m.position = at
	m.rotation = turn
	_arm.add_child(m)

func _held_thing(tool: String) -> void:
	match tool:
		"staff", "sceptre", "fork", "mace":
			var long: float = {"staff": 1.75, "sceptre": 0.9, "fork": 1.7, "mace": 0.62}[tool]
			var up: float = {"staff": 0.35, "sceptre": 0.25, "fork": 0.3, "mace": 0.18}[tool]
			var pole := CylinderMesh.new()
			pole.top_radius = 0.02
			pole.bottom_radius = 0.026
			pole.height = long
			_iron(pole, Vector3(0, up, 0), "d8a030" if tool == "sceptre" else "4a3020")
			var top := up + long / 2
			if tool == "fork":
				for x in [-0.08, 0.0, 0.08]:
					var tine := CylinderMesh.new()
					tine.top_radius = 0.002
					tine.bottom_radius = 0.012
					tine.height = 0.3
					_iron(tine, Vector3(x, top + 0.15, 0), "a8aeb4")
				var bar := BoxMesh.new()
				bar.size = Vector3(0.19, 0.025, 0.025)
				_iron(bar, Vector3(0, top, 0), "a8aeb4")
			else:
				var ball := SphereMesh.new()
				ball.radius = 0.1 if tool == "mace" else 0.085
				ball.height = ball.radius * 2
				_iron(ball, Vector3(0, top, 0), {"staff": "70b8ff", "sceptre": "c02030", "mace": "c8a860"}[tool], Vector3.ZERO, 2.5 if tool == "staff" else 0.0)
				for i in 6 if tool == "mace" else 3:
					var a := i * TAU / (6.0 if tool == "mace" else 3.0)
					var spike := CylinderMesh.new()
					spike.top_radius = 0.004
					spike.bottom_radius = 0.022
					spike.height = 0.11 if tool == "mace" else 0.2
					_iron(spike, Vector3(cos(a) * 0.11, top - (0.0 if tool == "mace" else 0.03), sin(a) * 0.11), "c8a860" if tool != "staff" else "4a3020", Vector3(sin(a) * 1.5, 0, -cos(a) * 1.5) if tool == "mace" else Vector3.ZERO)
		_:
			var big: float = {"dagger": 0.45, "greatsword": 1.45}.get(tool, 1.0)
			var blade := PrismMesh.new()
			blade.size = Vector3(0.075 * sqrt(big), 0.95 * big, 0.02)
			_iron(blade, Vector3(0, 0.12 + 0.48 * big, 0), "b8c0c8")
			var guard := BoxMesh.new()
			guard.size = Vector3(0.26 * sqrt(big), 0.04, 0.05)
			_iron(guard, Vector3(0, 0.12, 0), "8a6a30")
			var grip := CylinderMesh.new()
			grip.top_radius = 0.02
			grip.bottom_radius = 0.02
			grip.height = 0.22 * big
			_iron(grip, Vector3.ZERO, "3a2618")

## The pan is as long as he is tall, so the animations alone would push it through the floor.
## Walking and standing he carries it over his shoulder; a blow follows his hands, but never below the ground.
func _carry_pan(delta: float) -> void:
	_carried = move_toward(_carried, 0.0 if _own > 0.0 or _dead else 1.0, delta * (14.0 if _own > 0.0 else 5.0))
	var hand := _body.global_transform.affine_inverse() * _bones.global_transform * _bones.get_bone_global_pose(_hand)
	var blow := Basis(hand.basis.get_rotation_quaternion())
	var up := Vector3(-0.5, 0.8, 0.34).normalized()
	var side := up.cross(Vector3(0.2, 0, 1)).normalized()
	var shoulder := Basis(side, up, side.cross(up))
	var b := Basis(blow.get_rotation_quaternion().slerp(shoulder.get_rotation_quaternion(), smoothstep(0.0, 1.0, _carried)))
	var at := hand.origin
	for i in 14:
		if _pan_low(b, at) >= 0.03:
			break
		var flat := Vector3(b.y.x, 0.0, b.y.z)
		flat = flat.normalized() if flat.length() > 0.05 else Vector3(0, 0, 1)
		var turn := Quaternion(b.y.normalized(), b.y.normalized().slerp(flat, 0.3) if b.y.normalized().dot(flat) > -0.99 else flat)
		b = Basis(turn) * b
	at.y += maxf(0.0, 0.03 - _pan_low(b, at))
	_pan.transform = Transform3D(b, at - b.y * GRIP)

## Rust first, and something that glows in the end. Only the iron changes, not the pole.
func pan_look(rank: Dictionary) -> void:
	if _pan == null:
		return
	for m: MeshInstance3D in _pan.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i) as StandardMaterial3D
			if mat == null or mat.metallic < 0.05:
				continue
			var n: StandardMaterial3D = mat.duplicate()
			n.vertex_color_use_as_albedo = false   # painted nearly black, it would swallow every colour
			n.albedo_color = Color(rank.color).darkened(0.45 if mat.resource_name == "rust" else 0.0)
			n.metallic = 0.2   # nothing down here for it to mirror
			n.emission_enabled = rank.has("glow")
			n.emission = Color(rank.color)
			n.emission_energy_multiplier = float(rank.get("glow", 0.0))
			m.set_surface_override_material(i, n)
	if _shine == null:
		_shine = OmniLight3D.new()
		_shine.position.y = 0.92
		_shine.omni_range = 2.2
		_pan.add_child(_shine)
	_shine.visible = rank.has("glow")
	_shine.light_color = Color(rank.color)
	_shine.light_energy = 3.0 * float(rank.get("glow", 0.0))

## How low the lowest point of the pan is.
func _pan_low(b: Basis, hand: Vector3) -> float:
	var middle := hand.y + b.y.y * (0.92 - GRIP)
	return minf(middle - 0.37 * sqrt(maxf(0.0, 1.0 - b.z.y * b.z.y)) - 0.09 * absf(b.z.y), hand.y - b.y.y * GRIP - 0.03)

## Without the "human_male_" in front.
func _piece(m: Node) -> String:
	return String(m.name).trim_prefix("human_male_").trim_prefix("human_female_")

func _dye(m: MeshInstance3D, color: String) -> void:
	for i in m.mesh.get_surface_count():
		var mat := m.mesh.surface_get_material(i) as StandardMaterial3D
		if mat == null:
			continue
		var key := "%s %d %s" % [m.name, i, color]
		if not _dyed.has(key):
			var n: StandardMaterial3D = mat.duplicate()
			n.albedo_color = Color(color.trim_prefix("!"))
			if color.begins_with("!"):   # plain cloth
				n.albedo_texture = null
			n.rim_enabled = true
			n.rim = 0.5
			n.rim_tint = 0.4
			_dyed[key] = n
		m.set_surface_override_material(i, _dyed[key])

## Plays an action once; "" goes back to standing.
func play(what: String, speed := 1.0) -> void:
	_dead = false
	if what == "":
		_own = 0.0
		return
	_anim.stop(true)
	_anim.play(what, 0.05, speed)
	_own = _anim.get_animation(what).length / speed

func swing() -> void:
	play("cast" if _casts else ["strike", "strike2"].pick_random(), 1.2 if _casts else 0.5)

func die() -> void:
	play("die", 1.5)
	_dead = true

func hold(seconds: float) -> void:
	_still = seconds
	_anim.speed_scale = 0.0
	for m: MeshInstance3D in _meshes:
		m.material_overlay = _blink

## Clothes off: what he wears underneath is his own affair. "crown" and "robe" only the king has.
func take_off(what: String, onto: Node3D) -> bool:
	if _off.has(what):
		return false
	_off[what] = []
	var king := _meshes.any(func(m: MeshInstance3D) -> bool: return _piece(m) == "kingbeard" and m.visible)
	var color := "7c828a"
	for m: MeshInstance3D in _meshes:
		var p := _piece(m)
		if king:
			if what == "robe" and p in ["body_default", "kingpants", "boxers"]:
				m.show()   # until now the robe hid these
			if p == "king" + what:
				m.hide()
				color = {"crown": "e0a830", "robe": "7a1024", "pants": "d8a030"}[what]
		elif what == "pants":
			if m.visible and ("armor" in p or "boots" in p or p in ["knight", "stole", "shield", "scarf", "cape"]):
				m.hide()
				if "light" in p or "medium" in p:
					color = "6a5a80" if "medium" in p else "8a7a60"
			elif p in UNDER:
				m.show()
	for i in 5:
		var p := Shapes.part({"shape": ["sphere", "cylinder", "box"][i % 3], "size": [0.3, 0.14, 0.24], "at": [0, 0, 0], "color": color, "tilt": randf() * 90})
		onto.add_child(p)
		p.global_position = global_position + Vector3.UP * 0.9
		var to := global_position + Vector3(randf_range(-0.7, 0.7), 0.08, randf_range(-0.7, 0.7))
		var t := p.create_tween()
		t.tween_property(p, "global_position", to, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.tween_interval(20.0)
		t.tween_callback(p.queue_free)
	return true

## The pieces of clothing that come with the model; the boxers never come off.
func outfit(pieces: Array) -> void:
	for m: MeshInstance3D in _meshes:
		for path in ["pan", "rock", "hex", "king", "gear"]:
			if m.name.begins_with(path):
				m.visible = String(m.name) in pieces
		if m.name == "beard":   # his own; not under a false one, and his cousins have none
			m.visible = not ("gear_beard" in pieces or "no_beard" in pieces)

func worn() -> Array:
	return _meshes.filter(func(m: MeshInstance3D) -> bool: return m.visible).map(func(m: MeshInstance3D) -> String: return m.name)


func _process(delta: float) -> void:
	if _pan and _still <= 0.0:
		_carry_pan(delta)
	_own -= delta
	if _still > 0.0:
		_still -= delta
		if _still <= 0.0:
			_anim.speed_scale = 1.0
			for m: MeshInstance3D in _meshes:
				m.material_overlay = null
		return
	if _own > 0.0 or _dead:
		return
	var want := "run" if moving else "idle"
	if _anim.current_animation != want:
		_anim.play(want, 0.12, KINDS[_kind].pace if moving else 1.0)

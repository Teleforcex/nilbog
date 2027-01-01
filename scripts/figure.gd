class_name Figure
extends Doll
## A sculpted, animated person from models/. Does all a Doll does.

const KINDS := {
	"goblin": {"high": 13.3, "wide": 1.14, "hand": "hand_R", "run": "run", "pace": 1.5},
	"fighter": {"high": 4.23, "hand": "wep_pos_R", "run": "run", "pace": 1.25},
}
var _kind := ""
var _anim: AnimationPlayer
var _own := 0.0        # so long an action goes before walking and standing
var _still := 0.0
var _dead := false
var _spot := Node3D.new()   # clothes and feathers hang here
var _blink: StandardMaterial3D
var _meshes: Array = []

func build(d: Dictionary) -> void:
	_kind = d.figure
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
		if "hair" in m.name:
			m.hide()   # under the helmet
		for i in m.mesh.get_surface_count():
			var mat := m.mesh.surface_get_material(i) as StandardMaterial3D
			if mat:   # a bright edge, so that he stands out from the dark
				mat.rim_enabled = true
				mat.rim = 0.5
				mat.rim_tint = 0.4
				if "steel" in mat.resource_name:
					mat.albedo_color = Color(0.72, 0.68, 0.62)   # years of mud
	var bones: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var hand := BoneAttachment3D.new()
	hand.bone_name = k.hand
	bones.add_child(hand)
	_arm.scale = Vector3.ONE * k.high / tall
	hand.add_child(_arm)
	_held_thing(d.get("tool", "sword"))
	outfit([])
	_anim.play("idle")
	_anim.seek(randf() * 0.5)

func _iron(mesh: Mesh, at: Vector3, color := "50545c", turn := Vector3.ZERO) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.metallic = 0.7
	mat.roughness = 0.4
	mat.rim_enabled = true
	m.material_override = mat
	m.position = at
	m.rotation = turn
	_arm.add_child(m)

func _held_thing(tool: String) -> void:
	if tool == "pan":
		var handle := CylinderMesh.new()
		handle.top_radius = 0.022
		handle.bottom_radius = 0.028
		handle.height = 0.42
		_iron(handle, Vector3(0, 0.2, 0), "3a2618")
		var plate := CylinderMesh.new()
		plate.top_radius = 0.2
		plate.bottom_radius = 0.17
		plate.height = 0.03
		_iron(plate, Vector3(0, 0.58, 0), "42464e", Vector3(PI / 2, 0, 0))
		var rim := TorusMesh.new()
		rim.inner_radius = 0.18
		rim.outer_radius = 0.215
		_iron(rim, Vector3(0, 0.58, 0.025), "6a6e78", Vector3(PI / 2, 0, 0))
	else:
		var blade := PrismMesh.new()
		blade.size = Vector3(0.075, 0.95, 0.02)
		_iron(blade, Vector3(0, 0.6, 0), "b8c0c8")
		var guard := BoxMesh.new()
		guard.size = Vector3(0.26, 0.04, 0.05)
		_iron(guard, Vector3(0, 0.12, 0), "8a6a30")
		var grip := CylinderMesh.new()
		grip.top_radius = 0.02
		grip.bottom_radius = 0.02
		grip.height = 0.22
		_iron(grip, Vector3.ZERO, "3a2618")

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
	play(["strike", "strike2"].pick_random(), 0.5)

func die() -> void:
	play("die", 1.5)
	_dead = true

func hold(seconds: float) -> void:
	_still = seconds
	_anim.speed_scale = 0.0
	for m: MeshInstance3D in _meshes:
		m.material_overlay = _blink

## Armour off: what he wears underneath is his own affair.
func take_off(what: String, onto: Node3D) -> bool:
	if what != "pants" or _off.has("gone"):
		return false
	_off["gone"] = []
	for m: MeshInstance3D in _meshes:
		if "armor" in m.name or "boots" in m.name:
			m.hide()
	for i in 5:
		var p := Shapes.part({"shape": ["sphere", "cylinder", "box"][i % 3], "size": [0.3, 0.14, 0.24], "at": [0, 0, 0], "color": "7c828a", "tilt": randf() * 90})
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
		for path in ["pan", "rock", "hex", "king"]:
			if m.name.begins_with(path):
				m.visible = String(m.name) in pieces

func worn() -> Array:
	return _meshes.filter(func(m: MeshInstance3D) -> bool: return m.visible).map(func(m: MeshInstance3D) -> String: return m.name)

func bare() -> void:
	pass

func wear(_slot: String, _what: String, _color: String) -> void:
	pass   # the old clothes of the shop do not fit him; levels dress him

func _process(delta: float) -> void:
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

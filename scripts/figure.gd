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
	"dwarf": {"kind": "men", "wide": 1.3, "on": ["heavy_armor", "heavy_boots", "heavy_gloves", "head_4", "beard"], "tint": {"heavy": "9a8468", "beard": "9a3a14"}, "extra": "cap"},
	"elf": {"kind": "women", "wide": 0.92, "on": ["medium_armor", "medium_boots", "medium_gloves", "head_default", "hair_3"], "tint": {"medium": "88c060", "hair": "!c0a050"}, "extra": "ears"},
	"bomber": {"kind": "men", "on": ["light_armor_2", "light_boots_2", "heavy_gloves", "head_5", "scarf"], "tint": {"light_armor": "c87840", "scarf": "e03020"}, "extra": "goggles"},
	"sorcerer": {"kind": "men", "on": ["light_armor_4", "light_boots", "light_gloves", "head_4", "hair_2"], "tint": {"light": "ff6038", "hair": "301010"}, "extra": "horns"},
	"summoner": {"kind": "men", "on": ["light_armor_4", "light_boots", "light_gloves", "light_helmet", "head_3", "beard"], "tint": {"light": "6a4a90", "beard": "201828"}, "extra": "skull"},
	"ranger": {"kind": "men", "on": ["light_armor_2", "light_boots_2", "light_gloves", "head_4", "hair_4", "cape"], "tint": {"light": "8a7a50", "cape": "3a4a2a", "hair": "5a3a20"}},
	"axer": {"kind": "men", "wide": 1.15, "on": ["body_default", "undies", "heavy_boots", "heavy_gloves", "head_6", "hair_4", "beard"], "tint": {"heavy": "8a6a4c", "beard": "9a7838", "hair": "c8a050", "undies": "5a3c24"}, "extra": "bullhorns"},
	"knifer": {"kind": "women", "on": ["light_armor_3", "medium_boots", "medium_gloves", "head_default", "hair_2"], "tint": {"light": "d04868", "medium": "805068", "hair": "241420"}},
	"necromancer": {"kind": "men", "on": ["light_armor_4", "light_boots", "light_gloves", "light_helmet", "head_5"], "tint": {"light": "486858"}, "extra": "skull"},
	"druid": {"kind": "men", "on": ["light_armor_4", "light_boots_2", "hands_default", "head_6", "hair_4", "beard"], "tint": {"light_armor": "78a048", "beard": "6a5230", "hair": "6a5230"}, "extra": "antlers"},
	"beastcaller": {"kind": "women", "on": ["light_armor_3", "light_boots", "light_gloves_3", "head_2", "hair_2", "cape"], "tint": {"light": "a07848", "cape": "4a3420", "hair": "8a3a1c"}, "extra": "antlers"},
	"holyknight": {"kind": "men", "on": ["heavy_armor", "heavy_boots", "heavy_gloves", "heavy_helmet", "head_default", "plume", "knight", "cape", "shield"], "tint": {"heavy": "!f4ecd8", "knight": "!d8a028", "cape": "!e8b030", "plume": "ffe090"}, "extra": "halo"},
	"eldritch": {"kind": "men", "on": ["heavy_armor", "heavy_boots", "heavy_gloves", "heavy_helmet", "head_default", "knight", "cape"], "tint": {"heavy": "!24202e", "knight": "!40187c", "cape": "!4a1c88"}, "extra": "runes"},
	"spellthief": {"kind": "women", "wide": 0.95, "on": ["medium_armor", "medium_boots", "medium_gloves", "medium_helmet", "head_default", "cape"], "tint": {"medium": "!342e4c", "cape": "!1c6a70"}, "extra": "thiefeyes"},
	"warden": {"kind": "men", "wide": 1.18, "on": ["light_armor_2", "light_boots_2", "heavy_gloves", "head_6", "hair_4", "beard", "knight", "cape"], "tint": {"light": "!6a4c28", "knight": "!4a3c1a", "heavy": "!54401f", "beard": "5a7030", "hair": "5a7030", "cape": "!34481c"}, "extra": "greatantlers"},
	"villager": {"kind": "men", "on": ["light_armor_2", "light_boots_2", "hands_default", "head_4", "hair_2"], "tint": {"light_armor": "9a7a58"}},
	"woman": {"kind": "women", "on": ["light_armor_3", "light_boots", "hands_default", "head_2", "hair_2"], "tint": {"light_armor": "a06a5a", "light_boots": "6a4a34"}},
	"king": {"kind": "men", "on": ["hands_default", "feet_default", "head_5", "hair_2", "kingcrown", "kingrobe", "kingbeard"], "tint": {}},
}
## The same trade in other clothes: what comes off, what goes on, in which colours, what sits on the head and lies in the hand.
const MORE := {
	"fighter": [
		{"off": ["heavy_helmet", "shield"], "on": ["hair_4", "scarf"], "tint": {"heavy": "7a5a44", "scarf": "b03020", "hair": "4a2c18"}, "extra": "kettle", "tool": "spear"},
		{"off": ["heavy_helmet", "heavy_armor", "head_default"], "on": ["light_armor_2", "head_4", "beard"], "tint": {"light_armor": "8a4a38", "beard": "3a2418"}, "extra": "bandana", "tool": "morningstar"},
		{"off": ["shield"], "on": ["plume", "cape"], "tint": {"heavy": "5c6a80", "plume": "3060c0", "cape": "284878"}, "tool": "cleaver"}],
	"rogue": [
		{"off": ["medium_helmet"], "on": ["hair_2"], "tint": {"medium": "705878", "hair": "281820"}, "extra": "bandana+patch"},
		{"off": ["medium_helmet"], "on": ["hair_3", "cape"], "tint": {"medium": "586a50", "hair": "a04018", "cape": "303c28"}, "extra": "feather"}],
	"wizard": [
		{"off": ["light_helmet"], "on": ["hair_2"], "tint": {"light": "c0a8e8", "hair": "e0e0e0", "beard": "e0e0e0"}, "extra": "tallhat"},
		{"off": ["light_helmet", "beard", "head_6"], "on": ["head_3"], "tint": {"light": "60a890"}, "extra": "turban"}],
	"cleric": [
		{"off": ["mitre"], "on": [], "tint": {"light_armor": "!8a3a3a", "hair": "d8c8a0"}, "extra": "halo"},
		{"off": ["mitre", "stole"], "on": ["cape"], "tint": {"light_armor": "!40506a", "cape": "!e0d8c0"}, "extra": "candles"}],
	"knight": [
		{"off": ["plume", "heavy_helmet"], "on": [], "tint": {"heavy": "c8ccd8", "knight": "!3a5a9a", "cape": "3a5a9a"}, "extra": "bucket"},
		{"off": ["cape"], "on": ["shield"], "tint": {"heavy": "8a3030", "plume": "201818", "knight": "!201818"}, "tool": "morningstar"}],
	"volunteer": [
		{"off": ["straw", "scarf"], "on": [], "tint": {"light_armor": "b0a070"}, "extra": "bucket", "tool": "pitchfork"},
		{"off": ["straw"], "on": ["beard"], "tint": {"light_armor": "708070", "beard": "8a4a20", "hair": "8a4a20"}, "extra": "candles"},
		{"off": ["straw", "hair_4"], "on": [], "tint": {"light_armor": "a06848"}, "extra": "bandana", "tool": "cleaver"}],
	"dwarf": [
		{"off": [], "on": ["scarf"], "tint": {"heavy": "6a7a5a", "beard": "d8c8b0", "scarf": "704020"}, "extra": "candles", "tool": "pick"},
		{"off": [], "on": [], "tint": {"heavy": "b08040", "beard": "301c14"}, "extra": "bullhorns"}],
	"elf": [
		{"off": ["hair_3"], "on": ["hair_2", "cape"], "tint": {"medium": "b0b8c8", "hair": "!e8e4d8", "cape": "506888"}, "extra": "ears+leaves"}],
	"bomber": [
		{"off": ["scarf"], "on": ["beard"], "tint": {"light_armor": "585048", "beard": "1c1410"}, "extra": "goggles+kettle"}],
	"ranger": [
		{"off": [], "on": ["scarf"], "tint": {"light": "6a6a78", "cape": "5a2420", "scarf": "5a2420"}, "extra": "feather"},
		{"off": ["cape"], "on": ["beard"], "tint": {"light": "a08858", "beard": "a05020", "hair": "a05020"}, "extra": "wolfhood"}],
	"axer": [
		{"off": [], "on": ["cape"], "tint": {"heavy": "4a3c34", "beard": "b03818", "hair": "b03818", "cape": "5a4028"}, "extra": "wolfhood"},
		{"off": ["hair_4"], "on": [], "tint": {"heavy": "5c6068", "beard": "201814"}, "extra": "crest"}],
	"knifer": [
		{"off": [], "on": [], "tint": {"light": "3868b0", "medium": "283048", "hair": "c07830"}, "extra": "bandana+patch"}],
	"sorcerer": [
		{"off": ["hair_2"], "on": ["beard", "cape"], "tint": {"light": "48a8e0", "beard": "e0f0ff", "cape": "203860"}, "extra": "turban"}],
	"necromancer": [
		{"off": ["light_helmet"], "on": ["hair_2", "cape"], "tint": {"light": "702838", "hair": "e0d8d0", "cape": "301018"}, "extra": "candles"}],
	"druid": [
		{"off": [], "on": ["cape"], "tint": {"light_armor": "b07830", "beard": "b8a890", "hair": "b8a890", "cape": "6a4018"}, "extra": "leaves"}],
}
## Not two of them come in the same things.
const SHADES := {"fighter": ["b8ad9e", "8c98a4", "b08a60", "70685e"], "rogue": ["d4bcf4", "a0b8c8", "c89090", "8c9a78"], "volunteer": ["ffffff", "c8a888", "a8b898", "98a0b8"], "dwarf": ["9a8468", "7c8894", "a06848"], "elf": ["88c060", "60a0a0", "c0a050"], "wizard": ["8ca0ff", "70c0b0", "c090e0"]}
const UNDER := ["body_default", "feet_default", "undies"]   # what is left when the armour comes off
const GRIP := 0.24          # where on the pole of the pan his hand is
var _kind := ""
var _model: Node3D
const HOLDS := [0.13, 0.11, 0.15, 0.09, 0.17]   # his left hand below his right one, in metres
var _rolls := 0.0          # so long he is still head over heels
var _roll_for := 1.0
var _ran := false
const THICK := 0.034         # from the palm to the middle of the pole
var _grip := 1.0            # of his left hand, on the pole
var _slid := 0.13
var _plain := Vector3.ONE     # its size before he is anybody in particular
var _head := Vector3.ONE
var _anim: AnimationPlayer
var _own := 0.0        # so long an action goes before walking and standing
var _still := 0.0
var _dead := false
var _spot := Node3D.new()   # clothes and feathers hang here
var _capes: Array[Cloth] = []
var _blink: StandardMaterial3D
var _meshes: Array = []
var _bones: Skeleton3D
var _hand := -1
var _pan: Node3D
var _high := 0.0
var _shows: Node3D           # what he holds up in his left hand, on the paper doll
var _pole := 0.86          # how far up the middle of the pan is, and how far its edge reaches from there
var _far := 0.29
var _casts := false
var _orb := "70b8ff"
static var _dyed := {}

func _init() -> void:
	process_priority = 10    # after the animation, so that the pan follows the hands at once

func build(d: Dictionary) -> void:
	var dress: Dictionary = WEARS.get(d.figure, {})
	var other := -1     # which of his outfits; the first is the one in WEARS
	if MORE.has(d.figure):
		other = (int(d.outfit) if d.has("outfit") else randi() % (MORE[d.figure].size() + 1)) - 1
	if other >= 0:
		var o: Dictionary = MORE[d.figure][other]
		dress = dress.duplicate(true)
		dress.on = dress.on.filter(func(p: String) -> bool: return p not in o.off) + o.on
		dress.tint.merge(o.tint, true)
		if o.has("extra"):
			dress.extra = o.extra
	var shape: Dictionary = d.get("shape", {})    # a dwarf, an elf or a halfling in the same trade
	if shape:
		dress = dress.duplicate(true)
		dress.on = dress.on.filter(func(p: String) -> bool: return p not in shape.off) + shape.on
		dress.wide = float(dress.get("wide", 1.0)) * float(shape.wide)
		if shape.extra != "":
			dress.extra = "+".join([dress.extra, shape.extra] if dress.has("extra") else [shape.extra])
		_head = Vector3.ONE * float(shape.head)
	_kind = dress.get("kind", d.figure)
	_casts = d.has("cast")
	tall = d.height
	var k: Dictionary = KINDS[_kind]
	add_child(_body)
	var model: Node3D = load("res://models/%s.glb" % _kind).instantiate()
	var wide: float = dress.get("wide", k.get("wide", 1.0))
	_orb = d.get("orb", _orb)
	model.scale = Vector3(wide, 1.0, wide) * tall / k.high
	_body.add_child(model)
	_anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	_anim.playback_default_blend_time = 0.08
	for a in ["idle", "run"]:
		_anim.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	_meshes = model.find_children("*", "MeshInstance3D", true, false)
	for m: MeshInstance3D in _meshes:
		if m.name == "boxers" and d.get("tool", "") in ["pan", ""]:   # the greased ones are the same ones, greased
			var slick: MeshInstance3D = m.duplicate()
			m.get_parent().add_child(slick)
			slick.name = "gear_greased"
			var fat := StandardMaterial3D.new()
			fat.albedo_color = Color(1.0, 0.86, 0.4, 0.42)
			fat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			fat.metallic_specular = 1.0
			fat.roughness = 0.04
			fat.rim_enabled = true
			fat.grow = true
			fat.grow_amount = 0.05
			slick.material_override = fat
			slick.set_meta("fat", fat)
			_meshes.append(slick)
			break
	_blink = StandardMaterial3D.new()
	_blink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_blink.albedo_color = Color(1, 0.75, 0.6, 0.55)
	_blink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var shade: String = SHADES[d.figure].pick_random() if SHADES.has(d.figure) and other < 0 else ""
	for m: MeshInstance3D in _meshes:
		if dress:
			m.visible = _piece(m) in dress.on or _piece(m) == "cape" and d.has("cape") and not d.has("king")
			for what in dress.tint:
				if what in m.name:
					_dye(m, dress.tint[what])
			if shade != "" and "armor" in m.name:
				_dye(m, shade)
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
	_model = model
	_plain = model.scale
	_bones = model.find_children("*", "Skeleton3D", true, false)[0]
	_hand = _bones.find_bone(k.hand)
	if d.get("tool", "") == "pan":
		_pan = Shapes.prop("pan0")
		_body.add_child(_pan)
	else:
		var hand := BoneAttachment3D.new()
		hand.bone_name = k.hand
		_bones.add_child(hand)
		_arm.scale = Vector3.ONE * k.high / tall
		hand.add_child(_arm)
		_held_thing(MORE[d.figure][other].get("tool", d.get("tool", "sword")) if other >= 0 else d.get("tool", "sword"))
	_limbs = Limbs.new(_bones, _body, _kind)
	if DisplayServer.get_name() != "headless":
		for m: MeshInstance3D in _meshes:
			if _piece(m) == "cape" and m.visible or String(m.name).ends_with("_cape"):
				var c := Cloth.new()
				add_child(c)
				c.setup(m, _bones, "torso" if _piece(m) == "cape" else "spine4")
				_capes.append(c)
	if _pan:
		_limbs.wrap(tall / 1.02)
	if dress.has("extra"):
		for e: String in String(dress.extra).split("+"):
			_extra(e, k.high / tall)
	if moves.is_empty():
		moves = JSON.parse_string(FileAccess.get_file_as_string("res://data/attacks.json")).moves
	if _pan == null:   # the blade lies along y of the weapon's bone
		_tip = _bones.get_bone_rest(_hand).basis.y.normalized()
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
	else:
		Shapes.grain(mat)
	m.material_override = mat
	m.position = at
	m.rotation = turn
	_arm.add_child(m)

## What the wardrobe does not have: it sits on the head.
func _extra(what: String, times: float, off := Vector3.ZERO) -> Node3D:
	var at := BoneAttachment3D.new()
	at.bone_idx = _limbs.head
	_bones.add_child(at)
	var n := Node3D.new()
	at.add_child(n)
	# The bone may lie any way round: stand the things upright, as the head is at rest.
	n.transform = Transform3D(_bones.get_bone_global_rest(_limbs.head).basis.orthonormalized().inverse().scaled(Vector3.ONE * times), Vector3.ZERO).translated_local(off)
	var bits: Array = []
	match what:
		"ears":
			for s in [-1, 1]:
				bits.append({"shape": "cone", "size": [0.07, 0.26, 0.03], "at": [s * 0.15, 0.13, -0.02], "color": "ecd0b0", "tilt": -s * 62.0})
		"goggles":
			bits.append({"shape": "cylinder", "size": [0.26, 0.035, 0.27], "at": [0, 0.17, 0.01], "color": "3a2416"})
			for s in [-1, 1]:
				bits.append({"shape": "sphere", "size": [0.1, 0.1, 0.07], "at": [s * 0.055, 0.17, 0.13], "color": "b08040"})
				bits.append({"shape": "sphere", "size": [0.075, 0.075, 0.05], "at": [s * 0.055, 0.17, 0.15], "color": "ffb050", "glow": 0.8})
		"horns":
			for s in [-1, 1]:
				bits.append({"shape": "cone", "size": [0.07, 0.2, 0.07], "at": [s * 0.11, 0.28, 0.02], "color": "2a1410", "tilt": -s * 35.0})
				bits.append({"shape": "cone", "size": [0.045, 0.14, 0.045], "at": [s * 0.165, 0.38, 0.02], "color": "ff6020", "tilt": s * 12.0, "glow": 1.0})
		"cap", "bullhorns":   # an iron pot with a rim
			bits.append({"shape": "sphere", "size": [0.27, 0.26, 0.29], "at": [0, 0.2, 0], "color": "8a8c90"})
			bits.append({"shape": "cylinder", "size": [0.3, 0.035, 0.32], "at": [0, 0.19, 0], "color": "a07838"})
			if what == "bullhorns":
				for s in [-1, 1]:
					bits.append({"shape": "cone", "size": [0.07, 0.17, 0.07], "at": [s * 0.19, 0.25, 0], "color": "d8c8a0", "tilt": -s * 70.0})
					bits.append({"shape": "cone", "size": [0.045, 0.14, 0.045], "at": [s * 0.27, 0.33, 0], "color": "e8dcc0", "tilt": -s * 12.0})
		"kettle":   # an iron hat with a brim against what falls from above
			bits.append({"shape": "sphere", "size": [0.28, 0.24, 0.3], "at": [0, 0.21, 0], "color": "7c8088"})
			bits.append({"shape": "cylinder", "size": [0.48, 0.02, 0.5], "at": [0, 0.19, 0], "color": "6c7078"})
			bits.append({"shape": "sphere", "size": [0.05, 0.05, 0.05], "at": [0, 0.34, 0], "color": "a07838"})
		"bandana":
			bits.append({"shape": "sphere", "size": [0.27, 0.2, 0.29], "at": [0, 0.2, 0], "color": "a02820"})
			bits.append({"shape": "cylinder", "size": [0.28, 0.04, 0.3], "at": [0, 0.17, 0], "color": "c8b890"})
			for s in [-1, 1]:
				bits.append({"shape": "cone", "size": [0.06, 0.16, 0.03], "at": [s * 0.04, 0.1, -0.17], "color": "a02820", "tilt": 180.0 - s * 18.0})
		"patch":
			bits.append({"shape": "sphere", "size": [0.08, 0.075, 0.04], "at": [0.05, 0.12, 0.14], "color": "140c08"})
		"feather":   # a soft hat, and something that was once a pheasant
			bits.append({"shape": "cylinder", "size": [0.4, 0.025, 0.44], "at": [0, 0.19, 0], "color": "4a5030"})
			bits.append({"shape": "cone", "size": [0.3, 0.2, 0.32], "at": [0, 0.27, 0], "color": "566038"})
			bits.append({"shape": "cone", "size": [0.05, 0.42, 0.02], "at": [0.15, 0.4, -0.04], "color": "c85028", "tilt": -28.0})
		"tallhat":
			bits.append({"shape": "cylinder", "size": [0.5, 0.02, 0.5], "at": [0, 0.19, 0], "color": "3a2870"})
			bits.append({"shape": "cone", "size": [0.29, 0.6, 0.29], "at": [0.02, 0.48, 0], "color": "46318a", "tilt": -7.0})
			bits.append({"shape": "cylinder", "size": [0.285, 0.05, 0.285], "at": [0, 0.22, 0], "color": "d8a830"})
			for i in 3:
				bits.append({"shape": "sphere", "size": [0.04, 0.04, 0.02], "at": [[-0.06, 0.34, 0.1], [0.05, 0.42, 0.08], [0.0, 0.56, 0.05]][i], "color": "ffe070", "glow": 1.2})
		"turban":
			for i in 3:
				bits.append({"shape": "sphere", "size": [0.34 - 0.05 * i, 0.11, 0.35 - 0.05 * i], "at": [0.01 * (i % 2), 0.19 + 0.065 * i, 0], "color": "d8c8a0" if i % 2 == 0 else "b89a60"})
			bits.append({"shape": "sphere", "size": [0.06, 0.07, 0.04], "at": [0, 0.23, 0.17], "color": "40e0a0", "glow": 1.0})
		"candles":   # a miner's cap with its own light
			bits.append({"shape": "sphere", "size": [0.28, 0.22, 0.3], "at": [0, 0.2, 0], "color": "5a4028"})
			for x in [-0.08, 0.0, 0.08]:
				bits.append({"shape": "cylinder", "size": [0.035, 0.12, 0.035], "at": [x, 0.35 - absf(x) * 0.4, 0.04], "color": "e8dcc0"})
				bits.append({"shape": "cone", "size": [0.03, 0.07, 0.03], "at": [x, 0.44 - absf(x) * 0.4, 0.04], "color": "ffb040", "glow": 3.0})
		"bucket":   # with two holes. He counted them twice
			bits.append({"shape": "cylinder", "size": [0.3, 0.34, 0.32], "at": [0, 0.19, 0], "color": "98a0a8"})
			bits.append({"shape": "cylinder", "size": [0.32, 0.03, 0.34], "at": [0, 0.03, 0], "color": "6a7078"})
			bits.append({"shape": "cylinder", "size": [0.315, 0.02, 0.335], "at": [0, 0.25, 0], "color": "6a7078"})
			for s in [-1, 1]:
				bits.append({"shape": "box", "size": [0.08, 0.025, 0.03], "at": [s * 0.06, 0.15, 0.15], "color": "0c0806"})
		"leaves":
			for i in 9:
				var a := i * TAU / 9.0
				bits.append({"shape": "cone", "size": [0.07, 0.17, 0.025], "at": [sin(a) * 0.14, 0.25, cos(a) * 0.15], "color": ["5a8030", "88983a", "b07028"][i % 3], "tilt": -sin(a) * 40.0})
		"wolfhood":   # he did not buy it
			bits.append({"shape": "sphere", "size": [0.32, 0.3, 0.33], "at": [0, 0.2, -0.03], "color": "5c5048"})
			bits.append({"shape": "sphere", "size": [0.16, 0.1, 0.2], "at": [0, 0.28, 0.14], "color": "6c5e52"})
			bits.append({"shape": "sphere", "size": [0.045, 0.035, 0.04], "at": [0, 0.29, 0.24], "color": "120c0a"})
			for s in [-1, 1]:
				bits.append({"shape": "cone", "size": [0.08, 0.15, 0.05], "at": [s * 0.1, 0.39, -0.03], "color": "4a4038", "tilt": -s * 14.0})
				bits.append({"shape": "sphere", "size": [0.03, 0.03, 0.02], "at": [s * 0.05, 0.325, 0.16], "color": "e0c040"})
				bits.append({"shape": "cone", "size": [0.018, 0.05, 0.018], "at": [s * 0.045, 0.215, 0.2], "color": "f0e8d0", "tilt": 180.0})
		"crest":
			for i in 7:
				var a := (i - 1.5) * 0.36
				bits.append({"shape": "cone", "size": [0.05, 0.2, 0.09], "at": [0, 0.12 + cos(a) * 0.2, -sin(a) * 0.16], "color": "c03818"})
		"skull":
			bits.append({"shape": "sphere", "size": [0.17, 0.16, 0.16], "at": [0, 0.33, 0.08], "color": "e8dcc0"})
			for s in [-1, 1]:
				bits.append({"shape": "sphere", "size": [0.05, 0.055, 0.04], "at": [s * 0.036, 0.33, 0.15], "color": "c070ff", "glow": 2.0})
		"halo":   # the sun, on a wire
			for i in 12:
				var a := i * TAU / 12.0
				bits.append({"shape": "box", "size": [0.03, 0.15 if i % 2 else 0.1, 0.02], "at": [sin(a) * 0.3, 0.2 + cos(a) * 0.3, -0.17], "color": "ffb818", "tilt": -rad_to_deg(a), "glow": 0.9})
				bits.append({"shape": "box", "size": [0.125, 0.025, 0.02], "at": [sin(a) * 0.22, 0.2 + cos(a) * 0.22, -0.17], "color": "ffc838", "tilt": -rad_to_deg(a), "glow": 0.9})
		"runes":   # eyes in the visor, and shards that go round with him
			for s in [-1, 1]:
				bits.append({"shape": "sphere", "size": [0.05, 0.025, 0.03], "at": [s * 0.05, 0.13, 0.155], "color": "a030ff", "glow": 1.6})
				bits.append({"shape": "cone", "size": [0.06, 0.26, 0.05], "at": [s * 0.13, 0.33, -0.02], "color": "1c1828", "tilt": -s * 22.0})
			for i in 5:
				var a := (i - 2) * 0.62
				bits.append({"shape": "cone", "size": [0.045, 0.13, 0.03], "at": [sin(a) * 0.36, 0.3 + cos(a) * 0.3, -0.06], "color": "8028ff", "tilt": -rad_to_deg(a), "glow": 1.3})
		"thiefeyes":
			for s in [-1, 1]:
				bits.append({"shape": "sphere", "size": [0.045, 0.022, 0.03], "at": [s * 0.042, 0.11, 0.135], "color": "18e8d0", "glow": 1.4})
		"greatantlers":   # a helmet of bark under half a tree
			bits.append({"shape": "sphere", "size": [0.29, 0.26, 0.3], "at": [0, 0.2, -0.01], "color": "4a3820"})
			for s in [-1, 1]:
				bits.append({"shape": "cylinder", "size": [0.045, 0.36, 0.045], "at": [s * 0.2, 0.38, 0], "color": "c8b088", "tilt": -s * 42.0})
				bits.append({"shape": "cylinder", "size": [0.038, 0.34, 0.038], "at": [s * 0.36, 0.63, 0], "color": "d0b890", "tilt": -s * 12.0})
				for t: Array in [[0.3, 0.44, 75, 0.2], [0.44, 0.62, 62, 0.22], [0.27, 0.68, -24, 0.24], [0.4, 0.86, 8, 0.2], [0.48, 0.8, 42, 0.17]]:
					bits.append({"shape": "cone", "size": [0.036, t[3], 0.036], "at": [s * t[0], t[1], 0], "color": "e0cca0", "tilt": -s * t[2]})
				bits.append({"shape": "sphere", "size": [0.1, 0.06, 0.12], "at": [s * 0.12, 0.31, 0.03], "color": "5a8030"})
		"antlers":
			for s in [-1, 1]:
				bits.append({"shape": "cylinder", "size": [0.026, 0.3, 0.026], "at": [s * 0.13, 0.37, 0], "color": "c8b088", "tilt": -s * 28.0})
				bits.append({"shape": "cone", "size": [0.024, 0.17, 0.024], "at": [s * 0.21, 0.4, 0], "color": "d8c49c", "tilt": -s * 65.0})
				bits.append({"shape": "cone", "size": [0.024, 0.2, 0.024], "at": [s * 0.2, 0.56, 0], "color": "d8c49c", "tilt": -s * 8.0})
				bits.append({"shape": "cone", "size": [0.022, 0.13, 0.022], "at": [s * 0.11, 0.47, 0], "color": "d8c49c", "tilt": s * 25.0})
	for b: Dictionary in bits:
		n.add_child(Shapes.part(b))
	return n

func _held_thing(tool: String) -> void:
	match tool:
		"none":
			pass
		"pitchfork":
			var stick := CylinderMesh.new()
			stick.top_radius = 0.016
			stick.bottom_radius = 0.02
			stick.height = 1.5
			_iron(stick, Vector3(0, 0.2, 0), "6a4a2a")
			for x: float in [-0.09, 0.0, 0.09]:
				var tine := CylinderMesh.new()
				tine.top_radius = 0.003
				tine.bottom_radius = 0.011
				tine.height = 0.3
				_iron(tine, Vector3(x, 1.1, 0), "8a8478")
			var bar := BoxMesh.new()
			bar.size = Vector3(0.2, 0.025, 0.025)
			_iron(bar, Vector3(0, 0.95, 0), "8a8478")
		"spear":
			var shaft := CylinderMesh.new()
			shaft.top_radius = 0.014
			shaft.bottom_radius = 0.018
			shaft.height = 1.6
			_iron(shaft, Vector3(0, 0.3, 0), "6a4a2a")
			var point := CylinderMesh.new()
			point.top_radius = 0.0
			point.bottom_radius = 0.045
			point.height = 0.26
			_iron(point, Vector3(0, 1.22, 0), "b8c0c8")
			var rag := BoxMesh.new()
			rag.size = Vector3(0.05, 0.08, 0.05)
			_iron(rag, Vector3(0, 1.06, 0), "a02820")
		"morningstar":
			var haft_ := CylinderMesh.new()
			haft_.top_radius = 0.02
			haft_.bottom_radius = 0.024
			haft_.height = 0.66
			_iron(haft_, Vector3(0, 0.16, 0), "4a3222")
			var head_ := SphereMesh.new()
			head_.radius = 0.095
			head_.height = 0.19
			_iron(head_, Vector3(0, 0.54, 0), "70747c")
			for i in 10:
				var a := i * TAU / 5.0 + (0.6 if i > 4 else 0.0)
				var way := Vector3(cos(a), 0.55 if i > 4 else -0.15, sin(a)).normalized()
				var spike := CylinderMesh.new()
				spike.top_radius = 0.0
				spike.bottom_radius = 0.022
				spike.height = 0.08
				_iron(spike, Vector3(0, 0.54, 0) + way * 0.115, "a8acb4", Basis(Quaternion(Vector3.UP, way)).get_euler())
		"pick":
			var haft_p := CylinderMesh.new()
			haft_p.top_radius = 0.022
			haft_p.bottom_radius = 0.026
			haft_p.height = 0.9
			_iron(haft_p, Vector3(0, 0.25, 0), "5a3a22")
			for s: int in [-1, 1]:
				var tip := CylinderMesh.new()
				tip.top_radius = 0.004
				tip.bottom_radius = 0.035
				tip.height = 0.36
				_iron(tip, Vector3(s * 0.17, 0.63, 0), "8c9098", Vector3(0, 0, -s * 1.8))
		"cleaver":   # from the kitchen, where else
			var grip_ := CylinderMesh.new()
			grip_.top_radius = 0.02
			grip_.bottom_radius = 0.024
			grip_.height = 0.26
			_iron(grip_, Vector3(0, 0.02, 0), "4a3020")
			var blade := BoxMesh.new()
			blade.size = Vector3(0.2, 0.44, 0.018)
			_iron(blade, Vector3(0.05, 0.36, 0), "b0b6bc")
			var edge := BoxMesh.new()
			edge.size = Vector3(0.02, 0.44, 0.008)
			_iron(edge, Vector3(0.155, 0.36, 0), "e8ecf0")
		"axe":
			var haft := CylinderMesh.new()
			haft.top_radius = 0.024
			haft.bottom_radius = 0.028
			haft.height = 0.95
			_iron(haft, Vector3(0, 0.25, 0), "5a3a22")
			for s in [-1, 1]:
				var bit := PrismMesh.new()   # the edge outward, the point at the haft
				bit.size = Vector3(0.34, 0.19, 0.03)
				_iron(bit, Vector3(s * 0.11, 0.6, 0), "a8b0b8", Vector3(0, 0, s * PI / 2))
			var cap := SphereMesh.new()
			cap.radius = 0.045
			cap.height = 0.11
			_iron(cap, Vector3(0, 0.74, 0), "c89038")
		"bow":
			var last := Vector3.ZERO
			for i in 9:   # along y, belly away from him
				var a := lerpf(-1.15, 1.15, i / 8.0)
				var p := Vector3(0, sin(a) * 0.62, (1.0 - cos(a)) * -0.5) * Vector3(1, 1, -1)
				if i > 0:
					var limb := CylinderMesh.new()
					limb.top_radius = 0.012 + 0.008 * cos(a)
					limb.bottom_radius = limb.top_radius
					limb.height = p.distance_to(last) * 1.08
					_iron(limb, (p + last) / 2, "8a5a2c", Vector3(atan2(p.z - last.z, p.y - last.y), 0, 0))
				last = p
			var string := CylinderMesh.new()
			string.top_radius = 0.004
			string.bottom_radius = 0.004
			string.height = 1.13
			_iron(string, Vector3(0, 0, last.z), "f0e8d0")
		"crossbow":   # points along y
			var stock := BoxMesh.new()
			stock.size = Vector3(0.06, 0.8, 0.07)
			_iron(stock, Vector3(0, 0.18, 0), "5a3a22")
			for s in [-1, 1]:
				var limb := CylinderMesh.new()
				limb.top_radius = 0.01
				limb.bottom_radius = 0.022
				limb.height = 0.36
				_iron(limb, Vector3(s * 0.17, 0.48, 0), "7c8088", Vector3(0, 0, -s * 1.85))
				var half := CylinderMesh.new()
				half.top_radius = 0.004
				half.bottom_radius = 0.004
				half.height = 0.38
				_iron(half, Vector3(s * 0.17, 0.33, 0.03), "f0e8d0", Vector3(0, 0, -s * 1.3))
			var quarrel := CylinderMesh.new()
			quarrel.top_radius = 0.002
			quarrel.bottom_radius = 0.014
			quarrel.height = 0.45
			_iron(quarrel, Vector3(0, 0.44, 0.05), "c0a070")
		"bomb":
			var ball := SphereMesh.new()
			ball.radius = 0.15
			ball.height = 0.3
			_iron(ball, Vector3(0, 0.12, 0), "24222a")
			var wick := CylinderMesh.new()
			wick.top_radius = 0.008
			wick.bottom_radius = 0.01
			wick.height = 0.12
			_iron(wick, Vector3(0, 0.31, 0), "c0a070")
			var spark := SphereMesh.new()
			spark.radius = 0.03
			spark.height = 0.06
			_iron(spark, Vector3(0, 0.38, 0), "ffb040", Vector3.ZERO, 5.0)
		"club":
			var wood := CylinderMesh.new()
			wood.top_radius = 0.075
			wood.bottom_radius = 0.028
			wood.height = 0.75
			_iron(wood, Vector3(0, 0.25, 0), "5a3c22")
			for i in 5:
				var nail := CylinderMesh.new()
				nail.top_radius = 0.003
				nail.bottom_radius = 0.012
				nail.height = 0.12
				var a := i * 2.5
				_iron(nail, Vector3(cos(a) * 0.09, 0.4 + 0.045 * i, sin(a) * 0.09), "a8aeb4", Vector3(sin(a) * PI / 2, 0, -cos(a) * PI / 2))
		"hammer":
			var stick := CylinderMesh.new()
			stick.top_radius = 0.022
			stick.bottom_radius = 0.026
			stick.height = 0.55
			_iron(stick, Vector3(0, 0.16, 0), "6a4a2c")
			var block := BoxMesh.new()
			block.size = Vector3(0.26, 0.13, 0.13)
			_iron(block, Vector3(0, 0.44, 0), "8a8f96")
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
				_iron(ball, Vector3(0, top, 0), {"staff": _orb, "sceptre": "c02030", "mace": "c8a860"}[tool], Vector3.ZERO, 2.5 if tool == "staff" else 0.0)
				for i in 6 if tool == "mace" else 3:
					var a := i * TAU / (6.0 if tool == "mace" else 3.0)
					var spike := CylinderMesh.new()
					spike.top_radius = 0.004
					spike.bottom_radius = 0.022
					spike.height = 0.11 if tool == "mace" else 0.2
					_iron(spike, Vector3(cos(a) * 0.11, top - (0.0 if tool == "mace" else 0.03), sin(a) * 0.11), "c8a860" if tool != "staff" else "4a3020", Vector3(sin(a) * 1.5, 0, -cos(a) * 1.5) if tool == "mace" else Vector3.ZERO)
		"barkaxe":   # a branch with a stone in it
			var haft := CylinderMesh.new()
			haft.top_radius = 0.045
			haft.bottom_radius = 0.028
			haft.height = 1.25
			_iron(haft, Vector3(0, 0.34, 0), "4c3820")
			var stone := PrismMesh.new()
			stone.size = Vector3(0.5, 0.3, 0.07)
			_iron(stone, Vector3(0.15, 0.82, 0), "7c8478", Vector3(0, 0, PI / 2))
			for i in 3:
				var leaf := SphereMesh.new()
				leaf.radius = 0.05
				leaf.height = 0.07
				_iron(leaf, Vector3(-0.05, 0.62 + i * 0.13, 0.04 * (i - 1)), "60a030", Vector3.ZERO, 0.4)
		"sunblade", "runeblade", "moondagger":
			var long: float = {"sunblade": 1.25, "runeblade": 1.35, "moondagger": 0.5}[tool]
			var light: String = {"sunblade": "ffd860", "runeblade": "8028ff", "moondagger": "18d8c8"}[tool]
			var blade := PrismMesh.new()
			blade.size = Vector3(0.11 if long > 1.0 else 0.06, 0.95 * long, 0.025)
			_iron(blade, Vector3(0, 0.16 + 0.48 * long, 0), {"sunblade": "fff4d0", "runeblade": "201a30", "moondagger": "b0f0e8"}[tool], Vector3.ZERO, 0.8 if tool == "sunblade" else 0.0)
			for i in 5 if long > 1.0 else 2:   # what is written on it
				var rune := BoxMesh.new()
				rune.size = Vector3(0.035, 0.09, 0.034)
				_iron(rune, Vector3(0.008 * (i % 2 * 2 - 1), 0.3 + i * 0.17 * long, 0), light, Vector3(0, 0, 0.6 * (i % 2 * 2 - 1)), 1.3)
			var guard := BoxMesh.new()
			guard.size = Vector3(0.32 if long > 1.0 else 0.14, 0.045, 0.06)
			_iron(guard, Vector3(0, 0.14, 0), "c89830" if tool == "sunblade" else "3a3048")
			var knob := SphereMesh.new()
			knob.radius = 0.04
			knob.height = 0.08
			_iron(knob, Vector3(0, -0.14, 0), light, Vector3.ZERO, 1.2)
			var grip := CylinderMesh.new()
			grip.top_radius = 0.02
			grip.bottom_radius = 0.02
			grip.height = 0.28
			_iron(grip, Vector3.ZERO, "3a2618")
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

# --- swings ---
# A move runs from wherever the weapon is to drawn back, to landing, to its end; the next one goes on from there.

static var moves: Dictionary = {}
var _limbs: Limbs
var _move := {}
var _when := 0.0
var _lands := 0.3
var _lasts := 0.7
var _much := 0.0            # how much of the arms is the move's: the rest is the animation's
var _from := {}
var _pose := {}             # hand, turn, bend, and the weapon as a quaternion
var _tip := Vector3.UP      # which way the weapon points in the hand, in the hand bone's space

func attack(what: String, lands: float, lasts: float) -> void:
	_dead = false
	_move = moves[what]
	_when = 0.0
	_lands = lands
	_lasts = lasts
	_from = _pose.duplicate() if _much > 0.3 and _pose else _key(_move.back)
	_own = 0.0

## He says something: a small bow, and his head comes up again.
func nod() -> void:
	var t := create_tween()
	t.tween_property(_body, "rotation:x", 0.11, 0.16).set_trans(Tween.TRANS_SINE)
	t.tween_property(_body, "rotation:x", 0.0, 0.3).set_trans(Tween.TRANS_SINE)

## Broken off: the arms go back to what they were doing.
func drop() -> void:
	if _move:
		_from = _pose
		_move = {}
		_when = 0.0

func attacking() -> bool:
	return not _move.is_empty()

## Standing: the pan planted beside him, one fist on the pole, the other on his hip. Running: it drags behind, and the free arm swings.
func _rest() -> Dictionary:
	var up := Vector3(-0.28, -0.42, -1.0).normalized() if moving else Vector3(-0.1, 1.0, 0.03).normalized()
	var side := up.cross(Vector3(0.0, 1.0, 0.0) if moving else Vector3(0.35, 0, 1)).normalized()
	var out := {"hand": Vector3(-0.62, -0.72, -0.1) if moving else Vector3(-0.78, -0.28, 0.5), "q": Basis(side, up, side.cross(up)).get_rotation_quaternion(), "turn": 0.0, "bend": 0.0, "grip": 0.12 if moving else 0.54}
	if moving:
		out.one = true
	else:
		out.off = Vector3(0.66, -0.86, 0.12)
	return out

func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

func _key(k: Dictionary) -> Dictionary:
	var y := _v(k.pole).normalized()
	var z := (Vector3.RIGHT if _move.has("over") else Vector3.UP).cross(y).normalized()   # the flat of it goes first
	var out := {"hand": _v(k.hand), "q": Basis(y.cross(z), y, z).get_rotation_quaternion(), "turn": float(k.turn), "bend": float(k.bend)}
	if k.has("off"):
		out.off = _v(k.off)   # where the other hand is, on its own
	return out

func _mix(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {"hand": (a.hand as Vector3).lerp(b.hand, t), "q": (a.q as Quaternion).slerp(b.q, t), "turn": lerpf(a.turn, b.turn, t), "bend": lerpf(a.bend, b.bend, t)}
	out.grip = lerpf(a.get("grip", GRIP), b.get("grip", GRIP), t)
	if b.has("one"):
		out.one = true
	if b.has("off"):
		out.off = (a.get("off", b.off) as Vector3).lerp(b.off, t)
	return out

var is_bare := false        # empty hands: before he found the pan

func empty_hands(on: bool) -> void:
	is_bare = on
	_pan.visible = not on
	_move = {}

## Before he found the boxers he wore a flour sack with two holes in it.
func sackcloth(on: bool) -> void:
	var sack: StandardMaterial3D = null
	if on:
		sack = StandardMaterial3D.new()
		sack.albedo_texture = preload("res://models/goblin_linen.jpg")
		sack.albedo_color = Color("b08c5c")
		sack.roughness = 1.0
	for m: MeshInstance3D in _meshes:
		if m.name == "boxers":
			m.material_override = sack

func _swing_on(delta: float) -> void:
	if is_bare:
		_much = 0.0
		return
	if _dead or _own > 0.0 and _pan == null:
		_much = 0.0
		_move = {}
		return
	var step := 0.0
	if _move:
		_when += delta
		var draw := _lands * 0.68   # slowly back, a blink of waiting, then fast
		var after := minf(0.22, (_lasts - _lands) * 0.6)
		if _when < draw:
			_pose = _mix(_from, _key(_move.back), sin(minf(1.0, _when / draw * 1.15) * PI / 2))
		elif _when < _lands:
			var t := (_when - draw) / (_lands - draw)
			_pose = _mix(_key(_move.back), _key(_move.land), t * t)
			step = t
		elif _when < _lands + after:
			var t := (_when - _lands) / after
			_pose = _mix(_key(_move.land), _key(_move.end), 1.0 - (1.0 - t) * (1.0 - t))
			step = 1.0 - t * 0.5
		elif _when < _lasts:
			_pose = _key(_move.end)
			step = 0.5
		else:
			_from = _pose
			_move = {}
			_when = 0.0
		_much = minf(1.0, _much + delta * 14.0)
	elif _pan:
		if moving != _ran:   # from one way of carrying it to the other
			_ran = moving
			_from = _pose
			_when = 0.0
		_when += delta
		_pose = _mix(_from, _rest(), smoothstep(0.0, 1.0, _when / 0.28)) if _from else _rest()
		_much = 1.0
	else:
		_much = maxf(0.0, _much - delta * 5.0)
	_body.position.z = lerpf(_body.position.z, step * 0.1 * tall, minf(1.0, delta * 25.0))
	_weigh_in(delta)
	if _much <= 0.0 or _pose.is_empty():
		return
	_bend()

## All of him goes into a blow with the pan: he winds up, throws his hips round and is carried on by the weight of it. The heavy one is a hop.
func _weigh_in(delta: float) -> void:
	if _pan == null:
		return
	var yaw := 0.0
	var high := 0.0
	var lean := 0.0
	if _move.has("body"):
		var m: Array = _move.body   # [yaw far back, as it lands, at the end, how high he hops]
		var draw := _lands * 0.68
		if _when < draw:
			var t := smoothstep(0.0, 1.0, _when / draw)
			yaw = lerpf(0.0, m[0], t)
			high = float(m[3]) * t
			lean = -0.16 * t if m[3] > 0.0 else 0.0
		elif _when < _lands:
			var t := (_when - draw) / (_lands - draw)
			yaw = lerpf(m[0], m[1], t * t)
			high = float(m[3]) * (1.0 - t * t)
			lean = lerpf(-0.16, 0.07, t) if m[3] > 0.0 else 0.0
		else:
			var t := minf(1.0, (_when - _lands) / maxf(0.01, (_lasts - _lands) * 0.75))
			yaw = lerpf(m[1], m[2], 1.0 - (1.0 - t) * (1.0 - t))
			lean = 0.07 * (1.0 - t) if m[3] > 0.0 else 0.0
		_body.rotation = Vector3(lean, yaw, 0)
	else:   # and back again
		_body.rotation = _body.rotation.lerp(Vector3.ZERO, minf(1.0, delta * 12.0))
	_body.position.y = lerpf(_body.position.y, high * tall, minf(1.0, delta * 30.0))

func _bend() -> void:
	var l := _limbs
	l.begin()
	l.twist(_pose.turn, _pose.bend)
	l.end(l.back + [l.head], _much)
	var b := Basis(_pose.q as Quaternion)
	var goal: Vector3 = l.chest() + (_pose.hand as Vector3) * l.reach
	if _pan:
		goal = l.clear(goal, 0.035)
	var held := l.grab("R", goal, Vector3(-0.7, -0.7, -0.35))
	if _pan:
		held = _hold_pan(b, held + l.palm("R", b.y, THICK * tall))
		b = _pan.transform.basis.orthonormalized()
		l.close("R", b.y, 1.0)
		l.end(l.fingers("R"), _much)
	else:
		l.point("R", l.sk.get_bone_global_pose(l.arms.R[2]).basis * _tip, b.y)
	l.end(l.arms.R, _much)
	if _pose.has("one") or _pose.has("off"):
		_grip = 0.0
	if _shows:
		var up_ := l.grab("L", l.clear(l.chest() + Vector3(0.85, -0.25, 0.6) * l.reach, 0.05), Vector3(0.9, -0.7, 0.0))
		_shows.position = up_ + Vector3(0.03, _high, 0.05)
	elif _pan and not _pose.has("off") and not _pose.has("one") and _own <= 0.0 or _move.has("left"):   # a great axe takes both: his left hand is at the end of the pole
		var on: Vector3 = held + b.y * (-0.17 * tall / 1.02 if _pan else float(_move.left))
		if _pan:
			# It takes the pole where it can reach it. Nowhere? Then that arm keeps the balance until he can have it back.
			var s: Vector3 = l.at(l.arms.L[0])
			var can := false
			for d: float in HOLDS:
				var there: Vector3 = held - b.y * d * tall / 1.02
				if l.outside(there) > 0.0 and there.distance_to(s) < l.reach * 1.02 and there.z > s.z - 0.02:
					can = true
					_slid = lerpf(_slid, d, 0.35)
					break
			on = held - b.y * _slid * tall / 1.02
			_grip = move_toward(_grip, 1.0 if can else 0.0, 0.16)
			var free: Vector3 = l.chest() + Vector3(1.02, -0.5, 0.42) * l.reach
			on = l.clear(free.lerp(on, smoothstep(0.0, 1.0, _grip)))
		l.grab("L", on, Vector3(1.0, -0.5, 0.1) if _pan else Vector3(0.7, -0.7, -0.2))
		if not _pan:
			l.across("L", b.y)
		elif _grip > 0.3:   # first where the palm will be, then the wrist as far from the pole as it has to be
			var fist := smoothstep(0.3, 1.0, _grip)
			l.grab("L", on - l.palm("L", b.y, THICK * tall) * fist, Vector3(1.0, -0.5, 0.1))
			l.palm("L", b.y, THICK * tall)
			l.close("L", b.y, fist)
			l.end(l.fingers("L"), _much)
		l.end(l.arms.L, _much)
	elif _pose.has("one"):   # the free arm swings as he runs, but beside his belly and not through it
		l.grab("L", l.clear(l.at(l.arms.L[2]), 0.03), Vector3(0.9, -0.4, -0.3))
		l.end(l.arms.L, _much)
	elif _pose.has("off") and _much > 0.3:
		l.grab("L", l.chest() + (_pose.off as Vector3) * l.reach, Vector3(0.7, -0.2, -0.5))
		l.end(l.arms.L, _much)
	l.remember()

## The pan is as long as he is tall: it lies in his hand, but never goes below the ground.
func _hold_pan(b: Basis, at: Vector3) -> Vector3:
	if _pan_low(b, at) < 0.03:   # only as flat as it has to be: in steps it would jump to and fro while he breathes
		var up := b.y.normalized()
		var flat := Vector3(up.x, 0.0, up.z)
		flat = flat.normalized() if flat.length() > 0.05 else Vector3(0, 0, 1)
		var start := b
		var least := 0.0
		var most := 1.0
		for i in 12:
			var t := (least + most) / 2.0
			b = Basis(Quaternion(up, up.slerp(flat, t))) * start
			if _pan_low(b, at) < 0.03:
				least = t
			else:
				most = t
		b = Basis(Quaternion(up, up.slerp(flat, most))) * start
	at.y += maxf(0.0, 0.03 - _pan_low(b, at))
	_pan.transform = Transform3D(b, at - b.y * float(_pose.get("grip", GRIP)))
	return at

## Every rank is a tool of its own: another model, another size, and some of them shine.
## His rocks, held up for everybody to see.
func show_rock(looks: Dictionary) -> void:
	if _shows:
		_shows.queue_free()
	_shows = Rock.model(looks)
	_shows.scale = Vector3.ONE * 0.85
	_high = 0.085 * float(looks.get("size", 1.0)) - 0.055
	_body.add_child(_shows)
	_shows.create_tween().set_loops().tween_property(_shows, "rotation:y", TAU, 5.0).as_relative()

func pan_look(rank: Dictionary, magic := "", tone := Color.WHITE) -> void:
	if _pan == null:
		return
	_pole = float(rank.pole)
	_far = float(rank.far)
	if _pan.get_meta("model", "") == rank.model and _pan.get_meta("magic", "") == magic:
		return
	var was := _pan
	_pan = Shapes.prop(rank.model)
	_pan.set_meta("model", rank.model)
	_pan.set_meta("magic", magic)
	_pan.transform = was.transform
	_body.add_child(_pan)
	was.queue_free()
	if magic != "":
		_pan.add_child(_flames(magic, tone))
	if not rank.has("glow"):
		return
	var shine := OmniLight3D.new()
	shine.position.y = _pole
	shine.omni_range = 2.2
	shine.light_color = Color(rank.color)
	shine.light_energy = 3.0 * float(rank.glow)
	_pan.add_child(shine)
	for m: MeshInstance3D in _pan.find_child("runes").find_children("*", "MeshInstance3D", true, false) + ([_pan.find_child("runes")] if _pan.find_child("runes") is MeshInstance3D else []):
		for n in m.mesh.get_surface_count():
			var mat := (m.mesh.surface_get_material(n) as StandardMaterial3D).duplicate() as StandardMaterial3D
			mat.albedo_texture = null
			mat.emission_enabled = true
			mat.emission = Color(rank.get("light", rank.color))
			mat.emission_energy_multiplier = 1.3
			m.set_surface_override_material(n, mat)

## What his magic looks like on the pan: flames rise, frost and poison sink, lightning jumps about.
func _flames(magic: String, tone: Color) -> Node3D:
	var p := CPUParticles3D.new()
	p.amount = 26
	p.lifetime = 0.6 if magic in ["fire", "lightning"] else 1.1
	p.local_coords = false
	p.mesh = QuadMesh.new()
	p.mesh.size = Vector2.ONE * 0.24
	p.material_override = Cave.glow()
	p.color = tone
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.26
	p.position.y = _pole
	p.gravity = Vector3.UP * float({"fire": 2.4, "evil": 0.9, "good": 0.9, "lightning": 0.0}.get(magic, -1.1))
	p.initial_velocity_max = 2.2 if magic == "lightning" else 0.25
	p.spread = 180.0
	p.scale_amount_min = 0.3
	var l := OmniLight3D.new()
	l.light_color = tone
	l.omni_range = 2.6
	l.light_energy = 0.9
	p.add_child(l)
	return p

## How low the lowest point of the pan is.
func _pan_low(b: Basis, hand: Vector3) -> float:
	var grip: float = _pose.get("grip", GRIP)
	var middle := hand.y + b.y.y * (_pole - grip)
	return minf(middle - _far * sqrt(maxf(0.0, 1.0 - b.z.y * b.z.y)) - 0.09 * absf(b.z.y), hand.y - b.y.y * grip - 0.03)

## Without the "human_male_" in front.
func _piece(m: Node) -> String:
	return String(m.name).trim_prefix("human_male_").trim_prefix("human_female_")

func _dye(m: MeshInstance3D, color: String) -> void:
	if m.has_meta("fat"):        # other boxers: the same hearts, through coloured cloth
		if not _dyed.has(color):
			var wash := StandardMaterial3D.new()
			wash.albedo_color = Color(color)
			wash.blend_mode = BaseMaterial3D.BLEND_MODE_MUL
			wash.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			wash.grow = true
			wash.grow_amount = 0.02
			_dyed[color] = wash
		m.material_override = _dyed[color]
		return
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
	attack("cast" if _casts else "slash", 0.35, 0.75)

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
const HAT := 13.5           # his head beside that of a person
const HAT_AT := Vector3(0, 0.02, 0.12)
var _hats := {}
var _others: Array = []      # worn, but under another name or not in his model

func outfit(pieces: Array) -> void:
	for m: MeshInstance3D in _meshes:
		for path in ["pan", "rock", "hex", "king", "gear"]:
			if m.name.begins_with(path):
				m.visible = String(m.name) in pieces
				if m.has_meta("dyed"):   # it was somebody else's for a while
					m.remove_meta("dyed")
					if m.has_meta("fat"):
						m.material_override = m.get_meta("fat")
					for i in m.mesh.get_surface_count():
						m.set_surface_override_material(i, null)
	for h: Node3D in _hats.values():
		h.hide()
	_others = []
	for p: String in pieces:
		var it: Dictionary = Items.all.get(p.trim_prefix("gear_"), {})
		if it.has("hat"):   # straight off a hero's head
			if not _hats.has(p):
				_hats[p] = _extra(it.hat, HAT, HAT_AT)
			_hats[p].show()
			_others.append(p)
		elif it.has("as"):   # the same cut in another colour
			for m: MeshInstance3D in _meshes:
				if m.name == "gear_" + String(it.as):
					_dye(m, it.dye)
					m.set_meta("dyed", true)
					m.show()
					_others.append(p)
	_comb()

static var _shaped := {}     # meshes with other ears and noses, made once

## Skin, eyes, ears, nose and scars, as data/face.json has them. Only for goblins.
func face(f: Dictionary) -> void:
	var build_: Array = f.get("build", [1, 1])
	_model.scale = _plain * Vector3(build_[0], build_[1], build_[0])
	if _pan:
		_limbs.wrap(tall / 1.02 * float(build_[0]))
	var head_: Array = f.get("head", [1, 1, 1])
	_head = Vector3(head_[0], head_[1], head_[2])
	for m: MeshInstance3D in _meshes:
		match String(m.name):
			"scars": m.visible = float(f.scars) > 0.5
			"Eyes": _tint(m, "eyes", Color(f.eyes))
			"Ear" when f.get("ring", "x") == "":
				m.hide()
			"Body", "Ear", "pupils":
				var marked := m.name == "Body" and int(f.get("mark", 0)) > 0
				var key := "%s %s %s %s %s" % [m.name, f.ears, f.nose, f.pupils, marked]
				m.show()
				if not m.has_meta("plain"):
					m.set_meta("plain", m.mesh)
				if not _shaped.has(key):
					_shaped[key] = _shape(m.get_meta("plain"), String(m.name), float(f.ears), float(f.nose), float(f.pupils), marked)
				m.mesh = _shaped[key]
				if m.name == "Ear" and f.has("ring"):
					_tint(m, "gold", Color(f.ring))
		_tint(m, "skin", Color(f.skin))
		if m.name == "Body":
			_mark(m, int(f.get("mark", 0)), Color(f.get("paint", "000000")))
	_hair(f.get("hair", ""), f.get("dye", "000000"))

static var _grey := {}       # his skin without its green, so that any colour comes out as it is

func _greyed(from: Texture2D) -> Texture2D:
	if not _grey.has(from):
		var i := from.get_image()
		if i == null:
			return from
		i = i.duplicate()
		if i.is_compressed():
			i.decompress()
		i.convert(Image.FORMAT_RGB8)
		var sum := 0.0
		for y in range(0, i.get_height(), 8):
			for x in range(0, i.get_width(), 8):
				sum += i.get_pixel(x, y).get_luminance()
		var mean := sum * 64.0 / (i.get_width() * i.get_height())
		i.adjust_bcs(minf(2.4, 0.82 / maxf(0.1, mean)), 1.0, 0.0)
		i.generate_mipmaps()
		_grey[from] = ImageTexture.create_from_image(i)
	return _grey[from]

## Spots, stripes, war paint: a second coat over his skin.
func _mark(m: MeshInstance3D, kind: int, paint: Color) -> void:
	for i in m.mesh.get_surface_count():
		var own := m.get_surface_override_material(i) as StandardMaterial3D
		if own == null or own.resource_name != "skin":
			continue
		if kind == 0:
			own.next_pass = null
			continue
		var coat := ShaderMaterial.new()
		coat.shader = preload("res://shaders/markings.gdshader")
		coat.set_shader_parameter("kind", kind)
		coat.set_shader_parameter("paint", paint)
		coat.set_shader_parameter("skin", own.albedo_texture)
		own.next_pass = coat

## Whoever works for Nilbog wears one. Not he himself.
func hard_hat(size := 1.0) -> void:
	var on := BoneAttachment3D.new()
	on.bone_idx = _limbs.head
	_bones.add_child(on)
	var hat := Shapes.prop("hardhat")
	on.add_child(hat)
	hat.name = "hardhat"
	hat.transform = Transform3D(_bones.get_bone_global_rest(_limbs.head).basis.orthonormalized().inverse().scaled(Vector3.ONE * KINDS.goblin.high / 1.02), Vector3.ZERO).translated_local(Vector3(0, 0.205, 0.055)).rotated_local(Vector3.RIGHT, 0.06).scaled_local(Vector3.ONE * 1.12 * size)
	if size < 0.8:      # one size fits all, they said
		hat.transform = hat.transform.translated_local(Vector3(0.05, 0.1, -0.02)).rotated_local(Vector3.BACK, -0.25)

var _wig: BoneAttachment3D

func _hair(style: String, color: String) -> void:
	if _wig:
		_wig.queue_free()
		_wig = null
	if style == "":
		return
	_wig = BoneAttachment3D.new()
	_wig.bone_idx = _limbs.head
	_bones.add_child(_wig)
	var n := Node3D.new()
	_wig.add_child(n)
	n.transform = Transform3D(_bones.get_bone_global_rest(_limbs.head).basis.orthonormalized().inverse().scaled(Vector3.ONE * KINDS.goblin.high / 1.02), Vector3.ZERO)
	n.transform = n.transform.translated_local(Vector3(0, 0, 0.0 if style == "tufts" else 0.06))
	var bits := []
	match style:
		"one":
			for i in 5:
				bits.append({"shape": "sphere", "size": [0.016, 0.05, 0.016], "at": [0.012 * i * i * 0.5, 0.255 + 0.036 * i, 0.0], "tilt": -14.0 * i})
		"mohawk":
			for i in 7:
				bits.append({"shape": "cone", "size": [0.04, 0.2 - absf(i - 2.5) * 0.014, 0.085], "at": [0, 0.33 - 0.0065 * i * i, 0.05 - i * 0.046], "tilt": 0.0})
		"tufts":
			for s in [-1, 1]:
				for i in 4:
					bits.append({"shape": "cone", "size": [0.05, 0.16 - 0.02 * i, 0.05], "at": [s * (0.13 + 0.012 * i), 0.19 - 0.03 * i, -0.01 - 0.03 * i], "tilt": -s * (48.0 + 14.0 * i)})
		"topknot":
			bits.append({"shape": "sphere", "size": [0.1, 0.09, 0.1], "at": [0, 0.27, -0.01]})
			for i in 5:
				bits.append({"shape": "cone", "size": [0.035, 0.15, 0.035], "at": [(i - 2) * 0.032, 0.36 - absf(i - 2) * 0.016, -0.01], "tilt": -(i - 2) * 24.0})
		"mop":
			for i in 14:
				var a := i * TAU / 14.0
				bits.append({"shape": "sphere", "size": [0.085, 0.13 if i % 3 else 0.17, 0.085], "at": [sin(a) * 0.125, 0.205, cos(a) * 0.115 - 0.02], "tilt": -sin(a) * 26.0})
			bits.append({"shape": "sphere", "size": [0.25, 0.12, 0.25], "at": [0, 0.25, -0.02]})
		"shrooms":
			for i in 5:
				var a := i * 2.4
				var at := [sin(a) * 0.022 * i, 0.262 - 0.007 * i, cos(a) * 0.022 * i - 0.02]
				var big := 0.1 - 0.011 * i
				bits.append({"shape": "cylinder", "size": [big * 0.3, big, big * 0.3], "at": at, "color": "e8dcc0"})
				bits.append({"shape": "sphere", "size": [big, big * 0.62, big], "at": [at[0], at[1] + big * 0.5, at[2]], "color": "c8281c"})
				bits.append({"shape": "sphere", "size": [big * 0.24, big * 0.1, big * 0.24], "at": [at[0] + big * 0.1, at[1] + big * 0.79, at[2] + big * 0.1], "color": "f4ecd8"})
		"feather":
			bits.append({"shape": "sphere", "size": [0.065, 0.3, 0.02], "at": [0.07, 0.33, -0.06], "color": "1c48c0", "tilt": -24.0})
			bits.append({"shape": "sphere", "size": [0.03, 0.12, 0.024], "at": [0.105, 0.41, -0.06], "color": "60a0ff", "tilt": -28.0})
			bits.append({"shape": "cylinder", "size": [0.008, 0.34, 0.03], "at": [0.06, 0.31, -0.06], "color": "e0e4f0", "tilt": -24.0})
	for b: Dictionary in bits:
		b.merge({"color": color, "tilt": 0.0})
		n.add_child(Shapes.part(b))
	_comb()

## Under a hat there is no hair.
func _comb() -> void:
	if _wig:
		_wig.visible = not _meshes.any(func(m: MeshInstance3D) -> bool:
			var w := String(m.name)
			return m.visible and (w in ["king_crown", "hex3_skull"] or "helm" in w or w.begins_with("gear_") and Items.all.get(w.trim_prefix("gear_"), {}).get("slot", "") == "head")) and not _others.any(func(p: String) -> bool: return Items.all[p.trim_prefix("gear_")].slot == "head")

func _tint(m: MeshInstance3D, what: String, color: Color) -> void:
	for i in m.mesh.get_surface_count():
		var mat := m.mesh.surface_get_material(i) as StandardMaterial3D
		if mat and mat.resource_name == what:
			var own: StandardMaterial3D = mat.duplicate()
			own.albedo_color = color
			if what == "skin" and color != Color.WHITE and own.albedo_texture:   # white: his own green
				own.albedo_texture = _greyed(own.albedo_texture)
			if what == "skin":
				own.vertex_color_use_as_albedo = false   # those say where a point is: see _mark
			m.set_surface_override_material(i, own)

static func _shape(from: ArrayMesh, piece: String, ears: float, nose: float, pupils: float, marked := false) -> ArrayMesh:
	if not marked and is_equal_approx(ears, 1.0) and is_equal_approx(nose, 1.0) and is_equal_approx(pupils, 1.0):
		return from
	var out := ArrayMesh.new()
	for i in from.get_surface_count():
		var a := from.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for n in v.size():
			var p := v[n]
			if piece == "pupils":
				var eye := Vector3(0.6 * signf(p.x), 10.91, p.z)
				v[n] = eye + (p - eye) * pupils
				continue
			if p.y > 9.0:   # lower out there are his shoulders
				var root := Vector3(1.4 * signf(p.x), 10.9, 0.7)
				p = p.lerp(root + (p - root) * ears, smoothstep(1.15, 1.9, absf(p.x)))
			if p.y > 8.7 and p.y < 10.6 and absf(p.x) < 0.9:
				var bridge := Vector3(0, 9.9, 3.5)
				p = p.lerp(bridge + (p - bridge) * nose, smoothstep(3.5, 4.3, p.z))
			v[n] = p
		if marked:   # where every point was at rest, for the paint
			var at := PackedColorArray()
			at.resize(v.size())
			for n in v.size():
				at[n] = Color((v[n].x + 8.0) / 16.0, (v[n].y + 1.0) / 16.0, (v[n].z + 8.0) / 16.0)
			a[Mesh.ARRAY_COLOR] = at
		a[Mesh.ARRAY_VERTEX] = v
		out.add_surface_from_arrays(from.surface_get_primitive_type(i), a, [], {}, from.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_material(i, from.surface_get_material(i))
	return out

func worn() -> Array:
	return _meshes.filter(func(m: MeshInstance3D) -> bool: return m.visible).map(func(m: MeshInstance3D) -> String: return m.name) + _others


## Once over his own shoulder.
func tumble(seconds: float) -> void:
	_rolls = seconds
	_roll_for = seconds

func _roll_on(delta: float) -> void:
	if _rolls <= 0.0:
		return
	_rolls = maxf(0.0, _rolls - delta)
	var k := 1.0 - _rolls / _roll_for
	_limbs.tuck(minf(1.0, sin(k * PI) * 1.5) if _rolls > 0.0 else 0.0)
	var turned := Basis(Vector3.RIGHT, TAU * k)
	var middle := Vector3(0, tall * 0.42, 0)
	_body.basis = turned
	_body.position = middle * (1.0 - 0.25 * sin(k * PI)) - _body.basis * middle
	if _rolls <= 0.0:
		_body.transform = Transform3D.IDENTITY

## Magic goes round him: a wisp more for every point he has in it.
var _aura: MultiMeshInstance3D
var _wisps := 0
var _turned := 0.0
const TAIL := 9
const MAGIC := ["58c040", "40d0a0", "8060ff", "c050ff"]

func aura(points: int) -> void:
	_wisps = mini(points, 8)
	if _aura == null:
		if _wisps == 0:
			return
		_aura = MultiMeshInstance3D.new()
		_aura.multimesh = MultiMesh.new()
		_aura.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		_aura.multimesh.use_colors = true
		_aura.multimesh.mesh = QuadMesh.new()
		_aura.material_override = Cave.glow()
		_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_aura)
	_aura.multimesh.instance_count = _wisps * TAIL
	for i in _wisps * TAIL:
		var c := Color(MAGIC[mini(3, (i / TAIL + points) / 4)])
		_aura.multimesh.set_instance_color(i, Color(c.r, c.g, c.b) * (1.0 - float(i % TAIL) / TAIL) * 1.0)

func _whirl(delta: float) -> void:
	if _aura == null:
		return
	_turned += delta
	_aura.visible = _rolls <= 0.0 and not _dead
	for w in _wisps:
		var way := 1.0 if w % 2 == 0 else -1.0
		for k in TAIL:
			var t := _turned * (1.5 + 0.13 * w) - k * 0.15
			var a := w * 2.4 + t * way
			var r := tall * (0.42 + 0.1 * sin(t * 0.9 + w))
			var at := Vector3(cos(a) * r, tall * (0.5 + 0.38 * sin(t * 0.7 + w * 1.9)), sin(a) * r)
			_aura.multimesh.set_instance_transform(w * TAIL + k, Transform3D(Basis.from_scale(Vector3.ONE * tall * (0.25 - 0.022 * k)), at))

## Running he drags the pan behind him, and it ploughs up the dirt.
var _dust: CPUParticles3D

func _plough() -> void:
	if _pan == null:
		return
	if _dust == null:
		if not moving:
			return
		_dust = CPUParticles3D.new()
		_dust.amount = 44
		_dust.lifetime = 0.9
		_dust.local_coords = false
		_dust.mesh = QuadMesh.new()
		_dust.mesh.size = Vector2.ONE * 0.5
		_dust.material_override = Cave.fog()
		_dust.direction = Vector3.UP
		_dust.spread = 55.0
		_dust.gravity = Vector3(0, 0.25, 0)
		_dust.initial_velocity_min = 0.2
		_dust.initial_velocity_max = 0.7
		_dust.angle_max = 360.0
		_dust.scale_amount_min = 0.5
		_dust.scale_amount_max = 1.5
		var thin := Gradient.new()
		thin.set_color(0, Color(0.6, 0.47, 0.32, 0.8))
		thin.set_color(1, Color(0.5, 0.4, 0.28, 0.0))
		_dust.color_ramp = thin
		_body.add_child(_dust)
	var tip := _pan.transform * Vector3(0, _pole + _far * 0.7, 0)
	_dust.position = Vector3(tip.x, 0.06, tip.z)
	_dust.emitting = moving and not is_bare and _move.is_empty() and _rolls <= 0.0 and tip.y < 0.35

func _process(delta: float) -> void:
	for c in _capes:
		c.hang(delta if _still <= 0.0 else 0.0)
	_whirl(delta)
	_plough()
	if _head != Vector3.ONE:
		_bones.set_bone_pose_scale(_limbs.head, _head)   # hats, ears and eyes hang on it and go along
	_swing_on(0.0 if _still > 0.0 else delta)
	_roll_on(delta)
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

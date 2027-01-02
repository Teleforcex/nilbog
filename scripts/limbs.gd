class_name Limbs
extends RefCounted
## Poses arms and back on top of whatever the animation does: both hands go where the weapon is.

const BONES := {
	"goblin": {"back": ["spine2", "spine3", "spine4"], "head": "neck", "R": ["upperarm_R", "forearm_R", "hand_R"], "L": ["upperarm_L", "forearm_L", "hand_L"]},
	"men": {"back": ["torso"], "head": "head", "R": ["arm_upper_R", "arm_lower_R", "palm_R"], "L": ["arm_upper_L", "arm_lower_L", "palm_L"]},
}
var sk: Skeleton3D
var body: Node3D
var back: Array = []
var head := -1
var arms := {}
var reach := 0.5          # how long an arm is, in metres
var _into: Transform3D    # from the body's space to the skeleton's
var girth := 0.0          # how wide he is built; 0: nobody minds his belly
var _hips: Array = []
var _legs: Array = []
var _roll := {"R": 0.0, "L": 0.0}   # the elbow has turned that far from where it would like to be
var _base := {}           # bone: its turn by the animation alone
var _wrote := {}          # bone: what was written here last

func _init(skeleton: Skeleton3D, whose: Node3D, kind: String) -> void:
	sk = skeleton
	body = whose
	var b: Dictionary = BONES["goblin" if kind == "goblin" else "men"]
	back = b.back.map(func(n: String) -> int: return sk.find_bone(n))
	head = sk.find_bone(b.head)
	for s in ["R", "L"]:
		arms[s] = b[s].map(func(n: String) -> int: return sk.find_bone(n))

## His body, as wide and as deep as it is from the hips up to the shoulders, in metres.
const TRUNK := [Vector2(0.135, 0.15), Vector2(0.15, 0.155), Vector2(0.15, 0.15), Vector2(0.14, 0.13), Vector2(0.125, 0.105)]

func wrap(wide: float) -> void:
	girth = wide
	_hips = [sk.find_bone("hip_L"), sk.find_bone("hip_R")]

## How far a point in the body's space is outside him; below 0 it is inside.
func outside(p: Vector3) -> float:
	var hip := (at(_hips[0]) + at(_hips[1])) * 0.5
	var up := chest() - hip
	var t := clampf((p - hip).dot(up) / up.length_squared(), 0.0, 1.0)
	var d := p - hip - up * t
	if absf(d.y) > 0.1:
		return 0.2
	var r: Vector2 = TRUNK[roundi(t * (TRUNK.size() - 1))] * girth
	return (Vector2(d.x / r.x, d.z / r.y).length() - 1.0) * minf(r.x, r.y)

## The same point, or the nearest one on his skin.
func clear(p: Vector3, room := 0.02) -> Vector3:
	var n := outside(p)
	if n >= room:
		return p
	var mid := chest()
	var away := Vector3(p.x - mid.x, 0, p.z - mid.z)
	away = away.normalized() if away.length() > 0.01 else Vector3(0, 0, 1)
	for i in 12:
		p += away * 0.02
		if outside(p) >= room:
			break
	return p

## Before anything is bent: back to what the animation wants. Not every animation moves every bone.
func begin() -> void:
	var node: Node3D = sk
	_into = Transform3D()
	while node != body:
		_into = node.transform * _into
		node = node.get_parent()
	_into = _into.affine_inverse()
	for i: int in back + [head] + arms.R + arms.L + _legs + (fingers("R") + fingers("L") if girth > 0.0 else []):
		var q := sk.get_bone_pose_rotation(i)
		if _wrote.has(i) and q.is_equal_approx(_wrote[i]):
			q = _base[i]
		_base[i] = q
		sk.set_bone_pose_rotation(i, q)
	var a: Array = arms.R
	reach = (at(a[0]).distance_to(at(a[1])) + at(a[1]).distance_to(at(a[2]))) * 0.98

## So much of it counts; the rest is still the animation. For the bones of one arm, or the back.
func end(list: Array, much: float) -> void:
	for i: int in list:
		sk.set_bone_pose_rotation(i, (_base[i] as Quaternion).slerp(sk.get_bone_pose_rotation(i), much))

func remember() -> void:
	for i: int in _base:
		_wrote[i] = sk.get_bone_pose_rotation(i)

## Where a bone is, in the body's space.
func at(i: int) -> Vector3:
	return _into.affine_inverse() * sk.get_bone_global_pose(i).origin

func chest() -> Vector3:
	return (at(arms.R[0]) + at(arms.L[0])) * 0.5

func _spin(i: int, q: Quaternion) -> void:   # q in the skeleton's space
	# Only ever the turn: writing whole poses lets tiny errors in size add up until an arm goes through the wall.
	var up := sk.get_bone_parent(i)
	var above := sk.get_bone_global_pose(up).basis.get_rotation_quaternion() if up >= 0 else Quaternion.IDENTITY
	var now := sk.get_bone_global_pose(i).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(i, (above.inverse() * (q * now)).normalized())

func _axis(v: Vector3) -> Vector3:
	return (_into.basis * v).normalized()

## Knees to his nose, for a roll. 0 is as the animation has it.
func tuck(much: float) -> void:
	if _legs.is_empty():
		for s in ["R", "L"]:
			for n: String in ["upperleg_%s", "leg_upper_%s", "lowerleg_%s", "leg_lower_%s"]:
				if sk.find_bone(n % s) >= 0:
					_legs.append(sk.find_bone(n % s))
	begin()
	for i in _legs.size():   # thigh, shin, thigh, shin
		_spin(_legs[i], Quaternion(_axis(Vector3.RIGHT), (-2.0 if i % 2 == 0 else 2.3) * much))
	twist(0.0, 1.1 * much)
	_spin(head, Quaternion(_axis(Vector3.RIGHT), 1.0 * much))
	remember()

## Hips and shoulders turn, the back bends, the eyes stay on the other one.
func twist(turn: float, bend: float) -> void:
	for i: int in back:
		_spin(i, Quaternion(_axis(Vector3.UP), turn / back.size()) * Quaternion(_axis(Vector3.RIGHT), bend / back.size()))
	_spin(head, Quaternion(_axis(Vector3.UP), -turn * 0.75) * Quaternion(_axis(Vector3.RIGHT), -bend * 0.6))

## One arm goes to a place in the body's space. Gives back where the hand came to.
func grab(side: String, goal: Vector3, elbow: Vector3) -> Vector3:
	var a: Array = arms[side]
	var s := sk.get_bone_global_pose(a[0]).origin
	var e := sk.get_bone_global_pose(a[1]).origin
	var h := sk.get_bone_global_pose(a[2]).origin
	var upper := s.distance_to(e)
	var lower := e.distance_to(h)
	var to := _into * goal - s
	var far := clampf(to.length(), absf(upper - lower) * 1.05 + 0.001, (upper + lower) * 0.985)
	var way := to.normalized()
	var out := _into.basis * elbow
	out = (out - way * out.dot(way)).normalized()
	if girth > 0.0:   # the elbow goes round his belly, not through it
		var half := (upper * upper - lower * lower + far * far) / (2.0 * far)
		var wide := sqrt(maxf(0.0, upper * upper - half * half))
		var back_ := _into.affine_inverse()
		var best := 0.0
		var least := INF
		for k in 13:
			var turn: float = ceili(k / 2.0) * 0.22 * (1 if k % 2 else -1)
			var j := s + way * half + out.rotated(way, turn) * wide
			var end_ := s + way * far
			var deep := 0.0
			for q: Vector3 in [j, j.lerp(end_, 0.45), s.lerp(j, 0.7)]:
				deep += maxf(0.0, 0.03 - outside(back_ * q))
			if deep * 12.0 + absf(turn) * 0.12 < least:
				least = deep * 12.0 + absf(turn) * 0.12
				best = turn
		_roll[side] = lerpf(_roll[side], best, 0.45)   # it swings there, it does not jump
		out = out.rotated(way, _roll[side])
	var along := (upper * upper - lower * lower + far * far) / (2.0 * far)
	var joint := s + way * along + out * sqrt(maxf(0.0, upper * upper - along * along))
	_spin(a[0], Quaternion((e - s).normalized(), (joint - s).normalized()))
	e = sk.get_bone_global_pose(a[1]).origin
	h = sk.get_bone_global_pose(a[2]).origin
	_spin(a[1], Quaternion((h - e).normalized(), (s + way * far - e).normalized()))
	return at(a[2])

## Turns a hand so that a direction fixed in it points that way.
func point(side: String, now: Vector3, want: Vector3) -> void:
	_spin(arms[side][2], Quaternion(now.normalized(), _axis(want)))

var _thumb := {"R": 1.0, "L": 1.0}   # up or down the pole

func fingers(side: String) -> Array:
	if not _fingers.has(side):
		_fingers[side] = []
		for f: String in ["index", "pinky", "thumb"]:
			for k in [1, 2, 3]:
				var i := sk.find_bone("%s_%d_%s" % [f, k, side])
				if i >= 0:
					_fingers[side].append(i)
	return _fingers[side]

var _fingers := {}

## Where the pole lies in his hand, seen from the wrist, in the body's space: across the palm, not through the wrist.
## Turns the hand so that the palm is at the pole.
func palm(side: String, pole: Vector3, thick: float) -> Vector3:
	across(side, pole)
	var f := fingers(side)
	if f.size() < 9:
		return Vector3.ZERO
	var i: int = arms[side][2]
	var wrist := sk.get_bone_global_pose(i).origin
	var p := _axis(pole)
	var y := (sk.get_bone_global_pose(f[0]).origin + sk.get_bone_global_pose(f[3]).origin) * 0.5 - wrist   # to the knuckles
	var flat := y - p * y.dot(p)
	_spin(i, Quaternion(y.normalized(), flat.normalized()))
	y = flat.normalized()
	var t := sk.get_bone_global_pose(f[0]).origin - sk.get_bone_global_pose(f[3]).origin   # from the little finger to the first
	t = (t - y * t.dot(y)).normalized()
	if t.dot(p) * _thumb[side] < -0.35:
		_thumb[side] = -_thumb[side]
	_spin(i, Quaternion(y, t.signed_angle_to(p * _thumb[side], y)))
	var n: Vector3 = (p * float(_thumb[side])).cross(y) * (1.0 if side == "R" else -1.0)   # out of the palm
	return _into.basis.inverse() * (y * flat.length() * 0.8 + n * thick * _into.basis.get_scale().x)

## The fingers go round it, much of the way: 1 is a fist.
func close(side: String, pole: Vector3, much: float) -> void:
	var f := fingers(side)
	if f.size() < 9 or much <= 0.0:
		return
	var p: Vector3 = _axis(pole) * float(_thumb[side]) * (1.0 if side == "R" else -1.0)
	for k in 6:
		_spin(f[k], Quaternion(p, [1.15, 1.2, 0.9][k % 3] * much))
	for k in 3:
		_spin(f[6 + k], Quaternion(p, [0.1, 0.5, 0.6][k] * much))

## A fist across the pole: the fingers do not lie along it.
func across(side: String, pole: Vector3) -> void:
	var i: int = arms[side][2]
	var y := sk.get_bone_global_pose(i).basis.y.normalized()
	var p := _axis(pole)
	var flat := y - p * y.dot(p)
	if flat.length() > 0.1:
		_spin(i, Quaternion(y, flat.normalized()))

## The middle of his fist, in the body's space: between the knuckles and the finger tips.
func fist(side: String) -> Vector3:
	var f := fingers(side)
	return at(arms[side][2]) if f.size() < 9 else (at(f[0]) + at(f[3]) + at(f[2]) + at(f[5])) * 0.25

## How far the finger tips have come back towards the wrist: 1 is an open hand.
func open(side: String) -> float:
	var f := fingers(side)
	return at(f[2]).distance_to(at(arms[side][2])) / (at(f[0]).distance_to(at(arms[side][2])) + at(f[1]).distance_to(at(f[0])) + at(f[2]).distance_to(at(f[1])))

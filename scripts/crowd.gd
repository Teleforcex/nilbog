class_name Crowd
extends RefCounted
## Nobody stands inside anybody else. Who touches is pushed aside, but slower than he walks, so that even a full hall never locks.

const PUSH := 0.65     # metres a second, at most, for each: half as fast as the slowest walks
const TOUCH := 0.16    # for so long after a push a place counts as reached when one is near it

## Everybody who takes up room: [who, how wide, how heavy]. Heavy 0: pushes, and is not pushed.
static func part(all: Array, house: House, delta: float) -> void:
	for i in all.size():
		var a: Array = all[i]
		for j in range(i + 1, all.size()):
			var b: Array = all[j]
			var apart: Vector3 = b[0].position - a[0].position
			apart.y = 0.0
			var room: float = a[1] + b[1]
			if absf(apart.x) >= room or absf(apart.z) >= room or a[2] + b[2] <= 0.0:
				continue
			var far := apart.length()
			if far >= room:
				continue
			var way := apart / far if far > 0.01 else Vector3.RIGHT.rotated(Vector3.UP, a[0].get_instance_id() % 628 * 0.01)
			way = (way + way.cross(Vector3.UP) * 0.45).normalized()   # and both a little to their right, as on a pavement
			var all_: float = a[2] + b[2]
			_shove(a, -way * minf((room - far) * a[2] / all_, PUSH * delta * minf(1.0, a[2])), house)
			_shove(b, way * minf((room - far) * b[2] / all_, PUSH * delta * minf(1.0, b[2])), house)

static func _shove(who: Array, by: Vector3, house: House) -> void:
	if by.is_zero_approx():
		return
	who[0].pushed = TOUCH
	for go: Vector3 in [by, Vector3(by.x, 0, 0), Vector3(0, 0, by.z)]:   # along the wall, if there is one
		var to: Vector3 = who[0].position + go
		var c := house.cell(to + go.normalized() * 0.3)
		if house.grid.is_in_boundsv(c) and not house.grid.is_point_solid(c):
			who[0].position = to
			return

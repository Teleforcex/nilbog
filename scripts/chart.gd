class_name Chart
extends Control
## The small map in the corner: the halls, the hoard, and who is where. It turns with the camera, so up is always up.

const COLORS := {"hero": "ff4a3a", "thief": "ffd040", "king": "ff40c0", "nilbog": "70ff50", "friend": "50c8ff", "trap": "c89058", "broken": "804040"}

var game: Node
var _wait := 0.0
var S := 7.0                # pixels to a square

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	set_anchors_and_offsets_preset(PRESET_TOP_RIGHT)
	offset_left = -232
	offset_right = -10
	offset_top = 50
	offset_bottom = 236

func _process(delta: float) -> void:
	visible = game.phase in ["prep", "raid"] and game.settings.chart
	_wait -= delta
	if visible and _wait <= 0.0:   # ten times a second
		_wait = 0.1
		queue_redraw()

## Everybody and everything on it: [[where, what], ...]. Whoever is drawn last lies on top.
func dots() -> Array:
	var out := []
	for t: Trap in game.traps.values():
		out.append([t.position, "trap" if t.state == "set" else "broken"])
	for h: Variant in game.helpers:
		if is_instance_valid(h) and h.visible:
			out.append([h.position, "friend"])
	for h: Hero in game.heroes:
		if h.is_up():
			out.append([h.position, "king" if h.data.has("king") else "thief" if h.carrying() else "hero"])
	out.append([game.nilbog.position, "nilbog"])
	return out

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("0c0806c8"))
	var house: House = game.house
	var turned: float = Shapes.yaw
	# As big as it goes, whichever way it lies
	var open: Array[Vector2i] = []
	var all := house.grid.region
	for x in range(all.position.x, all.end.x):
		for y in range(all.position.y, all.end.y):
			if not house.grid.is_point_solid(Vector2i(x, y)):
				open.append(Vector2i(x, y))
	if open.is_empty():
		return
	var box := Rect2(Vector2(open[0]).rotated(turned), Vector2.ZERO)
	for c in open:
		box = box.expand((Vector2(c) + Vector2(0.5, 0.5)).rotated(turned))
	S = minf((size.x - 24.0) / box.size.x, (size.y - 24.0) / box.size.y)
	draw_set_transform(size / 2.0 - box.get_center() * S, turned)
	for c in open:
		draw_rect(Rect2(Vector2(c) * S, Vector2(S + 0.3, S + 0.3)), Color("d8a838") if c in house.loot_cells else Color("7a2018") if house.tile(c) == "D" else Color("6a5038"))
	for d: Array in dots():
		var big: float = {"nilbog": 4.2, "king": 5.0, "trap": 1.8, "broken": 1.8}.get(d[1], 3.4)
		var at := (Vector2(d[0].x, d[0].z) + Vector2(0.5, 0.5)) * S
		if big > 2.0:
			draw_circle(at, big + 1.2, Color.BLACK)
		draw_circle(at, big, Color(COLORS[d[1]]))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(Vector2.ZERO, size), Color("6a4c2c"), false, 2.0)

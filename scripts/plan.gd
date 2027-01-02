class_name Plan
extends RefCounted
## The house as it is drawn on the map table: where the path goes, where the hoard lies, and where rooms may come.

const AREA := Rect2i(0, -5, 32, 22)
const HOARD := Vector2i(2, 2)
const ROOM := Vector2i(4, 5)        # the last row is the wall with the way in; the path runs below it
const SHORTEST := 20                # steps from the door to the hoard
const LONGEST := 72
const SQUARES := 230                # he digs no more than this before the first night
const GATES := [3, 1, 2, 0]

var door := Vector2i(0, 2)          # the middle of the front door, in any side of the house
var gape := 3                       # how wide it is, 3 or 5
var dug := {}                       # square -> true
var hoard := Vector2i(19, 6)        # its top left square
var gift := "purse"                 # what came with the house: see GIFTS in mapper.gd
## The rooms every house begins with.
const FIRST := ["kitchen", "farm", "workshop", "nursery"]
var rooms := {}                     # id -> [x, row of the wall, square of the way in]

static func blank(ids: Array) -> Plan:
	var p := Plan.new()
	for i in ids.size():
		p.rooms[ids[i]] = [1 + 5 * i, 0, 4 + 5 * i]
	return p

static func from_map(map: Dictionary) -> Plan:
	var p := Plan.new()
	p.hoard = Vector2i(99, 99)
	var at: Array[Vector2i] = []
	for y in map.rows.size():
		for x in map.rows[y].length():
			var c := Vector2i(x, y + int(map.top))
			if map.rows[y][x] == ".":
				p.dug[c] = true
			elif map.rows[y][x] == "D":
				at.append(c)
			elif map.rows[y][x] == "L" and p.hoard.x == 99:
				p.hoard = c
	p.gift = map.get("gift", "")
	p.gape = at.size()
	p.door = at[at.size() / 2]
	for id in map.rooms:
		p.rooms[id] = map.rooms[id].map(func(n: float) -> int: return int(n))
	return p

func to_map() -> Dictionary:
	var rows := []
	var gate_ := doors()
	for z in range(AREA.position.y, AREA.end.y):
		var row := ""
		for x in AREA.size.x:
			var c := Vector2i(x, z)
			row += "D" if c in gate_ else "L" if Rect2i(hoard, HOARD).has_point(c) else "." if dug.has(c) else "#"
		rows.append(row)
	var where := {}
	for id in rooms:
		where[id] = [rooms[id][0], rooms[id][1], gate(id)]
	return {"rows": rows, "top": AREA.position.y, "rooms": where, "gift": gift}

## The squares of the front door.
func doors() -> Array[Vector2i]:
	var along := Vector2i(0, 1) if door.x in [0, AREA.end.x - 1] else Vector2i(1, 0)
	var out: Array[Vector2i] = []
	for i in gape:
		out.append(door + along * (i - gape / 2))
	return out

## Puts the front door into the side of the house that is nearest to c, clear of the corners.
func put_door(c: Vector2i, width := gape) -> bool:
	var was := [door, gape]
	var low := AREA.position
	var high := AREA.end - Vector2i.ONE
	var off := [c.x - low.x, high.x - c.x, c.y - low.y, high.y - c.y]
	var side := off.find(off.min())
	gape = width
	var room := gape / 2 + 1
	if side < 2:
		door = Vector2i(low.x if side == 0 else high.x, clampi(c.y, low.y + room, high.y - room))
	else:
		door = Vector2i(clampi(c.x, low.x + room, high.x - room), low.y if side == 2 else high.y)
	return was != [door, gape]

func copy() -> Plan:
	return from_map(to_map())

func room_rect(id: String) -> Rect2i:
	return Rect2i(rooms[id][0], rooms[id][1] - ROOM.y + 1, ROOM.x, ROOM.y)

## The square in its wall one walks in through: wherever the path comes up to it.
func gate(id: String) -> int:
	var x: int = rooms[id][0]
	var below: int = rooms[id][1] + 1
	if dug.has(Vector2i(rooms[id][2], below)):
		return rooms[id][2]
	for i in GATES:
		if dug.has(Vector2i(x + i, below)):
			return x + i
	return x + GATES[0]

## Earth that has to stay: the edge, and a wall all around each room.
func can_dig(c: Vector2i) -> bool:
	if not AREA.grow(-1).has_point(c) or Rect2i(hoard, HOARD).has_point(c):
		return false
	return not rooms.keys().any(func(id: String) -> bool: return _walled(id).has_point(c))

func _walled(id: String) -> Rect2i:
	return room_rect(id).grow_individual(1, 1, 1, 0)

func can_put_room(id: String, x: int, wall: int) -> bool:
	var r := Rect2i(x, wall - ROOM.y + 1, ROOM.x, ROOM.y)
	if not AREA.grow(-1).encloses(r) or wall + 2 >= AREA.end.y:
		return false
	if r.grow_individual(1, 1, 1, 0).intersects(Rect2i(hoard, HOARD)):
		return false
	return not rooms.keys().any(func(other: String) -> bool: return other != id and _walled(other).intersects(r))

func put_room(id: String, x: int, wall: int) -> bool:
	if not can_put_room(id, x, wall):
		return false
	rooms[id] = [x, wall, x + GATES[0]]
	_tidy()
	return true

func put_hoard(c: Vector2i) -> bool:
	var r := Rect2i(c, HOARD)
	if not AREA.grow(-1).encloses(r) or rooms.keys().any(func(id: String) -> bool: return _walled(id).intersects(r)):
		return false
	hoard = c
	_tidy()
	return true

## Whatever now lies in a wall or under the hoard is earth again.
func _tidy() -> void:
	for c: Vector2i in dug.keys():
		if not can_dig(c):
			dug.erase(c)

func grid() -> AStarGrid2D:
	var g := AStarGrid2D.new()
	g.region = AREA
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	g.fill_solid_region(AREA)
	for c: Vector2i in dug:
		g.set_point_solid(c, false)
	for c in doors():
		g.set_point_solid(c, false)
	for x in 2:
		for z in 2:
			g.set_point_solid(hoard + Vector2i(x, z), false)
	return g

func middle() -> Vector2i:
	return hoard + Vector2i.ONE

## The shortest way, and up to two others that are really different and not much longer.
static func routes(g: AStarGrid2D, from: Vector2i, to: Vector2i) -> Array:
	var first := g.get_id_path(from, to)
	if first.is_empty():
		return []
	var found := [first]
	var worn: Array[Vector2i] = []
	for i in 2:
		for c: Vector2i in found[-1]:
			for x in range(-2, 3):   # the squares beside it too: the other side of a hall is no other way
				for z in range(-2, 3):
					var n := c + Vector2i(x, z)
					if g.is_in_boundsv(n) and not g.is_point_solid(n):
						g.set_point_weight_scale(n, 3.0)
						worn.append(n)
		var next := g.get_id_path(from, to)
		var near := {}
		for way: Array in found:
			for c: Vector2i in way:
				for x in range(-2, 3):
					for z in range(-2, 3):
						near[c + Vector2i(x, z)] = true
		var fresh := next.filter(func(c: Vector2i) -> bool: return not near.has(c)).size()
		if fresh < 4 or next.size() > first.size() * 1.6:
			break
		found.append(next)
	for c in worn:
		g.set_point_weight_scale(c, 1.0)
	return found

## One to five skulls: a short way, several ways in and a wide door make a house hard to keep.
func skulls(ways: Array) -> int:
	if ways.is_empty():
		return 1
	var short := clampf((45.0 - ways[0].size()) / 25.0, 0.0, 1.0) * 2.2
	return clampi(1 + roundi(short + 0.8 * (ways.size() - 1) + (0.6 if gape > 3 else 0.0)), 1, 5)

const WORDS := ["Easy", "Easy", "Normal", "Hard", "Brutal"]   # for one to five skulls

static func word(many: int) -> String:
	return WORDS[clampi(many, 1, 5) - 1]

func rated() -> int:
	return skulls(routes(grid(), door, middle()))

## A house by chance that is just so hard.
static func random_of(how_hard: String, ids: Array, names: Dictionary, rng: RandomNumberGenerator) -> Plan:
	for attempt in 200:
		var p := random(ids, names, rng)
		if p and word(p.rated()) == how_hard:
			return p
	return null

## What is still wrong with it, in words; nothing when it will do.
func problem(names: Dictionary, most: int) -> String:
	if dug.size() > most:
		return "Too much digging. Fill in %d squares." % (dug.size() - most)
	var g := grid()
	var way := g.get_id_path(door, middle())
	if way.is_empty():
		return "Dig a path from the door to the hoard."
	for id: String in rooms:
		if g.get_id_path(door, Vector2i(gate(id), rooms[id][1] + 1)).is_empty():
			return "%s: dig the path up to its door." % names[id].name
	if way.size() < SHORTEST:
		return "Too short: %d steps. Make them walk at least %d." % [way.size(), SHORTEST]
	if way.size() > LONGEST:
		return "Too long: %d steps. More than %d and they go home." % [way.size(), LONGEST]
	return ""

## A whole house by chance, always one that will do.
static func random(ids: Array, names: Dictionary, rng: RandomNumberGenerator) -> Plan:
	for attempt in 400:
		var p := Plan.new()
		p.hoard = Vector2i(rng.randi_range(8, 28), rng.randi_range(-3, 13))
		p.put_door(Vector2i(rng.randi_range(0, 31), rng.randi_range(-5, 16)), [3, 3, 5][rng.randi() % 3])
		var placed := true
		for id: String in ids:
			var ok := false
			for n in 40:
				if p.put_room(id, rng.randi_range(2, 26), rng.randi_range(0, 13)):
					ok = true
					break
			placed = placed and ok
		if not placed or not p._carve(rng):
			continue
		if p.problem(names, SQUARES) == "" and p.behind() >= 15:
			return p
	return null

## How much earth lies against the hoard with nothing else beside it: there the hoard can grow.
func behind() -> int:
	var seen := {}
	var edge: Array[Vector2i] = []
	var gate_ := doors()
	for x in 2:
		for z in 2:
			edge.append(hoard + Vector2i(x, z))
	while not edge.is_empty() and seen.size() < 30:
		var from: Vector2i = edge.pop_front()
		for side in House.SIDES:
			var c := from + side
			if seen.has(c) or Rect2i(hoard, HOARD).has_point(c) or c.x < 1 or dug.has(c) or not AREA.grow(4).has_point(c):
				continue
			if House.SIDES.any(func(s: Vector2i) -> bool: return dug.has(c + s)) or gate_.any(func(d: Vector2i) -> bool: return Vector2(d - c).length() < 3.5) or rooms.keys().any(func(id: String) -> bool: return room_rect(id).grow(1).has_point(c)):
				continue
			seen[c] = true
			edge.append(c)
	return seen.size()

func _carve(rng: RandomNumberGenerator) -> bool:
	var gate_ := doors()
	var g := AStarGrid2D.new()
	g.region = AREA
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	g.update()
	for x in AREA.size.x:
		for z in range(AREA.position.y, AREA.end.y):
			var c := Vector2i(x, z)
			g.set_point_solid(c, not can_dig(c) and c not in gate_ and not Rect2i(hoard, HOARD).has_point(c))
			g.set_point_weight_scale(c, rng.randf_range(1.0, 7.0))
	var goals: Array = rooms.keys().map(func(id: String) -> Vector2i: return Vector2i(rooms[id][0] + rng.randi_range(0, 3), rooms[id][1] + 1))
	goals.append(middle())
	var ways := []
	for to: Vector2i in goals:
		var way := g.get_id_path(door, to)
		if way.is_empty():
			return false
		ways.append(way)
		for c: Vector2i in way:
			g.set_point_weight_scale(c, 1.0)
			for x in range(-1, 2):   # three wide, wherever the earth allows
				for z in range(-1, 2):
					var n := c + Vector2i(x, z)
					if can_dig(n):
						dug[n] = true
						g.set_point_weight_scale(n, 1.0)
	# Halls here and there along the way, as long as there are squares left
	for n in 20:
		var way: Array = ways[rng.randi() % ways.size()]
		var c: Vector2i = way[rng.randi() % way.size()]
		var wide := Rect2i(c, Vector2i(rng.randi_range(3, 5), rng.randi_range(3, 5)))
		for x in range(wide.position.x, wide.end.x):
			for z in range(wide.position.y, wide.end.y):
				if dug.size() < SQUARES and can_dig(Vector2i(x, z)):
					dug[Vector2i(x, z)] = true
	return true

class_name Road
extends Node3D
## "Finders Keepers", the first mission: how Nilbog found Henrietta. One long road, six places on it, played from left to right.
## It has its own small rules, so that nothing in it can trouble the nine nights. It borrows Nilbog, the sound and the screen.

signal tick
signal over

const HERE := Vector3(0, 0, 200)     # far from the house
const LONG := Vector2(-24, 150)      # from where to where there is ground
const SIDE := 3.1                    # so far he may go from the middle of the road
const LOST := [["leftboot", "boot", 5.0, -1.4], ["goodspoon", "spoon", 11.0, 1.5], ["teapot", "teapot", 17.0, -0.8]]
const BASKET := Vector3(27, 0, 0.3)
const CROWD := 56.0
const PAN := Vector3(63.2, 0, -2.9)
const YARDS := [73.0, 78.0, 84.0]    # who throws cabbages stands here
const BRIDGE := 98.0
const SPOTS := [Vector3(96.6, 0, 0), Vector3(99.4, 0, 0)]
const HOLE := Vector3(124.5, 0, -4.4)
const PALACE := Vector3(0, 0, -70)

var game: Node3D
var nilbog: Nilbog
var hen := Hen.new()
var lines: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/road.json"))
var hurry := false          # tests: nobody waits for a line to end
var part := 0               # which of the six it is
var wall := 21.0            # no further than this, for now
var back := -6.0
var crowd_open := false
var people: Array[Passer] = []
var traps: Array[Node3D] = []     # what he has put on the bridge
var chosen := ""
var can_throw := false
var _queue: Array = []
var _line := 0.0
var _speaks := false
var _flying: Array = []     # [node, way, metres left, what]
var _cart: Node3D
var _wheels: Array[Node3D] = []
var _noise := FastNoiseLite.new()
var _env: Environment
var _was: Environment
var _sun := DirectionalLight3D.new()
var _rain := CPUParticles3D.new()
var _look := []             # [where the camera is, what it looks at], or nothing: it follows him
var _eye := Vector3.ZERO
var _aim := Vector3.ZERO
var _veil := ColorRect.new()
var _bars: Array[ColorRect] = []
var _wide := 0.0            # the black bars of a scene in which he only listens
var _task := PanelContainer.new()
var _rings: Array[MeshInstance3D] = []
var _hen_runs := false
var _gone := false

func _ready() -> void:
	position = HERE
	_noise.seed = 11
	_noise.frequency = 0.16
	nilbog = game.nilbog
	_ground()
	_air()
	_country()
	_village()
	_bridge()
	_hole()
	_palace()
	_screen()
	for l: Array in LOST:
		var n := Shapes.prop(l[0])
		n.scale = Vector3.ONE * 1.5
		n.position = Vector3(l[2], 0.02, l[3])
		n.rotation.y = l[2]
		n.name = l[1]
		add_child(n)
		n.add_child(_shine())
	hen.out = true
	hen.hide()
	add_child(hen)
	nilbog.position = HERE + Vector3(-3, 0, 0.4)
	nilbog.facing = Vector3.RIGHT
	nilbog.doll.rotation.y = PI / 2
	nilbog.health = nilbog.full
	nilbog.active = true
	nilbog.doll.empty_hands(true)
	nilbog.doll.sackcloth(true)
	nilbog.doll.outfit(["rock1_bag"])
	_eye = nilbog.position + Vector3(0, 7.4, 11.5)
	_aim = nilbog.position
	_play()

# --- the story ---

func _play() -> void:
	_fade(0.0, 1.6)
	await _one()
	await _two()
	await _three()
	await _four()
	await _five()
	await _six()
	await _last()
	over.emit()

func until(so: Callable) -> void:
	while not so.call():
		await tick

func pause(seconds: float) -> void:
	var left := [0.05 if hurry else seconds]
	while left[0] > 0.0:
		await tick
		left[0] -= get_process_delta_time()

## Lines follow one another; whoever wants to wait for the end of them says so.
func talk(ids: Array) -> void:
	_queue += ids

func quiet() -> void:
	await until(func() -> bool: return _queue.is_empty() and not _speaks)

func at() -> Vector3:
	return nilbog.position - HERE

func _one() -> void:
	task([["W", "A", "S", "D"]], "Walk. Somebody has lost something: pick it up")
	for l: Array in LOST:
		var n: Node3D = get_node(NodePath(String(l[1])))
		_pick_when_near(n, l[1])
	await until(func() -> bool: return LOST.all(func(l: Array) -> bool: return not has_node(NodePath(String(l[1])))))
	await quiet()
	task([], "")
	_cart = _make_cart()
	_cart.position = Vector3(at().x - 17, 0, 1.2)
	game.sound.play("bell", 1.4)
	await until(func() -> bool: return _cart.position.x > BASKET.x - 0.6)
	game.sound.play("thud")
	_basket()
	await pause(0.5)
	talk(["cart"])
	wall = BASKET.x + 1.0
	task([], "Look what fell off")

func _pick_when_near(n: Node3D, id: String) -> void:
	await until(func() -> bool: return n.position.distance_to(at()) < 1.15)
	n.name = "had_" + id
	game.sound.play("pick")
	talk([id])
	var t := n.create_tween().set_parallel()
	t.tween_property(n, "position:y", 1.3, 0.3)
	t.tween_property(n, "scale", Vector3.ONE * 0.1, 0.35)
	t.chain().tween_callback(n.queue_free)

func _two() -> void:
	part = 2
	await until(func() -> bool: return at().distance_to(BASKET) < 2.0)
	_stage(BASKET + Vector3(-1.5, 0, 0.5), BASKET, [BASKET + Vector3(0.9, 2.1, 4.9), BASKET + Vector3(-0.6, 0.55, 0)])
	task([], "")
	await quiet()
	hen.position = BASKET + Vector3(0, 0.04, 0)
	get_node("basket/shine").queue_free()
	hen.rotation.y = -PI / 2 + 0.5
	hen.show()
	hen.fuss(0.7)
	game.sound.play("voice2", 1.9)
	talk(["wake", "not_boot", "asleep"])
	await quiet()
	talk(["pants"])
	nilbog.doll.sackcloth(false)
	game.sound.play("good")
	game.spray(nilbog.position + Vector3.UP * 0.5, Vector3.UP, Color("ff6080"), 22, true)
	await quiet()
	talk(["one_pair", "label"])
	await quiet()
	game.sound.play("paper")
	talk(["eats", "say", "keepers", "did_it", "can_read"])
	await quiet()
	hen.position = BASKET + Vector3(-0.3, 0, 0.9)
	_hen_runs = true
	_unstage()
	wall = CROWD - 0.7
	back = BASKET.x - 4.0

func _three() -> void:
	part = 3
	task([], "Follow the road")
	await until(func() -> bool: return at().x > 42.0)
	task([], "")
	talk(["poster", "hundreds", "blue"])
	await until(func() -> bool: return at().x > CROWD - 6.0)
	await quiet()
	talk(["crier", "legs", "between"])
	task([["Space"]], "Roll through their legs")
	await until(func() -> bool: return crowd_open)
	_queue.clear()
	task([], "")
	back = CROWD + 0.9
	wall = PAN.x + 2.0
	talk(["seen"])
	game.sound.play("hop")
	for p in people:
		if absf(p.position.x - CROWD) < 1.5:
			p.looks.tumble(0.5)
	await pause(0.4)
	task([], "That pan behind the inn. Nobody is looking")
	await until(func() -> bool: return at().distance_to(PAN) < 1.3)
	task([], "")
	get_node("pan").queue_free()
	nilbog.doll.empty_hands(false)
	game.sound.play("clang", 0.8)
	talk(["pan", "eggs", "faces"])
	var g := _guard(Vector3(PAN.x + 7.5, 0, 0.5))
	g.nerve = 5
	g.go(Vector3(PAN.x + 4.2, 0, 0.3), 2.0)
	await quiet()
	talk(["halt"])
	task([], "He hits by himself. Go close")
	g.mood = "chase"
	g.speed = 2.2
	wall = PAN.x + 7.0
	await until(func() -> bool: return g.mood == "down")
	task([], "")
	talk(["works"])

func _four() -> void:
	part = 4
	wall = YARDS[-1] + 4.0
	back = PAN.x - 2.0
	can_throw = true
	for x: float in YARDS:
		var p := _somebody(Vector3(x, 0, -4.9 if x != YARDS[1] else -5.3))
		p.nerve = 2
		p.foe = nilbog
		p.mood = "throw"
	await until(func() -> bool: return at().x > YARDS[0] - 8.0)
	talk(["dinner", "back"])
	task([], "He throws rocks by himself. Get in reach, and keep moving")
	for i in YARDS.size():   # one yard after the other
		wall = YARDS[i] + 3.0
		await until(func() -> bool: return _throwers().size() < YARDS.size() - i)
		if i == 1:
			talk(["street", "loud", "forks"])
	task([], "Over the bridge")
	can_throw = false
	wall = BRIDGE + 5.0
	back = YARDS[0]

func _throwers() -> Array:
	return people.filter(func(p: Passer) -> bool: return p.mood == "throw")

func _five() -> void:
	part = 5
	await until(func() -> bool: return at().x > BRIDGE + 1.6)
	await quiet()
	back = BRIDGE - 4.0
	task([], "")
	talk(["faster", "porridge", "step"])
	_look = [Vector3(BRIDGE + 1.2, 8.6, 10.2), Vector3(BRIDGE + 0.6, 0, 0)]
	for s: Vector3 in SPOTS:
		_rings.append(_ring(s))
	_rings[1].hide()
	task([["1"]], "The porridge. Or click its picture")
	await until(func() -> bool: return chosen == "glue" or not traps.is_empty())
	task([["Click"]], "Put it down on the ring")
	await until(func() -> bool: return traps.size() >= 1)
	_rings[0].hide()
	_rings[1].show()
	task([["2"]], "Now the pillow")
	await until(func() -> bool: return chosen == "feathers" or traps.size() > 1)
	task([["Click"]], "Right behind the porridge")
	await until(func() -> bool: return traps.size() >= 2)
	_rings[1].hide()
	chosen = ""
	task([], "Stand back, and watch")
	back = BRIDGE + 2.6
	nilbog.position.x = maxf(nilbog.position.x, HERE.x + BRIDGE + 3.4)
	await quiet()
	var a := _guard(Vector3(BRIDGE - 13, 0, 0.1))
	var b := _guard(Vector3(BRIDGE - 16.5, 0, -0.2))
	a.go(SPOTS[0], 4.6)
	b.go(SPOTS[0] + Vector3(0.7, 0, 0), 4.6)
	await until(func() -> bool: return a.mood == "stand")
	game.sound.play("splosh")
	game.pop("Splosh!", HERE + SPOTS[0], "e0c890")
	a.speed = 4.2
	a.slide(SPOTS[1])
	await until(func() -> bool: return a.mood == "down")
	_bang(SPOTS[1], "Thwack!  x1.5")
	await until(func() -> bool: return b.mood == "stand")
	game.sound.play("splosh", 1.1)
	b.speed = 4.2
	b.slide(SPOTS[1] + Vector3(-0.9, 0, 0.3))
	await until(func() -> bool: return b.mood == "down")
	_bang(SPOTS[1] + Vector3(-0.9, 0, 0.3), "And over the other!  x2")
	talk(["both", "again"])
	for i in 2:
		_helmet(SPOTS[1] + Vector3(1.3 + i * 0.9, 0, 1.2 - i * 2.0), i)
	back = BRIDGE
	_look = []
	task([], "They lost something. Finders keepers")
	await until(func() -> bool: return not has_node("helmet0") and not has_node("helmet1"))
	talk(["helmets", "book"])
	task([], "On, before it rains")

func _bang(where: Vector3, words: String) -> void:
	game.sound.play("slam")
	game.pop(words, HERE + where, "ffd860")
	game.spray(HERE + where + Vector3.UP * 0.6, Vector3.UP, Color("f0ece0"), 26, true)
	game._shake = 0.25

func _six() -> void:
	part = 6
	wall = HOLE.x + 1.5
	await until(func() -> bool: return at().x > BRIDGE + 9.0)
	_rain.emitting = true
	await until(func() -> bool: return at().x > HOLE.x - 3.4)
	task([], "")
	_stage(HOLE + Vector3(-1.7, 0, 3.5), HOLE, [HOLE + Vector3(0.6, 3.0, 9.6), HOLE + Vector3(0.1, 1.15, 0)])
	await quiet()
	talk(["potential", "skeleton", "and"])
	await quiet()
	var b: Node3D = get_node("board")
	b.show()
	game.sound.play("thud")
	talk(["sign"])
	await quiet()
	talk(["returns"])
	await quiet()
	game.sound.play("thud", 1.4)
	b.get_node("small").show()
	await pause(0.7)
	_hen_runs = false
	hen.walking = false
	hen.position = HOLE + Vector3(-0.45, 0, 3.75)
	hen.rotation.y = -PI / 2 + 0.75
	nilbog.facing = Vector3(0.62, 0, 0.55).normalized()
	_look = [HOLE + Vector3(-0.3, 1.5, 7.9), HOLE + Vector3(-0.75, 0.75, 2.6)]
	talk(["go_back", "missed"])
	await quiet()
	hen.fuss(0.5)
	var egg := Shapes.part({"shape": "sphere", "size": [0.2, 0.26, 0.2], "at": [0, 0, 0], "color": "f0b428", "glow": 0.9})
	egg.position = hen.position + Vector3(0.38, 0.13, 0.3)
	add_child(egg)
	game.sound.play("coin")
	talk(["egg", "nice"])
	await quiet()
	await pause(0.8)

## The palace, the same evening.
func _last() -> void:
	await _fade(1.0, 0.8)
	_rain.emitting = false
	part = 7
	_look = [PALACE + Vector3(0.5, 1.9, 6.6), PALACE + Vector3(0.0, 1.05, 0)]
	_jump()
	await _fade(0.0, 0.9)
	talk(["gold", "goblin", "map"])
	await quiet()
	await pause(0.9)
	await _fade(1.0, 1.0)

# --- what he can do here ---

func _process(delta: float) -> void:
	tick.emit()
	if _gone or not is_inside_tree():
		return
	_speech(delta)
	_follow(delta)
	_things_fly(delta)
	_roll_cart(delta)
	_walk_hen(delta)
	_wide = move_toward(_wide, 1.0 if not nilbog.active else 0.0, delta * 2.5)
	for i in 2:
		_bars[i].size = Vector2(get_viewport().get_visible_rect().size.x, 64.0)
		_bars[i].position = Vector2(0, -64.0 + 64.0 * _wide if i == 0 else get_viewport().get_visible_rect().size.y - 64.0 * _wide)
	for r in _rings:
		r.scale = Vector3.ONE * (1.0 + 0.08 * sin(Time.get_ticks_msec() * 0.006))
	var far := clampf((at().x - 60.0) / 55.0, 0.0, 1.0)   # it gets late
	_sun.light_energy = lerpf(0.95, 0.22, far)
	_sun.light_color = Color("ffc080").lerp(Color("90a0d8"), far)
	_env.ambient_light_energy = lerpf(0.42, 0.34, far)
	_env.fog_light_color = Color("5c5048").lerp(Color("1c2234"), far)
	_env.background_color = _env.fog_light_color
	_rain.position = at() + Vector3(0, 7, 0)

func _physics_process(_delta: float) -> void:
	if not nilbog.active:
		return
	var p := at()
	if not crowd_open and p.x > CROWD - 1.0 and part == 3:
		if nilbog._dash > 0.0 and nilbog.facing.x > 0.3:
			crowd_open = true
			wall = PAN.x + 2.0
	p.x = clampf(p.x, back, wall)
	p.z = clampf(p.z, -SIDE if absf(p.x - BRIDGE) > 3.6 else -1.3, SIDE if absf(p.x - BRIDGE) > 3.6 else 1.3)
	nilbog.position = HERE + Vector3(p.x, 0, p.z)
	nilbog.health = maxf(nilbog.health, nilbog.full * 0.3)   # nobody falls here
	if not nilbog.doll.is_bare:
		_fight()

func _fight() -> void:
	var best: Passer = null
	var near := 9.0
	for p in people:
		if is_instance_valid(p) and p.up() and p.mood in ["chase", "throw"] and p.position.distance_to(at()) < near:
			best = p
			near = p.position.distance_to(at())
	if best == null:
		return
	var way := (best.position - at()).normalized()
	if near < 1.75:
		nilbog.facing = way
		nilbog.swing()
	elif can_throw and nilbog.rock_ready():
		nilbog.facing = way
		nilbog.throw_rock()

func swung(way: Vector3, blow: int) -> void:
	game.sound.play("swish", 0.8 if blow == 2 else 1.1)
	for p in people:
		if is_instance_valid(p) and p.up() and p.mood == "chase" and p.position.distance_to(at()) < 2.0 and (p.position - at()).normalized().dot(way) > 0.1:
			p.hit(way, blow == 2)
			game.sound.play("slam" if blow == 2 else "hit")
			game.spray(p.position + HERE + Vector3.UP, -way, Color("ffd090"), 12, true)
			game._shake = maxf(game._shake, 0.16)
			if p.mood == "down":
				game.pop("CLONK!", p.position + HERE, "ffd860")

func threw(way: Vector3) -> void:
	game.sound.play("throw", 1.3)
	var n := Shapes.part({"shape": "sphere", "size": [0.24, 0.19, 0.21], "at": [0, 0, 0], "color": "8a7c6c"})
	n.position = at() + Vector3(0, 0.8, 0)
	add_child(n)
	_flying.append([n, way * 15.0, 9.5, "rock"])

func _cabbage(from: Passer) -> void:
	from.looks.swing()
	var n := Shapes.prop("cabbage")
	n.position = from.position + Vector3(0, 1.3, 0)
	add_child(n)
	var to := at() + nilbog.velocity * 0.25 - from.position
	to.y = 0.0
	_flying.append([n, to.normalized() * 7.5, to.length() + 0.4, "cabbage", to.length() + 0.4])
	game.sound.play("throw", 0.8)

func _things_fly(delta: float) -> void:
	for p in _throwers():
		p._wait -= delta
		if p._wait <= 0.0 and p.position.distance_to(at()) < 10.5:
			p._wait = 3.6
			_cabbage(p)
	for f: Array in _flying.duplicate():
		var n: Node3D = f[0]
		n.position += f[1] * delta
		f[2] -= (f[1] as Vector3).length() * delta
		n.rotation += Vector3(11, 7, 0) * delta
		var done: bool = f[2] <= 0.0
		if f[3] == "cabbage":
			var t := clampf(f[2] / f[4], 0.0, 1.0)
			n.position.y = 0.2 + 1.1 * t + 5.0 * t * (1.0 - t)
			if t < 0.3 and n.position.slide(Vector3.UP).distance_to(at()) < 0.6 and nilbog._dash <= 0.0:
				nilbog.hurt(2.0)
				game.pop("Cabbage!", nilbog.position, "a0d060")
				done = true
			if done:
				game.sound.play("splosh", 1.4)
				game.spray(HERE + n.position, Vector3.UP, Color("90b850"), 14, false)
		else:
			for p in people:
				if p.up() and p.mood == "throw" and n.position.slide(Vector3.UP).distance_to(p.position) < 0.7:
					p.hit((f[1] as Vector3).normalized())
					game.sound.play("hit", 1.2)
					game.pop("Ow!", HERE + p.position, "ffd090")
					done = true
					if p.mood == "down":   # that one is not hurt: he has had enough
						game.sound.play("voice1", 1.5)
					break
		if done:
			_flying.erase(f)
			n.queue_free()

func tools() -> Array:
	if part != 5 or traps.size() >= 2 or _rings.is_empty():
		return []
	var one := func(id: String) -> Dictionary: return {"id": id, "cost": 0, "pay": "scrap", "can": true, "on": id == chosen, "kind": "", "wall": false}
	return [["hold", [one.call("glue")] if traps.is_empty() else []], ["shove", [one.call("feathers")]]]

func choose(id: String) -> void:
	if not tools().is_empty() and id == ["glue", "feathers"][traps.size()]:
		chosen = id
		game.sound.play("pick")

## Keys and clicks, as far as they do anything here.
func key(event: InputEvent) -> void:
	if event.is_action_pressed("dash"):
		nilbog.dash()
	elif event.is_action_pressed("begin"):
		next()
	elif event.is_action_pressed("trap1"):
		choose("glue")
	elif event.is_action_pressed("trap2") or event.is_action_pressed("trap4"):
		choose("feathers")
	elif event.is_action_pressed("act"):
		if chosen != "":
			lay(game.aim_at() - HERE)
		elif not nilbog.active:
			next()

func lay(where: Vector3) -> void:
	var n := traps.size()
	if chosen == "" or n >= 2 or where.distance_to(SPOTS[n]) > 1.6:
		return
	var t := Shapes.prop(chosen)
	t.position = SPOTS[n] + Vector3(0, 0.1, 0)
	add_child(t)
	traps.append(t)
	chosen = ""
	game.sound.play("drop")

## On with it: the next line.
func next() -> void:
	if _speaks:
		game.sound.hush()
		_line = 0.0

func _speech(delta: float) -> void:
	_line -= delta
	if _speaks and _line <= 0.0 and not (game.sound.telling() and not hurry):
		_speaks = false
		game.ui.speech.text = ""
	if _speaks or _queue.is_empty():
		return
	var id: String = _queue.pop_front()
	var who: String = lines[id][0]
	var text: String = lines[id][1]
	_speaks = true
	_line = 0.03 if hurry else maxf(1.1, text.length() * (0.02 if ResourceLoader.exists("res://voices/road_%s.ogg" % id) else 0.07))
	if who == "henrietta":
		hen.talk(0.6 + text.length() * 0.05)
	game.sound.tell("road_" + id)
	game.ui.speech.text = text if who == "story" else "%s:  “%s”" % [{"nilbog": "Nilbog", "henrietta": "Henrietta", "king": "King Osbert"}.get(who, "The king's man"), text]
	game._talk_left = 999.0

# --- the camera ---

func _follow(delta: float) -> void:
	var cam: Camera3D = game.camera
	var goal := nilbog.position + Vector3(1.2, 7.4, 11.5) * float(game._zoom)
	var aim := nilbog.position + Vector3(1.2, 0.4, -0.6)
	if not _look.is_empty():
		goal = HERE + _look[0]
		aim = HERE + _look[1]
	var much := minf(1.0, delta * (2.2 if not _look.is_empty() else 4.0))
	_eye = _eye.lerp(goal, much)
	_aim = _aim.lerp(aim, much)
	cam.position = _eye
	cam.look_at(_aim)

func _jump() -> void:
	_eye = HERE + _look[0]
	_aim = HERE + _look[1]

## He stops and listens.
func _stage(stand: Vector3, watch: Vector3, shot: Array) -> void:
	nilbog.active = false
	nilbog.velocity = Vector3.ZERO
	nilbog.position = HERE + stand
	nilbog.facing = (watch - stand).slide(Vector3.UP).normalized()
	_look = shot

func _unstage() -> void:
	nilbog.active = true
	_look = []

func _fade(to: float, seconds: float) -> void:
	var t := _veil.create_tween()
	t.tween_property(_veil, "color:a", to, 0.05 if hurry else seconds)
	await until(func() -> bool: return not t.is_running())

# --- the screen ---

func _screen() -> void:
	for i in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.position.y = -99
		game.ui.add_child(b)
		game.ui.move_child(b, 0)
		_bars.append(b)
	_veil.color = Color(0, 0, 0, 1)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	game.ui.add_child(_veil)
	game.ui.move_child(_veil, 0)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_task.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_task.add_theme_stylebox_override("panel", game.ui._style("120c08c0", "8a6430", 12, 2))
	game.ui.add_child(_task)
	game.ui.move_child(_task, 0)
	_task.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_task.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_task.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_task.offset_bottom = -106
	_task.hide()

## What there is to do now, with the keys drawn as keys.
func task(keys: Array, text: String) -> void:
	for c in _task.get_children():
		_task.remove_child(c)
		c.queue_free()
	_task.visible = text != ""
	if text == "":
		return
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	_task.add_child(row)
	for group: Array in keys:
		for k: String in group:
			row.add_child(game.ui._key(k))
	var l := Label.new()
	l.text = ("   " if not keys.is_empty() else "") + text
	l.add_theme_font_size_override("font_size", 21)
	l.add_theme_color_override("font_color", Color("f0e2c0"))
	row.add_child(l)
	_task.reset_size()

## Gone, and everything as it was. Called once, whether he saw the end of it or not.
func leave() -> void:
	_gone = true
	for n: Node in _bars + [_veil, _task]:
		n.queue_free()
	_world().environment = _was
	game.ui.speech.text = ""
	game._talk_left = 0.0
	game.sound.hush()
	nilbog.active = false
	nilbog.doll.empty_hands(false)
	nilbog.doll.sackcloth(false)
	queue_free()

# --- who is there ---

func _add(p: Passer, where: Vector3) -> Passer:
	p.foe = nilbog
	p.position = where
	add_child(p)
	people.append(p)
	p.tree_exiting.connect(func() -> void: people.erase(p))
	return p

func _guard(where: Vector3) -> Passer:
	return _add(Passer.make("fighter"), where)

func _somebody(where: Vector3, tool := "none") -> Passer:
	return _add(Passer.make(["volunteer", "villager", "woman"][people.size() % 3], tool), where)

func _make_cart() -> Node3D:
	var n := Node3D.new()
	var c := Shapes.prop("cart")
	c.rotation.y = PI / 2   # its front is +z, and it goes along x
	n.add_child(c)
	var w: Node3D = c.find_child("moves", true, false)
	var axle := Node3D.new()
	axle.position.y = 0.45
	c.add_child(axle)
	w.owner = null
	w.reparent(axle, false)
	w.position.y = -0.45
	_wheels = [axle]
	for s: float in [-0.42, 0.42]:
		var g := Shapes.prop("goose")
		g.scale = Vector3.ONE * 1.5
		g.rotation.y = PI / 2
		g.position = Vector3(2.5, 0, s)
		n.add_child(g)
	var man := Passer.make("fighter")
	man.position = Vector3(0.85, 0.66, 0)
	man.looks.rotation.y = PI / 2
	man.set_process(false)
	n.add_child(man)
	add_child(n)
	return n

func _roll_cart(delta: float) -> void:
	if _cart == null:
		return
	_cart.position.x += 8.5 * delta
	_wheels[0].rotation.x += 8.5 / 0.45 * delta
	_cart.position.y = 0.03 * absf(sin(_cart.position.x * 3.0))
	_cart.rotation.z = 0.02 * sin(_cart.position.x * 2.3) + 0.16 * exp(-absf(_cart.position.x - BASKET.x) * 1.4)
	for g in [_cart.get_child(1), _cart.get_child(2)]:
		g.position.y = 0.12 * absf(sin(_cart.position.x * 2.0 + g.position.z * 5.0))
	if _cart.position.x > BASKET.x + 30.0:
		_cart.queue_free()
		_cart = null

func _basket() -> void:
	var b := Shapes.prop("basket")
	b.name = "basket"
	b.scale = Vector3.ONE * 1.35
	b.position = Vector3(BASKET.x - 1.0, 1.0, 0.9)
	add_child(b)
	var t := b.create_tween()
	t.tween_property(b, "position", BASKET + Vector3(0, 0.3, 0), 0.35)
	t.tween_property(b, "position", BASKET, 0.14)
	b.add_child(_shine())

func _helmet(where: Vector3, n: int) -> void:
	var h := Node3D.new()
	h.name = "helmet%d" % n
	h.position = where
	h.add_child(Shapes.part({"shape": "sphere", "size": [0.38, 0.4, 0.42], "at": [0, 0.17, 0], "color": "8c98a4"}))
	h.add_child(Shapes.part({"shape": "cylinder", "size": [0.5, 0.04, 0.54], "at": [0, 0.1, 0], "color": "70685e"}))
	h.add_child(Shapes.part({"shape": "box", "size": [0.05, 0.1, 0.4], "at": [0, 0.37, 0], "color": "b08a60"}))
	h.add_child(_shine())
	add_child(h)
	_take_when_near(h)

func _take_when_near(h: Node3D) -> void:
	await until(func() -> bool: return h.position.distance_to(at()) < 1.1)
	h.name = "had"
	game.sound.play("coin")
	game.pop("Finders keepers!", HERE + h.position, "f0e0a0")
	h.queue_free()

## She comes along: a little behind him, at her own pace, and never far.
func _walk_hen(delta: float) -> void:
	if not _hen_runs:
		return
	var to := nilbog.position - HERE - nilbog.facing * 1.0 + nilbog.facing.cross(Vector3.UP) * 0.6 - hen.position
	to.y = 0.0
	hen.walking = to.length() > 0.35
	if hen.walking:
		hen.position += to.normalized() * minf(to.length(), (3.0 + to.length() * 1.6) * delta)
		hen.rotation.y = lerp_angle(hen.rotation.y, atan2(to.x, to.z), minf(1.0, delta * 8.0))
	hen.position.y = 0.0

# --- the country ---

func height(x: float, z: float) -> float:
	var off := maxf(0.0, absf(z) - 4.2)
	var h := minf(off * 0.16, 1.1) * (0.6 + _noise.get_noise_2d(x, z)) + 0.05 * _noise.get_noise_2d(x * 4.0, z * 4.0)
	if z < -9.0:
		h += (-9.0 - z) * 0.42 * (0.7 + 0.8 * _noise.get_noise_2d(x * 0.35, 3.0))
	var hill := smoothstep(HOLE.x - 9.0, HOLE.x + 1.0, x) * smoothstep(-3.3, -6.4, z)
	h += hill * (4.6 + _noise.get_noise_2d(x * 2.0, z * 2.0) * 1.6)
	h += smoothstep(HOLE.x + 3.0, HOLE.x + 8.0, x) * (5.0 + _noise.get_noise_2d(x * 2.0, z * 2.0))
	var ditch := absf(x - BRIDGE + 0.5 * sin(z * 0.35))
	h -= 1.5 * smoothstep(3.3, 1.7, ditch) * (1.0 + maxf(h, 0.0) * 0.7)
	return h

func _ground() -> void:
	const STEP := 0.4
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/road.gdshader")
	mat.set_shader_parameter("dirt", preload("res://textures/brown_mud_dry-Diffuse.jpg"))
	mat.set_shader_parameter("dirt_normal", preload("res://textures/brown_mud_dry-nor_gl.jpg"))
	mat.set_shader_parameter("rock", preload("res://textures/rock_face_03-Diffuse.jpg"))
	const NZ := 80
	const WIDE := 29   # of one piece, in steps
	var x0 := LONG.x
	while x0 < LONG.y:
		var points := PackedVector3Array()
		var ups := PackedVector3Array()
		var order := PackedInt32Array()
		for j in NZ:
			for i in WIDE + 1:
				var x := x0 + i * STEP
				var z := -22.0 + j * STEP
				points.append(Vector3(x, height(x, z), z))
				ups.append(Vector3(height(x - 0.2, z) - height(x + 0.2, z), 0.4, height(x, z - 0.2) - height(x, z + 0.2)).normalized())
				if i < WIDE and j < NZ - 1:
					var n := j * (WIDE + 1) + i
					order.append_array([n, n + 1, n + WIDE + 1, n + 1, n + WIDE + 2, n + WIDE + 1])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = points
		arrays[Mesh.ARRAY_NORMAL] = ups
		arrays[Mesh.ARRAY_INDEX] = order
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = mat
		add_child(m)
		x0 += WIDE * STEP

func _world() -> WorldEnvironment:
	return game.house.find_children("*", "WorldEnvironment", true, false)[0]

func _air() -> void:
	_was = _world().environment
	_env = _was.duplicate()
	_env.ambient_light_color = Color("9aa4c0")
	_env.fog_enabled = true
	_env.fog_density = 0.012
	_env.fog_sky_affect = 0.0
	_world().environment = _env
	_sun.rotation = Vector3(-0.62, -0.75, 0)
	_sun.shadow_enabled = true
	_sun.directional_shadow_max_distance = 45.0
	add_child(_sun)
	_rain.amount = 420
	_rain.lifetime = 0.55
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_rain.emission_box_extents = Vector3(13, 0.5, 9)
	_rain.direction = Vector3(0.12, -1, 0)
	_rain.spread = 1.0
	_rain.initial_velocity_min = 15.0
	_rain.initial_velocity_max = 18.0
	_rain.mesh = BoxMesh.new()
	_rain.mesh.size = Vector3(0.012, 0.5, 0.012)
	var wet := StandardMaterial3D.new()
	wet.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wet.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wet.albedo_color = Color(0.7, 0.78, 0.95, 0.28)
	_rain.material_override = wet
	_rain.emitting = false
	add_child(_rain)

func _put(prop: String, where: Vector3, turn := 0.0, size := 1.0) -> Node3D:
	var n := Shapes.prop(prop)
	n.position = where
	n.rotation.y = turn
	n.scale = Vector3.ONE * size
	add_child(n)
	return n

func _country() -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = 5
	var blade := ArrayMesh.new()   # a tuft of grass: seven blades
	var points := PackedVector3Array()
	var ups := PackedVector3Array()
	for i in 7:
		var a := i * 2.4
		var foot := Vector3(cos(a), 0, sin(a)) * 0.07
		var side := Vector3(-sin(a), 0, cos(a)) * 0.022
		points.append_array([foot - side, foot + side, foot * 3.2 + Vector3(0, 0.3 + 0.05 * (i % 3), 0)])
		for k in 3:
			ups.append(Vector3.UP)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = ups
	blade.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var green := StandardMaterial3D.new()
	green.vertex_color_use_as_albedo = true
	green.cull_mode = BaseMaterial3D.CULL_DISABLED
	green.roughness = 1.0
	for stretch in 8:   # in pieces, so that only what is near is drawn
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_colors = true
		many.mesh = blade
		many.instance_count = 520
		for i in many.instance_count:
			var x := LONG.x + (stretch + luck.randf()) * (LONG.y - LONG.x) / 8.0
			var z := luck.randf_range(3.1, 9.0) * (1.0 if luck.randf() < 0.45 else -1.0) * (1.0 + 0.5 * luck.randf() * luck.randf())
			var bare := absf(x - BRIDGE) < 3.4 or x > HOLE.x - 5.0 and z < -3.0
			many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, luck.randf() * TAU) * Basis.from_scale(Vector3.ONE * (0.01 if bare else luck.randf_range(0.7, 1.6))), Vector3(x, height(x, z) - 0.02, z)))
			many.set_instance_color(i, Color("2c3612").lerp(Color("5a4a20"), luck.randf()))
		var g := MultiMeshInstance3D.new()
		g.multimesh = many
		g.material_override = green
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(g)
	var x := LONG.x + 3.0
	while x < HOLE.x - 6.0:
		var village := x > 38.0 and x < 68.0
		if not village and absf(x - BRIDGE) > 4.0:
			var z := luck.randf_range(-11.0, -6.6)
			_put("tree", Vector3(x, height(x, z) - 0.05, z), luck.randf() * TAU, luck.randf_range(0.85, 1.35))
		x += luck.randf_range(3.2, 6.5)
	for i in 34:   # and a second row, further up, in the haze
		var fx := luck.randf_range(LONG.x, HOLE.x - 8.0)
		var fz := luck.randf_range(-19.0, -12.0)
		_put("tree", Vector3(fx, height(fx, fz) - 0.1, fz), luck.randf() * TAU, luck.randf_range(1.1, 1.7))
	for s in [[-20.0, 24.0, -4.4], [66.0, 92.0, -4.1], [70.0, 90.0, 4.3], [-8.0, 14.0, 4.4]]:
		var fx: float = s[0]
		while fx < s[1]:
			if luck.randf() < 0.86:
				_put("fence", Vector3(fx, height(fx, s[2]) - 0.05, s[2]), luck.randf_range(-0.06, 0.06))
			fx += 2.0

func _letters(text: String, size: int, color: String) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.005
	l.outline_size = 0
	l.modulate = Color(color)
	l.double_sided = false
	l.shaded = true
	return l

func _village() -> void:
	var at_x := [42.5, 48.6, 54.8, 61.6]
	for i in at_x.size():
		var c := _put("cottage", Vector3(at_x[i], 0, -6.4 - 0.5 * (i % 2)), 0.05 * (i - 1.5), 1.0 + 0.06 * (i % 3))
		var paper := MeshInstance3D.new()
		paper.mesh = QuadMesh.new()
		paper.mesh.size = Vector2(0.56, 0.72)
		paper.material_override = StandardMaterial3D.new()
		paper.material_override.albedo_texture = preload("res://textures/parchment.png")
		paper.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		paper.position = Vector3(-0.1, 1.15, 1.66)
		c.add_child(paper)
		var l := _letters("LOST\none hen\n(blue)", 26, "2a1408")
		l.position = Vector3(0, 0.02, 0.01)
		paper.add_child(l)
		var light := OmniLight3D.new()
		light.light_color = Color("ffb050")
		light.omni_range = 4.0
		light.light_energy = 0.8
		light.position = Vector3(0, 1.4, 2.4)
		c.add_child(light)
	var sign_ := Shapes.part({"shape": "box", "size": [1.5, 0.42, 0.07], "at": [61.6, 2.62, -4.55], "color": "4a2e18"})
	add_child(sign_)
	var name_ := _letters("THE WET CROWN", 32, "f0c868")
	name_.position = Vector3(61.6, 2.62, -4.5)
	add_child(name_)
	var z := -3.2
	while z < 3.5:
		var p := _somebody(Vector3(CROWD + randf_range(-0.2, 0.2), 0, z), ["none", "pitchfork"][people.size() % 2])
		p.looks.rotation.y = PI / 2 + randf_range(-0.3, 0.3)
		p.nerve = 2
		z += 0.82
	var crier := _guard(Vector3(CROWD + 3.0, 0, -2.6))
	crier.looks.rotation.y = -PI / 2 + 0.5
	var pan := _put("pan0", PAN + Vector3(0, 0.1, -0.6), 0.3, 1.0)
	pan.rotation.x = -0.28
	pan.name = "pan"
	pan.add_child(_shine())
	_put("bucket", Vector3(64.6, 0, -3.4))

func _bridge() -> void:
	_put("bridge", Vector3(BRIDGE, 0.0, 0), 0.0, 1.06)
	var water := MeshInstance3D.new()
	water.mesh = PlaneMesh.new()
	water.mesh.size = Vector2(7, 34)
	water.position = Vector3(BRIDGE, -0.95, -5)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("1c2a2c")
	m.roughness = 0.08
	m.metallic_specular = 0.9
	water.material_override = m
	add_child(water)

func _hole() -> void:
	var dark := MeshInstance3D.new()
	dark.mesh = SphereMesh.new()
	dark.mesh.radius = 1.0
	dark.mesh.height = 2.0
	dark.scale = Vector3(1.25, 1.45, 0.9)
	dark.position = HOLE + Vector3(0, 0.55, -0.35)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color("050304")
	dark.material_override = black
	add_child(dark)
	var stone := StandardMaterial3D.new()
	stone.albedo_texture = preload("res://textures/rock_face_03-Diffuse.jpg")
	stone.albedo_color = Color("8c8072")
	stone.uv1_triplanar = true
	stone.uv1_scale = Vector3.ONE * 0.5
	var ball := SphereMesh.new()   # no two sides alike
	ball.radial_segments = 14
	ball.rings = 8
	var arrays := ball.get_mesh_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		points[i] = (points[i] * (1.0 + 0.9 * _noise.get_noise_3dv(points[i] * 9.0))).clamp(Vector3.ONE * -0.42, Vector3.ONE * 0.42)
	arrays[Mesh.ARRAY_VERTEX] = points
	var raw := ArrayMesh.new()
	raw.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var tool := SurfaceTool.new()
	tool.create_from(raw, 0)
	tool.generate_normals()
	var lump := tool.commit()
	for i in 13:   # an arch of stones round it
		var a := PI * i / 12.0
		var s := MeshInstance3D.new()
		s.mesh = lump
		s.scale = Vector3(1.05, 0.85, 0.95) * (0.85 + 0.35 * absf(sin(i * 2.7)))
		s.rotation = Vector3(i, i * 2.0, i * 0.7)
		s.position = HOLE + Vector3(cos(a) * 1.5, 0.2 + sin(a) * 1.85, 0.4 + 0.12 * sin(i * 4.0))
		s.material_override = stone
		add_child(s)
	var who := _put("bones", HOLE + Vector3(1.15, 0.12, 1.75), -0.35)
	who.rotation.x = -PI / 2 + 0.55
	var b := _put("board", HOLE + Vector3(-2.3, 0, 1.15), 0.22)
	b.name = "board"
	b.hide()
	var big := _letters("LOST & FOUND", 46, "f4e2b0")
	big.position = Vector3(0, 1.07, 0.105)
	b.add_child(big)
	var small := _letters("no returns", 26, "f4e2b0")
	small.name = "small"
	small.position = Vector3(0.1, 0.79, 0.105)
	small.hide()
	b.add_child(small)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffc080")
	lamp.omni_range = 7.0
	lamp.light_energy = 1.4
	lamp.position = HOLE + Vector3(-0.8, 2.4, 3.6)
	add_child(lamp)

func _palace() -> void:
	var floor_ := Shapes.part({"shape": "box", "size": [16, 0.2, 12], "at": [0, 0, 0], "color": "4a3038"})
	floor_.position = PALACE + Vector3(0, -0.1, 0)
	add_child(floor_)
	var back_ := Shapes.part({"shape": "box", "size": [16, 9, 0.3], "at": [0, 0, 0], "color": "3a2c34"})
	back_.position = PALACE + Vector3(0, 4.4, -2.6)
	add_child(back_)
	for x: float in [-3.4, -1.1, 1.3, 3.6]:
		var flag := Shapes.part({"shape": "box", "size": [0.9, 3.6, 0.05], "at": [0, 0, 0], "color": "7a1830"})
		flag.position = PALACE + Vector3(x, 2.5, -2.4)
		add_child(flag)
		var heart := _letters("♥", 120, "e0a830")
		heart.position = PALACE + Vector3(x, 2.4, -2.36)
		add_child(heart)
	_put("perch", PALACE + Vector3(-1.1, 0, 0.1))
	var king := Figure.new()
	add_child(king)
	king.build({"figure": "king", "height": 1.85, "tool": "sceptre", "king": true})
	king.position = PALACE + Vector3(0.35, 0, 0.2)
	king.rotation.y = -0.75
	var rags := Node3D.new()
	add_child(rags)
	king.take_off("robe", rags)
	king.take_off("pants", rags)
	rags.queue_free()
	var man := Passer.make("fighter")
	man.position = PALACE + Vector3(2.1, 0, 0.3)
	man.looks.rotation.y = -1.1
	add_child(man)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffb868")
	lamp.omni_range = 9.0
	lamp.light_energy = 2.6
	lamp.position = PALACE + Vector3(-1.5, 3.2, 3.2)
	add_child(lamp)

## Something to pick up shines a little.
func _shine() -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = "shine"
	l.light_color = Color("ffd070")
	l.omni_range = 1.7
	l.light_energy = 1.6
	l.position.y = 0.7
	return l

func _ring(where: Vector3) -> MeshInstance3D:
	var r := MeshInstance3D.new()
	r.mesh = TorusMesh.new()
	r.mesh.inner_radius = 0.5
	r.mesh.outer_radius = 0.58
	r.material_override = Shapes.material("60ff80", 1.2)
	r.position = where + Vector3(0, 0.16, 0)
	add_child(r)
	return r

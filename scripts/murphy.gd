class_name Murphy
extends Node
## The bot. She plays through the same doors a person does: place, swing, dash, walk.
## Start her with  -- --watch  or, in a browser,  ?watch

const ORDER := ["glue", "feathers", "spikes"]

var game: Node
var wins := 0
var nights := 0
var _plan: Array = []    # [kind, square], in the order she wants them
var _wait := 0.0
var _seen := ""

static func wanted() -> bool:
	if OS.has_feature("web"):
		return "watch" in str(JavaScriptBridge.eval("location.search"))
	return "--watch" in OS.get_cmdline_user_args()

func _new_plan() -> void:
	_plan.clear()
	var way: PackedVector3Array = game.house.path(game.house.at(game.house.door_cell), game.house.loot_at)
	var start := randi_range(6, 9)
	for i in ORDER.size():
		_plan.append([ORDER[i], game.house.cell(way[start + i])])
	for group in [start + 11, start + 20, start + 5]:
		for i in ORDER.size():
			if group + i < way.size() - 2:
				_plan.append([ORDER[i], game.house.cell(way[group + i])])

func _physics_process(delta: float) -> void:
	_wait -= delta
	if game.phase != _seen:
		_seen = game.phase
		_wait = {"title": 3.0, "card": 6.0, "prep": 1.5, "won": 9.0, "lost": 9.0}.get(_seen, 0.5)
		if _seen == "card":
			_new_plan()
		elif _seen in ["won", "lost"]:
			nights += 1
			wins += int(_seen == "won")
	if game.phase in ["prep", "raid"]:
		_walk()
	if _wait > 0.0:
		return
	match game.phase:
		"title", "won", "lost":
			game.start_night()
		"card":
			game.start_prep()
		"prep":
			_wait = 1.6
			if not _build():
				game.start_raid()
		"raid":
			_wait = 0.6
			_build()

func _build() -> bool:
	while not _plan.is_empty() and game.traps.has(_plan[0][1]):
		_plan.pop_front()
	if _plan.is_empty() or game.scrap < int(game.traps_data[_plan[0][0]].cost):
		return false
	var next: Array = _plan.pop_front()
	return game.place(next[0], next[1])

func _walk() -> void:
	var me: Nilbog = game.nilbog
	me.steer = Vector2.ZERO
	var goal: Vector3 = game.house.loot_at + Vector3(-1, 0, -3)
	var foe: Hero = null
	for h: Hero in game.heroes:
		# Thieves on their way out come first, then whoever is nearest.
		if h.state != "beaten" and (foe == null or h.loot > foe.loot or h.loot == foe.loot and me.position.distance_to(h.position) < me.position.distance_to(foe.position)):
			foe = h
	if foe and me.health > 9.0:
		goal = foe.position
		if me.position.distance_to(goal) < 1.35:
			me.facing = (goal - me.position).normalized()
			me.swing()
			return
	if me.position.distance_to(goal) < 0.6:
		return
	var way: PackedVector3Array = game.house.path(me.position, goal)
	var to: Vector3 = (way[1] if way.size() > 1 else goal) - me.position
	me.steer = Vector2(to.x, to.z).normalized()
	if foe and foe.loot > 0 and me.position.distance_to(goal) > 5.0:
		me.dash()

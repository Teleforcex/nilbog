class_name Forge
extends RefCounted
## The fire in the workshop: turns scrap into iron, iron into steel and steel into moonsilver, and makes better things out of them.

var game: Node
const MOST := 3             # so often one thing can be improved
const METALS := ["iron", "steel", "moonsilver"]
const WEAPONS := ["pan", "rocks"]

func _init(main: Node) -> void:
	game = main

func lit() -> bool:
	return game.run.rooms.has("workshop")

func level() -> int:
	return int(game.run.rooms.get("workshop", 0))

func has(metal: String, n: int) -> bool:
	return lit() and int(game.run[metal]) >= n

func _pay(metal: String, n: int) -> bool:
	if not has(metal, n):
		game.sound.play("bad", 1.4)
		return false
	game.run[metal] = int(game.run[metal]) - n
	return true

func _done() -> void:
	game.sound.play("clang", 0.9)
	game._dress()
	game._save()

# --- the metals ---

## Iron with the first workshop, steel with the second, moonsilver with the third.
func melts(metal: String) -> bool:
	return lit() and level() > METALS.find(metal)

## [out of what, how much of it] makes one.
func from(metal: String) -> Array:
	var d: Dictionary = game.tuning.smelt[metal]
	return [d.keys()[0], int(d.values()[0])]

func most(metal: String) -> int:
	var f := from(metal)
	return (game._purse() if f[0] == "scrap" else int(game.run[f[0]])) / f[1] if melts(metal) else 0

func smelt(metal: String, n := 1) -> bool:
	var f := from(metal)
	if n < 1 or n > most(metal):
		return false
	if f[0] == "scrap":
		game.run.scrap = game._purse() - n * f[1]
	else:
		game.run[f[0]] = int(game.run[f[0]]) - n * f[1]
	game.run[metal] = int(game.run[metal]) + n
	_done()
	return true

# --- the panaxe, and what he throws ---

func ranks_of(what: String) -> Array:
	return game.pans if what == "pan" else game.rocks

func next_of(what: String) -> Dictionary:
	var n: int = game.rank_of(what) + 1
	return ranks_of(what)[n] if n < ranks_of(what).size() else {}

## Straight to the next rank, whatever it still lacked in blows.
func beat(what: String) -> bool:   # the pan still waits for his hand: see open_pan
	var next := next_of(what)
	if next.is_empty() or not has(next.metal, int(next.price)) or not _pay(next.metal, int(next.price)):
		return false
	game.run.beaten[what] = game.rank_of(what) + 1
	_done()
	return true

# --- new armour ---

func _kinds(slot := "") -> Array:
	return game.gear.keys().filter(func(id: String) -> bool: return game.gear[id].from not in ["bone", "king"] and not game.gear[id].has("epic") and not game.gear[id].has("who") and id != "crown" and (slot == "" or game.gear[id].slot == slot))

func make_price(metal: String) -> int:
	return int(game.tuning.forge_make[metal])

func least(metal: String) -> int:
	return int(game.tuning.forge_least[metal])

## Never junk; the better the metal, the better the least of it.
func make(slot: String, metal: String) -> Dictionary:
	if _kinds(slot).is_empty() or not _pay(metal, make_price(metal)):
		return {}
	var r := maxi(least(metal), Items.roll(int(game.run.night), game.more("luck"), float(game.tuning.luck_each_night)))
	var it: Dictionary = game.own(_kinds(slot).pick_random(), r)
	_done()
	return it

# --- three into one ---

func three(r: int) -> Array:
	var can: Array = game.spare().filter(func(it: Dictionary) -> bool: return int(it.r) == r and game.gear[it.id].from not in ["bone", "king"] and it.id != "crown")
	can.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return game._score(a) + int(a.get("t", 0)) < game._score(b) + int(b.get("t", 0)))
	return can

## Three of a rarity become one of the next. What it will be is one of the three.
func blend(r: int) -> Dictionary:
	var of := three(r).slice(0, 3)
	if not lit() or of.size() < 3 or r + 1 >= Items.ranks.size():
		return {}
	for it: Dictionary in of:
		game.run.bag.erase(it)
	var best: int = of.reduce(func(t: int, it: Dictionary) -> int: return maxi(t, int(it.get("t", 0))), 0)
	var out: Dictionary = game.own(of.pick_random().id, r + 1)
	if best:
		out.t = best   # the work that went into one of them is not lost
	_done()
	return out

# --- better than it was ---

## [metal, how much]: what the thing is made of, more each time.
func temper_price(it: Dictionary) -> Array:
	var metal: String = METALS[0 if int(it.r) < 3 else 1 if int(it.r) < 5 else 2]
	return [metal, int(game.tuning.forge_temper[metal]) * (int(it.get("t", 0)) + 1)]

func can_temper(it: Dictionary) -> bool:
	return not it.is_empty() and int(it.get("t", 0)) < MOST

func temper(it: Dictionary) -> bool:
	var p := temper_price(it)
	if not can_temper(it) or not _pay(p[0], p[1]):
		return false
	it.t = int(it.get("t", 0)) + 1
	_done()
	return true

# --- the page ---

func open(back: Callable) -> void:
	game.ui.close()
	var page := Anvil.new()
	page.process_mode = Node.PROCESS_MODE_ALWAYS
	page.left.connect(func() -> void:
		page.queue_free()
		game.sound.play("pick")
		back.call())
	page.open(game)

static func named(it: Dictionary) -> String:
	return "%s%s (%s)" % [Items.all[it.id].name, " +%d" % int(it.t) if int(it.get("t", 0)) else "", Items.rank(it).to_lower()]

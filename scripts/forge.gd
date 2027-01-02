class_name Forge
extends RefCounted
## The fire in the workshop: turns scrap into metal, and makes better things out of it.

var game: Node
const MOST := 3             # so often one thing can be improved
const GRADES := ["iron", "steel", "moonsilver"]     # what the metal becomes under the hammer: a bigger workshop, a better grade

func _init(main: Node) -> void:
	game = main

func lit() -> bool:
	return game.run.rooms.has("workshop")

func level() -> int:
	return int(game.run.rooms.get("workshop", 0))

func has(n: int) -> bool:
	return lit() and int(game.run.metal) >= n

func _pay(n: int) -> bool:
	if not has(n):
		game.sound.play("bad", 1.4)
		return false
	game.run.metal = int(game.run.metal) - n
	return true

func _done() -> void:
	game.sound.play("clang", 0.9)
	game._dress()
	game._save()

# --- the metal ---

## Iron with the first workshop, steel with the second, moonsilver with the third.
func can_make(grade: String) -> bool:
	return lit() and level() > GRADES.find(grade)

func most() -> int:
	return game._purse() / int(game.tuning.smelt) if lit() else 0

func smelt(n := 1) -> bool:
	if n < 1 or n > most():
		return false
	game.run.scrap = game._purse() - n * int(game.tuning.smelt)
	game.run.metal = int(game.run.metal) + n
	_done()
	return true

# --- new armour ---

func _kinds(slot := "") -> Array:
	return game.gear.keys().filter(func(id: String) -> bool: return game.gear[id].from not in ["bone", "king"] and not game.gear[id].has("epic") and not game.gear[id].has("who") and id != "crown" and (slot == "" or game.gear[id].slot == slot))

func make_price(grade: String) -> int:
	return int(game.tuning.forge_make[grade])

func least(grade: String) -> int:
	return int(game.tuning.forge_least[grade])

## Never junk; the better the grade, the better the least of it.
func make(slot: String, grade: String) -> Dictionary:
	if _kinds(slot).is_empty() or not can_make(grade) or not _pay(make_price(grade)):
		return {}
	var r := maxi(least(grade), Items.roll(int(game.run.night), game.more("luck"), float(game.tuning.luck_each_night)))
	var it: Dictionary = game.own(_kinds(slot).pick_random(), r)
	_done()
	return it

# --- three into one ---

func three(r: int) -> Array:
	var can: Array = game.spare().filter(func(it: Dictionary) -> bool: return int(it.r) == r and not it.has("called") and game.gear[it.id].from not in ["bone", "king"] and it.id != "crown")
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

## How much metal: dearer for a better thing, and more each time.
func temper_price(it: Dictionary) -> int:
	var grade: String = GRADES[0 if int(it.r) < 3 else 1 if int(it.r) < 5 else 2]
	return int(game.tuning.forge_temper[grade]) * (int(it.get("t", 0)) + 1)

func can_temper(it: Dictionary) -> bool:
	return not it.is_empty() and int(it.get("t", 0)) < MOST

func temper(it: Dictionary) -> bool:
	if not can_temper(it) or not _pay(temper_price(it)):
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
	return "%s%s (%s)" % [Items.title(it), " +%d" % int(it.t) if int(it.get("t", 0)) else "", Items.rank(it).to_lower()]

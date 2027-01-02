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
func beat(what: String) -> bool:
	var next := next_of(what)
	if next.is_empty() or not has(next.metal, int(next.price)) or not _pay(next.metal, int(next.price)):
		return false
	game.run[what] = int(next.hits)
	_done()
	game.nilbog.doll.pan_look(game.pans[game.pan_rank()])
	return true

# --- new armour ---

func _kinds(slot := "") -> Array:
	return game.gear.keys().filter(func(id: String) -> bool: return game.gear[id].from not in ["bone", "king"] and not game.gear[id].has("epic") and id != "crown" and (slot == "" or game.gear[id].slot == slot))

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

# --- the cards ---

func _wealth() -> Array:
	return [game.ui.wealth([["scrap", game._purse()]] + METALS.map(func(m: String) -> Array: return [m, int(game.run[m])]))]

func open(back: Callable, news := "") -> void:
	var again := open.bind(back)
	var poor: Array = game.poor()
	var buttons := [["Melt metal\nscrap into iron, iron into steel, steel into moonsilver", _metals.bind(back)]]
	for what: String in WEAPONS:
		var next := next_of(what)
		if next.is_empty():
			buttons.append(["%s\ncannot get any better" % ranks_of(what)[-1].name, again, true])
			continue
		buttons.append(["%s: %d %s\n%s" % [next.name, int(next.price), next.metal, next.does], func() -> void:
			beat(what)
			open(back, "%s! Now %s." % [next.name, next.does]), not has(next.metal, int(next.price))])
	buttons.append_array([
		["Make armour\nthe better the metal, the better the thing", _makes.bind(back)],
		["Three into one\nthree of a rarity make one of the next", _blends.bind(back), range(Items.ranks.size() - 1).all(func(r: int) -> bool: return three(r).size() < 3)],
		["Improve what he wears\nup to +%d" % MOST, _wearing.bind(back), not game.worn.any(can_temper)],
		["Melt down junk and common\n%s" % game.melt_text(poor), func() -> void:
			game.melt_poor()
			game._save()
			again.call("Down to the last buckle."), poor.is_empty()],
		["Done", back]])
	game.ui.card("The Forge", news if news != "" else game.words.forge.pick_random(), buttons, false, _wealth())

func _metals(back: Callable) -> void:
	var buttons := []
	for m: String in METALS:
		var f := from(m)
		var many: int = most(m)
		if not melts(m):
			buttons.append(["%s\nwants a workshop lvl %d" % [m.capitalize(), METALS.find(m) + 1], func() -> void: pass, true])
			continue
		for n: int in ([1] if many < 2 else [1, many]):
			buttons.append(["%d %s\nfor %d %s" % [n, m, n * f[1], f[0]], func() -> void:
				smelt(m, n)
				_metals(back), many < 1])
	game.ui.card("Melt Metal", "%d scrap make an iron bar, %d iron a steel one, %d steel one of moonsilver." % METALS.map(func(m: String) -> int: return from(m)[1]), buttons + [["Back", open.bind(back)]], false, _wealth())

func _makes(back: Callable) -> void:
	var buttons := METALS.map(func(m: String) -> Array: return ["%s: %d bars\nat least %s" % [m.capitalize(), make_price(m), String(Items.ranks[least(m)].name).to_lower()], _slots.bind(back, m), not has(m, make_price(m))])
	game.ui.card("Make Armour", "Out of what?", buttons + [["Back", open.bind(back)]], false, _wealth())

func _slots(back: Callable, metal := "iron") -> void:
	var buttons := Items.SLOTS.keys().filter(func(s: String) -> bool: return not _kinds(s).is_empty()).map(func(s: String) -> Array: return [Items.SLOTS[s], func() -> void:
		var it := make(s, metal)
		open(back, "" if it.is_empty() else "New: %s." % named(it))])
	game.ui.card("Make Armour", "Where does it go? What comes out is a surprise, to Nilbog too.\nAt least %s." % String(Items.ranks[least(metal)].name).to_lower(), buttons + [["Back", _makes.bind(back)]], false, _wealth())

func _blends(back: Callable) -> void:
	var buttons := []
	for r in Items.ranks.size() - 1:
		var of := three(r)
		buttons.append(["%s: %d of 3\nmake one %s" % [Items.ranks[r].name, of.size(), String(Items.ranks[r + 1].name).to_lower()], func() -> void:
			var it := blend(r)
			open(back, "" if it.is_empty() else "Out comes: %s." % named(it)), of.size() < 3])
	game.ui.card("Three into One", "He takes the three worst that Nilbog is not wearing. What comes out is one of the three, only better.", buttons + [["Back", open.bind(back)]])

func _wearing(back: Callable, news := "") -> void:
	var buttons := []
	for it: Dictionary in game.worn:
		var p := temper_price(it)
		buttons.append(["%s\n%s" % [named(it), "%d %s" % [p[1], p[0]] if can_temper(it) else "as good as it gets"], func() -> void:
			temper(it)
			_wearing(back, "%s. It rings like a bell now." % named(it)), not can_temper(it) or not has(p[0], p[1])])
	game.ui.card("Improve", news if news != "" else "Each time everything it gives becomes %d%% stronger." % roundi(Items.TEMPER * 100), buttons + [["Back", open.bind(back)]], false, _wealth())

static func named(it: Dictionary) -> String:
	return "%s%s (%s)" % [Items.all[it.id].name, " +%d" % int(it.t) if int(it.get("t", 0)) else "", Items.rank(it).to_lower()]

class_name Forge
extends RefCounted
## The fire in the workshop: melts things, makes armour, beats three things into a better one, and improves what he has.

var game: Node
const MOST := 3             # so often one thing can be improved

func _init(main: Node) -> void:
	game = main

func lit() -> bool:
	return game.run.rooms.has("workshop")

func level() -> int:
	return int(game.run.rooms.get("workshop", 0))

func _cost(scrap: int, bones: int) -> String:
	return "%d scrap%s" % [scrap, ", %d bones" % bones if bones else ""]

func has(scrap: int, bones: int) -> bool:
	return lit() and game._purse() >= scrap and int(game.run.bones) >= bones

func _pay(scrap: int, bones: int) -> bool:
	if not has(scrap, bones):
		game.sound.play("bad", 1.4)
		return false
	game.run.scrap = game._purse() - scrap
	game.run.bones = int(game.run.bones) - bones
	return true

func _done() -> void:
	game.sound.play("clang", 0.9)
	game._dress()
	game._save()

# --- the panaxe ---

func pan_price() -> Array:
	return [int(game.tuning.forge_pan_scrap) * (1 + game.pan_rank()), 2]

func pan_left() -> bool:
	return game.pan_rank() + 1 < game.pans.size()

## As good as so many blows.
func beat_pan() -> bool:
	var p := pan_price()
	if not pan_left() or not _pay(p[0], p[1]):
		return false
	game.run.pan = int(game.run.pan) + int(game.tuning.forge_pan_hits)
	_done()
	game.nilbog.doll.pan_look(game.pans[game.pan_rank()])
	return true

# --- new armour ---

func _kinds(slot := "") -> Array:
	return game.gear.keys().filter(func(id: String) -> bool: return game.gear[id].from not in ["bone", "king"] and id != "crown" and (slot == "" or game.gear[id].slot == slot))

func make_price() -> Array:
	return [int(game.tuning.forge_make_scrap), int(game.tuning.forge_make_bones)]

## Never junk; the bigger the workshop, the better the least of it.
func make(slot: String) -> Dictionary:
	var p := make_price()
	if _kinds(slot).is_empty() or not _pay(p[0], p[1]):
		return {}
	var r := maxi(mini(level(), 3), Items.roll(int(game.run.night), game.more("luck"), float(game.tuning.luck_each_night)))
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

func temper_price(it: Dictionary) -> Array:
	var t := int(it.get("t", 0)) + 1
	return [int(game.tuning.forge_temper_scrap) * (int(it.r) + 1) * t, t]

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

func _purse() -> String:
	return "Scrap: %d      Bones: %d" % [game._purse(), int(game.run.bones)]

func open(back: Callable, news := "") -> void:
	var again := open.bind(back)
	var pan := pan_price()
	var poor: Array = game.poor()
	var worth: int = poor.reduce(func(sum: int, it: Dictionary) -> int: return sum + Items.melts_for(it), 0)
	var buttons := [
		["Make armour\n%s" % _cost(make_price()[0], make_price()[1]), _slots.bind(back), not has(make_price()[0], make_price()[1])],
		["Three into one\nthree of a rarity make one of the next", _blends.bind(back), range(Items.ranks.size() - 1).all(func(r: int) -> bool: return three(r).size() < 3)],
		["Improve what he wears\nup to +%d" % MOST, _wearing.bind(back), not game.worn.any(can_temper)],
		["Beat the panaxe\nas good as %d blows: %s" % [int(game.tuning.forge_pan_hits), _cost(pan[0], pan[1])] if pan_left() else "The panaxe\ncannot get any better", func() -> void:
			beat_pan()
			open(back, "%s, %d blows old." % [game.pans[game.pan_rank()].name, int(game.run.pan)]), not pan_left() or not has(pan[0], pan[1])],
		["Melt junk and common\n+%d scrap" % worth, func() -> void:
			game.melt_poor()
			game._save()
			again.call("Down to the last buckle."), poor.is_empty()],
		["Done", back]]
	game.ui.card("The Forge", "%s\n\n%s" % [news if news != "" else game.words.forge.pick_random(), _purse()], buttons, false, [game._mirror()])

func _slots(back: Callable) -> void:
	var buttons := Items.SLOTS.keys().filter(func(s: String) -> bool: return not _kinds(s).is_empty()).map(func(s: String) -> Array: return [Items.SLOTS[s], func() -> void:
		var it := make(s)
		open(back, "" if it.is_empty() else "New: %s." % named(it))])
	game.ui.card("Make Armour", "Where does it go? What comes out is a surprise, to Nilbog too.\nAt least %s.\n\n%s" % [String(Items.ranks[mini(level(), 3)].name).to_lower(), _purse()], buttons + [["Back", open.bind(back)]])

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
		buttons.append(["%s\n%s" % [named(it), _cost(p[0], p[1]) if can_temper(it) else "as good as it gets"], func() -> void:
			temper(it)
			_wearing(back, "%s. It rings like a bell now." % named(it)), not can_temper(it) or not has(p[0], p[1])])
	game.ui.card("Improve", "%s\n\n%s" % [news if news != "" else "Each time everything it gives becomes %d%% stronger." % roundi(Items.TEMPER * 100), _purse()], buttons + [["Back", open.bind(back)]])

static func named(it: Dictionary) -> String:
	return "%s%s (%s)" % [Items.all[it.id].name, " +%d" % int(it.t) if int(it.get("t", 0)) else "", Items.rank(it).to_lower()]

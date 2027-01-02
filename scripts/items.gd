class_name Items
extends RefCounted
## What he wears: an item is {"n": its number, "id": what it is, "r": how rare, "plus": what else it does}.

static var all: Dictionary = _read("gear")
static var ranks: Array = _read("rarity")
static var sets: Dictionary = _read("sets")
static var extras: Dictionary = _read("extras")
static var _text: Dictionary = _read("words").gives

const SLOTS := {"head": "Head", "face": "Face", "neck": "Neck", "body": "Body", "back": "Back", "hands": "Hands", "ring": "Ring", "feet": "Feet", "boxers": "Boxers"}
const PARTS := ["dash", "rock_haste", "rock_damage", "pan_damage", "hex", "trap_damage", "cheaper", "cloud", "cloud_rest", "luck", "minion_power", "reset", "chain", "bruise"]   # shown as a percentage

const TEMPER := 0.12        # so much stronger for each time in the forge

static func _read(what: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % what))

static func make(n: int, id: String, r: int) -> Dictionary:
	var plus := {}
	var can: Array = extras.keys().filter(func(k: String) -> bool: return not all[id].gives.has(k))
	can.shuffle()
	for k: String in can.slice(0, int(ranks[r].extras) if all[id].from != "bone" else 0):
		plus[k] = snappedf(float(extras[k]) * float(ranks[r].strength) * randf_range(0.8, 1.2), 1.0 if extras[k] >= 1.0 else 0.01)
	return {"n": n, "id": id, "r": r, "plus": plus}

## How rare this one will be: later nights and good luck push it up.
static func roll(night: int, luck: float, each_night: float) -> int:
	var tilt := (1.0 + each_night * night) * (1.0 + luck)
	var odds := []
	var sum := 0.0
	for i in ranks.size():
		odds.append(float(ranks[i].weight) * pow(tilt, i - 1))
		sum += odds[-1]
	var x := randf() * sum
	for i in odds.size():
		x -= odds[i]
		if x < 0.0:
			return i
	return 1

static func slot(it: Dictionary) -> String:
	return all[it.id].slot

## What he calls it, or else what it is.
static func title(it: Dictionary) -> String:
	return "\"%s\"" % it.called if it.get("called", "") != "" else String(all[it.id].name)

static func color(it: Dictionary) -> Color:
	return Color("e8dcc0") if all[it.id].from == "bone" else Color(ranks[int(it.r)].color)

static func rank(it: Dictionary) -> String:
	return "Bone relic" if all[it.id].from == "bone" else ranks[int(it.r)].name

static func gives(it: Dictionary) -> Dictionary:
	var out := {}
	for k: String in all[it.id].gives:
		out[k] = snappedf(float(all[it.id].gives[k]) * float(ranks[int(it.r)].strength), 0.01)
	_add(out, it.plus)
	if int(it.r) == ranks.size() - 1:
		_add(out, power(it))
	if int(it.get("t", 0)):
		for k: String in out:
			if k != "revive":
				out[k] = snappedf(out[k] * (1.0 + TEMPER * int(it.t)), 0.01)
	return out

static func power(it: Dictionary) -> Dictionary:
	return all[it.id].power if all[it.id].has("power") else sets[all[it.id].set].power if all[it.id].has("set") else {"chain": 0.5}

static func _add(to: Dictionary, what: Dictionary) -> void:
	for k: String in what:
		to[k] = float(to.get(k, 0.0)) + float(what[k])

## Set -> how many pieces of it are worn.
static func count(worn: Array) -> Dictionary:
	var n := {}
	for it: Dictionary in worn:
		if all[it.id].has("set"):
			n[all[it.id].set] = int(n.get(all[it.id].set, 0)) + 1
	return n

## Everything together, sets and all.
static func total(worn: Array) -> Dictionary:
	var out := {}
	for it: Dictionary in worn:
		_add(out, gives(it))
	var n := count(worn)
	for s: String in n:
		for need: String in sets[s].at:
			if n[s] >= int(need):
				_add(out, sets[s].at[need])
	return out

static func line(k: String, n: float) -> String:
	if k in ["revive", "slip"]:
		return _text[k]
	return "%s%s %s" % ["+" if n >= 0.0 else "-", "%d%%" % roundi(absf(n) * 100) if k in PARTS else str(snappedf(absf(n), 0.01)).trim_suffix(".0"), _text[k]]

static func lines(what: Dictionary) -> Array:
	return what.keys().filter(func(k: String) -> bool: return absf(what[k]) > 0.004).map(func(k: String) -> String: return line(k, what[k]))

static func melts_for(it: Dictionary) -> int:
	return 0 if all[it.id].from == "bone" else int(ranks[int(it.r)].melt)

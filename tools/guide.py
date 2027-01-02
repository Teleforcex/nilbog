#!/usr/bin/env python3
"""Writes the guide page, guide/index.html, out of the game's own data. Nothing on it is typed in twice.

    python3 tools/guide.py            write the page
    python3 tools/guide.py --check    exit 1 when the page no longer matches the data
    --root <folder>                   another copy of the project

The pictures come from tests/guide_pictures.gd; what has none yet is shown without.
What a field means is explained here, from reading scripts/. A field nobody knows is left out.
"""
import argparse
import base64
import json
import re
import shutil
import sys
from html import escape
from pathlib import Path

NEEDED = ["traps", "recipes", "heroes", "levels", "nights", "undead", "market", "rooms", "paths", "stats",
          "pans", "rocks", "gear", "rarity", "sets", "extras", "tuning", "words", "damage", "trips", "face", "spells", "ways", "how", "kin"]
# What words.json has no name for yet
MORE_WORDS = {"mushrooms": "mushrooms after a night won", "ant_speed": "ant speed", "slow_seconds": "seconds that slowing lasts",
              "pan_morale": "pan damage to nerve", "menders": "mender"}
# Shown as a percentage: items.gd has the list, these are missing there
MORE_PARTS = {"pan_morale"}
COUNTED = ("cousins", "ants", "menders", "grubs", "kobolds")   # words.json names one of them
HIRED = COUNTED + ("spiders", "trolls")   # the card itself says so
BONE_RANK = 4   # main.gd hands out the bone armour at this rarity

# What each action of _keys() does. An action that is not here is shown by its own name.
ACTIONS = {
    "forward": "Walk up the screen", "back": "Walk down the screen", "left": "Walk left", "right": "Walk right",
    "dash": "Roll, right through a crowd. Nothing hurts him while he does", "begin": "Let them in early", "pause": "Pause",
    "accept": "Press the button that is lit on a card", "trap#": "Take a trap in hand: Hold, Hurt, Shoot, Shove or Brew. Again: the next of its kind", "trap_spores": "Take healing spores in hand",
    "cloud": "Stink cloud (Magic 1)",
    "raise": "Raise a bone minion (Magic 5)", "things": "What he wears, and the bag", "sheet": "Who he is: levels, skills, stats, his things, helpers", "next_song": "The next piece of music", "turn_trap": "Turn a long trap the other way",
    "tester": "The page for play testing. It asks for a word, and has a save of its own: your real game stays as it is",
    "next_trap": "Next trap", "turn_left": "Turn the camera left", "turn_right": "Turn the camera right", "chart": "The small map, on or off", "zoom_in": "Closer",
    "zoom_out": "Further away", "zoom_step": "Closer or further, in steps", "trap_menu": "Open the menu of a trap; give back a patch of spores",
    "act": "Lay the trap in hand (hold to lay a row), or click a trap for its menu", "cancel": "Put back what is in hand"}


class Problem(Exception):
    pass


# --- small things ---

def first_up(text):
    """A capital in front, and the names further on keep theirs."""
    return text[:1].upper() + text[1:]


def num(n):
    """1.0 is 1, 0.30000001 is 0.3."""
    n = round(float(n), 2)
    return str(int(n)) if n == int(n) else str(n)


def pct(n):
    return num(round(float(n) * 100, 1)) + "%"


def count(n, one, many=None):
    return "%s %s" % (num(n), one if float(n) == 1 else many or one + "s")


def human(key):
    return str(key).replace("_", " ")


def name_of(d, key):
    return str(d.get("name") or human(key).capitalize())


def spans(numbers):
    """1, 2, 3, 5 is "1 to 3, 5"."""
    runs = []
    for n in sorted(set(numbers)):
        if runs and n == runs[-1][1] + 1:
            runs[-1][1] = n
        else:
            runs.append([n, n])
    return ", ".join(str(a) if a == b else "%d, %d" % (a, b) if b == a + 1 else "%d to %d" % (a, b) for a, b in runs)


class Tuning(dict):
    """Sentences about numbers that are gone leave with them."""
    def say(self, *lines):
        out = []
        for line in lines:
            try:
                out.append(line.format_map(self))
            except (KeyError, ValueError, IndexError):
                pass
        return out


class Guide:
    def __init__(self, root):
        self.root = root
        self.copies = {}   # guide/pictures/... -> where it comes from
        self.sections = []
        self.counts = {}
        for what in NEEDED:
            path = root / "data" / (what + ".json")
            try:
                got = json.loads(path.read_text(encoding="utf-8"))
            except FileNotFoundError:
                raise Problem("data/%s.json is missing" % what) from None
            except ValueError as e:
                raise Problem("data/%s.json cannot be read: %s" % (what, e)) from None
            if not got:
                raise Problem("data/%s.json is empty" % what)
            setattr(self, what, got)
        for what in ("traps", "recipes", "heroes", "levels", "undead", "market", "rooms", "paths", "stats", "gear", "sets"):
            setattr(self, what, {k: v for k, v in getattr(self, what).items() if isinstance(v, dict)})
        self.tuning = Tuning(self.tuning)
        blows = root / "data" / "attacks.json"   # who hits how: may not be there
        self.blows = json.loads(blows.read_text(encoding="utf-8")).get("heroes", {}) if blows.exists() else {}
        self.main = self._script("main")
        names_ = re.search(r"const NAMES := (\{.*?\})", self._script("hero"))   # the colour of the name over his head
        self.tints = json.loads(names_.group(1)) if names_ else {}
        names = dict(MORE_WORDS)
        names.update(self.words.get("gives", {}))
        self.names = names
        found = re.search(r"const PARTS := \[(.*?)\]", self._script("items"), re.S)
        self.parts = MORE_PARTS | set(re.findall(r'"(\w+)"', found.group(1)) if found else [])

    def _script(self, name):
        path = self.root / "scripts" / (name + ".gd")
        return path.read_text(encoding="utf-8") if path.exists() else ""

    # --- pieces of page ---

    def line(self, key, n):
        """A bonus in words, the way the bag says it."""
        if key == "workshop":
            return "+%s scrap every %s seconds" % (num(n), num(self.tuning.get("workshop_every", 7)))
        word = self.names.get(key, human(key))
        if key == "chain" and "chain_most" in self.tuning:   # it lifts the ceiling, and nothing else
            return "trap chains can reach ×%s, not ×%s" % (num(self.tuning["chain_most"] + n), num(self.tuning["chain_most"]))
        if key == "revive":
            return word
        much = pct(abs(n)) if key in self.parts else num(abs(n))
        if key in COUNTED and abs(n) != 1:
            word += "s"
        return "%s%s %s" % ("+" if n >= 0 else "-", much, word)

    def lines(self, gives):
        return [self.line(k, v) for k, v in gives.items() if isinstance(v, (int, float)) and v] if isinstance(gives, dict) else []

    def picture(self, name, label="", kind=""):
        path = self.root / "guide" / "pictures" / (name + ".png")
        if not path.exists() and name not in self.copies:
            return '<span class="pic none %s" aria-hidden="true">?</span>' % kind
        return '<span class="pic %s"><img src="pictures/%s.png" alt="%s" loading="lazy" width="256" height="256"></span>' % (kind, escape(name), escape(label))

    def copy(self, name, source):
        if (self.root / source).exists():
            self.copies[name] = self.root / source

    def card(self, section, key, title, sub="", pic="", facts=(), body=(), quote="", color="", chips=(), kind=""):
        out = ['<article class="card %s" id="%s-%s"%s>' % (kind, section, escape(str(key)), ' style="--mark:%s"' % color if color else "")]
        out.append('<header>%s<div><h3>%s</h3>%s%s</div></header>' % (
            pic, escape(title), '<p class="sub">%s</p>' % escape(sub) if sub else "",
            '<p class="chips">%s</p>' % "".join("<span>%s</span>" % escape(c) for c in chips) if chips else ""))
        facts = [f for f in facts if f and f[1] not in ("", None)]
        if facts:
            out.append("<dl>%s</dl>" % "".join("<div><dt>%s</dt><dd>%s</dd></div>" % (escape(k), escape(str(v))) for k, v in facts))
        for b in body:
            if isinstance(b, (list, tuple)):
                if b:
                    out.append("<ul>%s</ul>" % "".join("<li>%s</li>" % self._raw(x) for x in b))
            elif b:
                out.append(b.html if isinstance(b, Html) and b.html.startswith(("<table", "<ul")) else "<p>%s</p>" % self._raw(b))
        if quote:
            out.append('<p class="tip">%s</p>' % escape(quote))
        out.append("</article>")
        return "".join(out)

    @staticmethod
    def _raw(text):
        return text.html if isinstance(text, Html) else escape(str(text))

    def section(self, key, title, intro, *groups):
        """groups: plain html, or a list of cards."""
        n = sum(len(g) for g in groups if isinstance(g, list))
        self.counts[title] = n
        out = ['<section id="%s"><h2>%s</h2>' % (key, escape(title))]
        out += ["<p class=\"intro\">%s</p>" % escape(p) for p in intro]
        for g in groups:
            if isinstance(g, list):
                out.append('<div class="cards">\n%s\n</div>' % "\n".join(g))
            else:
                out.append(g)
        self.sections.append((key, title, "\n".join(out) + "\n</section>"))

    def link(self, section, key, text):
        return Html('<a href="#%s-%s">%s</a>' % (section, escape(key), escape(text)))

    def links(self, before, section, pairs):
        return Html(escape(before) + ", ".join(self.link(section, k, t).html for k, t in pairs)) if pairs else ""

    # --- how to play ---

    def page_how(self):
        cards = []
        live = set(re.findall(r"KEY_(\w)\b", self.main))   # a letter that does nothing any more is not shown
        for i, d in enumerate(self.how):
            rows = "".join("<li>%s</li>" % (" ".join("<kbd>%s</kbd>" % escape(k) if k != "-" else "to" for k in keys if len(k) > 1 or k == "-" or k in live) + (" " if keys else "") + escape(first_up(text) if not keys else text)) for keys, text in d["lines"])
            cards.append(self.card("how", i + 1, re.sub(r"^(\d+) +", r"\1. ", d["name"]), body=[Html("<ul class=\"how\">%s</ul>" % rows)]))
        intro = ["Heroes want the hoard. Make them trip, again and again.",
                 "A new game begins on the road, with Finders Keepers: how Nilbog found Henrietta, the boxers and the pan. It teaches the keys one by one. Esc skips it.",
                 "There are %d nights. First you lay traps, then the heroes come, and in between Nilbog digs rooms, learns, and hires helpers." % len(self.nights),
                 "The night is lost when the whole hoard is out of the door, or when somebody carries Henrietta out. On the last one also when the king walks out unbeaten. Then you can try it again."]
        self.section("how", "How to play", intro, cards)

    # --- traps ---

    def trap_does(self, d):
        t = self.tuning
        out = []
        if "near" in d:
            out.append("Cannot hit anything closer than %s squares." % num(d["near"]))
        if d.get("through"):
            out.append("Goes through everybody in its way.")
        if d.get("lob"):
            out.append("Throws right over the walls.")
        if "lure" in d and "fuse" in d:
            out.append("Everybody within %s squares stops to look. It goes off %s seconds later." % (num(d["lure"]), num(d["fuse"])))
        if "area" in d:
            out.append("Hits everybody within %s squares of where it goes off." % num(d["area"]))
        if "slow" in d:
            out.append("Slows them to %s of their speed for %s." % (pct(d["slow"]), count(d.get("slow_seconds", 0), "second")))
        if "hold" in d:
            out.append("Holds one hero for %s. He counts as stuck." % count(d["hold"], "second"))
        if "stun" in d:
            out.append("Stuns for %s." % count(d["stun"], "second"))
        if "shove" in d:
            out.append("Knocks them back %s, the way they came." % count(d["shove"], "square"))
        if isinstance(d.get("sting"), dict):
            s = d["sting"]
            out.append("Goes on hurting: %s health a second for %s." % (num(s.get("rate", 0)), count(s.get("seconds", 0), "second")))
        if isinstance(d.get("cloud"), dict):
            c = d["cloud"]
            out.append("Leaves %s, %s squares to each side, for %s: %s health a second." % (
                "a fire" if c.get("fire") else "a poison cloud", num(c.get("size", 0)), count(c.get("seconds", 0), "second"), num(c.get("rate", 0))))
            if c.get("fire") and "boom_damage" in t:
                out.append("Fire sets off every poison or stink cloud it touches: %s health and %s nerve to all near it." % (num(t["boom_damage"]), num(t.get("boom_morale", 0))))
        if "stuck_morale" in d:
            out.append("On a hero who is slowed or stuck it takes %s nerve instead of %s." % (num(d["stuck_morale"]), num(d.get("morale", 0))))
        if "sturdy" in d:
            big = [name_of(h, k) for k, h in self.heroes.items() if h.get("sturdy")]
            out.append("Hurts %s %s times as much." % ("the big ones (%s)" % ", ".join(big) if big else "the big ones", num(d["sturdy"])))
        if d.get("small"):
            out.append("Too small to earn scrap or learning in a chain. It still counts for the chain.")
        return out

    def page_traps(self):
        cards = []
        for k, d in self.traps.items():
            wall, far = "wall" in d, "range" in d
            where = "Wall" if wall else "Floor"
            cost = count(d["bones"], "bone") if "bones" in d else "%s scrap" % num(d.get("cost", 0))
            cards.append(self.card(
                "trap", k, name_of(d, k), cost, self.picture("trap-" + k, name_of(d, k)),
                [("Reach", "%s squares" % num(d["range"]) if far else "underfoot"), ("Health", num(d.get("damage", 0))), ("Nerve", num(d.get("morale", 0))),
                 ("Ready again", "%s s" % num(d["reset"]) if "reset" in d else "")],
                [self.trap_does(d)], d.get("tip", ""), chips=[where, "From the %s" % self.rooms[d["room"]]["name"].lower() if "room" in d else "From night %s" % num(d.get("night", 1))] + ([self.damage[d["kind"]]["name"]] if "kind" in d else []), kind="wall" if wall else "floor"))
        t = self.tuning
        intro = ["A hero has two bars: red is health, blue is nerve. Empty either one and he leaves. His trousers stay."]
        intro += t.say("Different traps soon after each other make a chain. Within {chain_seconds:g} seconds every further kind adds %s to the harm, up to {chain_most:g} times as much." % pct(t.get("chain_step", 0)))
        intro += ["The numbers are those the game shows on the trap bar. In the house it is more: rooms, skills and chains come on top."]
        intro += ["Taking a trap away pays back all it cost. Moving one is free. Rogues unhook traps: walk up to one and Nilbog sets it again."]
        if "repair" in t:
            intro += ["A broken trap has to be mended, for %s of its price." % pct(t["repair"])]
        self.section("traps", "Traps", intro, cards)

    def page_recipes(self):
        cards = []
        for k, r in self.recipes.items():
            pair = [p for p in k.split("+")]
            names = [name_of(self.traps.get(p, {}), p) for p in pair]
            pics = '<span class="pair">%s</span>' % "<b>+</b>".join(self.picture("trap-" + p, n, "small") for p, n in zip(pair, names, strict=False))
            night = max([self.traps.get(p, {}).get("night", 1) for p in pair])
            more = float(r.get("boost", 1)) - 1
            cards.append(self.card("combo", k.replace("+", "-"), name_of(r, k), "", pics, [("All hurt", "+%s" % pct(more)), ("From night", num(night))],
                                   [Html(" + ".join(self.link("trap", p, n).html for p, n in zip(pair, names, strict=False)))], "“%s”" % r["says"] if r.get("says") else "", kind="combo"))
        intro = ["Lay one trap on top of another and both go off together, for the price of both. A third one fits as well. Floor goes with floor, wall with wall. Two of the same don't mix, and the big ones and the false gold stand alone.",
                 "Any two or three that fit will do. These have a name, and hurt more than the parts of them would."]
        intro += self.tuning.say("The first time he makes one, Nilbog learns something ({recipe_xp:g} points).")
        self.section("combos", "Trap combinations", intro, cards)

    def page_upgrades(self):
        t, trap, work = self.tuning, self._script("trap"), self.rooms["workshop"]
        at = {k: int(re.search(r"const %s := (\d+)" % k, trap)[1]) for k in ("HIDDEN", "DOUBLE", "SELF")}
        cards = [self.card("upgrade", "workshop", "Workshop", body=[
                    "Every level: %s more harm from every trap, and ready again %s sooner." % (pct(t["work_harm"]), pct(t["work_quick"])),
                    "You see it: iron corners first, then bronze, steel and brass, studs, and a cog that turns while the trap is being set again."]
                    + ["Level %s, %s: %s." % (k, p[0], p[1]) for k, p in work["perks"].items()]),
                 self.card("upgrade", "magic", "His magic", body=[
                    "Every point: %s more harm from every trap." % pct(self.paths["hex"]["gives"]["trap_damage"]),
                    "%d points: violet signs round every trap. Half of the heroes who would have walked round it overlook it, and rogues unhook it half as often." % at["HIDDEN"],
                    "%d points: blue signs. It counts as two traps in a chain." % at["DOUBLE"],
                    "%d points: golden signs. Unhooked, it sets itself again." % at["SELF"]])]
        self.section("upgrades", "Better traps", ["Nobody buys improvements for one trap. A better workshop and more magic make all of them better at once, and one can see it on every trap."], cards)

    # --- enemies ---

    def comings(self):
        """hero -> night -> levels, and night -> hero -> how many."""
        who, when = {}, []
        for i, n in enumerate(self.nights, 1):
            tally = {}
            f = n.get("featured", {})
            every = [h for p in n.get("parties", []) for h in p] + ([[f["class"], f.get("level", "")]] if "class" in f else [])
            for h in every:
                who.setdefault(h[0], {}).setdefault(i, set()).add(h[1])
                tally[h[0]] = tally.get(h[0], 0) + 1
            when.append(tally)
        return who, when

    def minds(self, d):
        """What kind of damage somebody does, and which kinds do more or less to him."""
        def pics(kinds):
            return ", ".join(('<img class="kind" src="pictures/kind-%s.png" alt="" width="18" height="18"> ' % k if k != "plain" else "") + escape(self.damage[k]["name"].lower()) for k in kinds)

        r, rows = d.get("resist", {}), []
        own = d.get("bolts") or ([d["kind"]] if "kind" in d else [])
        for label, kinds in (
            ("Hurts with", own),
            ("Weak to", [k for k, v in r.items() if v > 1]),
            ("Resists", [k for k, v in r.items() if 0 < v < 1]),
            ("Does not mind", [k for k, v in r.items() if v == 0]),
        ):
            if kinds:
                rows.append("<tr><th>%s</th><td>%s</td></tr>" % (label, pics(kinds)))
        return Html('<table class="grow"><tbody>%s</tbody></table>' % "".join(rows)) if rows else ""

    def hero_is(self, d):
        t, out = self.tuning, []
        if d.get("king"):
            out.append("Has no nerve to lose. What would scare another man takes half as much health from him.")
        if d.get("melee"):
            play = self.blows.get(d.get("beast", d.get("figure")), [])
            row = "%s blows in a row%s" % (num(len(play)), ", the last the hardest" if play[-1][3] > max(b[3] for b in play[:-1]) else "") if len(play) > 1 else "One blow at a time"
            far = ", with a reach of %s squares" % num(max(b[4] for b in play)) if play else ""
            out.append("%s%s. You can see each one coming: step away%s." % (row, far, ". Hitting him first does not stop him" if d.get("king") else ", or hit him first"))
        if "cast" in d:
            what = {"arrow": "Shoots arrows", "quarrel": "Shoots bolts from a crossbow", "axe": "Throws axes", "knife": "Throws knives", "bomb": "Tosses bombs"}.get(d.get("looks"), "Throws spells")
            how = "A ring on the floor shows how far one reaches: get out of it. Bombs hurt his friends too, and unhook traps." if d.get("looks") == "bomb" else "They fly straight, so step aside."
            out.append("%s at Nilbog from up to %s squares, every %s seconds. %s" % (what, num(d.get("reach", 0)), num(d["cast"]), how))
        if d.get("explodes"):
            out.append("Set him alight and the rest of his bag goes off, among his friends.")
        if "leaves" in d:
            out.append("%s of them let go of something to wear, never worse than uncommon." % pct(d["leaves"]))
        if "calls" in d:
            c = d["calls"]
            out.append("Calls up to %s at a time: %s. Beat him, and they go as well." % (num(c["most"]), " or ".join(name_of(self.heroes.get(k, {}), k).lower() for k in c["what"])))
        if d.get("hunts"):
            out.append("Does not care for the hoard. Wanders about until it sees Nilbog, and goes home in the end.")
        if "zap" in d:
            able = [human(k) for k, lv in self.levels.items() if "cape" in lv]
            out.append("Breaks a trap within 3 squares every %s seconds%s." % (num(d["zap"]), ", if he is %s" % " or ".join(("an " if a[0] in "aeiou" else "a ") + a for a in able) if able else ""))
        if "disarm" in d:
            low, high = [pct(min(1, d["disarm"] * f(float(lv.get("skill", 1)) for lv in self.levels.values()))) for f in (min, max)]
            out.append("Unhooks traps instead of stepping on them: %s to %s of the time, the better ones more often." % (low, high))
        if "revive" in d:
            out.append("Puts a beaten hero back on his feet%s, once every %s seconds. Each of them only once. Whoever was struck down for good stays down." % (
                " within %s squares" % num(t["revive_reach"]) if "revive_reach" in t else "", num(d["revive"])))
        if d.get("sturdy"):
            out.append("Big. Slowing, stunning and shoving work about half as well on him.")
        if d.get("wants") == "henrietta":
            out.append("Comes for Henrietta. If he gets her out of the door, the night is lost.")
        if float(d.get("burst", 1)) > 1:
            out.append("Breaks into a run now and then, %s times as fast." % num(d["burst"]))
        if d.get("stages"):
            out.append("Comes apart in %s steps. From the top." % num(len(d["stages"])))
        return out

    def page_enemies(self):
        who, when = self.comings()
        cards = []
        last = len(self.nights) - 1   # on the king's night he comes alone, as far as songs go
        for k, d in self.heroes.items():
            nights = who.get(k, {})
            strong = [b[3] for b in self.blows.get(d.get("beast", d.get("figure")), [])] if d.get("melee") else []
            hits = [float(d.get("hit", 0)) * x for x in ((min(strong), max(strong)) if strong else (1, 1))]
            drops = [(g, name_of(v, g)) for g, v in self.gear.items() if v.get("from") == k] if not d.get("king") else []
            carry = d.get("carry", 0)
            cards.append(self.card(
                "enemy", k, name_of(d, k), "Epic: any night from %d to %d, if you are unlucky" % (self.tuning["epic_from"] + 1, last) if "epic" in d else "Night%s %s" % ("" if len(nights) == 1 else "s", spans(nights)) if nights else "Only when somebody calls",
                self.picture("hero-" + k, name_of(d, k), "tall"),
                [("Health", num(d.get("health", 0))), ("Nerve", "none" if d.get("king") else num(d.get("morale", 0))), ("Hit", " to ".join(dict.fromkeys(num(round(h, 1)) for h in hits))), ("Speed", num(d.get("speed", 0))), ("Carries off", count(carry, "thing") if carry else "nothing"), ("Leaves", "%s scrap" % num(d["scrap"]) if "scrap" in d else "")],
                [self.minds(d), *([escape(d["epic"]["does"])] if "epic" in d else []), self.hero_is(d), self.links("Always leaves, and always legendary: " if "epic" in d else "May drop: ", "gear", drops)], kind="enemy"))
        rows = []
        for i, (n, tally) in enumerate(zip(self.nights, when, strict=False), 1):
            rows.append("<tr><th>%d</th><td>%s</td><td>%s</td></tr>" % (i, escape(n.get("title", "")), ", ".join(
                "%s%s" % (self.link("enemy", k, name_of(self.heroes.get(k, {}), k)).html, "&nbsp;×&nbsp;%d" % c if c > 1 else "") for k, c in tally.items())))
        levels = []
        for k, lv in self.levels.items():
            levels.append(self.rank_row(k, human(k).capitalize(), "×%s" % num(lv.get("power", 1)), "a cape" + (" and gold" if lv.get("gold") else "") if "cape" in lv else "nothing worth stealing back"))
        levels.append(self.rank_row("top", "Somebody one has heard of", "as good as he is", "a name of his own: whoever comes last each night, and the epic ones"))
        tables = '<div class="tables"><div><h3>Who comes when</h3><table><thead><tr><th>Night</th><th></th><th>Guests</th></tr></thead><tbody>%s</tbody></table></div>' % "".join(rows)
        tables += '<div><h3>How good they are</h3><table class="ranks"><thead><tr><th>Name over his head</th><th></th><th>Strength</th><th>And by</th></tr></thead><tbody>%s</tbody></table>' % "".join(levels)
        tables += "<p>Everybody gets stronger with every night, and the later it gets, the more. The first nights are the gentlest.</p>"
        self.section("enemies", "Enemies", ["Most of them bought the same map.", "Everybody has his name over his head, and its colour says how good he is: red for simple ones, orange for better ones, violet for veterans, gold for anybody with a name of his own and for the epic ones. The king needs none: his bar goes across the whole screen.", "Health, nerve and hit are those of a simple one, before the night makes him stronger. Hit is what one blow costs Nilbog.", "Beside every bar are two small pictures: on the shield what hardly gets through, and beside it what hurts him most.", "Every kind of damage builds up: each further hit of the same kind within %s seconds makes it likelier that it gets the better of him." % num(self.tuning["build_seconds"]), "Whoever sees a trap may step round it, if there is room. Yellow words over his head tell you: \"WALKS ROUND THE TRAP\". Fill the whole width of the hall, or hide the trap. Rookies hardly ever do, veterans often. Nobody sees a hidden one, or what hangs on a wall."] + ["%s: %s." % (m["name"], m["does"]) for m in self.damage.values() if "does" in m], cards, tables + "</div></div>")

    def rank_row(self, key, title, strength, by):
        tint = self.tints.get(key)
        return '<tr><th%s>%s</th><td>%s</td><td>%s</td><td>%s</td></tr>' % (
            ' style="color:#%s"' % tint if tint else "", escape(title), self.picture("rank-" + key, title), escape(strength), escape(by))

    # --- friends ---

    def page_minions(self):
        t, cards = self.tuning, []
        for k, d in self.undead.items():
            body = ["Mends Nilbog when he is near: %s health a second." % num(d["heals"])] if "heals" in d else []
            cards.append(self.card("minion", k, name_of(d, k), "", self.picture("undead-" + k, name_of(d, k), "tall"),
                [("Health", num(d.get("health", 0))), ("Speed", num(d.get("speed", 0))),
                 ("Hits health", num(t.get("minion_damage", 1) * d.get("power", 1))), ("Hits nerve", num(t.get("minion_morale", 1) * d.get("morale", 1)))], body))
        bones = [(k, name_of(d, k)) for k, d in self.gear.items() if d.get("from") == "bone"]
        if bones and "undead_each" in t:
            cards.append(self.card("minion", "bonearmour", "Bone armour", body=[
                "Raise %s of every kind and they make him a present, in %s. It cannot be melted down." % (num(t["undead_each"]), count(len(bones), "piece")), self.links("", "gear", bones)], kind="wide"))
        intro = t.say("A hero struck down for good leaves {bones_each:g} bones. {minion_bones:g} bones raise a minion during a raid, and {minions_most:g} can be on their feet at once.",
                      "Whose bones get up is up to the bones. He tends to raise the kind he has raised least. By morning they all lie down again.")
        if "minion_grows" in t:
            intro += ["Every point of Magic after the fifth makes a minion %s tougher and stronger. With 7 points there can be one more of them, with 9 two, and their eyes glow." % pct(t["minion_grows"])]
            intro += ["Some come up with a magic of their own, one of fire, frost, lightning, acid or poison: %s of them, and likelier with every point." % pct(t["bone_magic"]),
                      "And sometimes the bones of several get up as one. A bone golem hits everybody around him. The chance is %s for every point after the fifth, up to %s." % (pct(t["golem_luck"]), pct(t["golem_most"]))]
        self.section("minions", "Minions", intro, cards)

    def page_helpers(self):
        t, cards = self.tuning, []
        for k, d in self.market.items():
            stays = bool(d.get("stays"))
            most = d.get("most")
            looks = "helper-" + k if (self.root / "guide/pictures" / ("helper-%s.png" % k)).exists() else ""
            more = "Needs: %s." % ", ".join("%s level %s" % (" or ".join(self.rooms[one]["name"] for one in r.split("|")), num(n)) for r, n in d["needs"].items()) if "needs" in d else ""
            text = d.get("text", "").strip()
            cards.append(self.card("helper", k, name_of(d, k), count(d.get("eggs", 0), "golden egg"), self.picture(looks, name_of(d, k)) if looks else "",
                [("Stays", "for good" if stays else "one night"), ("At most", num(most) if most is not None else "")],
                [first_up(text) + ".", more,
                 self.lines({g: v for g, v in d.get("gives", {}).items() if g not in HIRED and not {num(v), pct(v)} & set(re.findall(r"[\d.]+%?", text))})]))
        intro = ["Henrietta hires them between two nights, and pays in golden eggs. Don't ask."]
        intro += t.say("No eggs? She takes {egg_scrap:g} scrap for one.")
        intro += ["Every cousin fights, until he has had lessons. Then the Helpers page lets you say how many are menders and how many are healers, in the middle of a raid too."]
        intro += t.say("A cousin who falls beside healing spores is up again in {cousin_rest:g} seconds. Anywhere else he is carried home and is back after {cousin_back:g}, sooner with a better nursery.")
        intro += ["Cousins come in three kinds: goblins, hobgoblins and gremlins."]
        intro += ["Everybody who works wears a yellow hard hat: cousins, menders, grubs and kobolds."]
        for k, v in self.kin.items():
            cards.append(self.card("kin", k, v["name"], "one of the cousins", self.picture("kin-" + k, v["name"]),
                [("Hit points", num(round(t["cousin_health"] * v["health"]))), ("Harm", num(round(t["cousin_damage"] * v["harm"], 1))), ("Speed", pct(v["speed"]))], [v["does"] + "."]))
        self.section("helpers", "Helpers", intro, cards)

    def page_rooms(self):
        t, cards = self.tuning, []
        for k, d in self.rooms.items():
            body = ["Its duty: " + d["duty"] + ".", d.get("text", "") + ".", self.lines(d.get("gives", {})), ["Level %s, %s: %s" % (n, p[0], p[1]) for n, p in d["perks"].items()]]
            if "won" in d:
                body.insert(0, "To win: beat %s %s. It goes into one of the two spare places." % (num(d["won"]["many"]), d["won"]["who"]))
            if k == "alchemy":
                body += t.say("A bomb: {bomb_harm:g} times the harm of a rock, to everybody within {bomb_reach:g} squares")
            if k == "farm" and "spore_reach" in t:   # healing() in main.gd, _grow_spores() in house.gd
                body.append("Without a farm or a healing room Nilbog does not heal at all. With a farm:")
                def heals(level, d=d):
                    more = d["gives"]["mend"] * level + sum(p[2].get("mend", 0) for n, p in d["perks"].items() if int(n) <= level)
                    return num(round((t["nilbog_mends_per_second"] + more) * (1 + 0.5 * (level - 1)), 1))
                body.append(["%s health a second with a farm of level 1, %s with level 2, %s with level 3, while no hero is within %s squares" % (heals(1), heals(2), heals(3), num(t["quiet_reach"]))] + t.say(
                    "{spore_mends:g} times as fast beside the green glowing spores, whoever is there",
                    "The spores at the door of the farm never run out, and heal twice as fast as the ones you lay"))
            if k == "workshop":
                code = re.search(r"^func price\(.*?(?=^func |\Z)", self.main, re.S | re.M)
                if code and "cheaper" not in code.group(0):   # until the game does what it says
                    body.append("Bulk buying counts when you improve a trap. A new trap still costs the same.")
            cards.append(self.card("room", k, name_of(d, k), "", self.picture("room-" + k, name_of(d, k)), body=body, kind="room"))
        self.section("rooms", "Rooms", ["After every night he wins, Nilbog digs twice: new rooms, or the same one bigger, and it gives that much again. For %s golden eggs cousins dig once more." % num(t["digger_eggs"]),
                                        "Every house begins with the same four rooms, and they always stay. Four more can be won: Nilbog learns them from the heroes he beats, and builds them in two spare places. What he swaps out waits, with its level.",
                                        "Every room has one duty, and something new at every second level.", "Curious heroes look into open rooms. In the kitchen they eat; in the farm, the workshop and the nursery they fill their pockets. Beat them and it comes back.",
                                        "In the healing room they bandage themselves, in the armory they try things on. The library costs them their nerve, and in the alchemy room they always touch it."], cards)

    def bars(self, r):
        return "%s metal" % num(r["melt"])

    def page_forge(self):
        t, cards = self.tuning, []
        ranks = [r["name"].lower() for r in self.rarity]
        metals = list(t["forge_make"])   # a bigger workshop, a better one
        cards.append(self.card("forge", "metals", "Melt scrap", body=["%s scrap make one metal." % num(t["smelt"])]))
        cards.append(self.card("forge", "make", "Make armour", body=[
            "You choose how good, and where it goes; what comes out is a surprise. A bigger workshop makes better things:",
            ["%s metal: %s%s (workshop level %d)" % (num(t["forge_make"][m]), ranks[t["forge_least"][m]], " or better" if t["forge_least"][m] < len(ranks) - 1 else "", i) for i, m in enumerate(metals, 1)]]))
        cards.append(self.card("forge", "blend", "Three into one", body=[
            "Three things of one rarity become one of the next: three %s make one %s, and so on up to %s." % (ranks[1], ranks[2], ranks[-1]),
            "What comes out is one of the three. It takes the worst you have, and never what he is wearing."]))
        cards.append(self.card("forge", "temper", "Improve what he wears", body=[
            "Up to three times each. Every time, all it gives becomes 12% stronger.", "Rarer things cost more, and so does every next time."]))
        cards.append(self.card("forge", "melting", "Melt down gear", body=["Anything but bone armour turns into metal: " + ", ".join("%s %s" % (r["name"].lower(), self.bars(r)) for r in self.rarity) + "."]))
        self.section("forge", "The forge", ["It stands in the workshop. Dig that room, and it is open between two nights."], cards)
        cards = []
        for k, d in self.trips.items():
            facts = [("Lost", "%s of every kobold" % pct(d["risk"]))]
            for g in ("scrap", "bones", "mushrooms"):
                if g in d:
                    facts.append((g.capitalize(), "%s to %s each" % (num(d[g][0]), num(d[g][1]))))
            if "gear" in d:
                facts.append(("Something to wear", pct(d["gear"]) + " each"))
            if "eggs" in d:
                facts.append(("A golden egg", pct(d["eggs"]) + " each"))
            cards.append(self.card("trip", k, d["name"], "from night %s" % num(d.get("night", 1)), facts=facts, body=[d["text"] + ".", "If %s or more come back: %s." % (num(self.tuning["haul_from"]), d["big"])]))
        self.section("trips", "The looting party", ["Kobolds go out while you fight, and are back in the morning. Most of them. Send them one by one, each where you want. They go to the same place every night until you say otherwise. Three together carry something big, six carry it twice.",
                                                     "Scrap trips bring two more for each kobold with every night that has passed."], cards)

    # --- Nilbog ---

    def page_nilbog(self):
        t = self.tuning
        ways, made, pans = [], [], []
        for k, d in self.paths.items():
            powers = ['<b>%s</b> %s: %s' % (escape(str(at)), escape(p[0]), escape(p[1])) for at, p in sorted(d.get("powers", {}).items(), key=lambda x: int(x[0])) if len(p) > 1]
            ways.append(self.card("path", k, name_of(d, k), d.get("text", "") + ".", body=["Every point:", self.lines(d.get("gives", {})), "With so many points:", [Html(p) for p in powers]], kind="path"))
        half = float(t.get("stat_half", 20))
        for k, d in self.stats.items():
            rows = "".join("<tr><th>%s</th>%s</tr>" % (escape(self.names.get(g, human(g))), "".join(
                "<td>+%s</td>" % (pct(v * n / (n + half)) if g in self.parts else num(round(v * n / (n + half), 1))) for n in (5, 10, 20, 40))) for g, v in d.get("gives", {}).items())
            made.append(self.card("stat", k, name_of(d, k), d.get("text", ""), body=[Html('<b>%s</b> %s: %s' % (at, escape(x[0]), escape(x[1]))) for at, x in d["powers"].items()] + [Html('<table><thead><tr><th>Points</th><th>5</th><th>10</th><th>20</th><th>40</th></tr></thead><tbody>%s</tbody></table>' % rows)]))
        for i, d in enumerate(self.pans):
            pans.append(self.card("pan", i, name_of(d, i), "", self.picture("pan-%d" % i, name_of(d, i)), [("Points in Pan", num(d.get("points", 0))), ("Damage", "+" + pct(d.get("damage", 0)))], [first_up(d["does"]) + "."] if "does" in d else [], color="#" + d.get("color", "e6b45c"), kind="rank"))
        stones = [self.card("rocks", i, d["name"], "", facts=[("Points in Rock", num(d["points"])), ("Damage", "+" + pct(d["damage"]))], body=["They " + d["does"] + "."] if "does" in d else [], color="#" + d["color"], kind="rank") for i, d in enumerate(self.rocks)]
        intro = ["He fights by himself: the pan up close, rocks from afar. Point at a hero and he goes first."]
        intro += t.say("Every level is one skill point, for pan, rock or magic%s. Beating heroes teaches him, and so does every trap that goes off in a chain." % (" and %s for what he is made of" % num(t["stat_points"]) if "stat_points" in t else ""))
        intro += ["The first level stops the game: Henrietta fills the screen, and every point has to be spent before it goes on. After that the golden star beside the C tells you. With every level Nilbog is whole again."]
        if "LEVEL UP!" in self._script("hotkeys"):
            intro += ["In the house a golden star flashes beside the C as long as he has points to spend, skill and stat points counted together: press C or click it."]
        intro += t.say("He cannot stay dead while Henrietta is near. But falling has a price: {knocked_out_seconds:g} seconds on the floor, and {knocked_out_more:g} more with each fall of that night. He gets up with part of his health, and part of his scrap falls out. Heroes pick that up.",
                       "From fall number {fall_gear:g} on, a hero who is near takes a piece of what he wears. Beat that hero and it comes back. While somebody carries Henrietta off, he lies there twice as long.")
        intro += ["Walking through a crowd is slow. A roll goes right through it."]
        forget = ["A point can be taken back until the next raid starts.", "Changed your mind later? Reset gives all points back, for free, as long as no heroes are in the house."]
        magic = []
        for i, d in enumerate(self.spells):
            if not d["points"]:
                continue
            about = [first_up(d["does"]) + "."]
            if d["points"] == 1:
                about += t.say("Heavy green fog, {cloud_size:g} squares to each side and a little more with every point. It hangs there for {cloud_seconds:g} seconds and never goes through a wall. He can do it every {cloud_every:g} seconds.")
            if d["points"] == 9:
                about += t.say("And from now on Henrietta looks. Whoever comes within {stare_reach:g} squares of her nest is hurt, slowed and afraid. You know it by the violet light. She stays where she is, and nobody has to press anything.")
            pic = "kind-" + d["kind"] if "kind" in d else "thing-cloud" if d["points"] == 1 else "thing-henrietta" if d["points"] == 9 else ""
            magic.append(self.card("magic", i, d["name"], "", self.picture(pic, "", "small") if pic else "", [("Points in Magic", num(d["points"]))], about, color="#" + d["color"], kind="rank"))
        at = re.search(r"const STEPS := \[([\d, ]+)\]", self.main)
        steps = at.group(1).split(", ") if at else []
        choices = [self.card("way", k, name_of(self.paths[k], k), body=[["%s: %s" % (w[0], w[1]) for w in d.values()]]) for k, d in self.ways.items()]
        add = num(t["imbue"])
        self.section("nilbog", "Nilbog", intro + forget,
                     "<h3 class=\"group\">Three skills</h3><p class=\"intro\">Every point is a new rank: a better pan, better rocks or more magic. There are ten of each, counting the one he starts with. Points beyond the ninth still give what every point gives.</p>", ways,
                     "<h3 class=\"group\">Heavy or quick</h3><p class=\"intro\">With %s and %s points in a skill he also chooses a way. Both stand below that rank on the skills page: click one. It can be changed until heroes are in the house.</p>" % (", ".join(steps[:-1]), steps[-1]) if steps else "", choices,
                     "<h3 class=\"group\">The pan</h3><p class=\"intro\">One point in Pan, one better pan. Each keeps what the ones before it do.</p>", pans,
                     "<h3 class=\"group\">The rocks</h3><p class=\"intro\">The same with points in Rock.</p>", stones,
                     "<h3 class=\"group\">The magic</h3><p class=\"intro\">From the second point on it goes into his hands, so into the pan and the rocks. Every kind he has learned adds %s point of harm to each hit, and they all count together. After nine points a second round begins, and makes them two points, one kind after the other. One kind is the strongest, and you see it on pan and rocks: the newest, until you click the small picture of another on the skills page. It takes hold most often; the others do so one time in four.</p>" % add, magic,
                     "<h3 class=\"group\">What he is made of</h3><p class=\"intro\">Each point gives a little less than the one before.</p>", made)

    # --- clothes ---

    def page_gear(self):
        t = self.tuning
        weights = [float(r.get("weight", 0)) for r in self.rarity]

        def odds(night):   # as roll() in items.gd, without luck
            tilt = 1 + float(t.get("luck_each_night", 0)) * (night - 1)
            all_ = [w * tilt ** (i - 1) for i, w in enumerate(weights)]
            return [100 * a / (sum(all_) or 1) for a in all_]
        first, last = odds(1), odds(len(self.nights))
        rows = "".join('<tr><th style="color:#%s">%s</th><td>×%s</td><td>%s</td><td>%.1f%%</td><td>%.1f%%</td><td>%s</td></tr>' % (
            escape(r.get("color", "ffffff")), escape(name_of(r, i)), num(r.get("strength", 1)), num(r.get("extras", 0)), first[i], last[i], self.bars(r)) for i, r in enumerate(self.rarity))
        ranks = '<div class="tables"><div><h3>How rare</h3><table class="tight"><thead><tr><th></th><th>Strength</th><th>Extras</th><th>Night 1</th><th>Night %d</th><th>Melts for</th></tr></thead><tbody>%s</tbody></table></div>' % (len(self.nights), rows)
        extra = ", ".join(lv for lv in self.lines(self.extras))
        ranks += "<div><h3>Extras</h3><p>Better things do something more besides, by luck. At strength 1, about: %s.</p></div></div>" % escape(extra)
        sets, cards = [], []
        top = name_of(self.rarity[-1], "best").lower()
        for k, s in self.sets.items():
            body = [["%s pieces: %s" % (n, ", ".join(self.lines(g))) for n, g in s.get("at", {}).items()]]
            if s.get("power"):
                body.append("A %s piece also gives %s." % (top, ", ".join(self.lines(s["power"]))))
            body.append(self.links("", "gear", [(g, name_of(d, g)) for g, d in self.gear.items() if d.get("set") == k]))
            sets.append(self.card("set", k, name_of(s, k) + " set", body=body))
        prize = {}
        rarities = t.get("prize_rarity", [])
        for i, n in enumerate(self.nights[:-1]):
            if "gear" in n:
                prize[n["gear"]] = "%sfor winning night %d" % (name_of(self.rarity[int(rarities[i])], "") + ", " if i < len(rarities) and int(rarities[i]) < len(self.rarity) else "", i + 1)
        for k, d in self.gear.items():
            self.copy("gear/" + k, "textures/gear/%s.png" % k)
            bone = d.get("from") == "bone"
            strong = float(self.rarity[BONE_RANK].get("strength", 1)) if bone and len(self.rarity) > BONE_RANK else 1.0
            hero = self.heroes.get(d.get("from"), {})
            whose = ("Raise %s of every kind of minion" % num(t["undead_each"]) if "undead_each" in t else "From the minions") if bone else "Only %s has one" % name_of(hero, d["from"]) if hero.get("king") else ""
            source = [self.links("Always left behind, and always legendary, by: " if d.get("epic") else "Dropped by: ", "enemy", [(d["from"], name_of(hero, d["from"]))])] if hero and not hero.get("king") else []
            chips = [human(d.get("slot", "")).capitalize()] + ([name_of(self.sets[d["set"]], d["set"]) + " set"] if d.get("set") in self.sets else [])
            cards.append(self.card("gear", k, name_of(d, k), ", ".join(self.lines({a: b * strong for a, b in d.get("gives", {}).items() if isinstance(b, (int, float))})),
                                   self.picture("gear/" + k, "", "small"), body=source + [whose and whose + ".", "Also " + prize[k][:1].lower() + prize[k][1:] + "." if k in prize else ""], chips=[c for c in chips if c], kind="gear"))
        intro = ["Some heroes leave more than their dignity. Walk over it, and Nilbog puts it on if that place is free."]
        if "gear_chance" in t:
            intro.append("About one hero in %d drops something. The numbers on the cards are for a common one; rarer is stronger." % round(1 / t["gear_chance"]))
        self.section("gear", "Gear", intro, ranks, '<h3 class="group">Sets</h3>', sets, '<h3 class="group">Everything he can wear</h3>', cards)

    # --- resources and controls ---

    def page_resources(self):
        t = self.tuning
        bony = [(k, name_of(d, k)) for k, d in self.traps.items() if "bones" in d]
        room = {g: (k, name_of(d, k)) for k, d in self.rooms.items() for g in d.get("gives", {})}
        cards = []

        def add(key, title, what, use, get):
            cards.append(self.card("resource", key, title, what, self.picture("thing-" + key, title), body=["What for:", use, "Where from:", get]))

        def given(key, before="", after=""):
            return [Html(escape(before) + self.link("room", *room[key]).html + escape(after))] if key in room else []

        def fetched(key):
            bring = [d["name"] for d in self.trips.values() if key in d or key in d["haul"]]
            return [Html('<a href="#trips">Kobolds</a> bring some from: %s' % escape(", ".join(n[:1].lower() + n[1:] for n in bring)))] if bring else []

        add("scrap", "Scrap", "What everything is made of.",
            ["Traps, improvements and mending"] + t.say("Metal, in the forge: {smelt:g} scrap each", "Golden eggs, at {egg_scrap:g} scrap each"),
            t.say("{start_scrap:g} to start with") + ["Beaten heroes drop it, and the ants carry it home. What still lies about after a won night is his too"]
            + t.say("Trap chains: {chain_scrap:g} for every further trap a hero walks into, {chain_pays:g} times at most", "Full house: with more than {crowd_after:g} traps standing, each one more makes the next trap {crowd:.0%} dearer", "Every won night: {night_scrap:g}, and {night_scrap_more:g} more for each night before it")
            + given("workshop", "The ", ", a little all the time") + fetched("scrap") + ["A lost night costs %s of it, half the eggs, and the best thing in the bag until he wins again" % pct(t["robbed_scrap"]), "But whoever robs him feasts on it: every loss makes the next heroes %s weaker, %s at most, until he wins again" % (pct(t["hangover"]), pct(t["hangover_most"]))]
            + (["Carry on after a lost night and you keep %s of it" % pct(t["poorer_scrap"])] if "poorer_scrap" in t else []))
        add("metal", "Metal", "Heavy and grey. There is only one kind, and the forge eats nothing else.",
            [Html('<a href="#forge">The forge</a>: new gear, and better gear')],
            ["Scrap, melted in the forge", "Gear nobody wears, melted down"] + fetched("metal"))
        add("mushrooms", "Mushrooms", "They glow. Nobody has asked why.",
            [] + t.say("Healing spores, once there is a farm: {spores_cost:g} for a patch that gives back {spores_hold:g} hit points"),
            t.say("{start_mushrooms:g} to start with") + given("mushrooms", "The ", ", after every night won") + fetched("mushrooms"))
        add("eggs", "Golden eggs", "Henrietta lays them. She'd rather not discuss it.",
            [Html('<a href="#helpers">Helpers</a>, diggers too, and nothing else. They do look nice on the hoard')],
            t.say("{start_eggs:g} to start with") + ["One for every night won, and another if nothing of the hoard is missing"]
            + fetched("eggs") + t.say("One for every {egg_every:g} heroes beaten in the same night", "{egg_scrap:g} scrap, if she's in the mood. She always is"))
        add("bones", "Bones", "Previous owners no longer need them.",
            [Html('<a href="#minions">Minions</a>%s' % (", for %s each" % num(t["minion_bones"]) if "minion_bones" in t else ""))] + ([self.links("Traps: ", "trap", bony)] if bony else []),
            t.say("{bones_each:g} from every hero struck down for good")
            + ["That takes the heavy third blow of the pan, a cousin, a minion, a spider, the troll, a boulder or Henrietta's look. Whoever runs from a trap takes his bones with him"]
            + t.say("A grub, if you hire one: it drags the fallen to its nest, and that makes {nest_bones:g} more") + fetched("bones"))
        self.section("resources", "Resources", [], cards)

    def page_controls(self):
        found = re.search(r"^func _keys\(.*?(?=^func |\Z)", self.main, re.S | re.M)
        code = found.group(0) if found else ""
        keys = {a: re.findall(r"KEY_(\w+)", k) for a, k in re.findall(r'"(\w+)": \[([^\]]*)\]', code)}
        mouse = {}
        for a, b in re.findall(r'\["(\w+)", MOUSE_BUTTON_(\w+)\]', code):
            mouse.setdefault(a, []).append({"LEFT": "Left click", "RIGHT": "Right click"}.get(b, "Mouse " + human(b.lower())))
        if not keys:
            raise Problem("no keys found in _keys() of scripts/main.gd")
        signs = {"MINUS": "-", "EQUAL": "=", "ESCAPE": "Esc", "PAGEUP": "Page Up", "PAGEDOWN": "Page Down", "UP": "↑", "DOWN": "↓", "LEFT": "←", "RIGHT": "→"}
        rows, numbered = [], []
        for a in list(keys):
            if re.fullmatch(r"trap\d+", a):
                numbered += keys.get(a, [])
                if len(numbered) > len(keys.get(a, [])):
                    continue
                rows.append("trap#")
            else:
                rows.append(a)

        def caps(names):
            return " ".join("<kbd>%s</kbd>" % escape(n) for n in names)
        out = []
        for a in rows:
            names = numbered if a == "trap#" else keys.get(a, [])
            shown = [signs.get(k, k if len(k) == 1 else k.capitalize()) for k in names]
            out.append("<tr class=\"row\"><td>%s</td><td>%s</td></tr>" % (escape(ACTIONS.get(a, human(a).capitalize())), caps(shown + mouse.get(a, []))))
        if "MOUSE_BUTTON_MASK_MIDDLE" in self.main:
            out.append("<tr class=\"row\"><td>Turn the camera: hold it and drag</td><td>%s</td></tr>" % caps(["Middle mouse button"]))
        self.counts["Controls"] = len(out)
        table = '<div class="tables"><div class="full"><table class="keys"><thead><tr><th>What</th><th>Keys and mouse</th></tr></thead><tbody>%s</tbody></table></div></div>' % "".join(out)
        self.sections.append(("controls", "Controls", '<section id="controls"><h2>Controls</h2>\n<p class="intro">Nilbog does the hitting. The clicks are for the traps. Keyboard and mouse only. In the game: “All keys” on the title page, or Esc and then “Controls”.</p>\n%s\n</section>' % table))

    # --- the page ---

    def page(self):
        for what in ("metal", "cloud"):
            self.copy("thing-" + what, "textures/things/%s.png" % what)
        for make in (self.page_how, self.page_traps, self.page_recipes, self.page_upgrades, self.page_enemies, self.page_minions, self.page_helpers, self.page_rooms, self.page_forge,
                     self.page_nilbog, self.page_gear, self.page_resources, self.page_controls):
            make()
        for title, n in self.counts.items():
            if n == 0:
                raise Problem("nothing to show under " + title)
        self.copy("panel", "textures/panel.png")
        for k in self.damage:
            self.copy("kind-" + k, "textures/damage/%s.png" % k)
        font, licence = self.root / "fonts/Hamlet-Cicero12.otf", self.root / "fonts/Hamlet-license.txt"
        face = ""
        if font.exists() and licence.exists():   # the licence wants to travel with the letters
            face = "<style>\n/*\n%s\n*/\n@font-face{font-family:Hamlet;font-display:swap;src:url(data:font/otf;base64,%s) format('opentype')}\n</style>\n" % (
                re.sub(r"</|\*/", "", licence.read_text(encoding="utf-8")).strip(), base64.b64encode(font.read_bytes()).decode())
        menu = "".join('<a href="#%s">%s</a>' % (k, escape(t)) for k, t, _ in self.sections)
        return PAGE % {"face": face, "menu": menu, "him": self.picture("nilbog", "Nilbog, a goblin in heart boxers, with a very large pan", "him"),
                       "sections": "\n".join(s for _, _, s in self.sections),
                       "credit": "<p>Titles are set in Hamlet by Jérôme Knebusch, under the SIL Open Font License.</p>" if face else ""}


class Html:
    """Already escaped."""
    def __init__(self, html):
        self.html = html

    def __bool__(self):
        return bool(self.html)


PAGE = """<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="color-scheme" content="dark">
<title>Nilbog's Guide to Keeping What's His</title>
<!-- Written by tools/guide.py out of data/. Change those, not this. -->
%(face)s<link rel="stylesheet" href="guide.css">
</head>
<body>
<a class="skip" href="#main">To the guide</a>
<header class="top" id="top">
%(him)s
<div><h1>Nilbog's Guide to Keeping What's His</h1>
<p>Every trap, every guest, and what they leave behind. Mostly trousers.</p></div>
</header>
<div class="bar">
<label class="find"><span>Find</span><input type="search" id="find" placeholder="porridge, rogue, bones..." autocomplete="off" spellcheck="false"></label>
<nav aria-label="Sections">%(menu)s</nav>
</div>
<main id="main">
<p id="none" role="status" hidden>Nothing. Not even pants.</p>
%(sections)s
</main>
<footer><p>From Nilbog's Lost &amp; Found: No Returns. All numbers are the game's own, before bonuses.</p>
%(credit)s
<p><a href="#top">Back to the top</a></p></footer>
<script>
(function () {
  var box = document.getElementById('find'), none = document.getElementById('none');
  var sections = [].slice.call(document.querySelectorAll('main section'));
  var things = [].slice.call(document.querySelectorAll('.card, .tables tbody tr'));
  var words = things.map(function (c) {
    var s = c.closest('section').querySelector('h2').textContent;
    return (s + ' ' + c.textContent).toLowerCase();
  });
  function find() {
    var ask = box.value.toLowerCase().split(/\\s+/).filter(Boolean), any = false;
    document.body.classList.toggle('finding', ask.length > 0);
    things.forEach(function (c, i) {
      c.hidden = c.closest('.card') !== c && c.closest('.card') ? false : !ask.every(function (w) { return words[i].indexOf(w) >= 0; });
    });
    [].slice.call(document.querySelectorAll('.cards, .tables > div')).forEach(function (g) {
      var all = g.querySelectorAll('.card, tbody tr');
      g.hidden = ask.length > 0 && ![].some.call(all, function (c) { return !c.hidden; });
      var head = g.previousElementSibling;
      while (head && !head.matches('h2, .cards, .tables')) {
        if (head.matches('.group')) head.hidden = g.hidden;
        head = head.previousElementSibling;
      }
    });
    sections.forEach(function (s) {
      s.hidden = ask.length > 0 && ![].some.call(s.querySelectorAll('.card, .tables tbody tr'), function (c) { return !c.hidden; });
      any = any || !s.hidden;
    });
    none.hidden = any;
  }
  box.addEventListener('input', find);
  document.addEventListener('keydown', function (e) {
    if (e.key === '/' && document.activeElement !== box) { e.preventDefault(); box.focus(); }
    if (e.key === 'Escape' && document.activeElement === box) { box.value = ''; find(); }
  });
  document.addEventListener('click', function (e) {   // a link to a card that the search has hidden
    var a = e.target.closest('a[href^="#"]');
    if (a && box.value) { box.value = ''; find(); }
  });
  find();
})();
</script>
</body>
</html>
"""


def main():
    ask = argparse.ArgumentParser(description="Writes guide/index.html out of data/.")
    ask.add_argument("--check", action="store_true", help="only say whether the page matches the data")
    ask.add_argument("--root", type=Path, default=Path(__file__).resolve().parent.parent)
    a = ask.parse_args()
    folder = a.root / "guide"
    try:
        g = Guide(a.root)
        page = g.page().encode("utf-8")
    except Problem as e:
        print("guide: %s" % e, file=sys.stderr)
        return 1
    if a.check:
        old = []
        index = folder / "index.html"
        if not index.exists() or index.read_bytes() != page:
            old.append("index.html")
        if not (folder / "guide.css").exists():
            old.append("guide.css")
        for name, source in g.copies.items():
            copy = folder / "pictures" / (name + ".png")
            if not copy.exists() or copy.read_bytes() != source.read_bytes():
                old.append("pictures/%s.png" % name)
        if old:
            print("guide: out of date (%s). Run: python3 tools/guide.py" % ", ".join(old[:5]), file=sys.stderr)
            return 1
        print("guide: matches the data (%d cards)" % sum(g.counts.values()))
        return 0
    for name, source in g.copies.items():
        copy = folder / "pictures" / (name + ".png")
        copy.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(source, copy)
    folder.mkdir(exist_ok=True)
    (folder / "index.html").write_bytes(page)
    print("guide/index.html: " + ", ".join("%s %d" % c for c in g.counts.items()))
    return 0


if __name__ == "__main__":
    sys.exit(main())

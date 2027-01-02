#!/usr/bin/env python3
"""Is the game fit to go out? Everything that can be said without playing it: data, code, papers, the jam's limits.

  python3 tools/validate.py [--json FILE]     0 = fit. Every group says how many things it looked at.
  python3 tools/validate.py --selftest        spoils a copy in many ways; each has to be found
"""
import json
import os
import re
import shutil
import sys
import tempfile
from collections import Counter
from pathlib import Path

HOME = Path(__file__).resolve().parent.parent
PRIVATE = re.compile(r"\b10\.\d+\.\d+\.\d+\b|\b192\.168\.\d+|/home/\w|[\w.+-]+@(?!users\.noreply|anthropic)[\w-]+\.(?:com|net|org)|BEGIN [A-Z ]*PRIVATE KEY", re.I)


class Check:
    def __init__(self, home):
        self.home, self.groups, self.now = Path(home), {}, ""

    def group(self, name):
        self.now = name
        self.groups[name] = {"looked": 0, "wrong": []}

    def ok(self, good, what):
        g = self.groups[self.now]
        g["looked"] += 1
        if not good:
            g["wrong"].append(what)

    def text(self, name):
        return (self.home / name).read_text(encoding="utf-8")

    def data(self, name):
        try:
            return json.loads(self.text(f"data/{name}.json"))
        except (OSError, ValueError) as e:
            self.ok(False, f"data/{name}.json: {e}")
            return {}

    def run(self):
        for f in (self.the_data, self.the_code, self.the_papers, self.the_jam):
            f()
        for name, g in self.groups.items():
            if not g["looked"]:
                g["wrong"].append(f"{name}: nothing was looked at")
        return self.groups

    def the_data(self):
        self.group("Game data")
        for f in sorted((self.home / "data").glob("*.json")):
            self.data(f.stem)
            self.ok(True, "")
        heroes, levels, gear, traps, sets = (self.data(n) for n in ("heroes", "levels", "gear", "traps", "sets"))
        nights, damage, recipes, undead = (self.data(n) for n in ("nights", "damage", "recipes", "undead"))
        self.ok(len(nights) == 9, f"nine nights, not {len(nights)}")
        for n, night in enumerate(nights, 1):
            for who in [h for p in night.get("parties", []) for h in p] + [[night["featured"]["class"], night["featured"]["level"]]]:
                self.ok(who[0] in heroes and who[1] in levels, f"night {n}: nobody is a {who}")
            self.ok(night.get("gear") in gear, f"night {n}: no such prize, {night.get('gear')}")
            for key in ("title", "card", "won", "lost"):
                self.ok(bool(str(night.get(key, "")).strip()) or key == "won" and n == 9, f"night {n}: no {key}")   # the last one has an ending of its own
        for k, g in gear.items():
            self.ok(g.get("from") in heroes or g.get("from") in ("bone", "henrietta", "night"), f"gear {k}: from nobody, {g.get('from')}")
            self.ok("set" not in g or g["set"] in sets, f"gear {k}: no set {g.get('set')}")
            self.ok((self.home / f"textures/gear/{k}.png").is_file(), f"gear {k}: no picture")
        for k in damage:
            self.ok(k == "plain" or (self.home / f"textures/damage/{k}.png").is_file(), f"damage {k}: no picture")
        for k, t in traps.items():
            self.ok(t.get("cost", 0) > 0 or t.get("bones") or t.get("mushrooms"), f"trap {k}: costs nothing")
            self.ok(t.get("kind", "plain") in damage, f"trap {k}: no damage called {t.get('kind')}")
            self.ok(bool(t.get("name")) and bool(t.get("tip")), f"trap {k}: no name or tip")
            self.ok((self.home / f"textures/traps/{k}.png").is_file(), f"trap {k}: no picture")
        for k in recipes:
            self.ok(all(a in traps for a in k.split("+")), f"recipe {k}: no such trap")
        for k, h in heroes.items():
            self.ok(h.get("health", 0) > 0 and h.get("speed", 0) > 0 and bool(h.get("name")), f"hero {k}: no health, speed or name")
            self.ok(all(r in damage for r in h.get("resist", {})), f"hero {k}: resists something that does not exist")
        for k, u in undead.items():
            self.ok(u.get("health", 0) > 0 and bool(u.get("name")), f"minion {k}: no health or name")

        def words(x, where):
            if isinstance(x, dict):
                for k, v in x.items():
                    words(v, f"{where}.{k}")
            elif isinstance(x, list):
                for i, v in enumerate(x):
                    words(v, f"{where}[{i}]")
            elif isinstance(x, str):
                self.ok(x == x.strip(" ") and "  " not in x and "\u2014" not in x and not re.search(r"\b(TODO|TBD|lorem)\b", x), f"{where}: untidy text, {x[:50]!r}")
        for name in ("nights", "words"):
            words(self.data(name), name)

    def the_code(self):
        self.group("Code")
        every = {f: f.read_text(encoding="utf-8") for f in sorted((self.home / "scripts").glob("*.gd"))}
        spoken = "\n".join([*every.values(), *(f.read_text(encoding="utf-8") for f in sorted((self.home / "tests").glob("*.gd"))), self.text("main.tscn")])
        said = Counter(re.findall(r"\w+", spoken))
        for f, src in every.items():
            for n, line in enumerate(src.split("\n"), 1):
                code = re.sub(r'"(?:\\.|[^"\\])*"', '""', line).split("#")[0]
                self.ok(not re.search(r"\b(print|prints|printerr|print_debug|breakpoint|assert)\s*\(|^\s*breakpoint\b", code), f"{f.name}:{n}: left from looking for a bug")
                self.ok(not re.search(r"\b(TODO|FIXME|XXX|HACK)\b", line), f"{f.name}:{n}: not finished")
                self.ok(not re.search(r"\b(OS\.execute|OS\.create_process|OS\.shell_open|HTTPRequest|HTTPClient|StreamPeerTCP)\b", code), f"{f.name}:{n}: reaches outside the game")
            for name in re.findall(r"(?m)^(?:static )?func (\w+)", src):
                self.ok(name.startswith("_") and re.match(r"_(ready|process|physics_process|input|unhandled_input|unhandled_key_input|gui_input|draw|init|notification|enter_tree|exit_tree)$", name)
                        or said[name] > 1, f"{f.name}: nobody calls {name}()")
            for path in re.findall(r'(?:load|preload)\("res://([^"%]+)"\)', src):
                self.ok((self.home / path).exists(), f"{f.name}: no file {path}")
        for name in sorted(set(re.findall(r'sound\.play\("(\w+)"', "\n".join(every.values())))):
            self.ok((self.home / f"sounds/{name}.wav").is_file(), f"no sound {name}")

    def the_papers(self):
        self.group("Papers and privacy")
        version = re.search(r'config/version="([^"]+)"', self.text("project.godot"))
        v = version.group(1) if version else "?"
        for name in ("README.md", "LOG.md", "TIMELINE.md"):
            self.ok(v in self.text(name), f"{name} says nothing of {v}")
        for name in ("CREDITS.md", "AI_TOOLS.md", "RULES.md", "DESIGN.md"):
            self.ok(len(self.text(name)) > 200, f"{name} is empty")
        credits_ = self.text("CREDITS.md") + self.text("AI_TOOLS.md")
        for word in ("goblin.glb", "men.glb", "textures/", "Junicode", "Kokoro", "Claude"):
            self.ok(word in credits_, f"no credit for {word}")
        for folder in ("scripts", "data", "tests", "tools", "guide", "shaders", "."):
            for f in sorted((self.home / folder).glob("*")):
                if f.suffix in (".gd", ".json", ".py", ".sh", ".md", ".html", ".gdshader", ".cfg", ".godot", ".tscn") and f.name != "validate.py":
                    found = PRIVATE.search(f.read_text(encoding="utf-8", errors="replace"))
                    self.ok(not found, f"{f.relative_to(self.home)}: private, {found.group(0)[:12] if found else ''}...")

    def the_jam(self):
        self.group("The jam's limits")
        size = 0
        for f in self.home.rglob("*"):
            if f.is_file() and not any(p in (".git", ".godot", "build", "logs") for p in f.relative_to(self.home).parts):
                self.ok(f.stat().st_size <= 5 * 1024 * 1024, f"{f.relative_to(self.home)} is over 5 MiB")
        for f in (self.home / "build/windows").glob("*"):
            size += f.stat().st_size
        self.ok(size < 2 * 1024 ** 3, "the game is over 2 GiB")
        self.ok(size < 512 * 1024 ** 2, "the game may not fit into a ZIP of 512 MiB")
        self.ok((self.home / "RULING.md").is_file(), "no ruling on the early plans")


def selftest():
    faults = {
        "no such hero": ("data/nights.json", '"fighter"', '"plumber"'), "a number gone": ("data/heroes.json", '"health"', '"wealth"'),
        "broken data": ("data/traps.json", "{", "[{"), "untidy words": ("data/words.json", "[\n  \"", "[\n  \"  "),
        "a print left in": ("scripts/hen.gd", "extends", "func _ready() -> void:\n\tprint(1)\nextends"),
        "code nobody calls": ("scripts/hen.gd", "extends", "func nobody_calls_me() -> void:\n\tpass\nextends"),
        "a missing file": ("scripts/hen.gd", "extends", 'const A = preload("res://nowhere.png")\nextends'),
        "reaching outside": ("scripts/hen.gd", "extends", 'const A = OS.shell_open\nextends'),
        "a house address": ("README.md", "#", "# 10.4." + "1.2"), "a mail address": ("LOG.md", "#", "# me@example" + ".com"),
        "an old version": ("project.godot", 'config/version="', 'config/version="9.'), "a credit gone": ("CREDITS.md", "Junicode", "Somebody"),
    }
    missed = 0
    with tempfile.TemporaryDirectory(dir=HOME / "logs") as t:
        for name, (file, old, new) in {"nothing": ("README.md", "", ""), **faults}.items():
            copy = Path(t) / "c"
            shutil.copytree(HOME, copy, ignore=shutil.ignore_patterns(".git", ".godot", "build", "media", "logs"), copy_function=os.link)
            f = copy / file
            src = f.read_text(encoding="utf-8")
            assert old in src, name
            f.unlink()   # only a link to the real one: never write through it
            f.write_text(src.replace(old, new, 1), encoding="utf-8")
            wrong = sum(len(g["wrong"]) for g in Check(copy).run().values())
            if (wrong == 0) != (name == "nothing"):
                missed += 1
                print("MISSED:" if wrong == 0 else "FALSE ALARM:", name)
            shutil.rmtree(copy)
    print(f"selftest: {len(faults)} faults planted, {missed} wrong")
    return missed


def main():
    if "--selftest" in sys.argv:
        return int(selftest() > 0)
    groups = Check(HOME).run()
    for name, g in groups.items():
        print(f"{name}: {g['looked']} looked at, {len(g['wrong'])} wrong")
        for w in g["wrong"][:40]:
            print("   FAIL", w)
    if "--json" in sys.argv:
        Path(sys.argv[sys.argv.index("--json") + 1]).write_text(json.dumps(groups))
    return int(any(g["wrong"] for g in groups.values()))


if __name__ == "__main__":
    sys.exit(main())

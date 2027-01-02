"""The timeline of the game in pictures: TIMELINE.md, and a page beside the browser build.

python3 tools/progress.py "Title" "What changed." [scene,scene]   take today's pictures and add them
python3 tools/progress.py --pages                   only write the pages again
python3 tools/progress.py --check                   is there an entry for this version and every worked day?
"""

import html
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
MEDIA = ROOT / "media"
BOOK = MEDIA / "timeline.json"
PAGE = ROOT / "build/web/timeline"
# name of the scene in tests/shots.gd, night, seconds into the raid, place, what it shows
SCENES = [
    ("scream", 5, 1, 0, "A new level: the game stops, Henrietta screams, and every point is a new rank"),
    ("names", 5, 1, 0, "Names over every head: red, orange, violet, and gold for somebody with a name of her own"),
    ("firepan", 5, 1, 0, "Fire magic in the Dragon Great Panaxe, one of four new pans"),
    ("fog", 5, 1, 0, "The stink is a heavy fog now, and stays inside the walls"),
    ("stare", 5, 1, 0, "Magic 9: Henrietta stays on her nest and looks, and they are hurt, slow and afraid"),
    ("hats", 5, 1, 0, "Hard hats for cousins and kobolds"),
    ("perks", 5, 1, 0, "Every second level of a room brings something new"),
    ("title", 1, 0, 0, "The title"),
    ("card", 1, 0, 0, "A page of the story"),
    ("map2", 1, 0, 0, "Nilbog draws his own house"),
    ("turned", 8, 20, 0, "The same hall with the camera turned"),
    ("puddle", 5, 1, 0, "Nilbog looks in a puddle: everybody makes his own"),
    ("forge", 5, 1, 0, "The forge in the workshop"),
    ("sheet", 5, 1, 0, "C: his level and his stats"),
    ("big", 8, 8, 0, "Traps on two and four squares, and somebody frozen"),
    ("how", 5, 1, 0, "How it goes"),
    ("controls", 5, 1, 0, "Every key on one page"),
    ("epics", 6, 1, 0, "The four of whom there are songs"),
    ("den", 5, 1, 0, "Kobolds, the nest, a false hoard and a mimic"),
    ("blast", 5, 1, 0, "A bomb goes off"),
    ("throwers", 6, 1, 0, "Elf, ranger, axe and knife throwers, a bomb tosser and a dwarf"),
    ("casters", 8, 1, 0, "Sorcerer, summoner, necromancer, druid and beast caller"),
    ("beasts", 7, 1, 0, "Wolf, bear and ghost, against a cellar spider and a troll"),
    ("elements", 8, 1, 0, "A golem, fire and ice. Trap buttons show their kind of damage"),
    ("swings", 6, 1, 0, "Blows with weight: drawn back, landing, following through"),
    ("spores", 5, 1, 0, "Healing spores in front of the farm, a cousin with a club, and a mender"),
    ("walltraps", 6, 1, 0, "Spear gun and dart pipe"),
    ("bag", 5, 1, 0, "Nilbog's things: rarities, sets, and what would change"),
    ("bonearmour", 6, 1, 0, "The bone armour, earned by raising five of every kind"),
    ("undead", 6, 1, 0, "Some of the undead, and bone spikes"),
    ("pan5", 2, 1, 0, "The Mythical Panaxe"),
    ("n5", 5, 40, 0, "Night 5, played by the bot"),
    ("gas", 4, 1, 0, "Bad mushrooms: one patch waits, one goes off"),
    ("walls", 9, 1, 0, "Traps on the walls, and a spoon that throws over them"),
    ("snoop", 9, 1, 0, "Heroes look around in the rooms"),
    ("hoard3", 9, 1, 0, "The hoard has grown, and the eggs pile up"),
    ("bones", 5, 1, 0, "Bone minions"),
    ("fallen", 4, 1, 0, "He falls, heroes help themselves, and light from Henrietta wakes him"),
    ("combine", 8, 1, 0, "Two traps on one square"),
    ("cousins", 5, 1, 0, "A cousin guards the hall"),
    ("skills", 5, 1, 0, "The tree of skills"),
    ("breach", 9, 1, 0, "Night 9: the king does not knock"),
    ("stats", 5, 1, 0, "What he is made of"),
    ("level", 5, 1, 0, "Between two nights: every choice in its own place"),
    ("trips", 5, 1, 0, "Where the kobolds go looting"),
    ("helpers", 5, 1, 0, "Helpers, paid in golden eggs"),
    ("rooms", 9, 3, 11, "The rooms Nilbog dug"),
    ("king", 9, 1, 0, "The king"),
]


def version():
    return re.search(r'config/version="([^"]+)"', (ROOT / "project.godot").read_text())[1]


def shoot(scene, folder):
    name, night, seconds, place, _ = scene
    run = ["xvfb-run", "-a", "-s", "-screen 0 1280x720x24", "godot", "--path", str(ROOT), "--rendering-method", "gl_compatibility", "--resolution", "1280x720"]
    run += ["--fixed-fps", "15", "--audio-driver", "Dummy", "-s", "tests/shots.gd", "--", folder, name, str(night), str(seconds), str(place)]
    subprocess.run(run, env={**os.environ, "LP_NUM_THREADS": "1"}, timeout=150, capture_output=True, check=True)
    shot = Path(folder) / f"{name}.png"
    if Image.open(shot).convert("L").getextrema()[1] < 40:
        raise SystemExit(f"{name}: the picture is black")
    return shot


def add(title, text, only=""):
    scenes = [s for s in SCENES if not only or s[0] in only.split(",")]
    if only and len(scenes) != len(only.split(",")):
        raise SystemExit(f"not all of these are scenes: {only}")
    now = datetime.now()
    day = MEDIA / now.strftime("%Y-%m-%d")
    day.mkdir(exist_ok=True)
    shots = []
    with tempfile.TemporaryDirectory() as folder, ThreadPoolExecutor(int(os.environ.get("SHOTS_AT_ONCE", 6))) as pool:
        for scene, shot in zip(scenes, pool.map(lambda s: shoot(s, folder), scenes), strict=True):
            to = day / f"{version()}-{now:%H%M}-{scene[0]}.jpg"
            Image.open(shot).convert("RGB").save(to, quality=88)
            shots.append([str(to.relative_to(MEDIA)), scene[4]])
    book = json.loads(BOOK.read_text())
    book.append({"when": now.strftime("%Y-%m-%d %H:%M"), "version": version(), "title": title, "text": text, "pictures": shots})
    BOOK.write_text(json.dumps(book, indent=1, ensure_ascii=False) + "\n")


def heading(book, n):
    """The version first; what was made between two versions says after which one it came."""
    before = [e["version"] for e in book[:n + 1] if e.get("version")]
    return f"{'' if book[n].get('version') else 'After '}{before[-1]}: {book[n]['title']}"


def pages():
    book = json.loads(BOOK.read_text())
    md = ["# Timeline", "", "The tower defence from its first version on. Made by `tools/progress.py`; the entries are in `media/timeline.json`.",
          "Pictures up to 11:12 on January 1 were taken later that day, each by the game exactly as it was saved at that time.", ""]
    body = []
    shutil.rmtree(PAGE, ignore_errors=True)
    PAGE.mkdir(parents=True)
    for n, e in reversed(list(enumerate(book))):
        head = heading(book, n)
        where = e["when"] + (f", commit {e['commit']}" if e.get("commit") else "")
        md += [f"## {head}", f"*{where}*", "", e["text"], ""]
        md += [f"![{note}](media/{file})\n" for file, note in e["pictures"]]
        figures = []
        for file, note in e["pictures"]:
            small = file.replace("/", "-")
            shutil.copy(MEDIA / file, PAGE / small)
            figures.append(f'<figure><a href="{small}"><img loading="lazy" src="{small}" alt="{html.escape(note)}"></a><figcaption>{html.escape(note)}</figcaption></figure>')
        body.append(f"<section><p class=when>{html.escape(where)}</p><h2>{html.escape(head)}</h2><p>{html.escape(e['text'])}</p><div>{''.join(figures)}</div></section>")
    (ROOT / "TIMELINE.md").write_text("\n".join(md))
    for font in ("Hamlet-Cicero12.otf", "Junicode-SmBold.otf"):
        shutil.copy(ROOT / "fonts" / font, PAGE / font)
    (PAGE / "index.html").write_text(HEAD + "\n".join(body) + "</main>")


HEAD = """<!DOCTYPE html><html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>Nilbog's Lost &amp; Found: timeline</title><style>
@font-face{font-family:H;src:url(Hamlet-Cicero12.otf)}@font-face{font-family:J;src:url(Junicode-SmBold.otf)}
body{margin:0;background:#0d0907;color:#e9d9b8;font:20px/1.5 J,serif}main{max-width:1100px;margin:auto;padding:24px 20px 80px}
h1,h2{font-family:H,J,serif;color:#e6b45c;font-weight:400;line-height:1.1;margin:0}h1{font-size:60px}h2{font-size:36px}
section{border-left:3px solid #6a4a28;padding:0 0 36px 26px;margin-left:8px;position:relative}
section:before{content:"";position:absolute;left:-10px;top:5px;width:17px;height:17px;border-radius:50%;background:#d8742a}
.when{color:#a8906a;margin:0;font-size:17px}p{margin:8px 0 14px;max-width:70ch}a{color:#e6b45c}
section div{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,320px),1fr));gap:14px}
figure{margin:0}img{width:100%;display:block;border:1px solid #4a3420}figcaption{font-size:16px;color:#a8906a}
</style><main><h1>Nilbog's Lost &amp; Found</h1><p>The tower defence from its first version on, newest at the top. <a href="../">Play it</a></p>
"""


def check():
    book = json.loads(BOOK.read_text())
    days = {e["when"][:10] for e in book}
    out = subprocess.run(["git", "log", "--since=2027-01-01 00:00", "--format=%ad", "--date=format:%Y-%m-%d", "--", "scripts", "data", "models", "shaders"], cwd=ROOT, capture_output=True, text=True, check=True).stdout.split()
    wrong = [f"no pictures of {d}" for d in sorted(set(out) - days)]
    if version() not in {e.get("version") for e in book}:
        wrong.append(f"no pictures of version {version()}")
    past = subprocess.run(["git", "log", "--format=", "-p", "--", "project.godot"], cwd=ROOT, capture_output=True, text=True, check=True).stdout
    ever = set(re.findall(r'^\+config/version="([^"]+)"', past, re.M)) | set(re.findall(r"^###.*?(\d+\.\d+\.\d+)", (ROOT / "LOG.md").read_text(), re.M))
    ever -= {"0.1.0", "0.2.0"}   # before it was a tower defence
    wrong += [f"no entry for version {v}" for v in sorted(ever - {e.get("version") for e in book} - {version()})]
    when = [e["when"] for e in book]
    if when != sorted(when):
        wrong.append("the entries are not in order of time")
    wrong += [f"{f} is missing" for e in book for f, _ in e["pictures"] if not (MEDIA / f).is_file()]
    if not book or not out or not ever:
        wrong.append("nothing to check")
    for line in wrong:
        print("FAIL timeline:", line, "(python3 tools/progress.py \"Title\" \"What changed.\")")
    print(f"timeline: {len(book)} entries, {len(wrong)} wrong")
    return 1 if wrong else 0


if __name__ == "__main__":
    args = sys.argv[1:]
    if args == ["--check"]:
        sys.exit(check())
    if len(args) in (2, 3):
        add(*args)
    elif args != ["--pages"]:
        raise SystemExit(__doc__)
    pages()

"""Reads the night pages aloud: one voice for the story, one for each person who speaks in it.
Kokoro 0.9.4 (hexgrad, Apache 2.0), run on our own computer.
  python tools/narrate.py [part of a file name ...]     writes voices/n1_card.ogg and so on
A page is only read again when its text or its voices have changed (voices/made.json)."""

import hashlib
import json
import pathlib
import re
import sys
import warnings

warnings.filterwarnings("ignore")

HERE = pathlib.Path(__file__).resolve().parent.parent
RATE = 24000
# voice, speed, semitones, growl, drive, wobble, highest tone. A growl only Nilbog has: this is his 8C.
CAST = {
    "story": ("bm_fable", 0.92, 0),
    "henrietta": ("bf_emma", 0.92, 0),
    "king": ("bm_george", 0.95, 0),
    "nilbog": ("bm_lewis", 0.9, 2, 0.13, 1.2, 0.04, 6200),
    "man": ("am_michael", 1.0, 0),
    "wizard": ("bm_daniel", 0.9, -1),
    "petra": ("bf_isabella", 1.05, 0),
    "maud": ("bf_alice", 0.95, 0),
    "brute": ("am_onyx", 0.95, -2),
    "posh": ("am_puck", 1.0, 1),
}
# Who speaks each quotation, in the order of the page: the same list the page itself is drawn from.
WHO = {k: [w[0] for w in v] for k, v in json.loads((HERE / "data/speakers.json").read_text())["pages"].items()}


def pages():
    """Every page with its pieces: [(who, what)]."""
    texts = {}
    for i, n in enumerate(json.loads((HERE / "data/nights.json").read_text()), 1):
        for k in ("card", "won", "lost"):
            if n[k].strip():
                texts[f"n{i}_{k}"] = (f"Night {i}. {n['title']}.\n\n" if k == "card" else "") + n[k]
    texts["ending"] = json.loads((HERE / "data/words.json").read_text())["ending"]
    out = {}
    for name, text in texts.items():
        pieces = []
        who = iter(WHO.get(name, []))
        for part in text.split("\n\n"):
            last = None
            for quote, plain in re.findall(r'"([^"]*)"|([^"]+)', part):
                if quote:
                    # a new speaker for every paragraph; the same one goes on inside it
                    last = last or next(who, None)
                    if last is None:
                        raise SystemExit(f"{name}: nobody speaks: {quote}")
                    pieces.append((last, quote.strip()))
                elif re.search(r"\w", plain):
                    pieces.append(("story", plain.strip(" ,")))
            pieces.append(("", ""))
        left = list(who)
        if left:
            raise SystemExit(f"{name}: these had nothing to say: {left}")
        out[name] = pieces
    for i, talk in enumerate(json.loads((HERE / "data/words.json").read_text())["idle"], 1):
        out[f"idle{i}"] = [(who, text) for who, text in talk]
    out["levelup"] = [("henrietta", json.loads((HERE / "data/words.json").read_text())["levelup"])]
    for name, (who, text) in json.loads((HERE / "data/road.json").read_text()).items():  # the first mission, line by line
        out[f"road_{name}"] = [(who, text)]
    for who, text in spoken():
        if not re.search(r"\w", text):
            continue   # somebody says nothing, meaningfully
        out["s_" + hashlib.md5(f"{who}|{text}".encode(), usedforsecurity=False).hexdigest()[:12]] = [(who, text)]
    return out


def spoken():
    """Every single line somebody calls out: (voice, words)."""
    def data(f):
        return json.loads((HERE / f"data/{f}.json").read_text())

    w, heroes = data("words"), data("heroes")
    for who, lists in {"henrietta": ("stolen", "grabbed", "saved", "out", "out_alone", "possessed", "snooped", "cousin"),
                       "nilbog": ("boxers", "bones", "bonearmour")}.items():
        for name in lists:
            yield from ((who, t) for t in w[name])
    for talk in [*w["chats"], *w["idle"], w["keg"], w["blast"], *w["epic"].values()]:
        yield from ([tuple(talk)] if isinstance(talk[0], str) else map(tuple, talk))
    yield from (("nilbog", r["says"]) for r in data("recipes").values())
    yield from (("nilbog", r["line"]) for f in ("pans", "rocks", "spells") for r in data(f) if "line" in r)
    yield from (("nilbog", t) for d in data("traps").values() for t in d.get("proud", []))
    for n in data("nights"):
        yield from map(tuple, n["say"])
        yield heroes[n["featured"]["class"]]["voiced"], n["featured"]["line"]
    for h in heroes.values():
        if "voiced" in h:
            yield from ((h["voiced"], t) for t in h["lines"] + h["beaten"])
    # what any of them may say
    any_ = [t for k in ("dodged", "rumour", "broken_hoard", "disarmed", "pocketed", "bitten", "tricked", "stripped") for t in w[k]]
    any_ += [t for k in w["snoop"].values() for t in k]
    for cast in sorted({h["voiced"] for h in heroes.values() if h.get("voiced", "king") != "king"}):
        yield from ((cast, t) for t in any_)
    yield from (("maud", t) for t in w["revived"])
    for r in data("races").values():      # every voice that may be one of them
        for h in heroes.values():
            if h.get("voiced", "king") != "king" and "figure" in h and "epic" not in h:
                yield from ((h["voiced"], t) for t in r["lines"])
    yield from (("man", t) for t in w["cousin_back"])
    yield "henrietta", w["dodge_told"]
    yield from (("henrietta", t) for t in data("book")["said"])
    inn, nights = data("tavern"), data("nights")
    for n, lines in inn["nights"].items():
        for who, text in lines:
            one = inn["regulars"].get(who) or inn["guests"].get(n) or nights[int(n) - 1]["featured"]
            yield one.get("voiced", heroes[one["class"]]["voiced"]), text
    for one in inn["regulars"].values():      # and when they are in the house
        h = heroes[one["class"]]
        yield from ((one["voiced"], t) for t in h["lines"] + h["beaten"])


def say_it(t):
    t = t.replace("*fzzt*", "fzzt").replace("(1)", "").replace("...", ", ")
    return re.sub(r"\b[A-Z]{2,}\b", lambda m: m[0].lower(), t)  # capitals would be spelled out


def main():
    todo = {n: p for n, p in pages().items() if len(sys.argv) < 2 or any(a in n for a in sys.argv[1:])}
    (HERE / "voices").mkdir(exist_ok=True)
    book = HERE / "voices/made.json"
    made = json.loads(book.read_text()) if book.exists() else {}
    mark = {n: hashlib.sha256(json.dumps([p, [CAST.get(w) for w, _ in p]]).encode()).hexdigest()[:16] for n, p in todo.items()}
    todo = {n: p for n, p in todo.items() if made.get(n) != mark[n] or not (HERE / f"voices/{n}.ogg").exists()}
    if not todo:
        return print("narration: nothing new")
    import numpy as np
    import soundfile as sf
    import torch
    from kokoro import KPipeline

    torch.set_num_threads(3)
    pipes = {}

    def line(rng, n, every):  # a slow random line without corners
        k = rng.uniform(-1, 1, n // every + 4)
        x = np.arange(n) / every
        i = x.astype(int)
        t = (1 - np.cos((x - i) * np.pi)) / 2
        return k[i] * (1 - t) + k[i + 1] * t

    def rough(a, growl, drive, wobble, hz):
        rng = np.random.default_rng(3)
        n = len(a)
        at = np.cumsum(1 + wobble * line(rng, n, RATE // 4))
        a = np.interp(at[at < n - 1], np.arange(n), a)
        n = len(a)
        loud = np.sqrt(np.convolve(a**2, np.ones(960) / 960, "same"))
        loud /= loud.max() + 1e-9
        beat = np.sin(np.cumsum(2 * np.pi * (58 + 8 * line(rng, n, 2400)) / RATE))
        a = a * (1 - growl * np.clip(loud * 1.4, 0, 1) * (0.5 + 0.5 * beat))
        a = np.tanh(a / np.abs(a).max() * drive) / np.tanh(drive)
        s = np.fft.rfft(a)
        w = np.fft.rfftfreq(len(a), 1 / RATE)
        return np.fft.irfft(s / (1 + (w / hz) ** 4), len(a))

    def speak(who, text):
        voice, speed, up, *rest = CAST[who]
        lang = voice[0]
        if lang not in pipes:
            pipes[lang] = KPipeline(lang_code=lang, repo_id="hexgrad/Kokoro-82M")
        f = 2 ** (up / 12)
        a = np.concatenate([np.asarray(r.audio) for r in pipes[lang](say_it(text), voice=voice, speed=speed / f)])
        a = np.interp(np.arange(0, len(a) - 1, f), np.arange(len(a)), a)
        if rest:
            a = rough(a, *rest)
        on = np.nonzero(np.abs(a) > 0.01)[0]
        a = a[max(0, on[0] - 1200) : on[-1] + 2400]
        return a / (np.sqrt((a**2).mean()) + 1e-9) * 0.085

    for name, pieces in todo.items():
        sound = [np.zeros(RATE // 3)]
        for who, text in pieces:
            sound += [speak(who, text), np.zeros(RATE // 9)] if who else [np.zeros(int(RATE * 0.42))]
        a = np.concatenate(sound)
        a = np.tanh(a * 1.1)
        a = a / np.abs(a).max() * 0.85
        out = HERE / f"voices/{name}.ogg"
        with sf.SoundFile(out, "w", RATE, 1, format="OGG", subtype="VORBIS") as f:
            for i in range(0, len(a), RATE):  # in small bites: one big one crashes libsndfile
                f.write(a[i : i + RATE])
        book_now = json.loads(book.read_text()) if book.exists() else {}
        book_now[name] = mark[name]
        book.write_text(json.dumps(dict(sorted(book_now.items())), indent=1) + "\n")
        print(f"{name}: {len(a) / RATE:.0f} s, {out.stat().st_size // 1024} KB, {len([1 for w, _ in pieces if w])} pieces", flush=True)


if __name__ == "__main__":
    main()

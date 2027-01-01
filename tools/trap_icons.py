"""The pictures on the trap bar, made from the guide's pictures of the same traps.
python3 tools/trap_icons.py      reads guide/pictures, writes textures/traps"""

import json
from pathlib import Path

from PIL import Image, ImageEnhance

ROOT = Path(__file__).resolve().parent.parent


def icon(name, source):
    m = Image.open(source).convert("RGBA")
    m = m.crop(m.getbbox())
    if m.height > 1.25 * m.width:  # a tall one: only the top, which does the work
        tall = int(1.1 * m.width)
        m = m.crop((0, 0, m.width, tall))
        m = m.crop(m.getbbox())
    n = max(m.size)
    out = Image.new("RGBA", (n, n))
    out.paste(m, ((n - m.width) // 2, (n - m.height) // 2))
    out = ImageEnhance.Brightness(out.resize((96, 96), Image.LANCZOS)).enhance(3.0 if name == "cauldron" else 1.35)  # black iron
    out.save(ROOT / "textures/traps" / f"{name}.png")


def main():
    traps = json.loads((ROOT / "data/traps.json").read_text())
    (ROOT / "textures/traps").mkdir(exist_ok=True)
    for name in traps:
        icon(name, ROOT / f"guide/pictures/trap-{name}.png")
    icon("sprout", ROOT / "guide/pictures/thing-sprout.png")
    print(f"{len(traps) + 1} pictures")


if __name__ == "__main__":
    main()

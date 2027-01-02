#!/usr/bin/env bash
# Before anything goes out: data, code, papers, guide, every rule, and a whole game played. 0 = it may go.
#   bash tests/release.sh [seed]        writes logs/release.json for the status page
cd "$(dirname "$0")/.." || exit 2
mkdir -p logs; began=$(date +%s); t=$(mktemp -d); trap 'rm -r "$t"' EXIT
part() { local name=$1; shift; "$@" > "$t/$name" 2>&1; echo $? > "$t/$name.exit"; }
part all bash tests/all.sh "${1:-1}" &
part validate python3 tools/validate.py --json "$t/validate.json" &
part proof python3 tools/validate.py --selftest &
part guide python3 tools/guide.py --check &
part python ruff check -q --output-format concise --select E4,E7,E9,F,B,S102,S105,S106,S107,S108,S301,S307,S324,S501,S506,S602,S605 tools &
part shell shellcheck -S warning tests/all.sh tests/release.sh &
wait
bad=0
for f in validate proof guide python shell all; do
  code=$(cat "$t/$f.exit"); [ "$code" = 0 ] && echo "ok    $f" || { echo "FAIL  $f"; bad=1; grep -E "FAIL|WRONG|MISSED|ALARM|wrong|error|:[0-9]+:|  n[0-9]" "$t/$f" | head -20; }
done
python3 - "$t" "$bad" "$began" <<'P'
import json, re, sys, time
from pathlib import Path
t, bad, began = Path(sys.argv[1]), sys.argv[2] == "1", int(sys.argv[3])
every = (t / "all").read_text()
version = re.search(r'config/version="([^"]+)"', Path("project.godot").read_text()).group(1)
rules = [tuple(map(int, m)) for m in re.findall(r"rules: (\d+) checks, (\d+) failed", every)]
out = {"version": version, "at": time.strftime("%Y-%m-%d %H:%M"), "passed": not bad, "seconds": int(time.time()) - began,
       "parts": [{"name": k, "looked": g["looked"], "wrong": len(g["wrong"])} for k, g in json.loads((t / "validate.json").read_text()).items()]
       + [{"name": "Rules of the game", "looked": sum(a for a, _ in rules), "wrong": sum(b for _, b in rules) + (8 - len(rules))},
          {"name": "Nights played by the bot", "looked": len(re.findall(r"(?m)^  n\d", every)), "wrong": len(re.findall(r"campaign\S*: FAILED", every))}]}
Path("logs/release.json").write_text(json.dumps(out, indent=1))
print(f"{version}: {'MAY GO' if not bad else 'STAYS HERE'}, {sum(p['looked'] for p in out['parts'])} things looked at in {out['seconds']} s")
P
exit $bad

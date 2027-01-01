#!/usr/bin/env bash
# All tests: night 1 played four ways, side by side. bash tests/all.sh   Exit 0 = passed.
cd "$(dirname "$0")/.." || exit 2
godot --headless --path . --import >/dev/null 2>&1 || { echo "import failed"; exit 1; }
out=$(mktemp -d); trap 'rm -r "$out"' EXIT
for e in none chain pan murphy; do
  ( timeout 110 godot --headless --path . --fixed-fps 60 -s tests/run.gd -- "$e" > "$out/$e" 2>&1; echo "exit $?" >> "$out/$e" ) &
done
wait
bad=0
for e in none chain pan murphy; do
  grep -E "FAIL|ERROR|checks|after" "$out/$e" | sort | uniq -c | head -15
  # A script error must fail the run even when the count looks fine.
  { grep -q "^exit 0$" "$out/$e" && ! grep -q "SCRIPT ERROR" "$out/$e"; } || { echo "$e: failed ($(tail -1 "$out/$e"))"; bad=1; }
done
exit $bad

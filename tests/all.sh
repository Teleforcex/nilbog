#!/usr/bin/env bash
# All tests, side by side: the rules one by one, and Murphy playing all nine nights.
#   bash tests/all.sh [seed ...]     default seed: 1      Exit 0 = passed.
cd "$(dirname "$0")/.." || exit 2
[ $# -gt 0 ] || set -- 1
godot --headless --path . --import 2>&1 | grep -E "SCRIPT ERROR|Parse Error" && exit 1
out=$(mktemp -d); trap 'rm -r "$out"' EXIT
# Stops at the first script error instead of waiting for the end.
run() {
  local name=$1; shift
  timeout "${TEST_SECONDS:-110}" godot --headless --path . --fixed-fps 60 "$@" > "$out/$name" 2>&1 & local p=$!
  while kill -0 $p 2>/dev/null; do
    grep -q "SCRIPT ERROR" "$out/$name" && { kill $p; break; }
    sleep 0.5
  done
  wait $p; echo "exit $?" >> "$out/$name"
}
run rules -s tests/rules.gd
for s in "$@"; do
  for leg in "1 4" "5 6" "7 8" "9 9"; do run "campaign$s-${leg% *}" -s tests/campaign.gd -- "$s" $leg & done
  wait   # one seed at a time: four legs at once is enough for this machine
done
wait
bad=0
for f in "$out"/*; do
  grep -E "FAIL|SCRIPT ERROR|checks,|campaign|^  n[0-9]" "$f" | head -40
  grep -A3 "SCRIPT ERROR" "$f" | grep "at:" | head -3
  { grep -q "^exit 0$" "$f" && ! grep -q "SCRIPT ERROR" "$f"; } || { echo "$(basename "$f"): FAILED ($(tail -1 "$f"))"; bad=1; }
done
exit $bad

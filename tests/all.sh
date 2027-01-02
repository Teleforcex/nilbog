#!/usr/bin/env bash
# All tests, side by side: the rules in eight parts, and Murphy playing all nine nights.
#   bash tests/all.sh [seed ...]     default seed: 1      Exit 0 = passed.
cd "$(dirname "$0")/.." || exit 2
[ $# -gt 0 ] || set -- 1
godot --headless --path . --import 2>&1 | grep -E "SCRIPT ERROR|Parse Error" && exit 1
out=$(mktemp -d); trap 'rm -r "$out"' EXIT
# Stops at the first script error instead of waiting for the end.
run() {
  local name=$1; shift
  : > "$out/$name"
  local most_s=110; [[ "$name" == campaign* ]] && most_s=420   # the last nights are long, and she may need three tries
  timeout -s SEGV -k 40 "${TEST_SECONDS:-$most_s}" godot --headless --path . --fixed-fps 60 "$@" > "$out/$name" 2>&1 & local p=$!
  while kill -0 $p 2>/dev/null; do
    grep -q "SCRIPT ERROR" "$out/$name" && { kill $p; break; }
    sleep 0.5
  done
  wait $p; echo "exit $?" >> "$out/$name"
}
# Short pieces, five at a time or fewer when the machine has other work, and the next as soon as one is done.
busy=$(for _ in 1 2 3 4 5; do awk '{split($4, r, "/"); print r[1] - 1}' /proc/loadavg; sleep 0.2; done | sort -n | sed -n 3p)
most=$(($(nproc) - 1 - busy)); [ "$most" -le 5 ] || most=5; [ "$most" -ge 2 ] || most=2
echo "$most at a time ($busy other jobs running)"
n=0
start() { [ "$n" -lt "$most" ] || wait -n; run "$@" & n=$((n + 1)); }
for part in 1 2 3 4 5 6 7 8; do start "rules$part" -s tests/rules.gd -- $part; done
start road --fixed-fps 30 -s tests/road.gd
for s in "$@"; do   # the last word is the house: ready-made ones, and some dug by chance
  for leg in "9 9 any 0" "8 8 any 1" "7 7 any 2" "6 6 any 6$s" "5 5 any 5$s" "4 4 any 4$s" "1 3 any 3$s"; do start "campaign$s-${leg%% *}" -s tests/campaign.gd -- "$s" $leg; done
done
wait
bad=0
for f in "$out"/*; do
  grep -E "FAIL|SCRIPT ERROR|checks,|campaign|^  n[0-9]|STUCK" "$f" | head -40
  grep -A3 "SCRIPT ERROR" "$f" | grep "at:" | head -3
  grep -q "^exit 124$\|^exit 134$\|^exit 137$" "$f" && { grep "^  \. " "$f" | tail -1; grep -A6 "GDScript backtrace" "$f"; }   # cut off: where it was
  { grep -q "^exit 0$" "$f" && ! grep -q "SCRIPT ERROR" "$f"; } || { echo "$(basename "$f"): FAILED ($(tail -1 "$f"))"; bad=1; }
done
python3 tools/progress.py --check || bad=1   # every worked day and version has its pictures
exit $bad

#!/usr/bin/env bash
# Runs the eleven independent test parts, three at a time to save memory. Usage: GODOT=/path/to/godot tests/run.sh
cd "$(dirname "$0")/.." || exit 1
GODOT=${GODOT:-/d/Godot/Godot_v4.8-stable_win64_console.exe}
logs=$(mktemp -d); bad=0; n=0
for part in walk mission suv crash business traffic audio maps roadgames fieldgames features; do
	(
		"$GODOT" --headless --fixed-fps 60 --path . res://tests/smoke_test.tscn -- $part >"$logs/$part" 2>&1 &
		pid=$!
		for _ in $(seq 120); do
			kill -0 $pid 2>/dev/null || break
			grep -q "SCRIPT ERROR" "$logs/$part" && sleep 1 && kill $pid 2>/dev/null
			sleep 0.5
		done
		kill $pid 2>/dev/null
	) &
	n=$((n + 1)); [ $((n % 3)) = 0 ] && wait
done
wait
for part in walk mission suv crash business traffic audio maps roadgames fieldgames features; do
	grep -vE "^$|Godot Engine" "$logs/$part" | head -40
	if ! grep -q "RESULT: PASS" "$logs/$part" || grep -q "SCRIPT ERROR" "$logs/$part"; then bad=1; fi
done
[ $bad = 0 ] && echo "ALL PASSED" || echo "TESTS FAILED"
exit $bad

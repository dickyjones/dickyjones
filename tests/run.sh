#!/bin/sh
# Runs every check at once: unit tests, the four played-through scenarios.
# Needs lune (rokit install).
cd "$(dirname "$0")/.." || exit 1
out=$(mktemp -d)
pids=""
start() { name=$1; shift; ("$@" >"$out/$name" 2>&1; echo $? >"$out/$name.code") & pids="$pids $!"; }
start unit lune run tests/unit
for scenario in solo thieves crowd soak; do start "$scenario" lune run tests/game "$scenario" "$1"; done
wait $pids
failed=0
for name in unit solo thieves crowd soak; do
	echo "== $name"; cat "$out/$name"
	[ "$(cat "$out/$name.code")" = 0 ] || failed=1
done
rm -r "$out"
[ $failed = 0 ] && echo "ALL PASSED" || echo "SOMETHING FAILED"
exit $failed

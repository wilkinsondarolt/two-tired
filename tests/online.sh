#!/bin/sh
# Two copies of the game play a night through a relay, a bot on each side.
# Passes when both end with the same result. Extra arguments go to the host,
# such as --seed=2 --both. SHOTS=DIR saves pictures of both (needs a window).
cd "$(dirname "$0")/.." || exit 1
out=$(mktemp -d)
port=${PORT:-8099}
PORT=$port node server/relay.js > "$out/relay" & relay=$!
trap 'kill $relay $host $guest 2>/dev/null' EXIT
play() {
	side=$1; shift
	if [ -n "$SHOTS" ]; then mkdir -p "$SHOTS/$side"; set -- "$@" "--shots=$SHOTS/$side"; else head=--headless; fi
	exec godot $head --path . -- --autoplay --server="${SERVER:-ws://127.0.0.1:$port}" "$@" > "$out/$side" 2>&1
}
sleep 1
play host --online=host "$@" & host=$!
code=
for _ in $(seq 40); do
	code=$(sed -n 's/^ROOM //p' "$out/host"); [ -n "$code" ] && break; sleep 0.5
done
play guest --online="$code" & guest=$!
for _ in $(seq 180); do
	grep -q "^RESULT\|^FAILED" "$out/host" && grep -q "^RESULT\|^FAILED" "$out/guest" && break; sleep 0.5
done
grep -h "ERROR\|^RESULT\|^FAILED\|   at: .*gd:" "$out/host" | sed 's/^/host:  /' | sort | uniq -c | head -12
grep -h "ERROR\|^RESULT\|^FAILED\|   at: .*gd:" "$out/guest" | sed 's/^/guest: /' | sort | uniq -c | head -12
result() { sed -n 's/^RESULT .*"burnouts":\(\[[^]]*\]\).*"score":\([0-9]*\).*/\1 \2/p' "$out/$1"; }
if [ -n "$(result host)" ] && [ "$(result host)" = "$(result guest)" ] && ! grep -q "SCRIPT ERROR" "$out/host" "$out/guest"; then
	echo "ONLINE ok"
else
	echo "ONLINE FAILED"; exit 1
fi
